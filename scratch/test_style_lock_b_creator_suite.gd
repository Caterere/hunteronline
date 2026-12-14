extends SceneTree

# Style Lock B modular + Character Creator suite (headless, no PixelLab)

const CharacterAppearance = preload("res://entities/character_creator/CharacterAppearance.gd")
const CharacterAssetDatabase = preload("res://entities/character_creator/CharacterAssetDatabase.gd")
const CharacterRenderer = preload("res://entities/character_creator/CharacterRenderer.gd")
const CharacterSelectionUI = preload("res://ui/CharacterSelection/CharacterSelectionUI.gd")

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


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("=== STYLE LOCK B MODULAR + CREATOR SUITE ===")
	_test_appearance_roundtrip()
	_test_modular_pack_exists()
	_test_renderer_modular_layers()
	_test_selection_ui_builds()
	_test_player_lock_b_anim_sheet()
	_test_hxh_cast_lock_b()
	_test_validator_lock_flags()
	print("=== RESULT %d/%d ===" % [passed, total])
	quit(0 if passed == total else 1)


func _test_appearance_roundtrip() -> void:
	print("-- appearance --")
	var app: CharacterAppearance = CharacterAssetDatabase.obter_preset("CUSTOM")
	assert_true(app.character_id == "custom_hunter", "CUSTOM id is custom_hunter")
	assert_true(app.hair_id == "hair_custom_01", "CUSTOM default hair")
	var d := app.to_dict()
	assert_true(d.has("hair_id"), "dict has hair_id")
	assert_true(d.has("eyes_id"), "dict has eyes_id")
	var back: CharacterAppearance = CharacterAppearance.from_dict(d)
	assert_true(back.hair_id == "hair_custom_01", "hair restored")
	assert_true(back.shirt_id == app.shirt_id, "shirt restored")
	var rnd: CharacterAppearance = CharacterAssetDatabase.gerar_aleatorio()
	assert_true(rnd != null and str(rnd.character_id) == "custom_hunter", "randomizer stays custom_hunter")


func _test_modular_pack_exists() -> void:
	print("-- modular pack --")
	assert_true(ResourceLoader.exists("res://assets/sprites/characters/parts/body_body_male_01.png"), "body part")
	assert_true(ResourceLoader.exists("res://assets/sprites/characters/parts/hair_hair_custom_01.png"), "hair custom")
	assert_true(ResourceLoader.exists("res://assets/sprites/characters/parts/eyes_eyes_wide.png"), "eyes wide")
	assert_true(ResourceLoader.exists("res://assets/sprites/characters/parts/shirt_shirt_dark_01.png"), "shirt dark")
	assert_true(ResourceLoader.exists("res://assets/sprites/characters/parts/pants_pants_combat_01.png"), "pants combat")
	assert_true(ResourceLoader.exists("res://assets/sprites/characters/lock_b/procedural/custom_hunter_sheet.png"), "custom hunter sheet")
	assert_true(ResourceLoader.exists("res://assets/sprites/characters/lock_b/procedural/gon_sheet.png"), "gon NPC sheet")


func _test_renderer_modular_layers() -> void:
	print("-- renderer modular --")
	var root := Node2D.new()
	get_root().add_child(root)
	var rend: CharacterRenderer = CharacterRenderer.new()
	root.add_child(rend)
	if rend.body_sprite == null:
		rend._construir_camadas_renderizacao()
	var app: CharacterAppearance = CharacterAssetDatabase.obter_preset("CUSTOM")
	rend.set_appearance(app)
	assert_true(rend.body_sprite != null, "body_sprite created")
	assert_true(rend.body_sprite.visible, "body_sprite visible")
	assert_true(rend._usar_pack_modular(), "modular pack active")
	assert_true(rend.layers.has("Eyes") and rend.layers["Eyes"].visible, "eyes layer visible")
	assert_true(rend.layers.has("HairFront") and rend.layers["HairFront"].visible, "hair layer visible")
	assert_true(rend.layers.has("Shirt") and rend.layers["Shirt"].visible, "shirt layer visible")
	# Modular path tints via modulate (no base shader material)
	assert_true(rend.body_sprite.material == null, "modular disables base shader")
	rend.play_animation("walk")
	rend.set_direction(1)
	assert_true(rend.current_animation == "walk", "walk animation set")
	assert_true(str(rend.obter_resumo_visual()).find("hair_") >= 0, "resumo visual")
	root.queue_free()


func _test_selection_ui_builds() -> void:
	print("-- selection ui --")
	assert_true(CharacterSelectionUI != null, "CharacterSelectionUI script loads")
	var src := FileAccess.get_file_as_string("res://ui/CharacterSelection/CharacterSelectionUI.gd")
	assert_true(src.find("preview_renderer") >= 0, "preview_renderer wired")
	assert_true(src.find("Style Lock B") >= 0 or src.find("LOCK B") >= 0, "Style Lock B mention in UI")
	assert_true(src.find("Xenoverse") >= 0 or src.find("XENOVERSE") >= 0, "Xenoverse creator layout")
	assert_true(src.find("_selecionar_categoria_criacao") >= 0, "category rail")
	assert_true(src.find("options_list") >= 0, "options list like Xenoverse")
	assert_true(src.find("_rebuild_options_list") >= 0, "rebuild options list")
	assert_true(src.find("character_appearance") >= 0, "persists character_appearance")
	assert_true(src.find("picker_olhos") >= 0, "eye color picker")
	assert_true(src.find("picker_calca") >= 0, "pants color picker")
	assert_true(src.find("obter_preset(\"CUSTOM\")") >= 0, "CUSTOM default draft")
	assert_true(src.find("GON") < 0 and src.find("KILLUA") < 0 and src.find("HISOKA") < 0, "no HxH preset buttons in creator")
	assert_true(src.find("_randomizar_aparencia_custom") >= 0, "randomize custom appearance")
	assert_true(src.find("_preview_set_anim") >= 0, "idle/walk/attack preview controls")


func _test_player_lock_b_anim_sheet() -> void:
	print("-- player Lock B anim sheet --")
	var path := "res://assets/sprites/characters/player_lock_b.png"
	assert_true(ResourceLoader.exists(path), "player_lock_b exists")
	var tex := load(path) as Texture2D
	assert_true(tex != null, "player_lock_b loads")
	if tex != null:
		assert_true(tex.get_width() == 384 and tex.get_height() == 640, "player_lock_b is 6x10 @64 (384x640)")


func _test_hxh_cast_lock_b() -> void:
	print("-- HxH cast Lock B sizes --")
	var cast := [
		"res://assets/sprites/characters/npc_gon_8dir.png",
		"res://assets/sprites/characters/npc_killua_8dir.png",
		"res://assets/sprites/characters/npc_kurapika_8dir.png",
		"res://assets/sprites/characters/npc_leorio_8dir.png",
		"res://assets/sprites/characters/npc_hisoka_8dir.png",
		"res://assets/sprites/characters/npc_tonpa_8dir.png",
		"res://assets/sprites/characters/enemy_candidato_exame_8dir.png",
		"res://assets/sprites/characters/enemy_lutador_arena_8dir.png",
		"res://assets/sprites/characters/enemy_boss_meruem_8dir.png",
	]
	for path in cast:
		assert_true(ResourceLoader.exists(path), "exists %s" % path.get_file())
		if not ResourceLoader.exists(path):
			continue
		var tex := load(path) as Texture2D
		assert_true(tex != null, "loads %s" % path.get_file())
		if tex == null:
			continue
		assert_true(tex.get_width() == 512 and tex.get_height() == 64, "Lock B 8dir 512x64 %s" % path.get_file())


func _test_validator_lock_flags() -> void:
	print("-- validator source --")
	var src := FileAccess.get_file_as_string("res://tools/validate_sprite_style.gd")
	assert_true(src.find("EXPECTED_FRAME_W := 64") >= 0, "Lock B frame 64 default")
	assert_true(src.find("--legacy-lock-a") >= 0, "legacy Lock A flag present")
	assert_true(src.find("TARGET_FEET_Y := 56") >= 0, "Lock B feet Y=56")
