"""People for the first ride: real bodies in real clothes, light enough for a crowd. -> places/people.real (scripts/crowd.gd)
    python tools/bake/people.py <mpfb2 data folder> [look.png]
The naked body, its shapes for age and build, and its skeleton are MakeHuman's, which are in the public domain (CC0 1.0). Clothes, hair and shoes are made here.
Each comes out standing, arms down, joints at the heights shaders/person.gdshader bends them at. Colour: white, alpha = what else it is; UV: which part, how dark; UV2.x: which limb."""
import gzip, json, math, os, sys, warnings, zlib
import numpy as np
warnings.filterwarnings("ignore")
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))


class Base:
    def __init__(s, root):
        s.root = root; v, f, g, t, u, now = [], [], [], [], [], ""
        for l in open(root + "/3dobjs/base.obj"):
            if l.startswith("v "): v.append([float(q) for q in l.split()[1:4]])
            elif l.startswith("g "): now = l[2:].strip()
            elif l.startswith("vt "): t.append([float(q) for q in l.split()[1:3]])
            elif l.startswith("f "): q = [x.split("/") for x in l.split()[1:]]; f.append([int(x[0]) - 1 for x in q]); u.append(np.mean([t[int(x[1]) - 1] for x in q], 0)); g.append(now)
        s.V = np.array(v); s.F = f; s.T = np.array(u); s.G = np.array(g); w = json.load(open(root + "/rigs/standard/weights.game_engine.json"))["weights"]; s.bones = sorted(w); s.W = np.zeros((len(v), len(s.bones)))
        for i, b in enumerate(s.bones):
            for k, q in w[b]: s.W[k, i] = q
        s.W /= np.maximum(s.W.sum(1, keepdims=True), 1e-6); s.joint = {}
        for q in set(g):
            if q.startswith("joint-"): s.joint[q] = sorted({k for a, b in zip(f, g) if b == q for k in a}) if False else None
        by = {}
        for a, b in zip(f, g):
            if b.startswith("joint-"): by.setdefault(b, set()).update(a)
        s.joint = {k: sorted(q) for k, q in by.items()}

    def target(s, name):
        d = np.zeros_like(s.V)
        for l in gzip.open("%s/targets/%s.target.gz" % (s.root, name), "rt"):
            q = l.split()
            if len(q) == 4 and not l.startswith("#"): d[int(q[0])] = [float(x) for x in q[1:]]
        return d


    # -- a body: how old, how heavy..., then stood up straight with its arms down
    def body(s, sex, age="young", race="asian", heavy=0.0, strong=0.0, child=0.0):
        """heavy, strong: -1..1. age: young or old, or a number between."""
        o = 1.0 if age == "old" else 0.0 if age == "young" else float(age); D = np.zeros_like(s.V)
        for a, k in (("young", 1 - o), ("old", o)):
            if k <= 0: continue
            D += s.target("macrodetails/%s-%s-%s" % (race, sex, a)) * k; m = "maxmuscle" if strong > 0 else "minmuscle"; w = "maxweight" if heavy > 0 else "minweight"; sm, hw = abs(strong), abs(heavy)
            for mm, a1 in (("averagemuscle", 1 - sm), (m, sm)):
                for ww, a2 in (("averageweight", 1 - hw), (w, hw)):
                    if a1 * a2 > 0: D += s.target("macrodetails/universal-%s-%s-%s-%s" % (sex, a, mm, ww)) * k * a1 * a2
        V = s.V + D; J = {k: V[q].mean(0) for k, q in s.joint.items()}; low = V[s.of("body")][:, 1].min(); top = V[s.of("body")][:, 1].max(); u = 1.75 / (top - low); C = np.array([0, low, J["joint-pelvis"][2] * 0.5 + 0.0]); V = (V - C) * u; J = {k: (q - C) * u for k, q in J.items()}
        new = {}; wide = abs(J["joint-l-shoulder"][0])
        for q, x in (("l", 1), ("r", -1)): new.update({"thigh_" + q: ((x * 0.086, 0.91, 0.0), (x * 0.096, 0.50, -0.004)), "calf_" + q: ((x * 0.096, 0.50, -0.004), (x * 0.098, 0.085, -0.03)), "upperarm_" + q: ((x * wide, 1.40, -0.004), (x * (wide + 0.045), 1.13, -0.012)), "lowerarm_" + q: ((x * (wide + 0.045), 1.13, -0.012), (x * (wide + 0.052), 0.885, 0.010))})
        old = {}
        for q in "lr": old.update({"thigh_" + q: ("joint-%s-upper-leg" % q, "joint-%s-knee" % q), "calf_" + q: ("joint-%s-knee" % q, "joint-%s-ankle" % q), "upperarm_" + q: ("joint-%s-shoulder" % q, "joint-%s-elbow" % q), "lowerarm_" + q: ("joint-%s-elbow" % q, "joint-%s-hand" % q)})
        # trunk: only up and down, so that hips, shoulders and neck are where they should be
        ys = np.array([-1, J["joint-l-upper-leg"][1], J["joint-l-shoulder"][1], J["joint-neck"][1], 1.75, 3]); to = np.array([-1 - ys[1] + 0.91, 0.91, 1.40, 1.485, 1.75, 3]); trunk = V.copy(); trunk[:, 1] = np.interp(V[:, 1], ys, to); out = np.zeros_like(V); done = np.zeros(len(V))
        def bone(b):
            a, c = (np.array(q, float) for q in new[b]); oa, oc = J[old[b][0]], J[old[b][1]]; d0, d1 = unit(oc - oa), unit(c - a); R = turn(d0, d1); l = np.linalg.norm(c - a) / np.linalg.norm(oc - oa); return a, oa, R, d1, l
        M = {b: bone(b) for b in new}
        for i, b in enumerate(s.bones):
            w = s.W[:, i:i + 1]; q = b[-1]; k = b[:-2]
            if not w.any(): continue
            part = b if b in new else ("calf_" + q if k in ("foot", "ball") else "lowerarm_" + q if q in "lr" and k not in ("clavicle",) and b not in ("Root",) and ("_0" in b or k == "hand") else None)
            if part is None or part not in M: P = trunk
            else:
                a, oa, R, d1, l = M[part]; P = (V - oa) @ R.T
                if k in ("foot", "ball"): end = a + (np.array(new[part][1]) - a); oe = J["joint-%s-ankle" % q]; P = (V - oe) @ yaw(unit(J["joint-%s-foot-1" % q] - oe), (0.12 if q == "l" else -0.12)).T + end
                elif k == "hand" or "_0" in b: end = np.array(new[part][1]); oe = J["joint-%s-hand" % q]; P = (V - oe) @ R.T; x = 1 if q == "l" else -1; P = P @ spin(d1, x * 0.35).T + end
                else: P = P + (P @ d1)[:, None] * d1 * (l - 1) + a
            out += P * w; done += w[:, 0]
        out[done < 0.5] = trunk[done < 0.5]; bones = {b: i for i, b in enumerate(s.bones)}; L = np.zeros((len(V), 2)); leg = lambda q: sum(s.W[:, bones[b + "_" + q]] for b in ("thigh", "calf", "foot", "ball")); arm = lambda q: sum(s.W[:, i] for b, i in bones.items() if b.endswith("_" + q) and b[:-2] not in ("thigh", "calf", "foot", "ball", "clavicle"))
        A = np.stack([leg("l"), leg("r"), arm("l"), arm("r")], 1); n = A.argmax(1); w = A.max(1); L[:, 0] = np.where(w > 0.01, n + 1, 0); L[:, 1] = np.where(w > 0.01, w, 0)
        # (they look along -z)
        out = out * [-1, 1, -1]; s.J = {k: q for k, q in J.items()}; return out, L

    def of(s, *names):
        q = set()
        for f, g in zip(s.F, s.G):
            if g in names: q.update(f)
        return np.array(sorted(q))
    def faces(s, *names): return np.array([f if len(f) == 4 else f + f[-1:] for f, g in zip(s.F, s.G) if g in names])


def unit(v): v = np.asarray(v, float); return v / max(np.linalg.norm(v), 1e-9)
def turn(a, b):
    v = np.cross(a, b); c = a @ b; K = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]]); return np.eye(3) + K + K @ K / (1 + c)
def spin(d, a): K = np.array([[0, -d[2], d[1]], [d[2], 0, -d[0]], [-d[1], d[0], 0]]); return np.eye(3) + math.sin(a) * K + (1 - math.cos(a)) * K @ K
def yaw(d, a): b = math.atan2(d[0], d[2]); return spin(np.array([0, 1.0, 0]), a - b)


# ---------------------------------------------------------------- cloth: a skin of quads that's been let out

class Skin:
    """V: points; F: quads (a triangle has its last corner twice); L: (limb, how much it moves with it)"""
    def __init__(s, V, F, L):
        k = np.unique(F); m = np.full(len(V), -1); m[k] = np.arange(len(k)); s.V, s.F, s.L = V[k].astype(float).copy(), m[F], L[k].copy()
    def tris(s): a = s.F[:, [0, 1, 2]]; b = s.F[:, [0, 2, 3]]; b = b[(b[:, 1] != b[:, 2])]; return np.concatenate([a, b])
    def normals(s):
        t = s.tris(); a, b, c = (s.V[t[:, i]] for i in range(3)); n = np.cross(b - a, c - a); N = np.zeros_like(s.V)
        for i in range(3): np.add.at(N, t[:, i], n)
        return N / np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-12)
    def edges(s): e = np.concatenate([s.F[:, [0, 1]], s.F[:, [1, 2]], s.F[:, [2, 3]], s.F[:, [3, 0]]]); return e[e[:, 0] != e[:, 1]]
    def rim(s):
        """Its open edges, each the way its face goes."""
        e = s.edges(); have = {(a, b) for a, b in e.tolist()}; return np.array([(a, b) for a, b in e.tolist() if (b, a) not in have]).reshape(-1, 2)
    def smooth(s, n=1, k=0.5, hold=None, rim=True):
        e = np.unique(np.sort(s.edges(), 1), axis=0); r = s.rim(); on = np.zeros(len(s.V), bool); on[r.ravel()] = True; inner = e[~(on[e[:, 0]] & on[e[:, 1]])] if len(r) else e
        for _ in range(n):
            S = np.zeros_like(s.V); c = np.zeros(len(s.V)); 
            for a, b in ((0, 1), (1, 0)):
                q = e[~on[e[:, a]]]; np.add.at(S, q[:, a], s.V[q[:, b]]); np.add.at(c, q[:, a], 1)
            if len(r) and rim:
                for a, b in ((0, 1), (1, 0)): np.add.at(S, r[:, a], s.V[r[:, b]]); np.add.at(c, r[:, a], 1)
            ok = c > 0; new = s.V.copy(); new[ok] += k * (S[ok] / c[ok, None] - s.V[ok])
            if hold is not None: new = np.where(hold[:, None], s.V, new)
            s.V = new
        return s
    def finer(s):
        """Every quad in four, rounder."""
        n = len(s.V); e = np.sort(s.edges(), 1); u, inv = np.unique(e, axis=0, return_inverse=True); mid = {tuple(q): n + i for i, q in enumerate(u.tolist())}; V = [s.V, s.V[u].mean(1), s.V[s.F].mean(1)]; Lw = [s.L[:, 1], s.L[u][:, :, 1].mean(1), s.L[s.F][:, :, 1].mean(1)]; big = lambda q: s.L[q, 0][np.arange(len(q)), s.L[q, 1].argmax(1)] if False else np.take_along_axis(s.L[q][:, :, 0], s.L[q][:, :, 1].argmax(1)[:, None], 1)[:, 0]; Ll = [s.L[:, 0], big(u), big(s.F)]; c0 = n + len(u); F = []
        for i, f in enumerate(s.F.tolist()):
            for k in range(4):
                a, b, p = f[k], f[(k + 1) % 4], f[k - 1]
                if a == b: continue
                if a == p: p = f[k - 2]
                F.append([a, mid[(min(a, b), max(a, b))], c0 + i, mid[(min(a, p), max(a, p))]])
        s.V = np.concatenate(V); s.L = np.stack([np.concatenate(Ll), np.concatenate(Lw)], 1); s.F = np.array(F); return s.smooth(1, 0.5)
    def out(s, d): s.V = s.V + s.normals() * (d[:, None] if np.ndim(d) else d); return s
    def hem(s, deep=0.012, up=0.012, turns=None):
        """The open edges turned in, so that it's as thick as cloth."""
        r = s.rim()
        if not len(r): return s
        N = s.normals(); k = np.unique(r); m = {q: len(s.V) + i for i, q in enumerate(k.tolist())}; P = s.V[k] - N[k] * deep; mid = s.V[np.unique(s.F)].mean(0); s.V = np.concatenate([s.V, P]); s.L = np.concatenate([s.L, s.L[k]]); s.F = np.concatenate([s.F, [[b, a, m[a], m[b]] for a, b in r.tolist()]]); return s


def noise(P, f, seed=0):
    """Smooth, -1..1 or so."""
    r = np.random.default_rng(seed); o = np.zeros(len(P))
    for i in range(7): d = unit(r.normal(0, 1, 3)); o += np.sin(P @ d * f * r.uniform(0.7, 1.4) * 6.283 + r.uniform(0, 6.28) + 1.3 * np.sin(P @ unit(r.normal(0, 1, 3)) * f * 4 + i))
    return o / 3.2


def step(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
if __name__ == "__main__" and len(sys.argv) > 2 and sys.argv[2] == "groups":
    b = Base(sys.argv[1]); print({g: int((b.G == g).sum()) for g in sorted(set(b.G)) if not g.startswith("joint")}); print(b.V.min(0), b.V.max(0)); print({k: np.round(b.V[b.joint[k]].mean(0), 2).tolist() for k in b.joint if any(q in k for q in ("knee", "ankle", "shoulder", "elbow", "hand", "upper-leg", "head", "neck", "ground"))})


SKIN, HAIR, TOP, LEGS, SHOES, BAG, DARK, PALE, SCREEN, LIPS, WHITE, IRIS, INNER = range(13)


class Person:
    def __init__(s, base, how):
        s.b, s.h = base, how; s.V, s.L = base.body(how["sex"], how.get("age", "young"), how.get("race", "asian"), how.get("heavy", 0.0), how.get("strong", 0.0)); s.parts = []; s.body = base.faces("body"); s.tights = base.faces("helper-tights"); s.c = s.V[s.body].mean(1); s.tc = s.V[s.tights].mean(1); s.arm = (s.L[s.body][:, :, 0] >= 3).mean(1) > 0.5; s.tarm = np.where((s.L[s.tights][:, :, 0] >= 3), s.L[s.tights][:, :, 1], 0).mean(1) > 0.4; s.rng = np.random.default_rng(how.get("seed", 1))
        hd = s.V[np.unique(s.body[(s.c[:, 1] > 1.6)])]; s.head = np.array([0, 1.655, (hd[:, 2].min() + hd[:, 2].max()) * 0.5]); s.eye = s.V[base.of("helper-l-eye")].mean(0); s.dress()

    def put(s, skin, part, near, far, soft=True): s.parts.append((skin, part, near, far)); return skin

    # -- what they wear
    def top(s, hem, sleeve, d, loose, neck=1.478, drop=0.03, folds=1.0, part=TOP, near=1300, far=170, rib=False, close=True, keep=lambda c: True):
        c = s.tc; front = np.clip((0.02 - c[:, 2]) / 0.10, 0, 1); side = np.clip(np.abs(c[:, 0]) / 0.10, 0, 1); k = np.where(s.tarm, c[:, 1] > sleeve, (c[:, 1] > hem) & (c[:, 1] < neck - drop * front * (1 - side) + side * 0.02)); q = Skin(s.V, s.tights[k & keep(c)], s.L); q.smooth(4, 0.5); q.finer(); a = q.L[:, 0] >= 3; y = q.V[:, 1]; b = step(hem + 0.10, hem + 0.01, y) if rib else 0.0; low = 1 - step(hem, 1.34, y)
        D = np.where(a, d * 0.85 + loose * 0.55, d + loose * (0.35 + 0.65 * low)) ; D = D * (1 - 0.35 * b); q.out(D); q.smooth(5, 0.5)
        yy = q.V[:, 1]; el = np.exp(-((yy - 1.13) / 0.075) ** 2); wr = np.exp(-((yy - sleeve - 0.035) / 0.045) ** 2); F = noise(q.V * [1, 0.55, 1], 7.0, 3) * 0.0045 + noise(q.V * [1, 1.5, 1], 14.0, 5) * 0.0018; w = noise(q.V, 5, 9)
        F = np.where(a, F * 0.7 + np.sin(yy * 120 + w * 3 + q.V[:, 2] * 40) * (0.0042 * el + 0.0034 * wr) * (0.5 + 0.5 * w), F + np.sin(yy * 85 + w * 3.2 + np.abs(q.V[:, 0]) * 30) * 0.0040 * np.exp(-((yy - hem - 0.10) / 0.07) ** 2) * (0.6 + 0.4 * w)); pit = np.exp(-((yy - 1.30) / 0.06) ** 2) * np.exp(-((np.abs(q.V[:, 0]) - 0.15) / 0.045) ** 2); F += np.sin((yy - np.abs(q.V[:, 0]) * 1.2) * 110 + w) * 0.0035 * pit; q.out(F * folds * 1.5); s.rims = q.rim(), q.V.copy(); q.hem(0.010); return s.put(q, part, near, far)

    def collar(s, q0, r, part, up=0.0, n=40, wide=None, lean=0.0, near=220, far=24):
        """Something round the neck: follows the edge of what's worn."""
        e, V = q0; P = V[np.unique(e)]; P = P[(P[:, 1] > 1.38) & (np.abs(P[:, 0]) < 0.11)]; c = P.mean(0); a = np.arctan2(P[:, 0], -(P[:, 2] - c[2])); o = np.argsort(a); a, P = a[o], P[o]; g = np.linspace(-math.pi, math.pi, n, endpoint=False); R = np.stack([np.interp(g, a, P[:, k], period=2 * math.pi) for k in range(3)], 1); R = (R + np.roll(R, 1, 0) + np.roll(R, -1, 0)) / 3; out = R - c; out[:, 1] = 0; out /= np.linalg.norm(out, axis=1, keepdims=True); m = 8; rows = []; w = wide or r
        for j in range(m): t = 2 * math.pi * j / m; rows.append(R + out * (math.cos(t) * r + (lean * math.sin(t))) + np.array([0, 1, 0]) * (math.sin(t) * w + up))
        V = np.concatenate(rows); F = [[j * n + i, j * n + (i + 1) % n, ((j + 1) % m) * n + (i + 1) % n, ((j + 1) % m) * n + i] for j in range(m) for i in range(n)]; q = Skin(V, np.array(F), np.zeros((len(V), 2))); q = facing(q); return s.put(q, part, near, far)

    def trousers(s, waist, ankle, d, fit, crease=0.0, part=LEGS, near=1100, far=150):
        c = s.tc; k = ~s.tarm & (c[:, 1] < waist) & (c[:, 1] > ankle); q = Skin(s.V, s.tights[k], s.L); q.smooth(4, 0.5); q.finer(); q.out(d); y = q.V[:, 1]; leg = step(0.86, 0.72, y); x = np.where(q.V[:, 0] > 0, 1, -1); ax = np.stack([x * np.interp(y, [0.085, 0.5, 0.91], [0.098, 0.096, 0.086]), y, np.interp(y, [0.085, 0.5, 0.91], [0.012, 0.004, 0.0])], 1); r = q.V - ax; r[:, 1] = 0; l = np.linalg.norm(r, axis=1, keepdims=True); R = np.interp(y, [0.07, 0.30, 0.5, 0.75], [fit, fit * 1.0, fit * 1.0, fit * 1.12]); new = np.maximum(l[:, 0], R * (1 + 0.10 * np.abs(r[:, 2] / np.maximum(l[:, 0], 1e-6)))); new = l[:, 0] + (new - l[:, 0]) * leg; q.V = ax + r / np.maximum(l, 1e-6) * new[:, None]; q.smooth(4, 0.5)
        y = q.V[:, 1]; w = noise(q.V, 5, 21); F = noise(q.V * [1, 0.35, 1], 8.0, 23) * 0.0045 * leg + np.sin(y * 95 + w * 3.4 + q.V[:, 2] * 25) * (0.0042 * np.exp(-((y - 0.52) / 0.07) ** 2) + 0.0062 * np.exp(-((y - ankle - 0.06) / 0.06) ** 2)) + np.sin((y - np.abs(q.V[:, 0]) * 1.6) * 90 + w * 2) * 0.0035 * np.exp(-((y - 0.86) / 0.05) ** 2) * (q.V[:, 2] < 0.05); F += crease * np.exp(-(r[:, 0] / 0.010) ** 2) * leg; q.out(F); q.hem(0.010); return s.put(q, part, near, far)

    def skirt(s, waist, hem, d, flare, pleats, deep, part, limb=5, open_=0.0, near=800, far=110):
        g = s.b.faces("helper-skirt"); q = Skin(s.V, g, s.L); q.finer(); lo, hi = q.V[:, 1].min(), q.V[:, 1].max(); q.V[:, 1] = np.interp(q.V[:, 1], [lo, hi], [hem, waist]); y = q.V[:, 1]; t = (waist - y) / (waist - hem); a = np.arctan2(q.V[:, 0], -q.V[:, 2]); hips = np.maximum(np.interp(y, [0.5, 0.8, 0.92, 1.0, 1.1], [0.205, 0.195, 0.186, 0.165, 0.15]), 0); r = np.stack([np.sin(a) * (hips + d), -np.cos(a) * (hips * 0.80 + d)], 1) * (1 + flare * t[:, None] ** 1.2); body = np.stack([q.V[:, 0], q.V[:, 2]], 1); big = np.linalg.norm(r, axis=1) > np.linalg.norm(body, axis=1); v = np.where(big[:, None], r, body * (1 + d * 4)); wave = np.sin(a * pleats + noise(q.V * [1, 0.3, 1], 2, 4) * 1.2) * deep * t + noise(q.V * [1, 0.3, 1], 5, 6) * 0.006 * t; v = v * (1 + wave[:, None] / np.maximum(np.linalg.norm(v, axis=1, keepdims=True), 0.05)); q.V[:, 0], q.V[:, 2] = v[:, 0], v[:, 1]
        if open_: q.V[:, 2] += np.where((np.abs(a) < 0.16), open_ * t * np.sign(q.V[:, 0] + 1e-9) * 0.5, 0)
        q.smooth(1, 0.3); q.L = np.stack([np.full(len(q.V), limb), t], 1); q.hem(0.010); return s.put(q, part, near, far)

    def shoes(s, kind):
        for x in (-1, 1):
            k = (s.c[:, 1] < 0.115) & (s.c[:, 0] * x > 0) & ~s.arm; q = Skin(s.V, s.body[k], s.L); q.finer(); q.smooth(10, 0.6); q.out(0.012); q.smooth(26, 0.6); q.out(0.010); q.smooth(4, 0.5); q.V[:, 2] -= step(-0.06, -0.16, q.V[:, 2]) * 0.012; lift = 0.026 if kind == "sneakers" else 0.016; q.V[:, 1] = lift + np.maximum(q.V[:, 1] - 0.004, 0) * 0.92; toe = q.V[:, 2] < -0.13; q.V[toe, 1] += 0.006
            if kind == "sneakers": lace = np.exp(-((q.V[:, 2] + 0.07) / 0.035) ** 2) * step(0.05, 0.08, q.V[:, 1]) * np.exp(-(((q.V[:, 0] - x * 0.10)) / 0.018) ** 2); q.out(lace * (0.003 + 0.004 * np.sin(q.V[:, 2] * 420)))
            q.hem(0.008); s.put(q, SHOES, 260, 34); P = q.V[:, [0, 2]]; h = hull(P); c = h.mean(0); d = h - c; h = h + d / np.linalg.norm(d, axis=1, keepdims=True) * 0.004; n = len(h); V = np.concatenate([[(p[0], y, p[1]) for p in h] for y in (0.0, lift + 0.004)] + [[(c[0], lift + 0.004, c[1])]]); F = [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)] + [[n + i, n + (i + 1) % n, 2 * n, 2 * n] for i in range(n)]; q2 = Skin(V, np.array(F), np.tile([1 if x > 0 else 2, 1.0], (2 * n + 1, 1))); q2.L[:, 0] = q.L[0, 0]; s.put(facing(q2), PALE if kind == "sneakers" else SHOES, 999, 12)

    # -- what shows of them
    def flesh(s, neck, sleeve, legs=None):
        c = s.c; lips = np.asarray(s.b.lips); k = (c[:, 1] > neck) & ~s.arm; s.put(Skin(s.V, s.body[k & ~lips], s.L), SKIN, 1500, 130); s.put(Skin(s.V, s.body[lips], s.L), LIPS, 70, 0)
        for x in (-1, 1): s.put(Skin(s.V, s.body[s.arm & (c[:, 1] < sleeve + 0.03) & (c[:, 0] * x > 0)], s.L), SKIN, 330 if sleeve < 0.95 else 480, 40)
        if legs: s.put(Skin(s.V, s.body[~s.arm & (c[:, 1] < legs) & (c[:, 1] > 0.10)], s.L), SKIN, 420, 60)
        for e in "lr":
            f = s.b.faces("helper-%s-eye" % e); q = s.V[np.unique(f)]; m = q.mean(0); fc = s.V[f].mean(1) - m; fc /= np.linalg.norm(fc, axis=1, keepdims=True); front = -fc[:, 2] > 0.2; iris = -fc[:, 2] > 0.80; s.put(Skin(s.V, f[front & ~iris], s.L), WHITE, 30, 0); s.put(Skin(s.V, f[iris], s.L), IRIS, 20, 0); s.put(Skin(s.V, s.b.faces("helper-%s-eyelashes-1" % e), s.L), HAIR, 24, 0)
            x0 = 1 if m[0] > 0 else -1; pts = []                       # a brow: a strip laid on the skin
            for t in np.linspace(0, 1, 7):
                x = x0 * (0.013 + 0.040 * t); y = m[1] + 0.0235 + 0.0055 * math.sin(t * 2.4) - 0.004 * t; w = 0.0042 * (1 - 0.65 * t); z = min(s.ray(x, y), s.ray(x, y + 0.003)) - 0.0016; pts += [(x, y - w, z), (x, y + w, z + 0.0004)]
            F = [[2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2] for i in range(6)]; s.put(facing(Skin(np.array(pts), np.array(F), np.zeros((14, 2))), (0, 0, 1)), HAIR, 12, 0)

    def ray(s, x, y):
        """How far forward the face is there."""
        if not hasattr(s, "tree"):
            import bpy; from mathutils.bvhtree import BVHTree; k = s.c[:, 1] > 1.45; s.tree = BVHTree.FromPolygons(s.V.tolist(), s.body[k].tolist())
        h = s.tree.ray_cast((x, y, -1.0), (0, 0, 1)); return h[0][2] if h[0] is not None else s.head[2] - 0.09

    # -- hair
    def cap(s, thick, front=1.722, back=1.548, wild=0.0, near=900, far=90, ears=True):
        p = s.c - s.head; f = np.clip(-p[:, 2] / 0.085, -1, 1); line = np.where(f > 0.15, front - 0.030 * np.abs(p[:, 0]) / 0.06 * (f < 0.75), np.interp(f, [-1, -0.45, 0.15], [back, back + 0.018, 1.668])); k = (s.c[:, 1] > line) & ~s.arm
        if ears: k &= ~((np.abs(p[:, 0]) > 0.066) & (np.abs(p[:, 1] + 0.012) < 0.042) & (np.abs(p[:, 2] - 0.005) < 0.034))
        q = Skin(s.V, s.body[k], s.L); q.smooth(6, 0.5); q.finer(); r = np.unique(q.rim()); on = np.zeros(len(q.V)); on[r] = 1; e = q.edges()
        for _ in range(3): m = np.zeros(len(q.V)); np.maximum.at(m, e[:, 0], on[e[:, 1]] * 0.62); on = np.maximum(on, m)
        up = np.clip((q.V[:, 1] - 1.60) / 0.14, 0, 1); a = np.arctan2(q.V[:, 0], q.V[:, 2]); st = noise(np.stack([a * 0.09, q.V[:, 1] * 0.10, q.V[:, 2] * 0.12], 1), 42, 31) * 0.0036 + noise(np.stack([a * 0.09, q.V[:, 1] * 0.2, 0 * a], 1), 17, 33) * 0.004; D = (0.002 + thick * (0.45 + 0.75 * up)) * (1 - on * 0.92) + (st + noise(q.V, 11, 35) * wild + noise(q.V, 26, 36) * wild * 0.6) * (1 - on * 0.6); q.out(D); q.V[r, 1] += s.rng.normal(0, 0.0045, len(r)); q.L[:] = [0, 0]; return s.put(q, HAIR, near, far)

    def long(s, end, near=900, far=90, tuck=0.0):
        g = s.b.faces("helper-hair"); c = s.V[g].mean(1); k = ~((np.abs(c[:, 0]) < 0.071) & (c[:, 2] < s.head[2] - 0.020) & (c[:, 1] < 1.714)); g = g[k]; c = c[k]; g = g[(c[:, 2] > s.head[2] - 0.07) | (c[:, 1] > 1.62)]; q = Skin(s.V, g, s.L); q.finer(); q.finer(); lo = q.V[:, 1].min(); y = q.V[:, 1]; q.V[:, 1] = np.where(y < 1.62, np.interp(y, [lo, 1.62], [end, 1.62]), y); a = np.arctan2(q.V[:, 0], q.V[:, 2]); q.out(0.006 + noise(np.stack([a * 0.09, q.V[:, 1] * 0.06, q.V[:, 2] * 0.1], 1), 34, 41) * 0.006); low = step(1.55, end, q.V[:, 1]); q.V[:, 2] += low * 0.012; q.V[:, 1] += low * noise(np.stack([a, 0 * a, 0 * a], 1), 3, 43) * 0.02; q.L[:] = [0, 0]; q.smooth(2, 0.5)
        from scipy.spatial import cKDTree; o = s.parts[0][0]; N = o.normals(); d, i = cKDTree(o.V).query(q.V); deep = ((q.V - o.V[i]) * N[i]).sum(1); push = np.where((d < 0.12) & (q.V[:, 1] < 1.50), np.maximum(0.020 - deep, 0), 0); q.V += N[i] * push[:, None]; q.smooth(1, 0.4); return s.put(q, HAIR, near, far)

    def ball(s, c, r, part, near=160, far=20, rough=0.1): V, F = sphere(12, 18); q = Skin(V * np.asarray(r) * (1 + rough * noise(V, 1.6, 7))[:, None] + np.asarray(c), F, np.zeros((len(V), 2))); return s.put(facing(q), part, near, far)

    # -- bags. Drawn only on some of them
    def block(s, c, z, part, limb=(0, 0), round_=0.03, tilt=0.0, near=120, far=12, puff=0.0):
        V, F = sphere(10, 16); e = 0.34; P = np.sign(V) * np.abs(V) ** e; P /= np.abs(P).max(0); z = np.asarray(z, float) / 2; P = P * z + puff * V * (1 - np.abs(P[:, 1:2])) ; c_, s_ = math.cos(tilt), math.sin(tilt); P = np.stack([P[:, 0], P[:, 1] * c_ - P[:, 2] * s_, P[:, 1] * s_ + P[:, 2] * c_], 1); q = Skin(P + np.asarray(c), F, np.tile(np.array(limb, float), (len(P), 1))); return s.put(facing(q), part, near, far)

    def strap(s, pts, w, part, over, near=60, far=8):
        """A band laid over what they've got on: from each point, straight in to the cloth."""
        import bpy; from mathutils.bvhtree import BVHTree; from mathutils import Vector
        t = BVHTree.FromPolygons(over.V.tolist(), over.tris().tolist()); rows = []; pts = np.array(pts, float); g = np.linspace(0, len(pts) - 1, 14); pts = np.stack([np.interp(g, np.arange(len(pts)), pts[:, k]) for k in range(3)], 1); T = np.gradient(pts, axis=0); base = []
        for p in pts: h = t.find_nearest(Vector(p)); base.append((np.array(h[0]) + np.array(h[1]) * 0.007, np.array(h[1])))
        B = np.array([b[0] for b in base]); N = np.array([b[1] for b in base]); T = np.gradient(B, axis=0); S = np.cross(T, N); S /= np.maximum(np.linalg.norm(S, axis=1, keepdims=True), 1e-9); V = np.concatenate([B - S * w / 2, B + N * 0.003, B + S * w / 2]); n = len(B); F = [[j * n + i, j * n + i + 1, (j + 1) * n + i + 1, (j + 1) * n + i] for j in range(2) for i in range(n - 1)]; q = Skin(V, np.array(F), np.zeros((len(V), 2))); 
        if (q.normals()[n:2 * n] * N).sum() < 0: q.F = q.F[:, ::-1]
        return s.put(q, part, near, far)

    def dress(s):
        h = s.h; up = h["up"]; down = h["down"]; sl = {"long": 0.885, "short": 1.215, "elbow": 1.10}[up.get("sleeve", "long")]; hem = up.get("hem", 0.86); t = s.top(hem, sl, up.get("d", 0.012), up.get("loose", 0.012), up.get("neck", 1.478), up.get("drop", 0.03), up.get("folds", 1.0), rib=up.get("rib", False)); r = s.rims; c = up.get("collar", "round")
        if c == "round": s.collar(r, 0.0065, TOP, 0.002, wide=0.010)
        if c == "shirt": s.collar(r, 0.0065, INNER if up.get("inner") else TOP, 0.012, wide=0.021, lean=-0.006)
        if c == "high": s.collar(r, 0.016, TOP, 0.020, wide=0.030)
        if c == "scarf": s.collar(r, 0.030, INNER, 0.018, wide=0.036, near=320); s.block((0.045, 1.33, s.front(1.33) - 0.030), (0.085, 0.26, 0.035), INNER, tilt=-0.08)
        if c == "hood": s.collar(r, 0.012, TOP, 0.004, wide=0.018); b = s.back(1.43); s.ball((0, 1.435, b - 0.012), (0.100, 0.066, 0.052), TOP, 220, 26, 0.12)
        if up.get("inner") and c != "scarf":        # open at the front, with something else under it
            y = np.linspace(up.get("hem", 0.86) + 0.02 if up.get("open") else 1.22, 1.452, 9); w = np.interp(y, [y[0], 1.45], [0.030 if up.get("open") else 0.006, 0.040]); P = [(x * w_, q, s.front(q, t) - 0.0045 - 0.004 * (x == 0)) for q, w_ in zip(y, w) for x in (-1, 0, 1)]; F = [[3 * i + k, 3 * i + k + 1, 3 * i + k + 4, 3 * i + k + 3] for i in range(8) for k in range(2)]; s.put(facing(Skin(np.array(P), np.array(F), np.zeros((27, 2))), (0, 0, 1)), INNER, 32, 6)
            for x in (-1, 1): s.strap([(x * 0.045, 1.455, -0.10), (x * 0.052, 1.36, -0.16), (x * 0.030, 1.26, -0.2), (x * 0.012, 1.18, -0.2)], 0.040, TOP, t, 60, 8)
        if up.get("tail"): s.skirt(1.02, up["tail"], 0.030, 0.10, 5, 0.010, TOP, open_=0.02)
        if down["kind"] == "skirt": s.skirt(1.04, down["hem"], 0.010, down.get("flare", 0.12), down.get("pleats", 9), down.get("deep", 0.012), LEGS)
        else: s.trousers(1.0, down.get("ankle", 0.075), down.get("d", 0.009), down.get("fit", 0.066), down.get("crease", 0.0))
        s.shoes(h.get("shoes", "sneakers")); s.flesh(up.get("neck", 1.478) - 0.075, sl, 0.92 if down["kind"] == "skirt" else None); q = h["hair"]
        if q == "short": s.cap(0.020)
        if q == "crop": s.cap(0.009, 1.728, 1.565)
        if q == "fringe": s.cap(0.027, 1.700, 1.540)
        if q == "perm": s.cap(0.034, 1.715, 1.535, 0.008, ears=False)
        if q == "bob": s.cap(0.016, 1.720, 1.55, ears=False); s.long(1.475)
        if q == "long": s.cap(0.014, 1.722, 1.55, ears=False); s.long(1.26)
        if q == "bun": s.cap(0.012, 1.722, 1.55); s.ball((0, 1.700, s.head[2] + 0.118), (0.040, 0.038, 0.034), HAIR, 140, 18, 0.18)
        if q == "tail": s.cap(0.012, 1.722, 1.55); s.ball((0, 1.62, s.head[2] + 0.122), (0.024, 0.11, 0.026), HAIR, 160, 20, 0.14)
        b = s.back(1.22)
        if h.get("bag", "back") == "back":
            s.block((0, 1.205, b + 0.075), (0.29, 0.40, 0.145), BAG, puff=0.012, near=200); s.block((0, 1.115, b + 0.155), (0.225, 0.18, 0.045), BAG, puff=0.008); s.block((0, 1.395, b + 0.050), (0.055, 0.045, 0.020), BAG, near=40, far=0)
            for x in (-1, 1): s.strap([(x * 0.085, 1.40, 0.3), (x * 0.100, 1.52, 0.02), (x * 0.105, 1.40, -0.3), (x * 0.115, 1.24, -0.3), (x * 0.20, 1.10, -0.10)], 0.046, BAG, t, 70, 10)
        else:
            x = 1 if h["bag"] == "tote" else -1; s.block((x * 0.235, 0.86, 0.03), (0.085, 0.24, 0.27), BAG, puff=0.010, near=180); s.strap([(x * 0.22, 1.02, 0.03), (x * 0.18, 1.30, -0.16), (x * 0.120, 1.52, 0.0), (x * 0.18, 1.30, 0.2), (x * 0.22, 1.02, 0.06)] if h["bag"] == "tote" else [(-0.22, 1.0, 0.0), (0.0, 1.25, -0.3), (0.10, 1.52, 0.0), (0.0, 1.25, 0.3), (-0.22, 1.0, 0.06)], 0.030, BAG, t, 80, 10)
        k = s.arm & (s.c[:, 1] < 0.88) & (s.c[:, 0] > 0); H = s.c[k]; m = H.mean(0); limb = (float(s.L[s.body[k]][0, 0, 0]), 1.0); z = H[:, 2].min(); s.block((m[0] - 0.004, 0.795, z - 0.007), (0.072, 0.150, 0.010), DARK, limb, near=60, far=12); V = np.array([[-0.032, -0.069, 0], [0.032, -0.069, 0], [0.032, 0.069, 0], [-0.032, 0.069, 0]]) + [m[0] - 0.004, 0.795, z - 0.0013]; s.put(facing(Skin(V, np.array([[0, 1, 2, 3]]), np.tile(limb, (4, 1))), (0, 0, -1)), SCREEN, 2, 2)

    def front(s, y, over=None): P = over.V if over is not None else s.V[np.unique(s.tights)]; k = (np.abs(P[:, 1] - y) < 0.03) & (np.abs(P[:, 0]) < 0.06); return P[k, 2].min()
    def back(s, y): P = s.parts[0][0].V; k = (np.abs(P[:, 1] - y) < 0.04) & (np.abs(P[:, 0]) < 0.10); return P[k, 2].max()


def facing(q, away=None):
    """Its outside outside. away: or, which way its back is."""
    n = q.normals(); d = (n * (q.V - q.V.mean(0))).sum() if away is None else -(n @ np.asarray(away, float)).sum()
    if d < 0: q.F = q.F[:, ::-1]
    return q


def sphere(a, b):
    A, B = np.meshgrid(np.linspace(0, math.pi, a + 1)[1:-1], np.arange(b) * 2 * math.pi / b, indexing="ij"); V = np.concatenate([[[0, 1, 0]], np.stack([np.sin(A) * np.cos(B), np.cos(A), np.sin(A) * np.sin(B)], -1).reshape(-1, 3), [[0, -1, 0]]]).astype(float); r = a - 1; F = [[1 + i * b + j, 1 + i * b + (j + 1) % b, 1 + (i + 1) * b + (j + 1) % b, 1 + (i + 1) * b + j] for i in range(r - 1) for j in range(b)] + [[0, 1 + (j + 1) % b, 1 + j, 1 + j] for j in range(b)] + [[len(V) - 1, 1 + (r - 1) * b + j, 1 + (r - 1) * b + (j + 1) % b, 1 + (r - 1) * b + (j + 1) % b] for j in range(b)]; return V, np.array(F)


def hull(P):
    P = P[np.lexsort((P[:, 1], P[:, 0]))]; out = []
    for Q in (P, P[::-1]):
        h = []
        for p in Q:
            while len(h) > 1 and (h[-1][0] - h[-2][0]) * (p[1] - h[-2][1]) - (h[-1][1] - h[-2][1]) * (p[0] - h[-2][0]) <= 1e-9: h.pop()
            h.append(p)
        out += h[:-1]
    H = np.array(out); d = np.linalg.norm(np.roll(H, -1, 0) - H, axis=1); t = np.concatenate([[0], np.cumsum(d)]); g = np.linspace(0, t[-1], 24, endpoint=False); H = np.concatenate([H, H[:1]]); return np.stack([np.interp(g, t, H[:, k]) for k in (0, 1)], 1)


KINDS = [
    dict(sex="male", up=dict(d=0.013, loose=0.020, sleeve="short", hem=0.88, collar="round"), down=dict(kind="trousers", fit=0.074), hair="fringe", shoes="sneakers", bag="back", strong=-0.2, seed=1),
    dict(sex="female", up=dict(d=0.016, loose=0.022, hem=0.90, rib=True, collar="round", drop=0.02), down=dict(kind="trousers", fit=0.082, d=0.010), hair="long", shoes="sneakers", bag="tote", heavy=-0.3, seed=2),
    dict(sex="female", up=dict(d=0.009, loose=0.010, hem=0.98, collar="shirt"), down=dict(kind="skirt", hem=0.44, flare=0.30, pleats=13, deep=0.016), hair="bob", shoes="leather", bag="cross", heavy=-0.35, seed=3),
    dict(sex="male", up=dict(d=0.016, loose=0.014, hem=0.80, collar="shirt", inner=True, neck=1.484), down=dict(kind="trousers", fit=0.072, crease=0.004), hair="short", shoes="leather", bag="cross", age=0.35, seed=4),
    dict(sex="male", up=dict(d=0.020, loose=0.034, hem=0.86, rib=True, collar="hood"), down=dict(kind="trousers", fit=0.080, d=0.012), hair="short", shoes="sneakers", bag="back", heavy=0.25, seed=5),
    dict(sex="female", up=dict(d=0.018, loose=0.016, hem=0.92, collar="scarf", inner=True, tail=0.50), down=dict(kind="trousers", fit=0.066), hair="bun", shoes="leather", bag="tote", age=0.25, heavy=-0.2, seed=6),
    dict(sex="male", up=dict(d=0.018, loose=0.018, hem=0.84, collar="high"), down=dict(kind="trousers", fit=0.076, crease=0.003), hair="crop", shoes="leather", bag="cross", age=0.9, heavy=0.15, seed=7),
    dict(sex="female", up=dict(d=0.030, loose=0.026, hem=0.88, collar="high", folds=1.5), down=dict(kind="trousers", fit=0.078, ankle=0.11), hair="perm", shoes="sneakers", bag="tote", age=0.85, heavy=0.3, seed=8)]


def thin(V, T, many):
    """Fewer triangles, the same shape."""
    import bpy
    if len(T) <= many: return V, T
    me = bpy.data.meshes.new("t"); me.from_pydata(V.tolist(), [], T.tolist()); o = bpy.data.objects.new("t", me); bpy.context.collection.objects.link(o); m = o.modifiers.new("d", "DECIMATE"); m.ratio = many / len(T); m.use_collapse_triangulate = True; e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()); q = e.to_mesh(); A = np.empty(len(q.vertices) * 3); q.vertices.foreach_get("co", A); q.calc_loop_triangles(); F = np.empty(len(q.loop_triangles) * 3, int); q.loop_triangles.foreach_get("vertices", F); e.to_mesh_clear(); bpy.data.objects.remove(o); bpy.data.meshes.remove(me); return A.reshape(-1, 3), F.reshape(-1, 3)


def finish(p, near=True):
    """-> points, normals, (part, how dark), (limb, how much), triangles."""
    from scipy.spatial import cKDTree
    import bpy; from mathutils.bvhtree import BVHTree; from mathutils import Vector
    if not hasattr(p, "dark"):                  # how much of the light gets to each point: by the clothes it's under, and its own folds
        solid = [q for q, part, _, _ in p.parts if part not in (BAG, DARK, SCREEN)]; V, F, n = [], [], 0
        for q in solid: V.append(q.V); F.append(q.tris() + n); n += len(q.V)
        t = BVHTree.FromPolygons(np.concatenate(V).tolist(), np.concatenate(F).tolist()); r = np.random.default_rng(1); D = r.normal(0, 1, (28, 3)); D[:, 1] += 0.35; D /= np.linalg.norm(D, axis=1, keepdims=True); p.dark = []
        for q, part, _, _ in p.parts:
            N = q.normals(); a = np.ones(len(q.V))
            if part not in (SCREEN,):
                for i in range(len(q.V)):
                    o = Vector(q.V[i] + N[i] * 0.003); s_ = g = 0.0
                    for d in D:
                        c = d @ N[i]
                        if c <= 0.05: continue
                        g += c; h = t.ray_cast(o, Vector(d), 0.30); s_ += c * (1 if h[0] is None else min(h[3] / 0.30, 1) * 0.8)
                    a[i] = s_ / max(g, 1e-6)
            p.dark.append(0.50 + 0.50 * a ** 1.2)
    P, N, U, L, T, n = [], [], [], [], [], 0
    for (q, part, m, f), dark in zip(p.parts, p.dark):
        m = m if near else f
        if m <= 0: continue
        V, F = thin(q.V, q.tris(), m); k = cKDTree(q.V); d, i = k.query(V, k=3); w = 1 / (d + 1e-4); w /= w.sum(1, keepdims=True); nn = (q.normals()[i] * w[..., None]).sum(1); nn /= np.maximum(np.linalg.norm(nn, axis=1, keepdims=True), 1e-9)
        F = F[(F[:, 0] != F[:, 1]) & (F[:, 1] != F[:, 2]) & (F[:, 0] != F[:, 2])]; a, b, c = (V[F[:, j]] for j in range(3)); fn = np.cross(b - a, c - a); bad = (fn * (nn[F].sum(1))).sum(1) < 0
        if bad.mean() > 0.5: F = F[:, ::-1]
        P.append(V); N.append(nn); U.append(np.stack([np.full(len(V), part), (dark[i] * w).sum(1)], 1)); L.append(np.stack([q.L[i[:, 0], 0], (q.L[i][:, :, 1] * w).sum(1)], 1)); T.append(F + n); n += len(V)
    P, N, U, L, T = [np.concatenate(q) for q in (P, N, U, L, T)]; return [P, N, U, steady(P, U, L, T), T]


def steady(P, U, L, T):
    """Only the sleeve goes with the arm. Below the armpit a sleeve and the side of a jumper are two tubes: the one is all arm, the other isn't any; above it, it changes over bit by bit."""
    from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
    L = L.copy(); t = T[np.round(U[T[:, 0], 0]) == TOP]; n = len(P)
    if not len(t): return L
    join = lambda t: coo_matrix((np.ones(len(t) * 2), (t[:, [0, 1]].ravel(), t[:, [1, 2]].ravel())), (n, n)); l = t[(P[t][:, :, 1] < 1.30).all(1)]; _, c = connected_components(join(l), False); arm = (L[:, 0] > 2.5) & (L[:, 0] < 4.5); mine = np.zeros(n, bool); mine[np.unique(t)] = True
    for q in np.unique(c[np.unique(l)]):
        i = np.flatnonzero(c == q); i = i[mine[i]]; side = abs(P[i, 0].mean()) > 0.15; y = P[i, 1]; w = L[i, 1]; a = arm[i]; k = step(1.20, 1.31, y)
        if side: L[i, 0] = np.where(a, L[i, 0], 3 if (L[i, 0] == 3).any() else 4); L[i, 1] = 1 - (1 - np.where(a, w, 1.0)) * k
        else: L[i, 1] = np.where(a, w * k, w)
    A = join(t); A = ((A + A.T) > 0).astype(float); d = np.maximum(np.asarray(A.sum(1)).ravel(), 1); k = mine & arm & (P[:, 1] > 1.20); a = np.where(arm, L[:, 1], 0.0)
    for _ in range(3): a = np.where(k, 0.45 * a + 0.55 * (A @ a) / d, a)
    L[k, 1] = a[k]; return L


def write(all_, path):
    import struct
    heads, body = [], []
    for name, (P, N, U, L, T) in all_:
        q = lambda a, k: (np.round(a * k) / k).astype("<f4"); arr = [q(P, 4096), q(N, 128), np.ones((len(P), 4), "<f4"), q(U, 256), q(L, 256), T[:, ::-1].astype("<i4")]; heads.append({"name": name, "points": len(P), "corners": int(T.size)}); body += [a.tobytes() for a in arr]
    h = json.dumps(heads).encode(); raw = struct.pack("<I", len(h)) + h; raw += b"\0" * (-len(raw) % 4) + b"".join(body); import packed; packed.write(path, raw); print("%s: %d KB" % (path, os.path.getsize(path) // 1024))


COL = {SKIN: (0.90, 0.72, 0.60), HAIR: (0.16, 0.12, 0.11), TOP: (0.62, 0.70, 0.74), LEGS: (0.30, 0.34, 0.44), SHOES: (0.30, 0.27, 0.26), BAG: (0.70, 0.46, 0.34), DARK: (0.08, 0.08, 0.09), PALE: (0.92, 0.92, 0.90), SCREEN: (0.8, 0.9, 1.0), LIPS: (0.78, 0.47, 0.44), WHITE: (0.93, 0.92, 0.90), IRIS: (0.14, 0.09, 0.07), INNER: (0.92, 0.90, 0.84)}


def look(parts, path, cams=((0, 1.0, -3.2, 0),), w=700, h=900, at=1.0, fov=36, samples=24):
    """A photograph of some of them. parts: [(V, tris, N or None, colour, where)]"""
    import bpy
    from mathutils import Vector
    bpy.ops.wm.read_factory_settings(use_empty=True); c = bpy.context.scene; c.render.engine = "CYCLES"; c.cycles.samples = samples; c.cycles.use_denoising = True; c.view_settings.view_transform = "Standard"; c.world = bpy.data.worlds.new("w"); c.world.use_nodes = True; c.world.node_tree.nodes["Background"].inputs[0].default_value = (0.75, 0.8, 0.9, 1); c.world.node_tree.nodes["Background"].inputs[1].default_value = 0.7
    for n, (V, T, N, col, o) in enumerate(parts):
        k = np.unique(T); r = np.zeros(len(V), int); r[k] = np.arange(len(k)); V, N, T = V[k], None if N is None else N[k], r[T]; q = V + np.array(o); me = bpy.data.meshes.new("m"); me.from_pydata(np.stack([q[:, 0], -q[:, 2], q[:, 1]], 1).tolist(), [], np.asarray(T).tolist()); ok = not me.validate(); me.shade_smooth(); m = bpy.data.materials.new("m"); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value = (*[x ** 2.2 for x in col], 1); b.inputs["Roughness"].default_value = 0.7; me.materials.append(m)
        if N is not None and ok: me.normals_split_custom_set_from_vertices(np.stack([N[:, 0], -N[:, 2], N[:, 1]], 1).tolist())
        bpy.context.collection.objects.link(bpy.data.objects.new("m", me))
    l = bpy.data.lights.new("s", "SUN"); l.energy = 3; l.angle = 0.2; s_ = bpy.data.objects.new("s", l); s_.rotation_euler = Vector((0.4, -0.5, -0.9)).to_track_quat("-Z", "Y").to_euler(); bpy.context.collection.objects.link(s_)
    for i, (x, y, z, ax) in enumerate(cams):
        k = bpy.data.cameras.new("c"); k.lens_unit = "FOV"; k.angle = math.radians(fov); k.sensor_fit = "VERTICAL"; o = bpy.data.objects.new("c", k); bpy.context.collection.objects.link(o); o.location = (x, -z, y); o.rotation_euler = (Vector((ax, 0, at)) - o.location).to_track_quat("-Z", "Y").to_euler(); c.camera = o; c.render.resolution_x, c.render.resolution_y = w, h; c.render.filepath = path if len(cams) == 1 else path.replace(".png", "%d.png" % i); bpy.ops.render.render(write_still=True)


if __name__ == "__main__" and len(sys.argv) > 2 and sys.argv[2] == "steady":          # the same, for people already made
    import packed, struct; raw = bytearray(packed.read(sys.argv[1])); n = struct.unpack("<I", raw[:4])[0]; at = 4 + n; at += -at % 4
    for h in json.loads(raw[4:4 + n]):
        m = h["points"]; g = lambda o, c, t="<f4": np.frombuffer(bytes(raw[o:o + m * c * 4]), t).reshape(-1, c); P, U, o = g(at, 3), g(at + m * 40, 2), at + m * 48; L = g(o, 2); T = np.frombuffer(bytes(raw[o + m * 8:o + m * 8 + h["corners"] * 4]), "<i4").reshape(-1, 3)
        Q = (np.round(steady(P, U, L, T) * 256) / 256).astype("<f4"); raw[o:o + m * 8] = Q.tobytes(); at = o + m * 8 + h["corners"] * 4 + sum(q[1] * 4 for q in h.get("less", [])); print(h["name"], int((np.abs(Q - L) > 0.02).any(1).sum()), "of", m)
    packed.write(sys.argv[1], bytes(raw))


if __name__ == "__main__" and (len(sys.argv) < 3 or sys.argv[2] not in ("groups", "steady")):
    import bpy; from PIL import Image
    b = Base(sys.argv[1]); im = np.asarray(Image.open(b.root + "/textures/mpfb_lips.jpg").convert("L"), float) / 255; k = np.array([g == "body" for g in b.G]); t = b.T[k]; b.lips = im[np.clip(((1 - t[:, 1]) * im.shape[0]).astype(int), 0, im.shape[0] - 1), np.clip((t[:, 0] * im.shape[1]).astype(int), 0, im.shape[1] - 1)] > 0.5; print("lips:", b.lips.sum(), "faces")
    a = [q for q in sys.argv[2:] if q.isdigit()]; pic = next((q for q in sys.argv[2:] if q.endswith(".png")), None); which = [int(q) for q in a] or range(8); out = []; parts = []
    for j, i in enumerate(which):
        p = Person(b, KINDS[i]); near, far = finish(p), finish(p, False); print(i, len(near[4]), len(far[4]), flush=True); out += [("near%d" % i, near), ("far%d" % i, far)]
        if pic:
            for m, dx in ((near, 0),) + (((far, 0.75),) if "far" in sys.argv else ()):
                P, N, U, L, T = m
                for q in range(13):
                    f = T[U[T[:, 0], 0] == q]
                    if len(f): parts.append((P, f, N, COL[q], (j * 0.85 + dx, 0, 0)))
    if not a: write(out, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "places", "people.real"))
    if pic: n = len(which); mid = (n - 1) * 0.425; look(parts, pic, ((mid, 1.0, -3.4 - 0.2 * n, mid), (mid + 0.35, 1.62, -1.0, mid)) if n < 3 else ((mid, 1.05, -2.2 - n * 0.55, mid),), 700 if n < 3 else 1500, 900 if n < 3 else 620, fov=34)
