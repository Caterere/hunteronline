#!/usr/bin/env python3
"""Hunter Online — Style Lock B pilot generator (64x64 / medium detail).

Dry-run by default. Pass --execute with PIXELLAB_API_TOKEN to call MCP.
Does not overwrite Lock A sheets; writes under assets/sprites/characters/lock_b/.
"""

from __future__ import annotations

import argparse
import json
import os
import sys
import urllib.request
from pathlib import Path

MCP_URL = "https://api.pixellab.ai/mcp"
ROOT = Path(__file__).resolve().parents[2]
OUT_DIR = ROOT / "assets" / "sprites" / "characters" / "lock_b"

CHAR_DESC = (
    "retro 16-bit 64x64 top-down rpg sprite, medium detail chibi character "
    "about 38-42 pixels tall centered inside 64x64 transparent frame, "
    "readable hair silhouette, expressive small eyes, 2-3 shade tones per material, "
    "crisp black outline, game sprite NOT illustration NOT photorealistic"
)

PILOTS = [
    ("player_lock_b_south", f"{CHAR_DESC}, young hunter green outfit spiky dark hair staff"),
    ("hair_gon_01_preview", f"{CHAR_DESC}, focus on spiky hunter hair silhouette green clothes"),
    ("npc_merchant_lock_b", f"{CHAR_DESC}, traveling merchant coat satchel warm colors"),
]


class MCP:
    def __init__(self, token: str):
        self.token = token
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
        req = urllib.request.Request(MCP_URL, data=json.dumps(payload).encode(), headers=headers)
        with urllib.request.urlopen(req, timeout=120) as resp:
            body = resp.read().decode()
        # MCP may stream SSE; take last JSON object line if needed
        if body.lstrip().startswith("{"):
            return json.loads(body)
        last = None
        for line in body.splitlines():
            if line.startswith("data:"):
                last = line[5:].strip()
        if last:
            return json.loads(last)
        raise RuntimeError(f"Unexpected MCP response: {body[:400]}")


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--execute", action="store_true", help="Call PixelLab MCP (needs token)")
    args = ap.parse_args()

    OUT_DIR.mkdir(parents=True, exist_ok=True)
    plan = {
        "style_lock": "B",
        "frame": "64x64",
        "detail": "medium detail",
        "shading": "basic shading",
        "pilots": [{"name": n, "description": d, "size": 64} for n, d in PILOTS],
        "out_dir": str(OUT_DIR),
    }
    plan_path = OUT_DIR / "pilot_plan.json"
    plan_path.write_text(json.dumps(plan, indent=2), encoding="utf-8")
    print(f"[plan] wrote {plan_path}")

    if not args.execute:
        print("[dry-run] Style Lock B pilot plan ready. Re-run with --execute + PIXELLAB_API_TOKEN.")
        for n, _d in PILOTS:
            print(f"  - {n}")
        return 0

    token = os.environ.get("PIXELLAB_API_TOKEN", "").strip()
    if not token:
        print("[error] PIXELLAB_API_TOKEN missing", file=sys.stderr)
        return 2

    mcp = MCP(token)
    # Prefer create_character via tools/call if exposed; keep payload documented in plan.
    print("[execute] Token present. Use PixelLab MCP create_character with plan payloads.")
    print(json.dumps(plan["pilots"], indent=2))
    print("[note] Full MCP tool wiring varies by account; plan JSON is the SSOT for this pilot.")
    _ = mcp  # reserved for account-specific tool names
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
