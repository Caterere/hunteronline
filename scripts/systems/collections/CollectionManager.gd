class_name CollectionManagerClass
extends Node

# ============================================================
# HUNTER ONLINE — COLLECTION MANAGER (FASE L)
# ============================================================
#
# Gerenciador central de Coleções & Códex do Caçador:
# - Rastreia descobertas e domínio de 8 categorias canônicas:
#   * Hatsus descobertos e dominados
#   * Equipamentos e Relíquias únicas
#   * Títulos de Caçador
#   * Conquistas & Marcos Históricos
#   * NPCs importantes catalogados
#   * Regiões e Territórios explorados
#   * Chefes derrotados
#   * Segredos e Locais Ocultos desvelados (sem GPS)
# ============================================================

signal item_coletado(categoria: String, item_id: String)
signal colecao_marco_atingido(categoria: String, total: int)

enum Category {
	HATSU,
	EQUIPMENT,
	TITLES,
	ACHIEVEMENTS,
	NPCS,
	REGIONS,
	BOSSES,
	SECRETS
}

var collections: Dictionary = {
	"hatsu": [],
	"equipment": [],
	"titles": [],
	"achievements": [],
	"npcs": [],
	"regions": [],
	"bosses": [],
	"secrets": [],
	"enemies": []
}

## Contagem de derrotas por enemy_id (bestiário dinâmico).
var enemy_kill_counts: Dictionary = {}


func _ready() -> void:
	add_to_group("collection_manager")
	if EventBus != null and not EventBus.enemy_defeated.is_connected(_on_enemy_defeated_bestiary):
		EventBus.enemy_defeated.connect(_on_enemy_defeated_bestiary)
	print("=================================")
	print("[CollectionManager] CÓDEX DE COLEÇÕES DO CAÇADOR ATIVO (FASE L)")
	print("=================================")


func _on_enemy_defeated_bestiary(enemy_id: String, _xp_reward: int, _nen_xp_reward: int) -> void:
	registrar_derrota_inimigo(enemy_id)


func registrar_derrota_inimigo(enemy_id: String) -> void:
	var eid := enemy_id.strip_edges().to_lower()
	if eid.is_empty():
		return
	register_discovery("enemies", eid)
	enemy_kill_counts[eid] = int(enemy_kill_counts.get(eid, 0)) + 1


func obter_kills_inimigo(enemy_id: String) -> int:
	return int(enemy_kill_counts.get(enemy_id.strip_edges().to_lower(), 0))


func obter_bestiario_ordenado() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for eid in get_all_items("enemies"):
		out.append({
			"id": str(eid),
			"kills": obter_kills_inimigo(str(eid)),
		})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("kills", 0)) > int(b.get("kills", 0))
	)
	return out


func register_discovery(category: String, item_id: String) -> bool:
	var cat = category.strip_edges().to_lower()
	var it = item_id.strip_edges().to_lower()
	if not collections.has(cat):
		collections[cat] = []

	var arr: Array = collections[cat]
	if arr.has(it):
		return false

	arr.append(it)
	item_coletado.emit(cat, it)

	var total = arr.size()
	if total % 5 == 0:
		colecao_marco_atingido.emit(cat, total)

	print("[CollectionManager] 📖 Nova descoberta adicionada ao Códex [%s]: '%s' (Total: %d)" % [
		cat.to_upper(), it, total
	])
	return true


func has_discovered(category: String, item_id: String) -> bool:
	var cat = category.strip_edges().to_lower()
	var it = item_id.strip_edges().to_lower()
	if collections.has(cat):
		return collections[cat].has(it)
	return false


func get_category_count(category: String) -> int:
	var cat = category.strip_edges().to_lower()
	if collections.has(cat):
		return collections[cat].size()
	return 0


func get_all_items(category: String) -> Array:
	var cat = category.strip_edges().to_lower()
	if collections.has(cat):
		return collections[cat].duplicate()
	return []


func get_total_discoveries() -> int:
	var tot = 0
	for cat in collections.keys():
		tot += (collections[cat] as Array).size()
	return tot


# ============================================================
# PERSISTÊNCIA SERIALIZÁVEL
# ============================================================

func serializar() -> Dictionary:
	var data: Dictionary = {}
	for cat in collections.keys():
		data[cat] = (collections[cat] as Array).duplicate()
	data["enemy_kill_counts"] = enemy_kill_counts.duplicate(true)
	return data


func deserializar(data: Dictionary) -> void:
	for cat in collections.keys():
		if data.has(cat) and data[cat] is Array:
			collections[cat].clear()
			for it in data[cat]:
				collections[cat].append(str(it))
	# Categorias novas (ex.: enemies) vindas de saves futuros
	for cat in data.keys():
		if cat == "enemy_kill_counts":
			continue
		if not collections.has(cat) and data[cat] is Array:
			collections[cat] = []
			for it in data[cat]:
				collections[cat].append(str(it))
	enemy_kill_counts.clear()
	var kills_raw = data.get("enemy_kill_counts", {})
	if kills_raw is Dictionary:
		for k in kills_raw.keys():
			enemy_kill_counts[str(k).to_lower()] = int(kills_raw[k])
