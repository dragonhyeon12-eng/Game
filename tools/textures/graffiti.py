"""Black-marker graffiti for the Backrooms' walls (models/decals/graffiti_*.png): words scrawled in wild,
uneven strokes, a grinning face, eyes, tally marks. Drawn from a hand-built single-stroke alphabet, every
stroke jittered and gone over twice, letters different sizes, the line drifting, the ink dripping.
    python3 tools/textures/graffiti.py
"""
import math
import os
import random

from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "models", "decals")

# Each letter: strokes, each a polyline on a 0..1 box (x right, y down).
G = {
    "A": [[(0, 1), (0.5, 0), (1, 1)], [(0.22, 0.6), (0.78, 0.6)]],
    "B": [[(0, 1), (0, 0), (0.7, 0.05), (0.75, 0.4), (0, 0.5)], [(0, 0.5), (0.85, 0.6), (0.85, 0.95), (0, 1)]],
    "C": [[(0.9, 0.15), (0.5, 0), (0.05, 0.3), (0.05, 0.7), (0.5, 1), (0.9, 0.85)]],
    "D": [[(0, 0), (0, 1), (0.6, 0.95), (0.95, 0.5), (0.6, 0.05), (0, 0)]],
    "E": [[(0.9, 0), (0, 0), (0, 1), (0.9, 1)], [(0, 0.5), (0.7, 0.5)]],
    "F": [[(0.9, 0), (0, 0), (0, 1)], [(0, 0.5), (0.7, 0.5)]],
    "G": [[(0.9, 0.15), (0.5, 0), (0.05, 0.35), (0.1, 0.8), (0.5, 1), (0.9, 0.8), (0.9, 0.55), (0.5, 0.55)]],
    "H": [[(0, 0), (0, 1)], [(1, 0), (1, 1)], [(0, 0.5), (1, 0.5)]],
    "I": [[(0.5, 0), (0.5, 1)]],
    "J": [[(0.8, 0), (0.8, 0.8), (0.5, 1), (0.1, 0.85)]],
    "K": [[(0, 0), (0, 1)], [(0.9, 0), (0, 0.55), (0.95, 1)]],
    "L": [[(0, 0), (0, 1), (0.85, 1)]],
    "M": [[(0, 1), (0.05, 0), (0.5, 0.6), (0.95, 0), (1, 1)]],
    "N": [[(0, 1), (0, 0), (1, 1), (1, 0)]],
    "O": [[(0.5, 0), (0.05, 0.3), (0.1, 0.8), (0.5, 1), (0.92, 0.75), (0.95, 0.25), (0.5, 0), (0.4, 0.05)]],
    "P": [[(0, 1), (0, 0), (0.8, 0.05), (0.85, 0.45), (0, 0.55)]],
    "R": [[(0, 1), (0, 0), (0.8, 0.05), (0.85, 0.45), (0, 0.55), (0.9, 1)]],
    "S": [[(0.9, 0.12), (0.5, 0), (0.08, 0.2), (0.2, 0.45), (0.8, 0.55), (0.92, 0.8), (0.5, 1), (0.05, 0.88)]],
    "T": [[(0, 0), (1, 0)], [(0.5, 0), (0.5, 1)]],
    "U": [[(0, 0), (0.05, 0.8), (0.5, 1), (0.95, 0.8), (1, 0)]],
    "V": [[(0, 0), (0.5, 1), (1, 0)]],
    "W": [[(0, 0), (0.22, 1), (0.5, 0.35), (0.78, 1), (1, 0)]],
    "X": [[(0, 0), (1, 1)], [(1, 0), (0, 1)]],
    "Y": [[(0, 0), (0.5, 0.5), (1, 0)], [(0.5, 0.5), (0.5, 1)]],
    "'": [[(0.5, 0), (0.45, 0.3)]],
    "!": [[(0.5, 0), (0.5, 0.7)], [(0.5, 0.92), (0.52, 1)]],
    "?": [[(0.1, 0.2), (0.5, 0), (0.9, 0.2), (0.5, 0.55), (0.5, 0.72)], [(0.5, 0.92), (0.52, 1)]],
    ".": [[(0.5, 0.92), (0.52, 1)]],
}
WIDE = {"M": 1.25, "W": 1.35, "I": 0.35, "'": 0.3, "!": 0.35, ".": 0.3}


class Marker:
    def __init__(self, w, h, seed):
        self.img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.img)
        self.r = random.Random(seed)

    def line(self, pts, width, alpha=235, col=(12, 10, 10)):
        """One marker pass along a polyline: jittered, swelling and thinning, a little blob where it stopped."""
        r = self.r
        pts = [(x + r.gauss(0, width * 0.25), y + r.gauss(0, width * 0.25)) for x, y in pts]
        fine = []
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            n = max(2, int(math.hypot(x1 - x0, y1 - y0) / (width * 0.12)))
            for i in range(n):
                t = i / n
                fine.append((x0 + (x1 - x0) * t + r.gauss(0, width * 0.03), y0 + (y1 - y0) * t + r.gauss(0, width * 0.03)))
        fine.append(pts[-1])
        ph = r.random() * 6.0
        a = int(alpha * (0.88 + 0.12 * r.random()))
        for i, (x, y) in enumerate(fine):
            w = width * (0.8 + 0.3 * math.sin(i * 0.05 + ph) + r.gauss(0, 0.03))
            if i:
                px, py = fine[i - 1]
                self.d.line((px, py, x, y), fill=col + (a,), width=max(1, int(w)))
            self.d.ellipse((x - w / 2, y - w / 2, x + w / 2, y + w / 2), fill=col + (a,))
        if r.random() < 0.5:                                      # the pen rested here
            x, y = fine[-1]
            self.d.ellipse((x - width * 0.7, y - width * 0.7, x + width * 0.7, y + width * 0.7), fill=(8, 6, 6, alpha))
        return fine

    def drip(self, x, y, width, length):
        r = self.r
        cx = x
        for i in range(int(length)):
            cx += r.gauss(0, 0.25)
            w = width * (0.45 - 0.2 * i / length)
            self.d.ellipse((cx - w, y + i - w, cx + w, y + i + w), fill=(10, 8, 8, 225))
        self.d.ellipse((cx - width * 0.4, y + length - width * 0.3, cx + width * 0.4, y + length + width * 0.5), fill=(6, 5, 5, 240))

    def text(self, s, x, y, size, slope=0.0, width=None):
        """A line of shaky capitals from (x, y): each letter its own size and tilt, the baseline wandering."""
        r = self.r
        width = width or size * 0.13
        for ch in s:
            if ch == " ":
                x += size * (0.45 + 0.25 * r.random())
                continue
            strokes = G.get(ch)
            if not strokes:
                continue
            sz = size * (0.82 + 0.4 * r.random())
            wd = sz * 0.62 * WIDE.get(ch, 1.0)
            tilt = r.gauss(0, 0.12)
            dy = r.gauss(0, size * 0.08) + slope * x
            for st in strokes:
                pts = []
                self.last = None
                for px, py in st:
                    lx, ly = (px - 0.5) * wd, (py - 0.5) * sz
                    rx, ry = lx * math.cos(tilt) - ly * math.sin(tilt), lx * math.sin(tilt) + ly * math.cos(tilt)
                    pts.append((x + wd * 0.5 + rx, y + sz * 0.5 + ry + dy))
                fine = self.line(pts, width)
                self.end = fine[-1]
                if r.random() < 0.35:
                    self.line(pts, width * 0.8, 200)             # gone over again, hard
                if r.random() < 0.22:
                    lo = max(fine, key=lambda p: p[1])
                    self.drip(lo[0], lo[1], width, r.uniform(size * 0.3, size * 1.6))
            x += wd + size * (0.12 + 0.2 * r.random())
        return x

    def save(self, name):
        bb = self.img.getbbox()
        img = self.img.crop((max(0, bb[0] - 12), max(0, bb[1] - 12), min(self.img.width, bb[2] + 12), min(self.img.height, bb[3] + 12)))
        os.makedirs(OUT, exist_ok=True)
        img.save(os.path.join(OUT, f"graffiti_{name}.png"))
        print("  graffiti", name, img.size)


def words(name, lines, seed, size=120, slope=0.0):
    m = Marker(2400, 220 + len(lines) * size * 2, seed)
    y = 40
    for ln in lines:
        x = 40 + m.r.uniform(0, size * 0.8)
        m.text(ln, x, y, size * m.r.uniform(0.85, 1.2), slope=slope + m.r.gauss(0, 0.03))
        y += size * 1.45
    m.save(name)


def blood(m, x, y, size):
    """A spatter: a burst where it hit, droplets flung outward, streaks, and runs down the wall."""
    r = m.r
    def red():
        k = r.uniform(0.6, 1.0)
        return (int(95 * k), int(4 * k), int(4 * k))
    pts = []
    for i in range(18):                                            # the burst: a ragged blob
        a = i * math.tau / 18
        rr = size * r.uniform(0.35, 0.75)
        pts.append((x + math.cos(a) * rr, y + math.sin(a) * rr * 0.85))
    m.d.polygon(pts, fill=red() + (235,))
    for k in range(70):                                            # flung droplets, smaller further out
        a = r.uniform(0, math.tau)
        dd = size * (0.6 + r.expovariate(1.4))
        rad = max(2.0, size * 0.16 * r.uniform(0.3, 1.0) / (1 + dd / size))
        px, py = x + math.cos(a) * dd, y + math.sin(a) * dd
        m.d.ellipse((px - rad, py - rad, px + rad, py + rad), fill=red() + (230,))
        if r.random() < 0.25:                                      # a streak toward it
            m.line([(px, py), (px - math.cos(a) * rad * 4, py - math.sin(a) * rad * 4)], rad * 1.2, 220, red())
    for k in range(r.randint(4, 7)):                               # runs down the wall
        dx = r.uniform(-size * 0.5, size * 0.5)
        sx, sy = x + dx, y + r.uniform(0, size * 0.4)
        ln = r.uniform(size * 0.8, size * 3.2)
        w = r.uniform(size * 0.05, size * 0.11)
        cx = sx
        for i in range(int(ln)):
            cx += r.gauss(0, 0.3)
            ww = w * (1 - 0.4 * i / ln)
            m.d.ellipse((cx - ww, sy + i - ww, cx + ww, sy + i + ww), fill=(80, 3, 3, 230))
        m.d.ellipse((cx - w * 1.2, sy + ln - w, cx + w * 1.2, sy + ln + w * 1.6), fill=(70, 2, 2, 240))


def cut(name, lines, seed, size=120):
    """Writing that stops mid-word: the marker drags off down the wall, and then there's blood."""
    m = Marker(2600, 900 + len(lines) * size * 2, seed)
    y = 40
    for ln in lines:
        m.text(ln, 40 + m.r.uniform(0, size * 0.6), y, size * m.r.uniform(0.9, 1.15))
        y += size * 1.45
    ex, ey = m.end
    r = m.r
    drag = [(ex, ey)]                                              # the hand pulled away, pen still on the wall
    for k in range(9):
        ex += r.uniform(size * 0.05, size * 0.3)
        ey += r.uniform(size * 0.25, size * 0.55)
        drag.append((ex + r.gauss(0, size * 0.08), ey))
    m.line(drag, size * 0.09, 220)
    blood(m, drag[3][0] + size * 0.6, drag[3][1] - size * 0.3, size * 1.3)
    m.save(name)


def smiley(name, seed):
    m = Marker(900, 1000, seed)
    r = m.r
    cx, cy, R = 450, 430, 330
    ring = [(cx + R * math.cos(a) * (1 + r.gauss(0, 0.03)), cy + R * math.sin(a) * (1.05 + r.gauss(0, 0.03)))
            for a in [i * math.tau / 40 - 0.3 for i in range(43)]]
    m.line(ring, 26)
    for ex in (-1, 1):                                            # eyes: scribbled solid, too far apart
        for k in range(14):
            yy = cy - 120 + k * 7
            m.line([(cx + ex * 135 - 40, yy + r.gauss(0, 4)), (cx + ex * 135 + 40, yy + r.gauss(0, 4))], 22)
    grin = [(cx + 250 * math.cos(a), cy + 60 + 210 * math.sin(a)) for a in [math.pi * (0.06 + 0.88 * i / 20) for i in range(21)]]
    top = [(cx - 250, cy + 60), (cx + 250, cy + 60)]
    m.line(grin, 24)
    m.line(top, 20)
    for k in range(9):                                            # teeth
        t = (k + 1) / 10
        x = cx - 250 + 500 * t
        y_bot = cy + 60 + 210 * math.sin(math.pi * (0.06 + 0.88 * t)) * 0.95
        m.line([(x, cy + 64), (x + r.gauss(0, 6), y_bot)], 14)
    for k in range(5):
        m.drip(cx + r.uniform(-260, 260), cy + r.uniform(180, 260), 20, r.uniform(80, 260))
    m.save(name)


def eyes(name, seed):
    m = Marker(1800, 600, seed)
    r = m.r
    for k in range(7):
        cx, cy = r.uniform(150, 1650), r.uniform(120, 470)
        w, h = r.uniform(110, 200), r.uniform(45, 80)
        top = [(cx + w * math.cos(a), cy - h * math.sin(a)) for a in [math.pi * i / 14 for i in range(15)]]
        bot = [(cx + w * math.cos(a), cy + h * math.sin(a)) for a in [math.pi * i / 14 for i in range(15)]]
        m.line(top, 14)
        m.line(bot, 14)
        for j in range(8):
            yy = cy - h * 0.55 + j * h * 0.15
            m.line([(cx - h * 0.5, yy), (cx + h * 0.5, yy + r.gauss(0, 3))], 13)
    m.save(name)


def tally(name, seed):
    m = Marker(1600, 500, seed)
    r = m.r
    x = 60
    for g in range(9):
        for k in range(4):
            m.line([(x + k * 34, 90 + r.gauss(0, 8)), (x + k * 34 + r.gauss(0, 8), 330 + r.gauss(0, 12))], 14)
        m.line([(x - 20, 300), (x + 140, 120)], 14)
        x += 175 + r.uniform(-10, 20)
    m.text("DAY ???", 120, 360, 100)
    m.save(name)


if __name__ == "__main__":
    words("watching", ["ITS WATCHING US"], 1, 150)
    words("salvation", ["NO SALVATION"], 2, 160, 0.03)
    words("dont_look", ["DONT LOOK BACK", "DONT LOOK BACK", "DONT"], 3, 105, -0.02)
    words("no_exit", ["THERE IS NO EXIT"], 4, 130, 0.02)
    words("wake", ["WHY CANT I WAKE UP"], 5, 115)
    words("knows", ["IT KNOWS", "YOUR NAME"], 6, 140, 0.04)
    words("help", ["HELP ME", "HELP ME HELP"], 7, 125, -0.03)
    words("quiet", ["BE QUIET", "IT HEARS"], 8, 130)
    words("walls", ["THE WALLS MOVE"], 9, 120, 0.025)
    words("sorry", ["IM SORRY IM SORRY"], 10, 95, -0.01)
    cut("cut_help", ["HELP ME HEL"], 21, 125)
    cut("cut_behind", ["ITS BEHIND M"], 22, 120)
    cut("cut_run", ["DONT LET IT SEE Y"], 23, 105)
    cut("cut_found", ["IT FOUND ME", "TELL MY MOT"], 24, 110)
    smiley("smile", 11)
    eyes("eyes", 12)
    tally("tally", 13)
