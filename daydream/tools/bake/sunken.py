"""What the boat goes past in its glass corridor (stop 9): the same white baths again, drowned, and far too big. Tiled floors that step down into the deep,
pillars that go up through the surface, an arcade with daylight behind it, a slide that winds down round one of them, and what's taken to growing there.
    python tools/bake/sunken.py [look <picture>]
Writes places/sunken.glb (UV: where its light is, UV2.x: what it's made of), places/sunken_light.png (the light on it) and places/reef.bin (the corals: where
each stands; they're modelled in reef.py)."""
import json
from kit import *

X0, X1, Z0, Z1, TOP = 8.1, 115.9, 11.45, 73.9, 15.6
WALL, FLOOR, TEAL, NAVY, WHITE, GLASS, SLIDE, STEEL, RED = range(9)
CH = []                                    # every patch: its points in rows, what it's of, how finely it's lit, and whether it's round


def grid(P, kind, fine=6.0, smooth=False, lit=True): CH.append((np.asarray(P, float), kind, fine, smooth, lit))
def quad(a, b, c, d, kind, fine=6.0, lit=True): grid([[a, b], [d, c]], kind, fine, False, lit)


def turned(i, to=None, off=None, inside=False):
    """Patches from the i-th on face `to` (a direction), or away from the point `off` (`inside`: toward it)."""
    for k in range(i, len(CH)):
        P = CH[k][0]; c = P[:-1, :-1] + P[1:, 1:] + P[:-1, 1:] + P[1:, :-1]; n = np.cross(P[:-1, 1:] - P[1:, :-1], P[1:, 1:] - P[:-1, :-1]); w = np.broadcast_to(np.asarray(to, float), n.shape) if to is not None else (c / 4 - np.asarray(off, float)) * (-1 if inside else 1)
        if (n * w).sum() < 0: CH[k] = (P[:, ::-1],) + CH[k][1:]


def block(x0, x1, y0, y1, z0, z1, kind, fine=6.0, top=None, sides="xXzZ", cap=True):
    """Seen from outside. `top`: what its top's of, if it's something else."""
    if "z" in sides: quad((x0, y0, z0), (x0, y1, z0), (x1, y1, z0), (x1, y0, z0), kind, fine)
    if "Z" in sides: quad((x1, y0, z1), (x1, y1, z1), (x0, y1, z1), (x0, y0, z1), kind, fine)
    if "x" in sides: quad((x0, y0, z1), (x0, y1, z1), (x0, y1, z0), (x0, y0, z0), kind, fine)
    if "X" in sides: quad((x1, y0, z0), (x1, y1, z0), (x1, y1, z1), (x1, y0, z1), kind, fine)
    if cap: quad((x0, y1, z0), (x0, y1, z1), (x1, y1, z1), (x1, y1, z0), kind if top is None else top, fine)


def wall(a, b, y0, y1, kind, holes=(), deep=0.5, fine=5.0, pane=None, trim=TEAL, back=False):
    """From a to b (x, z), seen with a on your left. holes: [middle (m along), half as wide, sill, where its arch starts]. deep: how thick it is there."""
    a, b = np.array(a, float), np.array(b, float); L = np.hypot(*(b - a)); d = (b - a) / L; n = np.array((-d[1], d[0])); N = (n[0], 0, n[1]); at = lambda u, y, w=0.0: (a[0] + d[0] * u - n[0] * w, y, a[1] + d[1] * u - n[1] * w); u0 = 0.0          # (n: toward you)
    for u, h, s, t in sorted(holes) + [(L, 0, 0, 0)]:
        q = u - h if h else L; i0 = len(CH)
        if q > u0 + 1e-6: k = max(1, int((q - u0) / 24)); [quad(at(u0 + (q - u0) * i / k, y0), at(u0 + (q - u0) * i / k, y1), at(u0 + (q - u0) * (i + 1) / k, y1), at(u0 + (q - u0) * (i + 1) / k, y0), kind, fine) for i in range(k)]; turned(i0, N)
        if not h: break
        A = np.linspace(math.pi, 0, 17); arc = [(u + math.cos(t_) * h, t + math.sin(t_) * h) for t_ in A]; grid([[at(x, y) for x, y in arc], [at(x, y1) for x, y in arc]], kind, fine)
        if s > y0: quad(at(u - h, y0), at(u - h, s), at(u + h, s), at(u + h, y0), kind, fine)
        turned(i0, N); i0 = len(CH); mid = at(u, (s + t) / 2, deep / 2)
        edge = [(u - h, s)] + arc + [(u + h, s)]; grid([[at(x, y, deep) for x, y in edge], [at(x, y) for x, y in edge]], WHITE, fine); quad(at(u - h, s), at(u - h, s, deep), at(u + h, s, deep), at(u + h, s), WHITE, fine); turned(i0, None, mid, True); i0 = len(CH)
        if trim is not None:               # a raised edge round it
            w, r = 0.34, 0.06; out = [(u - h - w, s)] + [(u + math.cos(t_) * (h + w), t + math.sin(t_) * (h + w)) for t_ in A] + [(u + h + w, s)]; grid([[at(x, y, -r) for x, y in edge], [at(x, y, -r) for x, y in out]], trim, fine); turned(i0, N); i0 = len(CH); grid([[at(x, y, 0) for x, y in edge], [at(x, y, -r) for x, y in edge]], trim, fine); turned(i0, None, mid, True); i0 = len(CH); grid([[at(x, y, -r) for x, y in out], [at(x, y, 0) for x, y in out]], trim, fine); turned(i0, None, mid); i0 = len(CH)
        if pane is not None:
            grid([[at(x, s, deep - 0.08) for x, y in arc], [at(x, y, deep - 0.08) for x, y in arc]], GLASS, 1.0, False, False)
            for x in np.linspace(-h, h, pane + 1)[1:-1]: y = t + math.sqrt(h * h - x * x); quad(at(u + x - 0.05, s, deep - 0.14), at(u + x - 0.05, y, deep - 0.14), at(u + x + 0.05, y, deep - 0.14), at(u + x + 0.05, s, deep - 0.14), WHITE, 3)
            for y in np.arange(s + (t - s) / max(1, round((t - s) / 1.7)), t + 0.01, (t - s) / max(1, round((t - s) / 1.7))): quad(at(u - h, y - 0.05, deep - 0.15), at(u - h, y + 0.05, deep - 0.15), at(u + h, y + 0.05, deep - 0.15), at(u + h, y - 0.05, deep - 0.15), WHITE, 3)
        turned(i0, N)
        u0 = u + h


def pipe(pts, r, kind, sides=10, fine=8.0, lit=True, ends=False):
    P = np.array(pts, float); T = np.gradient(P, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]; up = np.array((0.0, 1, 0)); rows = []; a = np.linspace(0, math.tau, sides + 1); R = np.broadcast_to(r, len(P)); s = None
    for p, t, q in zip(P, T, R): s = np.cross(t, up if abs(t[1]) < 0.9 else np.array((0.0, 0, 1))) if s is None else s - t * s.dot(t); s = s / np.linalg.norm(s); b = np.cross(s, t); rows.append([p + (s * math.cos(x) + b * math.sin(x)) * q for x in a])
    i0 = len(CH); grid(rows, kind, fine, True, lit); Q = CH[i0][0]; n = np.cross(Q[0, 1] - Q[0, 0], Q[1, 0] - Q[0, 0])
    if (n.dot(Q[0, 0] - P[0]) < 0) != ends: CH[i0] = (Q[:, ::-1],) + CH[i0][1:]


def stairs(x0, x1, z0, y0, n, rise, tread):
    """Down, away from you."""
    for i in range(n): y = y0 - i * rise; z = z0 + i * tread; quad((x0, y - rise, z), (x1, y - rise, z), (x1, y, z), (x0, y, z), WHITE, 3.0); quad((x0, y - rise, z + 0.14), (x0, y - rise, z + tread), (x1, y - rise, z + tread), (x1, y - rise, z + 0.14), WHITE, 3.0); quad((x0, y - rise, z), (x0, y - rise, z + 0.14), (x1, y - rise, z + 0.14), (x1, y - rise, z), WHITE, 3.0)
    for i in range(n + 1): y = y0 - i * rise; z = z0 + i * tread; quad((x0, y + 0.004, z - 0.12), (x0, y + 0.004, z), (x1, y + 0.004, z), (x1, y + 0.004, z - 0.12), NAVY, 3.0)


PILLARS = [(24, 27, 0.8), (46, 27, 0.8), (68, 27, 0.8), (90, 27, 0.8), (14, 43, 1.1), (38, 43, 1.1), (50, 43, 1.1), (62, 43, 1.1), (88, 46, 1.1), (110, 43, 1.1)]
PLINTHS = [(27.0, -2.72), (35.6, -2.45), (43.9, -2.90), (53.2, -2.40), (61.3, -2.80), (70.6, -2.50), (79.2, -2.85)]
NEAR, MIDDLE, LOW = -4.6, -8.8, -21.0      # the three floors
SPIRAL = (100.0, 35.0)


def build():
    f = FLOOR; wide = lambda y, z0, z1, k, d: [quad((a, y, z0), (a, y, z1), (b, y, z1), (b, y, z0), k, d) for a, b in zip(np.linspace(X0, X1, 6)[:-1], np.linspace(X0, X1, 6)[1:])]
    # the near side: a ledge along the wall, and the wall, with lamps in it. (Where the boat comes in there's a passage in the way: x 84.6 to 89.4)
    wide(-2.72, Z0, 13.2, TEAL, 5.0); [quad((a, -4.6, 13.2), (b, -4.6, 13.2), (b, -2.72, 13.2), (a, -2.72, 13.2), WHITE, 4.0) for a, b in ((X0, 60), (60, X1))]; wide(NEAR, 13.2, 36.0, f, 7.0)
    wall((X0, Z0), (84.6, Z0), -2.72, TOP, WALL, [(x - X0, 1.5, 3.6, 9.2) for x in (80, 69, 58, 47, 36, 25)], 0.35, 6.0, 3, None); wall((89.4, Z0), (X1, Z0), -2.72, TOP, WALL, [(101 - 89.4, 1.5, 3.6, 9.2)], 0.35, 5.0, 3, None); i0 = len(CH); quad((89.4, 3.35, Z0), (89.4, TOP, Z0), (84.6, TOP, Z0), (84.6, 3.35, Z0), WALL, 5.0); quad((89.4, -2.72, Z0), (89.4, -1.65, Z0), (84.6, -1.65, Z0), (84.6, -2.72, Z0), WALL, 5.0); turned(i0, (0, 0, 1))
    for x in (30.5, 41.5, 52.5, 63.5, 74.5): block(x - 0.45, x + 0.45, -2.72, TOP, Z0, Z0 + 0.32, WHITE, 6.0, None, "xXZ", False)
    for x in (30.5, 41.5, 52.5, 63.5, 74.5):          # lamps, round ones, as there are in a pool
        i0 = len(CH); a = np.linspace(0, math.tau, 21); grid([[(x + math.cos(t) * r, 0.9 + math.sin(t) * r, Z0 + 0.32 + d) for t in a] for r, d in ((0.40, 0.0), (0.40, 0.07), (0.30, 0.09))], STEEL, 10.0, False); grid([[(x + math.cos(t) * r, 0.9 + math.sin(t) * r, Z0 + 0.40 + d) for t in a] for r, d in ((0.31, 0.0), (0.18, 0.04), (0.001, 0.05))], GLASS, 1.0, True, False); turned(i0, (0, 0, 1))
    # the ends
    wall((X0, Z1), (X0, Z0), LOW, TOP, WALL, [(Z1 - z, 2.2, 1.0, 7.4) for z in (28, 37, 46, 62)], 0.6, 4.0, 4); wall((X1, Z0), (X1, Z1), LOW, TOP, WALL, [(z - Z0, 2.2, 1.0, 7.4) for z in (20, 29, 38, 47, 62)], 0.6, 4.0, 4)
    # down some steps, to where the lanes are
    stairs(X0, X1, 36.0, NEAR, 12, 0.35, 0.36); wide(MIDDLE, 36.0 + 12 * 0.36, 53.2, f, 6.0)
    # the arcade, and the light beyond it
    H = [(x - X0, 3.1, MIDDLE, 3.4) for x in np.arange(17.0, 112.0, 11.0)]; wall((X1, 52.0), (X0, 52.0), MIDDLE, TOP, WALL, [(X1 - X0 - u, h, s, t) for u, h, s, t in H], 1.2, 5.0)
    for x in np.arange(17.0, 112.0, 11.0): i0 = len(CH); a = np.linspace(0, math.tau, 25); grid([[(x + math.cos(t) * r, 10.4 + math.sin(t) * r, 52.0 - d) for t in a] for r, d in ((1.35, 0.0), (1.35, 0.10), (1.05, 0.10))], TEAL, 5.0); grid([[(x + math.cos(t) * r, 10.4 + math.sin(t) * r, 51.96) for t in a] for r in (1.05, 0.001)], GLASS, 1.0, False, False); turned(i0, (0, 0, -1)); [block(x - 1.05 if k == 0 else x - 0.05, x + 1.05 if k == 0 else x + 0.05, 10.35 if k == 0 else 9.35, 10.45 if k == 0 else 11.45, 51.90, 51.95, WHITE, 3.0, None, "z", False) for k in (0, 1)]
    quad((X0, LOW, 53.2), (X1, LOW, 53.2), (X1, MIDDLE, 53.2), (X0, MIDDLE, 53.2), TEAL, 2.0); wide(LOW, 53.2, Z1, f, 2.0); wall((X1, Z1), (X0, Z1), LOW, TOP, WALL, [(X1 - x, 3.3, -6.0, 7.5) for x in np.arange(17.0, 112.0, 11.0)], 0.5, 3.0, 4)
    # pillars, with a foot and a collar
    for x, z, h in PILLARS:
        y = NEAR if z < 36 else MIDDLE; block(x - h, x + h, y, TOP, z - h, z + h, WALL, 6.0, None, "xXzZ", False); w = h + 0.16; block(x - w, x + w, y, y + 0.9, z - w, z + w, TEAL, 6.0); block(x - w, x + w, 11.6, 12.2, z - w, z + w, TEAL, 5.0); quad((x - w, 11.6, z + w), (x - w, 11.6, z - w), (x + w, 11.6, z - w), (x + w, 11.6, z + w), TEAL, 5.0)
    for x, y in PLINTHS: w = 1.0; block(x - w, x + w, NEAR, y, 20.2, 22.2, WALL, 9.0); block(x - w - 0.05, x + w + 0.05, y - 0.2, y + 0.006, 20.15, 22.25, NAVY, 9.0, WHITE)
    # starting blocks along the top of the steps, and rails going down them
    for x in np.arange(18.7, 112, 11.0): block(x - 0.45, x + 0.45, NEAR, NEAR + 1.15, 34.2, 35.2, WHITE, 8.0, TEAL)
    for x in np.arange(13.0, 112, 22.0): pipe([(x, NEAR - 0.1, 35.4), (x, NEAR + 1.3, 35.4), (x, NEAR + 1.75, 35.55), (x, NEAR + 1.85, 35.9), (x, NEAR + 1.5, 36.5), (x, MIDDLE + 1.9, 40.2), (x, MIDDLE + 1.55, 40.7), (x, MIDDLE - 0.1, 40.75)], 0.075, STEEL, 8)
    # a ladder for somebody thirty metres tall
    for s in (-1, 1): pipe([(33.0 + s * 1.5, TOP + 1, 25.6), (33.0 + s * 1.5, 12.0, 25.6), (33.0 + s * 1.5, NEAR + 1.0, 25.6), (33.0 + s * 1.5, NEAR, 26.4)], 0.24, STEEL, 12)
    for y in np.arange(NEAR + 1.6, TOP, 2.1): block(33.0 - 1.5, 33.0 + 1.5, y - 0.10, y + 0.10, 25.2, 26.0, STEEL, 6.0); quad((31.5, y - 0.10, 26.0), (31.5, y - 0.10, 25.2), (34.5, y - 0.10, 25.2), (34.5, y - 0.10, 26.0), STEEL, 6.0)
    # the slide
    cx, cz = SPIRAL; block(cx - 0.7, cx + 0.7, NEAR, TOP, cz - 0.7, cz + 0.7, WALL, 6.0, None, "xXzZ", False); A = np.linspace(0, math.tau * 2.35, 120); Y = np.linspace(TOP + 1.5, NEAR + 1.9, 120); P = [(cx + math.cos(t) * 5.6, y, cz + math.sin(t) * 5.6) for t, y in zip(A, Y)]; e = np.array(P[-1]); d = e - np.array(P[-2]); d[1] = 0; d /= np.linalg.norm(d); P += [tuple(e + d * k * 0.5 - np.array((0, 0.06 * k, 0))) for k in range(1, 9)]
    pipe(P, 1.15, SLIDE, 18, 6.0); pipe(P[-14:], 1.10, WHITE, 18, 6.0, True, True); [pipe([P[i], tuple(np.array(P[i]) * 0.5 + np.array(P[i + 1]) * 0.5)], 1.27, WHITE, 18, 5.0) for i in range(4, 126, 10)]
    for i in range(14, 120, 20): p = np.array(P[i]); q = np.array((cx, p[1] - 0.2, cz)); pipe([q, p + (q - p) * 0.18], 0.10, STEEL, 6)
    # ropes between the lanes, up on the surface, seen from underneath
    for x in (30.0, 56.0, 76.0):
        pipe([(x + 0.5 * math.sin(z * 0.11), 14.75, z) for z in np.linspace(17, 50, 24)], 0.03, WHITE, 4, 2.0)
        for i, z in enumerate(np.arange(17.3, 50, 0.62)): a = np.linspace(0, math.tau, 9); c = x + 0.5 * math.sin(z * 0.11); grid([[(c + math.cos(t) * r, 14.75 + math.sin(t) * r, z + w) for t in a] for w, r in ((-0.17, 0.05), (-0.15, 0.17), (0.15, 0.17), (0.17, 0.05))], RED if (i // 4) % 2 else WHITE, 2.0, False)


def made():
    """One mesh of it all. Every patch gets its own piece of the light's picture."""
    S = []; [S.append((max(3, int(np.ceil(np.linalg.norm(np.diff(P, axis=1), axis=2).sum(1).max() * f)) + 1) if lit else 2, max(3, int(np.ceil(np.linalg.norm(np.diff(P, axis=0), axis=2).sum(0).max() * f)) + 1) if lit else 2)) for P, k, f, s, lit in CH]
    W = 2048; order = sorted(range(len(S)), key=lambda i: -min(S[i])); at = {}; x = y = row = 0; gap = 3
    for i in order:
        w, h = S[i]; turn = h > w; a, b = (h, w) if turn else (w, h); assert a + gap <= W, a
        if x + a + gap > W: x, y, row = 0, y + row, 0
        at[i] = (x + 1.5, y + 1.5, turn); x += a + gap; row = max(row, b + gap)
    H = y + row; print("%d patches, %d x %d" % (len(CH), W, H)); tall = 64 * math.ceil(H / 64); V, F, U, K, smooth = [], [], [], [], []
    for i, (P, k, f, s, lit) in enumerate(CH):
        n, m = P.shape[:2]; w, h = S[i]; ox, oy, turn = at[i]; du = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=1), axis=2).max(0))]); dv = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=2).max(1))]); du /= du[-1]; dv /= dv[-1]; o = len(V); V += [tuple(p) for p in P.reshape(-1, 3)]; uv = [((ox + b * (h - 1), oy + a * (w - 1)) if turn else (ox + a * (w - 1), oy + b * (h - 1))) for b in dv for a in du]
        for r in range(n - 1):
            for c in range(m - 1): q = [o + r * m + c, o + r * m + c + 1, o + (r + 1) * m + c + 1, o + (r + 1) * m + c]; F.append(q); U += [(uv[j - o][0] / W, 1 - uv[j - o][1] / tall) for j in q]; K.append(k); smooth.append(s)
    return V, F, U, K, smooth, (W, tall)


def corals():
    from reef import TINT
    r = np.random.default_rng(77); out = {}
    def put(k, x, y, z, s, turn=None): t = TINT[k][r.integers(len(TINT[k]))]; j = r.uniform(0.9, 1.08); out.setdefault(k, []).append([round(float(v), 3) for v in (x, y, z, r.uniform(0, math.tau) if turn is None else turn, s, s, t[0] * j, t[1] * j, t[2] * j)])
    for i, (x, y) in enumerate(PLINTHS):
        put("anemone" if i % 2 == 0 else "brain", x + 0.2, y - 0.02, 21.0, (0.95, 0.8)[i % 2]); put(("staghorn", "tubes", "fan", "plates", "fingers", "table", "staghorn")[i], x + 0.5 * (-1) ** i, y - 0.04, 21.6, 0.80)
        if i % 2: put("anemone", x - 0.55, y - 0.02, 20.8, 0.7)
    for i, x in enumerate((23.5, 29, 33.5, 39.5, 44, 50, 55, 61, 66.5, 72, 77.5, 82)):          # along the ledge, here and there
        k = ("fingers", "tubes", "brain", "fan", "staghorn", "anemone", "plates", "brain", "tubes", "staghorn", "fan", "fingers")[i]; put(k, x, -2.76, r.uniform(12.1, 12.5), {"fan": 1.3, "tubes": 1.1}.get(k, 0.8), r.normal(0, 0.4) if k == "fan" else None)
    for x, z, h in PILLARS[:4]:            # on the pillars' feet, and round them
        for k, dx, dz, s, y in (("table", -0.95, -1.5, 1.5, NEAR), ("staghorn", 1.3, -1.2, 1.7, NEAR), ("tubes", 0.2, -1.55, 1.9, NEAR), ("plates", -1.6, 0.3, 1.5, NEAR)): put(k, x + dx, y - 0.05, z + dz, s * r.uniform(0.85, 1.15))
    return out


if __name__ == "__main__":
    reset("sunken", 64); build(); V, F, U, K, smooth, size = made(); me = bpy.data.meshes.new("sunken"); me.from_pydata([g(*v) for v in V], [], F); [me.uv_layers.new(name=n) for n in ("light", "kind")]; me.uv_layers[0].data.foreach_set("uv", np.array(U, np.float32).ravel()); me.uv_layers[1].data.foreach_set("uv", np.repeat(np.array([(k, 0.0) for k in K], np.float32), 4, 0).ravel()); me.polygons.foreach_set("use_smooth", np.array(smooth)); me.uv_layers[0].active_render = True; me.uv_layers.active_index = 0; me.update()
    o = bpy.data.objects.new("sunken", me); bpy.context.collection.objects.link(o); o["group"] = "things"; me.materials.append(mat("tile", (0.80, 0.84, 0.84))); me.materials.append(mat("glass", (0.9, 0.97, 1.0), emit=2.2)); me.materials.append(mat("dark", (0.30, 0.55, 0.58))); me.polygons.foreach_set("material_index", np.array([1 if k == GLASS else 2 if k in (TEAL, NAVY, SLIDE) else 0 for k in K], np.int32)); print(sum(len(f) - 2 for f in F), "triangles")
    sky((0.86, 0.97, 1.0), (0.50, 0.66, 0.74), (0.20, 0.27, 0.32), 1.15); sun((-0.2404, -0.9014, -0.3606), 2.6, (1.0, 0.98, 0.92), 9.0)
    if "look" in sys.argv: p = sys.argv[-1]; [look(p.replace(".", "%d." % i), e, t, 75, (900, 620), 1.0, 20) for i, (e, t) in enumerate((((60, -1.35, 16), (52, 0, 30)), ((78, -1.35, 16), (100, 1, 36)), ((45, -1.35, 16), (30, 1, 30)), ((60, -1.35, 16), (50, 1, 11)), ((60, 9, 20), (70, -6, 50))))]; sys.exit()
    grey = mat("grey", (0.80, 0.80, 0.80)); me.materials[0] = grey; me.materials[2] = grey
    s = bpy.context.scene; img = bpy.data.images.new("bake", size[0], size[1], float_buffer=True, alpha=False); img.colorspace_settings.name = "Non-Color"
    for m in (grey, me.materials[1]): n = m.node_tree.nodes.new("ShaderNodeTexImage"); n.image = img; m.node_tree.nodes.active = n
    o.select_set(True); bpy.context.view_layer.objects.active = o; s.cycles.samples = 24 if "quick" in sys.argv else 128; b = s.render.bake; b.use_pass_direct = b.use_pass_indirect = b.use_pass_diffuse = b.use_pass_emit = True; b.use_pass_glossy = b.use_pass_transmission = False; b.margin = 2; bpy.ops.object.bake(type="COMBINED")
    a = np.array(img.pixels[:], np.float32).reshape(size[1], size[0], 4)[::-1, :, :3].mean(-1); a = np.clip(tone(a) if False else a / 2.2, 0, 1) ** 0.5; from PIL import Image, ImageFilter; im = Image.fromarray((a * 255 + 0.5).astype(np.uint8)); im.save(OUT + "/sunken_light.png", optimize=True); print("light %.2f %.2f %.2f" % tuple(np.percentile(a, (5, 50, 95))), os.path.getsize(OUT + "/sunken_light.png") // 1024, "KB")
    json.dump(corals(), open(OUT + "/reef.bin", "w"), separators=(",", ":")); export("sunken", ["things"])
