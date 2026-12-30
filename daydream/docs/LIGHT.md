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
| The camera | The place is drawn into its own picture, then bent, exposed, coloured and given static on the way to the screen. Words stay sharp | `lens.gd`, `lens.gdshader` |

## Settings

| | LOW | MEDIUM | HIGH | ULTRA |
|---|---|---|---|---|
| Most dots drawn | 1.15 M | 1.45 M | 2.6 M | 4.6 M |
| Edges smoothed (MSAA) | 2x | 2x | 4x | 4x |
| Fisheye, static, film colours | yes | yes | yes | yes |
| Glow, slow exposure, colour fringe | | yes | yes | yes |
| Reflections, relief, wet stone, window glass | | yes | yes | yes |
| Sunbeams | | yes | yes | yes |
| Specks | 0 | 90 | 170 | 300 |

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
