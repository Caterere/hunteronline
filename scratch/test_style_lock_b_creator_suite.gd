extends SceneTree

# Style Lock B + Character Creator visual smoke suite (headless)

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
		print("  FAIL", msg)
		push_error(msg)


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("=== STYLE LOCK B + CREATOR SUITE ===")
	_test_appearance_roundtrip()
	_test_renderer_shader_path()
	_test_selection_ui_builds()
	_test_validator_lock_flags()
	print("=== RESULT %d/%d ===" % [passed, total])
	quit(0 if passed == total else 1)


func _test_appearance_roundtrip() -> void:
	print("-- appearance --")
	var app: CharacterAppearance = CharacterAssetDatabase.obter_preset("KILLUA")
	var d := app.to_dict()
	assert_true(d.has("hair_id"), "dict has hair_id")
	var back: CharacterAppearance = CharacterAppearance.from_dict(d)
	assert_true(back.hair_id == "hair_killua_01", "hair restored")
	assert_true(back.shirt_id == app.shirt_id, "shirt restored")


func _test_renderer_shader_path() -> void:
	print("-- renderer --")
	var root := Node2D.new()
	get_root().add_child(root)
	var rend: CharacterRenderer = CharacterRenderer.new()
	root.add_child(rend)
	# Force build if _ready deferred timing differs
	if rend.body_sprite == null:
		rend._construir_camadas_renderizacao()
	var app: CharacterAppearance = CharacterAssetDatabase.obter_preset("GON")
	rend.set_appearance(app)
	assert_true(rend.body_sprite != null, "body_sprite created")
	assert_true(rend.body_sprite.visible, "body_sprite visible")
	assert_true(rend.body_sprite.material is ShaderMaterial, "shader material applied")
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
	assert_true(src.find("Style Lock B") >= 0, "Style Lock B mention in UI")
	assert_true(src.find("character_appearance") >= 0, "persists character_appearance")


func _test_validator_lock_flags() -> void:
	print("-- validator source --")
	var src := FileAccess.get_file_as_string("res://tools/validate_sprite_style.gd")
	assert_true(src.find("EXPECTED_FRAME_W := 64") >= 0, "Lock B frame 64 default")
	assert_true(src.find("--legacy-lock-a") >= 0, "legacy Lock A flag present")
	assert_true(src.find("TARGET_FEET_Y := 56") >= 0, "Lock B feet Y=56")
