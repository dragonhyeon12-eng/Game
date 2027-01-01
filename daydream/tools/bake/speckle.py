"""The last of the speckle, where it shows most: in the dark, a few paths of light more or less are a dot on the wall. There, a bright spot
narrower than seven texels isn't light, and is brought down to what's round it; and no texel stands far out from the middle of its neighbours
(unless it's so far out that it's the edge of something). Only ever looking at the same patch."""
import numpy as np


def speckle(light, ids, dark=0.16, stray=0.07, r=3):
    from scipy.ndimage import median_filter
    e = light.astype(np.float32).copy(); W = np.array([0.3, 0.59, 0.11], np.float32); ids = ids.astype(np.int32)
    def reach(x, way, worst):                   # the least or the most of it within r, along and then across, in the same patch
        for ax in (0, 1):
            o = x.copy()
            for d in range(1, r + 1):
                for s in (-d, d): o = way(o, np.where(np.roll(ids, s, ax) == ids, np.roll(x, s, ax), worst))
            x = o
        return x
    l = e @ W; ids = np.where(l > 1e-4, ids, 0)          # (what's inside a wall has no light, and no say)
    base = reach(reach(l, np.minimum, np.inf), np.maximum, -np.inf); much = np.clip((dark - base) / (dark * 0.5), 0, 1) * np.clip((dark * 2.8 - l) / dark, 0, 1) * np.clip(9.0 - l / np.maximum(base, 1e-5), 0, 1) * (ids > 0)          # (a small pane in the sun between dark bars is still in the sun)
    to = np.minimum(l, base * 1.06 + 0.0008); e *= (1 + (to / np.maximum(l, 1e-6) - 1) * much)[..., None]
    l = e @ W; m = np.stack([median_filter(e[..., c], 5) for c in range(3)], -1); ml = m @ W; much = np.clip((dark - ml) / (dark * 0.5), 0, 1) * np.clip((dark * 1.4 - l) / (dark * 0.5), 0, 1) * (ids > 0)
    out = l / np.maximum(ml, 1e-5); edge = np.clip((np.abs(out - 1.0) - 0.25) / 0.2, 0, 1); to = m * np.clip(out, 1 - stray, 1 + stray)[..., None]; e += (to - e) * (much * (1 - edge))[..., None]
    print("%.1f%% of it calmer" % (100 * (np.abs(e - light).max(-1) > 0.002).mean()), flush=True); return e
