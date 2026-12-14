#!/usr/bin/env python3
"""Generate temporary cast placeholder sheets from Gon Lock B sheet.

Reads ``assets/sprites/characters/lock_b/procedural/gon_sheet.png`` and writes
same-folder PNGs with identical size / alpha / frame grid:

  - killua_test.png
  - kurapika_test.png
  - leorio_test.png

Recolor is HSV + luminance aware so outlines, skin, and frame alignment stay
intact for Godot character-swap tests.
"""

from __future__ import annotations

import argparse
import colorsys
import sys
from collections import Counter
from pathlib import Path

try:
    from PIL import Image
except ImportError as exc:  # pragma: no cover
    print("Pillow (PIL) is required: pip install Pillow", file=sys.stderr)
    raise SystemExit(2) from exc

DEFAULT_SRC = Path("assets/sprites/characters/lock_b/procedural/gon_sheet.png")
DEFAULT_OUT_DIR = Path("assets/sprites/characters/lock_b/procedural")


def _clamp_byte(v: float) -> int:
    return max(0, min(255, int(round(v))))


def _rgb_to_hsv(r: int, g: int, b: int) -> tuple[float, float, float]:
    return colorsys.rgb_to_hsv(r / 255.0, g / 255.0, b / 255.0)


def _hsv_to_rgb(h: float, s: float, v: float) -> tuple[int, int, int]:
    r, g, b = colorsys.hsv_to_rgb(h % 1.0, max(0.0, min(1.0, s)), max(0.0, min(1.0, v)))
    return _clamp_byte(r * 255), _clamp_byte(g * 255), _clamp_byte(b * 255)


def _lerp(a: float, b: float, t: float) -> float:
    return a + (b - a) * t


def _mix_rgb(
    dark: tuple[int, int, int],
    mid: tuple[int, int, int],
    light: tuple[int, int, int],
    t: float,
) -> tuple[int, int, int]:
    """Map luminance t in [0,1] across a 3-stop palette."""
    t = max(0.0, min(1.0, t))
    if t < 0.5:
        u = t * 2.0
        src_a, src_b = dark, mid
    else:
        u = (t - 0.5) * 2.0
        src_a, src_b = mid, light
    return (
        _clamp_byte(_lerp(src_a[0], src_b[0], u)),
        _clamp_byte(_lerp(src_a[1], src_b[1], u)),
        _clamp_byte(_lerp(src_a[2], src_b[2], u)),
    )


def _luma(r: int, g: int, b: int) -> float:
    return (0.2126 * r + 0.7152 * g + 0.0722 * b) / 255.0


def analyze_palette(im: Image.Image, cell: int = 64) -> dict:
    """Estimate dominant hair / clothes / skin tones from opaque pixels."""
    hair = Counter()
    clothes = Counter()
    skin = Counter()
    accents = Counter()

    px = im.load()
    w, h = im.size
    y_norms = _cell_y_norm_map(im, cell=cell)
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a < 200:
                continue
            if max(r, g, b) < 18:
                continue
            hh, ss, vv = _rgb_to_hsv(r, g, b)
            key = (r // 12 * 12, g // 12 * 12, b // 12 * 12)
            kind = _classify_pixel(r, g, b, hh, ss, vv, y_norm=y_norms[y][x])
            if kind == "hair":
                hair[key] += 1
            elif kind == "clothes":
                clothes[key] += 1
            elif kind == "skin":
                skin[key] += 1
            elif kind == "accent":
                accents[key] += 1

    def top(ctr: Counter, n: int = 5) -> list[tuple[tuple[int, int, int], int]]:
        return ctr.most_common(n)

    report = {
        "hair": top(hair),
        "clothes": top(clothes),
        "skin": top(skin),
        "accent": top(accents),
    }
    return report


def _classify_pixel(
    r: int,
    g: int,
    b: int,
    h: float,
    s: float,
    v: float,
    y_norm: float,
) -> str:
    """Classify a Gon pixel into semantic buckets for recolor.

    y_norm is 0 at top of content, 1 at bottom (used to separate hair vs boots).
    """
    mx = max(r, g, b)
    if mx < 22 and s < 0.25:
        return "outline"

    # Warm skin (tan / terracotta shadows)
    if (
        r >= 95
        and g >= 55
        and b >= 40
        and r > g
        and g >= b - 8
        and (r - b) >= 25
        and s <= 0.62
        and v >= 0.28
        and not (0.22 <= h <= 0.45 and g > r + 8)
    ):
        return "skin"

    # Magenta / purple sleeve-collar trim
    if (h >= 0.78 or h <= 0.08) and s >= 0.22 and v >= 0.18 and r > b and r > g:
        # exclude warm brown hair midtones by requiring more chroma toward magenta
        if b >= g - 10 and (r - g) >= 15:
            return "accent"

    # Green family: clothes (body) vs hair (top spikes) vs boots (feet)
    greenish = (0.18 <= h <= 0.48 and s >= 0.08 and g >= r - 5) or (
        g > r + 6 and g > b and g >= 35
    )
    if greenish:
        # Upper silhouette greens belong to the spikes (even midtones),
        # otherwise bright green midtones become blue streaks in hair.
        if y_norm <= 0.30:
            return "hair"
        if y_norm >= 0.72 and v < 0.35:
            return "boots"
        # Mid/bright green on the body → jacket / shorts
        if v >= 0.20 and (s >= 0.10 or g >= 50):
            return "clothes"
        if y_norm >= 0.72:
            return "boots"
        return "clothes"

    # Dark warm / olive locks outside pure green (upper silhouette only)
    if v <= 0.40 and s >= 0.08 and y_norm <= 0.34 and (0.05 <= h <= 0.22 or g >= r):
        return "hair"

    # Near-black structural shadow in hair spikes
    if v <= 0.16 and y_norm <= 0.32:
        return "hair"

    # Eye pupils / iris (small dark warm pixels mid-face)
    if v <= 0.35 and s >= 0.15 and 0.02 <= h <= 0.12 and 0.28 <= y_norm <= 0.52:
        return "eyes"

    if mx < 40:
        return "outline"
    return "other"


def _cell_y_norm_map(src: Image.Image, cell: int = 64) -> list[list[float]]:
    """Per-pixel Y normalized within each cell's opaque content (0 top → 1 feet)."""
    w, h = src.size
    sp = src.load()
    norms = [[0.5] * w for _ in range(h)]
    cols = max(1, w // cell)
    rows = max(1, h // cell)
    for row in range(rows):
        for col in range(cols):
            x0, y0 = col * cell, row * cell
            x1, y1 = min(w, x0 + cell), min(h, y0 + cell)
            top = None
            bottom = None
            for y in range(y0, y1):
                for x in range(x0, x1):
                    if sp[x, y][3] >= 200:
                        if top is None:
                            top = y
                        bottom = y
            if top is None or bottom is None:
                continue
            content_h = max(1, bottom - top)
            for y in range(y0, y1):
                yn = (y - top) / content_h
                for x in range(x0, x1):
                    norms[y][x] = yn
    return norms


def recolor_sheet(src: Image.Image, profile: str, cell: int = 64) -> Image.Image:
    """Return a recolored RGBA copy for the given cast profile."""
    if src.mode != "RGBA":
        src = src.convert("RGBA")
    out = Image.new("RGBA", src.size, (0, 0, 0, 0))
    sp = src.load()
    op = out.load()
    w, h = src.size
    y_norms = _cell_y_norm_map(src, cell=cell)

    # Target palettes (dark, mid, light)
    if profile == "killua":
        hair_pal = ((90, 95, 105), (180, 185, 195), (245, 248, 252))
        clothes_pal = ((18, 28, 58), (32, 48, 96), (245, 246, 250))  # navy ↔ white
        accent_pal = ((20, 35, 70), (40, 70, 140), (220, 230, 245))
        boots_pal = ((12, 16, 28), (28, 36, 55), (55, 65, 85))
        eye_rgb = (70, 140, 230)
        hair_desat = True
    elif profile == "kurapika":
        hair_pal = ((120, 85, 20), (210, 170, 45), (250, 230, 120))
        clothes_pal = ((20, 40, 110), (40, 75, 180), (90, 140, 230))
        accent_pal = ((160, 70, 20), (230, 120, 40), (250, 245, 235))  # orange/white
        boots_pal = ((18, 24, 50), (35, 50, 100), (70, 95, 160))
        eye_rgb = (70, 55, 40)
        hair_desat = False
    elif profile == "leorio":
        hair_pal = ((25, 20, 15), (55, 42, 30), (90, 70, 50))  # keep dark hair-ish
        clothes_pal = ((8, 14, 32), (18, 28, 55), (40, 55, 95))  # navy suit
        accent_pal = ((200, 200, 205), (235, 235, 240), (252, 252, 255))  # white collar
        boots_pal = ((10, 12, 20), (22, 26, 40), (45, 50, 65))
        eye_rgb = (55, 40, 30)
        hair_desat = False
    else:
        raise ValueError(f"unknown profile: {profile}")

    for y in range(h):
        for x in range(w):
            r, g, b, a = sp[x, y]
            if a == 0:
                op[x, y] = (0, 0, 0, 0)
                continue
            y_norm = y_norms[y][x]
            hh, ss, vv = _rgb_to_hsv(r, g, b)
            kind = _classify_pixel(r, g, b, hh, ss, vv, y_norm)
            luma = _luma(r, g, b)

            if kind == "outline" or (kind == "other" and vv < 0.12):
                op[x, y] = (r, g, b, a)
                continue
            if kind == "skin" or kind == "other":
                op[x, y] = (r, g, b, a)
                continue

            if kind == "eyes" and profile == "killua":
                # Keep dark pupil core; tint iris/mid toward blue
                if vv < 0.18:
                    op[x, y] = (r, g, b, a)
                else:
                    t = max(0.15, min(0.85, luma))
                    nr = _clamp_byte(_lerp(20, eye_rgb[0], t))
                    ng = _clamp_byte(_lerp(25, eye_rgb[1], t))
                    nb = _clamp_byte(_lerp(40, eye_rgb[2], t))
                    op[x, y] = (nr, ng, nb, a)
                continue

            if kind == "hair":
                # Remap using source value so spikes keep shading
                t = max(0.05, min(0.98, vv if hair_desat else luma))
                if hair_desat:
                    # silver: flatten chroma, lift midtones slightly
                    t = max(0.08, min(1.0, vv * 1.15 + 0.05))
                nr, ng, nb = _mix_rgb(*hair_pal, t)
                op[x, y] = (nr, ng, nb, a)
                continue

            if kind == "clothes":
                t = max(0.05, min(0.98, luma))
                if profile == "killua":
                    # Split greens: brighter → white shirt, darker → navy shorts/shade
                    if vv >= 0.42 or (g > 110 and ss < 0.55):
                        nr, ng, nb = _mix_rgb((200, 205, 215), (235, 238, 242), (252, 253, 255), t)
                    else:
                        nr, ng, nb = _mix_rgb(*clothes_pal, t * 0.85)
                elif profile == "kurapika":
                    # Mostly blue; only the brightest cloth pixels → orange/white trim
                    if vv >= 0.62 and ss >= 0.28:
                        nr, ng, nb = _mix_rgb(*accent_pal, t)
                    else:
                        nr, ng, nb = _mix_rgb(*clothes_pal, t)
                else:  # leorio
                    # Dark navy suit; keep white only on a thin collar band
                    if 0.24 <= y_norm <= 0.36 and vv >= 0.55:
                        nr, ng, nb = _mix_rgb(*accent_pal, t)
                    else:
                        nr, ng, nb = _mix_rgb(*clothes_pal, min(0.7, t))
                op[x, y] = (nr, ng, nb, a)
                continue

            if kind == "boots":
                t = max(0.05, min(0.9, luma))
                nr, ng, nb = _mix_rgb(*boots_pal, t)
                op[x, y] = (nr, ng, nb, a)
                continue

            if kind == "accent":
                t = max(0.1, min(0.98, luma))
                if profile == "leorio":
                    # Magenta sleeve/collar trim → white shirt/collar accents
                    nr, ng, nb = _mix_rgb(*accent_pal, t)
                elif profile == "kurapika":
                    nr, ng, nb = _mix_rgb(*accent_pal, t)
                else:
                    nr, ng, nb = _mix_rgb(*accent_pal, t)
                op[x, y] = (nr, ng, nb, a)
                continue

            op[x, y] = (r, g, b, a)

    return out


def _assert_same_layout(src: Image.Image, dst: Image.Image) -> None:
    if src.size != dst.size:
        raise RuntimeError(f"size mismatch: {src.size} vs {dst.size}")
    sa = src.split()[-1]
    da = dst.split()[-1]
    if sa.tobytes() != da.tobytes():
        # Allow tiny diffs only if both transparent together — hard fail otherwise
        sp = sa.load()
        dp = da.load()
        w, h = src.size
        bad = 0
        for y in range(h):
            for x in range(w):
                if (sp[x, y] == 0) != (dp[x, y] == 0):
                    bad += 1
                    if bad > 0:
                        raise RuntimeError("alpha/layout changed (transparent mask differs)")
                if sp[x, y] != dp[x, y]:
                    raise RuntimeError("alpha channel mutated; refuse to write")


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--src", type=Path, default=DEFAULT_SRC)
    ap.add_argument("--out-dir", type=Path, default=DEFAULT_OUT_DIR)
    args = ap.parse_args()

    src_path = args.src
    if not src_path.is_file():
        print(f"missing source sheet: {src_path}", file=sys.stderr)
        return 1

    src = Image.open(src_path).convert("RGBA")
    print(f"source: {src_path} size={src.size} mode={src.mode}")
    report = analyze_palette(src)
    print("palette analysis (quantized RGB → count):")
    for bucket, rows in report.items():
        shown = ", ".join(f"{rgb}×{n}" for rgb, n in rows[:3]) or "(none)"
        print(f"  {bucket}: {shown}")

    args.out_dir.mkdir(parents=True, exist_ok=True)
    targets = (
        ("killua", "killua_test.png"),
        ("kurapika", "kurapika_test.png"),
        ("leorio", "leorio_test.png"),
    )
    for profile, name in targets:
        out = recolor_sheet(src, profile)
        _assert_same_layout(src, out)
        dest = args.out_dir / name
        out.save(dest, format="PNG", optimize=True)
        print(f"wrote {dest} ({out.size[0]}x{out.size[1]})")

    print("done")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
