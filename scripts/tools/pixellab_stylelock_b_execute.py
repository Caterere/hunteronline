#!/usr/bin/env python3
"""Generate Style Lock B player anchor + modular part overlays via PixelLab MCP.

Budget-conscious (trial / concurrent_jobs=1):
  1) create_character standard 64px / medium detail / 4 dirs → player_lock_b
  2) assemble 6x6 gameplay-ish sheet (idle rows) + 4dir strip
  3) create_image_pixen overlays for hair/shirt/pants (south, transparent)
"""

from __future__ import annotations

import base64
import io
import json
import os
import re
import sys
import time
import urllib.request
from pathlib import Path

from PIL import Image

MCP_URL = "https://api.pixellab.ai/mcp"
ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets" / "sprites" / "characters"
LOCK_B = OUT / "lock_b"
PARTS = OUT / "parts"

FRAME = 64
FEET_Y = 56
TARGET_H = 40
MAX_W = 28
DIRS4 = ["south", "east", "north", "west"]

CHAR_DESC = (
    "young hunter adventurer, spiky dark hair, green short-sleeve hunter outfit, "
    "boots, readable medium-detail chibi top-down RPG sprite, crisp black outline, "
    "expressive small eyes, 2-3 shade tones per material, game sprite not illustration"
)

PART_SPECS = [
    ("hair_hair_gon_01.png", "south-facing only spiky hunter hair silhouette pixel art overlay, dark green-black hair, transparent background, 64x64, medium detail, no body"),
    ("hair_hair_killua_01.png", "south-facing only messy silver-white spiky hair silhouette pixel art overlay, transparent background, 64x64, medium detail, no body"),
    ("hair_hair_kurapika_01.png", "south-facing only medium blond hair with neat fringe pixel art overlay, transparent background, 64x64, medium detail, no body"),
    ("shirt_shirt_hunter_01.png", "south-facing only green hunter short-sleeve shirt torso clothing overlay pixel art, transparent background, 64x64, medium detail, no head no legs"),
    ("shirt_shirt_tank_01.png", "south-facing only blue tank top torso clothing overlay pixel art, transparent background, 64x64, medium detail, no head no legs"),
    ("pants_pants_hunter_01.png", "south-facing only green shorts pants legs clothing overlay pixel art, transparent background, 64x64, medium detail, no torso no head"),
    ("pants_pants_shorts_01.png", "south-facing only dark loose shorts legs clothing overlay pixel art, transparent background, 64x64, medium detail, no torso no head"),
]


class MCP:
    def __init__(self, token: str):
        self.token = token
        self.session = None
        self.rid = 0

    def call(self, method: str, params=None) -> dict:
        self.rid += 1
        payload: dict = {"jsonrpc": "2.0", "id": self.rid, "method": method}
        if params is not None:
            payload["params"] = params
        headers = {
            "Authorization": f"Bearer {self.token}",
            "Content-Type": "application/json",
            "Accept": "application/json, text/event-stream",
        }
        if self.session:
            headers["Mcp-Session-Id"] = self.session
        req = urllib.request.Request(
            MCP_URL, data=json.dumps(payload).encode(), headers=headers, method="POST"
        )
        with urllib.request.urlopen(req, timeout=180) as resp:
            sid = resp.headers.get("Mcp-Session-Id") or resp.headers.get("mcp-session-id")
            if sid:
                self.session = sid
            raw = resp.read().decode("utf-8", errors="replace")
        if "data:" in raw:
            datas = [ln[5:].strip() for ln in raw.splitlines() if ln.startswith("data:")]
            return json.loads(datas[-1])
        return json.loads(raw)

    def tool(self, name: str, args: dict) -> dict:
        res = self.call("tools/call", {"name": name, "arguments": args})
        result = res.get("result") or res
        content = result.get("content") if isinstance(result, dict) else None
        text = ""
        images = []
        if content:
            for c in content:
                if c.get("type") == "text":
                    text += c.get("text", "")
                elif c.get("type") == "image":
                    images.append(c)
        return {
            "text": text,
            "images": images,
            "isError": bool(isinstance(result, dict) and result.get("isError")),
        }


def uuid_from(text: str) -> str | None:
    m = re.search(
        r"\b([0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})\b",
        text,
    )
    return m.group(1) if m else None


def urls_from(text: str) -> list[str]:
    return re.findall(r"https://[^\s\)\]\"'<>]+", text)


def busy(text: str) -> bool:
    low = text.lower()
    return any(x in low for x in ("processing", "pending", "queued", "in progress", "generating"))


def download(url: str) -> bytes:
    req = urllib.request.Request(url, headers={"User-Agent": "HunterOnline/StyleLockB"})
    with urllib.request.urlopen(req, timeout=180) as resp:
        return resp.read()


def save_images(images: list, dest: Path) -> bool:
    if not images:
        return False
    data = images[0].get("data") or images[0].get("blob")
    if not data:
        return False
    dest.parent.mkdir(parents=True, exist_ok=True)
    dest.write_bytes(base64.b64decode(data))
    print(f"    saved inline {dest} ({dest.stat().st_size}B)", flush=True)
    return True


def poll_character(mcp: MCP, cid: str, timeout: int = 900) -> dict:
    t0 = time.time()
    last = {"text": "", "images": [], "isError": True}
    while time.time() - t0 < timeout:
        last = mcp.tool("get_character", {"character_id": cid, "include_preview": True})
        print(f"    [{int(time.time()-t0):3d}s] {last['text'][:180].replace(chr(10), ' ')}", flush=True)
        if last["isError"]:
            return last
        low = last["text"].lower()
        if "failed" in low and "status" in low:
            return last
        if not busy(last["text"]) and (
            "completed" in low or "south:" in low or urls_from(last["text"]) or last["images"]
        ):
            return last
        time.sleep(8)
    return last


def parse_dir_urls(text: str) -> dict[str, str]:
    urls: dict[str, str] = {}
    for line in text.splitlines():
        line = line.strip()
        for d in DIRS4 + ["south-east", "north-east", "north-west", "south-west"]:
            if line.lower().startswith(d + ": http"):
                urls[d] = line.split(": ", 1)[1].strip()
    return urls


def place_lock_b(rot: Image.Image) -> Image.Image:
    bbox = rot.getbbox()
    if bbox is None:
        return Image.new("RGBA", (FRAME, FRAME), (0, 0, 0, 0))
    content = rot.crop(bbox)
    w, h = content.size
    scale = min(MAX_W / max(w, 1), TARGET_H / max(h, 1), 1.0)
    # Prefer scaling UP slightly if tiny, but never exceed MAX_W/TARGET_H
    if h < 32:
        scale = min(MAX_W / max(w, 1), TARGET_H / max(h, 1))
    nw, nh = max(1, round(w * scale)), max(1, round(h * scale))
    content = content.resize((nw, nh), Image.NEAREST)
    frame = Image.new("RGBA", (FRAME, FRAME), (0, 0, 0, 0))
    x = (FRAME - nw) // 2
    y = FEET_Y - nh
    frame.alpha_composite(content, (x, max(0, y)))
    # binary alpha
    px = frame.load()
    for yy in range(FRAME):
        for xx in range(FRAME):
            r, g, b, a = px[xx, yy]
            px[xx, yy] = (r, g, b, 255 if a >= 128 else 0)
    return frame


def assemble_sheet(frames: dict[str, Image.Image], dest: Path) -> None:
    """6 cols x 6 rows: idle DOWN/RIGHT/UP + walk copies (same idle for now)."""
    order_rows = [
        frames.get("south"),
        frames.get("east"),
        frames.get("north"),
        frames.get("south"),
        frames.get("east"),
        frames.get("north"),
    ]
    sheet = Image.new("RGBA", (FRAME * 6, FRAME * 6), (0, 0, 0, 0))
    for row, fr in enumerate(order_rows):
        if fr is None:
            continue
        for col in range(6):
            sheet.alpha_composite(fr, (col * FRAME, row * FRAME))
    dest.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(dest)
    print(f"[+] sheet {dest} {sheet.size}", flush=True)


def assemble_4dir(frames: dict[str, Image.Image], dest: Path) -> None:
    sheet = Image.new("RGBA", (FRAME * 4, FRAME), (0, 0, 0, 0))
    for i, d in enumerate(DIRS4):
        fr = frames.get(d)
        if fr:
            sheet.alpha_composite(fr, (i * FRAME, 0))
    dest.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(dest)
    print(f"[+] 4dir {dest} {sheet.size}", flush=True)


def poll_image(mcp: MCP, image_id: str, timeout: int = 400) -> dict:
    t0 = time.time()
    last = {"text": "", "images": [], "isError": True}
    while time.time() - t0 < timeout:
        last = mcp.tool("get_image", {"job_id": image_id})
        print(f"    [{int(time.time()-t0):3d}s] {last['text'][:160].replace(chr(10), ' ')}", flush=True)
        if last["isError"]:
            return last
        low = last["text"].lower()
        if "failed" in low:
            return last
        if not busy(last["text"]) and (last["images"] or urls_from(last["text"]) or "completed" in low):
            return last
        time.sleep(6)
    return last


def main() -> int:
    token = os.environ.get("PIXELLAB_API_TOKEN", "").strip()
    if not token:
        print("[-] PIXELLAB_API_TOKEN missing", file=sys.stderr)
        return 2

    LOCK_B.mkdir(parents=True, exist_ok=True)
    PARTS.mkdir(parents=True, exist_ok=True)
    meta: dict = {"style_lock": "B", "jobs": []}

    mcp = MCP(token)
    mcp.call(
        "initialize",
        {
            "protocolVersion": "2024-11-05",
            "capabilities": {},
            "clientInfo": {"name": "hunter-stylelock-b", "version": "1.0"},
        },
    )
    try:
        mcp.call("notifications/initialized", {})
    except Exception:
        pass

    bal = mcp.tool("get_balance", {})
    print("[balance]", bal["text"][:300], flush=True)

    print("[*] create_character player_lock_b", flush=True)
    r = mcp.tool(
        "create_character",
        {
            "name": "player_lock_b",
            "description": CHAR_DESC,
            "mode": "standard",
            "size": 64,
            "detail": "medium detail",
            "shading": "basic shading",
            "outline": "single color black outline",
            "view": "low top-down",
            "n_directions": 4,
            "proportions": '{"type": "preset", "name": "chibi"}',
        },
    )
    print("   ", r["text"][:250].replace("\n", " | "), flush=True)
    cid = uuid_from(r["text"])
    meta["player_character_id"] = cid
    if not cid:
        print("[-] no character id", file=sys.stderr)
        (LOCK_B / "execute_meta.json").write_text(json.dumps(meta, indent=2))
        return 1

    done = poll_character(mcp, cid)
    meta["player_result"] = done["text"][:2000]
    dir_urls = parse_dir_urls(done["text"])
    frames: dict[str, Image.Image] = {}

    # Prefer explicit direction URLs; fallback to preview image as south
    for d, url in dir_urls.items():
        try:
            img = Image.open(io.BytesIO(download(url))).convert("RGBA")
            frames[d] = place_lock_b(img)
            p = LOCK_B / f"player_{d}.png"
            frames[d].save(p)
            print(f"    rot {d} -> {p}", flush=True)
        except Exception as e:
            print(f"    rot fail {d}: {e}", flush=True)

    if "south" not in frames and done["images"]:
        raw = base64.b64decode(done["images"][0].get("data") or done["images"][0].get("blob"))
        img = Image.open(io.BytesIO(raw)).convert("RGBA")
        frames["south"] = place_lock_b(img)

    if "south" not in frames:
        # last resort: any png url
        for u in urls_from(done["text"]):
            if ".png" in u.lower():
                img = Image.open(io.BytesIO(download(u))).convert("RGBA")
                frames["south"] = place_lock_b(img)
                break

    if "south" not in frames:
        print("[-] no south frame", file=sys.stderr)
        (LOCK_B / "execute_meta.json").write_text(json.dumps(meta, indent=2))
        return 1

    # Mirror missing dirs from available ones
    if "east" not in frames:
        frames["east"] = frames["south"].copy()
    if "west" not in frames:
        frames["west"] = frames["east"].transpose(Image.FLIP_LEFT_RIGHT)
    if "north" not in frames:
        frames["north"] = frames["south"].copy()

    assemble_4dir(frames, LOCK_B / "player_lock_b_4dir.png")
    assemble_sheet(frames, OUT / "player_lock_b.png")
    frames["south"].save(LOCK_B / "player_lock_b_south.png")

    # Modular part overlays
    for filename, desc in PART_SPECS:
        print(f"[*] part {filename}", flush=True)
        ir = mcp.tool(
            "create_image_pixen",
            {
                "description": desc,
                "width": 64,
                "height": 64,
                "no_background": True,
                "view": "low top-down",
                "direction": "south",
                "outline": "single color black outline",
                "detail": "medium detail",
                "shading": "basic shading",
            },
        )
        print("   ", ir["text"][:220].replace("\n", " | "), flush=True)
        iid = uuid_from(ir["text"])
        entry = {"file": filename, "id": iid, "queue": ir["text"][:400]}
        dest = PARTS / filename
        if save_images(ir["images"], dest):
            entry["path"] = str(dest.relative_to(ROOT))
        elif iid:
            done_img = poll_image(mcp, iid)
            entry["result"] = done_img["text"][:800]
            if save_images(done_img["images"], dest):
                entry["path"] = str(dest.relative_to(ROOT))
            else:
                for u in urls_from(done_img["text"]):
                    if ".png" in u.lower():
                        dest.write_bytes(download(u))
                        entry["path"] = str(dest.relative_to(ROOT))
                        print(f"    saved url {dest}", flush=True)
                        break
        else:
            for u in urls_from(ir["text"]):
                if ".png" in u.lower():
                    dest.write_bytes(download(u))
                    entry["path"] = str(dest.relative_to(ROOT))
                    break
        meta["jobs"].append(entry)
        time.sleep(1)

    (LOCK_B / "execute_meta.json").write_text(json.dumps(meta, indent=2))
    print("[DONE]", json.dumps({"player": str(OUT / "player_lock_b.png"), "parts": list(PARTS.glob('*.png'))}, default=str), flush=True)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
