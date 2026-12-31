"""What light and sand look like under water, as squares that repeat (stop 9).
    places/caustic.png    red: the net of light on the bottom, made the way the sea makes it: light bent through a rippled surface and counted where it
                          lands; green: the same from further up, soft and wide, for shafts of sun; blue: the waves it came through (their height)
    places/sand.png       red, green: which way it slopes; blue: how light; alpha: how much is shell and grit, not sand
    places/rock.png       red, green: which way it slopes; blue: how light, with its pits dark; alpha: which crust grows there
    python tools/bake/seabed.py [look <picture>]"""
from stuff import *


def light(seed, lo, hi, bend, spread, tilt=1.6, many=40):
    """Where the light lands: a wave's slope pushes it sideways, `bend` metres' worth."""
    h = noise(seed, lo, hi, tilt); gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * N / 2; gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * N / 2; at = lambda g, y, x: nd.map_coordinates(g, [y, x], order=1, mode="grid-wrap")
    r = np.random.default_rng(seed); y, x = np.mgrid[0:N, 0:N]; out = np.zeros(N * N)
    for _ in range(many):
        x0, y0 = x + r.random((N, N)), y + r.random((N, N)); u = (x0 + at(gx, y0, x0) * bend * N) % N; v = (y0 + at(gy, y0, x0) * bend * N) % N; i, j = np.floor(u).astype(int), np.floor(v).astype(int); fu, fv = u - i, v - j
        for a, b, w in ((0, 0, (1 - fu) * (1 - fv)), (1, 0, fu * (1 - fv)), (0, 1, (1 - fu) * fv), (1, 1, fu * fv)): out += np.bincount((((j + b) % N) * N + (i + a) % N).ravel(), w.ravel(), N * N)
    return soft(out.reshape(N, N) / many, spread)


def slopes(h, across, much):
    px = across / N; return [np.clip(0.5 + much * (np.roll(h, 1, a) - np.roll(h, -1, a)) / (2 * px), 0, 1) for a in (1, 0)]


def caustic():
    a = light(5, 2, 10, 0.00165, 0.55, 1.5); b = light(9, 2, 7, 0.00100, 4.0, 1.2); h = noise(5, 2, 10, 1.5); print("net %.2f..%.2f, wide %.2f..%.2f" % (*np.percentile(a, (2, 99.5)), *np.percentile(b, (2, 99.5))))
    return np.stack([np.clip((a - 0.30) / 4.2, 0, 1) ** 0.75, np.clip((b - 0.45) / 1.7, 0, 1), np.clip(0.5 + h * 0.45, 0, 1)], -1)


def sand():                                # 4 m across: ripples the waves have left, broken and joining, and bits of shell
    w = noise(31, 1, 6, 1.6) * 0.055 + noise(32, 4, 14, 1.2) * 0.012; f = (Y * 14 + w * 14); f += 0.16 * np.sin(f * 2 * np.pi); s = f % 1; ridge = np.where(s < 0.66, s / 0.66, (1 - s) / 0.34); ridge = soft(step(0, 1, ridge), 1.6); fade = 0.30 + 0.70 * step(-0.55, 0.35, noise(33, 1, 5, 1.4))
    H = ridge * fade * 0.020 + noise(34, 2, 24, 1.3) * 0.008 + noise(35, 90, 256, 0.1) * 0.0011; a, b, i = cells(36, 1500); t = rand(i, 37); keep = (t > 0.80) * (1.25 - fade); bit = np.clip(1 - a * 39 * (1.2 + 1.8 * rand(i, 38)), 0, 1) ** 0.5 * keep; H = H + bit * 0.010
    low = np.clip(soft(H, 7) - H, 0, None); c = 0.60 + (ridge - 0.5) * fade * 0.10 - low * 11 + noise(39, 100, 256, 0.0) * 0.045 + noise(40, 2, 9, 1.2) * 0.035 + bit * (rand(i, 41) - 0.35) * 0.42; sx, sy = slopes(H, 4.0, 1.1); return np.stack([sx, sy, np.clip(c, 0, 1), np.clip(bit * 1.4, 0, 1)], -1)


def rock():                                # 3 m across: old reef, bored and crusted over
    a, b, i = cells(51, 60); a2, b2, j = cells(52, 420); lump = np.clip(1 - a * 7.7 * 0.92, 0, 1) ** 0.6; knob = np.clip(1 - a2 * 20.5 * 0.95, 0, 1) ** 0.7; n = noise(53, 3, 60, 1.1); pits = step(0.35, 0.95, noise(54, 24, 90, 0.5)); H = lump * 0.075 + knob * 0.030 + n * 0.022 - pits * 0.030 + noise(55, 100, 256, 0.1) * 0.003
    low = np.clip(soft(H, 9) - H, 0, None); c = 0.60 + (H - H.mean()) * 1.9 - low * 11 - pits * 0.16 + noise(56, 90, 256, 0.0) * 0.06; crust = 0.5 + 0.5 * np.clip(noise(57, 2, 16, 1.0) * 1.5 + (rand(j, 58) - 0.5) * 0.5, -1, 1); sx, sy = slopes(H, 3.0, 0.62); return np.stack([sx, sy, np.clip(c, 0, 1), crust], -1)


if __name__ == "__main__":
    look = sys.argv[2] if "look" in sys.argv else None; show = []
    for f in (caustic, sand, rock):
        q = f(); im = Image.fromarray((np.clip(q, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA" if q.shape[-1] == 4 else "RGB")
        if look: g = (0.5 - q[..., :2]) * 2; v = (np.clip(q[..., 2] * (0.9 + g[..., 0] * 0.5 + g[..., 1] * 0.5), 0, 1) if f != caustic else q[..., 0]); show += [np.tile(v, (2, 2))] + ([np.tile(q[..., 1], (2, 2))] if f == caustic else [])
        else: p = "%s/%s.png" % (OUT, f.__name__); im.save(p, optimize=True); print(f.__name__, os.path.getsize(p) // 1024, "KB")
    if look: Image.fromarray((np.concatenate([np.concatenate(show[:2], 1), np.concatenate(show[2:], 1)], 0) * 255).astype(np.uint8)).resize((1400, 1400), Image.LANCZOS).save(look)
