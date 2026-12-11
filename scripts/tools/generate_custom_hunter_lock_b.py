#!/usr/bin/env python3
"""Unique custom hunter at Style Lock B cast quality.

Critical: do NOT redraw hair with filled polygons (that destroyed quality).
Keep the pixel-art shading from killua_ref / gon_ref, only remap colors and
nudge a few hair clusters for a different silhouette.
"""
from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw
import numpy as np

ROOT = Path(__file__).resolve().parents[2]
CHARS = ROOT / "assets/sprites/characters"
REF = CHARS / "lock_b/refs"
OUT = CHARS / "lock_b/procedural"
PARTS = CHARS / "parts"
ART = Path("/opt/cursor/artifacts")
FW = FH = 64
FEET_Y = 56


def soft_bg(im: Image.Image) -> Image.Image:
    im = im.convert("RGBA")
    p = im.load()
    w, h = im.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = p[x, y]
            if a < 10:
                continue
            if r > 200 and g > 200 and b > 200:
                p[x, y] = (0, 0, 0, 0)
            elif r > 170 and g > 170 and b > 170 and abs(r - g) < 15 and abs(g - b) < 15:
                p[x, y] = (0, 0, 0, 0)
    return im


def bbox_opaque(im: Image.Image):
    arr = np.array(im)
    mask = arr[:, :, 3] > 40
    ys, xs = np.where(mask)
    if len(xs) == 0:
        return im.getbbox()
    return int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1


def bake(src: Image.Image, target_h: int = 48, gentle: bool = True) -> Image.Image:
    im = soft_bg(src) if gentle else src.convert("RGBA")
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


def is_skin(r, g, b) -> bool:
    return r > 155 and g > 105 and b > 75 and r >= g and (r - b) > 35


def lum(r, g, b) -> float:
    return (0.3 * r + 0.5 * g + 0.2 * b) / 255.0


def chestnut(L: float):
    if L > 0.85:
        return (175, 128, 88)
    if L > 0.7:
        return (140, 96, 64)
    if L > 0.5:
        return (100, 64, 42)
    if L > 0.32:
        return (68, 42, 28)
    return (38, 24, 16)


def slate(L: float):
    if L > 0.78:
        return (110, 132, 158)
    if L > 0.55:
        return (64, 86, 112)
    if L > 0.35:
        return (40, 56, 78)
    return (24, 34, 48)


def charcoal(L: float):
    if L > 0.55:
        return (86, 90, 102)
    if L > 0.35:
        return (52, 56, 66)
    return (30, 32, 40)


def build_custom_hunter(killua: Image.Image, gon: Image.Image) -> Image.Image:
    """Combine Killua pixel fidelity with a less-Killua silhouette.

    - Clothes/skin/shading from killua_ref (recolored)
    - Hair volume nudged: shorten top spikes, add side sweep by copying
      existing hair pixels (no filled polygons)
    - Amber chest accent from gon trim idea
    """
    base = soft_bg(killua.convert("RGBA"))
    arr = np.array(base)
    out = arr.copy()
    h, w = arr.shape[:2]
    x0, y0, x1, y1 = bbox_opaque(base)
    head_end = y0 + int((y1 - y0) * 0.30)
    torso_end = y0 + int((y1 - y0) * 0.62)

    hair_mask = np.zeros((h, w), dtype=bool)

    for y in range(h):
        for x in range(w):
            r, g, b, a = map(int, arr[y, x])
            if a < 40:
                continue
            L = lum(r, g, b)

            # silver / white hair
            if y <= head_end + 8:
                mx, mn = max(r, g, b), min(r, g, b)
                if mx > 145 and (mx - mn) < 50 and not is_skin(r, g, b):
                    out[y, x, 0], out[y, x, 1], out[y, x, 2] = chestnut(L)
                    hair_mask[y, x] = True
                    continue

            if is_skin(r, g, b):
                continue

            # white tee → slate jacket
            if r > 175 and g > 175 and b > 175 and head_end < y < torso_end + 10:
                out[y, x, 0], out[y, x, 1], out[y, x, 2] = slate(min(1.0, L + 0.08))
                continue

            # blue turtleneck
            if b > r + 18 and b > g + 8 and b > 65 and y > head_end:
                out[y, x, 0], out[y, x, 1], out[y, x, 2] = slate(L * 0.9)
                continue

            # dark shorts
            if y > torso_end - 2 and y < y1 - 12 and r < 100 and g < 100 and b < 120:
                out[y, x, 0], out[y, x, 1], out[y, x, 2] = charcoal(L)
                continue

            # blue leggings
            if y > torso_end and b > r + 8 and b > 55 and r < 110:
                out[y, x, 0], out[y, x, 1], out[y, x, 2] = charcoal(L)
                continue

            # shoes
            if y > y1 - 16:
                out[y, x, 0], out[y, x, 1], out[y, x, 2] = (
                    (82, 74, 66) if L > 0.45 else (34, 28, 24)
                )
                continue

    # Hair silhouette tweak: remove highest spikes (top 12% of hair bbox)
    ys, xs = np.where(hair_mask)
    if len(ys):
        hy0, hy1 = int(ys.min()), int(ys.max())
        cut = hy0 + max(2, int((hy1 - hy0) * 0.18))
        for y, x in zip(ys, xs):
            if y < cut:
                out[y, x, 3] = 0
                hair_mask[y, x] = False

        # Add side-sweep by copying mid-hair pixels shifted down-right
        mid = []
        for y, x in zip(*np.where(hair_mask)):
            if hy0 + 4 <= y <= hy0 + int((hy1 - hy0) * 0.55):
                mid.append((x, y, out[y, x].copy()))
        for x, y, pix in mid:
            for dx, dy in ((3, 2), (4, 4), (5, 6), (2, 5)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and out[ny, nx, 3] < 40:
                    # only place over empty / near head
                    if ny <= head_end + 10:
                        out[ny, nx] = pix
                        # slightly darker edge
                        if dy >= 5:
                            out[ny, nx, 0] = max(20, pix[0] - 25)
                            out[ny, nx, 1] = max(12, pix[1] - 20)
                            out[ny, nx, 2] = max(8, pix[2] - 15)

    # Amber accent dots (not a full pole/zipper line)
    cx = (x0 + x1) // 2
    for y in range(head_end + 12, min(torso_end - 6, head_end + 28), 3):
        x = cx
        if out[y, x, 3] > 40 and not is_skin(int(out[y, x, 0]), int(out[y, x, 1]), int(out[y, x, 2])):
            out[y, x, 0], out[y, x, 1], out[y, x, 2] = (200, 148, 55)

    # Eye clarity: brighten existing dark eye pixels in face band
    for y in range(head_end - 8, head_end + 2):
        for x in range(cx - 10, cx + 11):
            if not (0 <= y < h and 0 <= x < w):
                continue
            r, g, b, a = map(int, out[y, x])
            if a < 40:
                continue
            if is_skin(r, g, b):
                continue
            if r < 60 and g < 60 and b < 80:
                # keep as pupil but ensure neighbor white
                for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1)):
                    if 0 <= ny < h and 0 <= nx < w and is_skin(int(out[ny, nx, 0]), int(out[ny, nx, 1]), int(out[ny, nx, 2])):
                        out[ny, nx] = (240, 240, 248, 255)

    return Image.fromarray(out)


def extract_hair(south: Image.Image) -> Image.Image:
    hair = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    sp = south.load()
    hp = hair.load()
    for y in range(0, 30):
        for x in range(FW):
            r, g, b, a = sp[x, y]
            if a < 40:
                continue
            if r > 170 and g > 130 and b > 100 and abs(r - g) < 80:
                continue
            if r > 35 and g > 15 and b < 110 and r >= g - 5 and r > b + 8:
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


def main() -> None:
    REF.mkdir(parents=True, exist_ok=True)
    OUT.mkdir(parents=True, exist_ok=True)
    PARTS.mkdir(parents=True, exist_ok=True)
    ART.mkdir(parents=True, exist_ok=True)

    k_path = REF / "killua_ref.png"
    g_path = REF / "gon_ref.png"
    if not k_path.exists() or not g_path.exists():
        raise SystemExit("missing killua_ref/gon_ref")

    custom_ref = build_custom_hunter(Image.open(k_path), Image.open(g_path))
    custom_ref.save(REF / "custom_hunter_ref.png")
    print("wrote custom_hunter_ref", custom_ref.size)

    south = bake(custom_ref, target_h=48, gentle=True)
    south.save(OUT / "custom_hunter_south.png")
    east = south.transpose(Image.FLIP_LEFT_RIGHT)
    for name, im in (("south", south), ("east", east), ("north", south), ("west", east)):
        im.save(OUT / f"custom_hunter_{name}.png")

    south.resize((512, 512), Image.NEAREST).save(ART / "custom_hunter_south_x8.png")
    custom_ref.resize((custom_ref.size[0] * 5, custom_ref.size[1] * 5), Image.NEAREST).save(
        ART / "custom_hunter_ref_x4.png"
    )

    gon = Image.open(OUT / "gon_south.png").convert("RGBA")
    killua = Image.open(OUT / "killua_south.png").convert("RGBA")
    cmp = Image.new("RGBA", (64 * 8 * 3 + 32, 64 * 8 + 40), (18, 22, 30, 255))
    for i, (lab, im) in enumerate([("CUSTOM", south), ("Gon NPC", gon), ("Killua NPC", killua)]):
        x = 8 + i * (512 + 12)
        cmp.alpha_composite(im.resize((512, 512), Image.NEAREST), (x, 4))
        ImageDraw.Draw(cmp).text((x + 8, 64 * 8 + 12), lab, fill=(230, 230, 240, 255))
    cmp.save(ART / "custom_vs_gon_quality.png")

    extract_hair(south).save(PARTS / "hair_hair_custom_01_south.png")
    extract_hair(south).save(PARTS / "hair_custom_01_south.png")
    body_plate(south).save(PARTS / "body_body_male_01_south.png")

    import subprocess
    import sys

    subprocess.check_call([sys.executable, str(Path(__file__).with_name("generate_lock_b_player_anim_sheet.py"))])
    print("[DONE] custom hunter quality remap (no polygon hair)")


if __name__ == "__main__":
    main()
