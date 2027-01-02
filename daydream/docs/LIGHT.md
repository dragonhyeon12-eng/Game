# How SOLAS 0:37 is drawn

The aim is in [BRIEF.md](BRIEF.md). This is what does it, and where it takes a shortcut.

| What you see | How | Where |
|---|---|---|
| Light that bounces | Path-traced in Blender, once, day and evening, and kept as pictures | `tools/bake/` |
| Materials | A second picture per model: how rough, how metal, how much sun falls there. Relief and smears up close | `*_surf.png`, `baked.gdshader` |
| Sunbeams | Seen from the sun, the line from your eye to a surface is a straight line across the wall, and the windows are plain shapes on it. So each pixel works out exactly how much of its line is in the sun: no steps, no speckle, clean edges | `air.gdshaderinc` |
| Sun and shade | What the sun reaches is made brighter and warmer than the picture says, and the rest cooler and darker | `baked.gdshader` (`sunlit`) |
| Reflections | An all-round picture of the room, bent to fit its walls. Blurrier on rough things and thin tubes | `around.gdshaderinc` |
| Tiles, and lines under water | Drawn, not baked, so they're sharp up close and fade evenly far off. Under water each line is shown where the ripples bend it to | `baked.gdshader` (`tiles`, `vault`, `under`) |
| Slots of light in the pool | The White Baths' windows are evenly spaced, so where a reflection lands on one is worked out rather than looked up | `mirror.gdshader` (`slots`) |
| Trees going by, cloud shadows, wind | One moving pattern each, slow and soft | `air.gdshaderinc`, `common.gdshaderinc`, `ground.gdshaderinc` |
| Dust and pollen | One draw. Indoors a speck shows only in a sunbeam | `motes.gdshader` |
| Fog you walk through | Sixteen sheets going away from the eye, drawn small, each lit by the lamps, the sun and the torch near it, then added up from the eye outwards. Every surface looks itself up in that, so fog in front of a thing and behind it come out right. Indoors it takes its brightness from the floor under it (a small picture, made beforehand); inside a train there is none | `tools/bake/airlight.py`, `vapour.gd`, `vapour.gdshader`, `vapour_sum.gdshader`, `in_air` in `common.gdshaderinc` |
| Signs, bulbs, candles, street lamps | What shines is brighter than white. A tool finds every shining thing in a place beforehand; the four nearest light and glint on what's round them while you play | `tools/bake/embers.py`, `ember_lit`, `ember_glint` in `common.gdshaderinc` |
| Glow | Only what's really brighter than white. Halved in size again and again, and added back up | `lens_bright.gdshader`, `lens_blur.gdshader` |
| Film colours | The ACES curve, then a balance for low, middle and high tones in every place, with the saturation held back. The curve turns strong blues violet, so blue light is turned back a little first, and the whole look is only laid on two thirds of the way | `lens.gdshader`, `film` in each place |
| Still water | The place once more, from an eye as far under the surface as you're over it; whatever's under the water is cut off at the surface | `upside.gd`, `planar.gdshaderinc`, `over_water` in `common.gdshaderinc` |
| Rings in the shallows | Drawn into a small map round you, which the water takes its slopes from | `vapour.gd`, `vapour_sum.gdshader` |
| Wet ground | Two shines, the damp floor's wide one and the pool's narrow one, each by how much of it there is | `block.gdshader` |
| Leaves, paper, tickets, twigs, grit | One small shape drawn hundreds of times. The graphics chip picks each one's place, turn, size and kind from its number, in a square that goes with you, and looks up how high the floor is there, what it's made of and where its light is | `litter.gd`, `litter.gdshader`, `tools/bake/floors.py` |
| The worked-out light | Smoothed by a hair and then kept without loss: kept with loss, dim walls came out in coloured squares | `tools/bake/calm.py`, `tools/imports.py` |
| A hall with no end | Behind the last thing you can see there's a ball of the same air, as thick as it is that far off, so there's no edge to it | `behind.gdshader` |
| The eye | The place is drawn into its own picture, then bent, exposed, coloured and sometimes made soft and grainy on the way to the screen. Words stay sharp | `lens.gd`, `lens.gdshader` |

## Settings

| | LOW | MEDIUM | HIGH | ULTRA |
|---|---|---|---|---|
| Most dots drawn | 1.15 M | 1.45 M | 2.6 M | 4.6 M |
| Edges smoothed (MSAA) | 2x | 2x | 4x | 4x |
| Fisheye, soft grainy moments, film colours | yes | yes | yes | yes |
| Glow, slow exposure, colour fringe | | yes | yes | yes |
| Reflections, relief, wet stone, window glass | | yes | yes | yes |
| Sunbeams | | yes | yes | yes |
| Specks | 0 | 90 | 170 | 300 |
| Fog with a body, rings in the water, small lamps | | yes | finer | finer |
| Water showing what's above it | | room only | yes | yes |
| Things lying about | | half | all | more |

AUTO starts at MEDIUM in a browser and HIGH elsewhere. Under 46 frames a second it draws fewer dots, then drops a setting; under 30 it goes straight to LOW.

## Shortcuts, plainly

- Bounced light doesn't change while you play, apart from the slow blend from day to evening. Real-time GI (SDFGI, VoxelGI) needs a renderer browsers don't have.
- Reflections show the room, not you, the boats or the flowers. The chair and the boats have their own upside-down twins.
- The Terrace has sun and haze but no separate beams between its slats.
- A tree's shade is one soft pattern, not the shape of the tree you can see out of the window.

## Cost

Frame time against 1.2, in software rendering at a quarter of an iPad's dots, so only the comparison means anything:

| ms | train | pool | cloud room | terrace | hill |
|---|---|---|---|---|---|
| 1.2 | 79 | 34 | 32 | 56 | 130 |
| 1.4 LOW | 69 | 27 | 22 | 45 | 120 |
| 1.4 MEDIUM | 112 | 45 | 36 | 63 | 153 |
| 1.4 HIGH | 154 | 68 | 54 | 86 | 190 |

It hasn't been measured on a real tablet.

The two stops added in 1.5, measured the same way on another day (the machine was a little slower or faster, so compare along a row, not with the table above):

| ms | train | pool | terrace | White Baths | Sunset Roof |
|---|---|---|---|---|---|
| LOW | 75 | 30 | 49 | 32 | 58 |
| MEDIUM | 120 | 49 | 68 | 57 | 78 |

What the new light of 3.4 and 3.5.1 costs (3.3, then 3.5.1; the middle one of fifty frames, twice each, turn about):

| ms | Suburbia | pool | High Wires | Shopping District | After Closing |
|---|---|---|---|---|---|
| LOW | 99, 99 | 26, 27 | 119, 124 | | |
| MEDIUM | 103, 106 | 40, 43 | 127, 149 | | |
| HIGH | 108, 115 | 42, 50 | 139, 158 | 261, 294 | 168, 193 |

## Dark water

- `dark_water.gdshader`: a room's water turns into the big one's over the last metres before a doorway (`door`, `door_now`, `door_tint`, `door_body`, `door_swell`), so where the two meet they're the same.
- The torch lies on it twice: a sheen in the water itself, and the global `thrown` (how high the water is, how much comes back), which `torchlit()` takes as a second lamp as far under the water as yours is over it. `place.gd` only sets it when the torch does land on water.
- Under it: `murk` in `film`, `sunk` in `vapour`, and the haze. `tools/look.gd` only shows those with `under*1`.
- `abyss.gdshader`: walls that go on down. The hall's floor (`_dry()` in `drowned.gd`) is only there after the last chain.

## Finishing a place, and sending it

- `tools/loose.py` lists what touches nothing (`BOX=x0,x1,z0,z1` looks at a part of a big place). `tools/bake/reach.py` takes torn cables up to what's over them, or over to the nearest edge.
- `tools/web/cut.py` cuts the game's data where its contents say, and names each piece after what's in it. A piece that hasn't changed keeps its name, so an update only brings the ones that have.
