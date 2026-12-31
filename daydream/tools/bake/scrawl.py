"""Writing on the walls of stop 13: black paint and a wide brush, by somebody in a hurry.  scrawl.py -> places/scrawl.png, scrawl2.png
Top quarter: an eye (red: its lines; green: the middle of it; blue: the same one shut), a hand, a spiral. Under that sixteen lines of words, two across."""
import numpy as np, cv2, os
from PIL import Image
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../places"); N = 2048; UP = 2
rng = np.random.default_rng(37)


def stroke(a, pts, w, dry=0.35, drips=0.0):
    """One pull of the brush: it wobbles, thins out, runs dry; sometimes it runs down."""
    p = np.asarray(pts, float); d = np.r_[0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))]; n = max(int(d[-1] / 1.5), 2); t = np.linspace(0, d[-1], n); q = np.stack([np.interp(t, d, p[:, k]) for k in (0, 1)], 1)
    j = np.stack([np.interp(t, np.arange(0, d[-1] + 90, 45), rng.normal(0, 1, len(np.arange(0, d[-1] + 90, 45)))) for _ in (0, 1)], 1); q += j * w * 0.16; f = t / max(d[-1], 1); load = rng.uniform(0.85, 1.1)
    for i in range(n):
        r = w * 0.5 * load * (0.72 + 0.28 * np.sin(np.pi * min(f[i] * 6, 1) * 0.5) + 0.12 * np.sin(t[i] * 0.03 + load * 9)); cv2.circle(a, (int(q[i, 0] * 16), int(q[i, 1] * 16)), max(int(r * 16), 8), 1.0, -1, cv2.LINE_AA, 4)
    if rng.random() < drips:
        k = rng.integers(n); x, y = q[k]; l = rng.uniform(30, 150) * w / 14; m = 24
        for i in range(m): cv2.circle(a, (int((x + np.sin(i * 0.4) * 0.8) * 16), int((y + l * i / m) * 16)), int(max(w * 0.17 * (1 - 0.5 * i / m), 1.2) * 16), 1.0, -1, cv2.LINE_AA, 4)
        cv2.circle(a, (int(x * 16), int((y + l) * 16)), int(w * 0.20 * 16), 1.0, -1, cv2.LINE_AA, 4)


def rough(a):
    """Bristles, and the paint not reaching into every joint."""
    h, w = a.shape; g = cv2.GaussianBlur(rng.random((h, w)).astype(np.float32), (0, 0), 1.6); g = (g - g.mean()) / g.std(); s = cv2.GaussianBlur(rng.random((h, w)).astype(np.float32), (0, 0), 22); s = (s - s.mean()) / s.std(); edge = cv2.GaussianBlur(a.astype(np.float32), (0, 0), 2.4)
    return np.clip((edge - 0.42 + 0.06 * g) * 5.0, 0, 1) * np.clip(0.94 + 0.10 * s + 0.05 * g, 0.5, 1)


def words(s, w, h):
    """In the simplest letters there are, shaken."""
    a = np.zeros((h, w), np.float32); font = cv2.FONT_HERSHEY_SIMPLEX; size = h * 0.52; big = min(size / 21.0, w * 0.92 / max(cv2.getTextSize(s, font, 1.0, 1)[0][0], 1)); x = w * 0.04; y0 = h * 0.66; th = 13 * UP / 2 * min(1, big / 4 + 0.35)
    for c in s:
        cw = cv2.getTextSize(c, font, big, 1)[0][0]
        if c != " ":
            m = np.zeros((h, int(cw * 1.6) + 60), np.uint8); cv2.putText(m, c, (30, int(y0)), font, big, 255, 2, cv2.LINE_8); from skimage.morphology import skeletonize; k = skeletonize(m > 0).astype(np.uint8); cs, _ = cv2.findContours(k, cv2.RETR_LIST, cv2.CHAIN_APPROX_NONE); turn = rng.normal(0, 0.07); up = rng.normal(0, h * 0.03); gr = rng.uniform(0.90, 1.14); ctr = np.array([30 + cw / 2, y0 - size * 0.4])
            for q in cs:
                q = q[:, 0].astype(float); q = (q - ctr) * gr; q = np.stack([q[:, 0] * np.cos(turn) - q[:, 1] * np.sin(turn), q[:, 0] * np.sin(turn) + q[:, 1] * np.cos(turn)], 1) + ctr + [x - 30, up]; q = np.concatenate([q[:: max(len(q) // 52, 1)], q[-1:]]); stroke(a, q, th, drips=0.13)
        x += cw * rng.uniform(0.92, 1.05)
    return a


def eye(w, h):
    X = lambda u, v: (w * (0.5 + u), h * (0.5 + v)); a, b, c = (np.zeros((h, w), np.float32) for _ in range(3)); t = np.linspace(-1, 1, 40); W = 19 * UP / 2
    up = [X(0.33 * k, -0.235 * (1 - abs(k) ** 2.2)) for k in t]; lo = [X(0.33 * k, 0.185 * (1 - abs(k) ** 2.0)) for k in t]
    for o in (0, 0.016): stroke(a, [(x + rng.normal(0, 1.5), y - o * h) for x, y in up], W * (1.25 - o * 20)); stroke(a, [(x, y + o * h) for x, y in lo], W * 0.8)
    for k in np.linspace(-0.94, 0.94, 15): u, v = 0.33 * k, -0.235 * (1 - abs(k) ** 2.2); l = rng.uniform(0.13, 0.22); stroke(a, [X(u, v), X(u + k * 0.05, v - l * 0.6), X(u + k * 0.085 + rng.normal(0, 0.006), v - l)], W * 0.62, drips=0.05)
    for k in np.linspace(-0.85, 0.85, 11): u, v = 0.33 * k, 0.185 * (1 - abs(k) ** 2.0); l = rng.uniform(0.09, 0.17); stroke(a, [X(u, v), X(u + k * 0.045, v + l * 0.6), X(u + k * 0.07, v + l)], W * 0.5, drips=0.22)
    r = h * 0.150; q = np.linspace(0, 2 * np.pi * 2.1, 90); stroke(b, [(w * 0.5 + np.cos(k) * r * (1 + 0.03 * np.sin(k * 3)), h * 0.485 + np.sin(k) * r) for k in q], W * 0.55); cv2.circle(b, (int(w * 0.5), int(h * 0.485)), int(r * 0.60), 1.0, -1, cv2.LINE_AA); cv2.circle(b, (int(w * 0.5 + r * 0.24), int(h * 0.485 - r * 0.26)), int(r * 0.17), 0.0, -1, cv2.LINE_AA)
    for k in np.arange(0, 6.28, 0.42): stroke(b, [(w * 0.5 + np.cos(k) * r * 0.64, h * 0.485 + np.sin(k) * r * 0.64), (w * 0.5 + np.cos(k) * r * 0.93, h * 0.485 + np.sin(k) * r * 0.93)], W * 0.22)
    sh = [X(0.33 * k, 0.12 * (1 - abs(k) ** 2.0)) for k in t]; stroke(c, sh, W * 1.2); stroke(c, [(x, y + 5) for x, y in sh], W * 0.8)
    for k in np.linspace(-0.9, 0.9, 13): u, v = 0.33 * k, 0.12 * (1 - abs(k) ** 2.0); l = rng.uniform(0.14, 0.23); stroke(c, [X(u, v), X(u + k * 0.04, v + l * 0.6), X(u + k * 0.06, v + l)], W * 0.6, drips=0.12)
    return np.stack([rough(a), rough(b), rough(c)], -1)


def hand(w):
    """Pressed on glass, and dragged a little."""
    a = np.zeros((w, w), np.float32); c = lambda x, y: (int(w * x), int(w * y)); cv2.ellipse(a, c(0.50, 0.66), (int(w * 0.135), int(w * 0.15)), 8, 0, 360, 0.75, -1, cv2.LINE_AA); cv2.ellipse(a, c(0.52, 0.68), (int(w * 0.06), int(w * 0.08)), 8, 0, 360, 0.25, -1, cv2.LINE_AA)
    for x0, y0, x1, y1, r in ((0.385, 0.52, 0.30, 0.24, 0.036), (0.46, 0.49, 0.43, 0.14, 0.038), (0.545, 0.49, 0.56, 0.12, 0.038), (0.625, 0.53, 0.68, 0.19, 0.034), (0.365, 0.68, 0.19, 0.52, 0.040)):
        for k in range(3): p, q = (k * 0.34, k * 0.34 + 0.25); cv2.line(a, c(x0 + (x1 - x0) * p, y0 + (y1 - y0) * p), c(x0 + (x1 - x0) * q, y0 + (y1 - y0) * q), 0.9, int(w * r * 1.7), cv2.LINE_AA)
    g = cv2.GaussianBlur(rng.random((w, w)).astype(np.float32), (0, 0), 3); g = (g - g.min()) / (g.max() - g.min()); drag = np.zeros_like(a); n = int(w * 0.16)
    for k in range(n): drag[k:] = np.maximum(drag[k:], a[: w - k] * 0.34 * (1 - k / n) ** 2)
    lines = 0.75 + 0.25 * np.sin(np.hypot(*np.meshgrid(np.arange(w) - w * 0.5, np.arange(w) - w * 0.9)) * 0.42); return cv2.GaussianBlur(np.maximum(a * (0.35 + 0.8 * g) * lines, drag), (0, 0), 1.2)


def spiral(w): a = np.zeros((w, w), np.float32); q = np.linspace(0, 2 * np.pi * 6, 420); stroke(a, [(w * 0.5 + np.cos(k) * w * 0.40 * k / q[-1], w * 0.5 + np.sin(k) * w * 0.40 * k / q[-1]) for k in q], 17); return rough(a)


def shapes(w, h, kind):
    a = np.zeros((h, w), np.float32); W = 13 * UP / 2
    if kind == "sums":
        for k in range(9):
            x, y = w * (0.07 + k * 0.105), h * rng.uniform(0.35, 0.65); n = [3, 4, 5, 3, 6, 4, 3, 5, 4][k]; r = h * rng.uniform(0.22, 0.34); o = rng.random() * 6
            for q in range(2): stroke(a, [(x + np.cos(o + 6.2832 * i / n) * r * (1 - q * 0.4), y + np.sin(o + 6.2832 * i / n) * r * (1 - q * 0.4)) for i in range(n + 1)], W * 0.7)
            if k < 8: stroke(a, [(x + r, y), (x + w * 0.105 - r, y + rng.normal(0, 9))], W * 0.5)
    elif kind == "count":
        for k in range(9):
            x = w * (0.05 + k * 0.105)
            for i in range(4): stroke(a, [(x + i * w * 0.017, h * rng.uniform(0.18, 0.26)), (x + i * w * 0.017 + rng.normal(0, 4), h * rng.uniform(0.74, 0.84))], W * 0.75, drips=0.1)
            stroke(a, [(x - w * 0.012, h * 0.68), (x + w * 0.064, h * 0.32)], W * 0.75)
    else:
        for k in range(7): x = w * (0.08 + k * 0.14); q = [(x + np.cos(1.571 + i * 2.513) * h * 0.34, h * 0.5 + np.sin(1.571 + i * 2.513) * h * 0.34) for i in range(6)]; stroke(a, q, W * 0.7) if k % 2 else [stroke(a, [(x + np.cos(t) * h * 0.1, h * 0.5 + np.sin(t) * h * 0.1), (x + np.cos(t) * h * 0.38, h * 0.5 + np.sin(t) * h * 0.38)], W * 0.6) for t in np.arange(0, 3.14 * 2, 0.7)]
    return a


SAY = ["count your fingers", "read it twice", "0:37", "am I dreaming", "it is not getting lower", "follow the open ones", "don't let it see you look", "one seat is empty", "wake up wake up wake up", "it is not a statue", "3 chains", "there was a door here", "sums", "it was facing the wall", "count", "stars"]
LATER = {0: "count them again", 1: "that's not what it said", 2: "0:38", 3: "you were", 4: "you are", 6: "it saw", 7: "sit down"}
A = np.zeros((N, N, 3), np.float32); half, q = N // 2, N // 4; A[:q, :half] = eye(half, q); A[:q, half:half + q, 0] = hand(q); A[:q, half + q:, 0] = spiral(q); B = np.zeros((N, N), np.float32); h = int(N * 0.09375)
for i, s in enumerate(SAY):
    y = q + h * (i // 2); x = half * (i % 2); one = rough(shapes(half, h, s) if s in ("sums", "count", "stars") else words(s, half, h)); A[y:y + h, x:x + half, 0] = one; B[y:y + h, x:x + half] = rough(words(LATER[i], half, h)) if i in LATER else one
A[..., 1:][q:] = 0
Image.fromarray((np.clip(A, 0, 1) * 255).astype(np.uint8)).save(OUT + "/scrawl.png", optimize=True); Image.fromarray((np.clip(B, 0, 1) * 255).astype(np.uint8)).save(OUT + "/scrawl2.png", optimize=True)
