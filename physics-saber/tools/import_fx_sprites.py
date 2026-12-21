#!/usr/bin/env python3
"""Turn the hand-drawn effect sprite sheets in art/fx/ into game textures.

Each sheet is a strip of 8 frames of 256x256 with straight alpha. For every sheet this writes
  textures/fx/sprite_<name>.png       the sheet, with colour bled into transparent pixels so that
                                      smooth (linear) filtering does not draw dark fringes,
  textures/fx/sprite_<name>_glow.png  a premultiplied copy (rgb * alpha) for the additive,
                                      emissive pass; black ink adds nothing there,
and a .png.mcmeta next to each enabling smooth filtering and clamping.

Usage: python3 tools/import_fx_sprites.py   (from the physics-saber folder; needs Pillow + numpy)
"""
import json
import os

import numpy as np
from PIL import Image

NAMES = ["flash", "sparks", "slash_line", "burst_cross", "burst_diagonal", "crescent"]
SRC = "art/fx"
DST = "src/main/resources/assets/physicssaber/textures/fx"
MCMETA = {"texture": {"blur": True, "clamp": True}}


def bleed(rgba, passes=6):
    """Spread colour from visible pixels into fully transparent neighbours (alpha unchanged)."""
    rgb = rgba[..., :3].astype(np.float64)
    known = rgba[..., 3] > 0
    for _ in range(passes):
        acc = np.zeros_like(rgb)
        cnt = np.zeros(known.shape)
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                if dx == 0 and dy == 0:
                    continue
                k = np.roll(np.roll(known, dy, 0), dx, 1)
                acc += np.roll(np.roll(rgb, dy, 0), dx, 1) * k[..., None]
                cnt += k
        fill = (~known) & (cnt > 0)
        rgb[fill] = acc[fill] / cnt[fill][:, None]
        known = known | fill
    out = rgba.copy()
    out[..., :3] = np.clip(np.round(rgb), 0, 255).astype(np.uint8)
    return out


def main():
    os.makedirs(DST, exist_ok=True)
    for name in NAMES:
        sheet = np.asarray(Image.open(os.path.join(SRC, name + ".png")).convert("RGBA"))
        assert sheet.shape == (256, 2048, 4), (name, sheet.shape)
        straight = bleed(sheet)
        a = sheet[..., 3:4].astype(np.float64) / 255.0
        glow = sheet.copy()
        glow[..., :3] = np.round(sheet[..., :3] * a).astype(np.uint8)
        for suffix, img in (("", straight), ("_glow", glow)):
            path = os.path.join(DST, "sprite_%s%s.png" % (name, suffix))
            Image.fromarray(img, "RGBA").save(path, optimize=True)
            with open(path + ".mcmeta", "w") as f:
                json.dump(MCMETA, f, indent=2)
                f.write("\n")
            print("wrote", path)


if __name__ == "__main__":
    main()
