"""The floors of a place, from above, for what lies about on them (scripts/litter.gd puts it there, on the graphics chip): places/<place>_floors.png, three
pictures side by side: how high it is there (two bytes) and how much would gather; where its light is in the light picture, across (two bytes) and what sort
of floor it is; the same, down. One under another if there's more than one storey.
   python tools/bake/floors.py mall nobody ...        python tools/bake/floors.py how mall ...   (what heights there are)"""
import json, sys
from pathlib import Path
import numpy as np
sys.path.insert(0, str(Path(__file__).resolve().parent)); import packed
HERE = Path(__file__).resolve().parents[2] / "places"
PLAIN, TILE, SLAB, PLANK, BRICK, LEAF, GRASS, ROAD, SHINGLE, LIT, GLASS, METAL, TOWN, BOARD, CONCRETE, GRAVEL, MOSS, EARTH, CLOTH, MARBLE, BARK, BUMPS = range(22)
HARD, STREET, GROUND = 1, 2, 3
SORT = {TILE: HARD, SLAB: HARD, PLANK: HARD, BOARD: HARD, MARBLE: HARD, BUMPS: HARD, PLAIN: HARD, BRICK: HARD, CLOTH: HARD, CONCRETE: STREET, ROAD: STREET, GRAVEL: STREET, GRASS: GROUND, MOSS: GROUND, EARTH: GROUND, TOWN: 9}
# the storeys: from what height, to what height. Then how big a square is, in metres
STATION = ([(-0.07, 0.06)], 0.08, (-33.6, -16.2, 67.2, 24.2)); SHOPS = [(-0.03, 0.03), (4.97, 5.03), (9.97, 10.03)]; WIRES = (-66.0, -69.4, 134.0, 141.0)
ROOMS = {"station": STATION, "last": STATION, "mall": (SHOPS, 0.08, (-19.0, -26.4, 49.0, 70.0)), "closing": (SHOPS, 0.08, (-22.0, -28.0, 60.0, 56.0)), "complex": ([(-0.03, 0.03)], 0.08, (-9.0, -12.4, 101.6, 32.0)),
	"suburbia": ([(-0.02, 0.30)], 0.16, (-14.5, -109.0, 199.0, 113.5)), "nobody": ([(-0.02, 0.30)], 0.12, (-14.5, -86.0, 150.0, 90.6)), "highwires": ([(-0.02, 0.30)], 0.12, WIRES), "lines": ([(-0.02, 0.30)], 0.12, WIRES),
	"late": ([(-12.03, -11.97), (-4.03, -3.97), (-0.03, 0.03)], 0.20, (-44.0, -34.0, 254.0, 64.0))}


def meshes(path):
    all_ = packed.read(path); list_, at = packed.split(all_)
    for m in list_:
        if "boxes" in m: continue
        n = packed.counts(m); q = [all_[at + sum(n[:i]):at + sum(n[:i + 1])] for i in range(7)]; at += sum(n)
        if any(x in m for x in ("leaves", "glass", "part")): continue
        yield (*(np.frombuffer(q[i], "<f4").reshape(-1, w) for i, w in ((0, 3), (1, 3), (2, 4), (4, 2))), np.frombuffer(q[5], "<u4").reshape(-1, 3))


def read(place):
    P, N, K, L = [], [], [], []
    for p, n, c, l, t in meshes(HERE / (place + ".real")): P.append(p[t]); N.append(n[t].mean(1)); K.append((c[t[:, 0], 3] * 32 + 0.5).astype(int)); L.append(l[t])
    return map(np.concatenate, (P, N, K, L))


def how(place):
    P, N, K, L = read(place); up = N[:, 1] > 0.9; a = np.linalg.norm(np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0]), axis=1) / 2; y = np.round(P[:, :, 1].mean(1), 2); out = {}
    for h, k, s in zip(y[up], K[up], a[up]): out[(h, k)] = out.get((h, k), 0) + s
    big = sorted([(h, k, s) for (h, k), s in out.items() if s > 12]); Q = P[up]; print(place, "x %.0f..%.0f z %.0f..%.0f" % (*np.percentile(Q[:, :, 0], (0, 100)), *np.percentile(Q[:, :, 2], (0, 100))), " ".join("%.2f:%d:%.0f" % q for q in big)[:1500])


def draw(tris, cell, x0, z0, nx, nz, todo):
    """Every square whose middle is in one of the triangles: todo(which, rows, columns, its shares of the three corners)"""
    for i, t in enumerate(tris):
        a, b, c = t; lo = np.minimum(np.minimum(a, b), c); hi = np.maximum(np.maximum(a, b), c); j0, k0 = (max(int(np.ceil((lo[q] - o) / cell - 0.5)), 0) for q, o in ((0, x0), (1, z0))); j1, k1 = (min(int(np.floor((hi[q] - o) / cell - 0.5)), n - 1) for q, o, n in ((0, x0, nx), (1, z0, nz)))
        if j1 < j0 or k1 < k0: continue
        x = x0 + (np.arange(j0, j1 + 1) + 0.5) * cell; z = (z0 + (np.arange(k0, k1 + 1) + 0.5) * cell)[:, None]; d = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if abs(d) < 1e-9: continue
        u = ((b[1] - c[1]) * (x - c[0]) + (c[0] - b[0]) * (z - c[1])) / d; v = ((c[1] - a[1]) * (x - c[0]) + (a[0] - c[0]) * (z - c[1])) / d; w = 1 - u - v; r, q = np.nonzero((u > -1e-5) & (v > -1e-5) & (w > -1e-5))
        if len(r): todo(i, r + k0, q + j0, u[r, q], v[r, q], w[r, q])


def make(place):
    from PIL import Image
    from scipy import ndimage
    key = place.rstrip("01234"); storeys, cell, (x0, z0, wide, deep) = ROOMS[key]; nx, nz = int(wide / cell), int(deep / cell); P, N, K, L = read(place); out = []
    steep = np.abs(N[:, 1]) < 0.5; lo, hi = P[:, :, 1].min(1), P[:, :, 1].max(1)
    for y0, y1 in storeys:
        H = np.full((nz, nx), -99.0); W = np.zeros((nz, nx, 2)); S = np.zeros((nz, nx), np.uint8); f = np.flatnonzero((N[:, 1] > 0.9) & (lo > y0) & (hi < y1) & np.isin(K, list(SORT)))
        def put(i, r, c, u, v, w):
            i = f[i]; h = P[i, 0, 1] * u + P[i, 1, 1] * v + P[i, 2, 1] * w; k = h > H[r, c]; r, c = r[k], c[k]; H[r, c] = h[k]; W[r, c] = (L[i, 0] * u[:, None] + L[i, 1] * v[:, None] + L[i, 2] * w[:, None])[k]; S[r, c] = SORT[int(K[i])]
        draw(P[f][:, :, [0, 2]], cell, x0, z0, nx, nz, put); there = H > -90
        X, Z = np.meshgrid(x0 + (np.arange(nx) + 0.5) * cell, z0 + (np.arange(nz) + 0.5) * cell); road = np.abs(np.mod(Z / 26 + 0.5, 1) - 0.5) * 26 < 5.2; lane = np.abs(np.mod(X / 20 + 0.5, 1) - 0.5) * 20 < 1.35; S[(S == 9) & (road | lane)] = STREET; S[S == 9] = GROUND          # (the suburb's streets are drawn by a sum: shaders/block.gdshader, k == 12)
        # what stands on it: nothing lies in a wall, but most of it's blown up against one
        mid = np.where(there, H, np.median(H[there]))
        block = np.zeros((nz, nx), bool); g = np.flatnonzero(steep & (hi > y0 + 0.05) & (lo < y1 + 0.30)); E = P[g]
        for a, b in ((0, 1), (1, 2), (2, 0)):
            A, B = E[:, a], E[:, b]; n = np.maximum(np.ceil(np.linalg.norm((B - A)[:, [0, 2]], axis=1) / (cell * 0.6)), 1).astype(int) + 1
            for m in np.unique(n):
                q = n == m; t = np.linspace(0, 1, m)[None, :, None]; X = (A[q][:, None] * (1 - t) + B[q][:, None] * t).reshape(-1, 3); c = np.floor((X[:, 0] - x0) / cell).astype(int); r = np.floor((X[:, 2] - z0) / cell).astype(int); k = (c >= 0) & (r >= 0) & (c < nx) & (r < nz); X, r, c = X[k], r[k], c[k]
                k = (X[:, 1] > mid[r, c] - 0.01) & (X[:, 1] < mid[r, c] + 0.45); block[r[k], c[k]] = True
        # not right at an edge either, where it'd stick out over it
        step = np.where(S == GROUND, 0.06, 0.02); flat = there.copy()
        for d, a in ((1, 0), (-1, 0), (1, 1), (-1, 1)): flat &= np.roll(there, d, a) & (np.abs(np.roll(np.where(there, H, -99), d, a) - H) < step)
        flat &= ~block; far = ndimage.distance_transform_edt(~block) * cell; much = np.where(S == GROUND, 0.62, 0.30 + 0.70 * np.exp(-np.maximum(far - 0.05, 0) / 0.40)) * flat; lit = W[:, :, 0] > 0
        h = np.clip((np.where(there, H, 0) + 64) / 128 * 65535, 0, 65535).astype(int); u, v = (np.clip(W[:, :, i] * 65535, 0, 65535).astype(int) for i in (0, 1)); two = lambda q: (q >> 8, q & 255)
        out.append(np.concatenate([np.stack([*two(h), (much * 255).astype(int)], 2), np.stack([*two(u), S * 40], 2), np.stack([*two(v), lit * 255], 2)], 1).astype(np.uint8)); print(place, "%.2f" % y0, "%d x %d" % (nx, nz), "floor %.0f%%" % (100 * there.mean()), "for litter %.0f%%" % (100 * flat.mean()), "lit %.0f%%" % (100 * (lit & flat).sum() / max(flat.sum(), 1)))
    Image.fromarray(np.concatenate(out, 0)).save(HERE / (place + "_floors.png"), optimize=True); print(" ", (HERE / (place + "_floors.png")).stat().st_size // 1024, "KB")
    list_ = HERE / "floors.bin"; all_ = json.loads(list_.read_text()) if list_.exists() else {}; all_[place] = {"at": [x0, z0, cell, nx], "storeys": [round((a + b) / 2, 2) for a, b in storeys]}; list_.write_text(json.dumps(all_, sort_keys=True))


if __name__ == "__main__":
    if sys.argv[1] == "how": [how(p) for p in sys.argv[2:]]
    else: [make(p) for p in sys.argv[1:]]
