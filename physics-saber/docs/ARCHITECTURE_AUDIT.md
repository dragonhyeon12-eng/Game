# PHYSICS SABER: architecture audit and Revision 0.6 integration plan

This audit covers the Geometry Laboratory prototype (0.1) as it stood at commit `1836d35`, before any
production work started. It inspected every source file in `core/` and `src/main/`, the build, the
tests and the resources. Each system is marked:

- **keep**: works as is;
- **extend**: sound, but it needs new capabilities;
- **replace**: the requirements rule it out (none so far).

## 1. Current architecture

```
core (pure Java, unit-tested, no Minecraft)
  math        Vector3, Quaternion, Matrix3
  geometry    TriMesh (indexed, per-corner UV, per-triangle surface id), TriMeshBuilder (welding),
              MeshSlicer (watertight plane split + cap triangulation), PolygonTriangulator (holes),
              ConnectedComponents, MassProperties (exact volume/COM/inertia), MeshValidation,
              CutSurfaceStats, TestShapes (cubes, U-shape, voxel unions)
  collision   ConvexHull (k-DOP-reduced hull), Aabb, StaticWorld (box source), VoxelSetWorld
  physics     RigidBody, PhysicsWorld (sequential impulses, friction, restitution, speculative
              contacts, split impulses, sleeping), ContactGenerator
  fragment    FragmentShape (mesh + hull + mass), Cutter (cut a live body into per-component
              pieces with inherited velocity), ThermalModel, GlowStyle/Incandescence, LifetimePolicy
  lighting    LightField, ColoredSplash        fx  Flipbook, SlashArc, ImpactPattern, FxTiming

mod (NeoForge 1.21.1)
  server      ServerPhysics (one PhysicsWorld per level, stepped each level tick),
              LevelStaticWorld (block collision shapes -> boxes), CutFx (cut -> effect packet)
  entity      FragmentEntity (owns shape, body, thermal table, lifetime; spawn data = mesh)
  network     MeshCodec, FragmentStatePayload (per-tick state stream), CutFxPayload
  client      FragmentRenderer (block sprites per face direction, emissive cuts, halo, splash),
              DynamicLights (+ lightmap mixins), CutFxManager/SpriteFxRenderer/ImpactFrameOverlay
  lab         /saberlab commands, LabOps, autopilot      gametest  5 headless server tests
```

Data flow of a cut today:
1. A command builds a plane.
2. `LabOps.cut` calls `FragmentEntity.cut`, which runs `Cutter` → `MeshSlicer` → `ConnectedComponents`.
3. Each connected component becomes a new `FragmentEntity` with its own `RigidBody`.
4. Clients receive the mesh in the spawn data and then a stream of interpolated states.

## 2. Findings by subsystem

| System | Verdict | Notes |
|---|---|---|
| Math, `TriMesh`, `TriMeshBuilder` | keep | Immutable, indexed, welded. Per-corner UVs survive cuts. |
| `MeshSlicer` + `PolygonTriangulator` | keep | Watertight by construction (shared edge intersections, symbolic perturbation, caps with holes). 9 unit tests. It cuts with an **infinite plane** through a **single closed mesh**, which is right for an already detached fragment but not for world geometry (see 3.2). |
| `ConnectedComponents`, `MassProperties` | keep | Exact, and handle closed meshes of any complexity, including multi-block ones. |
| `Cutter` | extend | Cap triangles get one surface id, so a multi-material fragment cut a second time would show one material across the whole cap. It needs a material lookup. |
| `SurfaceIds` | extend | Surface ids 0..5 are face directions with **one material per fragment** (`FragmentEntity.material`). Structures mix materials, so the id must carry a material palette index. |
| `ConvexHull` collision | extend | Each body has **one convex hull**. That is fine for lab cubes, but a large structure piece (an L-shaped wall section, a piece with a window) collides as its hull, which fills concavities. Production needs compound (multi-hull) bodies; the structure cells are already a natural convex decomposition. |
| `PhysicsWorld` | extend | Has no **static bodies**. Static bodies are needed for cut geometry that stays attached to the world: a slanted cut face cannot be expressed as block boxes. |
| `ServerPhysics`, `LevelStaticWorld` | keep | Correct ownership model (server only, one world per level, wake on world change). |
| `FragmentEntity` | extend | Single `BlockState` material. Not saved (`noSave`), which is right for debris but wrong for geometry that replaces world blocks. Cutting ignores visibility. |
| `MeshCodec`, state stream | keep | Var-int surface ids already allow larger ids. The size guard (65,536 triangles) bounds structure pieces. |
| `FragmentRenderer` | extend | Sprites per (block state, direction), with tint. Everything is drawn in one cutout pass, so translucent materials (stained glass, ice) need their own pass. |
| Thermal, dynamic lights, cut FX | keep | They read cut serials only; multi-material meshes do not affect them. |
| Lab commands, autopilot, GameTests | keep | Development tooling. GameTests are the integration test bed for world cutting. |
| Lightsaber item, input | missing | Not started (by design in 0.1). |
| World geometry extraction | missing | Fragments only come from synthetic lab meshes. No block is ever converted or removed. |

Nothing needs to be rewritten. Every gap above is an extension at a clear seam.

## 3. Revision 0.6 design

### 3.1 Why the server builds geometry from block shapes

Baked block models and textures exist only on the client: they come from resource packs. The server, which
owns all authoritative geometry, has only `VoxelShape`s. So the split is:

- **Geometry (server):** each block contributes the boxes of its outline shape, `BlockState#getShape`.
  This is exact for cubes, slabs, stairs, walls, fences, panes and other box-built models.
- **Appearance (client):** every face keeps its block state (palette index) and face direction, and its
  UVs come from the position within the block. The client draws it with that state's baked-model sprite
  and tint for the direction, which reproduces vanilla's UV-locked faces. **Original textures are kept.**
  Render passes follow the block's chunk render types (solid, cutout, translucent).

### 3.2 StructureMeshBuilder: unified geometry over a bounded region

`core.structure` (pure Java, unit-tested) builds the geometry:

1. **`BlockSource`** is an adapter interface. For each block in a bounded region it gives a
   classification, a material id and its boxes. The Minecraft adapter is
   `server.structure.LevelBlockSource`.
2. **`StructureGrid`**: a non-uniform rectilinear grid whose breakpoints are every block boundary plus
   every box boundary of the cuttable blocks. Each grid cell is either empty or filled by exactly one
   block. All faces lie on this common grid, so the mesh is **conforming: no T-junctions, closed and
   manifold**. For all-cube structures this is exactly one cell per block.
3. **The cut works on cells, not on the infinite plane.**
   - Cells that the plane crosses and that are *eligible* (3.3) split into two convex halves.
   - Faces split along the plane line, with intersection vertices computed once per grid edge.
   - Face-adjacent parts on the same side are joined with union-find.
   - The two halves of a split cell are never joined.

   So a single plane can separate a multi-block structure into a few large pieces, and it can also leave
   a partial **slit** where the cut does not go all the way through.
4. **Anchoring.** A component is anchored if it touches solid geometry it does not own:
   - non-cuttable blocks;
   - blocks outside the bounded region, where the structure continues;
   - unloaded chunks;
   - static fragments.

   Unanchored components are free.
5. **Meshing (`StructureMesher`).** The boundary faces of a set of parts become a closed `TriMesh`. Each
   face carries its material palette index, direction and block-local UVs. Cut faces carry the cut
   serial and their own material.
6. **Material volume.** A structure piece's exact volume per material is measured from its cells
   (half cells from their clipped mesh) and decides its drops. Re-cut children inherit the parent's
   proportions. Planned for milestone 8: each fragment keeps its cells as material boxes in its
   local frame, so a re-cut piece knows its exact mix and the new cap triangles take the material
   actually inside it.

### 3.3 Surface-limited cutting (visibility)

The blade plane contains the eye and the view direction. A cell is **eligible** if it passes four tests:

- The plane crosses it, or one of its faces lies in the plane.
- A test point on its section of the plane is **inside the first solid run** of the eye ray through
  that point. The ray enters solid geometry, and the point lies before the ray first leaves it.
- That point is within blade reach and inside the swing arc.
- That point is no deeper than `cutDepth` (default 1 block) below the surface where its ray entered
  the run, measured along that surface's normal. This is what limits a cut to the front layer of a
  wall: a slanting look through a one-block wall is still one block deep.
- No non-cuttable block lies between the entry point and the test point.

The intervals along each ray are computed exactly from the real geometry: block boxes and fragment
triangle meshes. Block selection raycasts are not used. As a result:

- A wall layer behind an air gap is never cut, because its run is not the first one.
- Structures behind other structures, and occluded arms of the same structure, keep their geometry
  even where the plane passes through them.
- Openings (windows, gaps) let rays through, so geometry seen through them is eligible.
- Geometry that a cut later exposes becomes eligible on the next swing, because every swing recomputes
  visibility.

Existing fragments are eligible when a dense fan of rays in the blade plane reaches them first. They
are then cut whole by the existing `Cutter`.

### 3.4 World integration

For each block in the cut structure:

| Situation | Result |
|---|---|
| All its parts end up in anchored components | **Unchanged.** A cut with no free side leaves only a scar, and the world stays as it was. |
| Any part belongs to a free component | The block is **removed** (`UPDATE_ALL`, without drops). The free part goes into that component's dynamic fragment entity. |
| Removed, but some of its parts are anchored | Those parts become a **static fragment**: an immovable, saved entity with an exact mesh. Its slanted cut face supports the free piece. |

Blocks never coexist with the fragments that replaced them, and blocks the cut did not change stay
real blocks.

### 3.5 Special cases

Every block falls into an explicit class, and each class is reported in the cut result. Nothing is
silently treated as a cube.

| Class | Detected by | Handling (first version) | Why |
|---|---|---|---|
| Ordinary solid (cube or box-built) | non-empty collision and outline shapes, model render shape | **cut**, exact box geometry | |
| Transparent (glass, ice, stained glass) | client render type is translucent or cutout | **cut**; drawn in its own translucent or cutout pass | geometry is solid, so the blade meets it |
| Leaves | `BlockTags.LEAVES` | **cut**; cutout pass | trees come down as one piece with their logs |
| Fluids, waterlogged blocks | fluid state | **not cut**. Fluids let the blade through and don't anchor. Waterlogged blocks are obstacles. | removing the block would delete or move water |
| Block entities (chests, signs, furnaces, beds, shulkers) | `hasBlockEntity()` | **obstacle**: blocks the blade and anchors | would lose inventories and data |
| Redstone components | signal source, pistons, redstone wire | **obstacle** | power state can't be represented in a fragment |
| Unbreakable / technical (bedrock, barrier, end portal frame) | destroy speed < 0, non-model render shape | **obstacle** | |
| Dynamic or offset shapes, complex shapes (> 16 boxes) | `hasDynamicShape()`, `hasOffsetFunction()`, box count | **obstacle** | geometry is position- or state-dependent |
| Non-solid (air, plants, snow layer 1, torches) | empty collision shape | passed through, not geometry | attached ones drop normally when their support goes |
| Modded blocks | none of the above | outline-shape geometry with their own sprites | exact for box-shaped models; see limitation 5 |

### 3.6 Performance

- **Bounded extraction:** the swing reach plus a structure margin, capped at 32 blocks per axis and a
  maximum cell count.
- **Cheap first pass:** components are found by union-find over cells. Meshes are built only for free
  components and anchored remainders; terrain that merely anchors a structure is never meshed.
- **No chunk rebuilds beyond the removed blocks.** All work runs once per swing on the server
  thread; nothing runs per tick.
- **Caching:** block shapes are cached per block state when the state has no dynamic or offset shape.
  Visibility uses one exact ray per crossed cell.

## 4. Reusable systems

1. The whole geometry core: `MeshSlicer`, `PolygonTriangulator`, `ConnectedComponents`,
   `MassProperties`, `MeshValidation`, `TriMeshBuilder`.
2. The rigid-body engine. Production adds static bodies here and compound hulls later.
3. `FragmentShape` and `Cutter`, used for fragments that already exist.
4. `FragmentEntity`'s authority model (server body, client interpolation), `MeshCodec`,
   `FragmentStatePayload`.
5. Thermal model, glow styles, dynamic lights, cut effects (sprites and procedural), screen impact frame.
6. `LevelStaticWorld`, `ServerPhysics`, config, lab commands, autopilot, the GameTest harness.

## 5. Missing production systems

1. Lightsaber item, blade controller (swing plane from mouse motion), swing packet, server validation and
   cooldown.
2. `core.structure`: block source, structure grid, cell cut, anchoring, mesher, visibility.
3. Multi-material fragments: palette, surface encoding, per-triangle sprites, translucent pass,
   material lookup when recut.
4. World integration: block removal, static (anchored) fragments that are saved, waking bodies.
5. Static rigid bodies.
6. Compound collision for non-convex fragments.
7. Block-model fidelity for non-box models (client-side quad clipping) and material-specific cut faces
   (phase 5).
8. Multiplayer: per-player rate limits, chunk-tracking spawn of large meshes, mesh compression.
9. Persistence of free fragments if desired (today they are temporary by design).
10. Entity slicing (not requested yet).

## 6. Integration sequence

| # | Milestone | Status |
|---|---|---|
| 1 | Audit (this document) | done |
| 2 | Lightsaber item, blade controller, swing packet, server validation; cuts visible fragments | done |
| 3 | `core.structure`: grid, cell cut, anchoring, mesher, visibility (unit-tested) | done |
| 4 | Multi-material surfaces; renderer palette and translucent pass | done (material volume moved to 8) |
| 5 | Static bodies; world integration (removal, free and static fragments, persistence) | done |
| 6 | GameTests: multi-block cut, three-layer wall, untouched blocks; in-game screenshots | done |
| 7 | Compound collision for structure fragments | next |
| 8 | Model-accurate geometry for non-box models; material volume and material-specific cut faces | next |
| 9 | Multiplayer hardening (rate limits, large-mesh streaming) and profiling | next |
| 9a | Mining fragments with tools, volume-conserving drops, drops on expiry, crack overlay | done |

## 7. Known limitations of the plan

1. Geometry comes from outline shapes. Blocks whose model differs from their shape (for example
   modded blocks with a cube shape but a sculpted model) get their sprites on the shape's faces.
2. Eligibility is decided per grid cell (at most one block) from a single test point, so a cell that is
   partly visible counts as wholly visible or wholly hidden.
3. Structures larger than the extraction region are treated as anchored at the region boundary.
4. Free fragments keep the prototype's lifetime policy, so they despawn after their lifetime, and the
   blocks they came from are gone.
5. Until compound collision lands, non-convex fragments collide as their convex hull.
