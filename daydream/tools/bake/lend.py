"""Nobody's meant to see the back of a cupboard, so hardly any of the light picture goes to it, and it comes out black. But now and then somebody can:
through a hatch, or from the foot of a stair. So whatever's got no light of its own is lent some, from what's round it and faces much the same way."""
import numpy as np
DARK = 0.006


def corners(light, m, ids, some, nd):
    """A corner of a piece that's got no light, where another piece lies flat on it: it goes on from what's beside it, on the same piece."""
    out = light.copy(); n = 0
    for k, w in enumerate(nd.find_objects(ids), 1):
        if w is None or k not in some: continue
        mine = ids[w] == k; dark = mine & (m[w] < max(DARK, 0.07 * float(np.median(m[w][mine])))); far = nd.binary_dilation(dark, iterations=2); lit = mine & ~far
        if lit.sum() < 4: lit = mine & ~dark
        i = nd.distance_transform_edt(~lit, return_distances=False, return_indices=True); give = light[w][i[0], i[1]]; soft = np.stack([nd.gaussian_filter(np.where(mine, give[..., c], 0.0), 1.5) for c in range(3)], -1) / np.maximum(nd.gaussian_filter(mine.astype(np.float32), 1.5), 1e-3)[..., None]
        near = mine & nd.binary_dilation(dark) & (m[w] < 0.4 * soft.mean(-1)); to = dark | near; out[w][to] = np.maximum(light[w][to], soft[to]); n += int(to.sum())
    print("%.2f%% of it was a dark corner of something lit" % (100.0 * n / max((ids > 0).sum(), 1)), flush=True); return out


def lend(light, ids, things, size, light_uv, skip=(), much=0.6, reach=4.0):
    """light: the picture (row 0 is v = 0); ids: which patch each texel's of, counted as they come; skip: kinds that see to themselves."""
    from scipy import ndimage as nd; from scipy.spatial import cKDTree
    l = [(t, p) for t in things for p in t.patches if p.rect]; m = light.mean(-1); no = nd.mean((m < DARK).astype(np.float32), ids, np.arange(1, len(l) + 1)); P, N, C, poor = [], [], [], []
    for k, (t, p) in enumerate(l):
        if p.kind in skip or not len(p.F): continue
        a = t.at[t.show]; f = p.F[np.linspace(0, len(p.F) - 1, min(6, len(p.F))).astype(int)]; c = p.P[f].mean(1) @ a[:3, :3].T + a[:3, 3]; n = p.N[f].mean(1) @ a[:3, :3].T
        if no[k] > 0.5: poor.append((k + 1, c, n)); continue
        q = np.clip((light_uv(p, size)[f].mean(1) * size).astype(int), 0, size - 1); v = light[q[:, 1], q[:, 0]]; ok = v.mean(-1) > DARK; P.append(c[ok]); N.append(n[ok]); C.append(v[ok])
    light = corners(light, m, ids, {k + 1 for k, (t, p) in enumerate(l) if no[k] <= 0.5 and p.kind not in skip and len(p.F)}, nd)
    if not poor: return light
    P, N, C = (np.concatenate(q) for q in (P, N, C)); tree = cKDTree(P); out = light.copy(); m = light.mean(-1); give = np.zeros((len(l) + 1, 3), np.float32)
    for k, c, n in poor:
        d, i = tree.query(c, min(32, len(P)), distance_upper_bound=reach); ok = np.isfinite(d); i = np.where(ok, i, 0); w = np.where(ok, np.maximum((N[i] * n[:, None]).sum(-1) + 0.25, 0.04) ** 2 / (d ** 2 + 0.05), 0.0)
        if w.sum() > 0: give[k] = (C[i] * w[..., None]).sum((0, 1)) / w.sum() * much
    to = ((m < DARK) | (give.sum(-1) > 0)[ids]) & (ids > 0); out[to] = np.maximum(out[to], give[ids[to]]); print("%d patches with no light of their own were lent some" % len(poor), flush=True); return out
