class_name HatsuZone
extends Node2D

## Área circular no chão com anéis pulsantes (manipulação / especialização).

@onready var _fx: Sprite2D = $Fx
@onready var _ring: Line2D = $PulseRing
@onready var _mist: GPUParticles2D = $Mist

var _mat: ShaderMaterial
var _duration: float = 1.4
var _elapsed: float = 0.0
var _base_scale: float = 0.85
var _playing: bool = false
var _ring_radius: float = 48.0


func _ready() -> void:
	_ensure_material()
	if not _playing:
		set_process(false)


func _ensure_material() -> void:
	if _fx == null:
		return
	if _fx.material is ShaderMaterial:
		_mat = _fx.material as ShaderMaterial
	else:
		var sh: Shader = load("res://vfx/hatsu/shaders/hatsu_zone.gdshader") as Shader
		_mat = ShaderMaterial.new()
		_mat.shader = sh
		_fx.material = _mat


func apply_config(config: HatsuVfxConfig) -> void:
	_ensure_material()
	var power: float = clampf(config.power_scale, 1.0, 2.5)
	_duration = 1.0 + 0.55 * power
	_base_scale = 0.65 * power
	_ring_radius = 42.0 * power
	if _mat:
		_mat.set_shader_parameter("primary_color", config.primary_color)
		_mat.set_shader_parameter("secondary_color", config.secondary_color)
		_mat.set_shader_parameter("pulse_speed", 2.4 + power)
		_mat.set_shader_parameter("ring_count", 2.0 + floor(power))
		_mat.set_shader_parameter("life", 1.0)
		_mat.set_shader_parameter("fill_alpha", 0.14 + 0.04 * power)
	if _fx:
		_fx.scale = Vector2(_base_scale, _base_scale)
	if _ring:
		_ring.default_color = config.secondary_color
		_ring.width = 2.0 + power
		_rebuild_ring(1.0)
	if _mist:
		_mist.amount = int(16 * power)
		_mist.lifetime = 0.8 + 0.2 * power
		var pm: ParticleProcessMaterial = _mist.process_material as ParticleProcessMaterial
		if pm:
			pm.color = Color(config.primary_color.r, config.primary_color.g, config.primary_color.b, 0.55)
			pm.emission_sphere_radius = 28.0 * power
			pm.scale_min = 0.8 * power
			pm.scale_max = 1.6 * power


func play() -> void:
	_playing = true
	_elapsed = 0.0
	set_process(true)
	if _mist:
		_mist.restart()
		_mist.emitting = true
	visible = true


func _process(delta: float) -> void:
	if not _playing:
		return
	_elapsed += delta
	var t: float = clampf(_elapsed / maxf(_duration, 0.01), 0.0, 1.0)
	var pulse: float = 0.85 + 0.15 * sin(_elapsed * 6.0)
	if _mat:
		_mat.set_shader_parameter("life", 1.0 - t * 0.75)
	_rebuild_ring(pulse)
	modulate.a = 1.0 if t < 0.7 else lerpf(1.0, 0.0, (t - 0.7) / 0.3)
	if t >= 1.0:
		_finish()


func _rebuild_ring(scale_mul: float) -> void:
	if _ring == null:
		return
	_ring.clear_points()
	var r: float = _ring_radius * scale_mul
	var steps: int = 28
	for i in range(steps + 1):
		var a: float = TAU * float(i) / float(steps)
		_ring.add_point(Vector2(cos(a), sin(a)) * r)


func _finish() -> void:
	_playing = false
	set_process(false)
	if _mist:
		_mist.emitting = false
	queue_free()
