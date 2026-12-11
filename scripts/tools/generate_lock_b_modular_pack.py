#!/usr/bin/env python3
"""Procedural Style Lock B — anime-faithful HxH cast (NO PixelLab).

Design goals (from user ref + HxH silhouette language):
  - Unique hair silhouettes per character (not generic spikes)
  - Combat-ready south stance (bent knees, fists forward)
  - Proportional anime eyes (~3x3), not oversized boxes
  - 64x64, ~44-48px tall, feet Y=56, 1px outline, 3-tone ramps
"""

from __future__ import annotations

from pathlib import Path
from typing import Callable, Iterable

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
PARTS = ROOT / "assets" / "sprites" / "characters" / "parts"
OUT_PROC = ROOT / "assets" / "sprites" / "characters" / "lock_b" / "procedural"
CHARS = ROOT / "assets" / "sprites" / "characters"

FW = FH = 64
CX = 32
FEET_Y = 56
COLS = 6
ROWS = 6

OUTLINE = (10, 8, 12, 255)
SHADOW = (12, 14, 22, 110)

HAIR_N = (110, 110, 116, 255)
HAIR_S = (58, 58, 64, 255)
HAIR_H = (175, 175, 182, 255)
CLOTH_N = (128, 128, 136, 255)
CLOTH_S = (72, 72, 82, 255)
CLOTH_H = (188, 188, 196, 255)
SKIN_N = (236, 194, 156, 255)
SKIN_S = (186, 134, 98, 255)
SKIN_H = (252, 226, 200, 255)
EYE_WHITE = (250, 252, 255, 255)
EYE_IRIS_N = (90, 100, 130, 255)
EYE_PUPIL = (18, 16, 22, 255)
EYE_HL = (255, 255, 255, 255)
SHOE_N = (42, 42, 48, 255)
SHOE_S = (22, 22, 28, 255)
SHOE_H = (70, 70, 78, 255)
TRIM_ORANGE = (230, 110, 55, 255)
TRIM_ORANGE_S = (170, 70, 30, 255)


def blank() -> Image.Image:
    return Image.new("RGBA", (FW, FH), (0, 0, 0, 0))


def px(img: Image.Image, x: int, y: int, c) -> None:
    if 0 <= x < FW and 0 <= y < FH and c is not None:
        img.putpixel((x, y), c)


def rect(img: Image.Image, x1: int, y1: int, x2: int, y2: int, c) -> None:
    if x1 > x2:
        x1, x2 = x2, x1
    if y1 > y2:
        y1, y2 = y2, y1
    for y in range(y1, y2 + 1):
        for x in range(x1, x2 + 1):
            px(img, x, y, c)


def shade(base: tuple, factor: float) -> tuple:
    r, g, b, a = base
    return (
        max(0, min(255, int(r * factor))),
        max(0, min(255, int(g * factor))),
        max(0, min(255, int(b * factor))),
        a,
    )


def dots(img: Image.Image, pts: Iterable[tuple[int, int]], c) -> None:
    for x, y in pts:
        px(img, x, y, c)


def draw_shadow(img: Image.Image, cx: int = CX) -> None:
    for x in range(cx - 9, cx + 10):
        px(img, x, FEET_Y, SHADOW)
    for x in range(cx - 7, cx + 8):
        px(img, x, FEET_Y - 1, SHADOW)


def draw_body_skin(img: Image.Image, facing: str, skin_n=SKIN_N, skin_s=SKIN_S, skin_h=SKIN_H) -> None:
    """Combat-ready body: bent knees, fists forward (south), readable limbs."""
    back = facing == "north"
    profile = facing in ("east", "west")
    side = 1 if facing == "east" else (-1 if facing == "west" else 0)

    if profile:
        lx = CX + side
        # bent leg silhouette
        rect(img, lx - 3, 43, lx + 3, 48, skin_n)  # thigh
        rect(img, lx - 2 + side, 48, lx + 3 + side, 53, skin_n)  # shin forward
        rect(img, lx - 3, 43, lx - 3, 48, skin_s)
        # torso angled
        rect(img, lx - 4, 33, lx + 4, 43, skin_n)
        rect(img, lx - 4, 33, lx - 4, 43, skin_s)
        # lead arm / fist
        rect(img, lx + side * 4, 36, lx + side * 6, 42, skin_n)
        rect(img, lx + side * 5, 42, lx + side * 7, 46, skin_n)  # fist
        # head
        rect(img, lx - 3, 19, lx + 5, 31, skin_n)
        rect(img, lx - 3, 19, lx - 3, 31, skin_s)
        rect(img, lx + 5, 20, lx + 5, 29, skin_h)
        px(img, lx + 3 * side, 27, skin_h)
        px(img, lx + 2 * side, 29, skin_s)
        rect(img, lx - 1, 31, lx + 2, 33, skin_n)  # neck
        return

    # --- SOUTH / NORTH combat idle ---
    ox = side
    # Legs: wide bent stance
    # left thigh out, shin in
    rect(img, CX - 8 + ox, 42, CX - 3 + ox, 48, skin_n)
    rect(img, CX - 7 + ox, 48, CX - 2 + ox, 53, skin_n)
    rect(img, CX - 8 + ox, 42, CX - 8 + ox, 48, skin_s)
    # right
    rect(img, CX + 3 + ox, 42, CX + 8 + ox, 48, skin_n)
    rect(img, CX + 2 + ox, 48, CX + 7 + ox, 53, skin_n)
    rect(img, CX + 8 + ox, 42, CX + 8 + ox, 47, skin_h)
    px(img, CX - 5 + ox, 46, skin_s)
    px(img, CX + 5 + ox, 46, skin_s)
    px(img, CX + ox, 42, OUTLINE)

    # Torso (compact)
    rect(img, CX - 6 + ox, 33, CX + 6 + ox, 43, skin_n)
    rect(img, CX - 6 + ox, 33, CX - 6 + ox, 43, skin_s)
    rect(img, CX + 6 + ox, 33, CX + 6 + ox, 42, skin_h)
    if not back:
        px(img, CX - 2 + ox, 35, skin_h)
        px(img, CX + 2 + ox, 35, skin_h)

    # Arms + fists forward (combat)
    if not back:
        # upper arms from shoulders inward/forward
        rect(img, CX - 8 + ox, 34, CX - 6 + ox, 40, skin_n)
        rect(img, CX + 6 + ox, 34, CX + 8 + ox, 40, skin_n)
        # forearms toward center
        rect(img, CX - 6 + ox, 39, CX - 2 + ox, 43, skin_n)
        rect(img, CX + 2 + ox, 39, CX + 6 + ox, 43, skin_n)
        # fists in front of belly
        rect(img, CX - 4 + ox, 42, CX - 1 + ox, 46, skin_n)
        rect(img, CX + 1 + ox, 42, CX + 4 + ox, 46, skin_n)
        px(img, CX - 4 + ox, 43, skin_s)
        px(img, CX + 4 + ox, 43, skin_h)
        # knuckle hints
        px(img, CX - 2 + ox, 42, skin_h)
        px(img, CX + 2 + ox, 42, skin_h)
    else:
        rect(img, CX - 8 + ox, 34, CX - 6 + ox, 44, skin_s)
        rect(img, CX + 6 + ox, 34, CX + 8 + ox, 44, skin_s)

    # Neck
    rect(img, CX - 2 + ox, 31, CX + 2 + ox, 33, skin_n if not back else skin_s)

    # Head — proportional (not giant chibi blob)
    if back:
        rect(img, CX - 6 + ox, 19, CX + 6 + ox, 31, skin_s)
        rect(img, CX - 5 + ox, 17, CX + 5 + ox, 18, skin_s)
    else:
        rect(img, CX - 6 + ox, 19, CX + 6 + ox, 31, skin_n)
        rect(img, CX - 5 + ox, 17, CX + 5 + ox, 18, skin_n)
        rect(img, CX - 4 + ox, 16, CX + 4 + ox, 16, skin_h)
        rect(img, CX - 6 + ox, 19, CX - 6 + ox, 30, skin_s)
        rect(img, CX + 6 + ox, 19, CX + 6 + ox, 29, skin_h)
        # jaw
        px(img, CX - 5 + ox, 31, skin_s)
        px(img, CX + 5 + ox, 31, skin_s)
        rect(img, CX - 3 + ox, 31, CX + 3 + ox, 32, skin_n)
        # cheeks / nose / mouth (subtle)
        px(img, CX - 3 + ox, 27, skin_h)
        px(img, CX + 3 + ox, 27, skin_h)
        px(img, CX + ox, 28, skin_s)
        px(img, CX - 1 + ox, 30, skin_s)
        px(img, CX + ox, 30, shade(skin_s, 0.9))
        px(img, CX + 1 + ox, 30, skin_s)
        # ears
        px(img, CX - 7 + ox, 24, skin_n)
        px(img, CX - 7 + ox, 25, skin_s)
        px(img, CX + 7 + ox, 24, skin_n)
        px(img, CX + 7 + ox, 25, skin_h)


def draw_eyes(
    img: Image.Image,
    facing: str,
    style: str = "eyes_01",
    iris: tuple = EYE_IRIS_N,
) -> None:
    """Proportional anime eyes (~3x3), readable but not oversized."""
    if facing == "north":
        return
    iris_s = shade(iris, 0.6)
    iris_h = shade(iris, 1.15)
    profile = facing in ("east", "west")
    side = 1 if facing == "east" else (-1 if facing == "west" else 0)

    def one_eye(ex: int, ey: int, *, narrow: bool = False, wide: bool = False) -> None:
        # 3 wide x 3 tall core
        w = 1 if narrow else 1
        # lid
        for x in range(ex - 2, ex + 3):
            px(img, x, ey, OUTLINE)
        # sclera + iris
        rect(img, ex - 1, ey + 1, ex + 1, ey + 2, EYE_WHITE)
        px(img, ex, ey + 1, iris_h)
        px(img, ex, ey + 2, iris)
        px(img, ex, ey + 2, EYE_PUPIL)
        if wide:
            px(img, ex - 1, ey + 2, iris)
            px(img, ex + 1, ey + 2, iris_s)
        px(img, ex - 1, ey + 1, EYE_HL)
        # lower
        px(img, ex - 1, ey + 3, iris_s)
        px(img, ex, ey + 3, iris_s)
        px(img, ex + 1, ey + 3, iris_s)

    if profile:
        one_eye(CX + side * 3, 24, wide=style in ("eyes_wide", "eyes_scar"))
        if style == "eyes_scar":
            px(img, CX + side * 4, 24, (200, 40, 55, 255))
        return

    ox = side
    ey = 24
    if style == "eyes_wide":
        one_eye(CX - 3 + ox, ey, wide=True)
        one_eye(CX + 3 + ox, ey, wide=True)
    elif style == "eyes_scar":
        one_eye(CX - 3 + ox, ey, wide=True)
        one_eye(CX + 3 + ox, ey, wide=True)
        px(img, CX + 5 + ox, ey + 1, (210, 40, 55, 255))
        px(img, CX - 5 + ox, ey + 1, (210, 40, 55, 255))
    elif style == "eyes_dot":
        one_eye(CX - 3 + ox, ey + 1, narrow=True)
        one_eye(CX + 3 + ox, ey + 1, narrow=True)
    else:
        one_eye(CX - 3 + ox, ey)
        one_eye(CX + 3 + ox, ey)


def _fill_mask(img: Image.Image, mask: list[str], origin_x: int, origin_y: int, hn, hs, hh) -> None:
    """Draw hair from ASCII mask: #=mid, @=shadow, *=highlight, .=skip."""
    for row, line in enumerate(mask):
        for col, ch in enumerate(line):
            if ch == " " or ch == ".":
                continue
            c = hn if ch == "#" else (hs if ch == "@" else (hh if ch == "*" else hn))
            px(img, origin_x + col, origin_y + row, c)


def draw_hair(img: Image.Image, facing: str, style: str, hn=HAIR_N, hs=HAIR_S, hh=HAIR_H) -> None:
    """Unique anime silhouettes — each style is hand-authored, not generic spikes."""
    back = facing == "north"
    profile = facing in ("east", "west")
    side = 1 if facing == "east" else (-1 if facing == "west" else 0)

    if style in ("hair_bald_01", "none"):
        return

    # --- GON: tall narrow vertical "cactus" spikes (anime signature) ---
    if style == "hair_gon_01":
        if back:
            mask = [
                ".....*#*.....",
                "...*#####*...",
                "..@#######@..",
                ".@#########@.",
                ".###########.",
                "@###########@",
                "#############",
                "#############",
                ".###########.",
                "..#########..",
            ]
            _fill_mask(img, mask, CX - 6, 8, hn, hs, hh)
            return
        if profile:
            mask = [
                "..*#*...",
                ".*###*..",
                "@#####*.",
                "#######@",
                "########",
                ".#######",
                "..#####.",
                "...@##..",
            ]
            _fill_mask(img, mask, CX - 2 + side * 2, 10, hn, hs, hh)
            return
        # south — tall center column spikes, unequal heights
        mask = [
            "......*......",
            ".....*#*.....",
            "....*###*....",
            "...*#####*...",
            "..@##*#*##@..",
            ".@#########@.",
            ".###########.",
            "@#####@#####@",
            "#############",
            ".###########.",
            "..###...###..",  # side locks only — forehead open for eyes
            ".@#.......#@.",
        ]
        _fill_mask(img, mask, CX - 6, 7, hn, hs, hh)
        return

    # --- KILLUA: wide messy silver mane, spreads sideways + jagged fringe ---
    if style == "hair_killua_01":
        if back:
            mask = [
                "..*#####*..",
                ".*#######*.",
                "@#########@",
                "###########",
                "###########",
                ".#########.",
                "..#######..",
            ]
            _fill_mask(img, mask, CX - 5, 10, hn, hs, hh)
            return
        if profile:
            mask = [
                ".*####*.",
                "@######*",
                "########",
                "*#######",
                ".######@",
                "..####*.",
                "...##@..",
            ]
            _fill_mask(img, mask, CX - 1 + side, 11, hn, hs, hh)
            return
        # south — wider than tall, chaotic side spikes, asymmetric
        mask = [
            "..*..#..*..#.",
            ".*##*##*###*.",
            "@############@",
            "*#####@######*",
            "##############",
            ".############.",
            "..####..####..",
            ".@##......##@.",
            "*#..........#*",
        ]
        _fill_mask(img, mask, CX - 7, 10, hn, hs, hh)
        # extra outer jagged tips
        dots(img, [(CX - 9, 14), (CX - 9, 15), (CX + 9, 13), (CX + 9, 14), (CX + 10, 15)], hn)
        dots(img, [(CX - 9, 16), (CX + 10, 16)], hs)
        return

    # --- KURAPIKA: neat golden bob, center-part feel, cheek strands ---
    if style == "hair_kurapika_01":
        if profile:
            mask = [
                ".*####*.",
                "@######*",
                "########",
                ".######@",
                "..####*.",
                "...##@..",
                "....#...",
            ]
            _fill_mask(img, mask, CX - 1 + side, 12, hn, hs, hh)
            return
        mask = [
            "..*######*..",
            ".*########*.",
            "@##########@",
            "############",
            ".##########.",
            "..###..###..",
            ".@#......#@.",
            "*#........#*",
            "@..........@",
        ]
        ox = 0 if not profile else side
        _fill_mask(img, mask, CX - 6 + ox, 11, hn, hs, hh)
        if back:
            # fuller back bob
            rect(img, CX - 6, 18, CX + 6, 28, hn)
        return

    # --- LEORIO: short dark with slight front pompadour peak ---
    if style == "hair_leorio_01":
        mask = [
            "...*####*...",
            "..*######*..",
            ".@########@.",
            ".##########.",
            "..########..",
            "...######...",
            "....####....",
        ]
        _fill_mask(img, mask, CX - 6, 13, hn, hs, hh)
        # pompadour lift
        dots(img, [(CX, 12), (CX - 1, 12), (CX + 1, 12), (CX, 11)], hh)
        if not back and not profile:
            dots(img, [(CX - 5, 20), (CX + 5, 20)], hs)
        return

    # --- PONYTAIL: martial top + long tail ---
    if style == "hair_ponytail_01":
        mask = [
            "...*####*...",
            "..########..",
            ".@########@.",
            "..########..",
            "...######...",
        ]
        _fill_mask(img, mask, CX - 6, 13, hn, hs, hh)
        rect(img, CX - 2, 22, CX + 2, 40, hn)
        rect(img, CX - 2, 22, CX - 2, 40, hs)
        rect(img, CX + 2, 22, CX + 2, 39, hh)
        rect(img, CX - 3, 38, CX + 3, 45, hn)
        return

    # --- AFRO: round volume ---
    if style == "hair_afro_01":
        for dy in range(0, 13):
            w = 8 - abs(dy - 6) // 2
            c = hh if dy < 3 else (hs if dy > 9 else hn)
            rect(img, CX - w, 11 + dy, CX + w, 11 + dy, c)
        return

    # --- HISOKA: gelled forward sweep, side volume, theatrical ---
    if style == "hair_hisoka_01":
        if profile:
            mask = [
                "..*##*..",
                ".*####*.",
                "@######*",
                "########",
                "*######@",
                ".#####*.",
                "..###@..",
            ]
            _fill_mask(img, mask, CX - 1 + side, 11, hn, hs, hh)
            return
        # sweep toward viewer-right, bangs over one eye area lightly
        mask = [
            ".....*##*....",
            "...*######*..",
            "..@########*.",
            ".*##########@",
            "@######@#####",
            ".#####..#####",
            "..###....###*",
            "...#......##.",
        ]
        _fill_mask(img, mask, CX - 6, 10, hn, hs, hh)
        # gel tip curl
        dots(img, [(CX + 7, 12), (CX + 8, 13), (CX + 8, 14)], hh)
        return

    # default short
    rect(img, CX - 5, 14, CX + 5, 22, hn)


def draw_shirt(img: Image.Image, facing: str, style: str, cn=CLOTH_N, cs=CLOTH_S, ch=CLOTH_H) -> None:
    back = facing == "north"
    profile = facing in ("east", "west")
    side = 1 if facing == "east" else (-1 if facing == "west" else 0)

    def torso(pad: int = 0):
        if profile:
            tx = CX + side
            rect(img, tx - 4 - pad, 33, tx + 4 + pad, 43, cn)
            rect(img, tx - 4 - pad, 33, tx - 4 - pad, 43, cs)
            rect(img, tx + 4 + pad, 33, tx + 4 + pad, 42, ch)
        else:
            ox = side
            rect(img, CX - 6 - pad + ox, 33, CX + 6 + pad + ox, 43, cn)
            rect(img, CX - 6 - pad + ox, 33, CX - 6 - pad + ox, 43, cs)
            rect(img, CX + 6 + pad + ox, 33, CX + 6 + pad + ox, 42, ch)

    if style == "shirt_hunter_01":
        torso(0)
        if not profile and not back:
            ox = side
            # sleeves short
            rect(img, CX - 8 + ox, 34, CX - 7 + ox, 40, cn)
            rect(img, CX + 7 + ox, 34, CX + 8 + ox, 40, cn)
            # orange collar
            for x in range(CX - 2 + ox, CX + 3 + ox):
                px(img, x, 33, TRIM_ORANGE)
            px(img, CX + ox, 34, TRIM_ORANGE)
            px(img, CX + ox, 35, TRIM_ORANGE_S)
            px(img, CX - 8 + ox, 40, TRIM_ORANGE)
            px(img, CX + 8 + ox, 40, TRIM_ORANGE)
        elif profile:
            tx = CX + side
            px(img, tx, 33, TRIM_ORANGE)
            px(img, tx + side, 34, TRIM_ORANGE_S)

    elif style == "shirt_tank_01":
        # Killua: white outer + navy window
        torso(0)
        if not profile and not back:
            ox = side
            rect(img, CX - 2 + ox, 33, CX + 2 + ox, 36, cs)
            rect(img, CX - 7 + ox, 35, CX - 6 + ox, 41, cs)
            rect(img, CX + 6 + ox, 35, CX + 7 + ox, 41, cs)
            px(img, CX - 8 + ox, 34, ch)
            px(img, CX + 8 + ox, 34, ch)

    elif style == "shirt_suit_01":
        torso(1)
        if not profile and not back:
            ox = side
            px(img, CX + ox, 34, (35, 38, 55, 255))
            px(img, CX + ox, 35, (25, 28, 42, 255))
            px(img, CX + ox, 36, (45, 48, 70, 255))
            px(img, CX - 3 + ox, 33, ch)
            px(img, CX + 3 + ox, 33, ch)

    elif style == "shirt_tabard_01":
        torso(1)
        if profile:
            tx = CX + side
            rect(img, tx - 1, 34, tx + 1, 43, ch)
        else:
            ox = side
            rect(img, CX - 3 + ox, 33, CX + 3 + ox, 43, ch)

    elif style == "shirt_hoodie_01":
        torso(1)
        if not profile:
            ox = side
            rect(img, CX - 4 + ox, 30, CX + 4 + ox, 33, cs)

    elif style == "shirt_dark_01":
        torso(0)
        if not profile:
            ox = side
            rect(img, CX - 8 + ox, 34, CX - 7 + ox, 41, cs)
            rect(img, CX + 7 + ox, 34, CX + 8 + ox, 41, cs)
    else:
        torso(0)


def draw_pants(img: Image.Image, facing: str, style: str, cn=CLOTH_N, cs=CLOTH_S, ch=CLOTH_H) -> None:
    profile = facing in ("east", "west")
    side = 1 if facing == "east" else (-1 if facing == "west" else 0)
    long_pants = style in ("pants_suit_01", "pants_combat_01", "pants_white_01")
    y2 = 52 if long_pants else 49
    if profile:
        lx = CX + side
        rect(img, lx - 3, 42, lx + 3, y2, cn)
        rect(img, lx - 3, 42, lx - 3, y2, cs)
        return
    # match combat bent legs
    rect(img, CX - 8, 42, CX - 3, mini(y2, 48), cn)
    rect(img, CX + 3, 42, CX + 8, mini(y2, 48), cn)
    if long_pants:
        rect(img, CX - 7, 48, CX - 2, y2, cn)
        rect(img, CX + 2, 48, CX + 7, y2, cn)
    else:
        rect(img, CX - 7, 48, CX - 2, 49, cn)
        rect(img, CX + 2, 48, CX + 7, 49, cn)
    px(img, CX, 42, OUTLINE)
    px(img, CX - 8, 44, cs)
    px(img, CX + 8, 44, ch)


def mini(a, b):
    return a if a < b else b


def draw_shoes(
    img: Image.Image,
    facing: str,
    style: str = "shoes_boots_01",
    sn=SHOE_N,
    ss=SHOE_S,
    sh=SHOE_H,
) -> None:
    profile = facing in ("east", "west")
    side = 1 if facing == "east" else (-1 if facing == "west" else 0)
    if profile:
        lx = CX + side
        rect(img, lx - 2 + side, 52, lx + 4 + side, 55, sn)
        rect(img, lx - 2 + side, 55, lx + 4 + side, 55, OUTLINE)
        return
    rect(img, CX - 7, 52, CX - 2, 55, sn)
    rect(img, CX + 2, 52, CX + 7, 55, sn)
    rect(img, CX - 7, 55, CX - 2, 55, OUTLINE)
    rect(img, CX + 2, 55, CX + 7, 55, OUTLINE)
    rect(img, CX - 6, 54, CX - 3, 54, sh)
    rect(img, CX + 3, 54, CX + 6, 54, sh)


def draw_accessory(img: Image.Image, facing: str, style: str) -> None:
    if style in ("none", "", "accessory_none"):
        return
    if facing == "north":
        return
    if style == "acc_hunter_license" and facing == "south":
        rect(img, CX + 3, 36, CX + 6, 39, (230, 200, 60, 255))
        px(img, CX + 4, 37, (255, 240, 140, 255))
    elif style == "acc_sunglasses_01":
        if facing in ("east", "west"):
            sx = CX + (3 if facing == "east" else -3)
            rect(img, sx - 1, 24, sx + 1, 26, (20, 20, 26, 255))
        else:
            rect(img, CX - 4, 24, CX - 1, 26, (20, 20, 26, 255))
            rect(img, CX + 1, 24, CX + 4, 26, (20, 20, 26, 255))
            px(img, CX, 25, (50, 50, 60, 255))
    elif style == "acc_earring_kurta" and facing == "south":
        px(img, CX + 7, 26, (220, 50, 60, 255))
        px(img, CX + 7, 27, (180, 30, 40, 255))
    elif style == "acc_bandage_face" and facing == "south":
        # Hisoka-ish marks if bandage id reused; keep bandage
        rect(img, CX + 3, 26, CX + 5, 27, (235, 220, 200, 255))
        # star / teardrop accents
        px(img, CX - 5, 28, (220, 40, 60, 255))
        px(img, CX + 5, 28, (40, 160, 200, 255))


def outline_sprite(img: Image.Image) -> None:
    src = img.copy()
    for y in range(FH):
        for x in range(FW):
            if src.getpixel((x, y))[3] < 128:
                continue
            for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < FW and 0 <= ny < FH and src.getpixel((nx, ny))[3] < 128:
                    px(img, nx, ny, OUTLINE)


def compose_full(
    facing: str,
    *,
    hair="hair_gon_01",
    eyes="eyes_01",
    shirt="shirt_hunter_01",
    pants="pants_hunter_01",
    shoes="shoes_boots_01",
    accessory="none",
    skin=(SKIN_N, SKIN_S, SKIN_H),
    hair_c=(HAIR_N, HAIR_S, HAIR_H),
    shirt_c=(CLOTH_N, CLOTH_S, CLOTH_H),
    pants_c=(CLOTH_N, CLOTH_S, CLOTH_H),
    eye_iris=None,
    with_outline: bool = True,
) -> Image.Image:
    img = blank()
    draw_shadow(img)
    draw_body_skin(img, facing, *skin)
    draw_pants(img, facing, pants, *pants_c)
    if shirt == "shirt_hunter_01" and pants == "pants_hunter_01":
        draw_shoes(img, facing, shoes, sn=(36, 110, 55, 255), ss=(20, 70, 35, 255), sh=(90, 170, 100, 255))
    else:
        draw_shoes(img, facing, shoes)
    draw_shirt(img, facing, shirt, *shirt_c)
    iris = eye_iris if eye_iris is not None else EYE_IRIS_N
    if eyes == "eyes_scar" and eye_iris is None:
        iris = (200, 45, 55, 255)
    elif eyes == "eyes_wide" and eye_iris is None:
        iris = (70, 120, 210, 255)
    draw_eyes(img, facing, eyes, iris=iris)
    draw_hair(img, facing, hair, *hair_c)
    draw_accessory(img, facing, accessory)
    if with_outline:
        outline_sprite(img)
    return img


def sheet_from_facings(facings: dict[str, Image.Image]) -> Image.Image:
    sheet = Image.new("RGBA", (FW * COLS, FH * ROWS), (0, 0, 0, 0))
    order = [facings["south"], facings["east"], facings["north"], facings["south"], facings["east"], facings["north"]]
    for row, fr in enumerate(order):
        for col in range(COLS):
            sheet.alpha_composite(fr, (col * FW, row * FH))
    return sheet


def part_sheet(draw_fn: Callable[[Image.Image, str], None]):
    facings = {}
    for d in ("south", "east", "north", "west"):
        img = blank()
        draw_fn(img, d)
        facings[d] = img
    return sheet_from_facings(facings), facings


def recolor_tuple(rgb: tuple[int, int, int], n: tuple, s: tuple, h: tuple) -> tuple:
    return (
        shade((*rgb, 255), 1.0)[:3] + (255,),
        shade((*rgb, 255), 0.65)[:3] + (255,),
        shade((*[min(255, int(c * 1.15)) for c in rgb], 255), 1.0)[:3] + (255,),
    )


def rgb(hex_or_tuple):
    if isinstance(hex_or_tuple, tuple):
        return hex_or_tuple
    h = hex_or_tuple.lstrip("#")
    return tuple(int(h[i : i + 2], 16) for i in (0, 2, 4))


PRESETS = {
    "gon": dict(
        hair="hair_gon_01",
        eyes="eyes_01",
        shirt="shirt_hunter_01",
        pants="pants_hunter_01",
        accessory="acc_hunter_license",
        skin=((236, 194, 156, 255), (186, 134, 98, 255), (252, 226, 200, 255)),
        hair_c=((22, 28, 18, 255), (10, 14, 8, 255), (45, 70, 35, 255)),
        shirt_c=((42, 150, 58, 255), (24, 95, 36, 255), (85, 190, 95, 255)),
        pants_c=((28, 95, 48, 255), (16, 60, 30, 255), (55, 140, 75, 255)),
        eye_iris=(90, 55, 35, 255),
    ),
    "killua": dict(
        hair="hair_killua_01",
        eyes="eyes_wide",
        shirt="shirt_tank_01",
        pants="pants_shorts_01",
        accessory="none",
        skin=((242, 236, 245, 255), (200, 196, 210, 255), (252, 250, 255, 255)),
        hair_c=((228, 232, 242, 255), (150, 160, 180, 255), (250, 252, 255, 255)),
        # white outer shirt; navy shows via tank undershirt shading
        shirt_c=((235, 238, 245, 255), (40, 48, 110, 255), (255, 255, 255, 255)),
        pants_c=((70, 72, 82, 255), (40, 42, 50, 255), (110, 112, 125, 255)),
        eye_iris=(70, 120, 210, 255),
    ),
    "kurapika": dict(
        hair="hair_kurapika_01",
        eyes="eyes_scar",
        shirt="shirt_tabard_01",
        pants="pants_white_01",
        accessory="acc_earring_kurta",
        skin=((245, 220, 190, 255), (200, 160, 120, 255), (255, 240, 220, 255)),
        hair_c=((240, 210, 70, 255), (180, 150, 40, 255), (255, 235, 120, 255)),
        shirt_c=((35, 70, 180, 255), (20, 45, 120, 255), (70, 110, 220, 255)),
        pants_c=((235, 235, 242, 255), (180, 180, 190, 255), (250, 250, 255, 255)),
    ),
    "leorio": dict(
        hair="hair_leorio_01",
        eyes="eyes_01",
        shirt="shirt_suit_01",
        pants="pants_suit_01",
        accessory="acc_sunglasses_01",
        skin=((230, 190, 150, 255), (180, 130, 95, 255), (245, 215, 180, 255)),
        hair_c=((30, 25, 22, 255), (15, 12, 10, 255), (55, 45, 40, 255)),
        shirt_c=((240, 240, 245, 255), (180, 180, 190, 255), (255, 255, 255, 255)),
        pants_c=((30, 35, 55, 255), (18, 20, 35, 255), (50, 55, 80, 255)),
    ),
    "hisoka": dict(
        hair="hair_hisoka_01",
        eyes="eyes_wide",
        shirt="shirt_tank_01",
        pants="pants_shorts_01",
        accessory="acc_bandage_face",
        skin=((245, 220, 210, 255), (200, 160, 150, 255), (255, 240, 230, 255)),
        hair_c=((210, 50, 120, 255), (140, 25, 75, 255), (240, 100, 160, 255)),
        shirt_c=((210, 60, 140, 255), (140, 30, 90, 255), (240, 100, 170, 255)),
        pants_c=((240, 240, 245, 255), (180, 180, 190, 255), (255, 255, 255, 255)),
    ),
}

def _cfg(**kwargs):
    return kwargs


# Same Lock B silhouette for every cast member (64px, feet Y=56).
NPCS = {
    # --- Main cast (HxH) ---
    "npc_gon": PRESETS["gon"],
    "npc_killua": PRESETS["killua"],
    "npc_kurapika": PRESETS["kurapika"],
    "npc_leorio": PRESETS["leorio"],
    "npc_hisoka": PRESETS["hisoka"],
    "npc_wing": _cfg(
        hair="hair_leorio_01",
        eyes="eyes_01",
        shirt="shirt_hoodie_01",
        pants="pants_combat_01",
        accessory="acc_sunglasses_01",
        skin=((234, 194, 154, 255), (186, 134, 98, 255), (252, 226, 200, 255)),
        hair_c=((26, 28, 34, 255), (12, 14, 18, 255), (50, 55, 65, 255)),
        shirt_c=((40, 90, 60, 255), (24, 55, 36, 255), (70, 130, 90, 255)),
        pants_c=((180, 160, 120, 255), (120, 100, 70, 255), (210, 190, 150, 255)),
    ),
    "npc_tonpa": _cfg(
        hair="hair_bald_01",
        eyes="eyes_01",
        shirt="shirt_dark_01",
        pants="pants_shorts_01",
        accessory="none",
        skin=((210, 170, 140, 255), (160, 120, 90, 255), (230, 195, 165, 255)),
        hair_c=(HAIR_N, HAIR_S, HAIR_H),
        shirt_c=((50, 50, 55, 255), (28, 28, 32, 255), (80, 80, 88, 255)),
        pants_c=((60, 55, 50, 255), (35, 32, 28, 255), (90, 85, 75, 255)),
    ),
    "npc_biscuit": _cfg(
        hair="hair_ponytail_01",
        eyes="eyes_wide",
        shirt="shirt_hoodie_01",
        pants="pants_white_01",
        accessory="none",
        skin=((248, 214, 190, 255), (200, 155, 125, 255), (255, 235, 215, 255)),
        hair_c=((245, 210, 70, 255), (180, 150, 40, 255), (255, 235, 120, 255)),
        shirt_c=((220, 80, 120, 255), (150, 40, 70, 255), (245, 130, 160, 255)),
        pants_c=((240, 210, 220, 255), (180, 150, 165, 255), (255, 235, 240, 255)),
    ),
    "npc_chrollo": _cfg(
        hair="hair_leorio_01",
        eyes="eyes_dot",
        shirt="shirt_dark_01",
        pants="pants_suit_01",
        accessory="acc_earring_kurta",
        skin=((240, 210, 190, 255), (190, 150, 130, 255), (255, 235, 220, 255)),
        hair_c=((20, 20, 28, 255), (8, 8, 12, 255), (45, 45, 55, 255)),
        shirt_c=((25, 25, 35, 255), (12, 12, 18, 255), (50, 50, 65, 255)),
        pants_c=((30, 30, 38, 255), (15, 15, 20, 255), (55, 55, 70, 255)),
    ),
    "npc_netero": _cfg(
        hair="hair_bald_01",
        eyes="eyes_wide",
        shirt="shirt_suit_01",
        pants="pants_suit_01",
        accessory="none",
        skin=((235, 200, 170, 255), (185, 145, 110, 255), (250, 225, 200, 255)),
        hair_c=((220, 220, 225, 255), (160, 160, 170, 255), (245, 245, 250, 255)),
        shirt_c=((245, 245, 250, 255), (180, 180, 190, 255), (255, 255, 255, 255)),
        pants_c=((35, 40, 55, 255), (20, 22, 32, 255), (60, 65, 85, 255)),
    ),
    "npc_ging": _cfg(
        hair="hair_gon_01",
        eyes="eyes_01",
        shirt="shirt_hunter_01",
        pants="pants_combat_01",
        accessory="acc_hunter_license",
        skin=((225, 185, 145, 255), (175, 130, 95, 255), (245, 210, 175, 255)),
        hair_c=((45, 55, 30, 255), (25, 30, 15, 255), (75, 90, 50, 255)),
        shirt_c=((70, 110, 55, 255), (40, 70, 30, 255), (110, 150, 90, 255)),
        pants_c=((90, 75, 45, 255), (55, 45, 25, 255), (130, 110, 70, 255)),
    ),
    "npc_hanzo": _cfg(
        hair="hair_bald_01",
        eyes="eyes_dot",
        shirt="shirt_dark_01",
        pants="pants_combat_01",
        accessory="acc_bandage_face",
        skin=((210, 175, 150, 255), (160, 125, 100, 255), (235, 205, 180, 255)),
        hair_c=(HAIR_N, HAIR_S, HAIR_H),
        shirt_c=((40, 40, 48, 255), (22, 22, 28, 255), (70, 70, 80, 255)),
        pants_c=((55, 50, 45, 255), (30, 28, 24, 255), (85, 80, 70, 255)),
    ),
    "npc_pokkle": _cfg(
        hair="hair_afro_01",
        eyes="eyes_01",
        shirt="shirt_hoodie_01",
        pants="pants_shorts_01",
        accessory="none",
        skin=((235, 200, 165, 255), (185, 145, 110, 255), (250, 225, 195, 255)),
        hair_c=((55, 35, 20, 255), (30, 18, 10, 255), (90, 60, 35, 255)),
        shirt_c=((60, 120, 70, 255), (35, 75, 42, 255), (100, 160, 110, 255)),
        pants_c=((50, 55, 70, 255), (30, 32, 42, 255), (80, 85, 100, 255)),
    ),
    "npc_ponzu": _cfg(
        hair="hair_ponytail_01",
        eyes="eyes_wide",
        shirt="shirt_hoodie_01",
        pants="pants_white_01",
        accessory="none",
        skin=((240, 210, 185, 255), (190, 155, 125, 255), (255, 235, 215, 255)),
        hair_c=((35, 30, 28, 255), (18, 15, 12, 255), (60, 50, 45, 255)),
        shirt_c=((80, 140, 170, 255), (45, 90, 110, 255), (120, 180, 210, 255)),
        pants_c=((230, 230, 240, 255), (170, 170, 185, 255), (250, 250, 255, 255)),
    ),
    "npc_menchi": _cfg(
        hair="hair_ponytail_01",
        eyes="eyes_01",
        shirt="shirt_tank_01",
        pants="pants_shorts_01",
        accessory="acc_sunglasses_01",
        skin=((235, 195, 165, 255), (185, 140, 110, 255), (250, 220, 195, 255)),
        hair_c=((40, 28, 20, 255), (20, 14, 10, 255), (70, 50, 35, 255)),
        shirt_c=((200, 70, 70, 255), (130, 35, 35, 255), (235, 110, 110, 255)),
        pants_c=((45, 45, 55, 255), (25, 25, 32, 255), (75, 75, 90, 255)),
    ),
    "npc_buhara": _cfg(
        hair="hair_bald_01",
        eyes="eyes_wide",
        shirt="shirt_tank_01",
        pants="pants_shorts_01",
        accessory="none",
        skin=((180, 130, 95, 255), (130, 90, 60, 255), (210, 160, 120, 255)),
        hair_c=(HAIR_N, HAIR_S, HAIR_H),
        shirt_c=((70, 90, 120, 255), (40, 55, 80, 255), (110, 130, 160, 255)),
        pants_c=((55, 50, 45, 255), (30, 28, 24, 255), (85, 80, 70, 255)),
    ),
    "npc_bodoro": _cfg(
        hair="hair_leorio_01",
        eyes="eyes_01",
        shirt="shirt_suit_01",
        pants="pants_suit_01",
        accessory="none",
        skin=((215, 175, 145, 255), (165, 125, 95, 255), (240, 205, 175, 255)),
        hair_c=((50, 45, 40, 255), (25, 22, 18, 255), (80, 70, 60, 255)),
        shirt_c=((230, 230, 235, 255), (170, 170, 180, 255), (250, 250, 255, 255)),
        pants_c=((40, 40, 50, 255), (22, 22, 28, 255), (70, 70, 85, 255)),
    ),
    "npc_gittarackur": _cfg(
        hair="hair_killua_01",
        eyes="eyes_scar",
        shirt="shirt_dark_01",
        pants="pants_combat_01",
        accessory="acc_bandage_face",
        skin=((230, 210, 200, 255), (180, 155, 145, 255), (250, 235, 225, 255)),
        hair_c=((200, 205, 215, 255), (140, 145, 160, 255), (230, 235, 245, 255)),
        shirt_c=((35, 40, 55, 255), (18, 20, 30, 255), (60, 70, 90, 255)),
        pants_c=((45, 50, 45, 255), (25, 28, 25, 255), (75, 80, 70, 255)),
    ),
    "npc_silva_zoldyck": _cfg(
        hair="hair_leorio_01",
        eyes="eyes_wide",
        shirt="shirt_suit_01",
        pants="pants_suit_01",
        accessory="none",
        skin=((235, 220, 230, 255), (185, 170, 185, 255), (250, 240, 250, 255)),
        hair_c=((235, 235, 245, 255), (175, 175, 190, 255), (255, 255, 255, 255)),
        shirt_c=((245, 245, 250, 255), (180, 180, 190, 255), (255, 255, 255, 255)),
        pants_c=((25, 25, 35, 255), (12, 12, 18, 255), (50, 50, 65, 255)),
    ),
    "npc_mordoma_canary": _cfg(
        hair="hair_ponytail_01",
        eyes="eyes_01",
        shirt="shirt_suit_01",
        pants="pants_suit_01",
        accessory="none",
        skin=((235, 200, 170, 255), (185, 145, 115, 255), (250, 225, 200, 255)),
        hair_c=((55, 40, 25, 255), (30, 20, 12, 255), (90, 70, 45, 255)),
        shirt_c=((50, 55, 70, 255), (28, 32, 42, 255), (85, 90, 110, 255)),
        pants_c=((40, 42, 55, 255), (22, 24, 32, 255), (70, 75, 90, 255)),
    ),
    "npc_mordomo_gotoh": _cfg(
        hair="hair_bald_01",
        eyes="eyes_dot",
        shirt="shirt_suit_01",
        pants="pants_suit_01",
        accessory="acc_sunglasses_01",
        skin=((220, 185, 155, 255), (170, 130, 100, 255), (245, 210, 180, 255)),
        hair_c=(HAIR_N, HAIR_S, HAIR_H),
        shirt_c=((240, 240, 245, 255), (180, 180, 190, 255), (255, 255, 255, 255)),
        pants_c=((30, 30, 40, 255), (15, 15, 22, 255), (55, 55, 70, 255)),
    ),
    "npc_guarda_fronteira": _cfg(
        hair="hair_leorio_01",
        eyes="eyes_01",
        shirt="shirt_suit_01",
        pants="pants_combat_01",
        accessory="acc_hunter_license",
        skin=((225, 185, 150, 255), (175, 135, 100, 255), (245, 210, 180, 255)),
        hair_c=((35, 30, 25, 255), (18, 15, 12, 255), (60, 50, 40, 255)),
        shirt_c=((50, 60, 85, 255), (28, 35, 55, 255), (85, 100, 130, 255)),
        pants_c=((45, 50, 45, 255), (25, 28, 25, 255), (75, 80, 70, 255)),
    ),
    "npc_recepcionista_elena": _cfg(
        hair="hair_kurapika_01",
        eyes="eyes_wide",
        shirt="shirt_suit_01",
        pants="pants_suit_01",
        accessory="none",
        skin=((240, 210, 185, 255), (190, 155, 125, 255), (255, 235, 215, 255)),
        hair_c=((70, 45, 30, 255), (40, 25, 15, 255), (110, 75, 50, 255)),
        shirt_c=((90, 140, 190, 255), (55, 90, 130, 255), (130, 175, 220, 255)),
        pants_c=((40, 50, 70, 255), (22, 28, 40, 255), (70, 85, 110, 255)),
    ),
    "npc_vendedor_mercador": _cfg(
        hair="hair_afro_01",
        eyes="eyes_01",
        shirt="shirt_hoodie_01",
        pants="pants_shorts_01",
        accessory="acc_sunglasses_01",
        skin=((160, 110, 80, 255), (110, 70, 50, 255), (195, 145, 110, 255)),
        hair_c=((30, 22, 15, 255), (15, 10, 8, 255), (55, 40, 28, 255)),
        shirt_c=((160, 110, 50, 255), (110, 70, 30, 255), (200, 150, 90, 255)),
        pants_c=((70, 55, 40, 255), (40, 30, 22, 255), (110, 90, 65, 255)),
    ),
    "npc_ferreiro_mestre": _cfg(
        hair="hair_bald_01",
        eyes="eyes_01",
        shirt="shirt_tank_01",
        pants="pants_combat_01",
        accessory="acc_bandage_face",
        skin=((190, 140, 100, 255), (140, 95, 65, 255), (220, 170, 130, 255)),
        hair_c=(HAIR_N, HAIR_S, HAIR_H),
        shirt_c=((90, 70, 55, 255), (55, 40, 30, 255), (130, 105, 85, 255)),
        pants_c=((50, 50, 55, 255), (28, 28, 32, 255), (80, 80, 90, 255)),
    ),
    "npc_viajante_scout": _cfg(
        hair="hair_gon_01",
        eyes="eyes_01",
        shirt="shirt_hunter_01",
        pants="pants_hunter_01",
        accessory="acc_hunter_license",
        skin=((230, 190, 155, 255), (180, 140, 105, 255), (250, 220, 185, 255)),
        hair_c=((50, 40, 30, 255), (25, 20, 15, 255), (85, 70, 50, 255)),
        shirt_c=((55, 100, 140, 255), (30, 60, 90, 255), (90, 140, 180, 255)),
        pants_c=((60, 70, 50, 255), (35, 42, 28, 255), (95, 110, 80, 255)),
    ),
    "npc_discipulo_zushi": _cfg(
        hair="hair_leorio_01",
        eyes="eyes_wide",
        shirt="shirt_tabard_01",
        pants="pants_white_01",
        accessory="none",
        skin=((235, 200, 170, 255), (185, 145, 115, 255), (250, 225, 200, 255)),
        hair_c=((30, 28, 25, 255), (15, 14, 12, 255), (55, 50, 45, 255)),
        shirt_c=((220, 220, 230, 255), (160, 160, 175, 255), (245, 245, 255, 255)),
        pants_c=((230, 230, 240, 255), (170, 170, 185, 255), (250, 250, 255, 255)),
    ),
    "npc_examinador_oficial": _cfg(
        hair="hair_leorio_01",
        eyes="eyes_dot",
        shirt="shirt_suit_01",
        pants="pants_suit_01",
        accessory="acc_hunter_license",
        skin=((225, 185, 155, 255), (175, 135, 105, 255), (245, 210, 180, 255)),
        hair_c=((40, 35, 30, 255), (20, 18, 15, 255), (70, 60, 50, 255)),
        shirt_c=((60, 70, 90, 255), (35, 42, 55, 255), (100, 110, 140, 255)),
        pants_c=((35, 40, 55, 255), (18, 22, 32, 255), (60, 70, 90, 255)),
    ),
    # --- Enemies ---
    "enemy_candidato_exame": _cfg(
        hair="hair_gon_01",
        eyes="eyes_01",
        shirt="shirt_dark_01",
        pants="pants_combat_01",
        accessory="none",
        skin=((220, 180, 145, 255), (170, 125, 95, 255), (240, 210, 180, 255)),
        hair_c=((40, 30, 25, 255), (20, 15, 12, 255), (70, 55, 45, 255)),
        shirt_c=((70, 75, 70, 255), (40, 45, 40, 255), (100, 105, 100, 255)),
        pants_c=((90, 85, 60, 255), (55, 50, 35, 255), (120, 115, 85, 255)),
    ),
    "enemy_lutador_arena": _cfg(
        hair="hair_afro_01",
        eyes="eyes_wide",
        shirt="shirt_tank_01",
        pants="pants_shorts_01",
        accessory="acc_bandage_face",
        skin=((140, 95, 70, 255), (95, 60, 42, 255), (175, 125, 95, 255)),
        hair_c=((25, 18, 12, 255), (12, 8, 6, 255), (45, 32, 22, 255)),
        shirt_c=((180, 50, 50, 255), (120, 25, 25, 255), (220, 90, 90, 255)),
        pants_c=((40, 40, 48, 255), (22, 22, 28, 255), (70, 70, 80, 255)),
    ),
    "enemy_mafioso_yorknew": _cfg(
        hair="hair_leorio_01",
        eyes="eyes_dot",
        shirt="shirt_suit_01",
        pants="pants_suit_01",
        accessory="acc_sunglasses_01",
        skin=((215, 175, 145, 255), (165, 125, 95, 255), (240, 205, 175, 255)),
        hair_c=((25, 22, 20, 255), (12, 10, 8, 255), (45, 40, 35, 255)),
        shirt_c=((30, 30, 38, 255), (15, 15, 20, 255), (55, 55, 70, 255)),
        pants_c=((25, 25, 32, 255), (12, 12, 16, 255), (50, 50, 60, 255)),
    ),
    "enemy_mordomo_zoldyck": _cfg(
        hair="hair_bald_01",
        eyes="eyes_01",
        shirt="shirt_suit_01",
        pants="pants_suit_01",
        accessory="none",
        skin=((230, 195, 165, 255), (180, 140, 110, 255), (250, 220, 195, 255)),
        hair_c=(HAIR_N, HAIR_S, HAIR_H),
        shirt_c=((235, 235, 240, 255), (175, 175, 185, 255), (255, 255, 255, 255)),
        pants_c=((35, 35, 45, 255), (18, 18, 25, 255), (60, 60, 75, 255)),
    ),
    "enemy_bomber_greed": _cfg(
        hair="hair_afro_01",
        eyes="eyes_scar",
        shirt="shirt_hoodie_01",
        pants="pants_combat_01",
        accessory="acc_bandage_face",
        skin=((200, 160, 130, 255), (150, 110, 85, 255), (230, 190, 160, 255)),
        hair_c=((40, 25, 15, 255), (20, 12, 8, 255), (70, 45, 28, 255)),
        shirt_c=((180, 40, 40, 255), (120, 20, 20, 255), (220, 80, 80, 255)),
        pants_c=((50, 55, 45, 255), (28, 32, 25, 255), (80, 90, 70, 255)),
    ),
    "enemy_boss_razor": _cfg(
        hair="hair_bald_01",
        eyes="eyes_wide",
        shirt="shirt_tank_01",
        pants="pants_shorts_01",
        accessory="none",
        skin=((200, 155, 115, 255), (150, 105, 75, 255), (230, 185, 145, 255)),
        hair_c=(HAIR_N, HAIR_S, HAIR_H),
        shirt_c=((150, 25, 25, 255), (95, 12, 12, 255), (200, 55, 55, 255)),
        pants_c=((210, 210, 220, 255), (150, 150, 165, 255), (240, 240, 250, 255)),
    ),
    "enemy_formiga_soldado": _cfg(
        hair="hair_bald_01",
        eyes="eyes_scar",
        shirt="shirt_dark_01",
        pants="pants_combat_01",
        accessory="none",
        skin=((70, 120, 85, 255), (40, 75, 50, 255), (110, 160, 120, 255)),
        hair_c=((40, 70, 50, 255), (20, 40, 28, 255), (70, 110, 80, 255)),
        shirt_c=((50, 80, 55, 255), (28, 50, 32, 255), (85, 120, 90, 255)),
        pants_c=((45, 70, 50, 255), (25, 42, 30, 255), (75, 110, 85, 255)),
    ),
    "enemy_formiga_lider": _cfg(
        hair="hair_bald_01",
        eyes="eyes_wide",
        shirt="shirt_dark_01",
        pants="pants_combat_01",
        accessory="acc_sunglasses_01",
        skin=((55, 100, 70, 255), (30, 60, 42, 255), (95, 145, 110, 255)),
        hair_c=((30, 55, 40, 255), (15, 30, 22, 255), (55, 90, 65, 255)),
        shirt_c=((40, 65, 45, 255), (22, 38, 25, 255), (70, 100, 75, 255)),
        pants_c=((35, 55, 40, 255), (18, 32, 22, 255), (60, 90, 70, 255)),
    ),
    "enemy_guarda_real": _cfg(
        hair="hair_bald_01",
        eyes="eyes_scar",
        shirt="shirt_tabard_01",
        pants="pants_white_01",
        accessory="none",
        skin=((90, 150, 110, 255), (55, 100, 70, 255), (130, 185, 145, 255)),
        hair_c=((50, 90, 65, 255), (28, 50, 35, 255), (85, 130, 100, 255)),
        shirt_c=((180, 160, 70, 255), (120, 100, 40, 255), (220, 200, 110, 255)),
        pants_c=((230, 230, 240, 255), (170, 170, 185, 255), (250, 250, 255, 255)),
    ),
    "enemy_boss_meruem": _cfg(
        hair="hair_bald_01",
        eyes="eyes_scar",
        shirt="shirt_dark_01",
        pants="pants_white_01",
        accessory="none",
        skin=((90, 170, 120, 255), (50, 110, 75, 255), (130, 205, 155, 255)),
        hair_c=((40, 90, 60, 255), (20, 50, 35, 255), (70, 130, 95, 255)),
        shirt_c=((45, 100, 70, 255), (25, 60, 40, 255), (80, 140, 105, 255)),
        pants_c=((90, 40, 120, 255), (55, 22, 75, 255), (130, 70, 170, 255)),
    ),
}
NPCS["npc_instrutor_combate"] = NPCS["npc_wing"]
NPCS["npc_lutador_arena_ambient"] = NPCS["enemy_lutador_arena"]
NPCS["npc_mafioso_yorknew_ambient"] = NPCS["enemy_mafioso_yorknew"]
NPCS["npc_mordomo_zoldyck_ambient"] = NPCS["enemy_mordomo_zoldyck"]
# Remaining binders — same Lock B metrics (no mixed 48px leftovers)
NPCS["npc_melody"] = _cfg(
    hair="hair_ponytail_01", eyes="eyes_wide", shirt="shirt_hoodie_01", pants="pants_white_01", accessory="none",
    skin=((240, 210, 185, 255), (190, 155, 125, 255), (255, 235, 215, 255)),
    hair_c=((55, 40, 30, 255), (28, 20, 15, 255), (90, 70, 50, 255)),
    shirt_c=((160, 90, 150, 255), (100, 50, 95, 255), (200, 130, 185, 255)),
    pants_c=((235, 230, 240, 255), (175, 170, 185, 255), (250, 245, 255, 255)),
)
NPCS["npc_battera"] = _cfg(
    hair="hair_bald_01", eyes="eyes_01", shirt="shirt_suit_01", pants="pants_suit_01", accessory="acc_sunglasses_01",
    skin=((220, 180, 150, 255), (170, 130, 100, 255), (245, 210, 180, 255)),
    hair_c=(HAIR_N, HAIR_S, HAIR_H),
    shirt_c=((50, 55, 70, 255), (28, 32, 42, 255), (85, 90, 110, 255)),
    pants_c=((35, 40, 55, 255), (18, 22, 32, 255), (60, 70, 90, 255)),
)
NPCS["npc_tsezguerra"] = _cfg(
    hair="hair_leorio_01", eyes="eyes_dot", shirt="shirt_hunter_01", pants="pants_combat_01", accessory="acc_hunter_license",
    skin=((210, 170, 140, 255), (160, 120, 90, 255), (235, 200, 170, 255)),
    hair_c=((35, 30, 25, 255), (18, 15, 12, 255), (60, 50, 40, 255)),
    shirt_c=((70, 90, 50, 255), (40, 55, 28, 255), (110, 130, 80, 255)),
    pants_c=((55, 50, 40, 255), (30, 28, 22, 255), (90, 80, 65, 255)),
)
NPCS["npc_nicol"] = _cfg(
    hair="hair_killua_01", eyes="eyes_01", shirt="shirt_dark_01", pants="pants_shorts_01", accessory="none",
    skin=((235, 210, 190, 255), (185, 155, 135, 255), (250, 235, 220, 255)),
    hair_c=((40, 35, 40, 255), (20, 18, 20, 255), (70, 60, 70, 255)),
    shirt_c=((45, 45, 55, 255), (25, 25, 32, 255), (75, 75, 90, 255)),
    pants_c=((50, 50, 60, 255), (28, 28, 35, 255), (80, 80, 95, 255)),
)
NPCS["npc_herbalista_floresta"] = _cfg(
    hair="hair_afro_01", eyes="eyes_01", shirt="shirt_hoodie_01", pants="pants_hunter_01", accessory="none",
    skin=((160, 110, 80, 255), (110, 70, 50, 255), (195, 145, 110, 255)),
    hair_c=((30, 40, 20, 255), (15, 20, 10, 255), (55, 70, 35, 255)),
    shirt_c=((70, 120, 60, 255), (40, 75, 35, 255), (110, 160, 95, 255)),
    pants_c=((55, 80, 45, 255), (30, 48, 25, 255), (90, 120, 75, 255)),
)
NPCS["npc_recepcionista_arena"] = _cfg(
    hair="hair_kurapika_01", eyes="eyes_wide", shirt="shirt_suit_01", pants="pants_suit_01", accessory="none",
    skin=((240, 210, 185, 255), (190, 155, 125, 255), (255, 235, 215, 255)),
    hair_c=((90, 50, 35, 255), (55, 28, 18, 255), (130, 80, 55, 255)),
    shirt_c=((200, 70, 70, 255), (130, 35, 35, 255), (235, 110, 110, 255)),
    pants_c=((40, 40, 50, 255), (22, 22, 28, 255), (70, 70, 85, 255)),
)
NPCS["npc_calibration_viajante_padokia"] = NPCS["npc_viajante_scout"]
NPCS["npc_phase4_guarda_estrada"] = NPCS["npc_guarda_fronteira"]
NPCS["enemy_criatura_pantanal"] = _cfg(
    hair="hair_bald_01", eyes="eyes_scar", shirt="shirt_dark_01", pants="pants_combat_01", accessory="none",
    skin=((70, 110, 80, 255), (40, 70, 50, 255), (110, 150, 120, 255)),
    hair_c=((40, 60, 45, 255), (20, 35, 25, 255), (70, 95, 75, 255)),
    shirt_c=((50, 70, 55, 255), (28, 42, 32, 255), (85, 110, 90, 255)),
    pants_c=((45, 65, 50, 255), (25, 38, 28, 255), (75, 100, 80, 255)),
)
NPCS["enemy_fera_alada"] = _cfg(
    hair="hair_afro_01", eyes="eyes_wide", shirt="shirt_tank_01", pants="pants_shorts_01", accessory="none",
    skin=((150, 120, 90, 255), (100, 75, 55, 255), (190, 155, 120, 255)),
    hair_c=((80, 60, 40, 255), (45, 32, 20, 255), (120, 95, 65, 255)),
    shirt_c=((120, 90, 50, 255), (75, 55, 28, 255), (160, 130, 85, 255)),
    pants_c=((70, 55, 40, 255), (40, 30, 22, 255), (110, 90, 65, 255)),
)
NPCS["enemy_lobo_sombras"] = _cfg(
    hair="hair_afro_01", eyes="eyes_scar", shirt="shirt_dark_01", pants="pants_combat_01", accessory="none",
    skin=((90, 90, 100, 255), (50, 50, 60, 255), (130, 130, 145, 255)),
    hair_c=((40, 40, 50, 255), (20, 20, 28, 255), (70, 70, 85, 255)),
    shirt_c=((35, 35, 45, 255), (18, 18, 25, 255), (60, 60, 75, 255)),
    pants_c=((30, 30, 38, 255), (15, 15, 20, 255), (55, 55, 70, 255)),
)
NPCS["enemy_phase4_fera_padokia"] = NPCS["enemy_fera_alada"]
NPCS["enemy_sentinela_pedra"] = _cfg(
    hair="hair_bald_01", eyes="eyes_dot", shirt="shirt_tabard_01", pants="pants_combat_01", accessory="none",
    skin=((140, 130, 110, 255), (95, 85, 70, 255), (180, 170, 145, 255)),
    hair_c=((100, 95, 85, 255), (60, 55, 48, 255), (140, 130, 115, 255)),
    shirt_c=((120, 115, 100, 255), (75, 70, 60, 255), (160, 150, 130, 255)),
    pants_c=((90, 85, 75, 255), (50, 48, 40, 255), (130, 120, 105, 255)),
)


def save_modular_parts() -> None:
    PARTS.mkdir(parents=True, exist_ok=True)

    # Body (hairless skin + shadow) — greyscale-ish skin kept natural for shader tint
    def body_draw(img, facing):
        draw_shadow(img)
        draw_body_skin(img, facing)

    sheet, facings = part_sheet(body_draw)
    for d, im in facings.items():
        outline_sprite(im)
    sheet = sheet_from_facings(facings)
    sheet.save(PARTS / "body_body_male_01.png")
    facings["south"].save(PARTS / "body_body_male_01_south.png")

    # Eyes styles (south-focused sheets still 6x6 for sync)
    for eyes_id in ("eyes_01", "eyes_dot", "eyes_wide", "eyes_scar"):
        def mk(eid):
            def _d(img, facing):
                iris = EYE_IRIS_N
                if eid == "eyes_scar":
                    iris = (200, 45, 55, 255)
                elif eid == "eyes_wide":
                    iris = (70, 110, 200, 255)
                draw_eyes(img, facing, eid, iris=iris)
            return _d
        sheet, facings = part_sheet(mk(eyes_id))
        for im in facings.values():
            outline_sprite(im)
        sheet = sheet_from_facings(facings)
        sheet.save(PARTS / f"eyes_{eyes_id}.png")
        facings["south"].save(PARTS / f"eyes_{eyes_id}_south.png")

    # Hair (neutral grey for modulate)
    for hair_id in (
        "hair_gon_01",
        "hair_killua_01",
        "hair_kurapika_01",
        "hair_leorio_01",
        "hair_ponytail_01",
        "hair_afro_01",
        "hair_hisoka_01",
        "hair_bald_01",
    ):
        def mk(hid):
            def _d(img, facing):
                draw_hair(img, facing, hid)
            return _d
        sheet, facings = part_sheet(mk(hair_id))
        for im in facings.values():
            outline_sprite(im)
        sheet = sheet_from_facings(facings)
        sheet.save(PARTS / f"hair_{hair_id}.png")
        facings["south"].save(PARTS / f"hair_{hair_id}_south.png")

    # Shirts
    for shirt_id in (
        "shirt_hunter_01",
        "shirt_tank_01",
        "shirt_suit_01",
        "shirt_hoodie_01",
        "shirt_tabard_01",
        "shirt_dark_01",
    ):
        def mk(sid):
            def _d(img, facing):
                draw_shirt(img, facing, sid)
            return _d
        sheet, facings = part_sheet(mk(shirt_id))
        for im in facings.values():
            outline_sprite(im)
        sheet = sheet_from_facings(facings)
        sheet.save(PARTS / f"shirt_{shirt_id}.png")
        facings["south"].save(PARTS / f"shirt_{shirt_id}_south.png")

    # Pants
    for pants_id in (
        "pants_hunter_01",
        "pants_shorts_01",
        "pants_suit_01",
        "pants_combat_01",
        "pants_white_01",
    ):
        def mk(pid):
            def _d(img, facing):
                draw_pants(img, facing, pid)
            return _d
        sheet, facings = part_sheet(mk(pants_id))
        for im in facings.values():
            outline_sprite(im)
        sheet = sheet_from_facings(facings)
        sheet.save(PARTS / f"pants_{pants_id}.png")
        facings["south"].save(PARTS / f"pants_{pants_id}_south.png")

    # Shoes
    def shoes_draw(img, facing):
        draw_shoes(img, facing)

    sheet, facings = part_sheet(shoes_draw)
    for im in facings.values():
        outline_sprite(im)
    sheet = sheet_from_facings(facings)
    sheet.save(PARTS / "shoes_shoes_boots_01.png")
    facings["south"].save(PARTS / "shoes_shoes_boots_01_south.png")

    # Accessories
    for acc_id in ("acc_hunter_license", "acc_sunglasses_01", "acc_earring_kurta", "acc_bandage_face"):
        def mk(aid):
            def _d(img, facing):
                draw_accessory(img, facing, aid)
            return _d
        sheet, facings = part_sheet(mk(acc_id))
        for im in facings.values():
            outline_sprite(im)
        sheet = sheet_from_facings(facings)
        sheet.save(PARTS / f"accessory_{acc_id}.png")
        facings["south"].save(PARTS / f"accessory_{acc_id}_south.png")


def save_character_set(name: str, cfg: dict, out_dir: Path) -> None:
    out_dir.mkdir(parents=True, exist_ok=True)
    hair_c = cfg.get("hair_c", (HAIR_N, HAIR_S, HAIR_H))
    if not isinstance(hair_c[0], tuple):
        hair_c = (HAIR_N, HAIR_S, HAIR_H)
    facings = {}
    for d in ("south", "east", "north", "west"):
        facings[d] = compose_full(
            d,
            hair=cfg.get("hair", "hair_gon_01"),
            eyes=cfg.get("eyes", "eyes_01"),
            shirt=cfg.get("shirt", "shirt_hunter_01"),
            pants=cfg.get("pants", "pants_hunter_01"),
            accessory=cfg.get("accessory", "none"),
            skin=cfg.get("skin", (SKIN_N, SKIN_S, SKIN_H)),
            hair_c=hair_c,
            shirt_c=cfg.get("shirt_c", (CLOTH_N, CLOTH_S, CLOTH_H)),
            pants_c=cfg.get("pants_c", (CLOTH_N, CLOTH_S, CLOTH_H)),
            eye_iris=cfg.get("eye_iris"),
        )
        facings[d].save(out_dir / f"{name}_{d}.png")
    sheet = sheet_from_facings(facings)
    sheet.save(out_dir / f"{name}_sheet.png")
    # also 8dir-friendly strip south,east,north,west
    strip = Image.new("RGBA", (FW * 4, FH), (0, 0, 0, 0))
    for i, d in enumerate(("south", "east", "north", "west")):
        strip.alpha_composite(facings[d], (i * FW, 0))
    strip.save(out_dir / f"{name}_4dir.png")
    return sheet


def main() -> None:
    print("[*] modular parts…")
    save_modular_parts()
    print("[*] HxH presets…")
    OUT_PROC.mkdir(parents=True, exist_ok=True)
    for name, cfg in PRESETS.items():
        sheet = save_character_set(name, cfg, OUT_PROC)
        # expose creator/player aliases for hair/shirt variants
        if name == "gon":
            sheet.save(CHARS / "player_lock_b.png")
            sheet.save(CHARS / "player_lock_b_hair_gon_01.png")
        elif name == "killua":
            sheet.save(CHARS / "player_lock_b_hair_killua_01.png")
        elif name == "kurapika":
            sheet.save(CHARS / "player_lock_b_hair_kurapika_01.png")
        elif name == "hisoka":
            sheet.save(CHARS / "player_lock_b_hair_hisoka_01.png")
        print(f"  + {name}")

    print("[*] NPCs / enemies…")
    for name, cfg in NPCS.items():
        sheet = save_character_set(name, cfg, OUT_PROC)
        # game-facing names for binders that expect _8dir; provide 4dir copy
        dest = CHARS / f"{name}_8dir.png"
        # expand 4dir to 8dir by duplicating diagonals from cardinals
        strip4 = Image.open(OUT_PROC / f"{name}_4dir.png")
        strip8 = Image.new("RGBA", (FW * 8, FH), (0, 0, 0, 0))
        # order S SE E NE N NW W SW
        mapping = [0, 0, 1, 2, 2, 2, 3, 0]
        for i, src in enumerate(mapping):
            fr = strip4.crop((src * FW, 0, (src + 1) * FW, FH))
            if i in (5, 6, 7):  # west-ish flips
                fr = fr.transpose(Image.FLIP_LEFT_RIGHT)
            strip8.alpha_composite(fr, (i * FW, 0))
        strip8.save(dest)
        print(f"  + {name}_8dir.png")

    # tank alias
    save_character_set(
        "tank",
        dict(
            hair="hair_leorio_01",
            eyes="eyes_01",
            shirt="shirt_tank_01",
            pants="pants_shorts_01",
            accessory="none",
            skin=(SKIN_N, SKIN_S, SKIN_H),
            hair_c=((30, 25, 22, 255), (15, 12, 10, 255), (55, 45, 40, 255)),
            shirt_c=((40, 80, 190, 255), (24, 50, 120, 255), (80, 120, 230, 255)),
            pants_c=((50, 50, 65, 255), (30, 30, 40, 255), (80, 80, 95, 255)),
        ),
        OUT_PROC,
    )
    Image.open(OUT_PROC / "tank_sheet.png").save(CHARS / "player_lock_b_shirt_tank_01.png")

    print("[*] bake HxH cast from anime refs (overrides procedural presets)…")
    import subprocess
    import sys

    bake = Path(__file__).with_name("bake_hxh_lock_b_cast.py")
    if bake.exists():
        subprocess.check_call([sys.executable, str(bake)])
    else:
        print("  ! bake script missing — leaving procedural presets")

    print("[DONE]")
    print(" parts:", len(list(PARTS.glob('*.png'))))
    print(" procedural:", len(list(OUT_PROC.glob('*.png'))))


if __name__ == "__main__":
    main()
