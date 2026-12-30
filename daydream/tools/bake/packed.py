"""How a place's meshes are packed: places/<place>.real (scripts/real.gd reads them).
"RL02", how long it is unpacked, then zstd of: the list of what there is (JSON), then all the meshes' points, then all their normals, colours, the
pattern's metres, where their light is, their triangles, and the plainer versions' triangles. Points and triangles are kept a byte at a time (all
the first bytes, then all the second...), in blocks of 1365, because that packs to a third; the game turns them back by rotating a picture.
   python tools/bake/packed.py places/mall.real ...       (packs ones that are still the old way)"""
import json, struct, sys, zlib
import numpy as np
ROWS = 1365
SIZES = (12, 12, 16, 8, 8)


def planes(b, back=False):
    a = np.frombuffer(b, np.uint8); out = []
    for i in range(0, len(a), ROWS * 12):
        q = a[i:i + ROWS * 12]; n = len(q) // 12; out.append((q.reshape(12, n)[::-1].T if back else q.reshape(n, 12).T[::-1]).tobytes())
    return b"".join(out)


def split(all_):
    """-> the list, where the rest starts"""
    h = struct.unpack("<I", all_[:4])[0]; at = 4 + h; return json.loads(all_[4:4 + h].decode()), at + (4 - at % 4) % 4


def counts(m): return [m["points"] * s for s in SIZES] + [m["corners"] * 4, sum(q[1] * 4 for q in m.get("less", []))]


def read(path):
    """-> as it's worked on: the list, then mesh by mesh"""
    raw = open(path, "rb").read()
    if raw[:4] != b"RL02": return zlib.decompress(raw[4:])
    import zstandard
    all_ = zstandard.ZstdDecompressor().decompress(raw[8:]); list_, at = split(all_); real = [m for m in list_ if "boxes" not in m]; sizes = np.array([counts(m) for m in real]); by = []
    for k in range(7): long = int(sizes[:, k].sum()); q = all_[at:at + long]; at += long; by.append(planes(q, True) if k in (0, 5, 6) else q)
    off = np.concatenate([np.zeros((1, 7), int), np.cumsum(sizes, 0)]); _, start = split(all_)
    return all_[:start] + b"".join(by[k][off[i, k]:off[i + 1, k]] for i in range(len(real)) for k in range(7))


def write(path, all_):
    import zstandard
    list_, start = split(all_); at = start; by = [[] for _ in range(7)]
    for m in list_:
        if "boxes" in m: continue
        for k, long in enumerate(counts(m)): by[k].append(all_[at:at + long]); at += long
    new = all_[:start] + b"".join(planes(b"".join(q)) if k in (0, 5, 6) else b"".join(q) for k, q in enumerate(by)); open(path, "wb").write(b"RL02" + struct.pack("<I", len(new)) + zstandard.ZstdCompressor(level=22).compress(new))


if __name__ == "__main__":
    for p in sys.argv[1:]: a = read(p); write(p, a); assert read(p) == a; print(p, len(open(p, "rb").read()) // 1024, "KB")
