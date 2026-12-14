class_name HatsuVfxSpawner
extends Node

## Instancia VFX modular de Hatsu (shader / Line2D / GPUParticles2D)
## conforme `HatsuVfxConfig`, aplicando cores e `power_scale`.

const SCENE_BURST := preload("res://vfx/hatsu/HatsuBurst.tscn")
const SCENE_BEAM := preload("res://vfx/hatsu/HatsuBeam.tscn")
const SCENE_ZONE := preload("res://vfx/hatsu/HatsuZone.tscn")


func spawn_hatsu(config: HatsuVfxConfig, origin: Vector2, target_dir: Vector2) -> Node2D:
	if config == null:
		push_warning("HatsuVfxSpawner.spawn_hatsu: config null")
		return null
	var parent: Node = _resolve_parent()
	if parent == null:
		push_warning("HatsuVfxSpawner.spawn_hatsu: sem parent na árvore")
		return null

	var shape: int = int(config.shape_type)
	var node: Node2D = null
	match shape:
		HatsuVfxConfig.ShapeType.BEAM:
			node = SCENE_BEAM.instantiate() as Node2D
		HatsuVfxConfig.ShapeType.BURST:
			node = SCENE_BURST.instantiate() as Node2D
		HatsuVfxConfig.ShapeType.ZONE, HatsuVfxConfig.ShapeType.AURA:
			# AURA usa a zona como base até existir cena dedicada.
			node = SCENE_ZONE.instantiate() as Node2D
		HatsuVfxConfig.ShapeType.CONSTRUCT:
			# Construct: burst + leve zone (leituras de "forma" no chão).
			node = SCENE_BURST.instantiate() as Node2D
			var zone: Node2D = SCENE_ZONE.instantiate() as Node2D
			parent.add_child(zone)
			zone.global_position = origin
			if zone.has_method("apply_config"):
				zone.call("apply_config", config)
			if zone.has_method("play"):
				zone.call("play")
		_:
			node = SCENE_BURST.instantiate() as Node2D

	if node == null:
		return null

	parent.add_child(node)
	node.global_position = origin

	if node is HatsuBeam:
		(node as HatsuBeam).apply_config(config, target_dir)
		(node as HatsuBeam).play()
	elif node is HatsuBurst:
		(node as HatsuBurst).apply_config(config)
		(node as HatsuBurst).play()
	elif node is HatsuZone:
		(node as HatsuZone).apply_config(config)
		(node as HatsuZone).play()
	else:
		if node.has_method("apply_config"):
			node.call("apply_config", config)
		if node.has_method("play"):
			node.call("play")

	return node


## Atalho estático para combate / kits sem precisar de nó Spawner na cena.
static func spawn(
	parent: Node,
	config: HatsuVfxConfig,
	origin: Vector2,
	target_dir: Vector2 = Vector2.RIGHT
) -> Node2D:
	if parent == null or not is_instance_valid(parent):
		return null
	var spawner := HatsuVfxSpawner.new()
	parent.add_child(spawner)
	var fx: Node2D = spawner.spawn_hatsu(config, origin, target_dir)
	# Spawner é só roteador; remove no próximo frame para não acumular.
	spawner.queue_free()
	return fx


func _resolve_parent() -> Node:
	if is_inside_tree():
		var cs: Node = get_tree().current_scene
		if cs != null:
			return cs
		return self
	return null
