class_name CharacterAssetDatabase
extends RefCounted

# ============================================================
# HUNTER ONLINE - CHARACTER ASSET DATABASE & PRESETS
# ============================================================
#
# Catálogo central de partes modulares, paletas de cores,
# presets canônicos (Gon, Killua, Kurapika, Leorio) e gerador
# aleatório de NPCs e personagens com regras de estilo.
#
# ============================================================

const HAIR_STYLES: Array[Dictionary] = [
	{"id": "hair_custom_01", "name": "Camada Assimétrica", "layer": "hair_front", "color": Color(0.36, 0.23, 0.15, 1.0)},
	{"id": "hair_ponytail_01", "name": "Rabo de Cavalo Marcial", "layer": "hair_front", "color": Color(0.2, 0.15, 0.1, 1.0)},
	{"id": "hair_afro_01", "name": "Volume Urbano", "layer": "hair_front", "color": Color(0.15, 0.1, 0.05, 1.0)},
	{"id": "hair_gon_01", "name": "Espetado Alto", "layer": "hair_front", "color": Color(0.12, 0.10, 0.08, 1.0)},
	{"id": "hair_killua_01", "name": "Desfiado Lateral", "layer": "hair_front", "color": Color(0.85, 0.85, 0.90, 1.0)},
	{"id": "hair_kurapika_01", "name": "Médio com Franja", "layer": "hair_front", "color": Color(0.75, 0.55, 0.25, 1.0)},
	{"id": "hair_leorio_01", "name": "Curto Social", "layer": "hair_front", "color": Color(0.12, 0.10, 0.08, 1.0)},
	{"id": "hair_hisoka_01", "name": "Gel Sweep", "layer": "hair_front", "color": Color(0.55, 0.15, 0.35, 1.0)},
	{"id": "hair_bald_01", "name": "Careca", "layer": "none", "color": Color.WHITE}
]

const EYE_STYLES: Array[Dictionary] = [
	{"id": "eyes_01", "name": "Pontos Clássicos", "color": Color(0.12, 0.1, 0.1, 1.0)},
	{"id": "eyes_dot", "name": "Olhar Neutro", "color": Color(0.1, 0.1, 0.12, 1.0)},
	{"id": "eyes_wide", "name": "Olhos Largos", "color": Color(0.15, 0.35, 0.85, 1.0)},
	{"id": "eyes_scar", "name": "Olhar Escarlate", "color": Color(0.85, 0.15, 0.2, 1.0)},
]

const SHIRT_STYLES: Array[Dictionary] = [
	{"id": "shirt_dark_01", "name": "Jaqueta Tática", "color": Color(0.28, 0.38, 0.50, 1.0)},
	{"id": "shirt_tank_01", "name": "Regata de Treino", "color": Color(0.15, 0.35, 0.75, 1.0)},
	{"id": "shirt_hoodie_01", "name": "Moletom Casual", "color": Color(0.45, 0.25, 0.35, 1.0)},
	{"id": "shirt_hunter_01", "name": "Camiseta Aventura", "color": Color(0.25, 0.45, 0.35, 1.0)},
	{"id": "shirt_suit_01", "name": "Camisa Social", "color": Color(0.95, 0.95, 0.95, 1.0)},
	{"id": "shirt_tabard_01", "name": "Túnica Cerimonial", "color": Color(0.20, 0.35, 0.70, 1.0)}
]

const PANTS_STYLES: Array[Dictionary] = [
	{"id": "pants_combat_01", "name": "Calça Cargo", "color": Color(0.28, 0.30, 0.34, 1.0)},
	{"id": "pants_shorts_01", "name": "Bermuda Folgada", "color": Color(0.2, 0.2, 0.28, 1.0)},
	{"id": "pants_hunter_01", "name": "Shorts de Aventura", "color": Color(0.22, 0.32, 0.28, 1.0)},
	{"id": "pants_suit_01", "name": "Calça Social", "color": Color(0.12, 0.15, 0.25, 1.0)},
	{"id": "pants_white_01", "name": "Calça Clara", "color": Color(0.92, 0.92, 0.95, 1.0)}
]

const ACCESSORY_STYLES: Array[Dictionary] = [
	{"id": "none", "name": "Nenhum", "color": Color.WHITE},
	{"id": "acc_hunter_license", "name": "Licença Hunter", "color": Color(1.0, 0.85, 0.2, 1.0)},
	{"id": "acc_sunglasses_01", "name": "Óculos Escuros", "color": Color(0.1, 0.1, 0.1, 1.0)},
	{"id": "acc_earring_kurta", "name": "Brinco de Rubi", "color": Color(0.85, 0.15, 0.2, 1.0)},
	{"id": "acc_bandage_face", "name": "Curativo de Batalha", "color": Color(0.9, 0.85, 0.75, 1.0)}
]

const SKIN_TONES: Array[Color] = [
	Color(1.0, 0.88, 0.76, 1.0),   # Tom Claro Padrão
	Color(0.95, 0.82, 0.68, 1.0),  # Tom Claro Quente
	Color(0.85, 0.68, 0.52, 1.0),  # Tom Bronzeado
	Color(0.68, 0.50, 0.38, 1.0),  # Tom Morena
	Color(0.48, 0.34, 0.24, 1.0),  # Tom Escuro Intenso
	Color(0.92, 0.92, 0.98, 1.0)   # Tom Pálido Frio
]


# ============================================================
# PRESETS CANÔNICOS E ARQUÉTIPOS
# ============================================================

static func obter_preset(preset_name: String) -> Resource:
	var script_res = load("res://entities/character_creator/CharacterAppearance.gd")
	var app = script_res.new()
	
	match preset_name.to_upper():
		"CUSTOM", "DEFAULT", "PLAYER":
			app.character_id = "custom_hunter"
			app.name = "Hunter"
			app.body_id = "body_male_01"
			app.skin_tone = Color(0.95, 0.80, 0.68, 1.0)
			app.hair_id = "hair_custom_01"
			app.hair_color = Color(0.42, 0.26, 0.16, 1.0)
			app.eyes_id = "eyes_01"
			app.eyes_color = Color(0.12, 0.12, 0.14, 1.0)
			app.shirt_id = "shirt_dark_01"
			app.shirt_color = Color(0.22, 0.40, 0.72, 1.0)
			app.pants_id = "pants_combat_01"
			app.pants_color = Color(0.18, 0.18, 0.22, 1.0)
			app.shoes_id = "shoes_boots_01"
			app.shoes_color = Color(0.14, 0.12, 0.12, 1.0)
			app.accessory_id = "none"

		"GON":
			app.character_id = "preset_gon"
			app.name = "Gon Freecss"
			app.body_id = "body_male_01"
			app.skin_tone = Color(1.0, 0.88, 0.76, 1.0)
			app.hair_id = "hair_gon_01"
			app.hair_color = Color(0.08, 0.14, 0.08, 1.0)
			app.eyes_id = "eyes_01"
			app.eyes_color = Color(0.55, 0.35, 0.15, 1.0)
			app.shirt_id = "shirt_hunter_01"
			app.shirt_color = Color(0.18, 0.58, 0.25, 1.0)
			app.pants_id = "pants_hunter_01"
			app.pants_color = Color(0.15, 0.48, 0.22, 1.0)
			app.shoes_id = "shoes_boots_01"
			app.shoes_color = Color(0.2, 0.45, 0.2, 1.0)
			app.accessory_id = "acc_hunter_license"
			
		"KILLUA":
			app.character_id = "preset_killua"
			app.name = "Killua Zoldyck"
			app.body_id = "body_male_01"
			app.skin_tone = Color(0.95, 0.94, 0.98, 1.0)
			app.hair_id = "hair_killua_01"
			app.hair_color = Color(0.94, 0.95, 0.98, 1.0)
			app.eyes_id = "eyes_wide"
			app.eyes_color = Color(0.15, 0.35, 0.85, 1.0)
			app.shirt_id = "shirt_tank_01"
			app.shirt_color = Color(0.18, 0.22, 0.45, 1.0)
			app.pants_id = "pants_shorts_01"
			app.pants_color = Color(0.22, 0.22, 0.28, 1.0)
			app.shoes_id = "shoes_boots_01"
			app.shoes_color = Color(0.45, 0.25, 0.55, 1.0)
			app.accessory_id = "none"
			
		"KURAPIKA":
			app.character_id = "preset_kurapika"
			app.name = "Kurapika"
			app.body_id = "body_male_01"
			app.skin_tone = Color(1.0, 0.92, 0.82, 1.0)
			app.hair_id = "hair_kurapika_01"
			app.hair_color = Color(0.98, 0.88, 0.35, 1.0)
			app.eyes_id = "eyes_scar"
			app.eyes_color = Color(0.85, 0.15, 0.2, 1.0) # Olhos Escarlates
			app.shirt_id = "shirt_tabard_01"
			app.shirt_color = Color(0.15, 0.35, 0.85, 1.0)
			app.pants_id = "pants_white_01"
			app.pants_color = Color(0.95, 0.95, 0.98, 1.0)
			app.shoes_id = "shoes_boots_01"
			app.shoes_color = Color(0.25, 0.25, 0.55, 1.0)
			app.accessory_id = "acc_earring_kurta"
			
		"LEORIO":
			app.character_id = "preset_leorio"
			app.name = "Leorio Paradinight"
			app.body_id = "body_male_01"
			app.skin_tone = Color(0.92, 0.78, 0.65, 1.0)
			app.hair_id = "hair_leorio_01"
			app.hair_color = Color(0.12, 0.10, 0.08, 1.0)
			app.eyes_id = "eyes_01"
			app.eyes_color = Color(0.2, 0.15, 0.1, 1.0)
			app.shirt_id = "shirt_suit_01"
			app.shirt_color = Color(0.95, 0.95, 0.95, 1.0)
			app.pants_id = "pants_suit_01"
			app.pants_color = Color(0.12, 0.15, 0.25, 1.0)
			app.shoes_id = "shoes_boots_01"
			app.shoes_color = Color(0.1, 0.1, 0.1, 1.0)
			app.accessory_id = "acc_sunglasses_01"

		"HISOKA":
			app.character_id = "preset_hisoka"
			app.name = "Hisoka Morow"
			app.body_id = "body_male_01"
			app.skin_tone = Color(0.97, 0.90, 0.86, 1.0)
			app.hair_id = "hair_hisoka_01"
			app.hair_color = Color(0.85, 0.2, 0.5, 1.0) # Magenta vivo
			app.eyes_id = "eyes_wide"
			app.eyes_color = Color(0.9, 0.75, 0.1, 1.0) # Olhar dourado
			app.shirt_id = "shirt_tank_01"
			app.shirt_color = Color(0.85, 0.28, 0.6, 1.0)
			app.jacket_id = "jacket_none"
			app.jacket_color = Color(0.15, 0.75, 0.75, 1.0)
			app.pants_id = "pants_shorts_01"
			app.pants_color = Color(0.95, 0.95, 0.98, 1.0)
			app.shoes_id = "shoes_boots_01"
			app.shoes_color = Color(0.2, 0.2, 0.25, 1.0)
			app.accessory_id = "acc_bandage_face"
			app.accessory_color = Color(0.9, 0.2, 0.5, 1.0)
			app.effect_id = "bungee_gum_aura"
			app.effect_color = Color(0.92, 0.2, 0.65, 0.8)

		"BISCUIT":
			app.character_id = "preset_biscuit"
			app.name = "Biscuit Krueger"
			app.body_id = "body_male_01"
			app.skin_tone = Color(0.98, 0.86, 0.78, 1.0)
			app.hair_id = "hair_ponytail_01"
			app.hair_color = Color(0.98, 0.85, 0.35, 1.0) # Loiro ouro
			app.eyes_id = "eyes_wide"
			app.eyes_color = Color(0.2, 0.55, 0.9, 1.0) # Azul safira
			app.shirt_id = "shirt_hoodie_01"
			app.shirt_color = Color(0.9, 0.35, 0.5, 1.0)
			app.pants_id = "pants_white_01"
			app.pants_color = Color(0.95, 0.85, 0.9, 1.0)
			app.shoes_id = "shoes_boots_01"
			app.shoes_color = Color(0.5, 0.2, 0.3, 1.0)
			app.accessory_id = "none"
			app.effect_id = "shingen_aura"
			app.effect_color = Color(0.3, 0.65, 1.0, 0.8)

		"WING":
			app.character_id = "preset_wing"
			app.name = "Wing"
			app.body_id = "body_male_01"
			app.skin_tone = Color(0.95, 0.82, 0.7, 1.0)
			app.hair_id = "hair_leorio_01"
			app.hair_color = Color(0.12, 0.12, 0.12, 1.0)
			app.eyes_id = "eyes_01"
			app.eyes_color = Color(0.2, 0.15, 0.1, 1.0)
			app.shirt_id = "shirt_suit_01"
			app.shirt_color = Color(0.95, 0.95, 0.95, 1.0)
			app.pants_id = "pants_suit_01"
			app.pants_color = Color(0.25, 0.3, 0.35, 1.0)
			app.shoes_id = "shoes_boots_01"
			app.shoes_color = Color(0.15, 0.15, 0.15, 1.0)
			app.accessory_id = "acc_sunglasses_01"
			app.effect_id = "pure_ten_aura"
			app.effect_color = Color(0.7, 0.85, 1.0, 0.7)

		"RAZOR":
			app.character_id = "preset_razor"
			app.name = "Razor"
			app.body_id = "body_male_01"
			app.skin_tone = Color(0.86, 0.68, 0.52, 1.0) # Bronzeado atleta
			app.hair_id = "hair_bald_01"
			app.hair_color = Color(0.1, 0.08, 0.08, 1.0)
			app.eyes_id = "eyes_wide"
			app.eyes_color = Color(0.18, 0.12, 0.1, 1.0)
			app.shirt_id = "shirt_tank_01"
			app.shirt_color = Color(0.65, 0.12, 0.12, 1.0) # Vinho carmesim
			app.pants_id = "pants_shorts_01"
			app.pants_color = Color(0.85, 0.85, 0.85, 1.0) # Shorts esportivo
			app.shoes_id = "shoes_boots_01"
			app.shoes_color = Color(0.2, 0.2, 0.2, 1.0)
			app.accessory_id = "none"
			app.effect_id = "cannon_emission_aura"
			app.effect_color = Color(0.9, 0.18, 0.15, 0.8)

		"CHROLLO":
			app.character_id = "preset_chrollo"
			app.name = "Chrollo Lucilfer"
			app.body_id = "body_male_01"
			app.skin_tone = Color(0.95, 0.85, 0.78, 1.0)
			app.hair_id = "hair_leorio_01"
			app.hair_color = Color(0.08, 0.08, 0.1, 1.0)
			app.eyes_id = "eyes_dot"
			app.eyes_color = Color(0.12, 0.12, 0.16, 1.0)
			app.shirt_id = "shirt_dark_01"
			app.shirt_color = Color(0.1, 0.1, 0.14, 1.0)
			app.jacket_id = "jacket_none"
			app.jacket_color = Color(0.85, 0.85, 0.9, 1.0)
			app.pants_id = "pants_suit_01"
			app.pants_color = Color(0.12, 0.12, 0.15, 1.0)
			app.shoes_id = "shoes_boots_01"
			app.shoes_color = Color(0.08, 0.08, 0.1, 1.0)
			app.accessory_id = "acc_earring_kurta"
			app.accessory_color = Color(0.2, 0.4, 0.8, 1.0)
			app.effect_id = "specialist_shadow_aura"
			app.effect_color = Color(0.4, 0.15, 0.6, 0.8)

		"MERUEM":
			app.character_id = "preset_meruem"
			app.name = "Rei Meruem"
			app.body_id = "body_male_01"
			app.skin_tone = Color(0.55, 0.85, 0.65, 1.0) # Verde quimera
			app.hair_id = "hair_bald_01"
			app.hair_color = Color(0.18, 0.45, 0.3, 1.0)
			app.eyes_id = "eyes_scar"
			app.eyes_color = Color(0.65, 0.15, 0.85, 1.0) # Olhos imperiais púrpuras
			app.shirt_id = "shirt_dark_01"
			app.shirt_color = Color(0.25, 0.65, 0.4, 1.0)
			app.pants_id = "pants_white_01"
			app.pants_color = Color(0.4, 0.18, 0.55, 1.0)
			app.shoes_id = "shoes_boots_01"
			app.shoes_color = Color(0.2, 0.5, 0.3, 1.0)
			app.accessory_id = "none"
			app.effect_id = "transcendent_radiance"
			app.effect_color = Color(0.3, 0.95, 0.45, 0.85)

		_:
			# Default: hunter custom (nunca elenco HxH como player)
			return obter_preset("CUSTOM")

	return app


# ============================================================
# GERADOR DE APARÊNCIA ALEATÓRIA E POR ARQUÉTIPO
# ============================================================

static func gerar_aleatorio() -> Resource:
	## Alias usado pelo creator Xenoverse (aleatório sem preset HxH).
	var app = gerar_aparencia_arquetipo("hunter")
	app.character_id = "custom_hunter"
	app.name = "Hunter"
	# Evita cair sempre no look verde "aventura" — mistura peças custom
	var hair = HAIR_STYLES[randi() % maxi(1, HAIR_STYLES.size() - 1)]
	app.hair_id = hair["id"]
	app.hair_color = hair.get("color", app.hair_color)
	var shirt = SHIRT_STYLES[randi() % SHIRT_STYLES.size()]
	app.shirt_id = shirt["id"]
	app.shirt_color = shirt.get("color", app.shirt_color)
	var pants = PANTS_STYLES[randi() % PANTS_STYLES.size()]
	app.pants_id = pants["id"]
	app.pants_color = pants.get("color", app.pants_color)
	var acc = ACCESSORY_STYLES[randi() % ACCESSORY_STYLES.size()]
	app.accessory_id = acc["id"]
	app.accessory_color = acc.get("color", Color.WHITE)
	app.skin_tone = SKIN_TONES[randi() % SKIN_TONES.size()]
	var eye = EYE_STYLES[randi() % EYE_STYLES.size()]
	app.eyes_id = eye["id"]
	app.eyes_color = eye.get("color", app.eyes_color)
	return app


static func gerar_aparencia_aleatoria() -> Resource:
	return gerar_aparencia_arquetipo("civil")


static func gerar_aparencia_arquetipo(arquetipo: String = "civil") -> Resource:
	var script_res = load("res://entities/character_creator/CharacterAppearance.gd")
	var app = script_res.new()
	app.character_id = "npc_%s_%d" % [arquetipo.to_lower(), randi() % 10000]
	app.skin_tone = SKIN_TONES[randi() % SKIN_TONES.size()]
	var eye = EYE_STYLES[randi() % EYE_STYLES.size()]
	app.eyes_id = eye["id"]
	app.eyes_color = eye.get("color", Color(0.12, 0.1, 0.1, 1.0))

	match arquetipo.to_lower():
		"guardia", "guarda":
			app.hair_id = "hair_leorio_01"
			app.hair_color = Color(0.15, 0.12, 0.1, 1.0)
			app.shirt_id = "shirt_suit_01"
			app.shirt_color = Color(0.2, 0.25, 0.35, 1.0)
			app.pants_id = "pants_combat_01"
			app.pants_color = Color(0.18, 0.2, 0.25, 1.0)
			app.shoes_id = "shoes_boots_01"
			app.shoes_color = Color(0.1, 0.1, 0.1, 1.0)
			app.accessory_id = "acc_hunter_license"
		"hunter", "cacador":
			var hair = HAIR_STYLES[randi() % (HAIR_STYLES.size() - 1)]
			app.hair_id = hair["id"]
			app.hair_color = hair.get("color", Color(0.2, 0.15, 0.1, 1.0))
			app.shirt_id = "shirt_hunter_01"
			app.shirt_color = Color(0.18, 0.55, 0.25, 1.0) if randf() > 0.5 else Color(0.2, 0.35, 0.65, 1.0)
			app.pants_id = "pants_hunter_01"
			app.pants_color = Color(0.2, 0.3, 0.2, 1.0)
			app.shoes_id = "shoes_boots_01"
			app.shoes_color = Color(0.3, 0.2, 0.15, 1.0)
			app.accessory_id = "acc_hunter_license"
			app.effect_id = "pure_ten_aura"
			app.effect_color = Color(0.3, 0.7, 1.0, 0.6)
		"comerciante", "mercador":
			app.hair_id = "hair_afro_01" if randf() > 0.5 else "hair_bald_01"
			app.hair_color = Color(0.35, 0.25, 0.15, 1.0)
			app.shirt_id = "shirt_hoodie_01"
			app.shirt_color = Color(0.65, 0.45, 0.2, 1.0)
			app.pants_id = "pants_shorts_01"
			app.pants_color = Color(0.4, 0.3, 0.2, 1.0)
			app.shoes_id = "shoes_boots_01"
			app.shoes_color = Color(0.25, 0.2, 0.15, 1.0)
			app.accessory_id = "acc_sunglasses_01"
		"treinador", "mestre":
			app.hair_id = "hair_ponytail_01"
			app.hair_color = Color(0.85, 0.85, 0.88, 1.0)
			app.shirt_id = "shirt_tabard_01"
			app.shirt_color = Color(0.85, 0.85, 0.9, 1.0)
			app.pants_id = "pants_white_01"
			app.pants_color = Color(0.9, 0.9, 0.95, 1.0)
			app.shoes_id = "shoes_boots_01"
			app.shoes_color = Color(0.2, 0.2, 0.25, 1.0)
			app.accessory_id = "none"
			app.effect_id = "pure_ten_aura"
			app.effect_color = Color(0.8, 0.9, 1.0, 0.75)
		_: # Civil genérico
			var h = HAIR_STYLES[randi() % HAIR_STYLES.size()]
			app.hair_id = h["id"]
			app.hair_color = h.get("color", Color(0.2, 0.15, 0.1, 1.0))
			var s = SHIRT_STYLES[randi() % SHIRT_STYLES.size()]
			app.shirt_id = s["id"]
			app.shirt_color = s.get("color", Color.WHITE)
			var p = PANTS_STYLES[randi() % PANTS_STYLES.size()]
			app.pants_id = p["id"]
			app.pants_color = p.get("color", Color.WHITE)
			var a = ACCESSORY_STYLES[randi() % ACCESSORY_STYLES.size()]
			app.accessory_id = a["id"]
			app.accessory_color = a.get("color", Color.WHITE)
			app.shoes_id = "shoes_boots_01"
			app.shoes_color = Color(0.15, 0.15, 0.15, 1.0)

	return app
