#!/usr/bin/env python3
"""Bake UNIQUE custom hunter OC into Style Lock B (64×64).

Source: hi-res OC pixel ref (Jump Ultimate Stars quality), NOT Gon/Killua.
Same BOX bake + feet Y=56 pipeline as the HxH cast.
"""
from __future__ import annotations

from pathlib import Path
import shutil

from PIL import Image, ImageDraw
import numpy as np

ROOT = Path(__file__).resolve().parents[2]
CHARS = ROOT / "assets/sprites/characters"
REF = CHARS / "lock_b/refs"
OUT = CHARS / "lock_b/procedural"
PARTS = CHARS / "parts"
ART = Path("/opt/cursor/artifacts")
OC_CANDIDATES = [
    ART / "assets/custom_hunter_oc_ref.jpg",
    ART / "custom_hunter_oc_ref.png",
    ART / "assets/custom_hunter_oc_ref.png",
    REF / "custom_hunter_ref.png",
]

FW = FH = 64
FEET_Y = 56


def remove_bg(im: Image.Image) -> Image.Image:
    im = im.convert("RGBA")
    arr = np.array(im)
    r, g, b, a = arr[:, :, 0], arr[:, :, 1], arr[:, :, 2], arr[:, :, 3]
    # light gray / white studio bg
    light = (
        ((r > 200) & (g > 200) & (b > 200))
        | (
            (r > 170)
            & (g > 170)
            & (b > 170)
            & (np.abs(r.astype(int) - g.astype(int)) < 20)
            & (np.abs(g.astype(int) - b.astype(int)) < 20)
        )
        | (
            (r > 140)
            & (g > 140)
            & (b > 140)
            & (np.abs(r.astype(int) - g.astype(int)) < 12)
            & (np.abs(g.astype(int) - b.astype(int)) < 12)
            & ((r.astype(int) + g.astype(int) + b.astype(int)) > 460)
        )
    )
    a[light] = 0
    # flood from corners for leftover bg
    h, w = a.shape
    vis = np.zeros((h, w), dtype=bool)
    stack = [(0, 0), (0, w - 1), (h - 1, 0), (h - 1, w - 1)]
    while stack:
        y, x = stack.pop()
        if y < 0 or x < 0 or y >= h or x >= w or vis[y, x]:
            continue
        if a[y, x] == 0:
            vis[y, x] = True
            stack.extend([(y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1)])
            continue
        # near-bg soft gray near borders
        rr, gg, bb = int(r[y, x]), int(g[y, x]), int(b[y, x])
        if rr > 150 and gg > 150 and bb > 150 and abs(rr - gg) < 18 and abs(gg - bb) < 18:
            a[y, x] = 0
            vis[y, x] = True
            stack.extend([(y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1)])
    return Image.fromarray(np.dstack([r, g, b, a]))


def bbox_opaque(im: Image.Image):
    arr = np.array(im)
    mask = arr[:, :, 3] > 40
    ys, xs = np.where(mask)
    if len(xs) == 0:
        return im.getbbox()
    return int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1


def bake(src: Image.Image, target_h: int = 48) -> Image.Image:
    im = remove_bg(src)
    box = bbox_opaque(im)
    im = im.crop(box)
    w, h = im.size
    side = max(w, h)
    sq = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    sq.alpha_composite(im, ((side - w) // 2, side - h))
    nw = max(8, int(round(side * (target_h / float(side)))))
    small = sq.resize((nw, nw), Image.BOX)
    p = small.load()
    for y in range(nw):
        for x in range(nw):
            r, g, b, a = p[x, y]
            if a < 50:
                p[x, y] = (0, 0, 0, 0)
            elif a < 200:
                p[x, y] = (r, g, b, 255)
    canvas = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    y = max(0, FEET_Y - nw)
    canvas.alpha_composite(small, ((FW - nw) // 2, y))
    return canvas


def extract_hair(south: Image.Image) -> Image.Image:
    hair = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    sp = south.load()
    hp = hair.load()
    for y in range(0, 30):
        for x in range(FW):
            r, g, b, a = sp[x, y]
            if a < 40:
                continue
            # skip skin
            if r > 170 and g > 130 and b > 100 and abs(r - g) < 80:
                continue
            # chestnut / brown hair
            if r > 40 and g > 20 and b < 120 and r >= g - 8 and r > b + 10:
                hp[x, y] = (r, g, b, 255)
    return hair


def body_plate(south: Image.Image) -> Image.Image:
    out = south.copy()
    hair = extract_hair(south)
    hp = hair.load()
    op = out.load()
    for y in range(FH):
        for x in range(FW):
            if hp[x, y][3] > 40:
                op[x, y] = (48, 34, 26, 255)
    return out


def load_oc_ref() -> Image.Image:
    for p in OC_CANDIDATES:
        if p.exists():
            print("using OC ref", p)
            return Image.open(p).convert("RGBA")
    raise SystemExit(f"missing OC ref, tried {OC_CANDIDATES}")


def main() -> None:
    REF.mkdir(parents=True, exist_ok=True)
    OUT.mkdir(parents=True, exist_ok=True)
    PARTS.mkdir(parents=True, exist_ok=True)
    ART.mkdir(parents=True, exist_ok=True)

    oc = load_oc_ref()
    # persist canonical ref in repo
    cleaned = remove_bg(oc)
    cleaned.save(REF / "custom_hunter_ref.png")
    print("wrote", REF / "custom_hunter_ref.png", cleaned.size)

    south = bake(cleaned, target_h=48)
    south.save(OUT / "custom_hunter_south.png")
    east = south.transpose(Image.FLIP_LEFT_RIGHT)
    for name, im in (("south", south), ("east", east), ("north", south), ("west", east)):
        im.save(OUT / f"custom_hunter_{name}.png")

    south.resize((512, 512), Image.NEAREST).save(ART / "custom_hunter_south_x8.png")
    cleaned.resize((min(512, cleaned.size[0]), int(cleaned.size[1] * (min(512, cleaned.size[0]) / cleaned.size[0]))), Image.NEAREST).save(
        ART / "custom_hunter_ref_preview.png"
    )

    gon = Image.open(OUT / "gon_south.png").convert("RGBA")
    killua = Image.open(OUT / "killua_south.png").convert("RGBA")
    cmp = Image.new("RGBA", (64 * 8 * 3 + 32, 64 * 8 + 40), (18, 22, 30, 255))
    for i, (lab, im) in enumerate([("CUSTOM", south), ("Gon NPC", gon), ("Killua NPC", killua)]):
        x = 8 + i * (512 + 12)
        cmp.alpha_composite(im.resize((512, 512), Image.NEAREST), (x, 4))
        ImageDraw.Draw(cmp).text((x + 8, 64 * 8 + 12), lab, fill=(230, 230, 240, 255))
    cmp.save(ART / "custom_vs_gon_quality.png")

    hair = extract_hair(south)
    hair.save(PARTS / "hair_hair_custom_01_south.png")
    hair.save(PARTS / "hair_custom_01_south.png")
    # full hair sheet via anim builder after body south is ready
    body_plate(south).save(PARTS / "body_body_male_01_south.png")

    import subprocess
    import sys

    subprocess.check_call([sys.executable, str(Path(__file__).with_name("generate_lock_b_player_anim_sheet.py"))])
    print("[DONE] custom hunter OC baked to Lock B")


if __name__ == "__main__":
    main()
