#!/usr/bin/env python3
"""Build Style Lock B player animation sheets (6×10 @ 64px = 384×640).

Layout matches Player.tscn AnimationPlayer:
  row0 idle_down, row1 idle_side, row2 idle_up,
  row3 walk_down, row4 walk_side, row5 walk_up,
  row6 attack_down, row7 attack_side, row8 attack_up,
  row9 death.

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
    return [shift(base, sway, dy) for dy, sway in [(0, 0), (-1, 1), (-2, 1), (-1, 0), (0, -1), (1, 0)]]


def walk_frames(base: Image.Image) -> list[Image.Image]:
    _he, torso_end, feet = split_bands(base)
    frames = []
    steps = [
        {"bob": -2, "lean": -1, "l": -2, "r": 2},
        {"bob": -3, "lean": -2, "l": -3, "r": 3},
        {"bob": -1, "lean": -1, "l": -1, "r": 1},
        {"bob": -2, "lean": 1, "l": 2, "r": -2},
        {"bob": -3, "lean": 2, "l": 3, "r": -3},
        {"bob": -1, "lean": 1, "l": 1, "r": -1},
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
        {"dx": -2, "dy": 0, "arm": -2},
        {"dx": 2, "dy": -1, "arm": 3},
        {"dx": 4, "dy": -2, "arm": 6},
        {"dx": 3, "dy": -1, "arm": 4},
        {"dx": 1, "dy": 0, "arm": 2},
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
    for i, dy in enumerate([0, 2, 4, 6, 8, 9]):
        fr = shift(base, i, dy)
        if i >= 3:
            arr = np.array(fr)
            arr[:, :, 3] = (arr[:, :, 3].astype(np.float32) * (1 - 0.1 * i)).astype(np.uint8)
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
            if r > 170 and g > 130 and b > 100 and abs(r - g) < 80:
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


def recolor_neutral_hunter(im: Image.Image) -> Image.Image:
    out = im.copy()
    p = out.load()
    for y in range(FH):
        for x in range(FW):
            r, g, b, a = p[x, y]
            if a < 40:
                continue
            if g > r + 15 and g > b and g > 50:
                p[x, y] = (55 + r // 8, 75 + g // 10, 95 + b // 8, a)
            elif r > 140 and g < 90 and b < 90:
                p[x, y] = (90, 95, 110, a)
    return out


def preview_strip(sheet: Image.Image, row: int, path: Path, scale: int = 4) -> None:
    strip = sheet.crop((0, row * FH, FW * COLS, (row + 1) * FH))
    strip.resize((strip.size[0] * scale, strip.size[1] * scale), Image.NEAREST).save(path)


def main() -> None:
    gon = load_south("gon")
    player_sheet = build_sheet(gon)
    player_sheet.save(CHARS / "player_lock_b.png")
    player_sheet.save(CHARS / "player_lock_b_hair_gon_01.png")
    player_sheet.save(PROC / "gon_sheet.png")
    print("wrote player_lock_b.png", player_sheet.size)

    for name, alias in [
        ("killua", "player_lock_b_hair_killua_01.png"),
        ("kurapika", "player_lock_b_hair_kurapika_01.png"),
        ("hisoka", "player_lock_b_hair_hisoka_01.png"),
        ("leorio", "player_lock_b_shirt_tank_01.png"),
    ]:
        south = load_south(name)
        sheet = build_sheet(south)
        sheet.save(CHARS / alias)
        sheet.save(PROC / f"{name}_sheet.png")
        print("wrote", alias)

    neutral = recolor_neutral_hunter(gon)
    body_sheet = build_sheet(neutral)
    PARTS.mkdir(parents=True, exist_ok=True)
    body_sheet.save(PARTS / "body_body_male_01.png")
    neutral.save(PARTS / "body_body_male_01_south.png")

    for hair_id, src_name in [
        ("hair_gon_01", "gon"),
        ("hair_killua_01", "killua"),
        ("hair_kurapika_01", "kurapika"),
        ("hair_leorio_01", "leorio"),
        ("hair_hisoka_01", "hisoka"),
    ]:
        south = load_south(src_name)
        head_end, _, _ = split_bands(south)
        base_hair = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
        sp = south.load()
        hp = base_hair.load()
        for y in range(0, min(head_end + 4, FH)):
            for x in range(FW):
                r, g, b, a = sp[x, y]
                if a < 40:
                    continue
                if r > 175 and g > 130 and b > 100 and abs(r - g) < 80:
                    continue
                hp[x, y] = (r, g, b, a)
        build_sheet(base_hair).save(PARTS / f"hair_{hair_id}.png")
        base_hair.save(PARTS / f"hair_{hair_id}_south.png")

    if ART.exists():
        preview_strip(player_sheet, 0, ART / "player_anim_idle_down.png")
        preview_strip(player_sheet, 3, ART / "player_anim_walk_down.png")
        preview_strip(player_sheet, 6, ART / "player_anim_attack_down.png")
        gon.resize((512, 512), Image.NEAREST).save(ART / "player_main_character_x8.png")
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

    print("[DONE] Lock B player anim sheets")


if __name__ == "__main__":
    main()
