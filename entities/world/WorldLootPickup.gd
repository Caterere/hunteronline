class_name WorldLootPickup
extends Area2D

## Pickup físico no chão com feixe de luz por raridade (Loot Beam).
## Comum = sem feixe; Raro = azul; Épico = roxo; Lendário = dourado.

enum Rarity { COMUM, RARO, EPICO, LENDARIO }

const RARITY_COLORS := {
	Rarity.COMUM: Color(0.75, 0.78, 0.82, 0.0),
	Rarity.RARO: Color(0.35, 0.65, 1.0, 0.85),
	Rarity.EPICO: Color(0.72, 0.35, 1.0, 0.9),
	Rarity.LENDARIO: Color(1.0, 0.82, 0.2, 0.95),
}

var jenny_amount: int = 0
var item_id: String = ""
var rarity: int = Rarity.COMUM
var _collected: bool = false
var _beam: ColorRect
var _sprite: Sprite2D


static func spawn_jenny_burst(parent: Node, origin: Vector2, total: int, pieces: int = 7) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var n: int = clampi(pieces, 5, 10)
	var each: int = maxi(1, int(round(float(maxi(1, total)) / float(n))))
	for i in range(n):
		var p: WorldLootPickup = _make_pickup()
		p.jenny_amount = each
		p.rarity = Rarity.COMUM if each < 40 else Rarity.RARO
		parent.add_child(p)
		p.global_position = origin
		p._setup_visual()
		p._tween_scatter(origin, i, n)


static func spawn_item(
	parent: Node,
	origin: Vector2,
	id: String,
	item_rarity: int = Rarity.RARO,
	scatter: bool = true
) -> void:
	if parent == null or id.strip_edges().is_empty():
		return
	var p: WorldLootPickup = _make_pickup()
	p.item_id = id.strip_edges()
	p.rarity = item_rarity
	parent.add_child(p)
	p.global_position = origin
	p._setup_visual()
	if scatter:
		p._tween_scatter(origin, randi() % 8, 8)
	if item_rarity >= Rarity.RARO and AudioManager != null:
		if AudioManager.has_method("tocar_sfx_posicional"):
			AudioManager.tocar_sfx_posicional("item_pickup", origin, 1.1)
		elif AudioManager.has_method("tocar_sfx_tipo"):
			AudioManager.tocar_sfx_tipo("stinger_reward", 1.05)


static func rarity_from_string(s: String) -> int:
	var t := s.strip_edges().to_lower()
	if t in ["lendario", "lendário", "legendary", "reliquia"]:
		return Rarity.LENDARIO
	if t in ["epico", "épico", "epic", "muito raro"]:
		return Rarity.EPICO
	if t in ["raro", "rare"]:
		return Rarity.RARO
	return Rarity.COMUM


static func _make_pickup() -> WorldLootPickup:
	var p := WorldLootPickup.new()
	p.collision_layer = 0
	p.collision_mask = 1 # player
	p.monitoring = true
	p.monitorable = false
	var shape := CollisionShape2D.new()
	var circ := CircleShape2D.new()
	circ.radius = 10.0
	shape.shape = circ
	p.add_child(shape)
	p.z_index = 30
	return p


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)


func _setup_visual() -> void:
	_sprite = Sprite2D.new()
	var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	var fill := Color(1.0, 0.85, 0.25) if jenny_amount > 0 else Color(0.55, 0.9, 1.0)
	for x in range(8):
		for y in range(8):
			if Vector2(x - 4, y - 4).length() <= 3.5:
				img.set_pixel(x, y, fill)
	_sprite.texture = ImageTexture.create_from_image(img)
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_sprite)

	if rarity > Rarity.COMUM:
		_beam = ColorRect.new()
		_beam.size = Vector2(6, 48)
		_beam.position = Vector2(-3, -52)
		_beam.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_beam.color = RARITY_COLORS.get(rarity, Color(1, 1, 1, 0.8))
		# Gradiente vertical suave via modulate tween + alpha
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_beam.material = mat
		add_child(_beam)
		var tw := create_tween().set_loops()
		tw.tween_property(_beam, "modulate:a", 0.35, 0.45)
		tw.tween_property(_beam, "modulate:a", 1.0, 0.45)


func _tween_scatter(origin: Vector2, index: int, total: int) -> void:
	var ang: float = TAU * float(index) / float(maxi(1, total)) + randf_range(-0.2, 0.2)
	var dist: float = randf_range(18.0, 42.0)
	var target: Vector2 = origin + Vector2(cos(ang), sin(ang)) * dist
	var peak: Vector2 = origin.lerp(target, 0.5) + Vector2(0, -22.0)
	global_position = origin
	var tw := create_tween()
	tw.tween_property(self, "global_position", peak, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "global_position", target, 0.22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _on_body_entered(body: Node) -> void:
	if body != null and body.is_in_group("player"):
		_collect()


func _on_area_entered(area: Area2D) -> void:
	if area != null and (area.is_in_group("player") or (area.get_parent() != null and area.get_parent().is_in_group("player"))):
		_collect()


func _collect() -> void:
	if _collected:
		return
	_collected = true
	monitoring = false
	if jenny_amount > 0 and Economy != null:
		Economy.adicionar_gold(jenny_amount)
		if DamageNumberSystem != null:
			DamageNumberSystem.spawn_jenny(global_position, jenny_amount)
	elif not item_id.is_empty() and PlayerData != null:
		PlayerData.adicionar_item(StringName(item_id), 1)
		if DamageNumberSystem != null:
			DamageNumberSystem.spawn_texto(global_position, "+%s" % item_id.replace("_", " ").capitalize(), Color(0.45, 1.0, 0.7), 1.05, 0.85)
	if AudioManager != null and AudioManager.has_method("tocar_sfx_posicional"):
		AudioManager.tocar_sfx_posicional("item_pickup", global_position, 0.9)
	queue_free()
