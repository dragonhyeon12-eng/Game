"""What's printed on things: the news, a map of the line, labels, the backs of books. Drawn once each, for the `print_` material (tools/bake/model.py)."""
import hashlib, inspect, math, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__)); KEEP = os.environ.get("PRINTS", "/tmp/solas_prints")
F = "/usr/share/fonts/"; FONTS = dict(sans=F + "opentype/inter/Inter-Medium.otf", bold=F + "opentype/inter/Inter-Bold.otf", black=F + "opentype/inter/InterDisplay-Black.otf", serif=F + "truetype/crosextra/Caladea-Regular.ttf", sbold=F + "truetype/crosextra/Caladea-Bold.ttf", ital=F + "truetype/crosextra/Caladea-Italic.ttf", mono=F + "truetype/dejavu/DejaVuSansMono.ttf")
WORDS = "the light was on when we came home and nobody had left it so we sat down by the window to wait for the rain to stop it did in the end about five in the afternoon and somebody said look the sea is up to the garden wall again let us go and see if the boat still floats we took the kettle and the long way round past the tiles past the hill where the kite is".split()


def art(name, *a):
    """-> the picture's path"""
    os.makedirs(KEEP, exist_ok=True); f = globals()[name]; k = hashlib.md5((inspect.getsource(f) + repr(a)).encode()).hexdigest()[:10]; p = "%s/%s_%s.png" % (KEEP, name, k)
    if not os.path.exists(p): t = "%s.%d.png" % (p, os.getpid()); f(*a).convert("RGB").save(t); os.replace(t, p)
    return p


def font(w, size): return ImageFont.truetype(FONTS[w], int(size))
def c8(c): return tuple(int(round(max(0, min(1, v)) * 255)) for v in c)
def text(d, p, s, w, size, col, anchor="la"): d.text(p, s, font=font(w, size), fill=c8(col), anchor=anchor)


def column(d, x, y, w, h, size, col, seed, wd="serif"):
    r = np.random.default_rng(seed); f = font(wd, size); i = int(r.integers(0, 60)); yy = y
    while yy + size < y + h:
        line = ""
        while f.getlength(line + " " + WORDS[i % len(WORDS)]) < w: line = (line + " " + WORDS[i % len(WORDS)]).strip(); i += 1
        if r.random() < 0.13: line = line[:int(len(line) * r.uniform(0.3, 0.8))]
        d.text((x, yy), line, font=f, fill=c8(col)); yy += size * 1.22


def newspaper():
    im = Image.new("RGB", (900, 640), c8((0.90, 0.88, 0.82))); d = ImageDraw.Draw(im); k = (0.13, 0.12, 0.13)
    text(d, (450, 14), "THE EVENING STANDSTILL", "sbold", 58, k, "ma"); d.line((24, 84, 876, 84), fill=c8(k), width=3); text(d, (28, 90), "0:37", "serif", 17, k); text(d, (872, 90), "still today", "ital", 17, k, "ra"); d.line((24, 114, 876, 114), fill=c8(k), width=1)
    text(d, (30, 124), "Station found", "sbold", 60, k); text(d, (30, 184), "empty again", "sbold", 60, k); column(d, 30, 258, 262, 360, 13, k, 1); column(d, 310, 440, 262, 180, 13, k, 2); column(d, 592, 124, 280, 330, 13, k, 3)
    for y in range(180): d.line((310, 256 + y, 572, 256 + y), fill=c8((0.62 - y / 700,) * 3))
    d.rectangle((310, 380, 572, 436), fill=c8((0.34, 0.34, 0.34))); d.polygon([(420, 380), (430, 300), (452, 300), (462, 380)], fill=c8((0.24, 0.24, 0.24))); d.ellipse((505, 270, 535, 300), fill=c8((0.86, 0.86, 0.84)))
    d.rectangle((592, 470, 872, 616), outline=c8(k), width=3); text(d, (732, 486), "UMBRELLAS", "black", 36, k, "ma"); text(d, (732, 532), "found daily", "ital", 26, k, "ma"); text(d, (732, 572), "ask at any yellow door", "serif", 18, k, "ma"); return im


STOPS = ["The House on the Hill", "The Wires", "The White Baths", "The Terrace", "The Long Pool", "The Arches", "The Room Above", "", "", "", "", "0:37"]          # (the rest aren't on the map)


def line_map():
    im = Image.new("RGB", (1480, 520), c8((0.96, 0.955, 0.93))); d = ImageDraw.Draw(im); k = (0.20, 0.20, 0.23); d.rectangle((0, 0, 1480, 88), fill=c8((0.95, 0.76, 0.30))); text(d, (44, 26), "SOLAS LINE", "black", 40, k); text(d, (1436, 34), "every stop, in order", "sans", 26, k, "ra")
    P = [(80 + i * 120, 262 + int(52 * math.sin(i * 0.9 + 0.4))) for i in range(12)]; q = []
    for a, b in zip(P, P[1:]): q += [(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * (t * t * (3 - 2 * t))) for t in np.linspace(0, 1, 16)]
    d.line(q, fill=c8((0.38, 0.62, 0.65)), width=20, joint="curve")
    for i, (x, y) in enumerate(P):
        n = 19 if i < 11 else 26; d.ellipse((x - n, y - n, x + n, y + n), fill=c8(k)); d.ellipse((x - n + 6, y - n + 6, x + n - 6, y + n - 6), fill=c8((0.99, 0.99, 0.97) if i < 7 else (0.80, 0.80, 0.78) if i < 11 else (0.95, 0.76, 0.30)))
        up = i % 2; text(d, (x, y + (-62 if up else 34)), STOPS[i], "bold", 19, k, "ma"); text(d, (x, y + (-84 if up else 58)), str(i + 1) if i < 7 or i == 11 else "?", "sans", 17, (0.52, 0.52, 0.54), "ma")
    for i in range(5): d.rounded_rectangle((40 + i * 290, 430, 40 + i * 290 + 250, 490), 10, fill=c8((0.90, 0.89, 0.85)))
    for i, s in enumerate(["Mind the grass", "Doors are yellow", "Sit when tired", "Do not hurry", "Trains wait for you"]): text(d, (165 + i * 290, 447), s, "sans", 21, k, "ma")
    return im


def label(lines, back, front, w=400, h=260, heads="black"):
    im = Image.new("RGB", (w, h), c8(back)); d = ImageDraw.Draw(im); y = h * 0.10; d.rounded_rectangle((6, 6, w - 7, h - 7), 12, outline=c8(front), width=4)
    for i, s in enumerate(lines):
        size = h * (0.30 if i == 0 else 0.12); f = heads if i == 0 else "sans"
        while font(f, size).getlength(s) > w * 0.86: size *= 0.94
        text(d, (w / 2, y), s, f, size, front, "ma"); y += size * 1.35
    return im


def stickers():
    """What's been stuck on a suitcase: six of them, in a row of two by three."""
    im = Image.new("RGB", (768, 512), c8((0.9, 0.88, 0.80))); d = ImageDraw.Draw(im); C = [((0.24, 0.48, 0.56), (0.97, 0.94, 0.86)), ((0.90, 0.72, 0.32), (0.30, 0.22, 0.18)), ((0.72, 0.30, 0.26), (0.98, 0.93, 0.84)), ((0.94, 0.92, 0.86), (0.28, 0.40, 0.34)), ((0.40, 0.56, 0.36), (0.97, 0.95, 0.86)), ((0.26, 0.28, 0.40), (0.96, 0.84, 0.52))]
    T = [("BATHS", "warm all year"), ("GRAND", "HOTEL"), ("KITE", "HILL"), ("still pool", "no diving"), ("GREEN", "LINE"), ("0:37", "ALWAYS")]
    for i, ((b, f), (s, t)) in enumerate(zip(C, T)):
        x, y = i % 3 * 256, i // 3 * 256; d.rectangle((x, y, x + 255, y + 255), fill=c8(b)); d.rounded_rectangle((x + 12, y + 12, x + 243, y + 243), 20, outline=c8(f), width=6)
        if i % 2: d.pieslice((x + 78, y + 40, x + 178, y + 140), 180, 360, fill=c8(f)); d.line((x + 40, y + 96, x + 216, y + 96), fill=c8(f), width=5)
        else: d.polygon([(x + 50, y + 118), (x + 104, y + 46), (x + 140, y + 92), (x + 164, y + 64), (x + 206, y + 118)], fill=c8(f))
        text(d, (x + 128, y + 136), s, "black" if i != 3 else "ital", 46, f, "ma"); text(d, (x + 128, y + 194), t, "bold", 24, f, "ma")
    return im


def drinks():
    """What's on the front of a machine."""
    im = Image.new("RGB", (512, 256), c8((0.97, 0.97, 0.95))); d = ImageDraw.Draw(im); d.rectangle((0, 0, 512, 256), fill=c8((0.96, 0.95, 0.91)))
    for i in range(7): d.arc((-200 + i * 40, 120 + i * 10, 760 - i * 40, 420), 180, 360, fill=c8((0.92 - i * 0.02, 0.80 - i * 0.05, 0.50 + i * 0.03)), width=16)
    text(d, (256, 26), "COLD  &  STILL", "black", 58, (0.20, 0.24, 0.30), "ma"); text(d, (256, 100), "press for rain, tea, or the sea", "ital", 27, (0.32, 0.34, 0.38), "ma"); return im


def spines(n, seed):
    """A shelf of books, from behind: n across."""
    r = np.random.default_rng(seed); W = 64 * n; im = Image.new("RGB", (W, 384)); d = ImageDraw.Draw(im); P = [(0.46, 0.20, 0.18), (0.20, 0.30, 0.38), (0.24, 0.36, 0.28), (0.72, 0.62, 0.44), (0.52, 0.42, 0.30), (0.30, 0.24, 0.30), (0.78, 0.72, 0.62), (0.62, 0.40, 0.24), (0.36, 0.44, 0.48)]; T = ["Tides", "A Slow Train", "Tiles", "Windows", "The Kettle", "On Moss", "Kites", "Nobody Home", "Small Boats", "The Long Way", "Rain, vol. II", "Lamps", "Stairs", "Sundays", "Red String", "Still Water", "Doors"]
    for i in range(n):
        c = np.array(P[int(r.integers(len(P)))]) * r.uniform(0.85, 1.15); x = i * 64; d.rectangle((x, 0, x + 63, 383), fill=c8(c)); g = (0.88, 0.76, 0.46) if c.mean() < 0.5 else (0.24, 0.18, 0.15)
        for y in ([30, 40, 330, 342] if r.random() < 0.6 else [70, 290]): d.line((x + 2, y, x + 61, y), fill=c8(g), width=3)
        t = Image.new("L", (260, 60), 0); f = font(["sbold", "ital", "serif", "bold"][int(r.integers(4))], 34); ImageDraw.Draw(t).text((130, 28), T[int(r.integers(len(T)))], font=f, fill=255, anchor="mm"); t = t.rotate(-90, expand=True); im.paste(c8(g), (x + 2, 62), t)
        if r.random() < 0.4: d.rectangle((x + 18, 346, x + 46, 370), fill=c8((0.90, 0.88, 0.80)))
    return im


def dial():
    im = Image.new("RGB", (1024, 1024), c8((0.955, 0.95, 0.92))); d = ImageDraw.Draw(im); k = (0.10, 0.10, 0.12)
    for i in range(60):
        a = i / 60 * math.tau; o, n, w = (468, 440, 5) if i % 5 else (468, 400, 15); d.line((512 + math.sin(a) * o, 512 - math.cos(a) * o, 512 + math.sin(a) * n, 512 - math.cos(a) * n), fill=c8(k), width=w)
    for i in range(12): a = (i + 1) / 12 * math.tau; text(d, (512 + math.sin(a) * 334, 512 - math.cos(a) * 334), str(i + 1), "bold", 96, k, "mm")
    text(d, (512, 668), "SOLAS", "bold", 34, k, "mm"); text(d, (512, 706), "right twice", "ital", 28, (0.4, 0.4, 0.42), "mm"); return im


def can(i):
    C = [((0.80, 0.34, 0.26), (0.98, 0.95, 0.88), "SUNDAY"), ((0.94, 0.76, 0.34), (0.32, 0.22, 0.16), "RAIN"), ((0.36, 0.60, 0.56), (0.97, 0.96, 0.90), "SEA"), ((0.52, 0.44, 0.62), (0.97, 0.92, 0.80), "DUSK")]; b, f, s = C[i]
    im = Image.new("RGB", (512, 300), c8(b)); d = ImageDraw.Draw(im); d.rectangle((0, 24, 512, 34), fill=c8(f)); d.rectangle((0, 268, 512, 274), fill=c8(f))
    for x in (0, 256): text(d, (x + 128, 150), s, "black", 62 if len(s) < 5 else 46, f, "mm"); d.arc((x + 48, 176, x + 208, 262), 200, 340, fill=c8(f), width=7)
    return im


def seaside(i):
    """Something somebody painted on a holiday. 0 sea, 1 hill, 2 pears."""
    r = np.random.default_rng(50 + i); w, h = [(640, 440), (440, 640), (480, 480)][i]; im = Image.new("RGB", (w, h)); d = ImageDraw.Draw(im)
    def band(y0, y1, a, b, n, long, rough):
        for _ in range(n): k = r.random(); y = y0 + (y1 - y0) * k; c = np.array(a) * (1 - k) + np.array(b) * k + r.normal(0, 0.022, 3); x = r.uniform(-40, w); l = r.uniform(0.3, 1.0) * long; d.line((x, y, x + l, y + r.normal(0, rough)), fill=c8(c), width=int(r.integers(5, 13)))
    if i == 0:
        d.rectangle((0, 0, w, h), fill=c8((0.72, 0.82, 0.88))); band(0, 210, (0.52, 0.70, 0.84), (0.93, 0.89, 0.80), 900, 90, 5); band(205, 340, (0.22, 0.44, 0.56), (0.48, 0.70, 0.72), 700, 80, 2); band(335, 440, (0.86, 0.80, 0.64), (0.76, 0.64, 0.46), 500, 90, 4); d.ellipse((430, 70, 486, 126), fill=c8((0.99, 0.95, 0.80)))
        d.polygon([(180, 212), (262, 212), (246, 234), (196, 234)], fill=c8((0.86, 0.36, 0.28))); d.polygon([(222, 206), (222, 120), (266, 204)], fill=c8((0.98, 0.96, 0.90))); d.line((221, 118, 221, 212), fill=c8((0.3, 0.24, 0.2)), width=3)
    elif i == 1:
        d.rectangle((0, 0, w, h), fill=c8((0.80, 0.88, 0.90))); band(0, 330, (0.56, 0.74, 0.86), (0.96, 0.92, 0.82), 1300, 80, 6)
        for k, (y, c) in enumerate(((330, (0.56, 0.68, 0.66)), (400, (0.48, 0.62, 0.42)), (480, (0.38, 0.54, 0.26)))):
            P = [(x, y + math.sin(x * 0.009 + k * 2.2) * 34 + math.sin(x * 0.031 + k) * 7) for x in range(0, w + 9, 8)]; d.polygon(P + [(w, h), (0, h)], fill=c8(c)); [d.line((x, yy, x + r.uniform(8, 26), yy - r.uniform(3, 12)), fill=c8(np.array(c) + r.normal(0, 0.05, 3)), width=5) for x, yy in ((r.uniform(0, w), r.uniform(y + 40, min(y + 190, h))) for _ in range(500))]
        d.rectangle((250, 372, 300, 418), fill=c8((0.93, 0.70, 0.74))); d.polygon([(242, 374), (308, 374), (275, 340)], fill=c8((0.56, 0.52, 0.58))); d.rectangle((270, 392, 282, 418), fill=c8((0.96, 0.78, 0.30)))
        for _ in range(260): x, y = r.uniform(0, w), r.uniform(500, h); q = 2 + (y - 500) / 34; d.ellipse((x - q, y - q, x + q, y + q), fill=c8([(0.95, 0.80, 0.34), (0.96, 0.95, 0.90), (0.88, 0.44, 0.36)][int(r.integers(3))]))
    else:
        d.rectangle((0, 0, w, h), fill=c8((0.84, 0.70, 0.60))); band(0, 300, (0.80, 0.62, 0.52), (0.90, 0.76, 0.64), 900, 80, 14); band(300, 480, (0.62, 0.42, 0.30), (0.72, 0.52, 0.36), 700, 110, 5)
        for x, y, c in ((160, 300, (0.76, 0.72, 0.30)), (290, 316, (0.84, 0.66, 0.28))): d.ellipse((x - 74, y + 34, x + 96, y + 78), fill=c8((0.44, 0.28, 0.22))); d.ellipse((x - 62, y - 46, x + 62, y + 66), fill=c8(c)); d.ellipse((x - 32, y - 118, x + 32, y + 10), fill=c8(c)); [d.line((x + r.uniform(-50, -6), y + r.uniform(-40, 46), x + r.uniform(-46, 8), y + r.uniform(-60, 50)), fill=c8(np.array(c) * r.uniform(0.95, 1.18)), width=7) for _ in range(60)]; d.line((x, y - 112, x + 14, y - 152), fill=c8((0.30, 0.20, 0.14)), width=7)
    im = im.filter(ImageFilter.GaussianBlur(1.1)); g = np.asarray(im, float) / 255; n = r.normal(0, 1, (h, w)); g = np.clip(g + (n[..., None]) * 0.012, 0, 1); return Image.fromarray((g * 255).astype(np.uint8))


def rug_print():
    """A border, a field, three medallions."""
    w, h = 1200, 800; R_, C, B, G = (0.56, 0.26, 0.24), (0.90, 0.83, 0.70), (0.24, 0.32, 0.42), (0.74, 0.56, 0.34); im = Image.new("RGB", (w, h), c8(R_)); d = ImageDraw.Draw(im)
    for k, c in ((0, B), (26, C), (36, R_), (92, C), (102, B)): d.rectangle((k, k, w - k, h - k), fill=c8(c))
    for i in range(34): x = 60 + i * 32.7; [d.polygon([(x, y - 17), (x + 13, y), (x, y + 17), (x - 13, y)], fill=c8([C, G][i % 2])) for y in (64, h - 64)]
    for i in range(1, 21): y = 64 + i * 32; [d.polygon([(x, y - 14), (x + 17, y), (x, y + 14), (x - 17, y)], fill=c8([C, G][i % 2])) for x in (64, w - 64)]
    d.rectangle((118, 118, w - 118, h - 118), fill=c8(R_))
    for cx in (290, 600, 910):
        for q, c in ((168, C), (156, B), (124, G), (112, R_), (72, C), (58, B), (24, G)): d.polygon([(cx, 400 - q * 1.45), (cx + q * 0.78, 400), (cx, 400 + q * 1.45), (cx - q * 0.78, 400)], fill=c8(c))
    r = np.random.default_rng(4)
    for x in range(150, w - 140, 46):
        for y in (158, h - 158, 205, h - 205): d.ellipse((x - 6, y - 6, x + 6, y + 6), fill=c8(C)); d.line((x - 13, y, x + 13, y), fill=c8(G), width=3); d.line((x, y - 13, x, y + 13), fill=c8(G), width=3)
    a = np.asarray(im, float) / 255; a *= 1 + r.normal(0, 0.05, (h // 4, 1, 1)).repeat(4, 0) * 0.8; a = a[:, :] * (1 + r.normal(0, 0.05, (h, w, 1))); return Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))


def sun_card(back, sun, line):
    """The same, on something shorter."""
    im = Image.new("RGB", (630, 900), c8(back)); d = ImageDraw.Draw(im); d.rectangle((0, 90, 630, 236), fill=c8(line)); text(d, (315, 112), "SOLAS", "black", 104, back, "ma"); d.ellipse((195, 320, 435, 560), fill=c8(sun))
    for i in range(6): y = 456 + i * 19; d.rectangle((170, y, 460, y + 5 + i * 1.5), fill=c8(back))
    for i in range(3): d.rectangle((90, 610 + i * 26, 540, 619 + i * 26), fill=c8(line))
    text(d, (315, 712), "open", "ital", 66, line, "ma"); text(d, (315, 800), "until the light goes", "ital", 36, line, "ma"); return im


def sun_print(back, sun, line):
    """A flag's: a sun going down behind lines."""
    im = Image.new("RGB", (416, 1600), c8(back)); d = ImageDraw.Draw(im); d.rectangle((0, 200, 416, 420), fill=c8(line)); d.ellipse((78, 760, 338, 1020), fill=c8(sun))
    for i in range(7): y = 900 + i * 22; d.rectangle((60, y, 356, y + 5 + i * 1.6), fill=c8(back))
    for i in range(3): d.rectangle((40, 1100 + i * 40, 376, 1112 + i * 40), fill=c8(line))
    text(d, (208, 258), "SOLAS", "black", 92, back, "ma"); text(d, (208, 1240), "open", "ital", 74, line, "ma"); text(d, (208, 1330), "until the light goes", "ital", 34, line, "ma"); return im


def directory():
    """Where everything is, on three floors."""
    im = Image.new("RGB", (840, 1260), c8((0.95, 0.92, 0.86))); d = ImageDraw.Draw(im); ink = (0.28, 0.24, 0.26); d.rectangle((0, 0, 840, 170), fill=c8((0.95, 0.76, 0.30))); text(d, (420, 34), "WHERE THINGS ARE", "black", 68, ink, "ma"); T = [(0.93, 0.76, 0.74), (0.66, 0.76, 0.68), (0.90, 0.80, 0.62), (0.72, 0.76, 0.86), (0.90, 0.72, 0.64)]; N = ["lamps", "pillows", "clouds", "keys", "tea", "towels", "clocks", "seeds", "umbrellas", "shoes", "maps", "bread", "bells", "ink", "wool"]
    for f in range(3):
        y = 200 + f * 330; text(d, (40, y), str(3 - f), "black", 92, ink); d.rounded_rectangle((130, y + 60, 800, y + 270), 20, fill=c8((0.86, 0.82, 0.76)), outline=c8(ink), width=3); d.rounded_rectangle((330, y + 130, 610, y + 200), 14, fill=c8((0.95, 0.92, 0.86)), outline=c8(ink), width=2)
        for s in range(2):
            for u in range(5): x = 146 + u * 130; yy = y + 70 + s * 144; d.rectangle((x, yy, x + 118, yy + 46), fill=c8(T[(u + f + s * 2) % 5]), outline=c8(ink), width=2); text(d, (x + 59, yy + 14), N[(f * 5 + u + s * 7) % 15], "sans", 21, ink, "ma")
    d.ellipse((500, 1105, 536, 1141), fill=c8((0.84, 0.28, 0.24))); text(d, (520, 1200), "you are here, probably", "ital", 34, ink, "ma"); return im


def seed_packs():
    """Eight packets, in two rows."""
    im = Image.new("RGB", (1024, 720), (255, 255, 255)); d = ImageDraw.Draw(im); C = [((0.95, 0.84, 0.62), (0.88, 0.40, 0.34)), ((0.74, 0.84, 0.76), (0.96, 0.92, 0.80)), ((0.94, 0.78, 0.76), (0.80, 0.32, 0.44)), ((0.74, 0.80, 0.90), (0.96, 0.84, 0.36)), ((0.92, 0.90, 0.82), (0.44, 0.52, 0.76)), ((0.86, 0.76, 0.86), (0.98, 0.96, 0.94)), ((0.96, 0.88, 0.70), (0.92, 0.58, 0.28)), ((0.70, 0.80, 0.70), (0.94, 0.62, 0.66))]; N = ["POPPY", "DAISY", "PEONY", "BUTTERCUP", "FLAX", "ANEMONE", "MARIGOLD", "LAST TRAIN"]; ink = (0.24, 0.26, 0.24)
    for i in range(8):
        x, y = i % 4 * 256, i // 4 * 360; b, f = C[i]; d.rectangle((x, y, x + 255, y + 359), fill=c8(b)); d.rectangle((x, y, x + 255, y + 60), fill=c8((0.97, 0.95, 0.89))); q = 44
        while font("black", q).getlength(N[i]) > 226: q -= 2
        text(d, (x + 128, y + 30), N[i], "black", q, ink, "mm"); d.line((x + 128, y + 180, x + 118, y + 330), fill=c8((0.34, 0.48, 0.30)), width=9); d.ellipse((x + 70, y + 240, x + 122, y + 262), fill=c8((0.40, 0.54, 0.34)))
        for k in range(7): a = k * 6.283 / 7; px, py = x + 128 + math.cos(a) * 42, y + 170 + math.sin(a) * 42; d.ellipse((px - 32, py - 32, px + 32, py + 32), fill=c8(f), outline=c8(tuple(v * 0.8 for v in f)), width=2)
        d.ellipse((x + 104, y + 146, x + 152, y + 194), fill=c8((0.92, 0.74, 0.30) if i != 3 else (0.6, 0.4, 0.2)))
    return im


def shipping(i):
    """What's printed on a box."""
    im = Image.new("RGB", (512, 256), c8((0.72, 0.56, 0.39))); d = ImageDraw.Draw(im); ink = (0.22, 0.17, 0.14); text(d, (24, 24), ["SOLAS LINE", "0:37", "THIS WAY UP"][i], "black", 58, ink); text(d, (24, 104), ["fragile: clouds", "24 x quiet", "(or don't)"][i], "bold", 34, ink)
    for x in (380, 440): d.polygon([(x, 110), (x + 24, 70), (x + 48, 110)], fill=c8(ink)); d.rectangle((x + 16, 110, x + 32, 160), fill=c8(ink))
    d.line((376, 172, 492, 172), fill=c8(ink), width=6); r = np.random.default_rng(i); x = 24
    while x < 210: w = int(r.integers(2, 8)); d.rectangle((x, 180, x + w, 230), fill=c8(ink)); x += w + int(r.integers(2, 7))
    return im
