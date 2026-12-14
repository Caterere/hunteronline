class_name HatsuMasteryBanner
extends CanvasLayer

## Banner não-bloqueante no topo: nome do Hatsu, novo nível e bônus ao subir maestria.

var _panel: PanelContainer
var _label: Label
var _queue: Array[Dictionary] = []
var _showing: bool = false


func _ready() -> void:
	layer = 48
	process_mode = Node.PROCESS_MODE_ALWAYS
	if _panel == null:
		_build()
	if HatsuProgressionManager != null and not HatsuProgressionManager.hatsu_mastery_alterada.is_connected(_on_mastery):
		HatsuProgressionManager.hatsu_mastery_alterada.connect(_on_mastery)


func _build() -> void:
	_panel = PanelContainer.new()
	_panel.visible = false
	_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_panel.offset_left = -160.0
	_panel.offset_right = 160.0
	_panel.offset_top = 10.0
	_panel.offset_bottom = 48.0
	_panel.modulate.a = 0.0
	add_child(_panel)

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.08, 0.14, 0.88)
	style.border_color = Color(1.0, 0.82, 0.3, 0.95)
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	_panel.add_theme_stylebox_override("panel", style)

	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 11)
	_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.55))
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_panel.add_child(_label)


func _on_mastery(hatsu_id: String, nova_mastery: float, _xp: float, is_mastered: bool) -> void:
	# Só banner em level-up real (inteiro cruzou)
	if HatsuProgressionManager == null:
		return
	var h: HatsuData = HatsuProgressionManager.obter_hatsu_archive_por_id(hatsu_id)
	if h == null:
		return
	# Emitido a cada grant; filtramos por milestone de nível no manager via texto
	# Aqui reagimos quando mastery é número inteiro "cheio" após subiu_nivel — o manager
	# já chama notificação em marcos; escutamos todo emit e só mostramos se fractional ~0
	# Alternativa: comparar com último valor. Usamos queue se manager marcar.
	pass


## API direta (chamada pelo HatsuProgressionManager em subiu_nivel).
func enqueue(hatsu_nome: String, novo_nivel: int, bonus_txt: String) -> void:
	if _panel == null or _label == null:
		_build()
	_queue.append({
		"nome": hatsu_nome,
		"nivel": novo_nivel,
		"bonus": bonus_txt,
	})
	if not _showing:
		call_deferred("_mostrar_proximo")


func _mostrar_proximo() -> void:
	if _queue.is_empty():
		_showing = false
		return
	_showing = true
	var data: Dictionary = _queue.pop_front()
	_label.text = "✦ %s  ·  Maestria %d\n%s" % [
		str(data.get("nome", "Hatsu")),
		int(data.get("nivel", 0)),
		str(data.get("bonus", "")),
	]
	_panel.visible = true
	_panel.modulate.a = 0.0
	_panel.offset_top = -8.0
	if AudioManager != null:
		if AudioManager.has_method("tocar_sfx_tipo"):
			AudioManager.tocar_sfx_tipo("stinger_reward", 1.0)
		elif AudioManager.has_method("tocar_stinger_reward"):
			AudioManager.tocar_stinger_reward()
	var tw := create_tween()
	tw.tween_property(_panel, "modulate:a", 1.0, 0.18)
	tw.parallel().tween_property(_panel, "offset_top", 10.0, 0.18).set_trans(Tween.TRANS_BACK)
	tw.tween_interval(1.6)
	tw.tween_property(_panel, "modulate:a", 0.0, 0.28)
	tw.tween_callback(func():
		_panel.visible = false
		_mostrar_proximo()
	)


static func ensure(tree: SceneTree) -> HatsuMasteryBanner:
	if tree == null:
		return null
	var existing = tree.root.get_node_or_null("HatsuMasteryBanner")
	if existing != null:
		return existing as HatsuMasteryBanner
	var b := HatsuMasteryBanner.new()
	b.name = "HatsuMasteryBanner"
	b._build()
	tree.root.call_deferred("add_child", b)
	return b
