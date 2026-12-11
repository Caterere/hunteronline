extends CharacterBody2D

var _state_machine
var _is_attacking: bool = false
var _attack_anim_timer: float = 0.0
var _direcao_olhar: Vector2 = Vector2.DOWN

@onready var combat_system: HunterCombatSystem = $CombatSystem
@onready var nen_system: NenSystem = get_node_or_null("NenSystem") as NenSystem
@onready var hatsu_system: HatsuSystem = get_node_or_null("HatsuSystem") as HatsuSystem
@onready var nen_beast_system: NenBeastSystem = get_node_or_null("NenBeastSystem") as NenBeastSystem

@export_category("Variables")
@export var _move_speed: float = 112.0
@export var _friction: float = 0.35 # Resposta ágil e parada limpa sem patinar
@export var _acceleration: float = 0.30 # Aceleração 8-direcional precisa e imediata

@export_group("Attack Lunge / Game Feel")
@export var attack_lunge_enabled: bool = true
@export var attack_dash_distance: float = 18.0
@export var attack_dash_duration: float = 0.14
@export var attack_dash_speed: float = 200.0

var _attack_lunge_timer: float = 0.0
var _attack_lunge_total: float = 0.14
var _attack_lunge_dir: Vector2 = Vector2.ZERO
var _attack_lunge_current_speed: float = 0.0

@export_category("Objects")
@export var _animation_tree: AnimationTree = null
var controles_travados: bool = false
var _esta_desmaiado: bool = false
var _indicador_desmaio: Node2D = null

# Camera & Screen Shake (Fase 1: Juice & Game Feel)
var _camera: Camera2D = null
var _trauma: float = 0.0
var _trauma_power: float = 2.0
var _max_shake_offset: float = 8.0
var _shake_decay: float = 2.8
var _zoom_tween: Tween = null


func _enter_tree() -> void:
	collision_layer = 2 # Layer 2 (Player)
	collision_mask = 1 | 8  # Layer 1 (Cenário / Paredes) + Layer 4/Bit 3 (NPCs sólidos na base)


func _ready() -> void:
	collision_layer = 2 # Layer 2 (Player)
	collision_mask = 1 | 8  # Layer 1 (Cenário / Paredes) + Layer 4/Bit 3 (NPCs sólidos na base)

	_garantir_animation_tree()

	combat_system.setup(self)

	if hatsu_system != null:
		hatsu_system.setup(self)

	if nen_beast_system != null:
		nen_beast_system.setup(self)

	# Configurar Câmera Suave e desacoplada
	# Zoom 1.75 em 960×540 — meio-termo entre “longe” (1.5) e “colado” (2.25).
	_camera = get_node_or_null("Camera2D") as Camera2D
	if _camera == null:
		_camera = Camera2D.new()
		_camera.name = "Camera2D"
		_camera.position_smoothing_enabled = true
		_camera.position_smoothing_speed = 8.0
		add_child(_camera)
	definir_zoom_camera(Vector2(1.75, 1.75))

	if EventBus != null and not EventBus.camera_shake_requested.is_connected(_on_camera_shake_requested):
		EventBus.camera_shake_requested.connect(_on_camera_shake_requested)

	# Attack speed escalado pelo atributo Velocidade (GDD Vol 5)
	_atualizar_attack_cooldown()

	if SaveManager != null and not SaveManager.jogo_carregado.is_connected(_on_save_carregado):
		SaveManager.jogo_carregado.connect(_on_save_carregado)

	if PlayerData != null and not PlayerData.nivel_alterado.is_connected(_on_nivel_alterado):
		PlayerData.nivel_alterado.connect(_on_nivel_alterado)

	add_to_group("player")
	_aplicar_customizacao_visual()
	_garantir_indicador_desmaio()
	_garantir_shu_weapon_aura()

	# Restaurar posição salva se estiver carregando save ou posicionar no SpawnPoint
	if PlayerData.posicao_salva != Vector2.ZERO:
		global_position = PlayerData.posicao_salva
		PlayerData.posicao_salva = Vector2.ZERO
	else:
		var wpm = get_node_or_null("/root/WorldProgressionManager")
		if wpm != null and wpm.has_method("posicionar_player_no_spawn"):
			wpm.call_deferred("posicionar_player_no_spawn", self)


func _garantir_shu_weapon_aura() -> void:
	if get_node_or_null("ShuWeaponAura") != null:
		return
	var script_ref = load("res://entities/effects/ShuWeaponAura.gd")
	if script_ref == null:
		return
	var aura = script_ref.new()
	aura.name = "ShuWeaponAura"
	add_child(aura)


func _on_camera_shake_requested(intensity: float, _duration: float) -> void:
	_trauma = clampf(_trauma + intensity, 0.0, 1.0)


## Zoom tático / cinematic (BossIntroBanner e mapas). Aceita float ou Vector2.
## `duracao` opcional: se > 0, interpola o zoom (BossIntroBanner passa 0.8s).
func definir_zoom_camera(zoom_val: Variant, duracao: float = 0.0) -> void:
	if _camera == null:
		_camera = get_node_or_null("Camera2D") as Camera2D
	if _camera == null:
		return
	var z := Vector2(1.75, 1.75)
	if zoom_val is Vector2:
		z = zoom_val as Vector2
	elif typeof(zoom_val) == TYPE_FLOAT or typeof(zoom_val) == TYPE_INT:
		var f := float(zoom_val)
		z = Vector2(f, f)
	z = z.clamp(Vector2(0.6, 0.6), Vector2(4.0, 4.0))
	if _zoom_tween != null and is_instance_valid(_zoom_tween):
		_zoom_tween.kill()
		_zoom_tween = null
	if duracao <= 0.0:
		_camera.zoom = z
		return
	_zoom_tween = create_tween()
	_zoom_tween.tween_property(_camera, "zoom", z, duracao).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func travar_controles(travar: bool = true) -> void:
	controles_travados = travar
	if travar:
		velocity = Vector2.ZERO
		# Em desmaio a animação "death" manda; não forçar idle aqui.
		if not _esta_desmaiado and _state_machine != null:
			_state_machine.travel("idle")


func tocar_animacao_morte() -> void:
	_esta_desmaiado = true
	velocity = Vector2.ZERO
	controles_travados = true
	var played := false
	if _animation_tree != null:
		_animation_tree.active = true
	if _state_machine != null:
		_state_machine.travel("death")
		played = true
	var anim_player := get_node_or_null("Animation") as AnimationPlayer
	if anim_player != null and anim_player.has_animation("death"):
		# Garante frames mesmo se a transição do tree falhar sem edges explícitos
		anim_player.play("death")
		played = true
	if not played:
		var spr := get_node_or_null("Sprite2D") as Sprite2D
		if spr != null:
			spr.frame = 59
	_garantir_indicador_desmaio()
	if _indicador_desmaio != null and _indicador_desmaio.has_method("show_self_downed"):
		_indicador_desmaio.call("show_self_downed")


func limpar_estado_desmaio() -> void:
	_esta_desmaiado = false
	if _indicador_desmaio != null and _indicador_desmaio.has_method("hide_prompt"):
		_indicador_desmaio.call("hide_prompt")


func reviver(pos_respawn: Vector2 = Vector2.ZERO) -> void:
	limpar_estado_desmaio()
	travar_controles(false)
	if combat_system != null:
		combat_system.reviver()
	if pos_respawn != Vector2.ZERO:
		global_position = pos_respawn
	if _animation_tree != null:
		_animation_tree.active = true
	if _state_machine != null:
		_state_machine.travel("idle")
	_aplicar_hit_flash()


func _garantir_indicador_desmaio() -> void:
	if _indicador_desmaio != null and is_instance_valid(_indicador_desmaio):
		return
	_indicador_desmaio = get_node_or_null("DownedReviveIndicator") as Node2D
	if _indicador_desmaio != null:
		return
	var script_res = load("res://entities/Player/components/DownedReviveIndicator.gd")
	if script_res == null:
		return
	_indicador_desmaio = script_res.new() as Node2D
	_indicador_desmaio.name = "DownedReviveIndicator"
	add_child(_indicador_desmaio)


func _aplicar_customizacao_visual() -> void:
	var sprite := get_node_or_null("Sprite2D") as Sprite2D
	if sprite == null:
		return
	_aplicar_style_lock_b_texture(sprite)
	if not PlayerData.character_colors.has("roupa") and PlayerData.character_appearance.is_empty():
		return
	var shader := load("res://assets/shaders/character_color_customizer.gdshader") as Shader
	if shader == null:
		return
	var mat := ShaderMaterial.new()
	mat.shader = shader
	var cor_cabelo: Color = PlayerData.character_colors.get("cabelo", Color.BLACK)
	var cor_roupa: Color = PlayerData.character_colors.get("roupa", Color.GREEN)
	var cor_calca: Color = PlayerData.character_colors.get("calca", cor_roupa.darkened(0.15))
	var cor_pele: Color = PlayerData.character_colors.get("pele", Color(1.0, 0.88, 0.76, 1.0))
	if not PlayerData.character_appearance.is_empty():
		var app: Dictionary = PlayerData.character_appearance
		if app.has("hair_color"):
			cor_cabelo = Color.from_string(str(app["hair_color"]), cor_cabelo)
		if app.has("shirt_color"):
			cor_roupa = Color.from_string(str(app["shirt_color"]), cor_roupa)
		if app.has("pants_color"):
			cor_calca = Color.from_string(str(app["pants_color"]), cor_calca)
		if app.has("skin_tone"):
			cor_pele = Color.from_string(str(app["skin_tone"]), cor_pele)
	mat.set_shader_parameter("hair_custom_color", cor_cabelo)
	mat.set_shader_parameter("clothes_custom_color", cor_roupa)
	mat.set_shader_parameter("pants_custom_color", cor_calca)
	mat.set_shader_parameter("skin_custom_color", cor_pele)
	mat.set_shader_parameter("use_pants_color", true)
	mat.set_shader_parameter("use_skin_tint", true)
	sprite.material = mat


func _aplicar_style_lock_b_texture(sprite: Sprite2D) -> void:
	## Usa sheet Style Lock B (procedural ou variante) — mesmo padrão 64px para todos.
	var hair_id := ""
	var shirt_id := ""
	var char_id := ""
	if not PlayerData.character_appearance.is_empty():
		hair_id = str(PlayerData.character_appearance.get("hair_id", ""))
		shirt_id = str(PlayerData.character_appearance.get("shirt_id", ""))
		char_id = str(PlayerData.character_appearance.get("character_id", ""))
	var candidates: Array[String] = []
	# Presets canônicos gerados sem PixelLab
	# Player custom sempre usa a sheet base Lock B (não o elenco HxH).
	# Presets HxH ficam só para NPCs via CharacterRenderer/procedural.
	if char_id == "custom_hunter" or char_id.is_empty() or char_id.begins_with("player"):
		candidates.append("res://assets/sprites/characters/lock_b/procedural/custom_hunter_sheet.png")
	if not hair_id.is_empty():
		candidates.append("res://assets/sprites/characters/player_lock_b_%s.png" % hair_id)
	if not shirt_id.is_empty():
		candidates.append("res://assets/sprites/characters/player_lock_b_%s.png" % shirt_id)
	candidates.append("res://assets/sprites/characters/player_lock_b.png")
	for path in candidates:
		if not ResourceLoader.exists(path):
			continue
		var tex := load(path) as Texture2D
		if tex == null:
			continue
		sprite.texture = tex
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		# Lock B anim sheet alvo: 6x10 (384x640). Aceita também 6x6 legado.
		if tex.get_width() % 64 == 0 and tex.get_height() % 64 == 0:
			sprite.hframes = maxi(1, tex.get_width() / 64)
			sprite.vframes = maxi(1, tex.get_height() / 64)
		return



var em_hit_flash: bool = false


func receber_dano(dano: int, direcao_ataque: Vector2 = Vector2.ZERO, _forca_knockback: float = 0.0, atacante: Node = null) -> void:
	if combat_system != null:
		combat_system.receber_dano(dano, direcao_ataque, 0.0, atacante)
	_aplicar_hit_flash()


## Dano já calculado pelo servidor dedicado — só feedback visual/local.
func receber_dano_rede(dano: int, direcao_ataque: Vector2 = Vector2.ZERO, _source_net_id: int = 0) -> void:
	_aplicar_hit_flash()
	if combat_system != null and combat_system.has_method("_executar_hit_flash"):
		combat_system._executar_hit_flash()
	if DamageNumberSystem != null and dano > 0:
		DamageNumberSystem.spawn_dano(global_position, dano, false)
	if dano > 0:
		velocity += direcao_ataque.normalized() * 120.0


func _aplicar_hit_flash() -> void:
	var spr := get_node_or_null("Sprite2D") as Sprite2D
	if spr == null or em_hit_flash:
		return
	em_hit_flash = true
	spr.modulate = Color(3.0, 0.4, 0.4, 1.0)
	await get_tree().create_timer(0.18).timeout
	if is_instance_valid(spr):
		spr.modulate = Color.WHITE
	em_hit_flash = false


func _physics_process(delta: float) -> void:
	var input_ctx = get_node_or_null("/root/InputContextManager")
	if controles_travados or StoryCutsceneManager.em_cutscene or (input_ctx != null and not input_ctx.is_gameplay_input_allowed()):
		velocity = Vector2.ZERO
		_animate()
		move_and_slide()
		return

	# Atualizar timer de animação de ataque
	if _attack_anim_timer > 0.0:
		_attack_anim_timer -= delta
		if _attack_anim_timer <= 0.0:
			_is_attacking = false

	# Atualizar avanço físico de ataque (Attack Lunge / Dash de Golpe)
	if _attack_lunge_timer > 0.0:
		_attack_lunge_timer -= delta
		var progresso: float = clampf(1.0 - (_attack_lunge_timer / _attack_lunge_total), 0.0, 1.0)
		var fator_velocidade: float = 1.0 - (progresso * 0.75) # Ímpeto marcial rápido com desaceleração
		velocity = _attack_lunge_dir * (_attack_lunge_current_speed * fator_velocidade)
	elif _is_attacking:
		# Pós-avanço: pés firmes no chão para impacto e recuperação do golpe
		velocity = velocity.move_toward(Vector2.ZERO, 900.0 * delta)

	# Atualizar Screen Shake (Trauma Decay)
	if _trauma > 0.0 and _camera != null:
		_trauma = max(0.0, _trauma - _shake_decay * delta)
		var shake = pow(_trauma, _trauma_power)
		_camera.offset = Vector2(
			randf_range(-1.0, 1.0) * _max_shake_offset * shake,
			randf_range(-1.0, 1.0) * _max_shake_offset * shake
		)
	elif _camera != null and _camera.offset != Vector2.ZERO:
		_camera.offset = Vector2.ZERO


	_dash()
	_atualizar_dash_trail(delta)
	_move()
	_attack(delta)
	_animate()

	move_and_slide()

	if TutorialManager != null and TutorialManager.em_tutorial and velocity.length() > 5.0:
		TutorialManager.notificar_movimento(velocity.length() * delta)



func _dash() -> void:
	if Input.is_action_just_pressed("dash"):
		if combat_system != null and combat_system.pode_esquivar:
			var dir: Vector2 = Vector2(
				Input.get_axis("move_left", "move_right"),
				Input.get_axis("move_up", "move_down")
			).normalized()
			if dir == Vector2.ZERO:
				dir = velocity.normalized() if velocity != Vector2.ZERO else Vector2.DOWN
			if combat_system.tentar_esquivar(dir):
				_is_attacking = false
				_attack_anim_timer = 0.0
				_attack_lunge_timer = 0.0
				velocity = dir * 220.0
				_dash_trail_accum = 0.0
				# Rastro residual imediato (2 fantasmas) — sem poeira/bola de dash
				_spawn_afterimage(DASH_TRAIL_TINT)
				_spawn_afterimage(Color(DASH_TRAIL_TINT.r, DASH_TRAIL_TINT.g, DASH_TRAIL_TINT.b, 0.35))
				if TutorialManager != null and TutorialManager.em_tutorial:
					TutorialManager.notificar_esquiva_executada()


func _atualizar_dash_trail(delta: float) -> void:
	if combat_system == null or not combat_system.esquivando:
		_dash_trail_accum = 0.0
		return
	_dash_trail_accum += delta
	while _dash_trail_accum >= DASH_TRAIL_INTERVAL:
		_dash_trail_accum -= DASH_TRAIL_INTERVAL
		_spawn_afterimage(DASH_TRAIL_TINT)




var em_sprint: bool = false


func esta_em_sprint() -> bool:
	return em_sprint


func _obter_velocidade_atual() -> float:
	var vel_attr: float = float(PlayerData.attributes.get("velocidade", 10))
	# Early-game mais lento: espaço para Nen/Hatsu e leitura de objetivos
	var spd: float = _move_speed + (vel_attr * 0.28)

	em_sprint = false
	var sprint_pressed = Input.is_key_pressed(KEY_SHIFT) or (InputMap.has_action("sprint") and Input.is_action_pressed("sprint"))
	if sprint_pressed and not _is_attacking:
		em_sprint = true
		spd = 148.0 + (vel_attr * 0.40)

	if hatsu_system != null and hatsu_system.esta_godspeed():
		spd *= 2.2 # Velocidade Divina (Kanmuru) do Killua!
	return spd




func _move() -> void:

	if StoryCutsceneManager.em_cutscene or (hatsu_system != null and hatsu_system.esta_imobilizado()):
		velocity = Vector2.ZERO
		return

	# Se estiver executando o avanço de golpe (attack lunge) ou esquiva, não sobrescrever com o movimento padrão
	if _attack_lunge_timer > 0.0 or (combat_system != null and combat_system.esquivando):
		return

	if _is_attacking:
		# Pés firmes no chão para impacto e recuperação do golpe
		velocity = velocity.move_toward(Vector2.ZERO, 900.0 * get_physics_process_delta_time())
		return

	var _direction: Vector2 = Vector2(

		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down")
	)

	var current_spd: float = _obter_velocidade_atual()

	if _direction != Vector2.ZERO:
		_direcao_olhar = _direction.normalized()

		_animation_tree["parameters/idle/blend_position"] = _direction
		_animation_tree["parameters/walk/blend_position"] = _direction
		_animation_tree["parameters/attack/blend_position"] = _direction

		velocity.x = lerp(
			velocity.x,
			_direction.normalized().x * current_spd,
			_acceleration
		)

		velocity.y = lerp(
			velocity.y,
			_direction.normalized().y * current_spd,
			_acceleration
		)

		return


	velocity.x = lerp(
		velocity.x,
		0.0,
		_friction
	)

	velocity.y = lerp(
		velocity.y,
		0.0,
		_friction
	)


var _attack_charge_timer: float = 0.0
var _dash_trail_accum: float = 0.0
const DASH_TRAIL_INTERVAL: float = 0.028
const DASH_TRAIL_TINT := Color(0.75, 0.88, 1.0, 0.62)


func _attack(delta: float = 0.016) -> void:
	if combat_system == null or combat_system.esquivando:
		_attack_charge_timer = 0.0
		return

	var quer_ataque_pesado_direto: bool = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or (InputMap.has_action("heavy_attack") and Input.is_action_just_pressed("heavy_attack"))

	# Cancel rule 2: durante finisher, RMB/hold enfileira heavy mesmo sem pode_atacar
	if quer_ataque_pesado_direto and not combat_system.pode_atacar:
		if combat_system.estado == combat_system.Estado.ATACANDO and combat_system.combo_step == 2 and not combat_system.is_heavy_attack:
			combat_system.solicitar_heavy_buffer()
		_attack_charge_timer = 0.0
		return

	if not combat_system.pode_atacar:
		_attack_charge_timer = 0.0
		return

	if quer_ataque_pesado_direto:
		_executar_golpe_pesado()
		return

	if Input.is_action_pressed("attack"):
		_attack_charge_timer += delta

	if Input.is_action_just_released("attack"):
		if _attack_charge_timer >= 0.35:
			_executar_golpe_pesado()
		else:
			_executar_golpe_normal()
		_attack_charge_timer = 0.0


func _executar_golpe_normal() -> void:
	if TutorialManager != null and TutorialManager.em_tutorial:
		TutorialManager.notificar_ataque_executado()

	_atualizar_attack_cooldown()
	_is_attacking = true
	_attack_anim_timer = min(combat_system.ataque_cooldown, 0.4)

	var direcao_ataque: Vector2 = _direcao_olhar
	var input_dir: Vector2 = Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down")
	)
	if input_dir != Vector2.ZERO:
		direcao_ataque = input_dir.normalized()
		_direcao_olhar = direcao_ataque
	elif velocity != Vector2.ZERO:
		direcao_ataque = velocity.normalized()
		_direcao_olhar = direcao_ataque

	if _animation_tree != null:
		_animation_tree["parameters/attack/blend_position"] = direcao_ataque

	# 1. Iniciar avanço físico de ataque (Attack Lunge)
	if attack_lunge_enabled:
		_attack_lunge_total = attack_dash_duration
		_attack_lunge_timer = attack_dash_duration
		_attack_lunge_dir = direcao_ataque
		_attack_lunge_current_speed = attack_dash_speed
		velocity = _attack_lunge_dir * _attack_lunge_current_speed
		_gerar_efeito_poeira_passos(_attack_lunge_dir)

	# 2. Gerar onda de pressão de ar direcional (Wind Slash)
	_gerar_efeito_corte_ar(direcao_ataque, false)

	# 3. Disparar lógica de combate
	combat_system.tentar_atacar(direcao_ataque)
	if _state_machine != null:
		_state_machine.travel("attack")

	# 4. Micro-shake por step do combo (hit1 / hit2 / finisher)
	if EventBus != null and combat_system != null:
		var shake_trauma: float = 0.12
		var shake_dur: float = 0.08
		match combat_system.combo_step:
			1:
				shake_trauma = 0.18
				shake_dur = 0.10
			2:
				shake_trauma = 0.32
				shake_dur = 0.18
		EventBus.camera_shake_requested.emit(shake_trauma, shake_dur)


func _executar_golpe_pesado() -> void:
	if TutorialManager != null and TutorialManager.em_tutorial:
		TutorialManager.notificar_ataque_executado()

	_is_attacking = true
	_attack_anim_timer = 0.60

	var direcao_ataque: Vector2 = _direcao_olhar
	var input_dir: Vector2 = Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down")
	)
	if input_dir != Vector2.ZERO:
		direcao_ataque = input_dir.normalized()
		_direcao_olhar = direcao_ataque
	elif velocity != Vector2.ZERO:
		direcao_ataque = velocity.normalized()
		_direcao_olhar = direcao_ataque

	if _animation_tree != null:
		_animation_tree["parameters/attack/blend_position"] = direcao_ataque

	# Avanço físico potente — sem onda/bola de ar (só animação de golpe carregado)
	if attack_lunge_enabled:
		_attack_lunge_total = attack_dash_duration * 1.35
		_attack_lunge_timer = _attack_lunge_total
		_attack_lunge_dir = direcao_ataque
		_attack_lunge_current_speed = attack_dash_speed * 1.45
		velocity = _attack_lunge_dir * _attack_lunge_current_speed

	# Fantasma residual curto = leitura de "golpe carregado" sem projétil/bola
	_spawn_afterimage(Color(1.0, 0.92, 0.65, 0.4))

	combat_system.tentar_ataque_pesado(direcao_ataque)
	if _state_machine != null:
		_state_machine.travel("attack")

	if EventBus != null:
		EventBus.camera_shake_requested.emit(0.45, 0.22)


func _gerar_efeito_poeira_passos(dir: Vector2) -> void:
	var dust_cls = load("res://entities/effects/DashDustPuff.gd")
	if dust_cls != null:
		var dust = dust_cls.new()
		dust.setup(global_position, dir)
		if get_parent() != null:
			get_parent().add_child(dust)
		else:
			add_child(dust)


## Afterimage residual do player (dash trail / golpe carregado)
func _spawn_afterimage(tint: Color = Color(0.75, 0.88, 1.0, 0.62)) -> void:
	var sprite_player = get_node_or_null("Sprite2D") as Sprite2D
	if sprite_player == null:
		sprite_player = get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if sprite_player == null:
		return

	var ghost := Sprite2D.new()
	if sprite_player is Sprite2D:
		ghost.texture = sprite_player.texture
		ghost.hframes = sprite_player.hframes
		ghost.vframes = sprite_player.vframes
		ghost.frame = sprite_player.frame
		ghost.flip_h = sprite_player.flip_h
		ghost.offset = sprite_player.offset
		ghost.scale = sprite_player.scale
	elif sprite_player is AnimatedSprite2D:
		var anim_spr := sprite_player as AnimatedSprite2D
		if anim_spr.sprite_frames != null and anim_spr.animation != &"":
			ghost.texture = anim_spr.sprite_frames.get_frame_texture(anim_spr.animation, anim_spr.frame)
		ghost.flip_h = anim_spr.flip_h
		ghost.scale = anim_spr.scale

	ghost.global_position = global_position + (sprite_player.position if sprite_player is Node2D else Vector2.ZERO)
	ghost.modulate = tint
	ghost.z_index = z_index - 1
	ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	var parent_node: Node = get_parent()
	if parent_node == null:
		parent_node = self
	parent_node.add_child(ghost)

	# Fade residual (sem crescer — parece imagem fantasma do frame atual)
	var tween := ghost.create_tween()
	tween.tween_property(ghost, "modulate:a", 0.0, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(ghost.queue_free)

	if nen_system != null and nen_system.has_method("tecnica_ativa"):
		if nen_system.tecnica_ativa(NenSystem.Tecnica.KO):
			var ghost_ko := ghost.duplicate() as Sprite2D
			ghost_ko.modulate = Color(1.0, 0.85, 0.25, 0.35)
			parent_node.add_child(ghost_ko)
			var tw2 := ghost_ko.create_tween()
			tw2.tween_property(ghost_ko, "modulate:a", 0.0, 0.38)
			tw2.tween_callback(ghost_ko.queue_free)


func _gerar_efeito_corte_ar(dir: Vector2, is_heavy: bool = false) -> void:
	var wave_cls = load("res://entities/effects/AirPressureWave.gd")
	if wave_cls != null:
		var wave = wave_cls.new()
		var cor_nen: Color = Color.TRANSPARENT
		if nen_system != null and nen_system.has_method("tecnica_ativa"):
			if nen_system.tecnica_ativa(NenSystem.Tecnica.KO):
				cor_nen = Color(1.0, 0.85, 0.2, 0.8) # Ko dourado
			elif nen_system.tecnica_ativa(NenSystem.Tecnica.REN):
				cor_nen = Color(0.3, 0.8, 1.0, 0.7) # Ren azul ciano
		if hatsu_system != null and hatsu_system.has_method("esta_godspeed") and hatsu_system.esta_godspeed():
			cor_nen = Color(0.4, 0.9, 1.0, 0.9) # Kanmuru elétrico

		var spawn_pos: Vector2 = global_position + (dir.normalized() * 16.0) + Vector2(0, -6)
		wave.setup(spawn_pos, dir, is_heavy, cor_nen)
		if get_parent() != null:
			get_parent().add_child(wave)
		else:
			add_child(wave)


# Escalona o cooldown do ataque básico baseado no atributo Velocidade
# GDD Vol 5: "velocidade baseada no atributo Velocidade"
# Velocidade 10 (inicial) -> 0.50s entre ataques
# Velocidade 100 -> 0.38s
# Velocidade 500 -> 0.25s
# Velocidade 1000 (max) -> 0.20s
func _atualizar_attack_cooldown() -> void:
	var vel_attr: float = float(PlayerData.attributes.get("velocidade", 10))
	# Fórmula: cooldown diminui com velocidade, range 0.50s -> 0.20s
	var cooldown: float = 0.50 / (1.0 + vel_attr * 0.003)
	cooldown = clamp(cooldown, 0.20, 0.50)
	combat_system.ataque_cooldown = cooldown


## Ativa AnimationTree e garante transições idle↔walk↔attack↔death.
## Sem `active` + edges no StateMachine, travel() falha e o sprite fica congelado.
func _garantir_animation_tree() -> void:
	if _animation_tree == null:
		_animation_tree = get_node_or_null("AnimationTree") as AnimationTree
	if _animation_tree == null:
		push_warning("[Player] AnimationTree ausente — sprite sem animação.")
		_state_machine = null
		return

	_animation_tree.active = true
	var root: AnimationNode = _animation_tree.tree_root
	if root is AnimationNodeStateMachine:
		_garantir_transicoes_state_machine(root as AnimationNodeStateMachine)

	_state_machine = _animation_tree.get("parameters/playback")
	if _state_machine != null and _state_machine.has_method("start"):
		_state_machine.start("idle", true)
	elif _state_machine != null:
		_state_machine.travel("idle")


func _garantir_transicoes_state_machine(sm: AnimationNodeStateMachine) -> void:
	var pairs: Array = [
		["Start", "idle"],
		["idle", "walk"], ["walk", "idle"],
		["idle", "attack"], ["walk", "attack"],
		["attack", "idle"], ["attack", "walk"],
		["idle", "death"], ["walk", "death"], ["attack", "death"],
	]
	for p in pairs:
		var from_id: StringName = StringName(p[0])
		var to_id: StringName = StringName(p[1])
		if _anim_tem_transicao(sm, from_id, to_id):
			continue
		var t := AnimationNodeStateMachineTransition.new()
		t.xfade_time = 0.05
		sm.add_transition(from_id, to_id, t)


func _anim_tem_transicao(sm: AnimationNodeStateMachine, from_id: StringName, to_id: StringName) -> bool:
	if sm.has_method("has_transition"):
		return bool(sm.has_transition(from_id, to_id))
	var n: int = sm.get_transition_count()
	for i in range(n):
		if sm.get_transition_from(i) == from_id and sm.get_transition_to(i) == to_id:
			return true
	return false


func _animate() -> void:
	if _is_attacking or _esta_desmaiado:
		return
	if _state_machine == null:
		return
	if velocity.length() > 2:
		_state_machine.travel("walk")
		return
	_state_machine.travel("idle")


func _on_save_carregado(_slot: int) -> void:
	sincronizar_progresso()
	_atualizar_attack_cooldown()


func _on_nivel_alterado(_novo_nivel: int) -> void:
	sincronizar_progresso()
	_atualizar_attack_cooldown()


func obter_nivel() -> int:
	var xp_sys = get_node_or_null("XPSystem") as XPSystem
	if xp_sys != null:
		return xp_sys.obter_level()
	return int(PlayerData.attributes.get("nivel", 1))


func obter_xp() -> int:
	var xp_sys = get_node_or_null("XPSystem") as XPSystem
	if xp_sys != null:
		return xp_sys.obter_xp()
	return int(PlayerData.attributes.get("xp", 0))


func obter_xp_necessario() -> int:
	var xp_sys = get_node_or_null("XPSystem") as XPSystem
	if xp_sys != null:
		return xp_sys.obter_xp_necessario()
	return ProgressionConfig.calcular_xp_necessario(obter_nivel())


func sincronizar_progresso() -> void:
	var xp_sys = get_node_or_null("XPSystem") as XPSystem
	if xp_sys != null and xp_sys.has_method("sincronizar_com_player_data"):
		xp_sys.sincronizar_com_player_data()
