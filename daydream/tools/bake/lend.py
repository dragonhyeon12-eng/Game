"""Nobody's meant to see the back of a cupboard, so hardly any of the light picture goes to it, and it comes out black. But now and then somebody can:
through a hatch, or from the foot of a stair. So whatever's got no light of its own is lent some, from what's round it and faces much the same way."""
import numpy as np
DARK = 0.006


def corners(light, m, ids, some, nd, DARK=DARK):
    """A corner of a piece that's got no light, where another piece lies flat on it: it goes on from what's beside it, on the same piece."""
    out = light.copy(); n = 0
    for k, w in enumerate(nd.find_objects(ids), 1):
        if w is None or k not in some: continue
        mine = ids[w] == k; dark = mine & (m[w] < max(DARK, 0.07 * float(np.median(m[w][mine])))); far = nd.binary_dilation(dark, iterations=2); lit = mine & ~far
        if lit.sum() < 4: lit = mine & ~dark
        i = nd.distance_transform_edt(~lit, return_distances=False, return_indices=True); give = light[w][i[0], i[1]]; soft = np.stack([nd.gaussian_filter(np.where(mine, give[..., c], 0.0), 1.5) for c in range(3)], -1) / np.maximum(nd.gaussian_filter(mine.astype(np.float32), 1.5), 1e-3)[..., None]
        near = mine & nd.binary_dilation(dark) & (m[w] < 0.4 * soft.mean(-1)); to = dark | near; out[w][to] = np.maximum(light[w][to], soft[to]); n += int(to.sum())
    print("%.2f%% of it was a dark corner of something lit" % (100.0 * n / max((ids > 0).sum(), 1)), flush=True); return out


def rims(light, ids, wide=2, over=2.2):
    """The edge of a wall looks out past the ceiling that ends it, and catches the sun outside: a bright line, as wide as a texel or two, with nothing
    beside it. It's brought down to what's next to it."""
    ids = ids.astype(np.int32); inner = ids > 0
    for ax in (0, 1):
        for d in range(1, wide + 1): inner &= (np.roll(ids, d, ax) == ids) & (np.roll(ids, -d, ax) == ids)
    y, x = np.nonzero((ids > 0) & ~inner); k = ids[y, x]; h, w = ids.shape; sum_ = np.zeros((len(y), 3), np.float32); n = np.zeros(len(y), np.float32); r = wide + 1
    for dy in range(-r, r + 1):
        for dx in range(-r, r + 1):
            if not (dx or dy): continue
            v, u = np.clip(y + dy, 0, h - 1), np.clip(x + dx, 0, w - 1); ok = inner[v, u] & (ids[v, u] == k); n += ok; sum_ += light[v, u] * ok[:, None]
    have = n > 0; to = sum_ / np.maximum(n, 1)[:, None]; m = light[y, x].mean(-1); t = to.mean(-1); hit = have & (m > over * t + 0.012); out = light.copy(); out[y[hit], x[hit]] = to[hit]
    print("%d texels of light had leaked in round the edges" % hit.sum(), flush=True); return out


def shut(light, ids, things, size, light_uv, boxes):
    """Walls go on a little way past the ceiling, and what's up there may be in the sun. boxes: [(least corner, most corner)] of where nobody can see: the
    light in there is put out, and corners() has it go on from what can be seen."""
    out = light.copy(); n = 0; lo, hi = (np.array([b[i] for b in boxes], float) for i in (0, 1))
    for k, (t, p) in enumerate([(t, p) for t in things for p in t.patches if p.rect], 1):
        a = t.at[t.show]; w = p.P @ a[:3, :3].T + a[:3, 3]; near = ((w.max(0) >= lo) & (w.min(0) <= hi)).all(1)
        if not near.any(): continue
        q = light_uv(p, size) * size - 0.5; A = np.c_[q, np.ones(len(q))]; fit, *_ = np.linalg.lstsq(A, w, rcond=None)
        if np.abs(A @ fit - w).max() > 0.02: continue          # (only flat ones)
        x0, y0 = np.floor(q.min(0)).astype(int) - 1; x1, y1 = np.ceil(q.max(0)).astype(int) + 2; x0, y0 = max(x0, 0), max(y0, 0); y, x = np.mgrid[y0:min(y1, size), x0:min(x1, size)]
        at = np.stack([x, y, np.ones_like(x)], -1) @ fit; hit = np.zeros(x.shape, bool)
        for b in np.nonzero(near)[0]: hit |= ((at >= lo[b]) & (at <= hi[b])).all(-1)
        hit &= ids[y, x] == k; out[y[hit], x[hit]] = 0.0; n += int(hit.sum())
    print("%d texels nobody can see put out" % n, flush=True); return out


def lend(light, ids, things, size, light_uv, skip=(), much=0.6, reach=4.0, DARK=DARK):
    """light: the picture (row 0 is v = 0); ids: which patch each texel's of, counted as they come; skip: kinds that see to themselves; DARK: less than this is none (at night, a wall in the dark isn't a mistake)."""
    from scipy import ndimage as nd; from scipy.spatial import cKDTree
    l = [(t, p) for t in things for p in t.patches if p.rect]; m = light.mean(-1); no = nd.mean((m < DARK).astype(np.float32), ids, np.arange(1, len(l) + 1)); P, N, C, W, poor = [], [], [], [], []; who = lambda t: id(t) if getattr(t, "own", False) else 0          # (what moves was lit by itself, maybe under another sky: it only lends to itself)
    for k, (t, p) in enumerate(l):
        if p.kind in skip or not len(p.F): continue
        a = t.at[t.show]; f = p.F[np.linspace(0, len(p.F) - 1, min(6, len(p.F))).astype(int)]; c = p.P[f].mean(1) @ a[:3, :3].T + a[:3, 3]; n = p.N[f].mean(1) @ a[:3, :3].T
        if no[k] > 0.5: poor.append((k + 1, c, n, who(t))); continue
        q = np.clip((light_uv(p, size)[f].mean(1) * size).astype(int), 0, size - 1); v = light[q[:, 1], q[:, 0]]; ok = v.mean(-1) > DARK; P.append(c[ok]); N.append(n[ok]); C.append(v[ok]); W.append(np.full(int(ok.sum()), who(t), np.int64))
    light = corners(rims(light, ids), m, ids, {k + 1 for k, (t, p) in enumerate(l) if no[k] <= 0.5 and p.kind not in skip and len(p.F)}, nd, DARK)
    if not poor: return light
    P, N, C, W = (np.concatenate(q) for q in (P, N, C, W)); out = light.copy(); m = light.mean(-1); give = np.zeros((len(l) + 1, 3), np.float32); trees = {w: (np.nonzero(W == w)[0], cKDTree(P[W == w])) for w in np.unique(W)}
    for k, c, n, w_ in poor:
        if w_ not in trees: continue
        mine, tree = trees[w_]; d, i = tree.query(c, min(32, len(mine)), distance_upper_bound=reach); d, i = d.reshape(len(c), -1), i.reshape(len(c), -1); ok = np.isfinite(d); i = mine[np.where(ok, i, 0)]; w = np.where(ok, np.maximum((N[i] * n[:, None]).sum(-1) + 0.25, 0.04) ** 2 / (d ** 2 + 0.05), 0.0)
        if w.sum() > 0: give[k] = (C[i] * w[..., None]).sum((0, 1)) / w.sum() * much
    to = ((m < DARK) | (give.sum(-1) > 0)[ids]) & (ids > 0); out[to] = np.maximum(out[to], give[ids[to]]); print("%d patches with no light of their own were lent some" % len(poor), flush=True); return out
