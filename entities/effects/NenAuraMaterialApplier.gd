class_name NenAuraMaterialApplier
extends Node

# ============================================================
# Aplica `nen_aura_outline.gdshader` em Sprite2D / AnimatedSprite2D.
# Presets HxH: Ten (dourado), Kanmuru (azul elétrico), hostil (roxo).
# ============================================================

const SHADER_PATH := "res://assets/shaders/nen_aura_outline.gdshader"

enum Preset { CUSTOM, TEN, KANMURU, HOSTILE, REN, KO }

@export var target_path: NodePath
@export var preset: Preset = Preset.TEN
@export var aura_color: Color = Color(1.0, 0.85, 0.25, 1.0)
@export_range(0.0, 4.0) var glow_intensity: float = 1.35
@export_range(0.5, 8.0) var aura_thickness: float = 2.25
@export_range(0.0, 12.0) var wave_speed: float = 3.5
@export var enabled: bool = true

var _material: ShaderMaterial = null
var _target: CanvasItem = null
var _previous_material: Material = null


func _ready() -> void:
	_resolve_target()
	if enabled:
		apply()


func _resolve_target() -> void:
	if target_path != NodePath(""):
		_target = get_node_or_null(target_path) as CanvasItem
	if _target != null:
		return
	var p := get_parent()
	if p == null:
		return
	_target = p.get_node_or_null("AnimatedSprite2D") as CanvasItem
	if _target == null:
		_target = p.get_node_or_null("Sprite2D") as CanvasItem
	if _target == null and p is CanvasItem:
		_target = p as CanvasItem


func apply() -> void:
	_resolve_target()
	if _target == null:
		push_warning("[NenAuraMaterialApplier] Nenhum Sprite2D/AnimatedSprite2D encontrado.")
		return
	if _material == null:
		var sh: Shader = load(SHADER_PATH) as Shader
		if sh == null:
			push_error("[NenAuraMaterialApplier] Shader não encontrado: %s" % SHADER_PATH)
			return
		_material = ShaderMaterial.new()
		_material.shader = sh
		_previous_material = _target.material
	_sync_uniforms()
	_target.material = _material


func clear() -> void:
	if _target != null:
		_target.material = _previous_material
	enabled = false


func set_preset(p: Preset) -> void:
	preset = p
	match p:
		Preset.TEN:
			aura_color = Color(1.0, 0.85, 0.25, 1.0) # dourado
			glow_intensity = 1.25
		Preset.KANMURU:
			aura_color = Color(0.35, 0.85, 1.0, 1.0) # azul elétrico
			glow_intensity = 1.6
			wave_speed = 5.5
		Preset.HOSTILE:
			aura_color = Color(0.55, 0.12, 0.75, 1.0) # roxo escuro
			glow_intensity = 1.45
		Preset.REN:
			aura_color = Color(0.25, 0.95, 0.75, 1.0)
			glow_intensity = 1.5
		Preset.KO:
			aura_color = Color(1.0, 0.45, 0.12, 1.0)
			glow_intensity = 1.8
			aura_thickness = 2.8
		_:
			pass
	if _material != null:
		_sync_uniforms()


func _sync_uniforms() -> void:
	if _material == null:
		return
	_material.set_shader_parameter("aura_color", aura_color)
	_material.set_shader_parameter("glow_intensity", glow_intensity)
	_material.set_shader_parameter("aura_thickness", aura_thickness)
	_material.set_shader_parameter("wave_speed", wave_speed)
