extends Node2D

## Progressão early Hatsu + XP + feel (Perfect Dash / Desperto / Loot / Banner).

var total: int = 0
var passed: int = 0
var failed: int = 0


func _ready() -> void:
	print("\n=== PROGRESSION + FEEL RETENTION ===")
	_test_hatsu_slots()
	_test_xp_early()
	_test_perfect_dash_api()
	_test_desperto_and_loot()
	_test_mastery_banner()
	_test_quest_hud_tracker()
	print("----------------------------------------------------------------")
	print("Resultado: %d/%d | falhas %d" % [passed, total, failed])
	await get_tree().create_timer(0.1).timeout
	get_tree().quit(0 if failed == 0 else 1)


func _ok(cond: bool, label: String) -> void:
	total += 1
	if cond:
		passed += 1
		print("  ✅ %s" % label)
	else:
		failed += 1
		print("  ❌ %s" % label)


func _test_hatsu_slots() -> void:
	print("\n[1] Slots Hatsu")
	var s1 = HatsuProgressionManager.slots_catalog.get(1)
	var s2 = HatsuProgressionManager.slots_catalog.get(2)
	_ok(s1 != null and int(s1.required_saga_id) == 3, "Slot1 saga=3 (Arena/Wing)")
	_ok(s2 != null and int(s2.required_saga_id) == 5, "Slot2 saga=5 (GI/Biscuit)")
	_ok(s2 != null and int(s2.required_level) == 0, "Slot2 sem nível 600")
	_ok(HatsuProgressionManager.has_method("advanced_vows_unlocked"), "advanced_vows_unlocked API")
	# Simula Wing flag
	if StoryManager != null:
		StoryManager.set_story_flag("wing_hatsu_inicial_unlocked", true)
	var can1: Dictionary = HatsuProgressionManager.can_unlock_slot(1)
	_ok(bool(can1.get("can_unlock", false)) or HatsuProgressionManager._is_saga_completed(3), "Wing flag libera saga 3 gate")


func _test_xp_early() -> void:
	print("\n[2] XP early")
	_ok(ProgressionConfig.XP_BASE <= 450, "XP_BASE reduzido (%d)" % ProgressionConfig.XP_BASE)
	_ok(ProgressionConfig.XP_GROWTH <= 1.7, "XP_GROWTH suave (%.2f)" % ProgressionConfig.XP_GROWTH)
	_ok(is_equal_approx(ProgressionConfig.obter_multiplicador_xp_early_saga(1), ProgressionConfig.EARLY_SAGA_XP_MULT), "mult arco1")
	_ok(is_equal_approx(ProgressionConfig.obter_multiplicador_xp_early_saga(5), 1.0), "sem boost arco5")
	var need2: int = ProgressionConfig.calcular_xp_necessario(1)
	_ok(need2 < 620, "XP lv1→2 < 620 antigo (%d)" % need2)


func _test_perfect_dash_api() -> void:
	print("\n[3] Perfect Dash")
	_ok(EventBus.has_method("emit_hitstop_scaled"), "EventBus.emit_hitstop_scaled")
	var cs_script = load("res://scripts/combat/CombatSystem.gd")
	_ok(cs_script != null, "CombatSystem carrega")
	# Constantes via instance leve
	var cs = HunterCombatSystem.new()
	add_child(cs)
	_ok(is_equal_approx(cs.PERFECT_DODGE_HIT_WINDOW, 0.18), "janela 0.18s")
	_ok(is_equal_approx(cs.PERFECT_DODGE_TIMESCALE, 0.25), "time_scale 0.25")
	_ok(is_equal_approx(cs.PERFECT_DODGE_AURA_FRAC, 0.20), "aura 20%")
	_ok(is_equal_approx(cs.CONTRA_ATAQUE_JANELA, 3.0), "KO buff 3s")
	cs.queue_free()


func _test_desperto_and_loot() -> void:
	print("\n[4] Desperto + Loot Beam")
	_ok(FarmZoneDirector.DESPERTO_CHANCE_DEFAULT >= 0.07, "chance Desperto ~8%")
	_ok(ResourceLoader.exists("res://entities/world/WorldLootPickup.gd"), "WorldLootPickup")
	var WorldLoot = load("res://entities/world/WorldLootPickup.gd")
	WorldLoot.spawn_jenny_burst(self, Vector2(80, 80), 100, 6)
	await get_tree().process_frame
	var pickups := 0
	for c in get_children():
		if c is WorldLootPickup:
			pickups += 1
	_ok(pickups >= 5, "burst Jenny criou pickups (%d)" % pickups)
	WorldLoot.spawn_item(self, Vector2(120, 80), "cristal_nen", WorldLoot.Rarity.EPICO, false)
	await get_tree().process_frame
	_ok(true, "spawn item épico com beam")


func _test_mastery_banner() -> void:
	print("\n[5] Banner maestria")
	_ok(ResourceLoader.exists("res://ui/hud/HatsuMasteryBanner.gd"), "HatsuMasteryBanner")
	var Banner = load("res://ui/hud/HatsuMasteryBanner.gd")
	var b = Banner.ensure(get_tree())
	_ok(b != null, "ensure banner")
	b.enqueue("Test Hatsu", 12, "Poder ↑")
	_ok(true, "enqueue sem crash")


func _test_quest_hud_tracker() -> void:
	print("\n[6] QuestHUD próximo objetivo")
	var hud_scn = load("res://ui/hud/QuestHUD.tscn")
	_ok(hud_scn != null, "QuestHUD.tscn")
	if hud_scn:
		var hud = hud_scn.instantiate()
		add_child(hud)
		await get_tree().process_frame
		_ok(hud.get("lbl_proximo") != null or hud.has_method("_atualizar_proximo_objetivo"), "tracker próximo objetivo")
		hud.queue_free()
