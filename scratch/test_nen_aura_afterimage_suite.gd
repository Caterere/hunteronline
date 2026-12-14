extends Node

# ============================================================
# Nen aura shader + AfterimageTrail + normalize_sprite_sheet smoke
# ============================================================

const AfterimageTrailScript = preload("res://entities/effects/AfterimageTrail.gd")
const NenAuraApplierScript = preload("res://entities/effects/NenAuraMaterialApplier.gd")

var total := 0
var passed := 0


func _ok(cond: bool, msg: String) -> void:
	total += 1
	if cond:
		passed += 1
		print("  OK  ", msg)
	else:
		push_error("FAIL " + msg)
		print("  FAIL ", msg)


func _ready() -> void:
	print("=== NEN AURA / AFTERIMAGE / SPRITESHEET TOOL SUITE ===")
	_test_shader_loads()
	_test_applier_presets()
	await _test_afterimage_spawns()
	_test_python_tool_exists()
	print("=== RESULT %d/%d ===" % [passed, total])
	get_tree().quit(0 if passed == total else 1)


func _test_shader_loads() -> void:
	print("-- shader --")
	var sh: Shader = load("res://assets/shaders/nen_aura_outline.gdshader") as Shader
	_ok(sh != null, "nen_aura_outline.gdshader carrega")
	var src := FileAccess.get_file_as_string("res://assets/shaders/nen_aura_outline.gdshader")
	_ok(src.find("uniform vec4 aura_color") >= 0, "uniform aura_color")
	_ok(src.find("uniform float glow_intensity") >= 0, "uniform glow_intensity")
	_ok(src.find("uniform float aura_thickness") >= 0, "uniform aura_thickness")
	_ok(src.find("uniform float wave_speed") >= 0, "uniform wave_speed")
	_ok(src.find("is_solid") >= 0 and src.find("base.a >= 0.15") >= 0, "preserva pixels internos")
	_ok(src.find("return;") < 0, "fragment sem return (compat Godot)")


func _test_applier_presets() -> void:
	print("-- applier --")
	var spr := Sprite2D.new()
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	img.set_pixel(8, 8, Color(1, 1, 1, 1))
	spr.texture = ImageTexture.create_from_image(img)
	add_child(spr)

	var applier = NenAuraApplierScript.new()
	spr.add_child(applier)
	applier.set_preset(NenAuraApplierScript.Preset.TEN)
	applier.apply()
	_ok(spr.material is ShaderMaterial, "material ShaderMaterial aplicado (Ten)")
	var mat := spr.material as ShaderMaterial
	_ok(mat != null, "shader material válido")
	var c: Variant = mat.get_shader_parameter("aura_color")
	_ok(c is Color and (c as Color).r > 0.8 and (c as Color).g > 0.7, "preset Ten dourado")

	applier.set_preset(NenAuraApplierScript.Preset.KANMURU)
	var kan: Variant = mat.get_shader_parameter("aura_color")
	_ok(kan is Color and (kan as Color).b > 0.8, "preset Kanmuru azul")
	applier.set_preset(NenAuraApplierScript.Preset.HOSTILE)
	var host: Variant = mat.get_shader_parameter("aura_color")
	_ok(host is Color and (host as Color).r > 0.4 and (host as Color).b > 0.5 and (host as Color).g < 0.3, "preset hostil roxo")
	applier.clear()
	_ok(spr.material != mat, "clear restaura material anterior")


func _test_afterimage_spawns() -> void:
	print("-- afterimage --")
	var host := Node2D.new()
	add_child(host)
	var anim := AnimatedSprite2D.new()
	var frames := SpriteFrames.new()
	frames.add_animation(&"idle")
	var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 0, 0, 1))
	var tex := ImageTexture.create_from_image(img)
	frames.add_frame(&"idle", tex)
	anim.sprite_frames = frames
	anim.animation = &"idle"
	anim.frame = 0
	anim.flip_h = true
	anim.scale = Vector2(2, 2)
	host.add_child(anim)

	var trail = AfterimageTrailScript.new()
	host.add_child(trail)
	trail.setup(anim)
	var before := host.get_parent().get_child_count()
	trail.spawn_once()
	await get_tree().process_frame
	var ghosts: Array = []
	for c in host.get_parent().get_children():
		if c is Sprite2D and c != anim and str(c.name).begins_with("") :
			if c.modulate.a > 0.0 and c.texture != null:
				ghosts.append(c)
	# Ghost is parented to host.parent (this suite root's child host → parent is suite)
	var found := false
	var ghost_ref: Sprite2D = null
	for c in get_children():
		if c is Sprite2D and c.texture != null and c.flip_h == true:
			found = true
			ghost_ref = c
			break
	_ok(found, "afterimage spawna Sprite2D fantasma")
	if ghost_ref != null:
		_ok(ghost_ref.flip_h == anim.flip_h, "copia flip_h")
		_ok(is_equal_approx(ghost_ref.scale.x, anim.global_scale.x), "copia escala")
		_ok(ghost_ref.modulate.b > 0.5, "tint ciano/azulado")
	else:
		_ok(false, "copia flip_h")
		_ok(false, "copia escala")
		_ok(false, "tint ciano/azulado")

	trail.set_emitting(true)
	await get_tree().create_timer(0.12).timeout
	trail.set_emitting(false)
	_ok(true, "emitting toggle sem crash")
	# Espera fade começar
	await get_tree().create_timer(0.05).timeout


func _test_python_tool_exists() -> void:
	print("-- python tool --")
	_ok(FileAccess.file_exists("res://scripts/tools/normalize_sprite_sheet.py"), "normalize_sprite_sheet.py existe")
	var py := FileAccess.get_file_as_string("res://scripts/tools/normalize_sprite_sheet.py")
	_ok(py.find("remove_background") >= 0, "remove_background")
	_ok(py.find("place_centered_feet") >= 0, "place_centered_feet")
	_ok(py.find("normalize_sheet") >= 0, "normalize_sheet")
