extends Node

# ============================================================
# Immersion / professional polish pass
# godot --headless --path . res://scratch/test_immersion_pro_polish_suite.tscn
# ============================================================

var _passed: int = 0
var _failed: int = 0


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  PASS: ", msg)
	else:
		_failed += 1
		print("  FAIL: ", msg)


func _read(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	return f.get_as_text()


func _ready() -> void:
	print("\n========== TEST IMMERSION PRO POLISH ==========")
	await get_tree().process_frame
	_test_toast_pipeline()
	_test_scene_transition()
	_test_quest_chrome_hxh()
	print("========== RESULTADO: %d ok / %d fail ==========" % [_passed, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func _test_toast_pipeline() -> void:
	print("\n[1] Toast pipeline")
	_assert(EventBus != null, "EventBus")
	_assert(EventBus.has_signal("toast_requested"), "toast_requested")
	_assert(EventBus.has_signal("toast_enviado"), "toast_enviado alias")
	var hud_src := _read("res://ui/hud/PlayerHUD.gd")
	_assert("cor_borda" in hud_src and "exibir_notificacao(mensagem, cor_borda)" in hud_src, "toast usa cor")
	_assert("tocar_ui_error" in hud_src, "erro com SFX distinto")
	var equip := _read("res://ui/Hatsu/HatsuEquipUI.gd")
	_assert("toast_enviado" in equip, "HatsuEquip ainda checa toast_enviado (agora existe)")


func _test_scene_transition() -> void:
	print("\n[2] SceneTransition")
	_assert(SceneTransition != null or ClassDB.class_exists("SceneTransitionClass"), "SceneTransition disponível")
	var st := _read("res://autoload/SceneTransition.gd")
	_assert("estrada_padokia" in st and "floresta_vestigios" in st, "MAP_TITLES farm maps")
	_assert("dungeon_ruinas_zaban" in st, "MAP_TITLES dungeon")
	_assert("LOADING_TIPS" in st and "lbl_loading_tip" in st, "loading tip")
	var hm := _read("res://ui/HunterMenu/HunterMenuUI.gd")
	_assert("SceneTransition" in hm and "CharacterSelectionUI" in hm, "HunterMenu via SceneTransition")
	var cs := _read("res://ui/CharacterSelection/CharacterSelectionUI.gd")
	_assert("MultiplayerMenuUI" in cs and "mudar_cena" in cs, "CharSelect→MP via transition")


func _test_quest_chrome_hxh() -> void:
	print("\n[3] Quest / Journal HxH")
	var qh := _read("res://ui/hud/QuestHUD.gd")
	_assert("criar_style_botao_hxh" in qh, "QuestHUD botões HxH")
	var gps := _read("res://ui/hud/MissionGPSIndicator.gd")
	_assert("criar_style_card_hxh" in gps, "GPS HxH card")
	var jj := _read("res://ui/Journal/JournalUI.gd")
	_assert("criar_style_painel_hxh" in jj, "JournalUI HxH panel")
	var qj := _read("res://ui/Journal/QuestJournalUI.gd")
	_assert("criar_style_painel_hxh" in qj, "QuestJournal HxH panel")
	var he := _read("res://ui/Hatsu/HatsuEquipUI.gd")
	_assert("criar_style_painel_hxh" in he, "HatsuEquip HxH panel")
