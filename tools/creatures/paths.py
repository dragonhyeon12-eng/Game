"""Paths (models/props/*.glb): flagstones for the meadow's stepping path in the CITY.
Origin on the ground at the footprint centre.
"""
import math
import random

from lib import *  # noqa: F401,F403


def stone(mb, cx, cy, rx, ry, z1, mat, rnd, n=9):
    """An irregular flat stone: a lumpy polygon, its top edge bevelled, a closed shell."""
    rad = [rnd.uniform(0.82, 1.0) for _ in range(n)]
    ring = lambda k, s, z: V((cx + math.cos(2 * math.pi * k / n) * rx * rad[k] * s, cy + math.sin(2 * math.pi * k / n) * ry * rad[k] * s, z))
    tilt = (rnd.uniform(-0.01, 0.01), rnd.uniform(-0.01, 0.01))
    z = lambda p, base: base + tilt[0] * (p.x - cx) + tilt[1] * (p.y - cy)
    bot = [mb.add_vert(ring(k, 1.0, -0.04), []) for k in range(n)]
    mid = [mb.add_vert(V((ring(k, 1.0, 0).x, ring(k, 1.0, 0).y, z(ring(k, 1.0, 0), z1 - 0.012))), []) for k in range(n)]
    top = [mb.add_vert(V((ring(k, 0.94, 0).x, ring(k, 0.94, 0).y, z(ring(k, 0.94, 0), z1))), []) for k in range(n)]
    uv = [(0, 0), (1, 0), (1, 1), (0, 1)]
    for k in range(n):
        j = (k + 1) % n
        mb.add_face([bot[k], bot[j], mid[j], mid[k]], uv, mat, False)
        mb.add_face([mid[k], mid[j], top[j], top[k]], uv, mat, False)
    mb.add_face(top, [(0.5 + 0.5 * math.cos(2 * math.pi * k / n), 0.5 + 0.5 * math.sin(2 * math.pi * k / n)) for k in range(n)], mat, False)
    mb.add_face(bot[::-1], [(0.5, 0.5)] * n, mat, False)


def build(d):
    def flagstones(mb):        # a 2.2 x 2.4 patch of four flat stones, grass between them (the game's)
        rnd = random.Random(7)
        for (cx, cy, rx, ry) in ((-0.5, -0.55, 0.52, 0.55), (0.55, -0.5, 0.5, 0.6), (-0.45, 0.6, 0.55, 0.52), (0.55, 0.62, 0.48, 0.5)):
            stone(mb, cx, cy, rx, ry, 0.03 + rnd.uniform(0, 0.012), "stone", rnd)
    out(d, "flagstones", {"stone": M((0.44, 0.42, 0.38), 0.85, k="stone")}, flagstones)
