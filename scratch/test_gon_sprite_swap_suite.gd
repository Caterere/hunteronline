extends Node

# Smoke: Gon test sheets exist and Gon scene loads them.

func _ready() -> void:
	print("=== GON SPRITE SWAP TEST ===")
	var ok := true
	for p in [
		"res://assets/sprites/characters/npc_gon_8dir.png",
		"res://assets/sprites/characters/npc_gon.png",
		"res://assets/sprites/characters/npc_gon_walk_south.png",
	]:
		if not ResourceLoader.exists(p):
			push_error("missing " + p)
			ok = false
		else:
			var tex: Texture2D = load(p)
			print("  OK load ", p, " size=", tex.get_width(), "x", tex.get_height())
			if p.ends_with("8dir.png") or p.ends_with("walk_south.png"):
				if tex.get_width() != 384 or tex.get_height() != 48:
					push_error("unexpected size for " + p)
					ok = false

	var scn: PackedScene = load("res://entities/npc/gon/Gon.tscn")
	var gon = scn.instantiate()
	add_child(gon)
	await get_tree().process_frame
	var spr: Sprite2D = gon.get_node("Sprite2D")
	print("  sprite tex=", spr.texture.resource_path if spr.texture else "null", " hframes=", spr.hframes)
	if spr.hframes != 8:
		ok = false
		push_error("Gon hframes != 8")
	# idle south
	gon._atualizar_animacao(Vector2.DOWN, false)
	print("  idle south frame=", spr.frame)
	# walk south should switch texture
	gon._atualizar_animacao(Vector2.DOWN, true)
	await get_tree().process_frame
	print("  walk south tex=", spr.texture.resource_path if spr.texture else "null", " frame=", spr.frame)
	if spr.texture == null or not str(spr.texture.resource_path).ends_with("npc_gon_walk_south.png"):
		# may need absolute path check
		var path := spr.texture.resource_path if spr.texture else ""
		if not path.contains("walk_south"):
			push_error("walk south texture not applied: " + path)
			ok = false
	gon._atualizar_animacao(Vector2.RIGHT, false)
	print("  idle east frame=", spr.frame, " (expect 2)")
	if spr.frame != 2:
		push_error("east frame expected 2 got %d" % spr.frame)
		ok = false

	print("=== RESULT ", "PASS" if ok else "FAIL", " ===")
	get_tree().quit(0 if ok else 1)
