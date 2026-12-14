extends Node2D

## Suite: VFX modular de Hatsu (config + 3 cenas + spawner).

var total: int = 0
var passed: int = 0
var failed: int = 0


func _ready() -> void:
	print("\n=== HATSU MODULAR VFX ===")
	_test_config()
	_test_scenes_load()
	await _test_spawner()
	print("----------------------------------------------------------------")
	print("Resultado: %d/%d | falhas %d" % [passed, total, failed])
	await get_tree().create_timer(0.15).timeout
	get_tree().quit(0 if failed == 0 else 1)


func _ok(cond: bool, label: String) -> void:
	total += 1
	if cond:
		passed += 1
		print("  ✅ %s" % label)
	else:
		failed += 1
		print("  ❌ %s" % label)


func _test_config() -> void:
	print("\n[1] HatsuVfxConfig")
	var cfg := HatsuVfxConfig.make(
		HatsuVfxConfig.ShapeType.BURST,
		Color(1.0, 0.4, 0.2),
		Color(1.0, 0.9, 0.5),
		1.8
	)
	_ok(cfg != null, "make() retorna resource")
	_ok(cfg.shape_type == HatsuVfxConfig.ShapeType.BURST, "shape BURST")
	_ok(is_equal_approx(cfg.power_scale, 1.8), "power_scale 1.8")
	var p := HatsuVfxConfig.power_from_mastery_and_vows(100.0, 1.0)
	_ok(p >= 1.0 and p <= 2.5, "power_from_mastery_and_vows no range 1..2.5 (%.2f)" % p)
	_ok(HatsuVfxConfig.ShapeType.BEAM == 0, "enum BEAM=0")
	_ok(HatsuVfxConfig.ShapeType.CONSTRUCT == 4, "enum CONSTRUCT=4")


func _test_scenes_load() -> void:
	print("\n[2] Cenas / shaders")
	_ok(ResourceLoader.exists("res://vfx/hatsu/HatsuBurst.tscn"), "HatsuBurst.tscn")
	_ok(ResourceLoader.exists("res://vfx/hatsu/HatsuBeam.tscn"), "HatsuBeam.tscn")
	_ok(ResourceLoader.exists("res://vfx/hatsu/HatsuZone.tscn"), "HatsuZone.tscn")
	_ok(ResourceLoader.exists("res://vfx/hatsu/shaders/hatsu_burst.gdshader"), "burst shader")
	_ok(ResourceLoader.exists("res://vfx/hatsu/shaders/hatsu_beam.gdshader"), "beam shader")
	_ok(ResourceLoader.exists("res://vfx/hatsu/shaders/hatsu_zone.gdshader"), "zone shader")
	var burst: Node = load("res://vfx/hatsu/HatsuBurst.tscn").instantiate()
	add_child(burst)
	_ok(burst is HatsuBurst, "instância HatsuBurst")
	_ok(burst.has_node("Fx") and burst.has_node("Sparks"), "Burst: Fx + Sparks")
	_ok(burst.get_node("Sparks") is GPUParticles2D, "Burst usa GPUParticles2D")
	burst.queue_free()
	var beam: Node = load("res://vfx/hatsu/HatsuBeam.tscn").instantiate()
	add_child(beam)
	_ok(beam is HatsuBeam, "instância HatsuBeam")
	_ok(beam.has_node("Trail") and beam.get_node("Trail") is Line2D, "Beam: Line2D Trail")
	_ok(beam.get_node("Sparks") is GPUParticles2D, "Beam usa GPUParticles2D")
	beam.queue_free()
	var zone: Node = load("res://vfx/hatsu/HatsuZone.tscn").instantiate()
	add_child(zone)
	_ok(zone is HatsuZone, "instância HatsuZone")
	_ok(zone.has_node("PulseRing") and zone.get_node("PulseRing") is Line2D, "Zone: Line2D PulseRing")
	zone.queue_free()


func _test_spawner() -> void:
	print("\n[3] HatsuVfxSpawner.spawn_hatsu")
	var spawner := HatsuVfxSpawner.new()
	add_child(spawner)
	await get_tree().process_frame

	var burst_cfg := HatsuVfxConfig.make(
		HatsuVfxConfig.ShapeType.BURST, Color(0.3, 0.9, 1.0), Color(1, 1, 1), 1.2
	)
	var b: Node2D = spawner.spawn_hatsu(burst_cfg, Vector2(120, 100), Vector2.RIGHT)
	_ok(b != null and is_instance_valid(b), "spawn BURST")
	_ok(b is HatsuBurst, "tipo BURST")

	var beam_cfg := HatsuVfxConfig.make(
		HatsuVfxConfig.ShapeType.BEAM, Color(1.0, 0.5, 0.2), Color(1, 0.9, 0.4), 2.0
	)
	var beam: Node2D = spawner.spawn_hatsu(beam_cfg, Vector2(200, 100), Vector2(1, -0.3))
	_ok(beam != null and beam is HatsuBeam, "spawn BEAM power 2.0")

	var zone_cfg := HatsuVfxConfig.make(
		HatsuVfxConfig.ShapeType.ZONE, Color(0.6, 0.3, 1.0), Color(0.9, 0.7, 1.0), 1.5
	)
	var zone: Node2D = spawner.spawn_hatsu(zone_cfg, Vector2(280, 100), Vector2.ZERO)
	_ok(zone != null and zone is HatsuZone, "spawn ZONE")

	var aura_cfg := HatsuVfxConfig.make(
		HatsuVfxConfig.ShapeType.AURA, Color(0.9, 0.85, 0.3), Color(1, 1, 0.7), 1.1
	)
	var aura: Node2D = spawner.spawn_hatsu(aura_cfg, Vector2(360, 100), Vector2.UP)
	_ok(aura != null and aura is HatsuZone, "AURA fallback → Zone")

	# Static helper
	var c2 := HatsuVfxConfig.make(HatsuVfxConfig.ShapeType.BURST, Color.CYAN, Color.WHITE, 1.0)
	var fx2: Node2D = HatsuVfxSpawner.spawn(self, c2, Vector2(400, 140), Vector2.LEFT)
	_ok(fx2 != null, "static spawn()")

	await get_tree().create_timer(0.7).timeout
	_ok(true, "efeitos rodaram sem crash (~0.7s)")
