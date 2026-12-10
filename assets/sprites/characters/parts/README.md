# Character parts (Style Lock B)

## Status

PixelLab `character_equipment` (paperdoll layers) requires **tier 1+** and is
unavailable on the trial plan. Until then:

1. **Base / variants** live as full character sheets:
   - `../player_lock_b.png` — default hunter anchor (approved Lock B)
   - `../player_lock_b_<hair_id|shirt_id>.png` — creator variants
   - Sources / rotations under `../lock_b/` and `../lock_b/variants/`

2. **Bust reference exports** (not gameplay overlays) are in
   `../lock_b/bust_refs/` — kept for art direction only.

## Naming for future true overlays

When equipment layers are available:

- `hair_<id>.png` / `shirt_<id>.png` / `pants_<id>.png`
- Prefer multi-frame sheets matching the active player grid (6×6 of 64×64 for Lock B)

`CharacterRenderer` already loads overlays from this folder when present.
