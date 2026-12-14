class_name HunterCombatSystem
extends Node

signal perfect_dodge_executado()
signal player_morreu()


# ============================================================
# HUNTER ONLINE - SISTEMA DE COMBATE
# ============================================================
#
# Responsabilidades:
#
# - Ataque básico
# - Dano físico
# - Dano Nen
# - Defesa
# - HP
# - Esquiva
# - Invulnerabilidade durante esquiva
# - Aura
# - Cooldowns
#
# IMPORTANTE:
#
# Os atributos pertencem ao PlayerData.
# O Nen pertence ao NenSystem.
#
# ============================================================


# ============================================================
# ATAQUE
# ============================================================

@export_category("Attack")

@export var ataque_dano_base: int = 2
@export var ataque_alcance: float = 35.0
@export var ataque_cooldown: float = 0.40

var pode_atacar: bool = true
var ataque_timer: float = 0.0

# Combo System (Cadeia de 3 Golpes Fluida) — janela mais justa = skill gap
var combo_step: int = 0 # 0 = Golpe 1, 1 = Golpe 2, 2 = Finalizador
var combo_window_timer: float = 0.0
const COMBO_WINDOW_MAX: float = 0.38

# Cancel rules (Trilha F — intensidade):
# 1) Dodge cancela recovery de ataque (tentar_esquivar)
# 2) Heavy buffer no finisher — hold/RMB durante hit3 enfileira pesado
# 3) Hatsu cancela ataque (cancelar_ataque_para_hatsu)
var heavy_buffer_pendente: bool = false
const HEAVY_BUFFER_MAX: float = 0.28
var heavy_buffer_timer: float = 0.0

# Perfis de impacto (GAME_FEEL_BIBLE §3–4) — hit1/hit2/finisher/heavy distintos
const HIT_PROFILE := {
	"hit1": {"hitstop": 0.04, "shake": 0.15, "shake_dur": 0.12, "arc": 28.0, "dust": false, "color": Color(0.95, 0.97, 1.0)},
	"hit2": {"hitstop": 0.05, "shake": 0.22, "shake_dur": 0.14, "arc": 32.0, "dust": false, "color": Color(1.0, 0.98, 0.88)},
	"finisher": {"hitstop": 0.08, "shake": 0.35, "shake_dur": 0.20, "arc": 40.0, "dust": true, "color": Color(1.0, 0.92, 0.45)},
	"ko": {"hitstop": 0.12, "shake": 0.48, "shake_dur": 0.26, "arc": 42.0, "dust": true, "color": Color(1.0, 0.82, 0.25)},
	"heavy": {"hitstop": 0.15, "shake": 0.60, "shake_dur": 0.32, "arc": 46.0, "dust": true, "color": Color(1.0, 0.88, 0.40)},
}

# Perfect Dash / Contra-Ataque (dopamina ARPG)
var contra_ataque_ativo: bool = false
var contra_ataque_timer: float = 0.0
var next_hit_guaranteed_ko: bool = false
var next_hit_ko_timer: float = 0.0
const CONTRA_ATAQUE_JANELA: float = 3.0
const PERFECT_DODGE_TELEGRAPH_RANGE: float = 96.0
## Janela de hit iminente (windup restante) para Perfect Dash
const PERFECT_DODGE_HIT_WINDOW: float = 0.18
const PERFECT_DODGE_TIMESCALE: float = 0.25
const PERFECT_DODGE_SLOWMO_REAL: float = 0.15
const PERFECT_DODGE_AURA_FRAC: float = 0.20
var ultimo_agressor: Node = null
var _pd_gold_fx: Node2D = null
## Em combate aberto o cooldown da esquiva regenera mais lento (recurso competindo)
var _pressao_combate_timer: float = 0.0


# ============================================================
# ESQUIVA
# ============================================================

@export_category("Dodge")

@export var esquiva_velocidade: float = 480.0
@export var esquiva_duracao: float = 0.15
@export var esquiva_cooldown: float = 0.38

var pode_esquivar: bool = true
var esquivando: bool = false

var esquiva_timer: float = 0.0
var esquiva_duracao_timer: float = 0.0


# ============================================================
# ESTADO
# ============================================================

enum Estado {
	NORMAL,
	ATACANDO,
	ESQUIVANDO,
	MORTO
}

var estado: Estado = Estado.NORMAL


# ============================================================
# INVULNERABILIDADE
# ============================================================

var invulneravel: bool = false


# ============================================================
# DIREÇÃO
# ============================================================

var ultima_direcao: Vector2 = Vector2.DOWN
var direcao_esquiva: Vector2 = Vector2.DOWN


# ============================================================
# REFERÊNCIAS
# ============================================================

var owner_body: CharacterBody2D = null
var nen_system: NenSystem = null
var hatsu_system: HatsuSystem = null
var nen_beast_system: NenBeastSystem = null




# ============================================================
# READY
# ============================================================

func _ready() -> void:

	add_to_group("player_combat_system")


# ============================================================
# SETUP
var _cached_hitbox: Area2D = null
var _cached_shape: CollisionShape2D = null
var _cached_circle: CircleShape2D = null
var _alvos_atingidos_neste_golpe: Array[Node] = []
var _hitbox_desativar_timer: float = 0.0

# ============================================================
# SETUP
# ============================================================

func setup(body: CharacterBody2D) -> void:
	owner_body = body

	nen_system = owner_body.get_node_or_null("NenSystem") as NenSystem
	hatsu_system = owner_body.get_node_or_null("HatsuSystem") as HatsuSystem
	nen_beast_system = owner_body.get_node_or_null("NenBeastSystem") as NenBeastSystem

	# Criar e cachear a hitbox de ataque persistente para evitar alocações por frame
	if _cached_hitbox == null or not is_instance_valid(_cached_hitbox):
		_cached_hitbox = Area2D.new()
		_cached_hitbox.name = "PlayerPersistentHitbox"
		_cached_hitbox.collision_layer = 1 << 3 # Layer 4 (Hitbox)
		_cached_hitbox.collision_mask = (1 << 4) | (1 << 2) # Hurtbox (16) e Inimigos (4)
		_cached_hitbox.monitoring = false
		_cached_hitbox.monitorable = true

		_cached_shape = CollisionShape2D.new()
		_cached_circle = CircleShape2D.new()
		_cached_circle.radius = 36.0
		_cached_shape.shape = _cached_circle
		_cached_shape.disabled = true
		_cached_hitbox.add_child(_cached_shape)

		owner_body.add_child(_cached_hitbox)

		_cached_hitbox.area_entered.connect(_on_cached_hitbox_hit)
		_cached_hitbox.body_entered.connect(_on_cached_hitbox_hit)

	estado = Estado.NORMAL
	pode_atacar = true
	pode_esquivar = true
	invulneravel = false
	esquivando = false
	ataque_timer = 0.0
	esquiva_timer = 0.0

	if nen_system == null:
		push_warning("HunterCombatSystem: NenSystem não encontrado.")

# ============================================================
# PROCESS
# ============================================================

func _process(delta: float) -> void:
	_atualizar_timers(delta)
	if _hitbox_desativar_timer > 0.0:
		_hitbox_desativar_timer -= delta
		if _hitbox_desativar_timer <= 0.0:
			_desativar_hitbox_ataque()

var is_heavy_attack: bool = false


# ============================================================
# ATAQUE PESADO / FORTE E LENTO (COMBAT 2.0 - FASE F)
# ============================================================

func tentar_ataque_pesado(direcao: Vector2) -> bool:
	# Cancel rule 2: durante finisher (hit3), bufferiza o pesado em vez de dropar o input
	if estado == Estado.ATACANDO and not is_heavy_attack and combo_step == 2 and not pode_atacar:
		solicitar_heavy_buffer()
		return false

	if not pode_atacar or esquivando or estado == Estado.MORTO or owner_body == null:
		return false

	if hatsu_system != null and hatsu_system.has_method("ataques_bloqueados") and hatsu_system.ataques_bloqueados():
		_mostrar_texto_flutuante("🛡️ DEFESA PACÍFICA: ATAQUE BLOQUEADO", Color(0.3, 0.8, 1.0))
		return false

	if direcao == Vector2.ZERO:
		direcao = ultima_direcao

	ultima_direcao = direcao.normalized()
	pode_atacar = false
	estado = Estado.ATACANDO
	is_heavy_attack = true
	heavy_buffer_pendente = false
	heavy_buffer_timer = 0.0

	# Consumo leve de aura por impacto de Ko concentrado se Nen despertado
	if PlayerData != null and PlayerData.despertou_nen:
		var aura_atual: float = float(PlayerData.attributes.get("aura", 0.0))
		if aura_atual >= 10.0:
			PlayerData.attributes["aura"] = aura_atual - 10.0

	# Sem arco/círculo dourado no heavy — leitura limpa; peso fica no hitstop/shake/slash.
	if AudioManager != null:
		AudioManager.tocar_punch()

	_disparar_hitbox_ataque(ultima_direcao)
	_enviar_ataque_rede_se_cliente(true)
	ataque_timer = ataque_cooldown * 2.2 # Recuperação mais lenta
	return true


## Enfileira heavy enquanto o finisher ainda está em recovery (cancel rule 2).
func solicitar_heavy_buffer() -> void:
	heavy_buffer_pendente = true
	heavy_buffer_timer = HEAVY_BUFFER_MAX


# ============================================================
# ATAQUE (COMBO SYSTEM DE 3 GOLPES)
# ============================================================

func tentar_atacar(direcao: Vector2) -> void:
	if not pode_atacar or esquivando or estado == Estado.MORTO or owner_body == null:
		return

	is_heavy_attack = false

	if hatsu_system != null and hatsu_system.has_method("ataques_bloqueados") and hatsu_system.ataques_bloqueados():
		_mostrar_texto_flutuante("🛡️ DEFESA PACÍFICA: ATAQUE BLOQUEADO", Color(0.3, 0.8, 1.0))
		return

	# Avançar Combo se estiver dentro da janela
	if combo_window_timer > 0.0:
		combo_step = (combo_step + 1) % 3
	else:
		combo_step = 0
	combo_window_timer = COMBO_WINDOW_MAX

	var cd_ataque: float = ataque_cooldown
	match combo_step:
		0: cd_ataque *= 0.75 # Golpe 1 rápido
		1: cd_ataque *= 0.70 # Golpe 2 rápido
		2: cd_ataque *= 1.20 # Finalizador pesado

	if PlayerData.quest_states.get("guanyin_bodhisattva_ativo", false):
		var aura_atual: float = float(PlayerData.attributes.get("aura", 0.0))
		if aura_atual < 20.0:
			PlayerData.quest_states["guanyin_bodhisattva_ativo"] = false
			_mostrar_texto_flutuante("Aura do Bodhisattva Esgotada!", Color(1.0, 0.4, 0.4))
		else:
			PlayerData.attributes["aura"] = aura_atual - 20.0
			cd_ataque = 0.12
	elif PlayerData.quest_states.get("godspeed_ativo", false):
		var aura_atual: float = float(PlayerData.attributes.get("aura", 0.0))
		if aura_atual < 12.0:
			PlayerData.quest_states["godspeed_ativo"] = false
			_mostrar_texto_flutuante("Aura do Godspeed Esgotada!", Color(1.0, 0.4, 0.4))
		else:
			PlayerData.attributes["aura"] = aura_atual - 12.0
			cd_ataque = 0.18

	if direcao == Vector2.ZERO:
		direcao = ultima_direcao

	ultima_direcao = direcao.normalized()
	pode_atacar = false
	estado = Estado.ATACANDO

	if AudioManager != null:
		AudioManager.tocar_slash()

	# Swing arc distinto por step (identidade visual sem clip novo)
	var profile_key := "hit1"
	match combo_step:
		1: profile_key = "hit2"
		2: profile_key = "finisher"
	var swing_p: Dictionary = HIT_PROFILE[profile_key]
	CombatImpactEffect.spawn_swing_arc(
		owner_body, owner_body.global_position, ultima_direcao,
		float(swing_p["arc"]), swing_p["color"] as Color, combo_step == 2
	)
	# Godspeed: arco elétrico nos basics (modo amarrado ao ataque)
	if PlayerData != null and PlayerData.quest_states.get("godspeed_ativo", false):
		CombatImpactEffect.spawn_swing_arc(
			owner_body, owner_body.global_position, ultima_direcao,
			float(swing_p["arc"]) * 1.12, Color(0.55, 0.88, 1.0, 0.95), false
		)
		if owner_body != null and owner_body.has_method("_spawn_afterimage"):
			owner_body.call("_spawn_afterimage", Color(0.55, 0.9, 1.0, 0.55))

	_disparar_hitbox_ataque(ultima_direcao)
	_enviar_ataque_rede_se_cliente(false)
	ataque_timer = cd_ataque


func _enviar_ataque_rede_se_cliente(is_heavy: bool) -> void:
	# Em cliente/listen-host, a autoridade de dano é o coordinator (proxies não têm EnemySystem).
	if NetworkManager == null:
		return
	if owner_body == null:
		return
	if NetworkManager.current_mode == NetworkManager.NetworkMode.CLIENT_PEER:
		NetworkManager.rpc_id(
			1,
			"rpc_solicitar_ataque_servidor",
			owner_body.global_position,
			ultima_direcao,
			is_heavy
		)
	elif NetworkManager.has_method("is_listen_host") and NetworkManager.is_listen_host():
		if NetworkManager.has_method("solicitar_ataque_host_local"):
			NetworkManager.solicitar_ataque_host_local(
				owner_body.global_position,
				ultima_direcao,
				is_heavy
			)

# ============================================================
# DISPARAR HITBOX (REUTILIZAÇÃO CACHEADA SEM ALOCAÇÃO)
# ============================================================

func _disparar_hitbox_ataque(direcao: Vector2) -> void:
	if owner_body == null or _cached_hitbox == null:
		return

	_alvos_atingidos_neste_golpe.clear()

	var alcance_final: float = max(54.0, ataque_alcance * 1.2)
	if nen_system != null:
		alcance_final = nen_system.aplicar_ren_no_alcance(alcance_final)

	# Finalizador tem área ligeiramente maior
	if combo_step == 2:
		alcance_final *= 1.25

	if _cached_circle != null:
		_cached_circle.radius = max(36.0, alcance_final * 0.85)

	_cached_hitbox.position = direcao.normalized() * (alcance_final * 0.45)
	_cached_hitbox.monitoring = true
	if _cached_shape != null:
		_cached_shape.disabled = false

	_hitbox_desativar_timer = 0.14

	# Checar colisões imediatas
	for a in _cached_hitbox.get_overlapping_areas():
		_on_cached_hitbox_hit(a)
	for b in _cached_hitbox.get_overlapping_bodies():
		_on_cached_hitbox_hit(b)

func _desativar_hitbox_ataque() -> void:
	if _cached_hitbox != null and is_instance_valid(_cached_hitbox):
		_cached_hitbox.monitoring = false
	if _cached_shape != null and is_instance_valid(_cached_shape):
		_cached_shape.disabled = true
	_alvos_atingidos_neste_golpe.clear()

func _on_cached_hitbox_hit(alvo: Node) -> void:
	if alvo == null or not is_instance_valid(alvo) or alvo == owner_body:
		return

	var root_target: Node = alvo.get_parent() if alvo is Area2D and alvo.get_parent() != null else alvo
	if root_target == owner_body or root_target in _alvos_atingidos_neste_golpe or alvo in _alvos_atingidos_neste_golpe:
		return

	_alvos_atingidos_neste_golpe.append(alvo)
	_alvos_atingidos_neste_golpe.append(root_target)

	_on_attack_hit(alvo, _cached_hitbox)



# ============================================================
# ATAQUE ACERTOU
# ============================================================

func _on_attack_hit(
	alvo: Node,
	_hitbox: Area2D
) -> void:

	if owner_body == null:
		return

	if estado == Estado.MORTO:
		return

	if not is_instance_valid(alvo):
		return

	# Cliente em servidor dedicado: dano autoritativo vem via combat_hits_confirmed.
	if NetworkManager != null and NetworkManager.current_mode == NetworkManager.NetworkMode.CLIENT_PEER:
		return


	# ========================================================
	# ENCONTRAR INIMIGO
	# ========================================================

	var enemy: Node = alvo.get_parent() if alvo is Area2D and alvo.get_parent() != null else alvo

	if enemy == owner_body or alvo == owner_body:
		return

	# ========================================================
	# ENEMY SYSTEM / HURTBOX
	# ========================================================

	var enemy_system: Node = enemy.get_node_or_null("EnemySystem")
	if enemy_system == null and alvo.has_node("EnemySystem"):
		enemy_system = alvo.get_node("EnemySystem")

	var dano_base_calc: int = calcular_dano_fisico(enemy)
	
	# Multiplicador do Combo Step (1.0x -> 1.25x -> 1.80x) ou Ataque Pesado (2.4x)
	var mult_combo: float = 1.0
	var knockback_val: float = 80.0
	if is_heavy_attack:
		mult_combo = 2.40
		knockback_val = 360.0
	else:
		match combo_step:
			0:
				mult_combo = 1.0
				knockback_val = 80.0
			1:
				mult_combo = 1.25
				knockback_val = 130.0
			2:
				mult_combo = 1.80
				knockback_val = 240.0

	var dano: int = max(1, int(round(float(dano_base_calc) * mult_combo)))

	var is_crit: bool = is_heavy_attack
	if nen_system != null and (nen_system.tecnica_ativa(NenSystem.Tecnica.KO) or nen_system.tecnica_ativa(NenSystem.Tecnica.GYO)):
		is_crit = true

	# Perfect Dash → próximo golpe com KO garantido (postura/burst) + counter
	if next_hit_guaranteed_ko or contra_ataque_ativo:
		var was_ko: bool = next_hit_guaranteed_ko
		dano = int(round(float(dano) * (2.75 if was_ko else 1.50)))
		is_crit = true
		contra_ataque_ativo = false
		contra_ataque_timer = 0.0
		next_hit_guaranteed_ko = false
		next_hit_ko_timer = 0.0
		_limpar_pd_gold_fx()
		if was_ko:
			_mostrar_texto_flutuante("💥 GUARANTEED KO!", Color(1.0, 0.85, 0.2))
			if EventBus != null:
				EventBus.emit_hitstop(0.18)
				EventBus.emit_toast("GUARANTEED KO!", Color(1.0, 0.88, 0.25))
		else:
			_mostrar_texto_flutuante("💥 COUNTER STRIKE! +50%", Color(1.0, 0.8, 0.2))
			if EventBus != null:
				EventBus.emit_hitstop(0.16)
				EventBus.emit_toast("COUNTER!", Color(1.0, 0.85, 0.25))

	# Golpe durante recovery do inimigo (janela de skill pós-ataque)
	var ai_alvo = enemy.get_node_or_null("EnemyAI") if enemy != null else null
	if ai_alvo != null and ai_alvo.has_method("esta_em_recovery") and ai_alvo.esta_em_recovery():
		dano = int(round(float(dano) * 1.25))
		is_crit = true
		_mostrar_texto_flutuante("⏱ PUNISH +25%", Color(0.95, 0.75, 0.35))

	# Hitstop + shake + VFX por perfil (hit1 / hit2 / finisher / ko / heavy)
	if EventBus != null:
		var target_pos: Vector2 = enemy.global_position if enemy is Node2D else owner_body.global_position
		var profile: Dictionary = _resolver_hit_profile(is_crit)
		EventBus.emit_hitstop(float(profile["hitstop"]))
		EventBus.emit_directional_shake(float(profile["shake"]), float(profile["shake_dur"]), ultima_direcao)
		CombatImpactEffect.spawn_slash(enemy, target_pos, ultima_direcao, profile["color"] as Color)
		if bool(profile.get("dust", false)):
			CombatImpactEffect.spawn_dust_kickup(enemy, target_pos, ultima_direcao * (110.0 if is_heavy_attack else 80.0))
		# Finisher leve ainda ganha arco fino; heavy não spawna círculo/arco grosso.
		if not is_heavy_attack and combo_step == 2:
			CombatImpactEffect.spawn_swing_arc(enemy, target_pos, ultima_direcao, float(profile["arc"]) * 0.55, profile["color"] as Color, false)
		# Godspeed residual elétrico no impacto dos basics
		if not is_heavy_attack and PlayerData != null and PlayerData.quest_states.get("godspeed_ativo", false):
			HatsuProceduralFxKit.lightning_arcs(enemy, target_pos, ultima_direcao, Color(0.65, 0.9, 1.0), 0.75)
		EventBus.combat_hit_landed.emit(owner_body, enemy, dano, is_crit)
		EventBus.target_changed.emit(enemy)

	if enemy_system != null and enemy_system.has_method("take_damage"):
		if enemy_system.has_method("aplicar_dano_defesa"):
			var def_max: float = float(enemy_system.get("defesa_barra_max")) if enemy_system.get("defesa_barra_max") != null else 100.0
			if is_heavy_attack:
				# Golpe forte causa dano massivo na barra de defesa (50% da barra)
				enemy_system.aplicar_dano_defesa(def_max * 0.50, true)
			else:
				# Sequência de fracos drena progressivamente: 15% -> 20% -> 30%
				var pct: float = 0.15
				match combo_step:
					0: pct = 0.15
					1: pct = 0.20
					2: pct = 0.30
				enemy_system.aplicar_dano_defesa(def_max * pct, false)
				# Pressão de leves → inimigo pode entrar em guarda / retaliar
				if ai_alvo != null and ai_alvo.has_method("registrar_golpe_leve_recebido"):
					ai_alvo.registrar_golpe_leve_recebido()
		elif is_heavy_attack and enemy_system.has_method("aplicar_dano_postura"):
			enemy_system.aplicar_dano_postura(45.0)
		if enemy_system.has_method("is_in_aerial_combo_window") and enemy_system.is_in_aerial_combo_window():
			var bounces := int(enemy_system.wall_bounce_count) if "wall_bounce_count" in enemy_system else 0
			dano = int(round(float(dano) * HitStopManager.aerial_combo_multiplier(true, bounces)))
		enemy_system.take_damage(dano, ultima_direcao, knockback_val, owner_body, false)
		_pressao_combate_timer = 2.5
	elif alvo.has_method("receber_dano"):
		alvo.receber_dano(dano, ultima_direcao, knockback_val, owner_body)
	elif enemy.has_method("receber_dano"):
		enemy.receber_dano(dano, ultima_direcao, knockback_val, owner_body)


func cancelar_ataque_para_hatsu() -> void:
	# Cancel rule 3: Hatsu interrompe ataque imediatamente
	if estado == Estado.ATACANDO:
		estado = Estado.NORMAL
		pode_atacar = true
		ataque_timer = 0.0
		heavy_buffer_pendente = false
		heavy_buffer_timer = 0.0
		_desativar_hitbox_ataque()


func _resolver_hit_profile(is_crit: bool) -> Dictionary:
	if is_heavy_attack:
		return HIT_PROFILE["heavy"]
	var ko_ativo := false
	if nen_system != null and nen_system.tecnica_ativa(NenSystem.Tecnica.KO):
		ko_ativo = true
	if ko_ativo and (is_crit or combo_step == 2):
		return HIT_PROFILE["ko"]
	match combo_step:
		1:
			return HIT_PROFILE["hit2"]
		2:
			return HIT_PROFILE["finisher"]
		_:
			return HIT_PROFILE["hit1"]



# ============================================================
# CÁLCULO DE DANO
# ============================================================
#
# DANO FÍSICO:
#
#     dano_base + força
#
# DANO NEN:
#
#     força × poder_nen
#
# PODER NEN:
#
#     baseado na AURA MÁXIMA
#
# KO:
#
# ============================================================
# DANO FÍSICO & TÁTICAS DE NEN (SKILL-BASED)
# ============================================================

func calcular_dano_fisico(inimigo_alvo: Node = null, attack_tags: Array = [], hatsu: Resource = null) -> int:
	if CombatEngine != null and CombatEngine.has_method("calcular_dano_jogador"):
		return CombatEngine.calcular_dano_jogador(owner_body, nen_system, inimigo_alvo, {}, attack_tags, hatsu)

	var forca: float = float(obter_forca())
	var dano_base: float = float(ataque_dano_base)
	var dano_fisico: float = dano_base + forca
	return max(1, int(round(dano_fisico)))

# ============================================================
# RECEBER DANO (COM PERFECT DODGE)
# ============================================================

func receber_dano(
	dano: int,
	direcao_ataque: Vector2 = Vector2.ZERO,
	forca_knockback: float = 140.0,
	atacante: Node = null,
	attack_tags: Array = []
) -> void:
	if estado == Estado.MORTO:
		return

	# ========================================================
	# ESQUIVA & PERFECT DODGE (BULLET TIME + AURA RECOVERY)
	# ========================================================
	if invulneravel:
		if DamageNumberSystem != null and owner_body != null:
			DamageNumberSystem.spawn_esquiva(owner_body.global_position)
		if AudioManager != null:
			AudioManager.tocar_dodge()
		if esquivando and esquiva_duracao_timer > (esquiva_duracao - PERFECT_DODGE_HIT_WINDOW):
			_executar_perfect_dodge(atacante)
		return

	var dano_final: int = 1
	if CombatEngine != null and CombatEngine.has_method("calcular_dano_sofrido_jogador"):
		dano_final = CombatEngine.calcular_dano_sofrido_jogador(dano, nen_system, hatsu_system, atacante, {}, attack_tags)
	else:
		var defesa: int = obter_defesa()
		dano_final = max(1, dano - defesa)

	if dano_final <= 0:
		return

	# ========================================================
	# HP
	# ========================================================
	var hp: int = obter_hp()


	hp -= dano_final

	hp = max(
		hp,
		0
	)

	PlayerData.attributes["vida"] = hp

	_executar_hit_flash()

	if AudioManager != null:
		if dano_final <= 2 and dano >= 10:
			AudioManager.tocar_bloqueio()
			if DamageNumberSystem != null and owner_body != null:
				DamageNumberSystem.spawn_bloqueio(owner_body.global_position)
		else:
			AudioManager.tocar_hurt()

	if EventBus != null:
		EventBus.emit_camera_shake(0.35, 0.20)
		EventBus.player_damaged.emit(hp, obter_hp_max(), dano_final)

	print(
		"DANO RECEBIDO: ",
		dano_final,
		" | HP: ",
		hp,
		"/",
		obter_hp_max()
	)

	if atacante != null:
		ultimo_agressor = atacante
		_pressao_combate_timer = 2.5

	# ========================================================
	# MORTE
	# ========================================================

	if hp <= 0:
		morrer(ultimo_agressor)


func _executar_hit_flash() -> void:
	if owner_body == null:
		return
	var sprite: Node2D = owner_body.get_node_or_null("Sprite2D") as Node2D
	if sprite == null:
		sprite = owner_body.get_node_or_null("CharacterRenderer") as Node2D
	if sprite != null:
		var orig_mod: Color = sprite.modulate
		sprite.modulate = Color(2.5, 2.5, 2.5, 1.0)
		var tween = owner_body.create_tween()
		if tween != null:
			tween.tween_property(sprite, "modulate", orig_mod, 0.08)




# ============================================================
# ESQUIVA (COM CANCEL WINDOW DE ATAQUE)
# ============================================================

func tentar_esquivar(
	direcao: Vector2 = Vector2.ZERO
) -> bool:

	if not pode_esquivar:
		return false

	if esquivando:
		return false

	if estado == Estado.MORTO:
		return false

	if owner_body == null:
		return false

	if hatsu_system != null and hatsu_system.has_method("esquivas_bloqueadas") and hatsu_system.esquivas_bloqueadas():
		_mostrar_texto_flutuante("🚫 ESQUIVA BLOQUEADA POR JURAMENTO", Color(1.0, 0.4, 0.4))
		return false

	# CANCEL WINDOW: Cancela a animação de ataque instantaneamente para esquivar
	if estado == Estado.ATACANDO:
		_desativar_hitbox_ataque()
		ataque_timer = 0.0
		pode_atacar = true

	if direcao == Vector2.ZERO:
		direcao = ultima_direcao

	direcao_esquiva = direcao.normalized()

	esquivando = true
	invulneravel = true
	pode_esquivar = false

	estado = Estado.ESQUIVANDO

	if AudioManager != null:
		AudioManager.tocar_dodge()

	# Rastro residual fica a cargo do Player (_atualizar_dash_trail)

	if hatsu_system != null and hatsu_system.has_method("registrar_esquiva_perfeita"):
		hatsu_system.registrar_esquiva_perfeita()

	esquiva_duracao_timer = esquiva_duracao
	# Em combate aberto: dash custa mais (cooldown maior) — recurso competindo
	var cd_mult: float = 1.55 if _pressao_combate_timer > 0.0 else 1.0
	esquiva_timer = esquiva_cooldown * cd_mult

	# Perfect Dodge por leitura de telegraph (não só i-frames mid-hit)
	_tentar_perfect_dodge_por_telegraph()

	return true


func _tentar_perfect_dodge_por_telegraph() -> void:
	if owner_body == null or contra_ataque_ativo or next_hit_guaranteed_ko:
		return
	var tree := owner_body.get_tree()
	if tree == null:
		return
	for node in tree.get_nodes_in_group("enemy"):
		if node == null or not is_instance_valid(node) or not (node is Node2D):
			continue
		var dist: float = owner_body.global_position.distance_to((node as Node2D).global_position)
		if dist > PERFECT_DODGE_TELEGRAPH_RANGE:
			continue
		var ai = node.get_node_or_null("EnemyAI")
		if ai == null or not ai.has_method("esta_telegrafando"):
			continue
		if not ai.esta_telegrafando():
			continue
		# Hit iminente: windup restante dentro da janela de 0.18s
		var windup_left: float = float(ai.get("windup_timer")) if "windup_timer" in ai else PERFECT_DODGE_HIT_WINDOW
		if windup_left > PERFECT_DODGE_HIT_WINDOW + 0.02:
			continue
		_executar_perfect_dodge(node)
		return



# ============================================================
# ATUALIZAR TIMERS
# ============================================================

func _atualizar_timers(
	delta: float
) -> void:

	if _pressao_combate_timer > 0.0:
		_pressao_combate_timer -= delta

	# Combo Window
	if combo_window_timer > 0.0:
		combo_window_timer -= delta
		if combo_window_timer <= 0.0:
			combo_step = 0

	# Buff de Contra-Ataque de Perfect Dodge
	if contra_ataque_timer > 0.0:
		contra_ataque_timer -= delta
		if contra_ataque_timer <= 0.0:
			contra_ataque_ativo = false
	if next_hit_ko_timer > 0.0:
		next_hit_ko_timer -= delta
		if next_hit_ko_timer <= 0.0:
			next_hit_guaranteed_ko = false
			_limpar_pd_gold_fx()

	# Heavy buffer timer (cancel rule 2)
	if heavy_buffer_timer > 0.0:
		heavy_buffer_timer -= delta
		if heavy_buffer_timer <= 0.0:
			heavy_buffer_timer = 0.0
			if not (estado == Estado.ATACANDO and not pode_atacar):
				heavy_buffer_pendente = false

	# Ataque
	if ataque_timer > 0.0:
		ataque_timer -= delta
		if ataque_timer <= 0.0:
			ataque_timer = 0.0
			pode_atacar = true
			if estado == Estado.ATACANDO:
				estado = Estado.NORMAL
			# Flush heavy buffer assim que recovery libera
			if heavy_buffer_pendente and not esquivando and estado != Estado.MORTO:
				heavy_buffer_pendente = false
				heavy_buffer_timer = 0.0
				tentar_ataque_pesado(ultima_direcao)

	# Cooldown Esquiva (mais lento sob pressão de combate)
	if esquiva_timer > 0.0:
		var regen: float = delta * (0.62 if _pressao_combate_timer > 0.0 else 1.0)
		esquiva_timer -= regen
		if esquiva_timer <= 0.0:
			esquiva_timer = 0.0
			pode_esquivar = true

	# Duração Esquiva
	if esquivando:
		esquiva_duracao_timer -= delta
		if esquiva_duracao_timer <= 0.0:
			esquiva_duracao_timer = 0.0
			_finalizar_esquiva()


# ============================================================
# MOVIMENTO DA ESQUIVA
# ============================================================

func processar_movimento_esquiva() -> void:

	if not esquivando:
		return

	if owner_body == null:
		return


	owner_body.velocity = (
		direcao_esquiva
		* esquiva_velocidade
	)

	owner_body.move_and_slide()


# ============================================================
# FINALIZAR ESQUIVA
# ============================================================

func _finalizar_esquiva() -> void:

	esquivando = false

	invulneravel = false


	if estado == Estado.ESQUIVANDO:

		estado = Estado.NORMAL


	if owner_body != null:

		owner_body.velocity = Vector2.ZERO


# ============================================================
# MORTE
# ============================================================

func morrer(agressor: Node = null) -> void:

	if estado == Estado.MORTO:
		return

	# Intercepção da Besta de Nen (Fênix)
	if nen_beast_system != null and nen_beast_system.verificar_morte_fatal():
		return

	estado = Estado.MORTO

	PlayerData.attributes["vida"] = 0

	if owner_body != null:
		owner_body.velocity = Vector2.ZERO
		if owner_body.has_method("travar_controles"):
			owner_body.travar_controles(true)
		if owner_body.has_method("tocar_animacao_morte"):
			owner_body.tocar_animacao_morte()

	# ========================================================
	# DESATIVAR NEN
	# ========================================================

	if nen_system != null:
		nen_system.desativar_todas_tecnicas()

	if EventBus != null:
		EventBus.emit_hitstop(0.12)
		EventBus.emit_camera_shake(0.70, 0.40)
		EventBus.player_died.emit()

	print(
		"PERSONAGEM MORREU!"
	)
	player_morreu.emit()
	var alvo_agressor = agressor if agressor != null else ultimo_agressor
	# Em multiplayer dedicado o respawn é autoritativo — só toast, sem DeathScreen local.
	if NetworkManager != null and NetworkManager.current_mode == NetworkManager.NetworkMode.CLIENT_PEER:
		if EventBus != null and EventBus.has_method("emit_toast"):
			EventBus.emit_toast("☠️ Desmaiado! Aguarde revive ([E] no aliado) ou renasça no spawn.")
		return
	_exibir_tela_morte(alvo_agressor)


## Morte confirmada pelo servidor (sem DeathScreen offline).
func morrer_rede() -> void:
	if estado == Estado.MORTO:
		return
	estado = Estado.MORTO
	if PlayerData != null:
		PlayerData.attributes["vida"] = 0
	if owner_body != null:
		owner_body.velocity = Vector2.ZERO
		if owner_body.has_method("travar_controles"):
			owner_body.travar_controles(true)
		if owner_body.has_method("tocar_animacao_morte"):
			owner_body.tocar_animacao_morte()
	if nen_system != null:
		nen_system.desativar_todas_tecnicas()
	player_morreu.emit()


func _exibir_tela_morte(agressor: Node = null) -> void:
	var death_ui = get_tree().root.get_node_or_null("DeathScreenUI")
	if death_ui == null:
		var scn_death = load("res://ui/DeathScreen/DeathScreenUI.gd")
		if scn_death:
			death_ui = scn_death.new()
			death_ui.name = "DeathScreenUI"
			get_tree().root.call_deferred("add_child", death_ui)
	if death_ui != null and death_ui.has_method("exibir"):
		death_ui.exibir(agressor)


func reviver() -> void:
	estado = Estado.NORMAL
	pode_atacar = true
	pode_esquivar = true
	esquivando = false
	invulneravel = true

	var hp_max: int = obter_hp_max()
	PlayerData.attributes["vida"] = hp_max

	var a_max: float = obter_aura_max()
	PlayerData.attributes["aura"] = a_max

	if owner_body != null:
		if owner_body.has_method("limpar_estado_desmaio"):
			owner_body.limpar_estado_desmaio()
		if owner_body.has_method("travar_controles"):
			owner_body.travar_controles(false)

	var tree := get_tree()
	if tree != null:
		var timer := tree.create_timer(1.2)
		timer.timeout.connect(func():
			invulneravel = false
		)



# ============================================================
# GASTAR AURA
# ============================================================

func gastar_aura(
	valor: int
) -> bool:

	if nen_system != null:

		return nen_system.gastar_aura(
			valor
		)


	return false


# ============================================================
# RECUPERAR AURA
# ============================================================

func recuperar_aura(
	valor: int
) -> void:

	if nen_system != null:

		nen_system.recuperar_aura(
			valor
		)


# ============================================================
# UTILIDADES — PLAYER DATA
# ============================================================

func obter_hp() -> int:

	return int(
		PlayerData.attributes["vida"]
	)


func obter_hp_max() -> int:

	return int(
		PlayerData.attributes["vida_max"]
	)


func obter_forca() -> int:

	var base_forca: int = int(
		PlayerData.attributes["forca"]
	)

	if nen_beast_system != null and nen_beast_system.berserker_ativo:
		return int(base_forca * 1.5)

	return base_forca



func obter_defesa() -> int:
	var def_base: int = int(PlayerData.attributes.get("defesa", 10))
	var bonus_nen: int = 0
	if PlayerData.despertou_nen:
		var nivel_nen: int = int(PlayerData.attributes.get("nivel_nen", 0))
		var aura_atual: float = float(PlayerData.attributes.get("aura", 0.0))
		var aura_max: float = float(PlayerData.attributes.get("aura_max", 1.0))
		var perc_aura: float = clamp(aura_atual / max(1.0, aura_max), 0.0, 1.0)
		# Nen fortalece a pele e a resistência corporal: +15% base + escalonamento por nível de Nen e aura
		bonus_nen = int(float(def_base) * 0.15 + (float(nivel_nen) * 2.0) * (0.5 + 0.5 * perc_aura))
	return def_base + bonus_nen


func obter_velocidade() -> int:

	return int(
		PlayerData.attributes["velocidade"]
	)


func obter_aura() -> float:

	return float(
		PlayerData.attributes["aura"]
	)


func obter_aura_max() -> float:

	return float(
		PlayerData.attributes["aura_max"]
	)


func obter_level() -> int:

	return int(
		PlayerData.attributes["nivel"]
	)


# ============================================================
# ESTADO
# ============================================================

func esta_vivo() -> bool:

	return (
		estado != Estado.MORTO
		and obter_hp() > 0
	)


# ============================================================
# SKILL & PERFECT DODGE EXECUTION
# ============================================================

func _executar_perfect_dodge(_atacante: Node) -> void:
	if (contra_ataque_ativo and contra_ataque_timer > 0.15) or next_hit_guaranteed_ko:
		return # Evita double-trigger (telegraph + i-frame no mesmo dash)

	perfect_dodge_executado.emit()
	PlayerData.registrar_estatistica("perfect_dodges", 1)

	contra_ataque_ativo = true
	contra_ataque_timer = CONTRA_ATAQUE_JANELA
	next_hit_guaranteed_ko = true
	next_hit_ko_timer = CONTRA_ATAQUE_JANELA
	_pressao_combate_timer = 2.5
	_aplicar_pd_gold_fx()

	# Whiff: inimigo telegrafando perde o golpe e entra em recovery (punish window)
	if _atacante != null and is_instance_valid(_atacante):
		var ai = _atacante.get_node_or_null("EnemyAI")
		if ai != null and ai.has_method("forcar_whiff_por_perfect_dodge"):
			ai.forcar_whiff_por_perfect_dodge()

	# Slow-mo: time_scale 0.25 por 0.15s reais
	if EventBus != null:
		if EventBus.has_method("emit_hitstop_scaled"):
			EventBus.emit_hitstop_scaled(PERFECT_DODGE_SLOWMO_REAL, PERFECT_DODGE_TIMESCALE)
		else:
			EventBus.emit_hitstop(PERFECT_DODGE_SLOWMO_REAL)
		EventBus.emit_toast("⚡ PERFECT DASH", Color(1.0, 0.88, 0.25))
		if owner_body != null:
			EventBus.emit_directional_shake(0.35, 0.22, -ultima_direcao)

	if AudioManager != null:
		# SFX agudo de impacto
		if AudioManager.has_method("tocar_sfx_tipo"):
			AudioManager.tocar_sfx_tipo("perfect_dodge", 1.15)
		AudioManager.tocar_perfect_dodge()

	# Juice visual: aura burst dourada + poeira
	if owner_body != null:
		var pd_pos: Vector2 = owner_body.global_position
		CombatImpactEffect.spawn_aura_burst(owner_body, pd_pos, Color(1.0, 0.85, 0.25, 0.95))
		CombatImpactEffect.spawn_dust_kickup(owner_body, pd_pos, -ultima_direcao * 80.0)
		if DamageNumberSystem != null and DamageNumberSystem.has_method("spawn_perfect_dodge"):
			DamageNumberSystem.spawn_perfect_dodge(owner_body)

	# Recuperar 20% da Aura Máxima
	var aura_max_ref: float = float(PlayerData.attributes.get("aura_max", 100.0))
	if nen_system != null and nen_system.has_method("obter_aura_maxima"):
		aura_max_ref = float(nen_system.obter_aura_maxima())
	var aura_recup: int = max(1, int(round(aura_max_ref * PERFECT_DODGE_AURA_FRAC)))
	if nen_system != null:
		nen_system.recuperar_aura(aura_recup)
	else:
		var a_max: float = float(PlayerData.attributes.get("aura_max", 100.0))
		var a_cur: float = float(PlayerData.attributes.get("aura", 0.0))
		PlayerData.attributes["aura"] = min(a_max, a_cur + float(aura_recup))

	_mostrar_texto_flutuante(
		"⚡ PD +%d AURA · KO HIT %.0fs" % [aura_recup, CONTRA_ATAQUE_JANELA],
		Color(1.0, 0.88, 0.25)
	)

	if TutorialManager != null and TutorialManager.has_method("disparar_tutorial_contextual"):
		TutorialManager.disparar_tutorial_contextual("perfect_dodge")


func _aplicar_pd_gold_fx() -> void:
	_limpar_pd_gold_fx()
	if owner_body == null:
		return
	var fx := Node2D.new()
	fx.name = "PerfectDashGoldAura"
	fx.z_index = 25
	owner_body.add_child(fx)
	var spr := Sprite2D.new()
	var img := Image.create(20, 28, false, Image.FORMAT_RGBA8)
	for x in range(20):
		for y in range(28):
			var d: float = Vector2(x - 10, y - 14).length() / 14.0
			if d < 1.0:
				img.set_pixel(x, y, Color(1.0, 0.85, 0.2, 0.35 * (1.0 - d)))
	spr.texture = ImageTexture.create_from_image(img)
	spr.modulate = Color(1.0, 0.9, 0.35, 0.85)
	fx.add_child(spr)
	_pd_gold_fx = fx
	var tw := fx.create_tween().set_loops()
	tw.tween_property(spr, "modulate:a", 0.35, 0.25)
	tw.tween_property(spr, "modulate:a", 0.9, 0.25)


func _limpar_pd_gold_fx() -> void:
	if _pd_gold_fx != null and is_instance_valid(_pd_gold_fx):
		_pd_gold_fx.queue_free()
	_pd_gold_fx = null



func _mostrar_texto_flutuante(texto: String, cor: Color) -> void:
	# Clarity: feedback tático (IMPACTO PESADO / COUNTER / PUNISH / PD) não cobre o combate.
	# Mensagens importantes já vão para toast/HUD quando necessário.
	if DamageNumberSystem != null and DamageNumberSystem.get("COMBAT_CLARITY") == true:
		return
	if owner_body == null:
		return
	var tree := get_tree()
	if tree != null:
		var dns = tree.root.get_node_or_null("DamageNumberSystem")
		if dns != null and dns.has_method("spawn_texto"):
			dns.spawn_texto(owner_body, texto, cor, 1.1)
			return
	var lbl := Label.new()
	lbl.text = texto
	lbl.add_theme_font_size_override("font_size", 5)
	lbl.add_theme_color_override("font_color", cor)
	lbl.position = Vector2(-25, -30)
	owner_body.add_child(lbl)

	var tween = owner_body.create_tween()
	tween.tween_property(lbl, "position", lbl.position + Vector2(0, -18), 0.9)
	tween.parallel().tween_property(lbl, "modulate:a", 0.0, 0.9)
	tween.tween_callback(lbl.queue_free)
