class_name HatsuBurst
extends Node2D

## Onda de choque circular procedural (shader + partículas) com fade-out.

@onready var _fx: Sprite2D = $Fx
@onready var _sparks: GPUParticles2D = $Sparks

var _mat: ShaderMaterial
var _duration: float = 0.55
var _elapsed: float = 0.0
var _base_scale: float = 0.75
var _playing: bool = false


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
		var sh: Shader = load("res://vfx/hatsu/shaders/hatsu_burst.gdshader") as Shader
		_mat = ShaderMaterial.new()
		_mat.shader = sh
		_fx.material = _mat


func apply_config(config: HatsuVfxConfig) -> void:
	_ensure_material()
	var power: float = clampf(config.power_scale, 1.0, 2.5)
	_duration = 0.45 + 0.18 * power
	_base_scale = 0.55 * power
	if _mat:
		_mat.set_shader_parameter("primary_color", config.primary_color)
		_mat.set_shader_parameter("secondary_color", config.secondary_color)
		_mat.set_shader_parameter("progress", 0.0)
		_mat.set_shader_parameter("ring_width", 0.09 / power)
	if _fx:
		_fx.scale = Vector2(_base_scale, _base_scale)
	if _sparks:
		_sparks.amount = int(18 * power)
		_sparks.lifetime = 0.35 + 0.1 * power
		var pm: ParticleProcessMaterial = _sparks.process_material as ParticleProcessMaterial
		if pm:
			pm.color = config.secondary_color
			pm.scale_min = 0.6 * power
			pm.scale_max = 1.4 * power
			pm.initial_velocity_min = 40.0 * power
			pm.initial_velocity_max = 110.0 * power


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
	if _mat:
		_mat.set_shader_parameter("progress", t)
	var grow: float = lerpf(0.7, 1.35, t)
	if _fx:
		var s: float = _base_scale * grow
		_fx.scale = Vector2(s, s)
	modulate.a = 1.0 - t * t
	if t >= 1.0:
		_finish()


func _finish() -> void:
	_playing = false
	set_process(false)
	if _sparks:
		_sparks.emitting = false
	queue_free()
