extends Node

# ============================================================
# MECHANICS PACING + BALANCE GUARD (deliberate medium + skill gap)
# ============================================================

const EnemyScalingHelper = preload("res://resource/status/EnemyScalingHelper.gd")
const FarmZoneCatalog = preload("res://resource/world/FarmZoneCatalog.gd")
const HatsuConfig = preload("res://scripts/systems/hatsu/HatsuConfig.gd")
const HunterMenuUI = preload("res://ui/HunterMenu/HunterMenuUI.gd")

var total := 0
var passed := 0


func assert_true(cond: bool, msg: String) -> void:
	total += 1
	if cond:
		passed += 1
		print("  OK  ", msg)
	else:
		print("  FAIL ", msg)
		push_error(msg)


func _ready() -> void:
	print("=== MECHANICS PACING + BALANCE GUARD ===")
	_test_xp_curve_deliberate()
	_test_enemy_ttk_medium()
	_test_difficulty_normal_pressure()
	_test_combat_skill_gap()
	_test_farm_pacing()
	_test_hatsu_gates()
	await _test_hunter_menu_tabs()
	print("=== RESULT %d/%d ===" % [passed, total])
	get_tree().quit(0 if passed == total else 1)


func _test_xp_curve_deliberate() -> void:
	print("-- xp curve --")
	assert_true(ProgressionConfig.XP_BASE >= 350 and ProgressionConfig.XP_BASE <= 500, "XP_BASE early generoso (%d)" % ProgressionConfig.XP_BASE)
	assert_true(ProgressionConfig.XP_GROWTH >= 1.5 and ProgressionConfig.XP_GROWTH <= 1.75, "XP_GROWTH early suave")
	assert_true(ProgressionConfig.obter_multiplicador_xp_early_saga(1) > 1.0, "boost XP sagas 1–2")
	var soft := ProgressionConfig.obter_multiplicador_xp_soft_cap(14, 1)
	assert_true(soft >= 0.08 and soft <= 1.0, "soft-cap residual nunca zera")
	assert_true(float(ProgressionConfig.SECONDARY_STAT_DEFAULTS["regen_aura"]) <= 4.5, "regen_aura exige gestão")


func _test_enemy_ttk_medium() -> void:
	print("-- enemy ttk --")
	var mob = EnemyScalingHelper.calcular_atributos_inimigo(10, "bruiser", false, false, 1)
	var elite = EnemyScalingHelper.calcular_atributos_inimigo(10, "bruiser", false, true, 2)
	var boss = EnemyScalingHelper.calcular_atributos_inimigo(10, "boss", true, false, 4)
	assert_true(int(mob["max_health"]) > 0, "mob HP > 0")
	assert_true(int(elite["max_health"]) > int(mob["max_health"]), "elite mais tank que mob")
	assert_true(int(boss["max_health"]) > int(elite["max_health"]), "boss mais tank que elite")
	assert_true(int(mob["strength"]) > 0, "mob strength > 0")


func _test_difficulty_normal_pressure() -> void:
	print("-- difficulty NORMAL --")
	var prev = PlayerData.dificuldade
	PlayerData.dificuldade = PlayerData.Dificuldade.NORMAL
	var pe = PlayerData.obter_multiplicador_dificuldade_inimigo()
	var pp = PlayerData.obter_multiplicador_dificuldade()
	assert_true(float(pe["dano"]) >= 1.1, "NORMAL: inimigo dá mais pressão")
	assert_true(float(pe["hp"]) >= 1.05, "NORMAL: inimigo um pouco mais tank")
	assert_true(is_equal_approx(float(pp["hp"]), 1.0), "NORMAL: player HP neutro")
	assert_true(is_equal_approx(float(pp["xp"]), 1.0), "NORMAL: XP neutro")
	PlayerData.dificuldade = prev


func _test_combat_skill_gap() -> void:
	print("-- combat skill gap --")
	var combat_script = load("res://scripts/combat/CombatSystem.gd")
	assert_true(combat_script != null, "CombatSystem carrega")
	var src := FileAccess.get_file_as_string("res://scripts/combat/CombatSystem.gd")
	assert_true(src.find("ataque_cooldown: float = 0.40") >= 0, "ataque base 0.40s")
	assert_true(src.find("COMBO_WINDOW_MAX: float = 0.38") >= 0, "combo window skill")
	assert_true(src.find("esquiva_cooldown: float = 0.38") >= 0, "esquiva CD deliberada")
	var player_src := FileAccess.get_file_as_string("res://entities/Player/Player.gd")
	assert_true(player_src.find("clamp(cooldown, 0.24, 0.55)") >= 0, "attack CD floor 0.24")


func _test_farm_pacing() -> void:
	print("-- farm pacing --")
	var estrada = FarmZoneCatalog.criar_zona_estrada()
	assert_true(estrada.max_alive <= 5, "estrada: menos mobs simultâneos")
	assert_true(estrada.respawn_delay >= 20.0, "estrada: respawn mais lento")
	var floresta = FarmZoneCatalog.criar_zona_floresta()
	assert_true(floresta.max_alive <= 6, "floresta: densidade controlada")
	assert_true(floresta.respawn_delay >= 24.0, "floresta: respawn deliberado")


func _test_hatsu_gates() -> void:
	print("-- hatsu gates --")
	assert_true(HatsuConfig.HATSU_CREATION_COOLDOWN >= 900.0, "criação Hatsu deliberada")
	assert_true(HatsuConfig.HATSU_SWITCH_COOLDOWN <= 300.0, "troca de slot não pune 10min")
	assert_true(HatsuConfig.SAFE_LEVEL_DELTA == 10, "anti-farm SAFE delta")
	assert_true(HatsuConfig.ZERO_XP_LEVEL_DELTA == 30, "anti-farm ZERO delta")
	assert_true(HatsuConfig.CREATOR_RANK_LEVEL_FORTE >= 30, "Hatsu forte gated")


func _test_hunter_menu_tabs() -> void:
	print("-- hunter menu tabs --")
	assert_true(HunterMenuUI.TAB_COUNT == 10, "TAB_COUNT 10")
	assert_true(HunterMenuUI.TAB_APPEARANCE == 9, "Aparência = 9")
	assert_true(HunterMenuUI.TAB_GUIDE == 7, "Guia = 7")
	assert_true(HunterMenuUI.TAB_MAP == 8, "Mapa = 8")
	assert_true(HunterMenuUI.TAB_ASSOCIACAO == 5, "Associação = 5")
	var ui = HunterMenuUI.new()
	add_child(ui)
	await get_tree().process_frame
	assert_true(ui.tab_container != null, "tab_container existe")
	assert_true(ui.tab_container.get_tab_count() == 10, "runtime 10 abas")
	ui.definir_aba_ativa(HunterMenuUI.TAB_APPEARANCE)
	assert_true(ui.tab_container.current_tab == 9, "definir Aparência ok")
	assert_true(ui.obter_indice_aba("Mapa") == HunterMenuUI.TAB_MAP, "obter_indice_aba(Mapa)")
	ui.queue_free()
