#!/usr/bin/env python3
"""Bake Style Lock B main cast from anime-faithful pixel refs (BOX downscale).

Gon/Killua use the user-provided GBA/DS-style refs.
Kurapika/Leorio/Hisoka use hi-res combat refs under lock_b/refs/.
Running this AFTER generate_lock_b_modular_pack.py preserves combat fidelity
instead of leaving procedural ASCII hair blobs as the final presets.
"""
from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw
import numpy as np

ROOT = Path(__file__).resolve().parents[2]
CHARS = ROOT / "assets/sprites/characters"
OUT = CHARS / "lock_b/procedural"
REF = CHARS / "lock_b/refs"
PARTS = CHARS / "parts"
FW = FH = 64
FEET_Y = 56


def remove_bg(im: Image.Image) -> Image.Image:
    im = im.convert("RGBA")
    arr = np.array(im)
    r, g, b, a = arr[:, :, 0], arr[:, :, 1], arr[:, :, 2], arr[:, :, 3]
    light = ((r > 210) & (g > 210) & (b > 210)) | (
        (r > 180)
        & (g > 180)
        & (b > 180)
        & (np.abs(r.astype(int) - g.astype(int)) < 18)
        & (np.abs(g.astype(int) - b.astype(int)) < 18)
    )
    midgray = (
        (r > 130)
        & (r < 175)
        & (g > 130)
        & (g < 175)
        & (b > 130)
        & (b < 175)
        & (np.abs(r.astype(int) - g.astype(int)) < 12)
    )
    a[light | midgray] = 0
    return Image.fromarray(np.dstack([r, g, b, a]))


def soft_bg(im: Image.Image) -> Image.Image:
    """Gentle BG kill for already-pixel refs (Gon/Killua)."""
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


def bake(src: Image.Image, target_h: int = 48, gentle: bool = False) -> Image.Image:
    im = soft_bg(src) if gentle else remove_bg(src)
    box = bbox_opaque(im)
    im = im.crop(box)
    w, h = im.size
    side = max(w, h)
    sq = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    sq.alpha_composite(im, ((side - w) // 2, side - h))
    nw = max(8, int(round(side * (target_h / side))))
    nh = nw
    small = sq.resize((nw, nh), Image.BOX)
    p = small.load()
    for y in range(nh):
        for x in range(nw):
            r, g, b, a = p[x, y]
            if a < 50:
                p[x, y] = (0, 0, 0, 0)
            elif a < 200:
                p[x, y] = (r, g, b, 255)
    canvas = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    y = max(0, FEET_Y - nh)
    canvas.alpha_composite(small, ((FW - nw) // 2, y))
    return canvas


def save_set(name: str, south: Image.Image) -> Image.Image:
    OUT.mkdir(parents=True, exist_ok=True)
    east = south.transpose(Image.FLIP_LEFT_RIGHT)
    for d, im in (("south", south), ("east", east), ("north", south), ("west", south)):
        im.save(OUT / f"{name}_{d}.png")
    sheet = Image.new("RGBA", (FW * 6, FH * 6), (0, 0, 0, 0))
    for r, fr in enumerate([south, east, south, south, east, south]):
        for c in range(6):
            sheet.alpha_composite(fr, (c * FW, r * FH))
    sheet.save(OUT / f"{name}_sheet.png")
    strip = Image.new("RGBA", (FW * 4, FH), (0, 0, 0, 0))
    for i, fr in enumerate([south, east, south, south]):
        strip.alpha_composite(fr, (i * FW, 0))
    strip.save(OUT / f"{name}_4dir.png")
    strip8 = Image.new("RGBA", (FW * 8, FH), (0, 0, 0, 0))
    mapping = [0, 0, 1, 2, 2, 2, 3, 0]
    for i, src in enumerate(mapping):
        fr = strip.crop((src * FW, 0, (src + 1) * FW, FH))
        if i in (5, 6, 7):
            fr = fr.transpose(Image.FLIP_LEFT_RIGHT)
        strip8.alpha_composite(fr, (i * FW, 0))
    strip8.save(CHARS / f"npc_{name}_8dir.png")
    return sheet


def main() -> None:
    REF.mkdir(parents=True, exist_ok=True)
    required = {
        "gon": (REF / "gon_ref.png", True),
        "killua": (REF / "killua_ref.png", True),
        "kurapika": (REF / "kurapika_ref.png", False),
        "leorio": (REF / "leorio_ref.png", False),
        "hisoka": (REF / "hisoka_ref.png", False),
    }
    missing = [n for n, (p, _) in required.items() if not p.exists()]
    if missing:
        raise SystemExit(f"Missing refs under {REF}: {missing}")

    cast: dict[str, Image.Image] = {}
    for name, (path, gentle) in required.items():
        cast[name] = bake(Image.open(path), target_h=48, gentle=gentle)
        sheet = save_set(name, cast[name])
        print(f"  + baked {name} bbox={cast[name].getbbox()}")
        if name == "gon":
            sheet.save(CHARS / "player_lock_b.png")
            sheet.save(CHARS / "player_lock_b_hair_gon_01.png")
        elif name == "killua":
            sheet.save(CHARS / "player_lock_b_hair_killua_01.png")
        elif name == "kurapika":
            sheet.save(CHARS / "player_lock_b_hair_kurapika_01.png")
        elif name == "hisoka":
            sheet.save(CHARS / "player_lock_b_hair_hisoka_01.png")

    # Refresh modular hair overlays used by CharacterRenderer (double-prefix ids)
    PARTS.mkdir(parents=True, exist_ok=True)

    def extract_hair(south: Image.Image, pred, y_max: int = 28) -> Image.Image:
        hair = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
        sp = south.load()
        hp = hair.load()
        for y in range(0, y_max + 1):
            for x in range(FW):
                r, g, b, a = sp[x, y]
                if a < 40:
                    continue
                if pred(r, g, b):
                    hp[x, y] = (r, g, b, 255)
        return hair

    preds = {
        "hair_gon_01": (
            cast["gon"],
            lambda r, g, b: (r + g + b < 80) or (g > r + 10 and g > b and g > 40),
        ),
        "hair_killua_01": (
            cast["killua"],
            lambda r, g, b: r > 140 and g > 140 and b > 150 and abs(r - g) < 40,
        ),
        "hair_kurapika_01": (
            cast["kurapika"],
            lambda r, g, b: r > 160 and g > 120 and b < 140 and r >= g - 20,
        ),
        "hair_leorio_01": (cast["leorio"], lambda r, g, b: r + g + b < 90),
        "hair_hisoka_01": (
            cast["hisoka"],
            lambda r, g, b: r > 140 and g < 140 and b > 80 and r > g + 30,
        ),
    }
    for hid, (src, pred) in preds.items():
        hair = extract_hair(src, pred)
        east = hair.transpose(Image.FLIP_LEFT_RIGHT)
        sheet = Image.new("RGBA", (FW * 6, FH * 6), (0, 0, 0, 0))
        for r, fr in enumerate([hair, east, hair, hair, east, hair]):
            for c in range(6):
                sheet.alpha_composite(fr, (c * FW, r * FH))
        sheet.save(PARTS / f"hair_{hid}.png")
        hair.save(PARTS / f"hair_{hid}_south.png")

    # Preview
    art = Path("/opt/cursor/artifacts")
    if art.exists():
        scale = 5
        cell = 64 * scale
        pad = 10
        names = [(n.capitalize(), cast[n]) for n in ("gon", "killua", "kurapika", "leorio", "hisoka")]
        W = 5 * (cell + pad) + pad
        H = cell + 40
        canvas = Image.new("RGBA", (W, H), (18, 22, 30, 255))
        for i, (lab, im) in enumerate(names):
            x = pad + i * (cell + pad)
            canvas.alpha_composite(im.resize((cell, cell), Image.NEAREST), (x, 8))
            ImageDraw.Draw(canvas).text((x + 4, cell + 12), lab, fill=(230, 230, 240, 255))
            im.save(art / f"{lab.lower()}_south_64.png")
            im.resize((512, 512), Image.NEAREST).save(art / f"{lab.lower()}_south_x8.png")
        canvas.save(art / "lock_b_main_cast.png")
        canvas.save(art / "lock_b_hxh_cast_preview.png")
    print("[*] player anim sheets (6×10)…")
    import subprocess
    import sys

    anim = Path(__file__).with_name("generate_lock_b_player_anim_sheet.py")
    if anim.exists():
        subprocess.check_call([sys.executable, str(anim)])
    print("[DONE] baked HxH Lock B cast from refs")


if __name__ == "__main__":
    main()
