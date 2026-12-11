# Modular Character Parts — Style Lock B (procedural)

Generated **without PixelLab** by `scripts/tools/generate_lock_b_modular_pack.py`.

## Style lock (same for every part / NPC / enemy)

- Frame: **64×64**
- Silhouette: ~38–42 px tall, feet at **Y≈56**
- Outline + 2–3 shade language
- Sheets: **6×6** (384×384) for layered parts / player; **8dir** (512×64) for NPCs/enemies

## Naming

| Layer | File pattern | Example |
|-------|--------------|---------|
| Body | `body_<id>.png` | `body_body_male_01.png` |
| Eyes | `eyes_<id>.png` | `eyes_eyes_wide.png` |
| Hair | `hair_<id>.png` | `hair_hair_gon_01.png` |
| Shirt | `shirt_<id>.png` | `shirt_shirt_hunter_01.png` |
| Pants | `pants_<id>.png` | `pants_pants_hunter_01.png` |
| Shoes | `shoes_<id>.png` | `shoes_shoes_boots_01.png` |
| Accessory | `accessory_<id>.png` | `accessory_acc_hunter_license.png` |

Creator IDs (in `CharacterAppearance`) omit the duplicated prefix: `hair_gon_01`, `eyes_wide`, etc. The renderer resolves `parts/<prefix>_<id>.png`.

Parts use **neutral greys** so the creator can tint hair / clothes / eyes via `Sprite2D.modulate`.

## Full composed sheets

- Presets: `../lock_b/procedural/{gon,killua,kurapika,leorio,hisoka}_sheet.png`
- Player aliases: `../player_lock_b.png`, `../player_lock_b_hair_*.png`
- Cast binders: `../npc_*_8dir.png`, `../enemy_*_8dir.png`

Regenerate:

```bash
python3 scripts/tools/generate_lock_b_modular_pack.py
```
