# SOLAS 0:37: the look

*The rendering brief, rewritten for this game. The first version was written for horror; this one is for a kind dream somebody once filmed.*

I want a full visual overhaul of SOLAS 0:37. It should look like real light, in real rooms, seen through an old camera: warm, hazy, a little soft at the edges, quietly unreal.

This isn't a texture-resolution upgrade. Materials, light, air, reflections and the camera have to work as one picture.

**First** look at what's there: the places, their baked light, the shaders, how it runs in a browser. **Keep** the stops, the flowers people have already grown, the walk, the breathing, the story and the music. It must stay smooth on an iPad in a browser; anything that can't isn't worth having.

## 1. Materials
Every surface says what it's made of: how rough it is, whether it's metal, its fine relief. Bake that beside the light.
- Painted plaster, stone and tile, moulded plastic seats, enamelled doors, brushed steel, cane, asphalt, glass, still water, wet stone.
- Used, not dirty: sun-faded, hand-polished, a little uneven. No grime, no rust for effect.
- Nothing perfectly clean, flat or one colour.

## 2. Light from light
All bounced light stays path-traced ahead of time (Blender's Cycles). That's better than SDFGI or VoxelGI could do while the game runs, and it costs nothing on a tablet. What moves has to answer to it: when a tree goes past the train, the sun on the seats dims with it.

## 3. Air
Sunbeams through the train's windows, the pool's arches, the wide window above the clouds. Worked out along the line of sight from the real openings, so they're exact from any angle. Never flat, see-through cones. Dust and pollen that only show where the sun catches them. Haze that warms toward the sun. Thickness and brightness set apart from each other, for each place.

## 4. Shade
Soft edges, shade where things touch (baked). Leaves, passing trees and clouds throw shadows that move slowly.

## 5. Reflections
Plastic, steel, varnish, tile, window glass, wet stone and water each reflect in their own way, from pictures taken inside the room and fitted to its walls. Water ripples a little.

## 6. The camera
An old camera, held gently.
- **A slight fisheye.** Straight lines bow a little toward the edges. You should feel it before you notice it.
- **Soft, grainy moments.** There's no camera: it's what seeing is like asleep. Mostly it's clear; now and then it goes soft and full of drifting grain for a few seconds, like behind closed eyes. Breathing clears it.
- Film response in the ACES manner: bright things go pale, never flat white; shadows stay open and keep their colour.
- An eye that adjusts slowly between dark and light. Bloom only round what's really bright. A touch of colour fringe and softness at the corners. A light vignette.
- No sharpening, no neon, no heavy bloom.
- Words and buttons stay sharp: they aren't in the film.

## 7. Small life
Dust, pollen, drifting petals, cloud shadows over the hill, wet stone by the pool, heat and haze far off. All of it quiet.

## 8. The feeling (this replaces "horror")
- Safe, slow, golden. Late afternoon that never quite ends.
- Empty without being lonely. Uncanny only in the way a good dream is.
- Darkness is soft and has colour in it. No flicker, no strobe, no sudden change of brightness, anywhere.
- The grain is sleep: thicker where the dream wears thin.

## 9. Quality
AUTO, LOW, MEDIUM, HIGH, ULTRA. LOW still has the fisheye, the soft moments, the film response and the baked light; it gives up beams per pixel, relief and bloom. AUTO starts at MEDIUM in a browser and steps down by itself if it can't keep up. Even frame times come before anything else.
**Fisheye** and **Blur and grain** each have a slider that goes to nothing.

## 10. How
Godot 4.7, only what the browser's renderer really has. Shared pieces instead of copies. Settings per place in one spot. Try each thing where it's used, and say plainly what's a shortcut.

## The aim
It should look like a photograph of a place you've been to and can't find again.
