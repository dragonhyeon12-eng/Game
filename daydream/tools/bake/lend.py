"""Nobody's meant to see the back of a cupboard, so hardly any of the light picture goes to it, and it comes out black. But now and then somebody can:
through a hatch, or from the foot of a stair. So whatever's got no light of its own is lent some, from what's round it and faces much the same way."""
import numpy as np
DARK = 0.006


def lend(light, ids, things, size, light_uv, skip=(), much=0.6, reach=4.0):
    """light: the picture (row 0 is v = 0); ids: which patch each texel's of, counted as they come; skip: kinds that see to themselves."""
    from scipy import ndimage as nd; from scipy.spatial import cKDTree
    l = [(t, p) for t in things for p in t.patches if p.rect]; m = light.mean(-1); no = nd.mean((m < DARK).astype(np.float32), ids, np.arange(1, len(l) + 1)); P, N, C, poor = [], [], [], []
    for k, (t, p) in enumerate(l):
        if p.kind in skip or not len(p.F): continue
        a = t.at[t.show]; f = p.F[np.linspace(0, len(p.F) - 1, min(6, len(p.F))).astype(int)]; c = p.P[f].mean(1) @ a[:3, :3].T + a[:3, 3]; n = p.N[f].mean(1) @ a[:3, :3].T
        if no[k] > 0.5: poor.append((k + 1, c, n)); continue
        q = np.clip((light_uv(p, size)[f].mean(1) * size).astype(int), 0, size - 1); v = light[q[:, 1], q[:, 0]]; ok = v.mean(-1) > DARK; P.append(c[ok]); N.append(n[ok]); C.append(v[ok])
    if not poor: return light
    P, N, C = (np.concatenate(q) for q in (P, N, C)); tree = cKDTree(P); out = light.copy(); give = np.zeros((len(l) + 1, 3), np.float32)
    for k, c, n in poor:
        d, i = tree.query(c, min(32, len(P)), distance_upper_bound=reach); ok = np.isfinite(d); i = np.where(ok, i, 0); w = np.where(ok, np.maximum((N[i] * n[:, None]).sum(-1) + 0.25, 0.04) ** 2 / (d ** 2 + 0.05), 0.0)
        if w.sum() > 0: give[k] = (C[i] * w[..., None]).sum((0, 1)) / w.sum() * much
    to = (m < DARK) & (ids > 0); out[to] = np.maximum(out[to], give[ids[to]]); print("%d patches with no light of their own were lent some" % len(poor), flush=True); return out
