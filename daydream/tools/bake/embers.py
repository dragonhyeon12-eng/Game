"""Everything that shines by itself in a place (tubes, bulbs, signs, screens), so the air round it can shine too: places/<place>_embers.bin, a list of
[x, y, z, which way it faces (x, y, z), red, green, blue (light, not screen colours), how big it is in square metres], the strongest first.
   python tools/bake/embers.py station0 mall ..."""
import json, sys
from pathlib import Path
import numpy as np
sys.path.insert(0, str(Path(__file__).resolve().parent)); import packed
LIT = 9
HERE = Path(__file__).resolve().parents[2] / "places"


def meshes(path):
    all_ = packed.read(path); list_, at = packed.split(all_)
    for m in list_:
        if "boxes" in m: continue
        n = packed.counts(m); q = [all_[at + sum(n[:i]):at + sum(n[:i + 1])] for i in range(7)]; at += sum(n)
        yield m, np.frombuffer(q[0], "<f4").reshape(-1, 3), np.frombuffer(q[1], "<f4").reshape(-1, 3), np.frombuffer(q[2], "<f4").reshape(-1, 4), np.frombuffer(q[5], "<u4").reshape(-1, 3)


def light(c): c = np.minimum(c, 0.995) ** 2; return c / (1.0 - 0.86 * c)          # (as the camera opens it up: shaders/lens.gdshader)


def find(place, near=0.45, most=3.0):
    P, N, C, A = [], [], [], []
    for m, p, n, c, t in meshes(HERE / (place + ".real")):
        if any(x in m for x in ("part", "leaves", "glass")): continue          # (what moves is told about by whoever moves it)
        k = (c[t[:, 0], 3] * 32 + 0.5).astype(int) == LIT
        if not k.any(): continue
        t = t[k]; a, b, d = p[t[:, 0]], p[t[:, 1]], p[t[:, 2]]; x = np.cross(b - a, d - a); l = np.linalg.norm(x, axis=1); ok = l > 1e-7
        o = m.get("at", [0, 0, 0]); P.append(((a + b + d) / 3 + np.array(o if len(o) == 3 else [0, 0, 0]))[ok]); N.append((n[t].mean(1))[ok]); C.append(light(c[t][:, :, :3].mean(1))[ok]); A.append(l[ok] / 2)
    if not P: return []
    P, N, C, A = map(np.concatenate, (P, N, C, A)); out = []; left = np.ones(len(P), bool); order = np.argsort(-A)
    for i in order:                                     # (whatever's within reach of the biggest piece that's left, and the same colour, is the same lamp; long ones come out as several)
        if not left[i]: continue
        d = np.linalg.norm(P - P[i], axis=1); k = left & (d < max(near, min(np.sqrt(A[i]), most))) & (np.abs(C - C[i]).max(1) < 0.25 * C[i].max() + 0.2); left[k] = False
        w = A[k]; s = w.sum(); q = (P[k] * w[:, None]).sum(0) / s; f = (N[k] * w[:, None]).sum(0) / s; c = (C[k] * w[:, None]).sum(0) / s
        if s * c.max() > 0.004: out.append([*q, *f, *c, s])
    out.sort(key=lambda e: -e[9] * max(e[6:9])); return out


if __name__ == "__main__":
    for place in sys.argv[1:]:
        L = find(place); (HERE / (place + "_embers.bin")).write_text(json.dumps([[round(float(x), 3) for x in e] for e in L], separators=(",", ":"))); print(place, len(L), [[round(float(x), 2) for x in e] for e in L[:3]])
