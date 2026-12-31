"""What the second half of the line is made of: tile, plaster, concrete, brick, planks ... Each is a square that repeats, in two pictures.
    places/stuff.png        how its colour differs from its own average (0.5: not at all); alpha: how rough
    places/stuff_relief.png red, green: which way it slopes; blue: how open to the light (cracks are dark); alpha: how much of the paint is there
The order is the order of the kinds in scripts/blocks.gd.    python tools/bake/stuff.py [name ...]   (names: only look at those)"""
import os, sys, numpy as np
from PIL import Image
from scipy import ndimage as nd
N = 512; OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "places"); ACROSS = 6
FR = np.fft.fftfreq(N) * N; FX, FY = np.meshgrid(FR, FR); R = np.hypot(FX, FY); R[0, 0] = 1.0
Y, X = np.mgrid[0:N, 0:N] / N


def noise(seed, lo=1.0, hi=256.0, tilt=1.0, sx=1.0, sy=1.0):
    """Noise that repeats: only waves between `lo` and `hi` to the square, long ones stronger by `tilt`. About -1..1. sx, sy: drawn out."""
    r = np.random.default_rng(seed); f = np.fft.fft2(r.normal(size=(N, N))); q = np.hypot(FX / sx, FY / sy); q[0, 0] = 1e9
    f *= q ** -tilt * (q >= lo) * np.exp(-(q / hi) ** 2); a = np.fft.ifft2(f).real; return a / (a.std() * 2.5 + 1e-9)


def cells(seed, n, jitter=1.0):
    """Points strewn about, repeating: -> how far to the nearest, to the second, and which it is."""
    r = np.random.default_rng(seed); g = int(np.sqrt(n)); p = np.stack(np.meshgrid(np.arange(g), np.arange(g)), -1).reshape(-1, 2).astype(float); p = ((p + 0.5 + (r.random(p.shape) - 0.5) * jitter) / g) % 1.0
    from scipy.spatial import cKDTree
    d, i = cKDTree(p, boxsize=1.0).query(np.stack([X, Y], -1).reshape(-1, 2) % 1.0, k=2); return d[:, 0].reshape(N, N), d[:, 1].reshape(N, N), i[:, 0].reshape(N, N) % len(p)


def step(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def soft(a, r): return nd.gaussian_filter(a, r, mode="wrap")
def rand(ids, seed): r = np.random.default_rng(seed).random(4096); return r[ids.astype(int) % 4096]
def warp(a, dx, dy): return nd.map_coordinates(a, [(Y + dy) * N, (X + dx) * N], order=1, mode="wrap")


def grid(nx, ny, line, shift=0.0, wob=None):
    """Tiles or bricks: -> how far inside one (in squares' widths of the whole), which, and where in it. `line`: half the joint."""
    v = Y * ny; row = np.floor(v); u = X * nx + shift * (row % 2)
    if wob is not None: u = u + wob * nx; v = v + np.roll(wob, 97, 0) * ny
    row = np.floor(v); col = np.floor(u); fu = u - col; fv = v - row; d = np.minimum(np.minimum(fu, 1 - fu) / nx, np.minimum(fv, 1 - fv) / ny); return d - line, (col % nx) + (row % ny) * nx, fu, fv


def scratch(seed, many, long=0.2, wide=0.7, deep=1.0):
    r = np.random.default_rng(seed); a = np.zeros((N * 2, N * 2))
    from PIL import ImageDraw
    im = Image.new("F", (N * 2, N * 2)); d = ImageDraw.Draw(im)
    for i in range(many):
        x, y = r.random(2) * N * 2; t = r.random() * np.pi * 2; l = r.exponential(long) * N * 2; p = [(x, y)]
        for k in range(6): t += r.normal() * 0.12; x += np.cos(t) * l / 6; y += np.sin(t) * l / 6; p.append((x, y))
        for ox in (-1, 0, 1):
            for oy in (-1, 0, 1): d.line([(px + ox * N * 2, py + oy * N * 2) for px, py in p], fill=float(r.uniform(0.3, 1.0)), width=1 if r.random() < wide else 2)
    a = np.asarray(im); return a.reshape(N, 2, N, 2).mean((1, 3)) * deep


# Every one gives: colour (3 numbers or one, times its average), roughness 0..1, height in metres, metres across, how much of the paint is there
def plaster():
    big = noise(1, 1, 6, 1.6); roll = noise(2, 30, 110, 0.4); fine = noise(3, 60, 256, 0.2); crack = nd.gaussian_filter(np.abs(noise(4, 2, 40, 1.5)), 0.6, mode="wrap"); hair = (1 - step(0.004, 0.020, crack)) * step(0.35, 0.9, noise(5, 1, 5, 1.2)); chip = step(0.86, 0.95, noise(6, 4, 60, 1.1)) * step(0.2, 0.7, big)
    c = 1 + big * 0.035 + fine * 0.012 - hair * 0.22 - chip * 0.10; stain = soft(step(0.45, 1.0, noise(7, 1, 7, 1.4)), 6); col = np.stack([c - stain * 0.045, c - stain * 0.060, c - stain * 0.095], -1)
    return col, 0.82 + roll * 0.05 - stain * 0.05, roll * 0.00028 + fine * 0.00010 + big * 0.0016 - hair * 0.0010 - chip * 0.0012, 2.4, 1 - chip * 0.9


def tile():                               # glazed, 20 cm; laid by hand, so none quite level
    d, i, u, v = grid(8, 8, 0.0011, wob=noise(10, 1, 4, 1.0) * 0.0006); g = step(-0.0006, 0.0010, d); r1, r2, r3 = rand(i, 1), rand(i, 2), rand(i, 3); edge = step(0.0, 0.010, d)
    craze = 1 - step(0.0, 0.028, np.abs(noise(11, 6, 90, 0.9))); craze *= step(0.62, 0.9, r3) * 0.5; chip = step(1.12, 1.2, noise(12, 12, 90, 0.8) + (1 - step(0, 0.007, d)) * 0.42); drip = step(0.3, 1.2, noise(13, 2, 60, 1.0, 5.0, 0.6)); grime = step(0.1, 0.9, noise(14, 1, 12, 1.2))
    glaze = 1 + (r1 - 0.5) * 0.085 + (r2 > 0.96) * -0.10 + noise(15, 2, 24, 1.2) * 0.012 - craze * 0.05 - (1 - edge) * 0.05 - drip * 0.035; warm = (r2 - 0.5) * 0.03; c = np.stack([glaze + warm, glaze, glaze - warm], -1)
    joint = 0.66 - grime * 0.26 + noise(16, 40, 256, 0.3) * 0.05; c = c * g[..., None] + (joint[..., None] * np.array([1.0, 0.97, 0.91])) * (1 - g[..., None]); c = c * (1 - chip[..., None] * g[..., None] * np.array([0.22, 0.27, 0.34]))
    h = step(-0.0010, 0.0045, d) * 0.0016 + g * ((u - 0.5) * (r1 - 0.5) + (v - 0.5) * (r3 - 0.5)) * 0.0022 + noise(17, 3, 30, 1.0) * 0.00010 * g - chip * 0.0008
    return c, np.where(g > 0.5, 0.13 + drip * 0.10 + craze * 0.15 + chip * 0.5 + grime * 0.05, 0.9), h, 1.6, 1 - chip * g


def slab():                               # the floor: terrazzo squares, 60 cm, walked on for years
    d, i, u, v = grid(3, 3, 0.0009); g = step(-0.0005, 0.0008, d); r1 = rand(i, 4); a, b, k = cells(20, 5200); s = rand(k, 5); s2 = rand(k, 6); chips = step(0.0, 0.0022, b - a) * step(0.42, 0.50, s); a2, b2, k2 = cells(21, 1500); t2 = rand(k2, 7); large = step(0.0, 0.003, b2 - a2) * step(0.80, 0.84, t2)
    pal = np.array([[0.72, 0.70, 0.68], [1.10, 1.08, 1.05], [0.88, 0.80, 0.72], [0.60, 0.62, 0.64], [1.04, 0.98, 0.88], [0.92, 0.93, 0.95]]); c = np.ones((N, N, 3)) * (1 + (r1 - 0.5) * 0.07 + noise(22, 60, 256, 0.2) * 0.02)[..., None]
    c = c * (1 - 0.44 * chips[..., None]) + pal[(s2 * 5.99).astype(int)] * chips[..., None] * 0.44; c = c * (1 - 0.42 * large[..., None]) + pal[(rand(k2, 8) * 5.99).astype(int)] * large[..., None] * 0.42
    scuff = scratch(23, 60, 0.10) * 0.5; dirt = step(0.0, 1.0, noise(24, 1, 9, 1.3)); gum = np.zeros((N, N)); r = np.random.default_rng(25)
    for q in range(4): x, y = r.random(2); q2 = np.hypot((X - x + 0.5) % 1 - 0.5, (Y - y + 0.5) % 1 - 0.5) * (1 + 0.2 * noise(26 + q, 3, 9, 1.0)); gum = np.maximum(gum, 1 - step(0.004, 0.0065, q2))
    c = c * (1 - 0.055 * dirt - 0.10 * scuff - 0.34 * gum)[..., None] * (g * 0.52 + 0.48)[..., None]; wear = step(-0.2, 0.9, noise(27, 1, 7, 1.4))
    return c, np.where(g > 0.5, 0.36 - wear * 0.12 + dirt * 0.10 + scuff * 0.2 + gum * 0.4, 0.85), step(-0.0008, 0.0030, d) * 0.0012 + noise(28, 2, 14, 1.2) * 0.00022 + gum * 0.0007, 1.8, 1 - gum


def plank():                              # clapboards, painted: 17 cm showing of each
    n = 9; v = Y * n; row = np.floor(v); f = v - row; seam = np.zeros((N, N)); r = np.random.default_rng(30)
    for k in range(n): x = r.random(); q = np.abs((X - x + 0.5) % 1 - 0.5); seam = np.maximum(seam, (1 - step(0.0006, 0.0018, q)) * (row == k))
    wood = noise(31, 2, 200, 0.7, 0.25, 6.0); big = noise(32, 1, 6, 1.5); peel = step(0.92, 1.0, noise(33, 3, 90, 0.9, 0.5, 1.8) + (1 - step(0.0, 0.16, f)) * 0.24 + big * 0.12); shade = 1 - (1 - step(0.0, 0.075, f)) * 0.34
    c = (1 + (rand(row, 9) - 0.5) * 0.05 + wood * 0.022 + big * 0.02)[..., None] * np.ones(3); bare = np.array([0.72, 0.66, 0.60]) * (1 + wood * 0.14)[..., None]; c = c * (1 - peel[..., None]) + bare * peel[..., None]; run = step(0.4, 1.2, noise(34, 2, 70, 0.9, 5.0, 0.5)); c = c * (shade * (1 - seam * 0.5) - run * 0.035)[..., None]
    return c, 0.56 + peel * 0.35 + wood * 0.05, (1 - f) * 0.0125 * 0.55 + wood * 0.00030 - peel * 0.0004 - seam * 0.002, 1.53, 1 - peel


def brick():
    d, i, u, v = grid(6, 18, 0.0026, 0.5, noise(40, 2, 14, 1.0) * 0.0012); d = d + noise(41, 10, 90, 0.7) * 0.0012; g = step(-0.0008, 0.0022, d); r1, r2 = rand(i, 10), rand(i, 11); sand = noise(42, 40, 256, 0.2); pits = step(0.80, 1.05, noise(43, 25, 160, 0.4))
    c = np.stack([1 + (r1 - 0.5) * 0.30, 1 + (r1 - 0.5) * 0.34 + (r2 - 0.5) * 0.10, 1 + (r1 - 0.5) * 0.34 + (r2 - 0.5) * 0.16], -1) * (1 + sand * 0.05 - pits * 0.20 + noise(44, 1, 10, 1.3) * 0.05)[..., None]
    m = np.array([1.34, 1.42, 1.44]) * (1 + noise(45, 30, 256, 0.3) * 0.07 + noise(46, 1, 8, 1.2) * 0.06)[..., None]; lime = step(0.55, 1.2, noise(47, 1, 16, 1.1))[..., None] * 0.16
    c = c * g[..., None] + m * (1 - g[..., None]); c = c * (1 - lime) + lime * 1.4; return c, 0.90 + sand * 0.03, step(-0.0020, 0.0040, d) * 0.0060 + sand * 0.00030 - pits * 0.0010 + (r2 - 0.5) * 0.0012 * g, 1.44, np.ones((N, N))


def leaf():                               # a clipped hedge, straight on: leaves over leaves
    r = np.random.default_rng(50); im = np.zeros((N, N, 3)); H = np.full((N, N), -1.0)
    for layer in range(5):
        for q in range([420, 420, 380, 330, 240][layer]):
            x, y = r.random(2) * N; t = r.random() * 6.283; l = r.uniform(15, 27); w = l * r.uniform(0.36, 0.52); s = int(l) + 2; yy, xx = np.mgrid[-s:s + 1, -s:s + 1]; a = (xx * np.cos(t) + yy * np.sin(t)) / l * 2; b = (-xx * np.sin(t) + yy * np.cos(t)) / w * 2; half = np.clip(1 - np.abs(a) ** 1.7, 0, 1) ** 0.85; m = np.abs(b) < half
            tint = np.array([0.92, 1.0, 0.70]) * r.uniform(0.60, 1.05) * [0.34, 0.54, 0.78, 1.0, 1.28][layer] + np.array([0.10, 0.07, 0.0]) * r.random(); vein = np.exp(-(b / 0.10) ** 2) * 0.16 + 0.05 * np.sin(a * 16 + np.abs(b) * 9); sh = (0.86 + 0.22 * b * np.sign(np.cos(t)) + vein)[..., None]
            ii = (np.arange(-s, s + 1) + int(y)) % N; jj = (np.arange(-s, s + 1) + int(x)) % N; ix = np.ix_(ii, jj); hh = layer * 0.010 + (1 - np.abs(b)) * 0.003 + a * 0.002; im[ix] = np.where(m[..., None], tint * sh, im[ix]); H[ix] = np.where(m, hh, H[ix])
    H = np.where(H < 0, -0.008, H); ao = np.clip(1 - np.clip(soft(H, 7) - H, 0, 1) * 34, 0.18, 1); im = np.maximum(im, 0.16) * (0.45 + 0.55 * ao)[..., None]; im = im / im.mean(); im = im ** 0.62; return im / im.mean() * 0.97, 0.55 + 0 * H, H * 0.55, 0.62, ao


def road():                               # asphalt: stones in tar, a sealed crack
    a, b, k = cells(60, 9000); s = rand(k, 12); st = step(0.0, 0.0030, b - a); c = (0.80 + st * (0.16 + s * 0.42)) * (1 + noise(61, 1, 8, 1.4) * 0.08); q = np.abs(noise(62, 1, 26, 1.7)); seal = 1 - step(0.012, 0.030, q); seal *= step(0.2, 0.6, noise(63, 1, 4, 1.0)); crack = (1 - step(0.002, 0.008, np.abs(noise(64, 1, 40, 1.6)))) * step(0.4, 0.8, noise(65, 1, 4, 1.0))
    c = c * (1 - seal * 0.42 - crack * 0.40); return np.stack([c, c, c * 1.01], -1), 0.90 - seal * 0.45, st * 0.0022 * (0.4 + 0.6 * s) * (1 - seal) + seal * 0.0016 - crack * 0.004, 1.5, 1 - crack


def shingle():
    n = 8; row = np.floor(Y * n); f = Y * n - row; m = 8; u = X * m + 0.5 * (row % 2) + (rand(row, 13) - 0.5) * 0.2; col = np.floor(u); fu = u - col; i = col % m + row * m; r1, r2 = rand(i, 14), rand(i, 15); gap = 1 - step(0.018, 0.034, np.minimum(fu, 1 - fu)); grit = noise(70, 60, 256, 0.1); low = f - (r2 - 0.5) * 0.07; butt = 1 - step(0.0, 0.10, low); lichen = step(0.62, 0.86, noise(71, 5, 90, 0.8)) * step(0.0, 0.6, noise(72, 1, 5, 1.2))
    c = (1 + (r1 - 0.5) * 0.34 + grit * 0.07 + noise(73, 1, 7, 1.4) * 0.05) * (1 - butt * 0.45) * (1 - gap * 0.45); c = np.stack([c, c * (1 + (r2 - 0.5) * 0.05), c * (1 + (r2 - 0.5) * 0.09)], -1); c = c * (1 - lichen[..., None] * 0.55) + np.array([1.10, 1.14, 0.88]) * lichen[..., None] * 0.55
    return c, 0.92 + 0 * f, (1 - f) * 0.0060 - gap * 0.004 + grit * 0.0004, 1.28, np.ones((N, N))


def metal():                              # brushed steel or painted sheet, handled for years
    b = noise(80, 20, 256, 0.25, 0.04, 1.0); s = scratch(81, 90, 0.10, 1.0); dent = noise(82, 1, 5, 1.6); hand = step(0.45, 1.1, noise(83, 2, 16, 1.2)); rust = step(1.15, 1.25, noise(84, 6, 80, 0.8) + 0.15 * noise(85, 1, 4, 1.0)); c = (1 + b * 0.035 + dent * 0.02 + s * 0.06)[..., None] * np.ones(3); c = c * (1 - rust[..., None]) + np.array([0.62, 0.44, 0.32]) * rust[..., None]
    return c, 0.30 + b * 0.05 + hand * 0.16 - s * 0.06 + rust * 0.5, b * 0.00004 + dent * 0.0016 - s * 0.00012 + rust * 0.0003, 1.2, 1 - rust


def board():                              # a bench's boards: oiled wood, the grain along it
    warpn = noise(90, 1, 6, 1.6) * 0.10; ring = np.sin((Y * 9 + warpn * 9 + noise(91, 1, 10, 1.4, 0.15, 1.0) * 0.8) * 2 * np.pi); gr = noise(92, 8, 256, 0.45, 0.05, 1.0); pore = step(0.9, 1.5, noise(93, 30, 256, 0.1, 0.06, 1.0)); dark = step(0.3, 1.2, noise(94, 1, 7, 1.3, 0.3, 1.0)); k = np.hypot((X - 0.31 + 0.5) % 1 - 0.5, ((Y - 0.62 + 0.5) % 1 - 0.5) * 2.2); knot = np.exp(-(k / 0.022) ** 2)
    c = 1 + ring * 0.07 + gr * 0.09 - pore * 0.16 - dark * 0.08 - knot * 0.5; c = np.stack([c, c * (1 - 0.02 * ring), c * (1 - 0.05 * ring - 0.05 * dark)], -1); s = scratch(95, 40, 0.07)
    return c * (1 + s * 0.12)[..., None], 0.46 + gr * 0.06 + pore * 0.2 + s * 0.1, gr * 0.00025 - pore * 0.0004 + ring * 0.00010, 1.2, 1 - s


def concrete():                           # poured against boards: seams, bolt holes, water marks
    big = noise(100, 1, 6, 1.5); sand = noise(101, 50, 256, 0.15); air_ = step(1.25, 1.5, noise(102, 14, 120, 0.4)); n = 5; f = Y * n - np.floor(Y * n); seam = np.exp(-(np.minimum(f, 1 - f) / 0.018) ** 2); lean = rand(np.floor(Y * n), 16) - 0.5; gr = noise(103, 4, 140, 0.6, 0.06, 1.0); run = step(0.2, 1.3, noise(104, 2, 70, 1.0, 5.0, 0.35)); white = step(0.7, 1.2, noise(105, 2, 30, 1.2, 2.5, 0.5))
    c = 1 + big * 0.07 + sand * 0.030 - air_ * 0.22 - seam * 0.10 + lean * 0.06 + gr * 0.030 - run * 0.09 + white * 0.07; bolt = np.zeros((N, N))
    for x, y in ((0.25, 0.3), (0.75, 0.3), (0.25, 0.9), (0.75, 0.9)): bolt = np.maximum(bolt, 1 - step(0.007, 0.0095, np.hypot(X - x, Y - y)))
    c = c * (1 - bolt * 0.45); return np.stack([c, c * 0.995, c * 0.98], -1), 0.90 - run * 0.10 + sand * 0.03, seam * 0.0016 + lean * 0.0012 + gr * 0.00045 + sand * 0.00022 - air_ * 0.0020 - bolt * 0.008, 2.4, np.ones((N, N))


def gravel():                             # between the sleepers: broken stone, oily
    out = np.ones((N, N, 3)) * 0.32; H = np.zeros((N, N)); r = np.random.default_rng(110)
    for n, k in ((260, 0.0), (420, 0.35), (700, 0.7)):
        a, b, i = cells(111 + n, n); e = step(0.0, 0.012, b - a); t = rand(i, 17 + n); up = rand(i, 18 + n); keep = up > k * 0.8; dome = np.clip(1 - a * np.sqrt(n) * 0.9, 0, 1) ** 0.5 * e; h = dome * (0.5 + up * 0.7) * (28 / np.sqrt(n)) * 0.010; top = (h > H) & keep; f = np.stack([0.78 + t * 0.62, 0.76 + t * 0.58, 0.74 + t * 0.52], -1) * (0.62 + 0.42 * dome)[..., None]; out = np.where(top[..., None], f, out); H = np.where(top, h, H)
    ao = np.clip(1 - np.clip(soft(H, 9) - H, 0, 1) * 60, 0.25, 1); out = out * ao[..., None] * (1 + noise(112, 60, 256, 0.2) * 0.06)[..., None]; return out / out.mean() * 0.98, 0.92 + 0 * H, H * 0.9, 0.9, ao


def moss():
    a, b, i = cells(120, 2200); a2, b2, j = cells(121, 340); t = rand(i, 19); t2 = rand(j, 20); tuft = np.clip(1 - a * 47 * 0.95, 0, 1); big = np.clip(1 - a2 * 18.4 * 0.95, 0, 1); H = tuft * 0.006 + big * 0.016 + noise(122, 60, 256, 0.1) * 0.0010; ao = np.clip(1 - np.clip(soft(H, 6) - H, 0, 1) * 120, 0.2, 1)
    c = np.stack([0.72 + t * 0.44 + t2 * 0.25, 0.80 + t * 0.32 + t2 * 0.16, 0.60 + t * 0.45], -1) * (0.45 + 0.65 * tuft + 0.18 * big)[..., None] * ao[..., None] * (1 + noise(123, 90, 256, 0.0) * 0.14)[..., None]; return c / c.mean((0, 1)), 0.95 + 0 * a, H, 0.7, ao


def earth():
    H = noise(130, 2, 120, 1.0) * 0.006; a, b, i = cells(131, 500); peb = np.clip(1 - a * 22 * 1.5, 0, 1) ** 0.5 * (rand(i, 21) > 0.72); root = (1 - step(0.004, 0.014, np.abs(noise(132, 2, 40, 1.4)))) * step(0.3, 0.8, noise(133, 1, 5, 1)); c = 1 + noise(134, 3, 200, 0.6) * 0.22; c = np.stack([c, c * 0.98, c * 0.95], -1); c = c * (1 - peb[..., None]) + np.array([1.5, 1.55, 1.62]) * (0.7 + 0.3 * peb[..., None]) * peb[..., None]; c = c * (1 + root * 0.35)[..., None]
    return c / c.mean(), 0.95 + 0 * H, H + peb * 0.006 + root * 0.003, 1.0, np.clip(1 + H * 60, 0.4, 1)


def cloth():                              # awnings, seats, carpet: a plain weave, sat on
    u = X * 128; v = Y * 128; w = np.where((np.floor(u) + np.floor(v)) % 2 < 1, np.sin(np.pi * (u % 1)), np.sin(np.pi * (v % 1))); fz = noise(140, 60, 256, 0.0); c = 0.86 + w * 0.20 + fz * 0.06 + noise(141, 1, 12, 1.3) * 0.05; pil = step(1.0, 1.3, noise(142, 20, 70, 0.4)); return np.stack([c, c, c], -1) * (1 + pil * 0.10)[..., None], 0.95 + 0 * w, w * 0.0009 + pil * 0.0012 + noise(143, 1, 6, 1.5) * 0.002, 0.42, np.ones((N, N))


def marble():                             # the mall: big polished squares, pale, veined
    d, i, u, v = grid(2, 2, 0.0006); g = step(-0.0004, 0.0006, d); r1 = rand(i, 22); f = noise(150, 1, 60, 1.5); w = np.abs(noise(151, 1, 40, 1.5) + f * 0.25); vein = np.exp(-(w / 0.035) ** 2) * step(-0.3, 0.7, noise(152, 1, 5, 1.2)); fine_ = np.exp(-(np.abs(noise(153, 3, 90, 1.2)) / 0.03) ** 2) * 0.4; s = scratch(154, 60, 0.14, 1.0); cloud = noise(155, 1, 14, 1.2); dull = step(0.0, 1.0, noise(156, 1, 8, 1.3))
    c = 1 + (r1 - 0.5) * 0.06 + cloud * 0.035; c = np.stack([c - vein * 0.16 - fine_ * 0.05, c - vein * 0.19 - fine_ * 0.07, c - vein * 0.20 - fine_ * 0.09], -1) * (g * 0.40 + 0.60)[..., None]; return c * (1 - s * 0.03)[..., None], np.where(g > 0.5, 0.10 + dull * 0.14 + s * 0.16, 0.8), step(-0.0004, 0.0018, d) * 0.0006 + noise(157, 1, 6, 1.4) * 0.00025, 1.6, 1 - s


def bumps():                              # the yellow line: rows of low domes
    n = 12; u = (X * n) % 1 - 0.5; v = (Y * n) % 1 - 0.5; q = np.hypot(u, v); top = 1 - step(0.20, 0.33, q); d, i, _, _ = grid(2, 2, 0.0014); g = step(-0.0006, 0.0010, d); worn = step(0.0, 0.9, noise(180, 2, 20, 1.2)); c = (1 + (rand(i, 23) - 0.5) * 0.07 + noise(181, 40, 256, 0.2) * 0.02 - (1 - top) * 0.05 * worn + top * worn * 0.05) * (0.55 + 0.45 * g); rub = top * step(0.45, 1.1, noise(182, 8, 60, 0.8))
    c = np.stack([c * (1 - rub * 0.12), c * (1 - rub * 0.10), c + rub * 0.10], -1); return c, 0.52 - top * 0.14 * worn, top * 0.0042 + step(-0.0008, 0.0030, d) * 0.0012, 0.8, np.ones((N, N))


def crack():                              # only the cracks: laid over plaster, stone, paving. Few, long, branching, and none of them quite straight
    from scipy import ndimage as n2
    wx, wy = noise(190, 2, 60, 1.25) * 9 + noise(191, 30, 200, 0.6) * 1.6, noise(192, 2, 60, 1.25) * 9 + noise(193, 30, 200, 0.6) * 1.6; a, b, i = cells(27, 25); e = b - a; j, k = np.meshgrid(np.arange(N), np.arange(N)); at = lambda q, o=1: n2.map_coordinates(q, [k + wy, j + wx], order=o, mode="wrap"); e = at(e); keep = step(0.15, 0.75, noise(194, 1, 5, 0.8)); w = 0.0016 + 0.0016 * step(-0.5, 1.0, noise(195, 2, 12, 0.8))
    a2, b2, _ = cells(28, 144); e2 = at(b2 - a2); near = step(0.10, 0.0, e) * keep * step(0.2, 0.8, noise(196, 3, 9, 0.8)); m = np.maximum((1 - step(w * 0.3, w * 1.6, e)) * keep, (1 - step(0.0004, 0.0024, e2)) * near * 0.8); halo = np.exp(-e / 0.010) * keep; return 1 - m * 0.72 - halo * 0.07, np.full((N, N), 0.8), -m * 0.0022 - halo * 0.0004, 3.0, np.ones((N, N))


def bark():
    H = np.abs(noise(160, 3, 60, 0.9, 3.2, 0.7)); c = 0.66 + H * 0.85 + noise(161, 30, 256, 0.3) * 0.10; lich = step(0.7, 1.1, noise(162, 4, 80, 0.9)); c = np.stack([c, c * 0.98, c * 0.95], -1) * (1 - lich[..., None] * 0.35) + np.array([1.15, 1.25, 1.05]) * lich[..., None] * 0.35; return c / c.mean(), 0.95 + 0 * H, H * 0.012, 0.8, np.clip(0.4 + H * 1.2, 0, 1)


def grass():                              # a mown lawn from above, for under the real blades and far off
    r = np.random.default_rng(170); im = np.ones((N, N, 3)) * np.array([0.42, 0.44, 0.26]) * (1 + noise(171, 6, 200, 0.4) * 0.3)[..., None]; from PIL import ImageDraw; big = Image.fromarray((np.clip(im, 0, 1) * 160).astype(np.uint8)).resize((N * 2, N * 2)); d = ImageDraw.Draw(big)
    for q in range(26000):
        x, y = r.random(2) * N * 2; t = r.normal(-1.57, 0.8); l = r.uniform(10, 34); k = 0.45 + 0.75 * q / 26000 * r.uniform(0.6, 1.2); g = r.random(); col = tuple(int(np.clip(v * k * 160, 0, 255)) for v in (0.74 + g * 0.34, 1.0 + g * 0.12, 0.42 + g * 0.16))
        for ox in ((0,) if 40 < x < N * 2 - 40 else (-1, 0, 1)):
            for oy in ((0,) if 40 < y < N * 2 - 40 else (-1, 0, 1)): d.line([(x + ox * N * 2, y + oy * N * 2), (x + ox * N * 2 + np.cos(t) * l, y + oy * N * 2 + np.sin(t) * l)], fill=col, width=2)
    a = np.asarray(big).astype(float).reshape(N, 2, N, 2, 3).mean((1, 3)); a = a / a.mean((0, 1)); h = a.mean(-1); return a, 0.85 + 0 * h, soft(h, 0.8) * 0.010, 1.3, np.clip(h * 0.8 + 0.1, 0.2, 1)


# kind -> which. The kinds as they are in scripts/blocks.gd: PLAIN TILE SLAB PLANK BRICK LEAF GRASS ROAD SHINGLE LIT GLASS METAL TOWN BOARD CONCRETE GRAVEL MOSS EARTH CLOTH MARBLE BARK BUMPS CRACK
ALL = [plaster, tile, slab, plank, brick, leaf, grass, road, shingle, None, None, metal, None, board, concrete, gravel, moss, earth, cloth, marble, bark, bumps, crack]


def made(f):
    c, rough, h, across, ink = f(); c = np.broadcast_to(c if c.ndim == 3 else c[..., None], (N, N, 3)); px = across / N
    sx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / (2 * px); sy = (np.roll(h, 1, 0) - np.roll(h, -1, 0)) / (2 * px)          # (y up: rows go down the picture)
    low = np.clip(soft(h, 5) - h, 0, None) / px; ao = np.clip(1 - low * 0.55, 0.15, 1)
    a = np.concatenate([np.clip(c * 0.5, 0, 1), np.clip(rough, 0.04, 1)[..., None]], -1); b = np.stack([np.clip(0.5 - sx * 0.8, 0, 1), np.clip(0.5 - sy * 0.8, 0, 1), ao, np.clip(ink, 0, 1)], -1); return a, b


if __name__ == "__main__":
    from multiprocessing import Pool
    want = [f for f in ALL if f and (len(sys.argv) < 2 or f.__name__ in sys.argv[1:])]
    with Pool(4) as p: done = dict(zip([f.__name__ for f in want], p.map(made, want)))
    if len(sys.argv) > 1:                 # lit from one side, twice over, to look at
        for n, (a, b) in done.items():
            g = (b[..., :2] - 0.5) / 0.8; l = np.clip(1.0 + g[..., 0] * 0.9 + g[..., 1] * 0.7, 0.2, 2.2) * (0.35 + 0.65 * b[..., 2]); v = np.clip(a[..., :3] * 2 * 0.55 * l[..., None], 0, 1); v = np.tile(v, (2, 2, 1)); Image.fromarray((v * 255).astype(np.uint8)).save("%s/look_%s.png" % (os.environ.get("TO", "."), n))
        sys.exit()
    rows = -(-len(ALL) // ACROSS); A = np.full((rows * N, ACROSS * N, 4), 0.5); B = np.full((rows * N, ACROSS * N, 4), 0.5); B[..., 2:] = 1
    for k, f in enumerate(ALL):
        if f: j, i = divmod(k, ACROSS); a, b = done[f.__name__]; A[j * N:(j + 1) * N, i * N:(i + 1) * N] = a; B[j * N:(j + 1) * N, i * N:(i + 1) * N] = b
    A[..., 3] = np.round(A[..., 3] * 31) / 31; B[..., 3] = np.round(B[..., 3] * 31) / 31          # (kept exactly by the format, noise and all: 32 steps are plenty)
    for n, q in (("stuff", A), ("stuff_relief", B)): Image.fromarray((q * 255 + 0.5).astype(np.uint8), "RGBA").save("%s/%s.png" % (OUT, n), optimize=False); print(n, q.shape, os.path.getsize("%s/%s.png" % (OUT, n)) // 1024, "KB")
