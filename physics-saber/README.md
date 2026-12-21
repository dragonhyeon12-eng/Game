# PHYSICS SABER — Prototype 0.1: Geometry Laboratory

A Minecraft mod (NeoForge **1.21.1**, Java **21**, Gradle) that introduces genuine geometry
separation and rigid-body physics. Cutting a body produces **one independent rigid-body entity per
disconnected piece**, with the newly exposed surfaces reconstructed and glowing red-hot. No particle
debris, no automatic shattering.

This first deliverable is the *geometry laboratory*: test cubes and shapes, arbitrary cutting
planes, watertight mesh separation, connected-component detection and server-authoritative rigid
bodies. The lightsaber weapon is intentionally **not** implemented yet.

| Versions (from the official NeoForge 1.21.1 ModDevGradle MDK) | |
|---|---|
| Minecraft | 1.21.1 |
| NeoForge | 21.1.268 |
| ModDevGradle | 2.0.151 |
| Gradle (wrapper) | 9.2.1 |
| Java | 21 |

![In-game: stone, grass, planks and a stone-brick U-shape cut into rigid bodies; cut faces cool from red-hot to black](docs/images/ingame_cuts.png)

*Real NeoForge client (headless, Mesa software rendering), captured by the `labClient` autopilot.
Original block textures and grass tint are preserved on every piece. Exposed faces glow and cool
to black. (The specks on the horizon are horses from world generation.)*

| Standalone lab (no Minecraft): cube, two arbitrary cuts → 4 bodies | U-shape, one cut → 3 connected components |
|---|---|
| ![lab cube](docs/images/lab_cube.png) | ![lab U-shape](docs/images/lab_ushape.png) |

---

## Quick start

```bash
./gradlew :core:test          # 18 unit tests: geometry + physics, no Minecraft needed
./gradlew :core:runLab        # standalone lab: writes OBJ + PNG previews to lab-output/
./gradlew runGameTestServer   # 5 in-game tests on a headless NeoForge server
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

---

## Project layout

```
physics-saber/
├── core/                      Pure Java (no Minecraft). Separate Gradle project, unit-tested.
│   └── dev/physicssaber/core/
│       ├── math/              Vector3, Quaternion, Matrix3
│       ├── geometry/          TriMesh, MeshSlicer, PolygonTriangulator, ConnectedComponents,
│       │                      MassProperties, MeshValidation, TestShapes, SurfaceIds, ObjWriter
│       ├── collision/         ConvexHull (collision proxy), Aabb, StaticWorld, VoxelSetWorld
│       ├── physics/           RigidBody, PhysicsWorld (solver), ContactGenerator, PhysicsSettings
│       ├── fragment/          FragmentShape, Cutter, ThermalModel, LifetimePolicy
│       └── lab/               GeometryLab (headless CLI) + SoftwareRenderer
└── src/main/java/dev/physicssaber/    The NeoForge mod
    ├── PhysicsSaber.java              Common entrypoint (registries, config, events)
    ├── entity/                        FragmentEntity, StateBuffer (client interpolation)
    ├── server/                        ServerPhysics (per-level world), LevelStaticWorld (block adapter)
    ├── network/                       FragmentStatePayload, MeshCodec, ModNetwork
    ├── client/                        FragmentRenderer, PhysicsSaberClient, payload handlers
    ├── lab/                           /saberlab commands, LabOps, dev-only autopilot
    ├── config/                        SaberConfig (server config)
    └── gametest/                      FragmentGameTests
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
**without per-tick heat packets**. Fresh cuts render bright red-orange and self-lit (block light
raised to 15 × heat), then fade through deep red to charred black over the configured 6.5 s
(range 5–8 s by design; configurable).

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

### Materials (groundwork for phase 5)

Original faces use the material block's own **baked-model sprites per face direction** and its
**tint** (e.g. grass), with the mesh's preserved per-corner UVs mapped into the sprite. Stone,
grass, planks and bricks work for full-cube models. Cut faces use a neutral grain texture coloured
by heat.

---

## Verification performed

| What | How | Result |
|---|---|---|
| Geometry + physics | `./gradlew :core:test` | 18/18 pass |
| Standalone lab | `./gradlew :core:runLab` | cube → 4 pieces, U → 3 pieces, all watertight, volume exact, all asleep |
| In-game (server) | `./gradlew runGameTestServer` | 5/5 GameTests pass (see below) |
| In-game (client render) | `./gradlew runLabClient` under Xvfb + Mesa | screenshots of the scripted scene |

GameTests: cube → 2 bodies that settle on the floor and cool to black; U-shape → 3 bodies with
volumes 0.125/0.125/0.625; small fragments expire at exactly 10 s while cooling at 3.5 s; spawn
data round-trips mesh, material, lifetime and orientation; a sleeping fragment falls when the floor
under it is removed.

`runLabClient` is a development-only check. It joins a world named `lab` in `run/saves`
(generate one with `runServer` and `level-name=saves/lab`), stages a scene, cuts it, saves
screenshots to `run/screenshots/` and exits. It does nothing unless
`-Dphysicssaber.autopilot=true` is set.

---

## Known limitations (prototype 0.1)

- **Non-convex pieces collide as their convex hull.** An L-shaped fragment cannot nest into
  concave spaces. Next step: convex decomposition (V-HACD-style) into a compound of hulls.
- **Contact generation is vertex-based plus SAT face axes.** Edge–edge contacts between two
  fragments use a single fallback point, and there is no contact caching or warm starting, so tall
  stacks of fragments are less stable than in a production engine.
- **No player or mob collision with fragments yet.** Fragments collide with blocks and each other;
  players can punch them. Entity pushing is planned with the weapon work.
- **Fragments are not saved.** They vanish on chunk unload or server restart, which is consistent
  with them being temporary.
- **Spawn data is a single payload.** Meshes are capped at 65 536 triangles. Very large multi-block
  fragments (phase 5) will need chunked or streamed geometry.
- **The state stream is per-entity, not batched**, and positions are not quantised. Fine for dozens
  of fragments; batching and delta compression come later.
- **Materials:** only full-cube block models are mapped (one sprite per face, 0–1 UVs). Glass,
  leaves and other translucent or non-cube models (phase 5) need their real model quads as input
  geometry plus translucent/cutout render passes, and leaves need special handling.
- **Thermal glow** is vertex-colour plus raised light in the entity solid pipeline, so directional
  shading still darkens some faces slightly. No bloom, and no light emitted into the world.
- Sleeping is per body (no islands).
