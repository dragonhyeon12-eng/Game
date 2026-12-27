# How DREAM PROTOCOL is drawn

The aim is a real, empty building that somebody has photographed. This says what is used to get there, what each graphics setting does, and
where something is a stand-in for the real thing. The game runs on two renderers, and that decides a lot:

- **Desktop**: Godot's Forward+ (Vulkan, Direct3D 12, Metal).
- **Browser, phones, tablets**: the Compatibility renderer (WebGL 2). It has no compute shaders, no volumetric fog, no screen-space
  reflections, and lights any one thing with four lamps at most. What it can't do, it isn't asked to do.

## The four settings

| | LOW | MEDIUM | HIGH | ULTRA |
|---|---|---|---|---|
| Default on | browser, phones, tablets | | desktop | |
| Surfaces | one layer of dirt, one projection | all layers: smears, scratches, runs, soft joins | same | same |
| Lamps | painted map | browser: painted map. Desktop: worked out per pixel | same | same |
| Lamp shadows | walls stop the light in the map | desktop: the lamps built to have them | + the 3 nearest, soft-edged | + the 6 nearest |
| Shadow map size | 1024 | 2048 | 4096 | 4096, best filter |
| Shade in corners | room plan | + SSAO | same | + SSIL |
| Lamps in the floor | room plan | same | same | + SSR |
| Puddles, pools | the lamps only | true mirror, 256 px, every 3rd frame, within 10 m | 448 px, every 2nd, 16 m | 768 px, every frame, 24 m |
| Air | haze lit by the lamp map | same (browser) or plain fog (desktop) | volumetric fog (desktop) | finer volumetric fog |
| Dust | 36 specks | 70 | 120 | 200 |
| Bloom | as each area sets it | held back: lamps and screens only | same | same |
| Lens | vignette, grain | + colour fringe | + a faint streak off bright lamps | same, a little stronger |
| Motion blur | none | none | desktop: moving things, 8 samples | 14 samples |
| Bounced light | none | none | none | SDFGI (desktop) |
| Edges | none | as set | as set | 2x MSAA + TAA |

All of it is in `scripts/autoload/settings.gd` (`apply()`) and `Zone.apply_tier()` in `scripts/world/zone.gd`. Changing the setting changes light and
lens at once; the surfaces change with the next area.

## The techniques

**Surfaces** (`scripts/render/look.gdshaderinc`; put on by `fast_look.gd`). Every plain material in the game is swapped for one shared shader: colour,
relief and roughness, then wear. Blotches at the size of a room, dirt from the floor up, dust on what faces up, smears in the shine, scratches, runs
down walls, worn edges. The wear is one tiling picture (`tools/textures/weather.py`) read at sizes that don't line up, so it doesn't visibly repeat; copies of
a model each start somewhere else on it. The stains that used to be in the textures, and did repeat, were taken out. `Zone.age()` says how neglected an area is.
*Shortcuts:* worn, rounded edges bend the light only; the outline stays straight. Skirting boards (`Zone.skirting()`) are drawn on the wall and have no thickness.

**Clearcoat.** Varnish and enamel keep their coat as a second highlight from MEDIUM up.

**The room plan** (`room_map.gd`). A 64 m floor plan round you: walls, floor and ceiling heights, furniture, lamps. One small picture painted as you move, nothing
per frame. Surfaces read contact shade and the lamps overhead from it. *Shortcut:* it's a plan. A sloping ceiling counts as a flat one, and only lamps show in dry floors.

**Painted lamps** (`lamp_bake.gd`). All the lamps round you, up to 160, painted into a light map with their direction. Now used on every setting in the browser, and
walls block it. *Shortcut:* 30% of the light still gets round a wall, for the bounce that isn't worked out. Flickering lamps shine for real instead.

**Planar reflections** (`mirror.gd`, `wet.gdshaderinc`). The room is drawn a second time from under the water, through the exact patch of surface you see, so it's a true
mirror image and not a screen-space guess. Only the nearest water gets it. *Limits:* the reflected room has no lamp shadows, and when it isn't drawn every
frame it can lag slightly behind you.

**Ripples** (`tools/textures/ripples.py`). Two copies of a small wave relief sliding across each other; some puddles have a drip.

**Interior mapping** (`interior.gdshaderinc`). House fronts, shops, glass towers and the falling city have rooms behind the glass that shift properly as you pass. *Shortcut:* they
are boxes with painted walls and one flat piece of furniture. There's nothing in there.

**Screens** (`crt.gdshader`). Televisions have a bulging tube, scan lines, colour stripes close up and a rolling band. The static slows right down with the
flashing-lights safety setting on.

**Tone.** One curve, AgX, for every area but the two made of pure light (DESTINATION, the fall), with exposure set again for each. Lamps go pale as they do on
film, instead of clipping to flat white.

**Lamp colour.** No two tubes match: some a little green, some pink, the same one always the same.

**Motion blur** (`motion_blur.gd`, `.glsl`; desktop, HIGH up). A compute shader. Only what moves by itself smears. Turning your head doesn't blur the world, but for a trace at
the far edges, which goes when "Camera jolts" is off in Settings. Your own hands stay sharp.

**Subsurface scattering.** The player's skin, desktop only. Nothing else in the game is made of anything that would need it.

## What it costs

Measured with old and new running side by side on a software renderer (so it's a comparison, not a frame rate), same spots, fixed draw distance:

| LOW, against Update 23 | |
|---|---|
| THE DEEP | -3% to +10% |
| Tenement, bedroom, Backrooms | -2% to +1% |
| ABOVE, THE CITY, THE PATTERN, OPEN SPACE, THE PLACE WE REMEMBER | +4% to +9% |
| COMPRESSION, the abyss, solitary | +4% to +8% |
| STILL LIFE's car park (every tube has its own light now) | +4% to +14% |
| The resting rooms (sunlit, polished boards; still among the lighter areas) | +26% |

That's about 6% on average. For the first second or so after arriving an area costs several times this, as it did in Update 23.

Draw calls are the same to within one or two. Because it's nearly all per pixel, `Settings.WEB_PIXELS` came down from 1.25 to 1.15 million to pay for it. MEDIUM costs clearly more
than LOW: a mirror draws the room twice, so draw calls can double or treble next to water. It has not been timed on a real phone, tablet or graphics card.

## What has been checked

Every area was photographed on LOW, most on MEDIUM. HIGH was run in STILL LIFE, THE BACKROOMS, THE QUIET, THE DEEP and COMPRESSION, ULTRA in THE DEEP, THE CITY and THE PATTERN, all on a software
renderer: no shader errors, but nothing is known yet about frame rates on a real graphics card. The other areas haven't been seen on HIGH or ULTRA.
The engine can lock up if it's told to quit while it is still preparing shaders (older than this overhaul). `Game.quit_game()` waits for that; closing the window with its own X doesn't.

## What isn't here, and why

- **Volumetric fog, light shafts through it, SSR, SSIL, SDFGI, soft lamp shadows and motion blur in the browser.** WebGL 2 can't. The haze there is one look at the lamp map along
  the line of sight: it glows near lamps but throws no shafts.
- **Interior mapping, puddles and the wear are not simulations.** They're chosen to look right and be cheap.
- **Ray tracing.** Not used on any setting.

## Files

New: everything in `scripts/render/` named `look`, `rich*`, `room_*`, `wet`, `puddle`, `mirror`, `interior`, `window`, `crt`, `dust`, `lamp_shadows`, `motion_blur`; `assets/surface/`;
`models/textures/*/*_nr.png` (relief and roughness in one picture); `tools/textures/`.
Changed: `fast*`, `fast_look`, `static_batch`, `lamp_bake*`, `lamp_map` in `scripts/render/`; `settings.gd`, `hud.gd`, `post.gdshader`, `props.gd`, `models.gd`, `fp_hands.gd`,
`mannequin.gd`; `zone.gd` and the areas in `scripts/world/` (lighting, puddles, screens); the water, tower and paving shaders there.
Removed: `fast.gdshaderinc` (its work is in `look`), and the separate `*_nor_gl.png` / `*_rough.png` in `models/textures/` (packed into `*_nr.png`; the originals are in
git history, and a texture set you drop in under the old names still works).
