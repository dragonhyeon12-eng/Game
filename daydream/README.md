# SOLAS 0:37

A quiet prequel to DREAM PROTOCOL. You ride THE 0:37 through dreams that were still kind. Sit down, breathe, and flowers grow; some of them follow you onto the train. There's no timer. On the first stops nothing can hurt you; on the dark ones at the end of the line, something can.

It's its own Godot 4.7 project (this folder); the first game doesn't know it's here.

| Stop | What there is |
| --- | --- |
| THE 0:37 | the train between stops: more overgrown after each one |
| The House on the Hill | a kite, a very big soft hill, a pink house on top |
| The Wires | whistle, and birds come and sit where the notes should go |
| The White Baths | a long tiled vault; stripes of sun that hum when you stand in them, and a pool to swim in |
| The Terrace | tea for two, one tree, a long sunset |
| The Long Pool | five paper boats with candles; evening falls as they go |
| The Sunset Roof | three arches with lamps to light, then stars that come out where you're looking |
| The Room above the Clouds | one chair |
| *(after that, it stops somewhere that isn't on the map)* | |
| Eternal Suburbia | the pink house, for miles; a kite as big as one of them, tied to a yellow door, its string knotted round three letter boxes |
| The Pool Complex | three halls and only water enough for one of them at a time |
| The High Wires | three wires down in the fog; whistle, and the birds answer from the way to go |
| The Shopping District | three bulbs, eight lamps, a whole mall asleep |
| 0:37 | the station, when there's hardly any of it left; three switches, a goods train with pieces of other stops, and the last train |
| *(and after the last train there's another, without its lights on)* | |
| The Drowned Baths | the pools, with the lamps out; three chains, and what's under the water |
| Nobody's Home | the street with the pink houses, slid and sunk and piled up; three telephones |
| The Dead Lines | the tall poles in a storm; one wire still hums, from switch to switch |
| After Closing | the shopping district from the bottom up; three loudspeakers, still playing |
| 0:38 | the station a minute late: trains that don't stop, a signal box, and the back of the clock |

Between rides there's the station. The first time it's full of people. After that there's nobody, and it keeps something of every place you've been: first small things, then grass where the floor was, then water, wires, shop fronts. "Choose a stop" in the menu goes straight to any of them.

**Controls.** Touch: left thumb walks, right thumb looks, buttons for the rest (run and jump too). Keyboard: W A S D, mouse, E to do things, Shift to run, Space to jump or dive, C to sit, Esc for the menu, L for the language.

## How it's made

- **Light.** Nothing is lit while you play. `tools/bake` builds every place in Blender (`kit.py` has the pieces, one file per place), Cycles works out the light, and what's saved is one picture per mesh with colour and light in it, some places twice (day and evening, faded between). So the game draws a room for the price of one picture.
- **Grass and flowers.** `field.gd` and `grass.gdshader`: two squares of tufts that repeat round you, each tuft coloured by the ground under it. `garden.gd` and `sprout.gdshader`: what grows where you rest; a plant only knows when to start.
- **The second half of the line.** `blocks.gd` holds the plan of the station and the five places after the seventh stop: boxes, walls with holes in, arches and stairs. The game still uses that plan for what you can walk on, but what you see is made from it offline. `tools/out.gd` writes the plan down, `tools/bake/place.py` rounds its edges, adds everything a plan leaves out (one file per place: `suburb.py`, `complex_.py`, `wires.py`, `mall.py`, `last.py`; `bits.py` and `grow.py` have the small things and the plants), Cycles works out where the light goes, and `real.gd` puts the result on screen. `plain.gd` is what the places share; `metro.gd` is the station itself, and `last.gd` is the same one, five layers later.
- **What things are made of.** `stuff.py` makes two dozen materials (glazed tile, cloth, bark, rust, brick, gravel...) as pictures with relief in them. `block.gdshader` lays them on, then the years: dust in corners, streaks down walls, cracks, tiles gone in patches, moss from the bottom up. The light from the bake has a direction, so relief faces the right way, and shiny things show a blurred picture of the room they're in.
- **People.** `people.py` and `crowd.gd`: the bodies under the clothes come from [MakeHuman](https://static.makehumancommunity.org/) (CC0, public domain); clothes, hair and shoes are made here, and their steps are worked out in the shader.
- **Fish.** `fish.py`: seven bodies, built ring by ring, and their coats painted from the same shape (scales, gill covers, the rays in each fin). A shoal is one draw; `fish.gdshader` works out where each of them is and how it bends to get there.
- **The sea.** `seabed.py` bends light through a rippled surface and counts where it lands; that one picture makes the net on the bottom, the shafts of sun and the glints on the fish, all looked up where a ray of sun from there would have come in (`deep.gdshaderinc`). `reef.py`: the ground, twelve things that grow, their light, and where they all are.
- **Water and polished floors.** `mirror.gdshader`: a picture taken all round from the middle of the room, bent to fit its walls.
- **Music.** `tools/sound/music.py`: every sound is made by this script. One melody runs through all eight pieces, and the birds on the wires sing it.
- **Words.** `scripts/words.gd`, English and Korean. After changing it: `tools/font.sh GowunDodum-Regular.ttf` (the font only holds letters that are used).

## Making it again

```
python tools/bake/<place>.py            # needs bpy, numpy, scipy, pillow; add: look <picture.png> for a quick photo
godot --headless --path . --audio-driver Dummy -s res://tools/out.gd -- <folder> suburbia complex:1 highwires:2 mall:3 last:4 station:0        # the later places' plans
python tools/bake/place.py <folder> suburbia                                # and what's made of one (20 to 50 minutes each; add: quick)
python tools/bake/clouds.py all; python tools/bake/props.py; python tools/bake/fish.py; python tools/bake/skiff.py; python tools/bake/seabed.py; python tools/bake/reef.py
python tools/bake/plan.py tiles train pool terrace cloud baths arches
python tools/sound/music.py             # needs ffmpeg
godot --headless --path . --import; python tools/imports.py; godot --headless --path . --import
godot --headless --path . -s res://tools/ride.gd        # plays it from start to end
godot --headless --path . -s res://tools/walls.gd -- complex,8:panel=true mall,10      # can anything you see be walked through? (and with `mend`: write what's missing to places/*_hard.bin)
godot --headless --path . -s res://tools/legs.gd        # running, jumping, holes, diving, and the kite and the house
godot --headless --fixed-fps 60 --path . -s res://tools/line.gd -- suburbia complex highwires mall last station   # walks each of the later maps from one end to the other
godot --headless --path . -s res://tools/nudge.gd       # stands about not finding what to do, and checks the nudges come
tools/web/build.sh <godot> <output folder>
```

How it's drawn: [docs/LIGHT.md](docs/LIGHT.md). What it's aiming for: [docs/BRIEF.md](docs/BRIEF.md).

## Update log

**3.8, Something in the baths.** The Drowned Baths aren't empty any more, and it's the first thing on the line that can hurt you.
- What it is: pale, starved, too many limbs, a long neck with a face on it, put together out of vents, tiles, wire and lane rope, and dragging the rest behind it. Modelled in Blender, 210 bones, one mesh and one draw (`places/crawler.*`, `shaders/crawler.gdshader`; how it was made is in `tools/bake/crawler`).
- How it hunts (`scripts/crawler.gd`): with its eyes and nothing else, and its eyes are lamps. Where the yellow light falls it can see you; behind something, behind it, or under the water, it can't, and it goes past. What you see of the light is what it sees by. Very near, it doesn't need to see you.
- Under the water: where it's up to your waist, as it is round the tower, sitting down is going under, and the button says so. You hold your breath and nothing grows. If it was already after you it comes and looks, so go under early. In the last hall there's hardly any water: keep behind its light.
- Where: first only as two lights, far out on the water, that go under. Then round the tower in the last room but one. Then out on the bottom of the big hall, between the gate and the head. It can't reach you in the tower, or in the small rooms or their doorway.
- If it gets you: you wake on the train, one flower is gone (the last that grew there, or else one from the nearest stop that has any), and the train goes back to that stop, which starts again from its beginning, even if you'd finished it before.
- It's awake and walking before you get to it, so it's never in the same place twice when you come through the door. Going as soon as you get there is a gamble; waiting until it's walking away mostly isn't.
- `tools/hunt.gd` checks that it keeps to all that; `tools/chased.gd` walks the whole stop with it awake; `tools/odds.gd` counts how often it gets you if you run, and if you wait.

**3.7.2, Solid sides.** The side of a pool is a wall: you stop at it, where you used to sink into it and pop up on the deck. Face the side and Jump becomes Climb, and you pull yourself out. In the full station the people coming down the stairs walk on the steps; they used to go through them. `tools/people.gd` checks that.

**3.7.1, Look quickly.** Turn fast and the picture smears the way you turned. Slow looking stays sharp. There's a button for it in the menu, and it's off for anyone who's asked their device for less movement. And coming up out of the water, the first sheet of it runs down in smooth waves; it used to be jagged.

**3.7, Behind your eyelids.** It was never a camera. It's what seeing is like when you're asleep.
- The static is gone: no more lines, bands or specks on the picture. Most of the time it's clear.
- Now and then your sight goes soft and grainy for a few seconds, like what you see with your eyes shut, and clears again. What you're looking at goes last. It's rare in the kind dreams, and comes more often and stronger further down the line.
- It also happens when you arrive somewhere, and when you've run until you're out of breath.
- Sit down and take a breath, and it stays clear for over a minute.
- The "Static" slider in the menu is now "Blur and grain". All the way down turns it off.

**3.6, Your own two hands.** Something clear to do in every stop from 8 on, and hands to do it with.
- You have hands. They swing as you walk, pump as you run, part the water, hold the torch, and reach for whatever you touch: levers, chains, winches, valves, shutters, knots.
- Stops 8 to 17 tell you what there is to do when you arrive, and how far along you are. It's in the menu too. Hints come sooner there.
- Eternal Suburbia: no more weather vanes. The kite's string is knotted round three letter boxes. Follow it and untie them, and the yellow door opens.
- The Pool Complex: the boat ride goes through a flooded pool hall, tiled from end to end: arches, lanes, a slide, round windows, and the fish.
- The High Wires: new birds, gulls and small ones, with real wings. They flap, glide, fold up and sit.
- The Shopping District: a shutter that's been opened stays open, even when the bulb's taken out again.
- 0:37: a goods train comes in and stops three times, with a piece of an earlier stop on each wagon: a front garden, a pool, a shop. Each has something on it that belongs at the station. Take it home and see what happens.
- The Drowned Baths: a rope of floats and lamps leads to the next chain, and to the way out when the water's gone.

**3.5.2, Deep water.** The Drowned Baths.
- The water is one water: no gap and no change of colour in the doorways.
- It's much darker, on top and underneath.
- The hall with the head has no bottom any more, and no far side: the wall and what the head stands on go down out of sight. (Until the last chain. Then there's a floor.)
- Your torch shines off the water, and some of it comes back up on to the walls. In the Dead Lines too.

**3.5.1, Small repairs.** A look at every stop, before and after the new light.
- Blue skies are blue again (the new film look had turned them a little violet), and the film look is lighter everywhere. 0:37, the White Baths and the Shopping District are clearer, and there's no fog inside trains.
- In the dark stops the torch makes a beam in the fog, not a ball.
- The Drowned Baths' endless hall has no line along its end.
- The second switch in the Dead Lines is on a wall, not hanging in the mouth of a drain. Three lampshades hang from something, and a light that hung in a hole in the ceiling at 0:37 is gone.
- Updates only download what's changed.

**3.5, One minute late.** The last of the five dark stops, and the end of the line.
- 0:38: the station, one minute late, wrecked and as big as a cathedral. Trains go through and don't stop. Send one the wrong way and it opens the way on; shake the hall with another and a carriage comes down where the stairs were. Behind the big clock there's a wheel, and a minute back the one you missed hasn't left yet.
- Also: fog takes its light from the floor under it, so it's bright by a window and dark on a dark stair; and the lines in far sunbeams are gone.

**3.4, Light that reaches.** A new layer of light, and a hunt for glitches.
- Fog that has a body: it lies low, drifts, moves aside as you walk through it, and is lit by the lamps and the sun in it. Sunbeams have banks of dust in them.
- Signs, bulbs, lanterns, candles and street lamps light what's round them, and wet ground shows them upside down. The glow round bright things comes from how bright they really are, so only they have it.
- Still water reflects what's really above it, and walking in the shallows leaves rings.
- A film response (ACES) and a colour balance for every stop, with the saturation held back.
- Leaves, scraps of paper, tickets, twigs and grit on the floors, different everywhere, put down by the graphics chip as you go. They lie in the light that's there, and a gust moves them. Off on LOW.
- High cloud that looks like cloud.
- Mended: coloured squares on dim walls (the light is kept without loss now; the download's about 15 MB bigger), sounds that came round again too soon, signs, lamps and plants that hung a little way off what they hang from, bright rings round puddles at night, reflections of things under the water, a slit under the cottage's chimney, bare chimneys on the far houses, a lift lobby too bright to see, lily pads in the wrong light, and the plain ceiling of the train.

**3.3, After hours.** One more dark stop.
- After Closing: the Shopping District, from the car park up. It's shut and the music's still on, too slow. Three loudspeakers; switch one off and whatever it kept going stops. The dummies all face the same way. They're the people from the first station, and they're listening.
- The dark stops already open are easier to see in: their shadows were being crushed to plain black.
- A dummy with a missing arm no longer wears a torn jumper, and nobody's sleeve, in any station, drags the side of their jumper along with it. Patterns on clothes no longer come and go in patches.
- A loose slab by the canal in The Dead Lines is solid now.

**3.2, The storm.** One more dark stop.
- The Dead Lines: the High Wires after something came through. Rain, lightning, poles leaning on each other, storm drains to get lost in and a train off its rails. One wire's still humming; follow it from switch to switch. The poles aren't always where they were before the last flash.
- Also: more to bump into in Nobody's Home (a bench, a sign, the broken edges of the road).

**3.1, Further down the line.** One more dark stop.
- Nobody's Home: Eternal Suburbia at night. The houses have slid, sunk, turned over and piled up on each other, and the street goes through some of them. A telephone's ringing in one. They turn round to look at you, but only when you aren't looking.
- Also: things near a lamp you can switch, in the Shopping District and the Drowned Baths, now light up with the right one. All the wires in a place are drawn at once, so the High Wires are easier on a tablet.

**3.0, After the last train.** The third part of the line, openly dark. One stop so far.
- After the last stop on the line the train leaves without you, as before. But now there's another one behind it, without its lights on. Somebody's left a torch on a seat; it's the only light you'll have.
- The stops after that are ones you know, broken: dark, large, easy to get lost in. You still can't lose, there's nothing chasing you, and where you sat and grew flowers is still where you start again. If you're stuck, a thought comes, as everywhere.
- The Drowned Baths: the pools, a long time after anybody changed the water. A round tiled tower somebody's drawn all over, a green hall with black windows, a hall whose ceiling is one sheet of lamps with a stone head standing in it up to its eyes, and grey towers of tile with their beams down. Three chains; each lets some of the water out, and the way on is under it.
- Everything in them is modelled and lit the same way as the rest. The ending comes after the last dark stop now; its words are the same. In the menu, "Choose a stop" goes straight to any of them.
- On the two lighter settings, plants a long way off sink into the ground a little at a time instead of being drawn: a third fewer things to draw in the last station.


**2.3, Made by hand.** Everything that was a few plain shapes put together is a real model now, all the way down the line.
- About 350 models, made in Blender one at a time, each with its own picture: colour, wear, dirt, rust, scratches, stitching, screws. A finer version of each one is worked out first, and what it has (bevels, dents, grain, folds, rivets) is put into the picture of the one you see.
- The station and the train at the platform: the train's front, doors, windows and roof, the gates, the clock, signs, benches, vending machines, cabinets, hoses, phones, the tunnel, the track, and what's lying about.
- Your carriage: cases, a trunk, a hat box and a bag that somebody's left, a book, a scarf, an umbrella, alarm boxes.
- Eternal Suburbia: windows, doors, porches, shutters, chimneys, gutters, letter boxes, and the houses inside: tables, chairs, sofas, cabinets, bookcases, pictures, lamps, curtains.
- The red string is spun from three strands now, with fluff on it, and it goes round the chimneys it's caught on. Cables and wires are twisted too.
- The Pool Complex: corners, edges and frames round every wall and door, lockers, benches, radiators, valves and pipes, and the glass corridor's steel ribs and sills.
- The High Wires, the Shopping District and the last station: poles, winches, a boxcar; every shop, its shelves and what's on them, the lift and the moving stairs; gates, signals and wagons.
- The first seven stops: the yellow doors, the house on the hill, its letter box and fence, the loungers, the cupboard with the boats, the green chair, the radiators. The tree on the terrace is a cherry now, with a trunk that forks and forks again, and double blossom on its twigs; and what's planted behind the arches has real leaves.
- The bulbs you carry round the Shopping District are bulbs, with a screw at the end, and there are iron stands and a board in the lift's wall to put them in.
- Stones, bricks, broken tiles and rubble: chipped, layered, some with moss, no two faces alike.
- Light falls on every one of them where it stands, worked out by Cycles like the rest.
- Since 1.8 the sky had been painted over whatever was see-through in front of it: the clouds, the glow of the lamps under the arches, and the stars you make the kite from. They're back.
- The palm by the terrace is a real one: ringed trunk, coconuts, fronds leaflet by leaflet that move in the wind, on a round of cut stone.
- Two garden ornaments and the seats in your train could still be walked through. Not any more.

**2.2.1, Solid.** Nothing you can see can be walked through any more.
- The train is solid, moving or standing, on every platform. Its doorways are only open when its doors are.
- The Pool Complex: the loose panel stays solid after you've pushed it aside, and so do the steps under the water, the boat, and anything you swim into. The hidden room at the bottom of the last pool had a grey sheet across its door that you could swim through, and no floor; it's open now, and has its floor back.
- Doors that have swung open, cabinets, phones, benches, trolleys, letter boxes and some 1,500 other small things in all the places are solid too.

**2.2, The right house, and a real sea.** Four things that got in the way, and the water.
- Eternal Suburbia: the red string goes all the way to the house with the yellow door now, over its roof, round the porch and on to the door handle in a bow. It used to stop two houses short. That house has yellow shutters, a yellow letter box and the only flower beds in the street, and the kite flies over it from the start, so you can see where you're going from the station.
- The yellow door tells you why it won't open: the kite's string is holding it shut, and it's caught on three roofs. Try the handle and it says how many are left. The vanes turn in any order now; one that's right before its turn is remembered. When the last one gives, the bow comes undone and the door swings open.
- The Pool Complex: the boat you ride is a new one, folded from squared paper, with an open bow, a candle, and its peak low and behind you. Your eyes are above every edge of it, it turns you as it turns, and it goes a little slower past the glass.
- Fish: seven kinds modelled in Blender (fusiliers, tangs, butterflyfish, koi, clownfish, puffers and rays) in 21 coats, with scales, gills, eyes and rays in their fins. They swim in shoals, in pairs or alone, each at its own pace; rays go over the glass, and something much bigger goes by further out.
- The sea round the glass is a sea now. There's a reef on the bottom, modelled in Blender: brain, staghorn, finger, table and plate corals, tube sponges, sea fans, anemones with clownfish living in them, sea grass, and kelp that leans with the swell, on combed sand and old, crusted rock. Overhead are the waves from underneath: straight up you see out through them, further off they're a mirror.
- God rays: long shafts of sun come down through those waves, move with them, and stay where they are as you go by. They fall on the reef, the fish and the sand alike.
- Water light: the net of light on the pool floors, the steps, the sea bed and the glass corridor is made from real light bent through real waves. Under water, sun from the windows comes down in strands. The pools' surfaces have long, slow waves under the small ones.

**2.1, In the light.** The second half of the line, made properly: the station, the train at the platform, and all five new maps.
- Light: worked out by Cycles, the way the first seven stops are. Sun through roofs, gaps and windows; shade that belongs to things; light that comes back off the floor. Sunbeams you can walk through in the pools, the mall, the last station and, out of the cloud, at the High Wires.
- Materials: glazed tile, brushed steel, cloth, wood, brick, gravel, wet concrete, all with relief, wear and dirt. Doors, tiles and polished floors have soft, smeared reflections. Tiles come away in patches, and moss climbs from the ground.
- Things: pipes, cables, signs, benches, bins, clocks, fire hoses and lamps in the station; furniture, curtains and gutters in the suburb; radiators, a lifeguard's chair and starting blocks at the pools; insulators, transformers and a drain at the wires; shop fittings, banners, an escalator and a cart in the mall.
- Plants: real leaves on trees, hedges, bushes and ferns, and ivy that climbs from the ground. No two alike, and they part when you walk through.
- Water: clear and shallow, with the room in it, thin at the edges.
- People: proper bodies, clothes and hair for the crowd at the start.
- Gaps closed: doorsteps, door frames, stairs and corridors all meet what's next to them, and faces that lay in the same plane and flickered are separated.
- No surface is black for want of light. The shops' back stairs, which were pitch dark, have lamps, rails and notices.
- People on the station's stairs no longer have a shadow hanging in the air beside them.
- Choosing a stop from the menu leaves the last place's words behind; before, they came along.
- Speed: far-off things use plainer versions of themselves, and only colour gets the costly kind of texture filtering. The new maps cost about what the hill at stop 1 does; the last station, the fullest, about half as much again. There's still no monster.

**2.0, The rest of the line.** The first plain version of the second half: simple shapes, no monster yet.
- It starts in a station full of people. They get on with you, once. After that ride there's nobody, on the train or anywhere, and that's when the flowers are there.
- The station comes between every two rides now. It keeps one thing from each of the first seven stops, and after each of the later ones it's a little less of a station: grass where tiles were, shallow water, wires and fog, shop lamps in the walls.
- Five new maps, bigger and stranger: Eternal Suburbia, The Pool Complex, The High Wires, The Shopping District, 0:37. Each has a station at both ends, something to work out, a secret, and somewhere to sit; where you last sat is where you start again.
- The train changes on the way to each of them. The ending has moved to the last station, and it's one minute late.
- If you've played before: you'll see the crowded station once, and then carry on where you were.

**1.9, Lived in.** The carriage again, and the wall at The Wires.
- Light: the sun is stronger and the sky's fill weaker, so it comes from one side and leaves real shade under the benches. Each ceiling light is its own: brighter over its tubes, dusty, two of them tired and one nearly gone. Less haze in the beams, so nothing in the sun is bleached.
- Materials: the seats are cloth (a twill with a small leaf in it, rubbed pale where people sit). The windows have dust, runs, a hand print or two, and a clearer reflection. The floor is scuffed and polished by feet.
- No longer a mirror image: a bay with no bench and a trunk left in it, four red priority seats, one odd seat, two missing straps, a taped pole, stickers, a door that hangs a little low.
- Grass: it grows in clumps from dust and moss, casts shade on the floor and on itself, bends round poles and out from under the benches, is trodden down along a path, and parts round your legs. Flowers lean to the sun.
- The Wires: the ground runs right up to the wall and the kerbs (there was a trench behind the wall), the drain is rebuilt with corners that meet, and there's earth over its pipe instead of a flat green patch.

**1.8, Out of the window.** The carriage: enamelled doors and brushed steel round them, on the end walls and under the windows show a soft, smeared picture of the carriage, and it flickers as trees go by. The handles are real straps now and they swing: with the bends, the joints in the rail, and when the train slows. Photographs from each stop hang from the ceiling and swing too. There are door grips, kick plates, an emergency handle and a call point by every door, luggage racks with cases on them, warm-air grilles, and things people have left behind. Outside: real country goes by, everything at its own distance and speed, with woods, single trees and their shade, hedges, farms, fields, clouds, mountains, and stones and sleepers behind the train. At the house on the hill and at The Wires the ground is real grass close by, and far off there are trees, farms and hills. Reduced motion in the device's settings makes the handles nearly still.

**1.7, A closer look.** The static is down to about a third of what it was (the slider in the menu still goes all the way up), and the speckle that lay on every surface is gone; in its place there's relief: pores and brush marks close by, unevenness across a room. The house on the hill has clapboards, shingles, shutters, gutters, a brick chimney and flowers in its boxes; the long pool has beams, a cornice and mouldings; the room over the clouds has radiators and lamps; the road has iron lids and drains. Five kinds of plant grow in the fields instead of one, in patches, no two the same height or green. Water reflects 2% straight down and nearly everything at a glance, takes the red out of the light with depth, and throws nets of sunlight on the bottom and back up on to the walls. The drain at The Wires is closed up properly: the pipe sits in its wall, and no grass comes through the floor. The palm's leaves are all on their stems (`tools/bake/cracks.py` looks for gaps from inside a place).

**1.6, Run and jump.** Two new buttons (Shift and Space on a keyboard; sitting is C). Running uses up your breath, shown by a thin line, and it comes back when you slow down or sit. You walk up low edges instead of stopping at them, so hollows and kerbs can't trap you. Jump into a pool and you go under; there's a dive button in the water; and water runs down the lens when you come up. The kite, its tail and its string keep out of the house. Holding the stick forward no longer speeds you up by itself: that's what running is for.

**1.5, Two more stops.** The White Baths: a long white vault with a pool down the middle. The sun lies across the floor in stripes; stand in one and it hums the next note of the song. The Sunset Roof: a green pool, three arches with lamps to light, and an evening sky whose stars come out one at a time, wherever you look for long enough. Each has its own music. There are seven stops now, and if you've already seen the ending, the train will take you to the new ones.

**1.4.1, Steady hands.** On a touch screen the view no longer goes flying when you walk and look round at the same time. Walking is slower. All the footsteps are new: grass, stone, and bare feet on tiles, four of each.

**1.4, Clearer sun.** Sunbeams have clean edges, and it's easy to see where the sun lands: brighter and warmer in it, cooler and darker out of it. They cost less to draw, too. If you've been somewhere a while and haven't found what there is to do, a thought crosses your mind, then a plainer one, with a soft light on the thing itself. Never while you're sitting, or already on your way.

**1.3, Through a lens.** You now see everything through a camera: a slight fisheye, soft film colours, and a little static that swells when you arrive somewhere (both have a slider in the menu, down to none). Sunbeams hang in the air of the train, the Long Pool and the Room above the Clouds, with dust in them; trees going by dim the sun on the seats. Steel, glass, polished floors and wet stone reflect the room they're in. Cloud shadows and wind cross the grass, and there's high cloud in the sky. Picture quality: AUTO, LOW, MEDIUM, HIGH or ULTRA.

**1.2, SOLAS 0:37.** The game has its name (it was DAYDREAM PROTOCOL while it was being made; this folder still is). The train is the 0:37.

**1.1, The Terrace.** The fifth stop. Evening light in the Long Pool and the Room above the Clouds. In a browser, songs leave memory when you leave a place.

**1.0, First ride.** The train and its first four stops, sitting and breathing, flowers that stay, the ending, six pieces of music, English and Korean.
