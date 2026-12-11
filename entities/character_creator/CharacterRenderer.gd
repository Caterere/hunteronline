class_name CharacterRenderer
extends Node2D

const CharacterAppearance = preload("res://entities/character_creator/CharacterAppearance.gd")
const CharacterAssetDatabase = preload("res://entities/character_creator/CharacterAssetDatabase.gd")

# ============================================================
# HUNTER ONLINE - MODULAR CHARACTER RENDERER
# Style Lock B ready: sheet base + shader + optional part overlays
# ============================================================

signal animacao_finalizada(nome_anim: String)

enum Direction {
	DOWN,
	UP,
	LEFT,
	RIGHT
}

@export var current_direction: Direction = Direction.DOWN
@export var current_animation: String = "idle"
@export var animation_speed: float = 8.0
@export var preview_scale: float = 1.0

## Lock A sheet (gameplay atual). Trocar para player_lock_b.png quando aprovado.
const TEXTURE_BASE_PLAYER = "res://assets/sprites/characters/player.png"
const TEXTURE_LOCK_B_PLAYER = "res://assets/sprites/characters/player_lock_b.png"
const PARTS_DIR = "res://assets/sprites/characters/parts/"
const SHADER_PATH = "res://assets/shaders/character_color_customizer.gdshader"

var appearance: CharacterAppearance = null
var layers: Dictionary = {}
var body_sprite: Sprite2D = null
var frame_timer: float = 0.0
var current_frame_index: int = 0
var max_frames_for_anim: int = 6
var _color_material: ShaderMaterial = null
var _hframes: int = 6
var _vframes: int = 10


func _ready() -> void:
	_construir_camadas_renderizacao()
	if appearance == null:
		appearance = CharacterAssetDatabase.obter_preset("CUSTOM")
	atualizar_aparencia_completa()


func _construir_camadas_renderizacao() -> void:
	for child in get_children():
		child.queue_free()
	layers.clear()
	body_sprite = null

	var base_path := TEXTURE_BASE_PLAYER
	if ResourceLoader.exists(TEXTURE_LOCK_B_PLAYER):
		base_path = TEXTURE_LOCK_B_PLAYER
	var base_tex = load(base_path) as Texture2D
	if base_tex == null:
		push_warning("[CharacterRenderer] Textura base ausente: %s" % base_path)
		return

	_inferir_grid(base_tex)

	var nomes_camadas = [
		"Shadow",
		"HairBack",
		"BaseSkin",
		"Eyes",
		"Pants",
		"Shoes",
		"Shirt",
		"Jacket",
		"HairFront",
		"Accessory",
		"Weapon",
		"EffectAura"
	]

	for i in range(nomes_camadas.size()):
		var nome: String = nomes_camadas[i]
		var sp := Sprite2D.new()
		sp.name = nome
		sp.z_index = i
		sp.position = Vector2(-0.5, -17)
		sp.texture = base_tex
		sp.hframes = _hframes
		sp.vframes = _vframes
		sp.visible = false
		add_child(sp)
		layers[nome] = sp

	# Camada principal visível: BaseSkin com shader de recolor
	body_sprite = layers["BaseSkin"]
	body_sprite.visible = true
	body_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	scale = Vector2(preview_scale, preview_scale)

	var shader := load(SHADER_PATH) as Shader
	if shader != null:
		_color_material = ShaderMaterial.new()
		_color_material.shader = shader
		body_sprite.material = _color_material


func _inferir_grid(tex: Texture2D) -> void:
	# Lock A: 288x480 → 6x10 de 48. Lock B alvo: 384x640 → 6x10 de 64.
	var w := tex.get_width()
	var h := tex.get_height()
	if w % 64 == 0 and h % 64 == 0 and (w / 64) >= 4:
		_hframes = maxi(1, w / 64)
		_vframes = maxi(1, h / 64)
	elif w % 48 == 0 and h % 48 == 0:
		_hframes = maxi(1, w / 48)
		_vframes = maxi(1, h / 48)
	else:
		_hframes = 6
		_vframes = 10


func _process(delta: float) -> void:
	_processar_sincronizacao_frames(delta)


func _processar_sincronizacao_frames(delta: float) -> void:
	frame_timer += delta * animation_speed
	if frame_timer >= 1.0:
		frame_timer = 0.0
		current_frame_index = (current_frame_index + 1) % max_frames_for_anim
		_atualizar_frames_todas_camadas()


func _atualizar_frames_todas_camadas() -> void:
	var base_row: int = 0
	match current_animation:
		"idle":
			match current_direction:
				Direction.DOWN: base_row = 0
				Direction.RIGHT: base_row = 1
				Direction.UP: base_row = 2
				Direction.LEFT: base_row = 1
		"walk", "run":
			match current_direction:
				Direction.DOWN: base_row = mini(3, _vframes - 1)
				Direction.RIGHT: base_row = mini(4, _vframes - 1)
				Direction.UP: base_row = mini(5, _vframes - 1)
				Direction.LEFT: base_row = mini(4, _vframes - 1)
		"attack":
			match current_direction:
				Direction.DOWN: base_row = mini(6, _vframes - 1)
				Direction.RIGHT: base_row = mini(7, _vframes - 1)
				Direction.UP: base_row = mini(8, _vframes - 1)
				Direction.LEFT: base_row = mini(7, _vframes - 1)

	var cols := maxi(1, _hframes)
	var target_frame = base_row * cols + (current_frame_index % mini(max_frames_for_anim, cols))
	var deve_flip = (current_direction == Direction.LEFT)

	for nome in layers.keys():
		var sp: Sprite2D = layers[nome]
		if sp != null and is_instance_valid(sp) and sp.visible:
			sp.frame = clampi(target_frame, 0, cols * _vframes - 1)
			sp.flip_h = deve_flip


func set_appearance(nova_aparencia: CharacterAppearance) -> void:
	appearance = nova_aparencia
	atualizar_aparencia_completa()


func atualizar_aparencia_completa() -> void:
	if appearance == null:
		return
	if body_sprite == null:
		_construir_camadas_renderizacao()
	if body_sprite == null:
		return

	var modular := _usar_pack_modular()
	if modular:
		_aplicar_base_modular()
		_aplicar_part_overlay("Eyes", appearance.eyes_id, "eyes", appearance.eyes_color)
		_aplicar_part_overlay("Pants", appearance.pants_id, "pants", appearance.pants_color)
		_aplicar_part_overlay("Shoes", appearance.shoes_id, "shoes", appearance.shoes_color)
		_aplicar_part_overlay("Shirt", appearance.shirt_id, "shirt", appearance.shirt_color)
		_aplicar_part_overlay("Jacket", appearance.jacket_id, "jacket", appearance.jacket_color)
		_aplicar_part_overlay("HairFront", appearance.hair_id, "hair", appearance.hair_color)
		_aplicar_part_overlay("HairBack", appearance.hair_id, "hair_back", appearance.hair_color * Color(0.85, 0.85, 0.85, 1.0))
		_aplicar_part_overlay("Accessory", appearance.accessory_id, "accessory", appearance.accessory_color)
		_aplicar_part_overlay("Weapon", appearance.weapon_id, "weapon", Color.WHITE)
		# Corpo modular já tem pele na textura — tint via modulate suave
		body_sprite.modulate = appearance.skin_tone
		if _color_material != null:
			body_sprite.material = null
	else:
		_aplicar_variante_base_lock_b()
		_aplicar_part_overlay("HairBack", appearance.hair_id, "hair_back")
		_aplicar_part_overlay("HairFront", appearance.hair_id, "hair")
		_aplicar_part_overlay("Shirt", appearance.shirt_id, "shirt")
		_aplicar_part_overlay("Pants", appearance.pants_id, "pants")
		_aplicar_part_overlay("Shoes", appearance.shoes_id, "shoes")
		_aplicar_part_overlay("Jacket", appearance.jacket_id, "jacket")
		_aplicar_part_overlay("Accessory", appearance.accessory_id, "accessory")
		_aplicar_part_overlay("Weapon", appearance.weapon_id, "weapon")
		if _color_material != null:
			body_sprite.material = _color_material
			_color_material.set_shader_parameter("hair_custom_color", appearance.hair_color)
			_color_material.set_shader_parameter("clothes_custom_color", appearance.shirt_color)
			_color_material.set_shader_parameter("skin_custom_color", appearance.skin_tone)
			_color_material.set_shader_parameter("pants_custom_color", appearance.pants_color)
			_color_material.set_shader_parameter("use_pants_color", true)
			_color_material.set_shader_parameter("use_skin_tint", true)

	if layers.has("EffectAura"):
		layers["EffectAura"].visible = (appearance.effect_id != "none" and not str(appearance.effect_id).is_empty())
		layers["EffectAura"].modulate = appearance.effect_color

	_atualizar_frames_todas_camadas()


func _usar_pack_modular() -> bool:
	return ResourceLoader.exists(PARTS_DIR + "body_body_male_01.png")


func _aplicar_base_modular() -> void:
	if body_sprite == null:
		return
	var body_path := PARTS_DIR + "body_%s.png" % appearance.body_id
	if not ResourceLoader.exists(body_path):
		body_path = PARTS_DIR + "body_body_male_01.png"
	var tex := load(body_path) as Texture2D
	if tex == null:
		return
	_inferir_grid(tex)
	body_sprite.texture = tex
	body_sprite.hframes = _hframes
	body_sprite.vframes = _vframes
	body_sprite.visible = true
	body_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _aplicar_variante_base_lock_b() -> void:
	## Fallback: sheet completa Lock B / legado.
	if appearance == null or body_sprite == null:
		return
	var candidates: Array[String] = [
		"res://assets/sprites/characters/lock_b/procedural/custom_hunter_sheet.png",
		"res://assets/sprites/characters/player_lock_b_%s.png" % appearance.hair_id,
		"res://assets/sprites/characters/player_lock_b_%s.png" % appearance.shirt_id,
		TEXTURE_LOCK_B_PLAYER,
		TEXTURE_BASE_PLAYER,
	]
	var chosen := ""
	for path in candidates:
		if ResourceLoader.exists(path):
			chosen = path
			break
	if chosen.is_empty():
		return
	var tex := load(chosen) as Texture2D
	if tex == null:
		return
	_inferir_grid(tex)
	body_sprite.texture = tex
	body_sprite.hframes = _hframes
	body_sprite.vframes = _vframes
	body_sprite.modulate = Color.WHITE
	body_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _aplicar_part_overlay(layer_name: String, part_id: String, prefix: String, modulate_color: Color = Color.WHITE) -> void:
	if not layers.has(layer_name):
		return
	var sp: Sprite2D = layers[layer_name]
	if part_id.is_empty() or part_id == "none" or part_id.ends_with("_none") or part_id == "hair_bald_01":
		sp.visible = false
		return
	var path := PARTS_DIR + "%s_%s.png" % [prefix, part_id]
	var alt := PARTS_DIR + "%s.png" % part_id
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	elif ResourceLoader.exists(alt):
		tex = load(alt) as Texture2D
	if tex != null:
		sp.texture = tex
		if tex.get_width() <= 64 and tex.get_height() <= 64:
			sp.hframes = 1
			sp.vframes = 1
			sp.frame = 0
		else:
			sp.hframes = _hframes
			sp.vframes = _vframes
		sp.visible = true
		sp.modulate = modulate_color
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	else:
		sp.visible = false


func definir_visual_aura(tecnica_ou_tipo: String, cor: Color = Color.TRANSPARENT, intensidade: float = 1.0) -> void:
	if not layers.has("EffectAura"):
		return
	var aura_sp: Sprite2D = layers["EffectAura"]
	if tecnica_ou_tipo.is_empty() or tecnica_ou_tipo == "none":
		aura_sp.visible = false
		return

	aura_sp.visible = true
	var cor_final: Color = cor
	if cor == Color.TRANSPARENT:
		match tecnica_ou_tipo.to_upper():
			"TEN": cor_final = Color(0.7, 0.9, 1.0, 0.6)
			"REN": cor_final = Color(1.0, 0.5, 0.1, 0.85)
			"KO": cor_final = Color(1.0, 0.95, 0.3, 0.95)
			"KEN": cor_final = Color(0.3, 0.75, 1.0, 0.8)
			"GYO": cor_final = Color(0.4, 1.0, 0.6, 0.75)
			"ZETSU":
				aura_sp.visible = false
				return
			_: cor_final = Color(0.8, 0.7, 1.0, 0.75)

	cor_final.a = clamp(cor_final.a * intensidade, 0.1, 1.0)
	aura_sp.modulate = cor_final


func sincronizar_com_player_data() -> void:
	var pd = Engine.get_main_loop().root.get_node_or_null("/root/PlayerData") if Engine.get_main_loop() else null
	if pd == null:
		return
	if appearance == null:
		appearance = CharacterAppearance.new()

	if typeof(pd.get("character_appearance")) == TYPE_DICTIONARY:
		var d: Dictionary = pd.character_appearance
		if not d.is_empty():
			appearance = CharacterAppearance.from_dict(d)

	if pd.character_colors.has("cabelo"):
		appearance.hair_color = pd.character_colors["cabelo"]
	if pd.character_colors.has("roupa"):
		appearance.shirt_color = pd.character_colors["roupa"]
		if not pd.character_colors.has("calca"):
			appearance.pants_color = pd.character_colors["roupa"].darkened(0.15)
	if pd.character_colors.has("calca"):
		appearance.pants_color = pd.character_colors["calca"]
	if pd.character_colors.has("pele"):
		appearance.skin_tone = pd.character_colors["pele"]

	atualizar_aparencia_completa()


func aplicar_preset(nome: String) -> void:
	var res := CharacterAssetDatabase.obter_preset(nome)
	if res is CharacterAppearance:
		set_appearance(res)


func aplicar_arquetipo(arquetipo: String) -> void:
	var res := CharacterAssetDatabase.gerar_aparencia_arquetipo(arquetipo)
	if res is CharacterAppearance:
		set_appearance(res)


func play_animation(nome_anim: String) -> void:
	if current_animation != nome_anim:
		current_animation = nome_anim
		current_frame_index = 0
		frame_timer = 0.0
		_atualizar_frames_todas_camadas()


func set_direction(dir) -> void:
	var nova: Direction = dir as Direction
	if current_direction != nova:
		current_direction = nova
		_atualizar_frames_todas_camadas()


func set_direction_vector(vetor: Vector2) -> void:
	if abs(vetor.x) > abs(vetor.y):
		if vetor.x > 0:
			set_direction(Direction.RIGHT)
		else:
			set_direction(Direction.LEFT)
	else:
		if vetor.y > 0:
			set_direction(Direction.DOWN)
		elif vetor.y < 0:
			set_direction(Direction.UP)


func obter_resumo_visual() -> String:
	if appearance == null:
		return "—"
	return "%s | %s | %s" % [appearance.hair_id, appearance.shirt_id, appearance.pants_id]
