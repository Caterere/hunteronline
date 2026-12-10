# BIBLE 16 — PIXEL ART STYLE LOCK B (DETAILED)
## Hunter Online — Single Source of Truth para PERSONAGENS 2D

> **Versão ativa:** **Style Lock B** (`detailed_topdown_v1`) — personagens **mais detalhados**, otimizados para geração por IA (PixelLab).
> **Style Lock A (legado):** 48×48 / low-detail / ~20 px — **deprecated**. Assets A permanecem jogáveis até regeneração; novos personagens **devem** seguir B.
>
> **Escopo SSOT:** style lock de **personagens / NPCs / enemies humanoides**.
> **Mundo / tiles / props / pipeline:** ver
> [`PIXEL_ART_PRODUCTION_BIBLE.md`](PIXEL_ART_PRODUCTION_BIBLE.md) +
> [`ART_PIPELINE_CANON.md`](ART_PIPELINE_CANON.md).
> **Prompts PixelLab:** [`../guides/PIXELLAB_PROMPT_LIBRARY.md`](../guides/PIXELLAB_PROMPT_LIBRARY.md).

---

### 1. PRINCÍPIO SUPREMO (LOCK B)

O Style Lock A priorizava simplicidade extrema. Isso deixava sprites **pobres em leitura de identidade** e **difíceis de gerar bem via IA**.

**Style Lock B** inverte a prioridade para personagens:

> **Identidade legível + detalhe controlado + escala de jogo coerente.**

"Mais detalhado" **é permitido e desejado** em:
- silhueta de cabelo;
- volume de roupa;
- 2–3 tons de sombra por material;
- olhos com mais presença;
- acessórios característicos.

Ainda **é proibido**:
- arte fotorealista / painterly;
- anti-aliasing suave nas bordas do corpo;
- 128×128+ como frame de gameplay;
- micro-ruído que some em 1× no viewport 640×360.

---

### 2. NÚMEROS CANÔNICOS — STYLE LOCK B

| Métrica | Valor Canônico (Lock B) | Limite Aceitável | Lock A (legado) |
| :--- | :--- | :--- | :--- |
| **Canvas do Frame** | **64×64** | **64×64** fixos | 48×48 |
| **Altura do Personagem (Idle/Walk)** | **36 a 42 px** | **32 a 46 px** | 20–22 px |
| **Largura do Personagem (Idle/Walk)** | **20 a 26 px** | **18 a 30 px** | 13–15 px |
| **Ocupação no Frame** | **~22% a 35%** | **< 45%** | ~12–15% |
| **Baseline dos Pés (Solo)** | **Y = 56** | **Y = 54 a 58** | Y ≈ 42 |
| **Top Padding** | **12 a 18 px** | **≥ 8 px** | 20–23 |
| **Bottom Padding** | **6 a 8 px** | **≥ 4 px** | ~5 |
| **Cores Únicas por Frame** | **16 a 24** | **≤ 32** | ≤ 14 |
| **Cores Totais na Spritesheet** | **24 a 40** | **≤ 56** | ≤ 22 |
| **Proporção Corporal** | **Chibi médio (~2.8–3.2 cabeças)** | **2.6 a 3.5** | ~2.5 |
| **Shading** | **basic → medium** (2–3 tons/material) | sem soft gradient | flat only |
| **Detail (PixelLab)** | **`medium detail`** | nunca `high detail` fotoreal | `low detail` |

**Âncora de transição:**
- Legado gameplay atual: `res://assets/sprites/characters/player.png` (Lock A sheet 6×10).
- Alvo Lock B (quando gerado): `res://assets/sprites/characters/player_lock_b.png` + parts em `assets/sprites/characters/parts/`.
- Referências de identidade (não de densidade): `assets/reference/cast_refs/`.

Até existir `player_lock_b.png` aprovado, o **prompt Lock B** abaixo é a âncora textual obrigatória.

---

### 3. ANATOMIA — O QUE MUDA NO LOCK B

#### 3.1. Cabeça e Rosto
- Cabeça ~14–18 px de altura (cabelo incluso).
- Olhos: **2×2 a 3×3 px** permitidos; highlight de 1 px opcional.
- Esclera mínima (1 px) **permitida** se não poluir a silhueta.
- Boca/nariz: **opcionais** em 1–2 px só quando a identidade exigir (ex.: sorriso Hisoka); idle pode omitir.

#### 3.2. Cabelo
- Massas legíveis **com** 2–3 tons e recortes de mecha.
- Fios individuais ainda **proibidos** em massa; mechas em bloco **ok**.

#### 3.3. Tronco e Roupas
- Volume de roupa legível (gola, cinto, bolso grande, aba).
- Até **1 detalhe signature** por peça (ex.: licença Hunter, brinco Kurta).
- Sem rugas densas; sem costura microscópica.

#### 3.4. Sombra no Solo
- Elipse sob os pés em Y≈55–57.
- Alpha ~40–60%; largura ~14–18 px; altura 2–3 px.

---

### 4. PALETA

Não há mais teto rígido de 15 cores mestres. Preferir:
- 2–3 tons por material (base + sombra + highlight opcional);
- contorno externo escuro (`#000000` / `#0c0e19`);
- alpha binário no corpo (sem soft AA).

Arquivo legado: `res://assets/sprites/characters/master_palette.png` (Lock A).
Lock B pode expandir paletas por personagem, desde que o validador passe.

---

### 5. SEPARAÇÃO ESTILO × IDENTIDADE

Ao gerar (Gon, Killua, mercador, guarda…):

- **Muda:** cabelo, roupa, acessório, paleta, arma signature.
- **Não muda:** frame 64×64, baseline ~Y56, proporção chibi média, bordas rígidas, perspectiva top-down baixa.

---

### 6. PIXELLAB — CHAMADA PADRÃO (LOCK B)

```json
{
  "name": "NomeDoPersonagem",
  "description": "retro 16-bit 64x64 top-down rpg sprite, medium detail chibi character about 38-42 pixels tall centered in transparent 64x64 frame, readable hair silhouette, expressive but small eyes, 2-3 shade tones per material, crisp black outline, game sprite NOT illustration NOT photorealistic",
  "mode": "standard",
  "size": 64,
  "detail": "medium detail",
  "shading": "basic shading",
  "outline": "single color black outline",
  "view": "low top-down",
  "n_directions": 4,
  "proportions": "{\"type\": \"preset\", \"name\": \"chibi\"}"
}
```

> [!WARNING]
> - Frame de gameplay: **64**, não 48 (Lock A) e não 128.
> - Preferir `medium detail` + `basic shading`. Evitar `high detail` fotoreal.
> - Se altura idle < 32 ou > 46 px → rejeitar / refitar.
> - Pipeline híbrido (south → fit → v3 8dir) continua válido; **target de fit sobe para ~38–42 px / pés Y≈56**.

Para personagens únicos: `create-character-v3` / rotações 8dir conforme Prompt Library, sempre com números Lock B.

---

### 7. CHECKLIST DE ACEITAÇÃO (LOCK B)

- [ ] Frame **64×64** (folha múltiplo exato).
- [ ] Altura idle 32–46 px; largura 18–30 px.
- [ ] Pés em Y=54–58.
- [ ] Top padding ≥ 8 px.
- [ ] Shading em blocos (2–3 tons); sem soft gradient / dithering.
- [ ] Alpha binário no corpo.
- [ ] ≤ 32 cores/frame; ≤ 56 na folha.
- [ ] Identidade legível a 1× no viewport do jogo.
- [ ] `tools/validate_sprite_style.gd` aprovou (modo Lock B).

---

### 8. VALIDADOR

```bash
godot --headless -s tools/validate_sprite_style.gd -- "res://assets/sprites/characters/SEU_SPRITE.png"
```

Constantes do validador espelham a tabela da §2 (Lock B).
Para auditar assets Lock A legados: passe `-- --legacy-lock-a` (só diagnóstico).

---

### 9. MIGRAÇÃO A → B

1. Novos prompts / regenerações usam **somente Lock B**.
2. Player / NPCs Lock A continuam em jogo até batch de regen.
3. Character Creator já persiste aparência modular (`CharacterAppearance`) independente do sheet.
4. Quando `player_lock_b.png` for aprovado, atualizar `CharacterRenderer.TEXTURE_BASE_PLAYER` e o Player.
5. Registrar assets novos em `docs/systems/ASSET_REGISTRY.md`.

---

### 10. CHARACTER CREATOR (VISUAL)

A criação de personagem deve oferecer:
- preview animado (idle/walk) em escala ampliada;
- seleção de peças (cabelo, pele, camisa, calça, acessório);
- cores de cabelo/roupa aplicadas via shader `character_color_customizer.gdshader`;
- persistência em `PlayerData.character_appearance` + save.

Peças reais Lock B vivem em:
`res://assets/sprites/characters/parts/`
enquanto não existirem, o renderer usa o sheet base + shader + labels de peça.
