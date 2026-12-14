class_name AfterimageTrail
extends Node

# ============================================================
# HUNTER ONLINE — AFTERIMAGE TRAIL (dash / velocidade)
# ============================================================
# Componente reutilizável: spawna fantasmas do frame atual do
# Sprite2D / AnimatedSprite2D com tint ciano e fade via Tween.
#
# Uso típico:
#   var trail := AfterimageTrail.new()
#   add_child(trail)
#   trail.setup($AnimatedSprite2D)
#   trail.set_emitting(true)   # durante dash / Godspeed
# ============================================================

@export var target_path: NodePath
@export var tint: Color = Color(0.35, 0.92, 1.0, 0.62) ## azul ciano semi-transparente
@export var fade_seconds: float = 0.32
@export var spawn_interval: float = 0.045
@export var z_bias: int = -1
@export var parent_to_owner_parent: bool = true

var _sprite: Node2D = null
var _emitting: bool = false
var _accum: float = 0.0


func _ready() -> void:
	if target_path != NodePath("") and _sprite == null:
		_sprite = get_node_or_null(target_path) as Node2D


func setup(sprite: Node2D) -> void:
	_sprite = sprite


func set_emitting(active: bool) -> void:
	_emitting = active
	if not active:
		_accum = 0.0


func is_emitting() -> bool:
	return _emitting


func spawn_once(custom_tint: Variant = null) -> void:
	var c: Color = tint if custom_tint == null else (custom_tint as Color)
	_spawn_ghost(c)


func _process(delta: float) -> void:
	if not _emitting:
		return
	_accum += delta
	while _accum >= spawn_interval:
		_accum -= spawn_interval
		_spawn_ghost(tint)


func _resolve_sprite() -> Node2D:
	if _sprite != null and is_instance_valid(_sprite):
		return _sprite
	var owner_node := get_parent()
	if owner_node == null:
		return null
	var s: Node = owner_node.get_node_or_null("AnimatedSprite2D")
	if s == null:
		s = owner_node.get_node_or_null("Sprite2D")
	_sprite = s as Node2D
	return _sprite


func _spawn_ghost(ghost_tint: Color) -> void:
	var sprite := _resolve_sprite()
	if sprite == null:
		return

	var ghost := Sprite2D.new()
	ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ghost.modulate = ghost_tint
	ghost.centered = true

	if sprite is AnimatedSprite2D:
		var anim := sprite as AnimatedSprite2D
		ghost.flip_h = anim.flip_h
		ghost.flip_v = anim.flip_v
		ghost.scale = anim.global_scale
		ghost.rotation = anim.global_rotation
		if anim.sprite_frames != null and String(anim.animation) != "":
			var frame_tex: Texture2D = anim.sprite_frames.get_frame_texture(anim.animation, anim.frame)
			ghost.texture = frame_tex
		ghost.offset = anim.offset
	elif sprite is Sprite2D:
		var spr := sprite as Sprite2D
		ghost.texture = spr.texture
		ghost.hframes = spr.hframes
		ghost.vframes = spr.vframes
		ghost.frame = spr.frame
		ghost.flip_h = spr.flip_h
		ghost.flip_v = spr.flip_v
		ghost.scale = spr.global_scale
		ghost.rotation = spr.global_rotation
		ghost.offset = spr.offset
		ghost.centered = spr.centered
	else:
		ghost.queue_free()
		return

	var host: Node = get_parent()
	var world_parent: Node = host.get_parent() if (parent_to_owner_parent and host != null) else host
	if world_parent == null:
		world_parent = host
	if world_parent == null:
		ghost.queue_free()
		return

	ghost.global_position = sprite.global_position
	if host is CanvasItem:
		ghost.z_index = (host as CanvasItem).z_index + z_bias
	else:
		ghost.z_index = z_bias

	world_parent.add_child(ghost)

	var tween := ghost.create_tween()
	tween.set_parallel(false)
	tween.tween_property(ghost, "modulate:a", 0.0, maxf(0.05, fade_seconds)) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(ghost.queue_free)
