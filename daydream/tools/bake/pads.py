"""The lily pads at the last stop: their light was taken from underneath, where it's black. They borrow it from the floor right under them, a little
brighter for lying on top of the water, and get their veins and a browned edge.   python tools/bake/pads.py"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import packed, numpy as np
path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "places", "last.real")
raw = bytearray(packed.read(path)); list_, at = packed.split(bytes(raw)); pads = []; floor = []; n = 0
for m in list_:
    if "boxes" in m: continue
    c = packed.counts(m); k = m["points"]; o = np.cumsum([at] + c); P, N = (np.frombuffer(raw, "<f4", k * 3, o[i]).reshape(-1, 3) for i in (0, 1)); C = np.frombuffer(raw, "<f4", k * 4, o[2]).reshape(-1, 4); L = np.frombuffer(raw, "<f4", k * 2, o[4]).reshape(-1, 2); T = np.frombuffer(raw, "<u4", m["corners"], o[5]).reshape(-1, 3)
    up = N[:, 1] > 0.99; pad = up & (P[:, 1] > 0.029) & (P[:, 1] < 0.043) & (P[:, 0] > 19) & (P[:, 2] > 0.5) & (P[:, 2] < 7.6); pads.append((m, pad, P, C, L, T, o))
    flat = up[T].all(1) & (np.abs(P[T][:, :, 1] - P[T][:, :1, 1]).max(1) < 0.002) & (P[T][:, 0, 1] < 0.029) & (P[T][:, 0, 1] > -0.1) & (P[T][:, :, 0].max(1) > 18); floor.append((P[T][flat][:, :, [0, 2]], L[T][flat], P[T][flat][:, 0, 1])); at += sum(c)
F = np.concatenate([f[0] for f in floor]); G = np.concatenate([f[1] for f in floor]); Y = np.concatenate([f[2] for f in floor])
def under(x, z):
    """-> where the light of the highest floor under there is"""
    a, b, c = F[:, 0], F[:, 1], F[:, 2]; d = (b[:, 1] - c[:, 1]) * (a[:, 0] - c[:, 0]) + (c[:, 0] - b[:, 0]) * (a[:, 1] - c[:, 1]); d = np.where(np.abs(d) < 1e-9, 1e-9, d)
    u = ((b[:, 1] - c[:, 1]) * (x - c[:, 0]) + (c[:, 0] - b[:, 0]) * (z - c[:, 1])) / d; v = ((c[:, 1] - a[:, 1]) * (x - c[:, 0]) + (a[:, 0] - c[:, 0]) * (z - c[:, 1])) / d; w = 1 - u - v; inside = np.minimum(np.minimum(u, v), w)
    i = int(np.argmax(np.where(inside > -1e-4, 10.0 + Y, inside))); k = np.clip([u[i], v[i], w[i]], 0, 1); return (G[i] * (k / k.sum())[:, None]).sum(0), inside[i] > -1e-4
r = np.random.default_rng(4); done = bare = blooms = 0
for m, pad, P, C, L, T, o in pads:
    i = np.flatnonzero(pad); C, L = C.copy(), L.copy(); assert len(i) % 16 == 0
    for q in i.reshape(-1, 16):
        assert np.ptp(P[q][:, [0, 2]], 0).max() < 0.5; c = C[q[0], :3] * 1.55 * r.uniform(0.85, 1.12); old = r.uniform(0.0, 0.5)
        mid, ok = under(*P[q[0]][[0, 2]]); done += 1; bare += not ok
        for n, j in enumerate(q):
            L[j] = mid; vein = 1.10 if n == 0 else (1.16 if n % 2 else 0.80); C[j, :3] = np.clip(c * vein * (1 - old * (0.0 if n == 0 else 0.5)) + np.array((0.42, 0.30, 0.10)) * old * (0.0 if n == 0 else 0.5), 0, 1)
    lily = (P[:, 1] > 0.045) & (P[:, 1] < 0.115) & (P[:, 0] > 19) & (P[:, 2] > 0.5) & (P[:, 2] < 7.6) & (C[:, 0] > 0.9) & (C[:, 1] > 0.8)          # (and the flowers on some of them)
    for j in np.flatnonzero(lily): L[j] = under(*P[j][[0, 2]])[0]; blooms += 1
    raw[o[2]:o[3]] = C.astype("<f4").tobytes(); raw[o[4]:o[5]] = L.astype("<f4").tobytes()
packed.write(path, bytes(raw)); print(done, "pads,", bare, "with no floor under them,", blooms, "points of flowers")
