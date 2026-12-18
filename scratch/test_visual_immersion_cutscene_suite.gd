extends Node

# ============================================================
# Visual immersion — cutscenes / dialogue / letterbox
# godot --headless --path . res://scratch/test_visual_immersion_cutscene_suite.tscn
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
	print("\n========== TEST VISUAL IMMERSION CUTSCENE ==========")
	await get_tree().process_frame

	_test_cinematic_api()
	_test_runner_wiring()
	_test_dialogue_portraits()
	_test_story_beats()
	_test_menu_hxh_pass()
	await _test_runtime_letterbox_and_portrait()

	print("========== RESULTADO: %d ok / %d fail ==========" % [_passed, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func _test_cinematic_api() -> void:
	print("\n[1] CinematicManager APIs")
	_assert(CinematicManager != null, "CinematicManager autoload")
	_assert(CinematicManager.has_method("set_story_letterbox"), "set_story_letterbox")
	_assert(CinematicManager.has_method("set_story_vignette"), "set_story_vignette")
	_assert(CinematicManager.has_method("fade_tela"), "fade_tela")
	_assert(CinematicManager.has_method("apresentar_personagem_manga"), "apresentar_personagem_manga alias")
	_assert(CinematicManager.has_method("tocar_entrada_personagem"), "tocar_entrada_personagem")


func _test_runner_wiring() -> void:
	print("\n[2] CutsceneSequenceRunner wiring")
	var src := _read("res://scripts/cutscenes/CutsceneSequenceRunner.gd")
	_assert("set_story_letterbox" in src, "runner chama letterbox")
	_assert("set_story_vignette" in src, "runner chama vignette")
	_assert("apresentar_personagem_manga" in src, "manga_card usa alias")
	_assert("fade_tela" in src or "fade_from_black" in src, "fade steps")
	_assert("tocar_bark_mentor" in src, "bark na 1ª fala")
	_assert("await CinematicManager.apresentar_personagem_manga" in src or "await CinematicManager.tocar_entrada_personagem" in src, "manga await presente")


func _test_dialogue_portraits() -> void:
	print("\n[3] Dialogue portraits / nameplates")
	var vis := _read("res://ui/dialogue/VisualDialogueUI.gd")
	var box := _read("res://ui/dialogue/DialogueBox.gd")
	var db := _read("res://resource/visual/CharacterVisualDatabase.gd")
	_assert("obter_retrato" in vis and "TitleLabel" in vis, "VisualDialogueUI retrato+título")
	_assert("obter_retrato" in box and "TitleLabel" in box, "DialogueBox retrato+título")
	_assert("resolver_id_falante" in db, "resolver_id_falante")
	_assert("obter_titulo_falante" in db, "obter_titulo_falante")
	var id_wing := CharacterVisualDatabase.resolver_id_falante("Mestre Wing")
	_assert(id_wing == "wing", "Mestre Wing → wing")
	var tit := CharacterVisualDatabase.obter_titulo_falante("Biscuit Krueger")
	_assert(not tit.is_empty(), "título Biscuit")
	var tex := CharacterVisualDatabase.obter_retrato("wing")
	_assert(tex != null, "retrato wing gerado")


func _test_story_beats() -> void:
	print("\n[4] Story beats íntimos")
	var scm := _read("res://scripts/cutscenes/StoryCutsceneManager.gd")
	_assert("manga_card" in scm and "\"character\": \"wing\"" in scm, "Wing usa manga_card")
	_assert("\"character\": \"biscuit\"" in scm, "Biscuit usa manga_card")
	_assert("fade_from_black" in scm, "fade em beats íntimos")


func _test_menu_hxh_pass() -> void:
	print("\n[4b] Menus HxH follow-up")
	var hm := _read("res://ui/HunterMenu/HunterMenuUI.gd")
	var pause := _read("res://ui/PauseMenu/PauseMenuUI.gd")
	var shop := _read("res://ui/Shop/ShopUI.gd")
	var uim := _read("res://autoload/UIManager.gd")
	_assert("_animar_fechamento" in hm, "HunterMenu close tween")
	_assert("criar_style_card_hxh" in hm and "criar_style_card_interno" not in hm, "HunterMenu cards HxH")
	_assert("fechar_animado" in uim, "UIManager fecha com animação")
	_assert("criar_style_painel_hxh" in pause and "criar_style_botao_hxh" in pause, "Pause HxH")
	_assert("obter_hunter_theme" in shop and "criar_style_painel_hxh" in shop, "Shop HxH")


func _test_runtime_letterbox_and_portrait() -> void:
	print("\n[5] Runtime letterbox + dialogue UI")
	CinematicManager.set_story_letterbox(true, false)
	_assert(CinematicManager.story_letterbox_ativo, "letterbox ativo")
	_assert(CinematicManager.visible, "CinematicManager visível com letterbox")
	CinematicManager.set_story_letterbox(false, false)
	_assert(not CinematicManager.story_letterbox_ativo, "letterbox off")

	var ui_scn = load("res://ui/dialogue/VisualDialogueUI.tscn")
	_assert(ui_scn != null, "VisualDialogueUI.tscn carrega")
	var ui = ui_scn.instantiate()
	add_child(ui)
	await get_tree().process_frame
	ui.exibir_sequencia_falas([{"falante": "Mestre Wing", "texto": "Teste de retrato."}])
	await get_tree().process_frame
	_assert(ui.visible, "diálogo aberto")
	_assert(ui.portrait_rect != null and ui.portrait_rect.visible, "retrato visível")
	_assert(ui.lbl_titulo != null and ui.lbl_titulo.visible, "título nameplate")
	ui._fechar_dialogo()
	ui.queue_free()
