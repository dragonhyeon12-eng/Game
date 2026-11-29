"""PATTERN: Halcyon Road station (models/props/*.glb): the ticket barriers (open), the ticket machines, the
departures board. Face Godot +Z (Blender -Y), origin on the floor at the footprint centre unless noted.
"""
from lib import *  # noqa: F401,F403
from office import obox


def build(d):
    def ticket_barrier(mb):    # a gate cabinet 0.3 wide (X), 1.2 long (Godot Z), 1.0 high; its paddle swung open
        rounded_box(mb, V((0, 0, 0.5)), (0.3, 1.2, 1.0), 0.04, "steel")
        slab(mb, 0, 0, 1.005, 0.26, 1.1, 0.012, "top")
        slab(mb, 0, -0.4, 1.012, 0.16, 0.16, 0.004, "reader")
        slab(mb, 0, 0.35, 1.012, 0.12, 0.04, 0.004, "slot")
        for s in (-1, 1):
            slab(mb, s * 0.151, -0.45, 0.85, 0.004, 0.08, 0.05, "led")
        obox(mb, (0.165, -0.05, 0.75), (0.012, 0, 0), (0, 0.22, 0), (0, 0, 0.17), "glass")    # the paddle, folded back flat
        slab(mb, 0, 0.0, 0.05, 0.32, 1.22, 0.1, "kick")
    out(d, "ticket_barrier", {"steel": M((0.62, 0.64, 0.66), 0.3, 0.85, k="metal"), "top": M((0.2, 0.2, 0.22), 0.4),
                              "reader": M((0.85, 0.75, 0.2), 0.3), "slot": BLACK, "led": M((0.2, 0.95, 0.35), 0.3, 0, 2.0),
                              "glass": M((0.4, 0.42, 0.46), 0.1, 0, 0, 0.6, True), "kick": M((0.3, 0.3, 0.32), 0.5)}, ticket_barrier)

    def station_ticket_machine(mb):    # 1.0 wide, 0.7 deep, 1.7 high; the screen and slots on the front
        rounded_box(mb, V((0, 0, 0.85)), (1.0, 0.7, 1.7), 0.04, "blue")
        slab(mb, 0, -0.352, 1.25, 0.5, 0.004, 0.4, "screen")
        slab(mb, 0, -0.356, 1.25, 0.56, 0.004, 0.46, "bezel")
        obox(mb, (0, -0.38, 0.95), (0.4, 0, 0), (0, 0.05, 0.0), (0, 0.0, 0.1), "panel")
        for k in range(3):
            slab(mb, -0.25 + k * 0.25, -0.43, 0.97, 0.1, 0.004, 0.03, "slot")
        slab(mb, 0, -0.353, 0.55, 0.3, 0.004, 0.12, "tray")
        slab(mb, 0, -0.353, 1.6, 0.8, 0.004, 0.12, "sign")
    out(d, "station_ticket_machine", {"blue": M((0.2, 0.35, 0.55), 0.4, 0.3), "screen": M((0.15, 0.2, 0.25), 0.15, 0, 0.4),
                                      "bezel": BLACK, "panel": M((0.25, 0.27, 0.3), 0.4, 0.5), "slot": BLACK, "tray": M((0.1, 0.1, 0.11), 0.5),
                                      "sign": M((0.95, 0.85, 0.3), 0.4)}, station_ticket_machine)

    def departures_board(mb):  # a hanging board 4.6 x 1.0, 0.15 deep, its middle on the origin; the lines are the game's
        rounded_box(mb, V((0, 0, 0)), (4.6, 0.15, 1.0), 0.03, "case")
        slab(mb, 0, -0.076, 0.0, 4.4, 0.004, 0.82, "face")
        for x in (-1.8, 1.8):
            rod(mb, (x, 0, 0.5), (x, 0, 1.6), 0.015, "steel", 6)
        slab(mb, -1.7, -0.078, 0.36, 0.8, 0.002, 0.08, "title")
    out(d, "departures_board", {"case": M((0.08, 0.08, 0.09), 0.4, 0.4), "face": M((0.02, 0.02, 0.025), 0.3), "steel": STEEL,
                                "title": M((0.85, 0.65, 0.15), 0.3, 0, 0.8)}, departures_board)
