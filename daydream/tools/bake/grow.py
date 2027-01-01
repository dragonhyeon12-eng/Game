"""Things that grow, bigger than grass: trees, bushes, hedges, ferns, ivy, things that hang. Wood is a shape like any other; leaves are sprays from
places/leaves.png (tools/bake/leaves.py), drawn by shaders/foliage.gdshader. A spray's colour isn't one: how open it is to the sky, which green, how much it sways."""
import math
import numpy as np
from real import *
from real import PROBE, SPRAY

CELL = {"broad": 0, "slim": 1, "box": 2, "ivy": 3, "blossom": 4, "hang": 5, "fern": 6, "blades": 7}


class Crown:
    """Sprays, gathered until it's known how much they shade each other."""
    def __init__(s): s.c, s.x, s.y, s.n, s.cell, s.hue, s.sway = [], [], [], [], [], [], []
    def put(s, c, x, y, n, cell, hue=0.5, sway=0.3):
        """c: the foot of it (hanging ones: the top); x: half across; y: all the way up; n: which way it's lit from."""
        s.c.append(np.asarray(c, float)); s.x.append(np.asarray(x, float)); s.y.append(np.asarray(y, float)); s.n.append(unit(n)); s.cell.append(CELL[cell]); s.hue.append(hue); s.sway.append(sway)
    def into(s, b, floor=None, dark=0.10, rays=20, thick=0.55, solid=None):
        """thick: how much light one spray stops. floor: the height of the ground. solid: something else that shades it: a function of points -> True inside."""
        if not s.c: return
        import bpy; from mathutils.bvhtree import BVHTree; from mathutils import Vector
        c, x, y, n = (np.array(q) for q in (s.c, s.x, s.y, s.n)); m = len(c); P = np.stack([c - x, c + x, c + x + y, c - x + y], 1); mid = c + y * 0.5; F = np.arange(m * 4).reshape(m, 4); tree = BVHTree.FromPolygons(P.reshape(-1, 3).tolist(), F.tolist()); g = (np.arange(rays) + 0.5) / rays; up = 1 - 1.55 * g; an = np.arange(rays) * 2.39996; D = np.stack([np.sqrt(np.maximum(1 - up ** 2, 0)) * np.cos(an), up, np.sqrt(np.maximum(1 - up ** 2, 0)) * np.sin(an)], 1); w = np.maximum(D[:, 1] + 0.75, 0.08); w /= w.sum(); open_ = np.zeros(m)
        for i in range(m):
            for d, q in zip(D, w):
                l = 1.0; o = Vector(mid[i] + d * 0.02); v = Vector(d)
                for _ in range(5):
                    h = tree.ray_cast(o, v, 12.0)
                    if h[0] is None: break
                    if h[2] != i: l *= 1 - thick
                    o = h[0] + v * 0.012
                if floor is not None and d[1] < 0 and mid[i][1] - floor < 3.0: l *= 0.5
                if solid is not None and any(solid(mid[i] + d * t) for t in (0.25, 0.6)): l *= 0.25
                open_[i] += q * l
        open_ = dark + (1 - dark) * np.clip(open_ * 1.18, 0, 1); u0 = np.array([q % 4 for q in s.cell]) / 4.0; v0 = np.array([q // 4 for q in s.cell]) / 2.0; U = np.stack([np.stack([u0 + 0.25 * a, v0 + 0.5 * (1 - e)], -1) for a, e in ((0, 0), (1, 0), (1, 1), (0, 1))], 1); foot = np.array([[0.55, 0.55, 1.0, 1.0]])
        if getattr(s, "hung", False): U = U[:, [3, 2, 1, 0]]
        for a, e in getattr(s, "halves", []): U[a, 2:, 1] = U[a, 0, 1] - 0.24; U[e, :2, 1] = U[a, 0, 1] - 0.24
        C = np.stack([open_[:, None] * np.array([[0.86, 0.86, 1.06, 1.06]]), np.repeat(np.array(s.hue)[:, None], 4, 1), np.array(s.sway)[:, None] * foot], -1)
        q = Patch(P.reshape(-1, 3), np.repeat(n, 4, 0), U.reshape(-1, 2), np.zeros((m * 4, 2)), np.concatenate([F[:, [0, 1, 2]], F[:, [0, 2, 3]]]), 1, 1, np.clip(C, 0, 1).reshape(-1, 3), SPRAY, 0.0); b.add(q); q.of = []
        for i in range(m): e = any_across(n[i]) * 0.004; f = np.cross(n[i], e); o = mid[i] + n[i] * 0.02; q.of.append(b.add(Patch([o - e - f, o + e - f, o + e + f, o - e + f], [n[i]] * 4, [[0, 0], [1, 0], [1, 1], [0, 1]], [[0, 0], [1, 0], [1, 1], [0, 1]], [[0, 1, 2], [0, 2, 3]], 0.008, 0.008, (0.5, 0.5, 0.5), PROBE)))


def turned(v, axis, a): axis = unit(axis); return v * math.cos(a) + np.cross(axis, v) * math.sin(a) + axis * (axis @ v) * (1 - math.cos(a))
def any_across(d): return unit(np.cross(d, [0.3, 0.2, 1.0] if abs(d[1]) > 0.7 else [0, 1, 0]))


def tree(b, p=(0, 0, 0), seed=1, high=5.6, wide=2.3, thick=0.15, leaf="broad", size=0.62, bark=(0.44, 0.37, 0.30), clear=0.36, hue=0.5, many=1.0, tidy=0.5):
    """clear: how much of it is bare trunk. tidy: 1: a round head; 0: goes where it likes."""
    r = np.random.default_rng(seed); p = np.asarray(p, float); crown = Crown(); mid = p + [0, high * (clear + (1 - clear) * 0.50), 0]; half = np.array([wide, high * (1 - clear) * 0.55, wide]); tips = []
    def grow(a, d, l, th, deep):
        n = 5 if deep < 2 else 4; pts = [a]; rs = [th]
        for i in range(n):
            d = unit(d + r.normal(0, 0.12 + 0.05 * deep, 3) + np.array([0, 0.10 if deep else 0.02, 0])); q = (pts[-1] - mid) / half; far = np.linalg.norm(q)
            if deep and far > 0.92: d = unit(d - unit(q / half) * 0.5 * (far - 0.80) * 2)
            pts.append(pts[-1] + d * l / n); rs.append(th * (1 - 0.42 * (i + 1) / n))
        b.tube(pts, rs, bark, BARK, [11, 8, 6, 4][min(deep, 3)], caps=False)
        if deep >= 3 or th < 0.012: tips.append((pts[-1], d)); tips.append((pts[2], d)); return
        for i in range([5, 4, 3, 3][deep] if deep else 5):
            k = r.uniform(0.35, 1.0) if deep else 0.62 + 0.38 * i / 4; j = min(n - 1, int(k * n)); at = pts[j] + (pts[j + 1] - pts[j]) * (k * n - j); side = turned(any_across(d), d, i * 2.4 + r.uniform(-0.5, 0.5) + seed); lean_ = r.uniform(0.55, 1.05); nd = unit(d * math.cos(lean_) + side * math.sin(lean_)); grow(at, nd, l * r.uniform(0.50, 0.72) * ([wide / high * 2.1, 1, 1, 1][deep]), rs[j] * r.uniform(0.45, 0.62), deep + 1)
        tips.append((pts[-1], d))
    foot = [p + [0, -0.12, 0]] ; lean_ = unit([r.normal(0, 0.05), 1, r.normal(0, 0.05)])
    b.lathe(p + [0, -0.10, 0], lean_, [(0, thick * 1.7), (0.10, thick * 1.35), (0.24, thick * 1.12), (0.42, thick)], bark, BARK, 11, caps=False); grow(p + lean_ * 0.30, lean_, high * (clear + 0.34), thick, 0)
    for q, d in tips:
        for i in range(int(round(3 * many)) if r.random() < 0.8 else int(round(4 * many))):
            y = unit(d * 0.7 + r.normal(0, 0.75, 3) + [0, 0.12, 0]); x = turned(any_across(y), y, r.uniform(0, 6.28)); s = size * r.uniform(0.75, 1.2); o = q - y * s * 0.25 + r.normal(0, 0.08, 3); n = (o + y * s * 0.5 - mid) / half; crown.put(o, x * s * 0.5, y * s, n + r.normal(0, 0.18, 3) + [0, 0.15, 0], leaf, np.clip(hue + r.normal(0, 0.16), 0, 1), 0.25 + 0.55 * min(1, np.linalg.norm(n)))
    crown.into(b, p[1]); return mid


def bush(b, p=(0, 0, 0), seed=1, size=(0.62, 0.95, 0.58), leaf="broad", spray=0.34, many=70, flowers=0.0, hue=0.5, bark=(0.40, 0.33, 0.26)):
    """A low round one; size: half across, how high, half along."""
    r = np.random.default_rng(seed); p = np.asarray(p, float); size = np.asarray(size, float); crown = Crown(); mid = p + [0, size[1] * 0.45, 0]
    for i in range(7): a = i * 0.9 + r.uniform(-0.3, 0.3); q = p + np.array([math.cos(a) * size[0] * 0.6, size[1] * r.uniform(0.55, 0.85), math.sin(a) * size[2] * 0.6]); b.tube([p + [0, -0.05, 0], (p + q) / 2 + [math.cos(a) * 0.04, 0.05, math.sin(a) * 0.04], q], [0.014, 0.004], bark, BARK, 4, caps=False)
    for i in range(many):
        u = 1 - (i + 0.5) / many * 1.62; a = i * 2.39996 + r.uniform(-0.2, 0.2); w = 1 + 0.14 * math.sin(a * 3 + seed) + 0.10 * math.sin(a * 2 + u * 5 + seed * 2); s = math.sqrt(max(0, 1 - u * u)); d = np.array([s * math.cos(a), u, s * math.sin(a)]); out = d * w; k = r.choice([0.98, 0.72], p=[0.75, 0.25]); q = np.array([mid[0] + out[0] * size[0] * k, p[1] + size[1] * 0.46 + out[1] * size[1] * 0.50 * k, mid[2] + out[2] * size[2] * k]); n = unit(d / np.array([size[0], size[1] * 0.5, size[2]])); y = unit(n * 0.55 + r.normal(0, 0.45, 3) + [0, 0.45, 0]); x = turned(any_across(y), y, r.uniform(0, 6.28)); x = unit(np.cross(y, n) + r.normal(0, 0.3, 3)); x = unit(x - y * (x @ y)); l = spray * r.uniform(0.75, 1.2); crown.put(q - y * l * 0.6, x * l * 0.5, y * l, n + r.normal(0, 0.15, 3), "blossom" if r.random() < flowers else leaf, np.clip(hue + r.normal(0, 0.15), 0, 1), 0.10 + 0.25 * max(u, 0))
    crown.into(b, p[1])


def hedge(b, size=(0.62, 1.04, 5.0), seed=1, col=(0.20, 0.27, 0.10), spray=0.25, every=0.165, ragged=0.03, lean=0.0):
    """Clipped, but not today: a dark inside, and leaves all over it. Its foot's at the origin, along z."""
    r = np.random.default_rng(seed); w, h, l = size; crown = Crown(); e = 0.06; top = lambda z: h + 0.045 * math.sin(z * 1.7 + seed) + 0.03 * math.sin(z * 4.1 + seed * 2)
    b.box((0, h * 0.5 - e * 0.5, 0), (w - e * 2, h - e, l - e * 2), col, LEAF, faces="xXYzZ")
    sides = [((-w / 2, 0, -l / 2), (0, 0, 1), (0, 1, 0), l, h, (-1, 0, 0)), ((w / 2, 0, l / 2), (0, 0, -1), (0, 1, 0), l, h, (1, 0, 0)), ((-w / 2, h, l / 2), (1, 0, 0), (0, 0, -1), w, l, (0, 1, 0)), ((w / 2, 0, -l / 2), (-1, 0, 0), (0, 1, 0), w, h, (0, 0, -1)), ((-w / 2, 0, l / 2), (1, 0, 0), (0, 1, 0), w, h, (0, 0, 1))]
    for o, u, v, a, c, n in sides:
        o, u, v, n = (np.asarray(q, float) for q in (o, u, v, n)); nu, nv = max(2, round(a / every)), max(2, round(c / every))
        for i in range(nu):
            for j in range(nv):
                q = o + u * a * (i + r.uniform(0.2, 0.8)) / nu + v * c * (j + r.uniform(0.2, 0.8)) / nv; q[1] += (top(q[2]) - h) * (q[1] / h); q += n * r.uniform(-0.05, ragged); s = spray * r.uniform(0.8, 1.2); t = r.uniform(0, 6.28); nn = unit(n + r.normal(0, 0.22, 3)); x = unit(np.cross(nn, [0.3, 0.8, 0.5])); y = np.cross(nn, x); x, y = x * math.cos(t) + y * math.sin(t), y * math.cos(t) - x * math.sin(t); crown.put(q - y * s * 0.5, x * s * 0.5, y * s, n + r.normal(0, 0.25, 3) + [0, 0.2, 0], "box", np.clip(0.42 + r.normal(0, 0.14) + 0.10 * math.sin(q[2] * 0.9 + seed), 0, 1), 0.05)
    crown.into(b, 0.0, solid=lambda q: abs(q[0]) < w / 2 - e and 0 < q[1] < h - e and abs(q[2]) < l / 2 - e, rays=10)


def fern(b, p, seed=1, size=0.6, n=9, hue=0.5):
    r = np.random.default_rng(seed); crown = Crown(); p = np.asarray(p, float)
    for i in range(n):
        a = i * 2.39996 + r.uniform(-0.3, 0.3); d = np.array([math.cos(a), 0, math.sin(a)]); s = size * r.uniform(0.75, 1.15); rise = r.uniform(0.6, 1.1); side = np.array([-d[2], 0, d[0]]); a0 = p.copy(); last = None
        y = d * math.cos(rise) + np.array([0, math.sin(rise), 0]); y2 = d * math.cos(rise - 0.75) + np.array([0, math.sin(rise - 0.75), 0]); bent(crown, p, side * s * 0.26, [y * s * 0.5, y2 * s * 0.55], "fern", hue + r.normal(0, 0.1), 0.35)
    crown.into(b, p[1], thick=0.4)


def bent(crown, p, x, ys, cell, hue, sway):
    """One spray in two pieces, so that it can droop: they share the picture between them."""
    crown.put(p, x, np.asarray(ys[0]), np.array([0, 1.0, 0]) + unit(ys[0]) * 0.3, cell, float(np.clip(hue, 0, 1)), sway * 0.6); crown.put(np.asarray(p) + ys[0], x, np.asarray(ys[1]), np.array([0, 1.0, 0]) + unit(ys[1]) * 0.3, cell, float(np.clip(hue, 0, 1)), sway); crown.halves = getattr(crown, "halves", []) + [(len(crown.c) - 2, len(crown.c) - 1)]


def blades(b, p, seed=1, size=0.8, n=5, hue=0.5):
    r = np.random.default_rng(seed); crown = Crown(); p = np.asarray(p, float)
    for i in range(n): a = i * math.pi / n + r.uniform(-0.2, 0.2); s = size * r.uniform(0.8, 1.15); y = unit([r.normal(0, 0.12), 1, r.normal(0, 0.12)]); x = np.array([math.cos(a), 0, math.sin(a)]); crown.put(p + [r.normal(0, 0.03), -0.02, r.normal(0, 0.03)], x * s * 0.5, y * s, [math.sin(a) * 0.3, 1, -math.cos(a) * 0.3], "blades", np.clip(hue + r.normal(0, 0.1), 0, 1), 0.6)
    crown.into(b, p[1], thick=0.25)


def ivy(b, o, u, v, n, w, h, seed=1, many=None, spray=0.42, shape=None, cell="ivy", hue=0.45, off=0.03):
    """Up a wall (or down one, if v points down): stems that start at the foot, wander, and branch; thick low down, thinner and smaller toward the tips.
    o: its first corner, u: along, v: the way it grows, n: out. many: about how many sprays."""
    r = np.random.default_rng(seed); o, u, v, n = (np.asarray(q, float) for q in (o, u, v, n)); crown = Crown(); many = many or int(w * h * 14); fall = v if v[1] < -0.3 else -v; step = spray * 0.42; tips = []; wood = (0.36, 0.28, 0.21)
    for i in range(max(2, round(w * 1.3))): tips.append([w * (i + r.uniform(0.15, 0.85)) / max(2, round(w * 1.3)), 0.0, r.normal(0, 0.25), h * r.uniform(0.62, 1.0) * (1.0 if r.random() < 0.7 else 0.55), 1.0])
    put = 0; lines = []
    while tips and put < many:
        x, y, a, far, thick = tips.pop(0); line = [(x, y)]; long = max(far - y, step * 2); gone = 0.0; bend = r.normal(0, 0.10)
        while gone < long and put < many * 1.15:
            a = a * 0.90 + r.normal(0, 0.24) + bend * 0.3; x += math.sin(a) * step; y += math.cos(a) * step * (0.55 + 0.45 * abs(math.cos(a))); gone += step
            if x < spray * 0.18 or x > w - spray * 0.18: a = -a * 0.7; x = float(np.clip(x, spray * 0.18, max(w - spray * 0.18, spray * 0.19)))
            if y > h or y < 0: break
            line.append((x, y)); t = gone / long
            for _ in range(2 if t < 0.35 and r.random() < 0.6 * thick else 1):
                if shape and r.random() > shape(x / w, y / h): continue
                if t > 0.25 and r.random() < 0.12: continue                      # (bare bits)
                k = spray * r.uniform(0.75, 1.2) * (1.12 - 0.62 * t) * (0.75 + 0.25 * thick); q = o + u * float(np.clip(x + r.normal(0, spray * 0.20), 0.0, w)) + v * (y + r.normal(0, spray * 0.15)) + n * (r.uniform(0.3, 1.7) * off + 0.02 * r.random()) - fall * k * 0.45
                z = r.normal(0, 0.55); d = fall * math.cos(z) + u * math.sin(z); e = u * math.cos(z) - fall * math.sin(z); crown.put(q, e * k * 0.5, d * k + n * r.uniform(-0.02, 0.12) * k * 2, n + np.array([0, 0.45, 0]) + r.normal(0, 0.3, 3), cell, np.clip(hue + r.normal(0, 0.13) + 0.12 * t, 0, 1), 0.10); put += 1
            if t > 0.12 and r.random() < (0.16 if thick > 0.6 else 0.06): tips.append([x, y, a + r.choice([-1, 1]) * r.uniform(0.6, 1.3), min(h, y + (long - gone) * r.uniform(0.5, 1.0)), thick * 0.6])
        if len(line) > 2: lines.append((line, thick))
    for line, thick in lines:
        p = [o + u * x + v * y + n * (0.010 + 0.004 * thick) for x, y in line[::2] + ([line[-1]] if len(line) % 2 == 0 else [])]
        if len(p) > 1: b.tube(p, [0.011 * thick * (1 - 0.75 * i / (len(p) - 1)) + 0.002 for i in range(len(p))], wood, BARK, 4, caps=False)
    flip(crown); crown.into(b, thick=0.35, rays=12)


def flip(crown): crown.hung = True


def hang(b, p, l, seed=1, w=0.5, n=3, hue=0.5):
    """Strands from above."""
    r = np.random.default_rng(seed); crown = Crown(); p = np.asarray(p, float)
    for i in range(n): a = r.uniform(0, 3.14); x = np.array([math.cos(a), 0, math.sin(a)]); s = l * r.uniform(0.65, 1.1); crown.put(p + r.normal(0, w * 0.10, 3) * [1, 0.1, 1], x * min(w, s * 0.5) * 0.5, np.array([r.normal(0, 0.04), -1, r.normal(0, 0.04)]) * s, [math.sin(a), 0.6, -math.cos(a)], "hang", np.clip(hue + r.normal(0, 0.12), 0, 1), 0.7)
    flip(crown); crown.into(b, thick=0.3, rays=12)
