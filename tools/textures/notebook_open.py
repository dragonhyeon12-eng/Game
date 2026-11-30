"""The dream journal lying open on the desk (the FORGET ending): models/decals/notebook_open.png.

Two ruled pages: the rules in the player's own hand (blue pen), and down the right-hand page the warnings
that appeared in somebody else's (red-brown) - exactly as they were written inside the dream.

    python3 tools/textures/notebook_open.py
"""
import json
import math
import os
import random

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
W, H = 2048, 1400
PEN = (20, 33, 97)
PRESSED = (10, 15, 50)
OTHER = (98, 12, 12)


def page(draw, x0, x1, rnd):
    for y in range(170, H - 60, 62):                      # ruled lines
        draw.line((x0 + 30, y, x1 - 30, y), fill=(150, 175, 205), width=2)
    draw.line((x0 + 120, 40, x0 + 120, H - 40), fill=(210, 120, 120), width=2)   # margin


def write(draw, x, y, text, size, colour, rnd, width_px, slant=0.0):
    font = ImageFont.truetype(os.path.join(ROOT, "fonts", "dp_korean_pen.ttf"), size)
    words = text.split(" ")
    line = ""
    lines = []
    for w in words:
        t = (line + " " + w).strip()
        if draw.textlength(t, font=font) > width_px and line:
            lines.append(line)
            line = w
        else:
            line = t
    lines.append(line)
    for ln in lines:
        cx = x
        for ch in ln:                                     # each letter a little off the line, like real handwriting
            dy = rnd.gauss(0, 1.6)
            draw.text((cx, y + dy), ch, font=font, fill=colour)
            cx += draw.textlength(ch, font=font) * rnd.uniform(0.97, 1.03)
        y += 62
    return y


def main():
    rnd = random.Random(312)
    rules = json.load(open(os.path.join(ROOT, "data", "Notebook.json")))["rules"]
    im = Image.new("RGB", (W, H), (236, 230, 214))
    d = ImageDraw.Draw(im)
    # paper: a little uneven, darker toward the spine and the edges
    for i in range(4000):
        x, y = rnd.randrange(W), rnd.randrange(H)
        c = rnd.randint(-10, 6)
        d.point((x, y), fill=(236 + c, 230 + c, 214 + c))
    page(d, 0, W // 2, rnd)
    page(d, W // 2, W, rnd)
    shade = Image.new("L", (W, H), 0)
    sd = ImageDraw.Draw(shade)
    for k in range(60):
        a = int(110 * (1 - k / 60) ** 2)
        sd.rectangle((W // 2 - 60 + k, 0, W // 2 + 60 - k, H), fill=a)
    im = Image.composite(Image.new("RGB", (W, H), (150, 140, 120)), im, shade.filter(ImageFilter.GaussianBlur(14)))
    d = ImageDraw.Draw(im)
    # left page: the player's rules
    y = 70
    y = write(d, 150, y, "Dream journal - the rules", 58, PEN, rnd, 800)
    y += 30
    n = 1
    for r in rules:
        if r.get("style") in ("Player", "Pressed") and r["text"] != "not yet.":
            col = PRESSED if r["style"] == "Pressed" else PEN
            y = write(d, 150, y, "%d. %s" % (n, r["text"]), 48 if r["style"] != "Pressed" else 52, col, rnd, 800)
            y += 18
            n += 1
    # right page: the other hand
    y = 110
    for r in rules:
        if r.get("style") == "Unknown":
            y = write(d, W // 2 + 150, y, r["text"], 44, OTHER, rnd, 780)
            y += 6
            if y > H - 220:
                break
    write(d, W // 2 + 520, H - 150, "not yet.", 56, PEN, rnd, 400)
    im = im.filter(ImageFilter.GaussianBlur(0.6))
    out = os.path.join(ROOT, "models", "decals", "notebook_open.png")
    im.save(out)
    print("  notebook_open.png", im.size)


if __name__ == "__main__":
    main()
