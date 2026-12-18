class_name DialogueBox
extends CanvasLayer

# =========================================================
# REFERÊNCIAS DOS NÓS
# =========================================================

const HunterUIStyle = preload("res://ui/theme/HunterUIStyle.gd")
const CharacterVisualDatabaseScript = preload("res://resource/visual/CharacterVisualDatabase.gd")

@onready var name_label: Label = find_child("NameLabel", true, false) as Label
@onready var title_label: Label = find_child("TitleLabel", true, false) as Label
@onready var dialogue_label: Label = find_child("DialogueLabel", true, false) as Label
@onready var choices_container: VBoxContainer = find_child("ChoicesContainer", true, false) as VBoxContainer
@onready var continue_indicator: Label = find_child("ContinueIndicator", true, false) as Label
@onready var panel_container: PanelContainer = find_child("PanelContainer", true, false) as PanelContainer
@onready var portrait_rect: TextureRect = find_child("PortraitRect", true, false) as TextureRect


# =========================================================
# SISTEMA DE DIÁLOGO
# =========================================================

var dialogue_system: DialogueSystem = null


# =========================================================
# READY
# =========================================================

func _ready() -> void:
	add_to_group("dialogue_box")
	layer = 20
	process_mode = PROCESS_MODE_ALWAYS
	hide()
	_garantir_retrato_layout()

	if panel_container != null:
		panel_container.add_theme_stylebox_override("panel", HunterUIStyle.criar_style_painel_hxh(HunterUIStyle.COLOR_HX_GOLD, 4))
	if name_label != null:
		name_label.add_theme_color_override("font_color", HunterUIStyle.COLOR_HX_GOLD)
		name_label.add_theme_font_size_override("font_size", 10)
	if title_label != null:
		title_label.add_theme_color_override("font_color", HunterUIStyle.COLOR_HX_EMERALD)
		title_label.add_theme_font_size_override("font_size", 6)
	if dialogue_label != null:
		dialogue_label.add_theme_color_override("font_color", HunterUIStyle.COLOR_HX_TEXT)
		dialogue_label.add_theme_font_size_override("font_size", 9)
		dialogue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if continue_indicator != null:
		continue_indicator.add_theme_color_override("font_color", HunterUIStyle.COLOR_HX_EMERALD)
		continue_indicator.add_theme_font_size_override("font_size", 8)

	# Encontrar DialogueSystem
	dialogue_system = get_tree().get_first_node_in_group("dialogue_system") as DialogueSystem
	if dialogue_system == null:
		push_warning("DialogueBox: DialogueSystem não encontrado")

	# Limpar escolhas inicialmente
	_clear_choices()


func _garantir_retrato_layout() -> void:
	if portrait_rect != null and title_label != null:
		return
	if panel_container == null:
		return
	var margin := panel_container.get_node_or_null("MarginContainer") as MarginContainer
	if margin == null:
		return
	var vbox := margin.get_node_or_null("VBoxContainer") as VBoxContainer
	if vbox == null:
		return

	var hbox := HBoxContainer.new()
	hbox.name = "HBoxMain"
	hbox.add_theme_constant_override("separation", 8)
	margin.add_child(hbox)
	margin.move_child(hbox, 0)
	vbox.reparent(hbox)

	if portrait_rect == null:
		portrait_rect = TextureRect.new()
		portrait_rect.name = "PortraitRect"
		portrait_rect.custom_minimum_size = Vector2(48, 48)
		portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait_rect.visible = false
		hbox.add_child(portrait_rect)
		hbox.move_child(portrait_rect, 0)

	if title_label == null and name_label != null:
		title_label = Label.new()
		title_label.name = "TitleLabel"
		title_label.visible = false
		vbox.add_child(title_label)
		vbox.move_child(title_label, name_label.get_index() + 1)


# =========================================================
# MOSTRAR DIÁLOGO
# =========================================================

func show_dialogue(speaker: String, text: String) -> void:
	_aplicar_nameplate(speaker)
	if dialogue_label != null:
		dialogue_label.text = text

	_clear_choices()
	if continue_indicator != null:
		continue_indicator.visible = true

	show()


func _aplicar_nameplate(speaker: String) -> void:
	var titulo: String = CharacterVisualDatabaseScript.obter_titulo_falante(speaker)
	var char_id: String = CharacterVisualDatabaseScript.resolver_id_falante(speaker)
	if name_label != null:
		name_label.text = speaker.to_upper()
	if title_label != null:
		if titulo.is_empty():
			title_label.visible = false
			title_label.text = ""
		else:
			title_label.visible = true
			title_label.text = titulo
	if portrait_rect != null:
		if char_id.is_empty():
			portrait_rect.visible = false
			portrait_rect.texture = null
		else:
			portrait_rect.texture = CharacterVisualDatabaseScript.obter_retrato(char_id)
			portrait_rect.visible = portrait_rect.texture != null


# =========================================================
# MOSTRAR ESCOLHAS (RAMIFICAÇÕES)
# =========================================================

func show_choices(branches: Array[DialogueBranch]) -> void:
	_clear_choices()
	if continue_indicator != null:
		continue_indicator.visible = false

	if choices_container == null:
		return

	for branch in branches:
		var button := Button.new()
		button.text = "▶ " + branch.choice_text
		button.add_theme_font_size_override("font_size", 8)
		button.custom_minimum_size = Vector2(0, 18)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.add_theme_stylebox_override("normal", HunterUIStyle.criar_style_botao_hxh(false))
		button.add_theme_stylebox_override("hover", HunterUIStyle.criar_style_botao_hxh(true))
		button.add_theme_stylebox_override("pressed", HunterUIStyle.criar_style_botao_hxh(false))
		button.add_theme_color_override("font_color", HunterUIStyle.COLOR_HX_TEXT)

		button.pressed.connect(
			func() -> void:
				if dialogue_system != null:
					dialogue_system.choose_branch(branch)
		)

		choices_container.add_child(button)

	if choices_container.get_child_count() > 0:
		var first_btn = choices_container.get_child(0) as Button
		if first_btn != null:
			first_btn.grab_focus()


# =========================================================
# LIMPAR ESCOLHAS
# =========================================================

func _clear_choices() -> void:
	if choices_container == null:
		return
	for child in choices_container.get_children():
		child.queue_free()
