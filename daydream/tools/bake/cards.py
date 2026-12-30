"""The cards that hang in the carriage: a photograph from each stop, taken in the game (tools/look.gd), printed on paper.
    python tools/bake/cards.py <folder with c0.png .. c7.png> [train_cards2]"""
import sys, os, numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
NAME = sys.argv[2] if len(sys.argv) > 2 else "train_cards"; OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "places"); W, H = 336, 256; sheet = Image.new("RGB", (W * 4, H * 2)); rng = np.random.default_rng(3)
F = lambda n: ImageFont.load_default(n)
for i in range(8):
    p = Image.open("%s/c%d.png" % (sys.argv[1], i)).convert("RGB"); w, h = p.size; k = w / 1000; p = p.crop((int(30 * k), int(20 * k), int(790 * k), int(20 * k + 760 * k * 0.655)))
    c = Image.new("RGB", (W, H), (243, 237, 224)); c.paste(p.resize((W - 20, H - 50), Image.LANCZOS), (10, 10)); d = ImageDraw.Draw(c)
    d.text((11, H - 30), "SOLAS", (62, 48, 58), F(17)); d.text((W - 11, H - 30), "0:37", (205, 138, 36), F(17), anchor="ra"); d.line((74, H - 20, W - 56, H - 20), (190, 180, 168), 1); [d.ellipse((90 + j * 25 - 3, H - 23, 90 + j * 25 + 3, H - 17), (236, 168, 44) if j == i else (190, 180, 168)) for j in range(8)]
    a = np.asarray(c).astype(np.float32); a = a * (1 + (rng.random(a.shape[:2])[..., None] - 0.5) * 0.03) * 0.965 + 8; sheet.paste(Image.fromarray(a.clip(0, 255).astype(np.uint8)), ((i % 4) * W, (i // 4) * H))
sheet.save("%s/%s.png" % (OUT, NAME), optimize=True); print(sheet.size, os.path.getsize("%s/%s.png" % (OUT, NAME)) // 1024, "KB")
