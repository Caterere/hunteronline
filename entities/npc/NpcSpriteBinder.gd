class_name NpcSpriteBinder
extends RefCounted

# ============================================================
# Aplica folha 8dir Style Lock B (procedural) sem forçar player.png.
# ============================================================

static func aplicar(node: Node, preferred_ids: Array = []) -> void:
	if node == null:
		return
	var spr := node.get_node_or_null("Sprite2D") as Sprite2D
	if spr == null:
		return

	var ids: Array = preferred_ids.duplicate()
	var n_low := ""
	if node.get("npc_name") != null:
		n_low = str(node.get("npc_name")).to_lower()
	n_low += " " + str(node.name).to_lower()

	const ALIASES := {
		"gon": "npc_gon",
		"killua": "npc_killua",
		"kurapika": "npc_kurapika",
		"leorio": "npc_leorio",
		"hisoka": "npc_hisoka",
		"chrollo": "npc_chrollo",
		"biscuit": "npc_biscuit",
		"netero": "npc_netero",
		"ging": "npc_ging",
		"hanzo": "npc_hanzo",
		"pokkle": "npc_pokkle",
		"ponzu": "npc_ponzu",
		"menchi": "npc_menchi",
		"buhara": "npc_buhara",
		"bodoro": "npc_bodoro",
		"illumi": "npc_gittarackur",
		"gittarackur": "npc_gittarackur",
		"tonpa": "npc_tonpa",
		"melody": "npc_melody",
		"battera": "npc_battera",
		"tsezguerra": "npc_tsezguerra",
		"zebro": "npc_guarda_fronteira",
		"canary": "npc_mordoma_canary",
		"gotoh": "npc_mordomo_gotoh",
		"silva": "npc_silva_zoldyck",
		"guia": "npc_viajante_scout",
		"ferreiro": "npc_ferreiro_mestre",
		"vendedor": "npc_vendedor_mercador",
		"wing": "npc_instrutor_combate",
		"zushi": "npc_discipulo_zushi",
		"elena": "npc_recepcionista_elena",
		"viajante calibracao": "npc_calibration_viajante_padokia",
		"calibracao": "npc_calibration_viajante_padokia",
		"herbalista": "npc_herbalista_floresta",
		"jardineiro": "npc_mordomo_zoldyck_ambient",
		"aprendiz": "npc_mordomo_zoldyck_ambient",
		"mafioso": "npc_mafioso_yorknew_ambient",
		"lutador": "npc_lutador_arena_ambient"
	}
	for k in ALIASES.keys():
		if k in n_low:
			ids.append(ALIASES[k])
	# Fallbacks canônicos / alias de gerador
	if "wing" in n_low:
		ids.append("npc_wing")

	for asset_id in ids:
		var path := "res://assets/sprites/characters/%s_8dir.png" % str(asset_id)
		if ResourceLoader.exists(path):
			spr.texture = load(path)
			spr.hframes = 8
			spr.vframes = 1
			spr.frame = 0
			spr.position = Vector2(0, -17)
			spr.modulate = Color.WHITE
			spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			return
