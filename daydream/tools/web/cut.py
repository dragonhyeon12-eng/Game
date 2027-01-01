"""Cuts the game's data into pieces the host will take, each called after what's in it: python3 tools/web/cut.py <index.pck> <output folder>
Where it's cut depends only on the bytes round the cut, so what hasn't changed since the last version comes out as the same pieces with the same
names: they needn't be sent again, or fetched again by someone who has them already. Prints the names, in order, for the page."""
import sys, hashlib, os
LEAST, MOST = 3 << 20, 15 << 20
ONE_IN = (1 << 18) - 1                              # (in so many places of sixteen bytes: about every four megabytes)
b = open(sys.argv[1], "rb").read(); n = len(b) // 16
try:
    import numpy as np
    w = np.frombuffer(b, "<u8", n * 2); h = (w[::2] * np.uint64(0x9E3779B97F4A7C15)) ^ (w[1::2] * np.uint64(0xC2B2AE3D27D4EB4F)); h ^= h >> np.uint64(29); spots = (np.flatnonzero(((h & np.uint64(ONE_IN)) == 1) & (w[::2] != 0)) * 16).tolist()
except ImportError:
    M = (1 << 64) - 1; spots = []
    for i in range(0, n * 16, 16):
        a, c = int.from_bytes(b[i:i + 8], "little"), int.from_bytes(b[i + 8:i + 16], "little"); x = (a * 0x9E3779B97F4A7C15 & M) ^ (c * 0xC2B2AE3D27D4EB4F & M); x ^= x >> 29
        if x & ONE_IN == 1 and a: spots.append(i)
cuts = [0, 1 << 16]                                 # (the head of it says where the list of files is: that changes each time, so it's a piece of its own)
for s in spots + [len(b)]:
    while s - cuts[-1] > MOST: cuts.append(cuts[-1] + MOST)
    if s - cuts[-1] >= LEAST or s == len(b): cuts.append(s)
names = []
for a, z in zip(cuts, cuts[1:]):
    name = "data_" + hashlib.sha256(b[a:z]).hexdigest()[:12]; open(os.path.join(sys.argv[2], name + ".wasm"), "wb").write(b[a:z]); names.append(name)
print(",".join("'%s'" % q for q in names))
