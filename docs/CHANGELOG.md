# DREAM PROTOCOL: updates

Every update has a name. The newest is at the top, and the title screen shows the current one.

## Update 24: "Found Photographs"
A rendering overhaul for every area, on every graphics setting. The aim: a real, empty building that somebody has photographed. How it's done, and what's a shortcut, is in docs/RENDERING.md.
- **Everything has been used.** Walls, floors, doors and furniture have dirt along the skirting, smears in the shine, scratches, dust on top and worn edges, more or less of it depending on how long a place has been left. The stains that used to repeat every few metres are gone.
- **Polished floors show the lamps overhead,** smeared and broken up by the wear, on LOW too. Corners, wall feet and the floor under furniture sit in soft shade.
- **Puddles** in THE DEEP, COMPRESSION, THE PATTERN, BLACKOUT, OPEN SPACE and STILL LIFE's car park, some with a drip, and the flooded corridor in THE QUIET is real water. From MEDIUM up, puddles and pools are true mirrors of the room above them. On LOW they show the lamps.
- **Rooms behind the windows.** Shops, houses, office towers and the falling city have interiors behind the glass that shift as you walk past. Nearly all of them are empty.
- **Televisions** are proper tubes: a bulging face, scan lines, colour stripes up close, a band rolling slowly up the static.
- **Light and air.** One film-like response to light in every area, so lamps go pale instead of flat white. No two tubes are quite the same colour. Light no longer comes through walls on LOW or in the browser. Haze glows near lamps, and a little dust hangs in it. Every working tube in the car park gives light now.
- **Four graphics settings:** LOW, MEDIUM, HIGH and ULTRA. ("Super duper shaders" is now ULTRA.) Your old choice carries over.
- **On a computer (not in the browser):** from HIGH up, fog that catches the light, soft shadows from the lamps nearest you, a faint lens streak, and motion blur on things that move, never on the whole picture. ULTRA adds bounced light and more reflections.
- **What it costs on LOW:** about 6% more work a frame than Update 23 on average in our measurements; most in the resting rooms (26%) and STILL LIFE's car park (up to 14%). In the browser LOW's picture is drawn at 1.15 million pixels instead of 1.25 to pay for it, which is a touch softer.
- **Fixed:** black walls in the browser's higher settings, where one wall was lit by more lamps than it could take.
- **Fixed (computer version):** quitting just after arriving somewhere could lock the game up. It now goes black and, if it has to, waits a few seconds first.

## Update 23: "Twelve Words"
The lag update: twelve ways of drawing less, put through the whole game. Nearly all of it is on LOW graphics, which is what the browser, phones and tablets use; HIGH looks as it did.
- **Frustum culling.** What's behind you isn't drawn. (Already so; the batches below are kept small enough that it goes on working.)
- **Occlusion culling.** What's behind a wall isn't drawn either: the game works out what the walls hide from where you're standing.
- **Draw call batching.** Identical things that stand still go to the graphics chip as one order. At its worst THE DEEP went from 413 orders a frame to 148, ABOVE from 427 to 208, the tenement from 194 to 86, THE CITY from 488 to 364.
- **Level of detail.** Far-off models drop to simpler versions (already so).
- **Billboard impostors.** Trees further off are flat pictures that turn to face you, so they no longer vanish at 80 metres.
- **Light baking.** Lamps that never change are painted into a light map around you once, not worked out again for every pixel of every frame. Lamps that flicker still do.
- **Object pooling.** Sounds in the world reuse the same players.
- **Mesh quantization.** Every model is stored in its compact form (already so).
- **Trim sheets.** Walls and floors share one small set of materials, and LOW has a lighter shader for them.
- **Tree shaking.** Nothing unused is in the download, and the browser version's pictures are compressed properly: 59 MB instead of 98.
- **Audio synthesis.** The music and effects are still made from maths, but beforehand. Your device used to compose them while you played, and that was one of the big freezes.
- **Procedural generation.** Areas are still built from code, with the slowest lookups worked out in advance.

Also:
- **Automatic resolution (LOW).** If the frame rate drops, the 3D picture softens a little until it recovers. The text stays sharp. There's a switch for it in Settings.
- **Fewer stops when something new comes into view:** in the browser, an area's shaders are prepared while the screen is still black.
- **Cheaper sun shadows on LOW:** walls, buildings and trees still cast them, small things don't.
- **Fixed: the Backrooms chase.** In some mazes a desk or a signpost stuck out into the way you run.

## Update 22: "The Way In"
The visual overhaul reaches the rest of THE BACKROOMS: everything between where you wake and the yellow rooms, and the maintenance wing behind them, now built and lit to the same standard.
- **Every room lit by its own fixtures,** worked out per pixel as in the yellow rooms. The office has a cool grid of 2x4 troffers and daylight coming in at the windows; the corridor of doors and the last corridor have warm lines of troffers down the middle; room 207 has a single bare bulb; the pillar hall has hundreds of troffers on a lattice, a few dead or stuttering, a whole far corner gone dark. The light stops at walls and spills through doorways into the next room, so a lit corridor shows past a door into a dark one. Each room bounces its own colour back: warm off the hall's yellow, grey in the concrete wing, white off the office walls.
- **The pillar hall's columns** darken the carpet round their feet and throw soft shadows away from the lamps. The leak in the middle of the hall is a real puddle now: soaked carpet, a ragged wet edge, and standing water that mirrors the lamps overhead. There's a brown stain on the ceiling tiles above it.
- **The maintenance wing** in bare concrete block and cast slab: half-bond blockwork with chipped faces and rust weeping from the fixings, a dark scuffed band along the foot of the walls, oil on the floor slab. Single-tube battens on the ceiling, the power room under one harsh, warm tube, the dark room glowing red through its window, the escape passage lit red when the power fails.
- **New materials:** painted plaster with lap marks and chair-height scuffs; office carpet tiles laid quarter-turned, a few replaced in the wrong dye lot, worn lanes where people walked, and an old coffee spill or two; vinyl skirting along the plastered walls. Every wall in the area now has a skirting board that stops properly at door frames.
- **Neater joins:** the entrance, exit and escape doorways are cut cleanly into their walls, the skirting stopping at each side, and walls meet flush instead of overlapping.
- **Speed:** about the same cost as before on LOW (each pixel weighs only the four nearest fixtures, with smoothed bounce light), and the extras (pillar shadows, light through doorways) are on HIGH.

## Update 21: "Fluorescent"
The start of a ground-up visual overhaul, done one place at a time. First, the yellow rooms in THE BACKROOMS, rebuilt to be the benchmark everything else is brought up to.
- **Light that behaves like light.** Every room has a pair of real 2x4 ft fluorescent troffers in the ceiling: an enamelled housing, a prismatic lens, three tubes glowing through it. Their light is worked out for every pixel: bright under the lamps, falling away across the carpet, washing down the walls, and stopped by walls (no more light through them). It reaches round a corner only through the doorways. It bounces, warm, off the yellow walls and carpet, and gathers dark in the corners and along the skirting. Some fixtures have a dead tube; some have a sick ballast that stutters (less with lower visual intensity). When the power dies it's black, really black, and the emergency light after is a dim red. The stalker throws a soft shadow on the carpet.
- **Materials made for the place,** from scratch, at real size: mono-yellow wallpaper in 0.5 m drop-matched strips, a faint printed stripe of small lozenges, the seams just showing; heathered loop-pile carpet; fissured, pin-pricked 600 mm ceiling tiles on an exposed steel grid, each laid at its own turn. And broken up across the rooms so nothing repeats where you can see it: damp wicked up the paper from the carpet to a ragged tide line, rust drips from the ceiling void, faded patches, scuffs, damp in the carpet, water-stained tiles, the odd tile missing and the dark above.
- **Built like a building.** Walls meet flush; where none meet, a proper column; a moulded skirting board along every wall, round every corner and across the ends. The ceiling lines and stain stickers that were drawn on are gone.
- **Camera.** A filmic AgX response (the lenses don't clip to flat white, the yellows don't go orange), bloom only on what's really bright, a thin haze instead of a yellow soup.
- **Speed.** About the same cost as before in the browser (each surface is lit in one pass however many lamps there are), and LOW quality drops the extras. The corridors, the hall and the office are in the new materials too; their lighting comes next.

## Update 20: "Detention"
Solitary has more than one room now. Each time you're taken, it's one of three, and never the same one twice running.
- **The stairs** (as before): white tiles, spiralling up forever. A thousand of them and you can go back.
- **THE BUTTONS.** A white room, low and bright, with a hundred red buttons on the floor, up the walls and across the ceiling. One of them lets you out. Every other one is a mistake, and it tells you so with one of the memes, loud: AUUUUUUGH, JOHN CENAAAA, Peppa Pig (boosted), the Moscow missile and the rest, up to three at a time. A counter on the wall keeps score. After forty mistakes the right one starts, very faintly, to glow. Press it, and a door opens in the wall.
- **THE LONG CHASE.** One winding corridor, 1200 m of it, made fresh every time, with the rickroll behind you the whole way: a flat, singing picture of it, always turned to face you, gliding down the corridor through whatever's in the way. It runs through the dream's worst places one after another: the leisure centre's tiled halls with water running along the side, the yellow rooms, the hospital's ward corridor with its handrails and the green line, and the Emporium's arcade, with shop windows and somebody standing by some of them. A sign across the corridor marks each change. Things are fallen across the way to jump, down at head height to crawl under, and heaped up to weave round. And you run for your life: a sprint nearly half again as fast as anywhere else, the camera jarred about by every stride, each footfall slamming your head down, the view pulled wide, ragged breathing (Head bob and Camera jolts in Settings turn the shaking off). Your hands go with it: clenched into fists, pumping in time with your feet, flung up when you jump, down low when you duck. (They pump a little whenever you sprint, anywhere.) It's faster still: fall behind and it races to catch up; close behind, it runs a little short of your sprint, so a slip at a corner or a hazard and it gains. It's three minutes and more, to new music: three and a half minutes, synthesised, made after a reference track the author picked. It's at 172 BPM, centred on F, with a huge distorted 808-style sub-bass sliding and jumping octaves under chopped breakbeats. An arpeggio intro, a riser and a snare roll, three drops, each heavier, a breakdown, a final drop with a screaming lead, then stutters and bitcrushing to the end. Every light down there blares, two hard pulses over and over (a slow swell in epilepsy-safe mode), in a rainbow that runs round and round the colour wheel and down the corridor; the air itself takes the colour of the lights where you are. The water in the pool halls is black, and the colours lie on it in streaks that flash with the lights. The only light that doesn't change is the green EXIT. Reach it and you're let back. If it catches you, you're rickrolled, full screen, the whole song, and then it starts again from the very beginning. No kick. And the pause menu won't help: it just reads "Never gonna give you up / Never gonna let you down / Never gonna let you exit", over three RESUMEs; ESC does nothing, and after four seconds it resumes for you.
- **TERMINAL:** solitary's three rooms are on the list now (the stairs, THE BUTTONS, THE LONG CHASE). Get through one and you're let out into THE CITY.

## Update 19: "Upstairs"
STILL LIFE took under a minute if you knew the way. Not any more.
- **LIFELIKE is shuttered.** "PRIVATE VIEW. CLOSED. KEYS: MANAGEMENT (LEVEL 3)." A STAFF STAIRS door on the gallery landing opens onto a concrete stair tower that goes up much further than the building looked from outside. You climb it on foot: real flights, landings, LEVEL signs.
- **Level 2, HOME & LIVING.** A furniture showroom you have to walk the whole way round, lane after lane behind partitions, following red arrows on the floor. On the way are room sets, each with somebody at home:
  - a couple on the sofa, a mother at the stove whose face is turned the wrong way
  - Sunday lunch with a place set for YOU, a figure waiting on the end of the bed
  - two children standing face to the wall in the corners of their room, someone standing in the bath
  - a figure bent over the cot, one looking at itself in the mirrors
  - and, near the end, your own bedroom: your desk, your notebook, a clock saying 3:12, and somebody sitting on your bed.
- **The keycard** is at the tills at the far end. Take it and the lights go. The staff corridor down the side opens, one way, straight back to the stairs. Run.
- **Level 3, OFFICES.** A keycard door. Rows of desks with staff at some of them, facing their screens; the security room's monitors. Behind the hoarding, MANAGEMENT: a wing of offices to turn over for the SHUTTER KEY. Then all the way back down, and the shutter.
- Blackouts and mannequin chases happen up there too, and new checkpoints at the showroom, the offices and the key.
- **The dinner seat.** You sit in the chair now, eyes above the table, instead of crouching under it. (Half the table, a chair and your seat had been sunk into a window display's platform; that platform's gone from HOME & FAMILY.)
- **The plush.** Squeeze it and every one of its sounds goes off at once: AUUUUUUGH, JOHN CENAAAA, RAAAR, "no, stop, what are you doing", "no wait, I've been a good boy", the Markiplier outro, the Spider-Man song, the end-credits theme and an AK-47. Then it fades out after ten seconds.
- **Solitary:** go back down the stairs and you're kicked to Peppa Pig, boosted, and the Moscow missile, both at once.

## Update 18: "Lights Out"
Worse things in the dark.
- **THE BACKROOMS' stalker is meaner.** Behind the glass it isn't standing any more. It's crouched in the far corner, face to the wall, rocking, long fingers up both walls, scratching. Look at it long enough and its head comes round, right round, over its shoulder and further, with a sound like knuckles cracking. It stays on you until you look away. When the glass breaks it gets up, in jerks, and comes sooner. Staring at it no longer stops it dead: it slows to a creep and keeps coming, head lolling over sideways, fingers working. It slinks off only after a long stare, and not for long. Turn your back within 8 m and it runs at you on its hands; get within 3 m and your eyes won't hold it at all. If it gets stuck, it tucks itself into the nearest corner of the room and watches you, until you come too close.
- **BLACKOUT's shadow people.** Out in the dark between the lamps there are real figures now, not just shadows on the road. They're tall and matte black, as if cut out of the night, and broken: one arm dragging past the ankle, the other short and bent the wrong way at the elbow, a knee bent backwards, the head lolling. A faint red-black edge shows their outline in the pitch dark, and they have two glowing red points for eyes. They don't move while you watch. Look away and look back: they're nearer, and standing differently. They might be hunched with the long arm on the ground, or have the head lying on its shoulder and both hands out to you, or be low on all fours, or tall with the arms spread, or have the head turned upside down. They never step into the light; stand in a lamp's circle and they wait at its edge, looking in. Stare one out and it steps back into the dark. In the dark yourself, they come fast, and one that reaches you there is the last thing you see.
- **STILL LIFE goes dark.** Every lamp, sign and globe on the shop floor, and the light in the air itself, now follows the power. And once you're locked in, every minute or so the power goes. A flicker, a thunk, the music dies, and only the green EXIT lights are left. In the dark, the nearest mannequins step down off their plinths and come for you in stop-motion bursts: a run, a stride, low on all fours, plastic clicking on the tiles. In the dark your eyes can't hold them unless one is right in front of you. Then the power comes back, and they're wherever they'd got to, reaching, mid-lunge, head turned all the way round. One that reaches you takes you. In the gallery finale, it really does get darker as each section of lights fails.
- **New mannequin poses:** two running strides, a crawl, a head turned right round, a broken one.

## Update 17: "The Destination"
The end of the dream. Two of them.
- **THE DESTINATION.** Out of THE QUIET, into an endless black. A floor like still black water that reflects everything; lines of light across it; and far off, an altar of light - rings of white steps, glass monoliths, slabs of glass floating round it, a halo turning over it - and at the top, a tall doorway full of white light you can't see into. Around it hang dozens of glass spheres, each with a world you've been through inside it, glowing faintly in its colours: the summer city, the yellow rooms, the pool, the seabed, the mall, the hospital... the ones along the way in are low enough to look into, and you remember each one. Threads of light tie them to each other and to the altar. Above and behind it all, something enormous bends the light: a black hole, its disk burning across it, its far side lensed over the top. Dust drifting. Silence, mostly.
- **The choice.** At the door: FORGET, or REMEMBER. Your save waits here, so you can come back and choose the other.
- **FORGET.** You turn your back on it and walk away down the long way in. You look back twice; the light is smaller each time. Then it goes out. Silence. You open your eyes in your own bed. It's morning, and the clock says so. You get up, go downstairs, open the front door onto sunshine and birdsong, walk out to the street: nothing's wrong, nothing's watching. You turn back to the house - and the view drifts up over the roof to your bedroom window, where your dream journal lies open on the desk, every rule and warning written in it, in the same handwriting. GOOD ENDING?
- **REMEMBER.** You reach for the door. Your hand stops short of it. Then you touch it, and it takes you. You fall - not down a tunnel but through things: stars stretched into trails, broken pieces of the places you've been turning past, a corridor folding into itself, a city hanging upside down with its windows lit, hypercubes turning through dimensions that aren't there, a black hole and clouds of glowing gas, rings and frames and slabs too big to see the ends of - toward another white door, far below. White. Silence. And then, one key at a time: TO BE CONTINUED
- **New music** for both: a slowly building orchestral piece for the Destination (strings, a wordless choir, distant piano, a drone, distortion that comes and goes), and for the fall a crescendo of strings, choir, brass, taiko and timpani, a riser, everything distorting, cut dead at the flash. Synthesised from nothing in tools/audio/ending_music.py, like every other sound in the game.

### Draw distance
- **A new setting for slow phones and laptops: Settings → *Draw distance*.** The fog closes in at that distance, and anything lying wholly beyond it isn't drawn at all: furniture, trees, whole buildings, the long batches of walls. Lamps out there fade too. Places with only a light haze (THE CITY, OPEN SPACE, ABOVE, the park) get a fog that stays clear up close and closes in only toward the edge. Places with thick fog of their own (BLACKOUT, the abyss...) keep it. The things that are watching you are always drawn. On NEAR, THE CITY draws about 45% less than before, OPEN SPACE 80% less, STILL LIFE 75% less.
- **AUTO** (the default) watches the frame rate. When it drops, the world draws in closer, a quarter at a time; when there's room to spare, it goes back out, all the way to FULL. It remembers where it got to. Or pick NEAR (45 m), MEDIUM (80 m), FAR (140 m) or FULL yourself.
- THE DESTINATION and the fall are never cut short: they're meant to be seen from far off.

### Fixes
- **Waking up in THE CITY no longer skips straight to the Backrooms.** The floor still goes out from under you, but you fall deeper, into THE PLACE WE REMEMBER, and the Backrooms come after it, the same as when you take the hammock.
- **Leaving the memorial park** now shows THE BACKROOMS on the card. It used to show the park's own name again as it dropped you into the yellow rooms.
- **You can picture things in the memorial park.** It's a dream inside the dream, and it used to tell you nothing happened because you were awake. Dreams that won't let you picture anything now say so ("Nothing comes. Not here.") instead of claiming you're awake.
- **TERMINAL:** THE DESTINATION is on the list. Loading a level (or quitting to the title) in the middle of an ending used to leave the ending running, with the camera stuck, you invisible and frozen, and the title screen taking you back later. Now it stops the ending properly, and an unanswered choice at the altar doesn't follow you into the next level. On a phone, dragging the list to scroll no longer loads whichever level your finger was over when you let go.

## Update 16: "Rummage"
Forty-two rooms to turn over.
- **Wings of rooms to search.** Three realms now have a door that leads somewhere much bigger than the building it's in: a long corridor, fourteen rooms off it behind shut doors, and in every room drawers, cabinets, lockers, desks, crates, toy boxes and laundry baskets to go through one by one. What you need is in one of them - a different one every dream. The rest is rubbish ("A towel. Damp. Still warm."), and now and then something worth keeping: pills, or a music box. A couple of doors are locked. Some lights flicker; some rooms are dark.
  - THE DEEP: **PLANT & STORAGE**, through a door in the pump room. The DRAIN lever's snapped-off handle is in there now, not on the bottom of the pool. Stores, plant rooms, chemicals, lost property, filters, linen.
  - THE QUIET: **STAFF ONLY**, at the back of the nurses' station. The Ward 6 key's hook is empty; the key is somewhere in the stores, linen rooms, records, offices, sluices, pharmacy and on-call rooms.
  - BLACKOUT: **UPSTAIRS**, a door in number 9's kitchen that shouldn't be there. Bedrooms, spare rooms, a nursery, a study, box rooms, bathrooms - and the back door's padlock key in one of them. (Under the red bulb, the wall now says THE KEY IS UPSTAIRS.)
- **A clipboard by each wing's door** gives you half a clue: whether the room number is odd or even.

## Update 15: "Fetch Quest"
Something to do in every realm again. Not the old checklists - but no more strolling in one end and out the other.
- **The things you have to find are back**, instead of already being in your hand:
  - THE DEEP: the DRAIN lever's handle has been snapped off. It's on the bottom of the main pool. Then the gate key - in locker 13.
  - COMPRESSION: three fuses for the freight elevator, one in the press room, one in the vent, one under the sheets in the drying room.
  - ABOVE: the key at the end of the plank, for the bridge controls.
  - BLACKOUT: the back door of number 9 is padlocked. The key's in the darkroom - you'll only see it under the red light.
  - STILL LIFE: the escalator grille is locked, and the guard who has the keys is at dinner.
  - THE QUIET: the key to Ward 6 is at the nurses' station, and the garden gate's key is with the man on the bench.
- **The Backrooms' breakers matter again.** All four have to be up before the MAIN SUPPLY does anything - in any order (the old order puzzle stays gone).
- **THE DEEP's abyss: both valve wheels** have to be turned to open the flooded bulkhead.
- **Solitary: no going back down.** Walk back down the stairs and you're kicked - "Disconnected. You were kicked from this dream. Reason: bozo" (or ur fat, or sun of a beach, or worse) - and dumped on the title screen.
- **Objectives** show a few steps per realm - what you've got to find, as you find out you need it - instead of one line.

## Update 14: "Disobedience"
The dream has a procedure. Somebody is watching whether you follow it.
- **Don't misbehave.** Stand still doing nothing for five minutes. Throw things about, over and over. Spin on the spot. Jump like a maniac. You get one warning - PLEASE FOLLOW PROCEDURE - and if you do it again, you're taken away. Some things you aren't warned about: backing out of the sea cave once you've been let in, or crawling back into the vent once you've reached the stairs.
- **DISOBEDIENCE.** Solitary. A spiral of white-tiled stairs round an open well, climbing forever. Pale water in a pool on every landing, the sky and its clouds through tall windows, no one else at all. The number of stairs you've climbed is on each landing's wall. Climb a thousand, and you're let back to where you were. (It isn't saved: quit, and you'll continue from your last checkpoint.)
- **A new theme for it:** bright chords that never resolve, a slow glassy tune echoing off the tiles, water dripping into the pools, a hum somewhere in the building.
- **The leviathan has its lower jaw back.** The hinge was turned the wrong way, so every time it opened its mouth the jaw swung up through its own skull. Now it drops open, teeth and all.
- **Using your items on a phone.** The pills and the music box now have their own buttons on the touch screen (top right, with how many you have). Before, the only way to use them was a bar hidden under the movement stick.

## Update 13: "Forgotten Face"
You, and the house you live in.
- **You have no face.** Your body is rebuilt: proper shoulders and a neck, muscle in the arms and legs (shoulders, biceps, forearms, quads, calves, kneecaps), a chest and shoulder blades, a seat, cloth standing off the skin with clean hems at the neckline, sleeves, waist and cuffs. And the head is bald and smooth: the shape of a brow, cheekbones and a chin under the skin, ears - and nothing else. You've forgotten what you looked like.
- **You start downstairs.** You wake on the couch in the living room at three in the morning, the TV still on. Find your way up to bed: the living room and its open kitchen, the hall with the front door, the stairs, the landing, your room. The family photos on the wall have nobody's faces in them.
- **Unfinished writing in the Backrooms.** Some of the scrawls stop mid-word - HELP ME HEL, ITS BEHIND M, DONT LET IT SEE Y, IT FOUND ME / TELL MY MOT - the marker dragged off down the wall, and then blood: a spatter, flung droplets, runs down the paper.
- **A secret in every level.** Somewhere near where you come in, sat in a corner, there's a little plush of a guy with a red headband, a hood, a katana on his back and a profoundly bored face. Get close and he flips you off. Squeeze him and he ascends into the sky in a shaft of light, screaming. Count how many you've set free.

## Update 12: "No Salvation"
The Backrooms, made frightening again.
- **Writing on the walls.** Someone was here before you. Black marker, scrawled in wild uneven strokes, letters every size, the ink dripping: ITS WATCHING US. NO SALVATION. DONT LOOK BACK. IT KNOWS YOUR NAME. A grinning face. Eyes. Tally marks, and DAY ???. Thickest near the way in. (Drawn from a hand-built shaky alphabet, tools/textures/graffiti.py.)
- **Dimmer.** The tubes are tired: less light, and one in six already dead.
- **When the power comes on, every light dies.** Then the red emergency lamps come on in their place, and the glass breaks.
- **It's loose.** Not a chase: it stalks you, following where you've been, through the red rooms, all the way back to the lift. Look at it and it stops dead and stares back; stare too long and it slinks away somewhere you can't see it. Turn your back on it when it's close, and it runs at you. Die, and you're back where you came into the rooms with it loose.
- **What it is now:** two and a half metres of starved grey skin, every rib and knuckle of spine showing, knobbed joints, arms past its knees, long hooked claws, and blood soaked up its hands to the elbow. Deep empty eye sockets with a pale pinprick at the back of each, and a slack dark mouth.
- **A new theme while it's loose:** breakcore, dark. A breakbeat chopped up and rearranged bar by bar, snare rolls stuttering, a distorted bass under a low drone, a siren, and the whole thing cracking and glitching. It gets louder the closer it is.

## Update 11: "Termination"
Bugs and lag, hunted down. Every realm was measured: the heaviest view from ten spots each, looking four ways.
- **Far less to draw.** The engine draws everything in front of the camera, even behind walls: a mannequin two shops away, a sign you can't read yet, the far side of the park.
  - Small things now stop being drawn at a distance that depends on their size. Signs stop when their letters would be too small to read. Anything that glows is still drawn from afar.
  - Buildings are batched in bigger blocks, and the park's trees and the lawns finally have a draw distance.
  - Each mannequin was fifty-odd separate pieces. Its body is now one shape per pose, shared by every mannequin, with its own detail levels. The head stays a separate piece, so it still turns.
  - On High, the sun's shadow is drawn in two bands instead of four.
  - Heaviest views, draw calls before -> after. On High: the city 2,180 -> 1,000, the park 1,090 -> 550, OPEN SPACE's road 1,040 -> 500, the Emporium 660 -> 310. On Low (the browser's default): the city 650 -> 500, the Emporium 340 -> 270.
- **No more flickering floors.** Wherever two surfaces sat at exactly the same height, the screen couldn't tell which was in front, and they shimmered in stripes. Examples: a block sunk flush into a floor, a wall built twice, a pool edge level with the deck. The worst was the whole floor of the Emporium's top-floor gallery. Fixed everywhere at once: the smaller surface now sits a centimetre back.
- **The clothes rails** in the Emporium hang their clothes across the rail, not flat along it, all through each other.
- **Quitting no longer crashes the desktop version.** The Korean font and translation are handed back before the engine shuts down.
- **The resting places have their music on desktop.** The tune was only ever made in the browser version.
- **Korean**: 175 more lines. Nearly everything thought, read or pressed in the realms added in Updates 2 to 10 was still in English.
- **OPEN SPACE's fields are grass all the way across**, not scattered patches. Thick, waist-high grass to every side, as far as you can make it out, sinking into the ground at the edge of what's drawn. It stays off the road (with a mown verge), the car park, the lay-by, the rails and the gas station.
- **The model hunt.** 117 new Blender models replace things that were still built from plain boxes, cylinders and spheres, in every realm:
  - Backrooms: blinds, cubicles, phones, printers, water coolers, office chairs, the ice cream cart. THE DEEP: pool ladders, diving boards, lifeguard chairs, turnstiles, portholes; on the seabed, boulders, dead coral and bones, glowing path rocks; in the cave, glowing fungus, crystals and glow-worms; in the abyss, rock spans over the trenches, beacon posts, caged lamps, the station's mast and floodlights.
  - ABOVE: the hotel floor's sconces, ice machine and lift doors; the roof's water tanks, AC units and satellite dishes; the radio mast's and the crane's lattice, the mast's caged ladder. BLACKOUT: the petrol station, the corner shop, the houses' rooms and gardens. STILL LIFE: display cases, dress forms, mirrors, rails, the escalator steps, coins in the fountain. OPEN SPACE: the level crossing and its sleepers, road signs, the burger van.
  - COMPRESSION: pipe runs along every wall with brackets, valves, vents and junction boxes; the drying room's sheets; the freight elevator's gate and fuse box; the boiler. TENEMENT: the stair flights and handrails. PATTERN: ticket barriers, ticket machines, the departures board. THE QUIET: the ambulance, the chapel (pews now face the altar), the café's coffee machine.
  - The bedroom: a real window, posters, the rug, the towelled mirror. The CITY's meadow path is flagstones.
  - Older models no longer turn inside-out from behind: wheels, pipes, rails, blind slats and backrests drew only one side.
  - A new test, `primitive_census`, lists what's still made of plain shapes in each realm, by the line of code that builds it. What's left is mostly walls, floors and road paint.
- **No more texture overlap glitches, anywhere.** Wherever two surfaces lay on the same plane the screen couldn't tell which was in front, and they shimmered in stripes. Every realm and every model is now checked for it, and none is left:
  - Inside the models: small parts (stripes, labels, plinths, trim) were built so that some of their faces turned inward and fought the surface they sat on; and glass, plinths and plates sat flush with what held them. Every model is now checked as it's built, and a flush piece stands a millimetre or two proud.
  - Doors fit their walls: each frame now stands a centimetre proud of both faces of the wall it's in, whatever its thickness, and its jambs and head stand just inside the opening.
  - The city's corner buildings no longer poke into their neighbours, and the cornices and shopfronts meet cleanly at the corners, there and in THE PLACE WE REMEMBER.
  - BLACKOUT's fences: panels along the gardens' sides were stretched the wrong way and overlapped each other by up to 40 cm, next-door gardens each built the fence they share, and every panel brought its own post to the joints. One fence, one post per joint now.
  - OPEN SPACE: two cars could be parked in the same space. THE DEEP: the portholes and the sea cave's floor. ABOVE: the distant towers' windows sit on a grid, not on top of each other; the plank, the beam and the bridge lie on the roofs instead of in them. TENEMENT: the stairs meet the divider instead of running into it. STILL LIFE: the fountain, the note on the security desk, the glass bridge. And a dozen more like them.
  - Tests: `zfight_probe` now checks the models in each realm as well as the shapes, and `tools/creatures/zfight_scan.py` checks the model files.
- STILL LIFE's mannequins and signs, and BLACKOUT's streetlights and shadows, check whether you're looking ten times a second, not every frame.
- New tests:
  - `perf_sweep`: the heaviest view in each realm.
  - `spawn_probe`: every start and checkpoint has floor under it, room to move, and nothing to get stuck in.
  - `zfight_probe`: surfaces fighting over the same spot.
  - The fall probe still finds no way off the edge of any realm.

## Update 10: "Way Too Many Maps"
Every realm is a long walk now. The last two:
- **THE QUIET** starts outside the hospital at night, in the ambulance bay.
  - The ambulance's blue lights turn, with no siren, its back doors open and the stretcher gone. The A&E sign glows red.
  - The doors slide open by themselves as you come, onto main reception with nobody at it.
  - Then the hospital street: a long corridor with coloured lines on the floor. Follow the green one to WARD 6. On the way:
    - the café, its shutter half down and the chairs up on the tables, the coffee machine's light saying READY;
    - the chapel, with nine candles lit not long ago;
    - X-ray, the lightbox glowing with a film that has your name on it, dated tonight;
    - the lifts standing open, both saying 6;
    - a bed made up in the corridor, still warm.
  - Then outpatients, and the waiting room. The visitors under sheets are still the one chase in the game, at the very end.
- **OPEN SPACE** has nothing left that can strand you.
  - Your car moves once at most, and still chirps.
  - The gas station backs away for the first stretch, then lets you come.
  - The plaza stairs move twice, then stay.
  - The road has company now: a bus stop with no service, a level crossing whose barriers are down and lights flashing for a train that never comes, a lay-by with the burger van shut ("BACK IN 10 MINS"), and pylons striding over the road, humming.

## Update 9: "Pay and Display"
STILL LIFE starts the way a trip to the shops does: in the car park.
- **Level 2 of the Emporium's multi-storey, at night.** Concrete columns with yellow-painted bases, painted bays, and tube lights in rows with a few dead. A handful of cars have been left overnight.
- **The pay machine has somebody at it.** It's a mannequin in a coat, standing there like it's looking for change. Another one stands by a car. They change their pose when you aren't looking.
- **The lifts are out of order and the ramp down is chained off.** Over the parapet the town is dark, except for rows of street lamps going off into the distance.
- **The glass link bridge.** It has a red carpet and a sign saying "OPEN LATE", and the Emporium's front ahead is lit in every window. In through the doors, and they slide shut and lock behind you.
- The shared window glass is clearer now (less frosted).

## Update 8: "Pore Decisions"
PATTERN, rebuilt. The hexagons and the six-door puzzle are gone. It's a walk now, and what makes it frightening is the holes.
- **The holes are real holes.** Each one is a little cup: a dark wet throat inside a raised rim that catches the light. They come in every size, packed rim to rim on pale swellings growing out of the tiles. They breathe, slowly opening and closing, out of step with each other.
- **A station, end to end.** Halcyon Road platform at night, with a train standing there doors shut and the last train long gone. Then a 45 m tiled passage under the tubes, the holes thickening as you go: first in the grout, then behind a peeling poster, then a whole poster bulging off the wall. Then the ticket hall, barriers open and overgrown: pillars, walls, ceiling, and porous columns grown up through the floor. A dead departures board shows one line, WARD 6, DUE.
- **It spreads while you aren't looking.** Turn round and somewhere that was clean isn't.
- **Staring makes your skin crawl.** The screen grains and shivers at the edges, something ticks in your ears, and the fear climbs. Look away and it eases. Eyes on the signs.
- **No wrong doors and no puzzle.** The way is always forward, signed WAY OUT. The rings in the last chamber still turn by themselves.
- The visual-intensity setting turns down the breathing and the skin-crawl.

## Update 7: "Mind the Gap"
An emergency fix: walls had gone missing in places, and you could walk off the edge of the world.
- **THE DEEP**: the lobby and the changing rooms had their street-side walls on the wrong side. You could walk straight out of the lobby into nothing. Fixed, street doors and all.
- **The Backrooms**: the doorway where the service passage comes back into the yellow rooms was still built for the old, smaller rooms. That left a gap in the outer wall, and a ledge outside it with nothing beyond. Closed.
- **STILL LIFE**: the arcade got wider but its entrance didn't, leaving a gap on each side between the doors and the first shops. Walled up.
- **OPEN SPACE**: just past the car park, the fields had a strip with no ground. There's ground now.
- **BLACKOUT**: a thin strip between Mill Road's pavement and the fence had no ground. Paved.
- The bus in BLACKOUT is solid.
- New test: `fall_probe` walks every reachable spot in every realm and reports anywhere you could step off into a drop.

## Update 6: "Unleaded"
BLACKOUT doesn't start in the lane any more. It starts under a petrol station's canopy, the only light for a mile, running on its own generator.
- The shop is lit and open. The till drawer is open, a tea is still warm, a test card is on the TV and a radio plays quietly.
- A car sits at pump 2 with its door open, engine running and headlights on, and nobody in it.
- Mill Road is dark, and you walk it streetlight to streetlight. You pass SUDS, a launderette open 24 hours with one drier turning a towel you know, and a bus shelter whose timetable lists every bus at 3:12. Then comes the turning into Larkspur Lane.
- At the end of the street, the dark no longer comes for you. The bus waits, lit up, with its doors open.

## Update 5: "Do Not Disturb"
In ABOVE, the freight lift opens onto the sixty-first floor of a hotel at night, not onto a bare roof.
- The corridor is red-carpeted. A television is on very quietly behind one door, and the ice machine hums.
- A room-service tray holds a slice of birthday cake with one candle, never lit.
- Room 6114 stands open, with the bed turned down and nothing outside the window but cloud.
- Stairs lead up to the roof terrace. It has water tanks, droning air-conditioning, a bar under strings of bulbs with two drinks whose ice hasn't melted, a helipad, and a warm pool above the clouds.
- A footbridge with railings crosses to the first rooftop.

## Update 4: "No Running By The Pool"
THE DEEP is now a whole leisure centre.
- In the lobby at night, the sea presses against the street doors.
- The changing rooms have a shower left running and a foot bath.
- Then come the pool rooms: white tile and shallow water, with daylight in the middle of the night.
  - a shallows hall under skylights;
  - a corridor with a channel down it and portholes onto the sky;
  - a hall whose far wall isn't there, where the water goes on to the horizon.
- A corridor where the daylight gives out leads into the pool hall at night.

## Update 3: "Cardio Day Cancelled"
No more chases, except one at the very end, in THE QUIET.
- Mannequins never leave their plinths. They change their stance while you aren't looking, and turn to face you.
- In the Backrooms, the thing behind the glass stays behind it, and a trail of red lamps leads you back to the lift.
- The leviathan passes over you and goes on.
- The tenement folds up behind you, but keeps its distance.
- The sheet figures shift where they stand, and never come closer.

## Update 2: "Out of Office"
The Backrooms got a long way in.
- You wake on the carpet of an office at night, with the blinds lit like day.
- A corridor of numbered doors follows; one is open, with a radio playing a song you know.
- A hall of pillars stretches a hundred metres across. Along the way: a staircase into the ceiling, a wall with windows onto a summer sky, and a payphone ringing.
- One last corridor leads into the yellow rooms. Once you're through, the doorway is wallpaper.
- The carpets and ceiling tiles are clean now, and the damp is laid on stain by stain, so it never repeats.

## Update 1: "Escape Room Escape"
Each realm now has one general aim ("find a way out") and no checklists.
- No more hunting for keys, handles, fuses, breaker orders or ring combinations: a door is a door.
- Everything is wider and more open, except COMPRESSION and the tenement, which are meant to be tight.

## Coming up
- **"Really Graphic Update"**: the next pass on how everything looks.
