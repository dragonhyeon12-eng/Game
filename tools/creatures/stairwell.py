"""TENEMENT's impossible stairwell (models/props/*.glb): a concrete flight of ten steps with steel nosings, worn
treads and its sloping underside; the handrail along the divider.
"""
import math

from lib import *  # noqa: F401,F403
from office import obox

RISE, GOING, N = 0.16, 0.3, 10
HW = 0.97                  # half the width: 1.94, wall to divider
ANG = math.atan2(RISE * N, GOING * N)


def build(d):
    def stair_flight(mb):      # 1.94 wide; origin on the floor at the first step's front edge; climbs toward Godot -Z
        for i in range(N):
            y0, z1 = i * GOING, (i + 1) * RISE
            box(mb, (-HW, y0, z1 - RISE - 0.3), (HW, y0 + GOING, z1), "steps", 0.6)
            slab(mb, 0, y0 + 0.022, z1 + 0.004, 1.86, 0.044, 0.008, "nosing")
            for k in range(3):
                slab(mb, 0, y0 + 0.008 + k * 0.012, z1 + 0.009, 1.82, 0.004, 0.003, "grip")
            slab(mb, 0, y0 + 0.17, z1 + 0.0015, 0.75, 0.2, 0.003, "worn")
        half = 0.5 * math.hypot(GOING * N, RISE * N)
        mid = V((0, GOING * N * 0.5, RISE * N * 0.5))
        down = V((0, math.sin(ANG), -math.cos(ANG)))          # perpendicular to the slope, downward
        obox(mb, mid + down * 0.4, (HW - 0.005, 0, 0), (0, math.cos(ANG) * half, math.sin(ANG) * half), down * 0.08, "soffit")
    out(d, "stair_flight", {"steps": M((0.47, 0.46, 0.43), 0.85, k="stone"), "nosing": M((0.3, 0.31, 0.3), 0.5, 0.7, k="metal"),
                            "grip": M((0.12, 0.12, 0.12), 0.8), "worn": M((0.4, 0.39, 0.37), 0.7, k="stone"),
                            "soffit": M((0.36, 0.35, 0.33), 0.9, k="stone")}, stair_flight)

    def stair_rail(mb):        # 3.4 along the flight, climbing toward Godot -Z; origin on the wall (+X) at its middle
        half = 1.7
        dv = V((0, math.cos(ANG), math.sin(ANG)))
        a, b = V((-0.07, 0, 0)) - dv * half, V((-0.07, 0, 0)) + dv * half
        rod(mb, a, b, 0.022, "rail", 12)
        for p in (a, b):                    # the ends turn back into the wall
            rod(mb, p, p + V((0.07, 0, 0)), 0.022, "rail", 12)
            cyl(mb, p + V((0.07, 0, 0)), 0.04, 0.008, "rail", 12, "x")
        for t in (-0.55, 0.0, 0.55):
            p = V((-0.07, 0, 0)) + dv * (half * t)
            rod(mb, p + V((0, 0, -0.022)), p + V((-0.0, 0, -0.07)), 0.008, "bracket", 6)
            rod(mb, p + V((0, 0, -0.07)), p + V((0.07, 0, -0.07)), 0.008, "bracket", 6)
            cyl(mb, p + V((0.065, 0, -0.07)), 0.03, 0.005, "bracket", 10, "x")
    out(d, "stair_rail", {"rail": M((0.25, 0.3, 0.25), 0.45, 0.6, k="metal"), "bracket": STEEL}, stair_rail)
