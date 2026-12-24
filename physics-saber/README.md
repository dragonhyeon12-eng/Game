# PHYSICS SABER — Geometry Laboratory + Lightsaber (Revision 0.6)

A Minecraft mod (NeoForge **1.21.1**, Java **21**, Gradle) that introduces genuine geometry
separation and rigid-body physics. Cutting a body produces **one independent rigid-body entity per
disconnected piece**, with the newly exposed surfaces reconstructed and burning white-hot inside a neon-red glow. They light the
world around them with real, shader-compatible dynamic light. Each cut lands with a slash trail and an
anime-style impact frame. No particle debris, no automatic shattering.

The *geometry laboratory* (test cubes and shapes, arbitrary cutting planes, watertight mesh
separation, connected-component detection, server-authoritative rigid bodies) is now driven by the
**lightsaber**. It cuts world structures as **unified geometry**: one arbitrary-angle swing can
separate a multi-block structure into large intact rigid bodies that keep every block's texture.
Only geometry visibly exposed to the player is cut. See
[docs/ARCHITECTURE_AUDIT.md](docs/ARCHITECTURE_AUDIT.md) for the production audit and the Revision 0.6
design.

| Versions (from the official NeoForge 1.21.1 ModDevGradle MDK) | |
|---|---|
| Minecraft | 1.21.1 |
| NeoForge | 21.1.268 |
| ModDevGradle | 2.0.151 |
| Gradle (wrapper) | 9.2.1 |
| Java | 21 |

![In-game: stone, grass, planks and a stone-brick U-shape cut into rigid bodies; cut faces burn white-hot in a neon-red glow, then cool to charred black](docs/images/ingame_cuts.png)

*Real NeoForge client (headless, Mesa software rendering), captured by the `labClient` autopilot.
Original block textures and grass tint are preserved on every piece. Exposed faces burn white-hot with a
neon-red halo and red light on the ground, then cool to black. (The specks on the horizon are horses from world generation.)*

| Standalone lab (no Minecraft): cube, two arbitrary cuts → 4 bodies | U-shape, one cut → 3 connected components |
|---|---|
| ![lab cube](docs/images/lab_cube.png) | ![lab U-shape](docs/images/lab_ushape.png) |

![Night scene: dynamic lights off vs on, then cooling and gone](docs/images/dynamic_lights_night.png)

*The same scripted night scene, with dynamic lights off (top left) and on (the other three). Hot cuts
light the ground, the blocks and nearby mobs in neon red, and the light goes out as they cool.
Captured with `runLabClient -PlabNight=true` (add `-PdynamicLights=false` for the comparison).*

![Cut effects: impact frame, starburst, crescent, sparks, clean separation](docs/images/cut_fx.png)

*Cut effects on a single cut, drawn with the hand-drawn sprite sheets
(`runLabClient -PlabNight=true -PlabScene=fx -PlabShots=0,2,6,12`). The software renderer runs below
20 FPS, so each screenshot is the newest frame at that tick. The generated-geometry style
(`effectStyle = PROCEDURAL`) is in [cut_fx_procedural.png](docs/images/cut_fx_procedural.png).*

![One saber swing through a wall of stone bricks, oak planks, glass and mossy bricks: the cut-off piece comes away as one intact rigid body and slides down its own cut](docs/images/structure_cut.png)

*One real swing (`SaberCutService`, from the player's eye; the camera then steps back): 15 blocks
become one 8-block rigid body with four materials, plus 12 anchored half-block stubs along the cut.
The rest of the wall is untouched. Frames at 0.4 s, 0.8 s and 3 s (`runLabClient -PlabScene=structure`).*

---

## Quick start

```bash
./gradlew :core:test          # 69 unit tests: geometry, structures, visibility, physics; no Minecraft needed
./gradlew :core:runLab        # standalone lab: writes OBJ + PNG previews to lab-output/
./gradlew runGameTestServer   # 9 in-game tests on a headless NeoForge server
./gradlew runClient           # play
./gradlew build               # mod jar in build/libs/
```

In game (operator / cheats on):

| Command | What it does |
|---|---|
| `/saberlab spawn [size] [block]` | Test cube in front of you (persistent until cut). Integral sizes are built from unit cells. |
| `/saberlab ushape [block]` | U-shaped body, for the connected-component demo. |
| `/saberlab demo [cuts] [block]` | Spawns a cube and immediately cuts it `cuts` times at random angles. |
| `/saberlab cut [angle]` | Slices along your view. The blade contains your view direction; `angle` rotates it about the view axis (0 = vertical, 90 = horizontal). |
| `/saberlab cutplane nx ny nz [offset]` | Cuts the nearest fragment with an arbitrary world-space plane through its centre (+ offset along the normal). |
| `/saberlab clear` / `/saberlab info` | Remove all fragments / show statistics. |

Punching a fragment applies an impulse along your view.

Try: `/saberlab ushape`, look at it, `/saberlab cut 90` → three independent bodies.

### The lightsaber

Take **Lightsaber** from the Combat tab (or `/give @s physicssaber:lightsaber`). Left-click swings it.
Living entities are hit as with a sword; anything else is cut along the swing:

- The blade plane contains your view direction and the direction your view moved on screen during the
  swing. Swing while turning right for a horizontal cut, while looking down for a vertical one. With no
  mouse movement, swings alternate between the two diagonals.
- The client sends only that screen angle. The server takes eye and look from the player, checks the
  item and its cooldown, and does everything else.
- **Fragments** the blade reaches first are cut whole.
- **Structures** are cut as unified geometry:
  - Pieces that come loose fall as **one rigid body per connected piece**, with every block's own
    texture.
  - Their blocks are removed, and the anchored remainders of cut blocks stay as immovable saved
    "stubs".
  - Every other block stays a normal block.
- Only geometry the blade is **exposed** to is cut:
  - the first solid surface along each blade ray, one block deep by default (`cutDepth`);
  - never behind an air gap or past an uncuttable block.

  So in a three-layer wall only the front layer is cut, and it stays put, held by the layers behind
  it.
- Config is in the `[saber]` section of `physicssaber-server.toml`: `reach`, `halfArcDegrees`,
  `swingCooldownTicks`, `cutWorld`, `cutDepth`, `structureMargin`, `maxStructureCells`,
  `maxFreeBlocks`.
- No world edits in adventure mode or inside spawn protection.

---

## Project layout

```
physics-saber/
├── core/                      Pure Java (no Minecraft). Separate Gradle project, unit-tested.
│   └── dev/physicssaber/core/
│       ├── math/              Vector3, Quaternion, Matrix3
│       ├── geometry/          TriMesh, MeshSlicer, PolygonTriangulator, ConnectedComponents,
│       │                      MassProperties, MeshValidation, TestShapes, SurfaceIds, ObjWriter,
│       │                      CutSurfaceStats
│       ├── collision/         ConvexHull (collision proxy), Aabb, StaticWorld, VoxelSetWorld
│       ├── physics/           RigidBody, PhysicsWorld (solver), ContactGenerator, PhysicsSettings
│       ├── fragment/          FragmentShape, Cutter, ThermalModel, Incandescence, LifetimePolicy
│       ├── lighting/          LightField (dynamic point lights), ColoredSplash (red light tint)
│       ├── fx/                Flipbook (sprite playback, alignment), SlashArc, ImpactPattern, FxTiming
│       └── lab/               GeometryLab (headless CLI) + SoftwareRenderer
└── src/main/java/dev/physicssaber/    The NeoForge mod
    ├── PhysicsSaber.java              Common entrypoint (registries, config, events)
    ├── entity/                        FragmentEntity, StateBuffer (client interpolation)
    ├── server/                        ServerPhysics (per-level world), LevelStaticWorld (block adapter),
    │                                  CutFx (announces cuts to clients)
    ├── network/                       FragmentStatePayload, CutFxPayload, MeshCodec, ModNetwork
    ├── client/                        FragmentRenderer, DynamicLights, ClientConfig, PhysicsSaberClient
    ├── client/fx/                     CutFxManager (effect state, sparks, smoke), SpriteFxRenderer + FxSprite
    │                                  (sprite sheets), ImpactFrameOverlay (screen frame)
    ├── mixin/client/                  Lightmap hooks (LevelRenderer / EntityRenderer)
    ├── lab/                           /saberlab commands, LabOps, dev-only autopilot
    ├── config/                        SaberConfig (server config)
    └── gametest/                      FragmentGameTests
art/fx/                                Source effect sprite sheets (8 frames of 256x256 each)
tools/import_fx_sprites.py             Turns art/fx into textures/fx/sprite_*.png (+ glow copies)
```

The mod compiles `core/src/main/java` into its own jar. `core` is *also* its own Gradle project
with no Minecraft on its classpath, which **enforces** the layering: geometry and physics cannot
accidentally depend on game classes, and they can be tested in milliseconds.

---

## Architecture

### Separation of concerns

| Concern | Where | Depends on |
|---|---|---|
| Geometry (meshes, slicing, caps, components, mass) | `core.geometry` | nothing |
| Physics (bodies, contacts, solver) | `core.physics`, `core.collision` | core math |
| Fragment rules (cutting a live body, heat, lifetime) | `core.fragment` | geometry, physics |
| Server authority (stepping, world adapter, entities) | `server`, `entity` | core + Minecraft |
| Networking (spawn data, state stream) | `network`, `entity` | Minecraft/NeoForge |
| Rendering | `client` | Minecraft client |
| Materials | `client.FragmentRenderer` (face → sprite/tint), `SurfaceIds` | — |

### Geometry: watertight plane slicing (`MeshSlicer`)

1. Every vertex gets a signed distance to the plane. Distances within ε snap to **exactly 0** and
   count as the positive side (symbolic perturbation). This removes every special case for
   vertices, edges and faces lying in the plane while keeping topology consistent.
2. Triangles that straddle the plane are split. Edge intersections are **cached per undirected
   edge** and computed in a canonical direction, so neighbouring triangles share the identical new
   vertex: no cracks.
3. Each split triangle emits one *directed* cut segment. Opposite duplicates cancel (faces lying in
   the plane), and segments are chained into closed loops.
4. Loops are projected onto the plane and triangulated **with holes** (outer loops CCW, holes CW →
   bridged → ear clipping). Collinear loop vertices are removed before clipping and **stitched
   back** afterwards, so caps share every boundary vertex with the side faces (no T-junctions).
   The positive cap faces `−n`, the negative cap is the same triangulation reversed.
5. `ConnectedComponents` splits each half by shared vertex indices, giving one mesh per physical
   piece. The U-shape cut through its arms yields 3 pieces.

Every triangle carries a **surface id**: 0–5 are original block faces (Minecraft `Direction`
order), ids ≥ `CUT_BASE` are cut surfaces keyed by a *cut serial*. UVs are stored per triangle
corner and interpolated along cut edges, so original texturing is preserved exactly. Caps get
planar UVs.

Verified by tests: 500 random arbitrary-angle cuts, each half a closed 2-manifold
(every directed edge matched by its reverse) with volume conserved to 1e-9; planes through
vertices, edges, grid seams and coplanar with faces; a ring whose cap has a hole; 3 successive cuts
→ 8 watertight pieces; analytic inertia tensor.

### Physics (`PhysicsWorld`)

- **State:** centre-of-mass position, orientation quaternion, linear and angular velocity. Mass and
  the full inertia tensor are computed **exactly from the mesh** (signed tetrahedra); each fragment
  is re-centred on its centre of mass. Cut pieces inherit `v + ω × r` from the parent.
- **Integration:** semi-implicit Euler, 4 sub-steps per server tick (1/80 s), in game time.
- **Collision proxy:** each fragment collides as the **convex hull** of its mesh, reduced to ≤ 48
  support points (k-DOP-style sampling). Collision cost is bounded no matter how detailed the
  render mesh gets.
- **World contacts:** hull vertices against the union of block collision boxes, pushed out through
  the least-penetrated box face whose outside is *free*. This avoids snagging on internal seams
  between adjacent blocks. Box corners and edge midpoints that poke into the hull add edge-on-face
  contacts.
- **Body–body contacts:** separating-axis test over both hulls' face normals for the normal; vertices
  of each hull inside the other as points; deepest-point fallback for edge–edge crossings.
- **Solver:** sequential impulses, Coulomb friction (two tangent directions), restitution with a
  velocity threshold, **speculative contacts** (anti-tunnelling margin that grows with speed), and
  **split-impulse** position correction (removes penetration without injecting energy).
- **Sleeping:** slow bodies sleep after 0.6 s. Sleepers are re-validated every 10 ticks and wake if
  their support disappears (verified in-game by removing the floor under a sleeping fragment).
- Fragments never break further on impact: there is no automatic shattering.

Tests check resting contact, toppling onto a face, restitution on/off, friction stopping distance
vs. the analytic value, no snagging on block seams, angular momentum in free flight, two cut halves
settling without interpenetration, and energy never increasing.

### Server authority and networking

- One `PhysicsWorld` per `ServerLevel`, stepped in `LevelTickEvent.Post`. The server owns
  positions, orientations, velocities, thermal state and lifetimes. Clients never simulate.
- **Spawn:** `FragmentEntity` implements NeoForge's `IEntityWithComplexSpawn`. The spawn data
  carries the centre-of-mass-local mesh (float positions, var-int indices), the material block
  state, the cut-serial → creation-time table, lifetime and initial pose. A U-shape is well under
  8 KB.
- **State stream:** `FragmentStatePayload` (pose + server game time) goes to tracking players every
  tick while awake, once on falling asleep, and as a slow keyframe while asleep.
- **Client interpolation:** `StateBuffer` keeps snapshots keyed by server game time and samples
  `clientGameTime + partialTick − 1.5 ticks` (lerp position, slerp orientation), so rendering is
  smooth across packet jitter. Vanilla movement packets are ignored (`lerpTo` is a no-op).

### Thermal surfaces

The server records the game time of each cut (`cutTimes`) and exposes the authoritative heat
(`FragmentEntity.maxHeat()`). Clients receive the same table plus `coolSeconds` and evaluate
`ThermalModel.heat(age)`. Because game time is synchronised, this is the same value the server has
**without per-tick heat packets**. A cut cools over the configured 6.5 s (range 5–8 s by design;
configurable).

**Glow style** (`core/fragment/GlowStyle`, client config `glowStyle`):

- **NEON** (default) works like a lightsaber cut:
  - The cut face burns **white** for the first ~3.4 s inside a **neon-red** halo, and the light it
    casts is neon red.
  - The face then turns neon red, still at full brightness, and finally collapses through dim
    crimson to charred black by ~6.5 s.
  - Brightness holds at maximum for most of the cooling time (`emission`), and the centre's
    whiteness is a separate curve (`whiteness`).
- **BLACKBODY** is physically based incandescence (`Incandescence`):
  - Heat maps to 1750 K → 750 K. The colour is Planck's law integrated against the CIE 1931
    colour-matching functions, converted to sRGB.
  - Brightness is log-compressed visible luminance. The cut goes yellow-orange → deep red and stops
    glowing near the Draper point (~800 K).

On top of the face itself, two extra layers carry the glow:

- **Halo.** A soft camera-facing additive halo, red with a white inner core, stands in for bloom
  without a shader pack.
- **Coloured light splash** (`LightSplashRenderer`, math in `core/lighting/ColoredSplash`).
  Minecraft's lightmap has a single, colourless block-light channel, so the light cast by
  `DynamicLights` (below) cannot be red by itself. The splash adds the glow colour onto the exposed
  faces of nearby full blocks, with quadratic falloff and Lambert's cosine, the way vanilla draws
  entity shadows. That is what turns the ground red.

### Dynamic lighting (shader-compatible)

Hot cuts emit **real light into the world**: the ground, blocks, mobs and players near a fresh cut are lit, and that
light dims and disappears as it cools.

- **Light sources** (`client/DynamicLights`, math in `core/lighting/LightField`). Every client
  tick, each fragment with a glowing cut becomes a point light.
  - It sits at the area-weighted centroid of its cut faces (`CutSurfaceStats`).
  - Its luminance is 15 × emission × a size factor, so a sliver does not light a room. Overlapping
    lights take the maximum.
  - Falloff is one level per block, like vanilla block light.
  - Everything is derived from the server-synchronised heat, so every client sees the same light.
- **Hooks.** The light goes into the **lightmap coordinate** of each vertex through two small
  MixinExtras `@ModifyReturnValue` mixins:
  - `LevelRenderer.getLightColor(BlockAndTintGetter, BlockState, BlockPos)`. Vanilla chunk meshing,
    NeoForge's quad lighters, **Sodium's `LightDataAccess`** (checked in the Sodium 0.6 and 0.8
    sources for 1.21.1), block entities and particles all call it.
  - `EntityRenderer.getBlockLightLevel`, for entities.
- **Why this works with shader packs.** Packs read block light from the lightmap coordinate, so an
  Iris pack lights these surfaces with its own block-light model, the same as for a torch. Iris
  needs Sodium, and Sodium's mesher calls the hooked method.
- **Chunk rebuilds.** Chunk meshes bake light, so a section is rebuilt only when a light that
  reaches it appears, crosses a block boundary, changes integer level or goes out.
  - Sources snap to block centres with integer levels, so each rebuild sees the field it was
    scheduled for.
  - Rebuilds go through `LevelRenderer.setSectionDirty`, which Sodium redirects to its own renderer.
  - The field is immutable and published through a volatile reference, so chunk-builder worker
    threads read it without locks.
- **The cut surface itself** is drawn physically: charred rock that reflects scene light like
  anything else, plus an **additive emission layer** in the black-body colour.
  - That layer uses `RenderType.eyes`, which Iris routes to the pack's emissive *spider-eyes*
    program (full-bright, so it blooms in packs with bloom).
  - The glow texture also ships a **LabPBR** specular map (`cut_surface_glow_s.png`, emission in
    alpha) and the charred texture a non-emissive one. Iris loads `_s` maps for plain entity
    textures (checked in its 1.21.1 `SimplePBRLoader`), so PBR packs see real emission.
  - The cut triangles are submitted as degenerate quads. Iris computes their normals and tangents
    correctly: it uses the diagonals and the first three vertices.
- **Client config** (`physicssaber-client.toml`), lighting:
  - `dynamicLights` (on/off) and `intensity` (0–2).
  - `maxSources`: the brightest lights win; default 48.
  - `emissiveOverlay`: with the overlay off, the glow is folded into the cut colour and drawn self-lit.
  - `glowStyle`, `glowHalo` and `coloredLight`.

### Cut effects and impact frames

Every cut is announced to nearby players (within 96 blocks) by one small `CutFxPayload` from the server
(`server/CutFx`). It carries the centre, normal, sweep direction and radius of the cut cross-section,
so the effects line up exactly with the authoritative cut. The client (`client/fx`) then plays the
effects in one of two styles (`effectStyle`).

#### Sprites (default)

Hand-drawn sprite sheets in `art/fx/`, each a strip of 8 frames of 256x256, played as flipbooks on
camera-facing quads (`SpriteFxRenderer`). Each sprite is turned so that its main line runs along the
cut as seen on screen (the projected sweep direction).

| Sprite | Used for | Placement | Plays over |
|---|---|---|---|
| `burst_cross` | starburst when the cut is within 22.5° of horizontal or vertical on screen | long arm along the cut | 8 ticks |
| `burst_diagonal` | starburst for diagonal cuts | slash line along the cut | 8 ticks |
| `crescent` | slash trail | chord along the cut, bowing the way the cut plane bows on screen | 10 ticks |
| `slash_line` | the cut line; also kept for merged cuts, so every plane shows | along the cut | 8 ticks (frame 0 blank) |
| `flash` | expanding red ring with a white-hot centre | centred | 7 ticks |
| `sparks` | spark spray | fans toward world up on screen, mirrored by seed | 10 ticks |

The screen impact frame (below) is drawn as before. A few physical sparks, which bounce off blocks,
and the smoke are added in 3D.

How the sprites are drawn:
- **Two passes per sprite.**
  - The original sheet is drawn alpha-blended through `RenderType.entityTranslucent`. This keeps the
    black ink strokes, which read on bright daylight backgrounds.
  - A premultiplied copy (`*_glow.png`) is added through `RenderType.eyes` at 0.6 strength. This
    makes the red and white glow at night, and shader packs treat it as emissive, so it blooms. Black
    adds nothing in this pass.
- **Texture preparation.**
  - `tools/import_fx_sprites.py` bleeds colour into transparent pixels so that smooth filtering
    (`.png.mcmeta` `blur`) leaves no dark fringes.
  - Anchors, main-line angles and line lengths were measured from the drawings and are listed in
    `FxSprite`.
- **Layering.** The layers are pulled toward the camera by slightly different amounts, so they stack
  in a fixed order: crescent at the back, sparks in front.
- **Core maths.** Frame timing, choosing the smaller turn for line-like drawings, and the
  cross-versus-diagonal choice are in `core/fx/Flipbook` and are unit-tested.

#### Procedural

Geometry generated per cut, kept as the `PROCEDURAL` option:

| Effect | What it is | Duration |
|---|---|---|
| **Screen impact frame** (`ImpactFrameOverlay`, both styles) | The whole frame darkens and is struck by thin red streaks radiating from the impact, plus one white-cored streak across the screen along the cut. Only the strongest impact on screen gets one; it weakens with distance. | held ~1 tick, gone by 3 |
| **Impact starburst** | Camera-facing sharp spikes: a long pair along the slash, a cross pair, short seeded secondaries. Red with white cores, with a white flash and black ink spikes. | 7 ticks |
| **Slash trail** | A tapered crescent along the cut, neon red with a white core, drawn along its length in 1.5 ticks and flanked by black ink strokes. Its centreline lies in the cut plane and its width faces the camera. If the plane is seen edge-on, the bow turns toward the viewer so the crescent stays readable. | 10 ticks |
| **Sparks** | 14 velocity-stretched red streaks thrown out of the cut faces, with gravity and bounces off blocks. | 6–14 ticks |
| **Smoke** | 5 soft red-tinted puffs rising from the cut line. | ~1.5 s |

Details:

- **Clarity rules** from the effect sheet:
  - Particle counts are fixed and small.
  - Several planes cutting one block in the same tick share a single starburst, flash and screen frame
    (with sprites, also the crescent and spark spray; each plane keeps its thin cut line).
  - Everything is front-loaded, so the cut itself is readable within a quarter second.
- **Rendering.** Everything is drawn at `RenderLevelStageEvent.Stage.AFTER_PARTICLES`.
  - Additive parts use `RenderType.eyes`, which shader packs render as emissive, so they bloom.
  - The ink and smoke use `RenderType.entityTranslucent`.
  - The pure maths (crescent shape, spike pattern, timing curves) lives in `core/fx` and is unit-tested.
- **Config** (`[effects]`):
  - `cutEffects` turns everything off.
  - `effectStyle`: `SPRITES` (default) or `PROCEDURAL`. In the lab client use `-PeffectStyle=PROCEDURAL`.
  - `screenImpactFrame` turns off just the full-screen flash, for players sensitive to flashing.

### Fragment lifecycle

Fragments are temporary entities (`noSave()`). Lifetime starts at fragment creation, and every cut
creates new fragments. The volume classes (configurable in `physicssaber-server.toml`) are:

| Class | Volume (blocks³) | Default lifetime |
|---|---|---|
| small | ≤ 0.05 | 10 s |
| medium | ≤ 0.4 | 60 s |
| large | ≤ 8 | 5 min |
| huge | > 8 | 15 min (configurable, 0 = never) |

Fragments shrink away during their last 0.5 s. Pieces below `minVolume` are not simulated at all,
so there is no tiny debris. Lab test shapes are persistent until cut.

### Mining fragments and drops

Every fragment, including the static stubs left in a wall, can be broken into items.

- **Mining.** Hit a fragment with the right tool (pickaxe for stone, axe for wood, shovel for
  dirt). Each hit adds the tool's dig speed for the piece's main material (its largest share).
  That speed includes enchantments, Haste, Mining Fatigue and the wrong-tool penalty, and is scaled
  by the attack cooldown, so spam-clicking does little.
  - The piece breaks when the total reaches `hardness × miningEffort × volume^(2/3)`.
  - With the default `miningEffort = 6`, a one-block stone fragment takes 2 iron-pickaxe hits and
    5 wooden-pickaxe hits. An 8-block piece takes about 4 times as many hits.
  - Vanilla's block-breaking crack textures appear on the piece as it is mined, lined up with each
    of its blocks. Progress is forgotten 5 s after the last hit.
  - The tool loses durability as if it had mined the blocks.
  - Creative mode breaks a fragment with one hit and drops nothing.
  - A static stub stands in for world blocks, so it can only be mined where the player may build.
  - Pieces resting on a mined fragment wake up and fall.
- **Drops follow vanilla rules.** Loot tables, Fortune and Silk Touch apply, experience drops for
  ores, and blocks that need a tool (stone, ores) drop nothing without one. A mixed piece drops each
  of its materials.
- **Volume is conserved.** A piece drops its blocks in proportion to its volume. Fractions are
  banked per block type in each dimension, so two half-stone pieces give one cobblestone between
  them. Cutting a block into many pieces never multiplies its drops.
- **Expiry drops.** When a temporary fragment's lifetime runs out, it drops what its blocks would
  drop broken without a tool: stone gives cobblestone, glass gives nothing. You can turn this off
  with `dropOnExpire = false`.
- **Other attacks still push.** Arrows, mobs and other non-player attacks shove a fragment
  instead of mining it.

### Materials

Every triangle's surface id carries a **palette index**. Each fragment has a palette of block states:
one entry for lab shapes, one per block type for structure pieces.

- Original faces use their block's own **baked-model sprite for that face direction** and its
  **tint** (e.g. grass, leaves), with block-local UVs. The texture lines up exactly as it did on the
  block.
- Blocks in the translucent chunk layer (stained glass, ice) are drawn in a separate translucent pass.
- Cut faces use a charred grain texture plus the emissive layer described above.

### Structure cutting (Revision 0.6)

`core.structure` (pure Java, unit-tested) cuts structures; [the audit](docs/ARCHITECTURE_AUDIT.md),
section 3, has the full design.

1. **`StructureGrid`** samples a bounded region around the swing (reach + `structureMargin`) into one
   geometry: a rectilinear grid whose breakpoints are every block and box boundary. Cubes, slabs,
   stairs and walls therefore share conforming faces.
2. **`StructureCut`** splits only the crossed cells the blade is exposed to. It joins parts across
   faces without crossing the plane, then decides what is free:
   - a piece is **anchored** if it touches an uncuttable block, an unloaded chunk, an existing stub, or
     solid ground beyond the region;
   - otherwise it is **free**, but only if the cut actually separated it.
3. **`StructureMesher`** meshes each free piece and each stub. The mesh is closed and manifold, with
   no T-junctions; it carries per-face material, direction and UVs, and the cut serial on cut faces.
4. **`SaberCutService`** applies the result. It removes the blocks of free pieces (no drops), spawns
   one rigid body per free piece, and replaces the anchored part of each removed block with a static
   fragment, so blocks and fragments never coexist.

Blocks are classified (`BlockClassifier`) rather than assumed to be cubes:

| Kind | Blocks | Handling |
|---|---|---|
| Cut | solid and box-built blocks, leaves, glass | shape boxes become geometry |
| Obstacle: stops the blade and anchors | block entities (chests, signs, furnaces), redstone components, waterlogged blocks, unbreakable blocks, non-model or dynamic-shape blocks, shapes with more than 16 boxes | not cut |
| Passed through | air, fluids, plants | not geometry |

### Static fragments and persistence

- **Stubs** are static rigid bodies. They never move, other bodies rest on them, and players collide
  with their bounding box.
- Stubs, and pieces whose lifetime class never expires, use the saved entity type
  `persistent_fragment`. Its NBT holds the mesh, the palette as block-state NBT, the thermal state and
  the blocks it replaces.
- Temporary debris uses `fragment`, which is never saved.

---

## Verification performed

| What | How | Result |
|---|---|---|
| Geometry, physics, glow, light field, effect shapes, flipbooks | `./gradlew :core:test` | 69/69 pass |
| Structures and visibility (unit) | `StructureCutTest`, `VisibilityTest` | diagonal wall → one piece of 15 blocks, volume 12.5, cut area 5√2; three-layer wall cut only in front, nothing freed; occluded U arm kept; hidden wall cut once exposed; slit, coplanar cut, obstacle anchoring, floating platform, slabs + mixed materials, size limits |
| Standalone lab | `./gradlew :core:runLab` | cube → 4 pieces, U → 3 pieces, all watertight, volume exact, all asleep |
| In-game (server) | `./gradlew runGameTestServer` | 14/14 GameTests pass (see below) |
| Structure cut in the real client | `runLabClient -PlabScene=structure` | one swing: 15 blocks → one 8-block, four-material body and 12 stubs; piece slides off and rests |
| Mining in the real client | `runLabClient -PlabScene=mining` | a real `Player.attack` with an iron pickaxe mines the piece; cracks shown at stage 6; all 12 stubs mined in 1–3 hits each; stone and mossy bricks dropped, glass nothing; the piece falls once its stubs are gone |
| In-game (client render) | `./gradlew runLabClient` under Xvfb + Mesa | screenshots of the scripted scene |
| Dynamic lights | `runLabClient -PlabNight=true`, with and without `-PdynamicLights=false` | ground and blocks lit only with lights on; light gone after cooling (section rebuilds verified) |
| Cut effects | `runLabClient -PlabScene=fx -PlabShots=0,2,4,6,8,12`, night and day, plus the full scene; `-PeffectStyle=PROCEDURAL` once | sprites aligned with the cut, ink visible by day and glow by night, cross burst for the horizontal cut and diagonal burst for the diagonal one in the full scene, all cleared by ~0.6 s; procedural style still renders |

GameTests: cube → 2 bodies that settle on the floor and cool to black; U-shape → 3 bodies with
volumes 0.125/0.125/0.625; small fragments expire at exactly 10 s while cooling at 3.5 s; spawn
data round-trips mesh, material, lifetime and orientation; a sleeping fragment falls when the floor
under it is removed.
- A saber swing cuts the visible fragment and leaves the one hidden behind it.
- A diagonal swing through a 5×5 brick wall gives:
  - one intact 15-block body of volume 12.5;
  - exactly those 15 blocks removed;
  - 5 static half-block stubs;
  - the other 10 blocks untouched;
  - the piece slides off and rests on the floor.
- The same swing at a three-layer wall changes nothing.
- A glass/planks/bricks piece keeps its 3-material palette through spawn sync, and stubs survive NBT
  save and load.
- Mining:
  - an iron pickaxe breaks a one-block stone fragment in exactly 2 hits, with crack stage 6 after
    the first;
  - the break drops one cobblestone and costs one point of durability;
  - two half-block andesite pieces drop one andesite between them;
  - a bare hand is much slower than a pickaxe and gets nothing from deepslate;
  - an expiring oak-planks fragment leaves its plank;
  - creative mode breaks in one hit with no drops.

`runLabClient` is a development-only check. It joins a world named `lab` in `run/saves`
(generate one with `runServer` and `level-name=saves/lab`), stages a scene, cuts it, saves
screenshots to `run/screenshots/` and exits. It does nothing unless
`-Dphysicssaber.autopilot=true` is set.

---

## Known limitations

- **Non-convex pieces collide as their convex hull.** An L-shaped fragment cannot nest into
  concave spaces. Next step: convex decomposition (V-HACD-style) into a compound of hulls.
- **Contact generation is vertex-based plus SAT face axes.** Edge–edge contacts between two
  fragments use a single fallback point, and there is no contact caching or warm starting, so tall
  stacks of fragments are less stable than in a production engine.
- **Players and mobs collide only with static stubs**, using their bounding box. Moving fragments
  collide with blocks and each other; players mine them.
- **Temporary fragments are not saved.** They vanish on chunk unload or server restart, which is
  consistent with them being temporary. Stubs and never-expiring pieces are saved.
- **Structure geometry comes from block outline shapes.** It is exact for cubes and box-built blocks.
  A modded block whose model differs from its shape gets its sprites on the shape's faces.
- **Exposure is decided per grid cell** (at most one block, or part of one), from one exact eye ray
  through the cell's section, so a partly visible cell counts as wholly visible or wholly hidden.
- **A cut that frees nothing leaves no mark.** Slits and scars in anchored geometry are not recorded
  in the world.
- **Structures larger than the extraction region** (reach + `structureMargin`) are treated as
  anchored where they cross the region boundary.
- **Material volume is exact for structure pieces.** When a mixed-material fragment is cut again,
  each child gets the parent's material proportions, not its own exact mix. Volume is still
  conserved overall, and single-material pieces are exact. Re-cut faces are tagged with the first
  material; this doesn't show, because every cut face uses the same charred texture.
- **Drop fractions are kept in memory.** Up to one block's worth per block type can be lost when
  the server stops. There is no `BlockEvent.BreakEvent` for mining fragments: claim-protection mods
  are respected only through `mayBuild` and spawn protection.
- **Spawn data is a single payload.** Meshes are capped at 65 536 triangles. Very large multi-block
  fragments (phase 5) will need chunked or streamed geometry.
- **The state stream is per-entity, not batched**, and positions are not quantised. Fine for dozens
  of fragments; batching and delta compression come later.
- **Materials:** one sprite per face direction and block-local UVs. This matches vanilla for full and
  box-built models; multi-texture faces on sculpted models are approximated.
- **Dynamic light is not occluded.** It is a Euclidean falloff and passes through walls, as in
  LambDynamicLights-style mods. The red tint is an additive splash on nearby full blocks.
  - The lightmap itself has no colour, so in its outer ring the light reads as the normal warm
    block-light colour.
  - Non-full blocks (slabs, plants) get the brightness but not the tint.
- **Cut effects follow the swing**: the weapon passes its real travel direction to `CutFx.emit`. Lab
  cuts still sweep "down along the cut plane".
- **Effect sprites are flat billboards.** They always face the camera and are only turned to follow
  the cut on screen, so they do not foreshorten with the cut plane. Entity textures have no mipmaps,
  so thin lines can shimmer on very distant cuts.
- **Not yet tested with real Sodium/Iris jars.** They are distributed through Modrinth/CurseForge,
  which this build environment cannot reach. Compatibility rests on reading their 1.21.1 source
  (Sodium `LightDataAccess` and section-dirty overwrites, Iris `ShaderKey` eyes mapping, PBR loader
  and tangent code). It should be confirmed in a real install with a shader pack (e.g. Complementary
  or BSL).
- If another dynamic-lights mod is installed, both raise the same lightmap value. They combine by
  maximum, which is harmless.
- Sleeping is per body (no islands).
