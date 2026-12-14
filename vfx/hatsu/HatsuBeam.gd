class_name HatsuBeam
extends Node2D

## Feixe/projétil de energia: shader ondulado + Line2D + rastro de partículas.

@onready var _beam: Sprite2D = $Beam
@onready var _trail: Line2D = $Trail
@onready var _sparks: GPUParticles2D = $Sparks

var _mat: ShaderMaterial
var _duration: float = 0.45
var _elapsed: float = 0.0
var _length_scale: float = 0.55
var _thick_scale: float = 0.45
var _dir: Vector2 = Vector2.RIGHT
var _playing: bool = false
var _trail_pts: PackedVector2Array = PackedVector2Array()
var _tex_w: float = 256.0


func _ready() -> void:
	_ensure_material()
	if _beam and _beam.texture:
		_tex_w = float(_beam.texture.get_width())
	if not _playing:
		set_process(false)


func _ensure_material() -> void:
	if _beam == null:
		return
	if _beam.material is ShaderMaterial:
		_mat = _beam.material as ShaderMaterial
	else:
		var sh: Shader = load("res://vfx/hatsu/shaders/hatsu_beam.gdshader") as Shader
		_mat = ShaderMaterial.new()
		_mat.shader = sh
		_beam.material = _mat


func apply_config(config: HatsuVfxConfig, target_dir: Vector2 = Vector2.RIGHT) -> void:
	_ensure_material()
	var power: float = clampf(config.power_scale, 1.0, 2.5)
	_dir = target_dir.normalized() if target_dir.length_squared() > 0.0001 else Vector2.RIGHT
	rotation = _dir.angle()
	_duration = 0.35 + 0.2 * power
	_length_scale = 0.42 * power
	_thick_scale = 0.35 * power
	if _mat:
		_mat.set_shader_parameter("primary_color", config.primary_color)
		_mat.set_shader_parameter("secondary_color", config.secondary_color)
		_mat.set_shader_parameter("intensity", 0.95 + 0.35 * power)
		_mat.set_shader_parameter("wave_amp", 0.08 + 0.04 * power)
		_mat.set_shader_parameter("life", 1.0)
	if _beam:
		_beam.scale = Vector2(_length_scale, _thick_scale)
		_beam.centered = false
		_beam.offset = Vector2(0.0, -32.0)
	if _trail:
		_trail.clear_points()
		_trail.default_color = config.secondary_color
		_trail.width = 3.0 + 2.0 * power
		_trail_pts = PackedVector2Array()
	if _sparks:
		_sparks.amount = int(22 * power)
		_sparks.lifetime = 0.28 + 0.08 * power
		_sparks.position = Vector2(24.0 * power, 0.0)
		var pm: ParticleProcessMaterial = _sparks.process_material as ParticleProcessMaterial
		if pm:
			pm.color = config.primary_color
			pm.direction = Vector3(-1.0, 0.0, 0.0)
			pm.spread = 18.0
			pm.initial_velocity_min = 20.0 * power
			pm.initial_velocity_max = 70.0 * power
			pm.scale_min = 0.5 * power
			pm.scale_max = 1.2 * power


func play() -> void:
	_playing = true
	_elapsed = 0.0
	set_process(true)
	if _sparks:
		_sparks.restart()
		_sparks.emitting = true
	visible = true


func _process(delta: float) -> void:
	if not _playing:
		return
	_elapsed += delta
	var t: float = clampf(_elapsed / maxf(_duration, 0.01), 0.0, 1.0)
	var beam_len_px: float = _tex_w * _length_scale
	var travel: float = lerpf(0.0, beam_len_px * 0.75, t)
	if _beam:
		_beam.position = Vector2(travel * 0.12, 0.0)
		_beam.scale = Vector2(_length_scale * (1.0 - t * 0.25), _thick_scale * (1.0 - t * 0.15))
	if _mat:
		_mat.set_shader_parameter("life", 1.0 - t * 0.85)
	_push_trail(Vector2(travel, 0.0))
	if _sparks:
		_sparks.position = Vector2(travel + 10.0, 0.0)
	modulate.a = 1.0 - t * t
	if t >= 1.0:
		_finish()


func _push_trail(local_pt: Vector2) -> void:
	if _trail == null:
		return
	_trail_pts.append(local_pt)
	while _trail_pts.size() > 14:
		_trail_pts.remove_at(0)
	_trail.clear_points()
	for p in _trail_pts:
		_trail.add_point(p)


func _finish() -> void:
	_playing = false
	set_process(false)
	if _sparks:
		_sparks.emitting = false
	queue_free()
