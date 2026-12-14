#!/usr/bin/env python3
"""Build Style Lock B player animation sheets (6×10 @ 64px = 384×640).

Layout matches Player.tscn AnimationPlayer:
  row0 idle_down, row1 idle_side, row2 idle_up,
  row3 walk_down, row4 walk_side, row5 walk_up,
  row6 attack_down, row7 attack_side, row8 attack_up,
  row9 death.

Player base = custom_hunter (NÃO o elenco HxH).
Anim offsets composite ON TOP of a full shifted foundation (no clear_rect seams).
"""
from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw
import numpy as np

ROOT = Path(__file__).resolve().parents[2]
CHARS = ROOT / "assets/sprites/characters"
PROC = CHARS / "lock_b/procedural"
PARTS = CHARS / "parts"
ART = Path("/opt/cursor/artifacts")
FW = FH = 64
COLS = 6
ROWS = 10


def load_south(name: str) -> Image.Image:
    path = PROC / f"{name}_south.png"
    if not path.exists():
        raise SystemExit(f"missing {path}")
    return Image.open(path).convert("RGBA")


def shift(im: Image.Image, dx: int = 0, dy: int = 0) -> Image.Image:
    out = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    out.alpha_composite(im, (dx, dy))
    return out


def opaque_bbox(im: Image.Image):
    arr = np.array(im)
    ys, xs = np.where(arr[:, :, 3] > 40)
    if len(xs) == 0:
        return None
    return int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1


def split_bands(im: Image.Image):
    box = opaque_bbox(im)
    if box is None:
        return 18, 36, 56
    _x0, y0, _x1, y1 = box
    h = max(1, y1 - y0)
    return y0 + int(h * 0.36), y0 + int(h * 0.66), y1


def idle_frames(base: Image.Image) -> list[Image.Image]:
    # Breathing + micro weight shift (combat-ready idle)
    return [
        shift(base, sway, dy)
        for dy, sway in [(0, 0), (-1, 0), (-2, 1), (-1, 1), (0, 0), (1, -1)]
    ]


def walk_frames(base: Image.Image) -> list[Image.Image]:
    _he, torso_end, feet = split_bands(base)
    frames = []
    steps = [
        {"bob": -2, "lean": -1, "l": -3, "r": 3},
        {"bob": -4, "lean": -2, "l": -4, "r": 4},
        {"bob": -2, "lean": -1, "l": -2, "r": 2},
        {"bob": -2, "lean": 1, "l": 3, "r": -3},
        {"bob": -4, "lean": 2, "l": 4, "r": -4},
        {"bob": -2, "lean": 1, "l": 2, "r": -2},
    ]
    for s in steps:
        fr = shift(base, s["lean"], s["bob"])
        mid = FW // 2
        left = base.crop((0, torso_end, mid, feet))
        right = base.crop((mid, torso_end, FW, feet))
        fr.alpha_composite(left, (s["lean"] + s["l"], torso_end + s["bob"]))
        fr.alpha_composite(right, (mid + s["lean"] + s["r"], torso_end + s["bob"]))
        frames.append(fr)
    return frames


def attack_frames(base: Image.Image) -> list[Image.Image]:
    head_end, torso_end, _ft = split_bands(base)
    frames = []
    specs = [
        {"dx": -3, "dy": 1, "arm": -3},   # wind-up
        {"dx": -1, "dy": 0, "arm": -1},
        {"dx": 3, "dy": -2, "arm": 5},    # strike
        {"dx": 5, "dy": -3, "arm": 8},    # impact
        {"dx": 2, "dy": -1, "arm": 3},    # recover
        {"dx": 0, "dy": 0, "arm": 0},
    ]
    for s in specs:
        fr = shift(base, s["dx"], s["dy"])
        arm = base.crop((FW // 2 - 6, head_end, FW - 1, torso_end + 6))
        fr.alpha_composite(arm, (FW // 2 - 6 + s["dx"] + s["arm"], head_end + s["dy"]))
        frames.append(fr)
    return frames


def death_frames(base: Image.Image) -> list[Image.Image]:
    frames = []
    for i, dy in enumerate([0, 2, 4, 6, 8, 10]):
        fr = shift(base, i, dy)
        if i >= 3:
            arr = np.array(fr)
            arr[:, :, 3] = (arr[:, :, 3].astype(np.float32) * (1 - 0.12 * i)).astype(np.uint8)
            fr = Image.fromarray(arr)
        frames.append(fr)
    return frames


def north_from_south(south: Image.Image) -> Image.Image:
    north = south.copy()
    head_end, _, _ = split_bands(south)
    p = north.load()
    for y in range(0, min(head_end + 1, FH)):
        for x in range(FW):
            r, g, b, a = p[x, y]
            if a < 40:
                continue
            # Hide face / front features when facing away
            if r > 150 and g > 110 and b > 90 and abs(r - g) < 90:
                p[x, y] = (max(20, r // 5), max(15, g // 5), max(12, b // 5), a)
    return north


def build_sheet(south: Image.Image) -> Image.Image:
    east = south.transpose(Image.FLIP_LEFT_RIGHT)
    north = north_from_south(south)
    rows_frames = [
        idle_frames(south),
        idle_frames(east),
        idle_frames(north),
        walk_frames(south),
        walk_frames(east),
        walk_frames(north),
        attack_frames(south),
        attack_frames(east),
        attack_frames(north),
        death_frames(south),
    ]
    sheet = Image.new("RGBA", (FW * COLS, FH * ROWS), (0, 0, 0, 0))
    for r, frames in enumerate(rows_frames):
        for c in range(COLS):
            sheet.alpha_composite(frames[c], (c * FW, r * FH))
    return sheet


def extract_hair_layer(south: Image.Image) -> Image.Image:
    head_end, _, _ = split_bands(south)
    base_hair = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    sp = south.load()
    hp = base_hair.load()
    for y in range(0, min(head_end + 4, FH)):
        for x in range(FW):
            r, g, b, a = sp[x, y]
            if a < 40:
                continue
            # Skip skin-ish pixels
            if r > 155 and g > 110 and b > 85 and abs(r - g) < 90 and (r + g) > (b + 80):
                continue
            hp[x, y] = (r, g, b, a)
    return base_hair


def body_without_hair(south: Image.Image) -> Image.Image:
    """Neutral body plate for modular overlay (hair removed / darkened)."""
    out = south.copy()
    head_end, _, _ = split_bands(south)
    p = out.load()
    for y in range(0, min(head_end + 2, FH)):
        for x in range(FW):
            r, g, b, a = p[x, y]
            if a < 40:
                continue
            # Keep skin; neutralize hair-ish browns/blacks above brow
            if y < head_end - 6 and not (r > 150 and g > 110 and b > 85 and abs(r - g) < 90):
                # flatten hair region toward scalp tone
                p[x, y] = (max(30, r // 6), max(24, g // 6), max(20, b // 6), a)
    return out


def preview_strip(sheet: Image.Image, row: int, path: Path, scale: int = 4) -> None:
    strip = sheet.crop((0, row * FH, FW * COLS, (row + 1) * FH))
    strip.resize((strip.size[0] * scale, strip.size[1] * scale), Image.NEAREST).save(path)


def main() -> None:
    custom = load_south("custom_hunter")
    player_sheet = build_sheet(custom)
    player_sheet.save(CHARS / "player_lock_b.png")
    player_sheet.save(PROC / "custom_hunter_sheet.png")
    print("wrote player_lock_b.png from custom_hunter", player_sheet.size)

    # Keep cast NPC sheets available (not player defaults)
    for name in ["gon", "killua", "kurapika", "hisoka", "leorio"]:
        if not (PROC / f"{name}_south.png").exists():
            continue
        south = load_south(name)
        sheet = build_sheet(south)
        sheet.save(PROC / f"{name}_sheet.png")
        if name == "gon":
            sheet.save(CHARS / "player_lock_b_hair_gon_01.png")
        elif name == "killua":
            sheet.save(CHARS / "player_lock_b_hair_killua_01.png")
        elif name == "kurapika":
            sheet.save(CHARS / "player_lock_b_hair_kurapika_01.png")
        elif name == "hisoka":
            sheet.save(CHARS / "player_lock_b_hair_hisoka_01.png")
        elif name == "leorio":
            sheet.save(CHARS / "player_lock_b_shirt_tank_01.png")
        print("wrote npc/variant sheet", name)

    PARTS.mkdir(parents=True, exist_ok=True)
    body_south = body_without_hair(custom)
    body_sheet = build_sheet(body_south)
    body_sheet.save(PARTS / "body_body_male_01.png")
    body_south.save(PARTS / "body_body_male_01_south.png")

    # Custom default hair part
    custom_hair = extract_hair_layer(custom)
    build_sheet(custom_hair).save(PARTS / "hair_hair_custom_01.png")
    custom_hair.save(PARTS / "hair_hair_custom_01_south.png")
    custom_hair.save(PARTS / "hair_custom_01_south.png")

    for hair_id, src_name in [
        ("hair_gon_01", "gon"),
        ("hair_killua_01", "killua"),
        ("hair_kurapika_01", "kurapika"),
        ("hair_leorio_01", "leorio"),
        ("hair_hisoka_01", "hisoka"),
    ]:
        if not (PROC / f"{src_name}_south.png").exists():
            continue
        south = load_south(src_name)
        base_hair = extract_hair_layer(south)
        build_sheet(base_hair).save(PARTS / f"hair_{hair_id}.png")
        base_hair.save(PARTS / f"hair_{hair_id}_south.png")

    ART.mkdir(parents=True, exist_ok=True)
    preview_strip(player_sheet, 0, ART / "player_anim_idle_down.png")
    preview_strip(player_sheet, 3, ART / "player_anim_walk_down.png")
    preview_strip(player_sheet, 6, ART / "player_anim_attack_down.png")
    custom.resize((512, 512), Image.NEAREST).save(ART / "custom_hunter_south_x8.png")
    collage = Image.new("RGBA", (64 * 6 * 3, 64 * 3 * 3), (18, 22, 30, 255))
    for i, row in enumerate([0, 3, 6]):
        strip = player_sheet.crop((0, row * FH, FW * COLS, (row + 1) * FH))
        big = strip.resize((strip.size[0] * 3, strip.size[1] * 3), Image.NEAREST)
        collage.alpha_composite(big, (0, i * 64 * 3))
        ImageDraw.Draw(collage).text(
            (4, i * 64 * 3 + 4),
            ["IDLE", "WALK", "ATTACK"][i],
            fill=(240, 240, 245, 255),
        )
    collage.save(ART / "player_anim_collage.png")

    # Creator layout mock (categories | options | preview)
    layout = Image.new("RGBA", (960, 420), (14, 20, 28, 255))
    d = ImageDraw.Draw(layout)
    d.rectangle([8, 8, 140, 412], outline=(80, 160, 200, 255), width=2)
    d.rectangle([148, 8, 430, 412], outline=(200, 170, 60, 255), width=2)
    d.rectangle([438, 8, 952, 412], outline=(60, 180, 160, 255), width=2)
    d.text((20, 16), "CATEGORIAS", fill=(180, 210, 240, 255))
    for i, lab in enumerate(["Cabelo", "Olhos", "Roupa", "Calça", "Acessório", "Cores"]):
        y = 48 + i * 36
        fill = (40, 90, 70, 255) if i == 0 else (28, 40, 52, 255)
        d.rectangle([18, y, 130, y + 28], fill=fill, outline=(100, 140, 170, 255))
        d.text((26, y + 8), lab, fill=(230, 240, 250, 255))
    d.text((160, 16), "OPCOES (Tipo 1..N)", fill=(240, 200, 80, 255))
    for i, lab in enumerate(["✓ Tipo 1 — Camada Assimétrica", "  Tipo 2 — Rabo Marcial", "  Tipo 3 — Volume Urbano", "  Tipo 4 — Espetado Alto"]):
        y = 50 + i * 28
        d.rectangle([160, y, 420, y + 24], fill=(30, 48, 60, 255), outline=(90, 120, 140, 255))
        d.text((168, y + 6), lab, fill=(220, 235, 245, 255))
    d.text((450, 16), "PREVIEW VIVO", fill=(120, 220, 210, 255))
    preview = custom.resize((256, 256), Image.NEAREST)
    layout.alpha_composite(preview, (560, 80))
    layout.save(ART / "creator_xenoverse_layout_mock.png")

    print("[DONE] Lock B player anim sheets (custom_hunter)")


if __name__ == "__main__":
    main()
