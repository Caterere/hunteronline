#!/usr/bin/env python3
"""Normalize a character sprite sheet for Godot import.

- Removes background color sampled from pixel (0, 0)
- Slices frames on a configurable cell grid (e.g. 32x32, 48x48, 64x64)
- Centers each character horizontally
- Aligns feet to the bottom of each cell
- Writes a new PNG sheet ready for Godot

Examples:
  python3 scripts/tools/normalize_sprite_sheet.py input.png -o out.png --cell 64
  python3 scripts/tools/normalize_sprite_sheet.py sheet.png --cell 48 --cols 6 --rows 10
"""

from __future__ import annotations

import argparse
import math
import sys
from pathlib import Path

try:
    from PIL import Image
except ImportError as exc:  # pragma: no cover
    print("Pillow (PIL) is required: pip install Pillow", file=sys.stderr)
    raise SystemExit(2) from exc


def _almost_same(a: tuple[int, ...], b: tuple[int, ...], tolerance: int) -> bool:
    if len(a) != len(b):
        return False
    return all(abs(int(x) - int(y)) <= tolerance for x, y in zip(a, b))


def remove_background(
    im: Image.Image,
    bg: tuple[int, ...] | None = None,
    tolerance: int = 8,
) -> Image.Image:
    """Make near-background pixels transparent (RGBA)."""
    rgba = im.convert("RGBA")
    px = rgba.load()
    w, h = rgba.size
    if bg is None:
        bg = px[0, 0]
    # If background already transparent, keep alpha cut
    if len(bg) >= 4 and bg[3] <= tolerance:
        return rgba

    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    opx = out.load()
    for y in range(h):
        for x in range(w):
            c = px[x, y]
            if _almost_same(c[:3], bg[:3], tolerance):
                opx[x, y] = (0, 0, 0, 0)
            else:
                opx[x, y] = c
    return out


def content_bbox(frame: Image.Image) -> tuple[int, int, int, int] | None:
    """Bounding box of non-transparent pixels (left, top, right, bottom exclusive)."""
    alpha = frame.split()[-1]
    return alpha.getbbox()


def place_centered_feet(
    frame: Image.Image,
    cell_w: int,
    cell_h: int,
    pad: int = 1,
) -> Image.Image:
    """Paste content centered horizontally with feet on the bottom of the cell."""
    cell = Image.new("RGBA", (cell_w, cell_h), (0, 0, 0, 0))
    bbox = content_bbox(frame)
    if bbox is None:
        return cell

    left, top, right, bottom = bbox
    cropped = frame.crop((left, top, right, bottom))
    cw, ch = cropped.size

    max_w = max(1, cell_w - pad * 2)
    max_h = max(1, cell_h - pad * 2)
    scale = min(1.0, max_w / float(cw), max_h / float(ch))
    if scale < 1.0:
        nw = max(1, int(math.floor(cw * scale)))
        nh = max(1, int(math.floor(ch * scale)))
        cropped = cropped.resize((nw, nh), Image.Resampling.NEAREST)
        cw, ch = cropped.size

    x = (cell_w - cw) // 2
    y = cell_h - pad - ch  # feet on bottom
    if y < pad:
        y = pad
    cell.alpha_composite(cropped, (x, y))
    return cell


def normalize_sheet(
    src: Path,
    dst: Path,
    cell_w: int,
    cell_h: int,
    cols: int | None = None,
    rows: int | None = None,
    bg_tolerance: int = 8,
    pad: int = 1,
) -> dict:
    im = Image.open(src)
    cleaned = remove_background(im, tolerance=bg_tolerance)
    w, h = cleaned.size

    if cols is None:
        if w % cell_w != 0:
            raise ValueError(f"Sheet width {w} is not divisible by cell width {cell_w}")
        cols = w // cell_w
    if rows is None:
        if h % cell_h != 0:
            raise ValueError(f"Sheet height {h} is not divisible by cell height {cell_h}")
        rows = h // cell_h

    out_w, out_h = cols * cell_w, rows * cell_h
    out = Image.new("RGBA", (out_w, out_h), (0, 0, 0, 0))
    non_empty = 0

    for r in range(rows):
        for c in range(cols):
            box = (c * cell_w, r * cell_h, (c + 1) * cell_w, (r + 1) * cell_h)
            # Source may be larger/smaller than target grid; crop from source grid
            src_box = (
                c * (w // cols),
                r * (h // rows),
                (c + 1) * (w // cols),
                (r + 1) * (h // rows),
            )
            frame = cleaned.crop(src_box)
            # If source cell != target cell, fit into target via place_centered_feet
            if frame.size != (cell_w, cell_h):
                # Normalize into exact target cell size canvas first
                tmp = Image.new("RGBA", frame.size, (0, 0, 0, 0))
                tmp.alpha_composite(frame, (0, 0))
                placed = place_centered_feet(tmp, cell_w, cell_h, pad=pad)
            else:
                placed = place_centered_feet(frame, cell_w, cell_h, pad=pad)

            if content_bbox(placed) is not None:
                non_empty += 1
            out.alpha_composite(placed, (c * cell_w, r * cell_h))

    dst.parent.mkdir(parents=True, exist_ok=True)
    out.save(dst, format="PNG", optimize=True)
    return {
        "source": str(src),
        "output": str(dst),
        "cell": [cell_w, cell_h],
        "grid": [cols, rows],
        "frames_total": cols * rows,
        "frames_non_empty": non_empty,
        "size": [out_w, out_h],
    }


def build_parser() -> argparse.ArgumentParser:
    p = argparse.ArgumentParser(description="Normalize a sprite sheet for Godot (bg remove + feet align).")
    p.add_argument("input", type=Path, help="Input PNG sprite sheet")
    p.add_argument("-o", "--output", type=Path, default=None, help="Output PNG path")
    p.add_argument("--cell", type=int, default=None, help="Square cell size (e.g. 32, 48, 64)")
    p.add_argument("--cell-w", type=int, default=None, help="Cell width override")
    p.add_argument("--cell-h", type=int, default=None, help="Cell height override")
    p.add_argument("--cols", type=int, default=None, help="Optional column count override")
    p.add_argument("--rows", type=int, default=None, help="Optional row count override")
    p.add_argument("--bg-tolerance", type=int, default=8, help="Background color tolerance (0-255)")
    p.add_argument("--pad", type=int, default=1, help="Padding from cell edges in pixels")
    return p


def main(argv: list[str] | None = None) -> int:
    args = build_parser().parse_args(argv)
    src: Path = args.input
    if not src.is_file():
        print(f"Input not found: {src}", file=sys.stderr)
        return 1

    cell_w = args.cell_w or args.cell or 64
    cell_h = args.cell_h or args.cell or cell_w
    dst = args.output
    if dst is None:
        dst = src.with_name(f"{src.stem}_normalized_{cell_w}x{cell_h}.png")

    info = normalize_sheet(
        src=src,
        dst=dst,
        cell_w=cell_w,
        cell_h=cell_h,
        cols=args.cols,
        rows=args.rows,
        bg_tolerance=args.bg_tolerance,
        pad=args.pad,
    )
    print(
        "OK normalized sheet → {output} | cell={cell[0]}x{cell[1]} "
        "grid={grid[0]}x{grid[1]} non_empty={frames_non_empty}/{frames_total}".format(**info)
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
