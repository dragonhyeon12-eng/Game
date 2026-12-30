"""Things that make a place look used: pipes, vents, boxes on walls, rails, bins, bags. Each is put where `at` says; +z is out from the wall."""
import math
import numpy as np
from real import *

STEEL, DARK, RED, YEL, WHITE, OLD = (0.62, 0.64, 0.65), (0.26, 0.27, 0.29), (0.74, 0.22, 0.18), (0.93, 0.70, 0.22), (0.93, 0.93, 0.90), (0.55, 0.53, 0.50)


class at:
    """with at(b, p, turn): ... shapes in there are measured from p, turned about y"""
    def __init__(s, b, p, turn=0.0, tilt=(0, 0), big=1.0): s.b, s.m = b, move(p, rot(tilt[0], turn, tilt[1]) * big)
    def __enter__(s): s.was = s.b.here; s.b.here = s.was @ s.m; return s.b
    def __exit__(s, *a): s.b.here = s.was


def pipes(b, a, c, rs, cols, gap=0.03, every=2.2, down=(0, -1, 0), kind=METAL, n=8, reach=0.12):
    """Several, side by side, from a to c, on brackets. down: which way they lie from what they hang on."""
    a, c = np.asarray(a, float), np.asarray(c, float); d = unit(c - a); down = np.asarray(down, float); side = unit(np.cross(d, down)); w = sum(rs) * 2 + gap * (len(rs) - 1); at_ = -w / 2; l = np.linalg.norm(c - a); where = []
    for r, col in zip(rs, cols): o = side * (at_ + r) + down * (reach + r); b.tube([a + o, c + o], r, col, kind, n); where.append(o); at_ += r * 2 + gap
    m = max(1, int(l / every))
    for i in range(m + 1):
        p = a + d * (l * (i + 0.5) / (m + 1)); deep = reach + 0.004; e = side * (w / 2 + 0.03)
        b.tube([p - e, p - e + down * deep, p + e + down * deep, p + e], 0.008, OLD, METAL, 5)
        for r, o in zip(rs, where): b.lathe(p + o - d * 0.012, d, [(0, r + 0.006), (0.024, r + 0.006)], OLD, METAL, n, caps=False)
    return where


def joint(b, p, d, r, col): p = np.asarray(p, float); d = unit(d); b.lathe(p - d * 0.05, d, [(0, r + 0.004), (0, r + 0.022), (0.03, r + 0.022), (0.03, r + 0.008), (0.07, r + 0.008), (0.07, r + 0.022), (0.10, r + 0.022), (0.10, r + 0.004)], col, METAL, 10, caps=False)


def cable(b, pts, r, col, sag=0.0, n=5, steps=6):
    """Hung from each point to the next."""
    out = []
    for a, c in zip(pts, pts[1:]):
        a, c = np.asarray(a, float), np.asarray(c, float)
        for i in range(steps): t = i / steps; out.append(a + (c - a) * t - np.array([0, sag * 4 * t * (1 - t), 0]))
    b.tube(out + [np.asarray(pts[-1], float)], r, col, CLOTH, n, caps=False)


def duct(b, a, c, w, h, col=(0.72, 0.74, 0.75), every=1.5, vents=()):
    """A square one along x, hung from above; vents: how far along there are grilles, on its -z side."""
    x0, x1 = a[0], c[0]; y, z = a[1], a[2]; b.span((x0, y - h / 2, z - w / 2), (x1, y + h / 2, z + w / 2), col, METAL, "yYzZxX", r=0.004); n = int((x1 - x0) / every)
    for i in range(n + 1): x = x0 + 0.02 + (x1 - x0 - 0.04) * i / n; b.span((x - 0.018, y - h / 2 - 0.022, z - w / 2 - 0.022), (x + 0.018, y + h / 2 + 0.022, z + w / 2 + 0.022), tuple(q * 0.94 for q in col), METAL, r=0.0)
    for v in vents:
        b.span((v - 0.33, y - h * 0.33, z - w / 2 - 0.014), (v + 0.33, y + h * 0.33, z - w / 2), tuple(q * 0.9 for q in col), METAL, "yYzxX"); b.span((v - 0.29, y - h * 0.27, z - w / 2 - 0.016), (v + 0.29, y + h * 0.27, z - w / 2 - 0.012), (0.10, 0.10, 0.11), PLAIN, "z")
        for k in range(6): b.box((v, y - h * 0.24 + k * h * 0.096, z - w / 2 - 0.022), (0.60, 0.004, 0.034), col, METAL, faces="yYz", tilt=(0.5, 0, 0))


def vent(b, w=0.6, h=0.4, col=(0.80, 0.80, 0.78)):
    """A grille in a wall."""
    for s in (-1, 1): b.box((s * (w / 2 - 0.02), 0, 0.012), (0.04, h, 0.024), col, METAL, faces="xXyYZ"); b.box((0, s * (h / 2 - 0.02), 0.012), (w, 0.04, 0.024), col, METAL, faces="xXyYZ")
    b.box((0, 0, 0.002), (w - 0.06, h - 0.06, 0.004), (0.07, 0.07, 0.08), PLAIN, faces="Z"); n = int((h - 0.08) / 0.045)
    for i in range(n): b.box((0, -h / 2 + 0.06 + i * 0.045, 0.014), (w - 0.07, 0.004, 0.034), col, METAL, faces="yYZ", tilt=(0.7, 0, 0))


def cabinet(b, w=0.5, h=0.7, d=0.18, col=(0.66, 0.70, 0.68), vents=True, lock=True):
    b.box((0, 0, d / 2), (w, h, d), col, METAL, faces="xXyYZ"); b.box((0, 0, d + 0.004), (w - 0.05, h - 0.05, 0.010), tuple(q * 1.03 for q in col), METAL, faces="xXyYZ")
    for s in (-1, 1): b.box((-w / 2 + 0.018, s * h * 0.3, d + 0.008), (0.018, 0.07, 0.016), DARK, METAL, faces="xXyYZ")
    if lock: b.box((w / 2 - 0.06, 0, d + 0.016), (0.022, 0.10, 0.014), STEEL, METAL); b.post((w / 2 - 0.06, 0.03, d + 0.02), (w / 2 - 0.06, 0.03, d + 0.034), 0.012, STEEL, METAL)
    if vents:
        for i in range(5): b.box((0, h * 0.30 + i * 0.022, d + 0.011), (w * 0.5, 0.008, 0.006), DARK, PLAIN, faces="xXyYZ")


def hose(b):
    """A red box with a window: the fire hose behind it."""
    b.box((0, 0, 0.10), (0.74, 0.90, 0.20), RED, METAL, faces="xXyY"); 
    for s in (-1, 1): b.box((s * 0.345, 0, 0.205), (0.05, 0.90, 0.02), RED, METAL, faces="xXyYZ"); b.box((0, s * 0.425, 0.205), (0.74, 0.05, 0.02), RED, METAL, faces="xXyYZ")
    b.box((0, 0, 0.012), (0.70, 0.86, 0.01), (0.52, 0.14, 0.12), METAL, faces="Z"); b.box((0, 0, 0.206), (0.64, 0.80, 0.006), (0.86, 0.92, 0.92), GLASS, faces="Z")
    for r in (0.12, 0.165, 0.21, 0.25): b.lathe((-0.02, 0.05, 0.06), (0, 0, 1), [(0, r), (0.045, r + 0.02), (0.09, r)], (0.86, 0.84, 0.78), CLOTH, 20, caps=False)
    b.post((-0.02, 0.05, 0.02), (-0.02, 0.05, 0.17), 0.05, DARK, METAL); b.tube([(0.24, 0.05, 0.10), (0.25, -0.2, 0.10), (0.16, -0.33, 0.12), (-0.05, -0.34, 0.12)], [0.02, 0.02, 0.018, 0.012], (0.80, 0.62, 0.26), METAL, 8, 0.05); b.box((0.31, 0, 0.222), (0.02, 0.09, 0.018), STEEL, METAL)


def extinguisher(b): b.lathe((0, 0.0, 0.09), (0, 1, 0), [(0, 0.0), (0, 0.055), (0.01, 0.068), (0.38, 0.070), (0.43, 0.05), (0.46, 0.022), (0.50, 0.022)], RED, METAL, 16); b.box((0, 0.52, 0.10), (0.03, 0.03, 0.11), DARK, METAL); b.box((0, 0.555, 0.12), (0.025, 0.014, 0.15), DARK, METAL, tilt=(-0.2, 0, 0)); b.tube([(0, 0.49, 0.12), (0.07, 0.44, 0.13), (0.085, 0.28, 0.12), (0.08, 0.12, 0.12)], 0.011, DARK, CLOTH, 6, 0.05); b.box((0, 0.2, 0.158), (0.09, 0.14, 0.004), WHITE, PLAIN, faces="Z"); b.box((0, 0.25, 0.01), (0.10, 0.30, 0.02), DARK, METAL, faces="xXyYZ")


def speaker(b): b.box((0, 0, 0.0), (0.26, 0.17, 0.16), (0.86, 0.86, 0.83), PLAIN); b.box((0, 0, 0.082), (0.22, 0.13, 0.006), DARK, METAL, faces="Z"); b.tube([(0, 0.08, 0), (0, 0.24, -0.02)], 0.012, STEEL, METAL, 6)
def camera_(b): b.box((0, 0.10, 0), (0.09, 0.02, 0.09), WHITE, PLAIN); b.tube([(0, 0.1, 0), (0, 0.03, 0.02)], 0.013, WHITE, PLAIN, 6); b.box((0, 0, 0.07), (0.075, 0.08, 0.24), WHITE, PLAIN, tilt=(0.25, 0, 0)); b.post((0, -0.032, 0.185), (0, -0.036, 0.205), 0.028, (0.08, 0.08, 0.10), METAL)
def dome(b): b.lathe((0, 0, 0), (0, -1, 0), [(0, 0.075), (0.03, 0.075), (0.03, 0.055), (0.06, 0.046), (0.085, 0.02), (0.088, 0.0)], (0.10, 0.10, 0.12), METAL, 14)
def sprinkler(b): b.post((0, 0, 0), (0, -0.05, 0), 0.012, STEEL, METAL); b.lathe((0, -0.05, 0), (0, -1, 0), [(0, 0.006), (0.02, 0.006), (0.02, 0.026), (0.024, 0.026)], STEEL, METAL, 10)


def tubes(b, l=3.1, w=0.42):
    """The frame round a pair of lamps, and their holders."""
    for s in (-1, 1): b.box((0, -0.020, s * (w / 2 + 0.012)), (l + 0.06, 0.16, 0.012), (0.86, 0.87, 0.87), METAL, faces="yzZxX", tilt=(s * 0.16, 0, 0)); b.box((s * (l / 2 + 0.008), -0.02, 0), (0.03, 0.15, w + 0.03), (0.84, 0.85, 0.85), PLAIN, faces="xXyzZ")


def bin_(b, r=0.21, h=0.78, col=(0.52, 0.55, 0.55)):
    b.lathe((0, 0, 0), (0, 1, 0), [(0, r * 0.94), (0.05, r * 0.94), (0.05, r), (h, r), (h, r + 0.012), (h + 0.05, r + 0.012), (h + 0.05, r - 0.03), (h - 0.10, r - 0.045)], col, METAL, 22, caps=False); b.post((0, h - 0.14, 0), (0, h - 0.13, 0), r - 0.045, (0.13, 0.13, 0.14), CLOTH)
    b.lump((0.03, h - 0.10, 0.02), (0.09, 0.06, 0.08), (0.80, 0.78, 0.72), PLAIN, 0.35, 3, (6, 9)); b.lump((-0.07, h - 0.09, -0.05), (0.06, 0.05, 0.07), (0.66, 0.50, 0.36), PLAIN, 0.3, 5, (6, 9))


def door(b, w=1.0, h=2.1, col=(0.60, 0.68, 0.66), window=True):
    """A steel one, shut, in a frame."""
    for s in (-1, 1): b.box((s * (w / 2 + 0.05), h / 2, 0.03), (0.10, h + 0.1, 0.12), (0.70, 0.72, 0.72), METAL, faces="xXyYZ")
    b.box((0, h + 0.05, 0.03), (w + 0.2, 0.10, 0.12), (0.70, 0.72, 0.72), METAL, faces="xXyYZ"); b.box((0, h / 2, 0.02), (w, h, 0.04), col, METAL, faces="Z"); b.box((0, 0.16, 0.042), (w - 0.08, 0.26, 0.006), STEEL, METAL, faces="xXyYZ")
    if window: b.box((0.18, h * 0.70, 0.044), (0.30, 0.62, 0.012), (0.72, 0.73, 0.72), METAL, faces="xXyYZ"); b.box((0.18, h * 0.70, 0.052), (0.24, 0.56, 0.004), (0.12, 0.14, 0.16), METAL, faces="Z")
    b.post((-w / 2 + 0.09, 1.0, 0.04), (-w / 2 + 0.09, 1.0, 0.09), 0.026, STEEL, METAL); b.tube([(-w / 2 + 0.09, 1.0, 0.09), (-w / 2 + 0.22, 1.0, 0.09)], 0.010, STEEL, METAL, 8)
    for y in (0.3, 1.1, 1.85): b.post((w / 2 + 0.004, y - 0.05, 0.05), (w / 2 + 0.004, y + 0.05, 0.05), 0.012, STEEL, METAL)
    b.box((0, h - 0.10, 0.07), (0.34, 0.05, 0.05), STEEL, METAL)


def phone(b):
    b.box((0, 0, 0.012), (0.44, 0.70, 0.024), STEEL, METAL, faces="xXyYZ"); b.box((0.05, 0.02, 0.09), (0.26, 0.46, 0.14), (0.24, 0.42, 0.52), PLAIN); b.box((0.05, 0.16, 0.163), (0.18, 0.08, 0.006), (0.55, 0.62, 0.54), METAL, faces="Z"); b.box((0.05, -0.12, 0.165), (0.12, 0.05, 0.012), STEEL, METAL)
    for i in range(12): b.box((0.05 - 0.045 + (i % 3) * 0.045, 0.07 - (i // 3) * 0.038, 0.166), (0.030, 0.024, 0.012), (0.86, 0.86, 0.84), PLAIN, faces="xXyYZ")
    b.tube([(-0.14, 0.17, 0.13), (-0.15, 0.10, 0.10), (-0.15, -0.02, 0.10), (-0.14, -0.09, 0.13)], [0.030, 0.019, 0.019, 0.030], DARK, PLAIN, 9, 0.02); b.tube([(-0.14, -0.10, 0.12), (-0.16, -0.30, 0.08), (-0.08, -0.38, 0.10), (0.0, -0.22, 0.08)], 0.009, STEEL, METAL, 6, 0.08)
    for s in (-1, 1): b.box((s * 0.34, 0.02, 0.20), (0.014, 0.86, 0.40), (0.80, 0.88, 0.90), GLASS); b.box((s * 0.34, -0.42, 0.20), (0.03, 0.03, 0.40), STEEL, METAL)
    b.box((0, 0.46, 0.20), (0.70, 0.05, 0.42), (0.24, 0.42, 0.52), PLAIN)


def line_map(b, n=12, on=(), cols=None):
    """The line, with its stops."""
    b.box((0, 0, 0.015), (2.5, 0.92, 0.03), (0.42, 0.44, 0.45), METAL, faces="xXyYZ"); b.box((0, 0, 0.032), (2.42, 0.84, 0.004), (0.96, 0.955, 0.93), BOARD, faces="Z", r=0.0); b.box((0, 0.36, 0.036), (2.42, 0.12, 0.003), YEL, PLAIN, faces="Z", r=0.0); y = lambda i: -0.02 + 0.10 * math.sin(i * 0.9 + 0.4)
    pts = [(-1.06 + i * 0.193, y(i), 0) for i in range(n)]
    for i in range(n - 1): a, c = np.array(pts[i]), np.array(pts[i + 1]); m = (a + c) / 2; d = c - a; b.box((m[0], m[1], 0.0365), (np.linalg.norm(d) + 0.02, 0.030, 0.003), (0.42, 0.64, 0.66), PLAIN, faces="Z", tilt=(0, 0, math.atan2(d[1], d[0])), r=0.0)
    for i in range(n): p = pts[i]; b.post((p[0], p[1], 0.034), (p[0], p[1], 0.041), 0.030, (0.30, 0.30, 0.32), PLAIN, caps=True, n=12); b.post((p[0], p[1], 0.040), (p[0], p[1], 0.0435), 0.020, (0.98, 0.98, 0.96) if i < 7 else (0.90, 0.72, 0.62), PLAIN, n=12); b.box((p[0], p[1] - 0.13 - 0.02 * (i % 2), 0.0355), (0.11, 0.020, 0.002), (0.50, 0.50, 0.50), PLAIN, faces="Z", r=0.0); b.box((p[0] - 0.02, p[1] - 0.165 - 0.02 * (i % 2), 0.0355), (0.07, 0.012, 0.002), (0.68, 0.68, 0.68), PLAIN, faces="Z", r=0.0)


def arrow(b, s=0.3, col=DARK, z=0.0, turn=0.0):
    """Flat, pointing up."""
    with at(b, (0, 0, z), 0.0, (0, turn)): b.box((0, -0.12 * s, 0), (0.16 * s, 0.72 * s, 0.003), col, PLAIN, faces="Z", r=0.0); b.tri((-0.36 * s, 0.10 * s, 0.0015), (0.36 * s, 0.10 * s, 0.0015), (0, 0.52 * s, 0.0015), col, PLAIN)


def hanging_sign(b, w=1.9, h=0.40, up=0.9, col=YEL, turns=(0.0, 0.0)):
    b.box((0, 0, 0), (w, h, 0.10), col, PLAIN); b.box((0, h / 2 + 0.012, 0), (w + 0.03, 0.026, 0.13), DARK, METAL); b.box((0, -h / 2 - 0.012, 0), (w + 0.03, 0.026, 0.13), DARK, METAL)
    for s in (-1, 1): b.tube([(s * w * 0.36, h / 2, 0), (s * w * 0.36, h / 2 + up, 0)], 0.014, STEEL, METAL, 6)
    for f, t in zip((0.0, math.pi), turns):
        with at(b, (0, 0, 0), f):
            with at(b, (-w * 0.36, 0, 0.052)): arrow(b, h * 0.7, turn=t)
            b.post((w * 0.02, 0.09, 0.050), (w * 0.02, 0.09, 0.0525), 0.034, DARK, PLAIN, n=12); b.box((w * 0.02, -0.01, 0.0515), (0.085, 0.13, 0.003), DARK, PLAIN, faces="Z", r=0.0)          # somebody
            for q in (-1, 1): b.box((w * 0.02 + q * 0.024, -0.115, 0.0515), (0.034, 0.10, 0.003), DARK, PLAIN, faces="Z", r=0.0)
            for i in range(5): b.box((w * 0.14 + i * 0.075, -0.13 + i * 0.055, 0.0515), (0.075, 0.055 + 0.0, 0.003), DARK, PLAIN, faces="Z", r=0.0)          # and stairs


def wet_floor(b):
    for s in (-1, 1): b.box((0, 0.30, s * 0.085), (0.30, 0.62, 0.012), YEL, PLAIN, tilt=(-s * 0.26, 0, 0)); 
    with at(b, (0, 0.31, 0.094), 0.0, (-0.26, 0)): b.tri((-0.09, -0.02, 0.002), (0.09, -0.02, 0.002), (0, 0.14, 0.002), DARK, PLAIN); b.box((0, -0.12, 0.002), (0.18, 0.03, 0.003), DARK, PLAIN, faces="Z", r=0.0)


def bucket(b):
    b.lathe((0, 0, 0), (0, 1, 0), [(0, 0.11), (0.0, 0.12), (0.26, 0.155), (0.27, 0.165), (0.285, 0.165), (0.285, 0.148), (0.03, 0.112)], (0.40, 0.55, 0.66), PLAIN, 18, caps=False); b.post((0, 0.15, 0), (0, 0.152, 0), 0.128, (0.42, 0.46, 0.46), METAL); b.tube([(0.05, 0.03, 0.02), (0.36, 1.30, -0.16)], 0.012, (0.74, 0.60, 0.42), BOARD, 7)
    for i in range(9): a = i * 0.7; b.tube([(0.06, 0.10, 0.02), (0.06 + math.cos(a) * 0.06, 0.05, 0.02 + math.sin(a) * 0.06), (0.05 + math.cos(a) * 0.08, 0.02, math.sin(a) * 0.08)], 0.012, (0.80, 0.79, 0.74), CLOTH, 5)
    b.tube([(-0.16, 0.27, 0), (-0.13, 0.36, 0.06), (0, 0.40, 0.09), (0.13, 0.36, 0.06), (0.16, 0.27, 0)], 0.005, STEEL, METAL, 5)


def suitcase(b, col=(0.40, 0.28, 0.20)):
    b.box((0, 0.24, 0), (0.62, 0.44, 0.20), col, CLOTH, r=0.03); 
    for s in (-1, 1): b.box((s * 0.18, 0.24, 0), (0.04, 0.446, 0.206), tuple(q * 0.62 for q in col), CLOTH, r=0.004); b.box((s * 0.18, 0.34, 0.106), (0.05, 0.05, 0.01), (0.76, 0.66, 0.42), METAL)
    b.tube([(-0.09, 0.46, 0), (-0.08, 0.51, 0), (0.08, 0.51, 0), (0.09, 0.46, 0)], 0.012, tuple(q * 0.6 for q in col), CLOTH, 7, 0.03)


def umbrella(b, col=(0.62, 0.30, 0.30)):
    """Shut, stood on its point."""
    b.lathe((0, 0, 0), (0, 1, 0), [(0, 0.004), (0.06, 0.006), (0.08, 0.018), (0.30, 0.040), (0.56, 0.032), (0.60, 0.016), (0.62, 0.008), (0.80, 0.007)], col, CLOTH, 9); b.tube([(0, 0.80, 0), (0, 0.87, 0), (0.03, 0.91, 0), (0.06, 0.88, 0), (0.06, 0.85, 0)], 0.010, (0.45, 0.30, 0.18), BOARD, 7, 0.02)


def paper(b, w=0.30, d=0.21, col=(0.90, 0.89, 0.85)):
    b.box((0, 0.008, 0), (w, 0.014, d), col, BOARD, r=0.003); b.box((0.012, 0.018, 0.006), (w * 0.96, 0.006, d * 0.94), col, BOARD, 0.05, r=0.002)
    for i in range(6): b.box((-0.06 + (i % 2) * 0.12, 0.0215, -0.055 + (i // 2) * 0.045), (0.10, 0.001, 0.028), (0.62, 0.62, 0.62), PLAIN, 0.05, faces="Y", r=0.0)


def cup(b, col=(0.94, 0.94, 0.92)): b.lathe((0, 0, 0), (0, 1, 0), [(0, 0.026), (0.09, 0.037), (0.09, 0.040), (0.098, 0.040), (0.102, 0.034)], col, PLAIN, 12); b.lathe((0, 0.025, 0), (0, 1, 0), [(0, 0.031), (0.04, 0.0355)], (0.60, 0.44, 0.32), CLOTH, 12, caps=False)


def rail(b, x0, x1, z, y=-1.02, big=1.0):
    """A railway line along x: its foot, its web, its head."""
    b.span((x0, y - 0.012, z - 0.070), (x1, y + 0.012, z + 0.070), (0.44, 0.36, 0.31), METAL, "YzZ", r=0.0); b.span((x0, y + 0.012, z - 0.012), (x1, y + 0.095, z + 0.012), (0.42, 0.33, 0.28), METAL, "zZ", r=0.0); b.span((x0, y + 0.092, z - 0.036), (x1, y + 0.140, z + 0.036), (0.66, 0.66, 0.67), METAL, "yYzZ", r=0.008)


def bed(b, x0, x1, prof, col=(0.50, 0.47, 0.45), step=0.55, rough=0.030, seed=4):
    """Stones between the lines: prof = [(z, y), ...]."""
    rng = np.random.default_rng(seed); zs = np.concatenate([np.linspace(prof[i][0], prof[i + 1][0], max(2, int(abs(prof[i + 1][0] - prof[i][0]) / 0.30) + 1))[:-1] for i in range(len(prof) - 1)] + [[prof[-1][0]]]); ys = np.interp(zs, [p[0] for p in prof], [p[1] for p in prof]) if prof[-1][0] > prof[0][0] else np.interp(-zs, [-p[0] for p in prof], [p[1] for p in prof]); n = max(1, int(round((x1 - x0) / 8))); c = int(8 / step) + 1; rows = (c - 1) * n + 1; xs = np.linspace(x0, x1, rows); j = rng.normal(0, 1, (len(zs), rows)); j = (j + np.roll(j, 1, 1)) * 0.5; j[0] = j[-1] = 0
    for i in range(n):
        s = slice(i * (c - 1), (i + 1) * (c - 1) + 1); X, Z = np.meshgrid(xs[s], zs); P = np.stack([X, ys[:, None] + j[:, s] * rough, Z], -1); b.add(up(grid(P, None, np.stack([X, -Z], -1), 8, abs(zs[-1] - zs[0]), col, GRAVEL)))


def up(g):
    """Whichever way it was made, it faces up."""
    a, c, d = (g.P[g.F[:, i]] for i in range(3))
    if np.cross(c - a, d - a)[:, 1].mean() < 0: g.F = g.F[:, ::-1].copy()
    if g.N[:, 1].mean() < 0: g.N = -g.N
    return g


def shard(b, p, turn, r=0.3, high=0.05, col=(0.80, 0.78, 0.75), kind=SLAB, seed=0, tilt=(0, 0)):
    """A broken piece of floor."""
    rng = np.random.default_rng(seed); n = rng.integers(5, 8); a = np.sort(rng.uniform(0, 2 * math.pi, n)); 
    if np.max(np.diff(np.append(a, a[0] + 2 * math.pi))) > 2.4: a = np.linspace(0, 2 * math.pi, n, endpoint=False) + rng.uniform(0, 0.5, n)
    q = np.stack([np.cos(a), np.sin(a)], 1) * r * rng.uniform(0.6, 1.1, (n, 1))
    with at(b, p, turn, tilt):
        top = [(x, high, -z) for x, z in q]; b.add(Patch(top, [[0, 1, 0]] * n, q, (q - q.min(0)) / np.ptp(q, 0), [[0, i, i + 1] for i in range(1, n - 1)], *np.ptp(q, 0), col, kind))
        for i in range(n): u, v = q[i], q[(i + 1) % n]; b.quad((u[0], 0, -u[1]), (v[0], 0, -v[1]), (v[0], high, -v[1]), (u[0], high, -u[1]), (0.62, 0.60, 0.57), CONCRETE)


def vine(b, a, l, seed=0, r=0.010, col=(0.40, 0.33, 0.22), away=(0, 0, 1), sway=0.10):
    """Hanging down, or climbing (l < 0). -> its points, for leaves."""
    rng = np.random.default_rng(seed); n = max(4, int(abs(l) / 0.22)); p = np.asarray(a, float); out = [p.copy()]; d = np.zeros(3); away = np.asarray(away, float); side = np.cross(away, [0, 1, 0])
    for i in range(n): d = d * 0.7 + side * rng.normal(0, sway * 0.4) + away * rng.normal(0, sway * 0.12); p = p + np.array([0, -l / n, 0]) + d; out.append(p.copy())
    b.tube(out, np.linspace(r, r * 0.35, len(out)), col, BARK, 5, caps=False); return out
