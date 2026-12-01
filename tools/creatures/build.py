"""Build the game's custom creature models with Blender's Python API and export them as GLB.

    python tools/creatures/build.py                 # everything
    python tools/creatures/build.py leviathan       # one creature

Needs Blender's Python module (`pip install bpy`, Python 3.13 for bpy 5.x), or run it inside Blender:
    blender --background --python tools/creatures/build.py -- leviathan

Output goes to models/ (see models/README.md); the game picks the files up automatically.
Nothing here is imported by the game.
"""
import os
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, HERE)

import bpy  # noqa: E402,F401  (must come first: it makes mathutils/bmesh importable)

import leviathan  # noqa: E402
import observer   # noqa: E402
import draped     # noqa: E402
import player     # noqa: E402
import foliage    # noqa: E402
import kit        # noqa: E402
import hands      # noqa: E402
import home       # noqa: E402
import mannequin  # noqa: E402
import cave       # noqa: E402
import suburb     # noqa: E402
import items      # noqa: E402
import rooms      # noqa: E402
import park       # noqa: E402
import apartment  # noqa: E402
import hospital   # noqa: E402
import lido       # noqa: E402
import plaza      # noqa: E402
import realtree   # noqa: E402
import remember   # noqa: E402
import office     # noqa: E402
import leisure    # noqa: E402
import hotel      # noqa: E402
import petrol     # noqa: E402
import emporium   # noqa: E402
import roadside   # noqa: E402
import quiet2     # noqa: E402
import station    # noqa: E402
import basement   # noqa: E402
import stairwell  # noqa: E402
import seafloor   # noqa: E402
import abyss2     # noqa: E402
import plush      # noqa: E402
import paths      # noqa: E402
import bedroom2   # noqa: E402
import lattice    # noqa: E402

CREATURES = {
    "leviathan": (leviathan.build, "models/creatures/leviathan.glb"),
    "observer": (observer.build, "models/observer.glb"),
    "draped": (draped.build, "models/creatures/draped.glb"),
    "player": (player.build, "models/player.glb"),
    "stalker": (player.build_stalker, "models/creatures/stalker.glb"),
    "shadow": (player.build_shadow, "models/creatures/shadow.glb"),
    "foliage": (foliage.build, "models/props"),
    "kit": (kit.build, "models/props"),
    "hands": (hands.build_all, "models"),
    "home": (home.build, "models/props"),
    "mannequin": (mannequin.build, "models/creatures/mannequin.glb"),
    "cave": (cave.build, "models/props"),
    "suburb": (suburb.build, "models/props"),
    "items": (items.build, "models/props"),
    "rooms": (rooms.build, "models/props"),
    "park": (park.build, "models/props"),
    "apartment": (apartment.build, "models/props"),
    "hospital": (hospital.build, "models/props"),
    "lido": (lido.build, "models/props"),
    "plaza": (plaza.build, "models/props"),
    "realtree": (realtree.build, "models/props"),
    "remember": (remember.build, "models/props"),
    "office": (office.build, "models/props"),
    "leisure": (leisure.build, "models/props"),
    "hotel": (hotel.build, "models/props"),
    "petrol": (petrol.build, "models/props"),
    "emporium": (emporium.build, "models/props"),
    "roadside": (roadside.build, "models/props"),
    "quiet2": (quiet2.build, "models/props"),
    "station": (station.build, "models/props"),
    "basement": (basement.build, "models/props"),
    "stairwell": (stairwell.build, "models/props"),
    "seafloor": (seafloor.build, "models/props"),
    "abyss2": (abyss2.build, "models/props"),
    "plush": (plush.build, "models/props"),
    "paths": (paths.build, "models/props"),
    "bedroom2": (bedroom2.build, "models/props"),
    "lattice": (lattice.build, "models/props"),
}


PREVIEWS = {   # label, camera, target, lens (Blender coords: +Y forward, +Z up)
    "leviathan": [("side", (95, -40, 3), (0, -40, 0), 24), ("front34", (14, 16, 5), (0, 1, 0), 35),
                  ("head_side", (12, 1.5, 1), (0, 1.5, 0), 40), ("front", (0, 16, 2), (0, 0, 0.5), 30)],
    "observer": [("front", (0, -6, 1.2), (0, 0, 1.1), 50), ("side", (6, 0, 1.2), (0, 0, 1.1), 50)],
    "draped": [("front", (0, -5, 1.1), (0, 0, 0.95), 50), ("side34", (3.5, -3.5, 1.3), (0, 0, 0.95), 50)],
    "foliage": [("tree", (14, -14, 5), (0, 0, 4), 35)],
    "home": [("room", (3.2, -3.2, 1.6), (0, 0, 0.5), 30)],
    "mannequin": [("face", (0.25, -0.9, 0.3), (0, 0, 0.2), 60)],
    "cave": [("inside", (2, 160, 1.5), (2, 175, 1.5), 30)],
    "shadow": [("front", (0, 6, 1.4), (0, 0, 1.2), 45), ("side", (5, 0, 1.4), (0, 0, 1.2), 45), ("face", (0.3, 2.0, 1.95), (0.05, 0.3, 1.9), 50)],
    "stalker": [("front", (0, 7, 1.5), (0, 0, 1.4), 45), ("side34", (4.5, 4.5, 1.8), (0, 0, 1.4), 45), ("hand", (1.4, 1.6, 1.0), (0.9, 0, 0.75), 40)],
    "plush": [("front", (0, -1.3, 0.3), (0, 0, 0.21), 40), ("side34", (0.9, -0.9, 0.45), (0, 0, 0.21), 40),
              ("back", (-0.5, 1.2, 0.45), (0, 0, 0.21), 40)],
    "player": [("front", (0, 5, 1.0), (0, 0, 0.9), 45), ("side34", (3.2, 3.2, 1.3), (0, 0, 0.9), 45),
               ("back", (0, -5, 1.0), (0, 0, 0.9), 45), ("face", (0.25, 0.75, 1.66), (0, 0.05, 1.62), 70)],
}


def main(argv):
    if "--" in argv:
        argv = argv[argv.index("--") + 1:]
    preview_dir = None
    for a in argv:
        if a.startswith("--preview="):
            preview_dir = a.split("=", 1)[1]
    names = [a for a in argv if not a.startswith("-") and not a.endswith(".py")] or list(CREATURES)
    for name in names:
        fn, rel = CREATURES[name]
        t0 = time.time()
        print(f"building {name}")
        result = fn(os.path.join(ROOT, rel))
        print(f"  done in {time.time() - t0:.1f}s")
        if preview_dir and name == "hands":
            hands.preview(preview_dir, result[0])
        elif preview_dir:
            from dp import preview
            for p in preview.render_views(preview_dir, name, PREVIEWS[name]):
                print("  preview", p)


if __name__ == "__main__":
    main(sys.argv[1:])
