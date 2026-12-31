"""What grows behind the arches and in their two tubs: sprays from places/leaves.png, where tools/bake/grow.py says.
    python tools/bake/planting.py          -> places/arches_green.bin (scripts/kit.gd, sprays)"""
import math, os, struct, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
PLACES = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "places")


class Hold:
    """Takes what a crown makes, instead of a place."""
    def __init__(s): s.got = []
    def add(s, q):
        if len(q.P) > 4: s.got.append(q)
        return q
    def tube(s, *a, **k): pass


def keep(hold, name, big=1.0):
    """big: how many times wider a picture is than leaves.png's cells."""
    P, N, U, C, F, n = [], [], [], [], [], 0
    for q in hold.got: P.append(q.P); N.append(q.N); U.append(q.U * big); C.append(q.col); F.append(q.F + n); n += len(q.P)
    P, N, U, C, F = (np.concatenate(a) for a in (P, N, U, C, F)); open(os.path.join(PLACES, name), "wb").write(struct.pack("<II", n, F.size) + b"".join(a.astype("<f4").tobytes() for a in (P, N, U, np.concatenate([C, np.ones((n, 1))], 1))) + F[:, ::-1].astype("<i4").tobytes()); print(name, n // 4, "sprays", P.min(0).round(2), P.max(0).round(2))


if __name__ == "__main__":
    from grow import Crown, bush, unit, turned, any_across
    h = Hold(); r = np.random.default_rng(12)
    for s in (-1, 1): bush(h, (s * 1.95, 0.36, -6.1), 4 + s, (0.42, 0.90, 0.42), "broad", 0.27, 120, hue=0.42)
    c = Crown(); n = 860                                                                        # the bed: it's been let go, so it comes up in heaps
    for i in range(n):
        x = -12.6 + 23.0 * (i + r.uniform(0, 1)) / n; tall = 0.44 + 0.20 * math.sin(x * 1.7) + 0.15 * math.sin(x * 4.1 + 1.0) + 0.08 * math.sin(x * 9.3); up = r.uniform(0, 1) ** 1.05; z = r.normal(0, 0.17); q = np.array([x, 0.50 + tall * up * 0.9, -8.35 + z * (1.1 - 0.5 * up)])
        y = unit([r.normal(0, 0.45), 0.55 + 0.6 * up, z * 1.6 + r.normal(0, 0.35)]); a = turned(any_across(y), y, r.uniform(0, 6.28)); l = r.uniform(0.22, 0.36); c.put(q - y * l * 0.4, a * l * 0.5, y * l, unit([y[0] * 0.4, 0.8, y[2] + 0.15]), "slim" if math.sin(x * 0.9 + 2) > 0.45 else "blossom" if math.sin(x * 2.3) > 0.86 else "broad", float(np.clip(0.4 + 0.25 * math.sin(x * 0.7) + r.normal(0, 0.12), 0, 1)), 0.12 + 0.25 * up)
    c.into(h, 0.55, dark=0.16, thick=0.45); keep(h, "arches_green.bin")
