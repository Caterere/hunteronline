extends CanvasLayer

# ============================================================
# HUNTER ONLINE - VISUAL DIALOGUE UI & SPEECH BALLOONS
# ============================================================
#
# Interface de Balão de Fala e Caixa de Diálogo Visual estilo RPG.
# Conectada à cena VisualDialogueUI.tscn.
# Retrato + nameplate via CharacterVisualDatabase.
#
# ============================================================

signal dialogo_concluido()

const HunterUIStyle = preload("res://ui/theme/HunterUIStyle.gd")
const CharacterVisualDatabaseScript = preload("res://resource/visual/CharacterVisualDatabase.gd")

@onready var lbl_falante: Label = $ControlContainer/MarginContainer/PanelContainer/MarginContent/HBoxMain/VBoxContainer/SpeakerLabel
@onready var lbl_titulo: Label = $ControlContainer/MarginContainer/PanelContainer/MarginContent/HBoxMain/VBoxContainer/TitleLabel
@onready var lbl_texto: Label = $ControlContainer/MarginContainer/PanelContainer/MarginContent/HBoxMain/VBoxContainer/TextLabel
@onready var lbl_indicador: Label = $ControlContainer/MarginContainer/PanelContainer/MarginContent/HBoxMain/VBoxContainer/IndicatorLabel
@onready var portrait_rect: TextureRect = $ControlContainer/MarginContainer/PanelContainer/MarginContent/HBoxMain/PortraitRect

var fila_dialogos: Array[Dictionary] = []
var texto_completo: String = ""
var indice_caractere: int = 0
var tempo_digitacao: float = 0.0
var imprimindo: bool = false
var _aberto_no_frame_atual: bool = false
## Incrementado a cada nova sequência. Listeners de gerações antigas no-opam
## (evita double continuar_do_checkpoint / completar_etapa_historia).
var _geracao: int = 0


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	add_to_group("visual_dialogue_ui")
	layer = 20
	visible = false
	_garantir_layout_retrato()

	var panel = get_node_or_null("ControlContainer/MarginContainer/PanelContainer")
	if panel != null:
		panel.add_theme_stylebox_override("panel", HunterUIStyle.criar_style_painel_hxh(HunterUIStyle.COLOR_HX_GOLD, 4))
	if lbl_falante != null:
		lbl_falante.add_theme_color_override("font_color", HunterUIStyle.COLOR_HX_GOLD)
	if lbl_titulo != null:
		lbl_titulo.add_theme_color_override("font_color", HunterUIStyle.COLOR_HX_EMERALD)
	if lbl_texto != null:
		lbl_texto.add_theme_color_override("font_color", HunterUIStyle.COLOR_HX_TEXT)
	if lbl_indicador != null:
		lbl_indicador.add_theme_color_override("font_color", HunterUIStyle.COLOR_HX_EMERALD)


func _garantir_layout_retrato() -> void:
	# Compat: se a cena antiga ainda não tiver HBox/Portrait, monta em runtime.
	var margin_content = get_node_or_null("ControlContainer/MarginContainer/PanelContainer/MarginContent")
	if margin_content == null:
		return
	var hbox = margin_content.get_node_or_null("HBoxMain")
	if hbox != null:
		if portrait_rect == null:
			portrait_rect = hbox.get_node_or_null("PortraitRect") as TextureRect
		return

	var old_vbox = margin_content.get_node_or_null("VBoxContainer") as VBoxContainer
	if old_vbox == null:
		return

	hbox = HBoxContainer.new()
	hbox.name = "HBoxMain"
	hbox.add_theme_constant_override("separation", 6)
	margin_content.add_child(hbox)
	margin_content.move_child(hbox, 0)

	portrait_rect = TextureRect.new()
	portrait_rect.name = "PortraitRect"
	portrait_rect.custom_minimum_size = Vector2(40, 40)
	portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait_rect.visible = false
	hbox.add_child(portrait_rect)

	old_vbox.reparent(hbox)

	if lbl_falante == null:
		lbl_falante = old_vbox.get_node_or_null("SpeakerLabel") as Label
	if lbl_texto == null:
		lbl_texto = old_vbox.get_node_or_null("TextLabel") as Label
	if lbl_indicador == null:
		lbl_indicador = old_vbox.get_node_or_null("IndicatorLabel") as Label
	if lbl_titulo == null:
		lbl_titulo = old_vbox.get_node_or_null("TitleLabel") as Label
		if lbl_titulo == null and lbl_falante != null:
			lbl_titulo = Label.new()
			lbl_titulo.name = "TitleLabel"
			lbl_titulo.add_theme_font_size_override("font_size", 5)
			lbl_titulo.add_theme_color_override("font_color", HunterUIStyle.COLOR_HX_EMERALD)
			old_vbox.add_child(lbl_titulo)
			old_vbox.move_child(lbl_titulo, lbl_falante.get_index() + 1)


func _input(event: InputEvent) -> void:
	if not visible:
		return

	if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept") or (event is InputEventKey and event.pressed and (event.keycode == KEY_E or event.keycode == KEY_SPACE)):
		if _aberto_no_frame_atual:
			_aberto_no_frame_atual = false
			get_viewport().set_input_as_handled()
			return

		get_viewport().set_input_as_handled()
		_avancar_dialogo()


func exibir_fala(nome_falante: String, texto: String) -> void:
	exibir_sequencia_falas([{"falante": nome_falante, "texto": texto}])


func exibir_sequencia_falas(lista_falas: Array) -> void:
	# Nova sequência invalida listeners ONE_SHOT da anterior (token).
	_geracao += 1
	if visible:
		_abortar_ui_sem_emitir()

	fila_dialogos.clear()
	for item in lista_falas:
		if item is Dictionary:
			fila_dialogos.append(item)
		elif item is String:
			fila_dialogos.append({"falante": "NPC", "texto": item})

	_aberto_no_frame_atual = true
	visible = true
	if get_tree() != null:
		get_tree().paused = true
	var input_ctx = get_node_or_null("/root/InputContextManager")
	if input_ctx != null:
		input_ctx.push_context("DIALOGUE")
	_mostrar_proxima_fala()


## Conecta callback só para a sequência atual (seguro contra reentrância).
func when_done(cb: Callable) -> void:
	if not cb.is_valid():
		return
	var token: int = _geracao
	dialogo_concluido.connect(func():
		if token != _geracao:
			return
		if cb.is_valid():
			cb.call()
	, CONNECT_ONE_SHOT)


func _abortar_ui_sem_emitir() -> void:
	fila_dialogos.clear()
	imprimindo = false
	texto_completo = ""
	indice_caractere = 0
	visible = false
	if get_tree() != null:
		get_tree().paused = false
	var input_ctx = get_node_or_null("/root/InputContextManager")
	if input_ctx != null:
		input_ctx.pop_context()


func _aplicar_nameplate(falante: String) -> void:
	var titulo: String = CharacterVisualDatabaseScript.obter_titulo_falante(falante)
	var char_id: String = CharacterVisualDatabaseScript.resolver_id_falante(falante)
	if lbl_falante != null:
		lbl_falante.text = falante.to_upper()
	if lbl_titulo != null:
		if titulo.is_empty():
			lbl_titulo.visible = false
			lbl_titulo.text = ""
		else:
			lbl_titulo.visible = true
			lbl_titulo.text = titulo
	if portrait_rect != null:
		if char_id.is_empty():
			portrait_rect.visible = false
			portrait_rect.texture = null
		else:
			portrait_rect.texture = CharacterVisualDatabaseScript.obter_retrato(char_id)
			portrait_rect.visible = portrait_rect.texture != null


func _mostrar_proxima_fala() -> void:
	if fila_dialogos.is_empty():
		_fechar_dialogo()
		return

	var dados: Dictionary = fila_dialogos.pop_front()
	var falante: String = str(dados.get("falante", "NPC"))
	texto_completo = str(dados.get("texto", ""))
	_aplicar_nameplate(falante)

	if AudioManager != null and AudioManager.has_method("tocar_murmur_dialogo"):
		AudioManager.tocar_murmur_dialogo(falante.hash())

	if lbl_texto != null:
		lbl_texto.text = ""

	indice_caractere = 0
	imprimindo = true

	if lbl_indicador != null:
		lbl_indicador.visible = false


func _process(delta: float) -> void:
	if not visible or not imprimindo:
		return

	tempo_digitacao += delta
	if tempo_digitacao >= 0.015: # Digitação fluida
		tempo_digitacao = 0.0
		if indice_caractere < texto_completo.length():
			indice_caractere += 1
			if lbl_texto != null:
				lbl_texto.text = texto_completo.left(indice_caractere)
		else:
			imprimindo = false
			if lbl_indicador != null:
				lbl_indicador.visible = true


func _avancar_dialogo() -> void:
	if imprimindo:
		if lbl_texto != null:
			lbl_texto.text = texto_completo
		imprimindo = false
		if lbl_indicador != null:
			lbl_indicador.visible = true
	else:
		_mostrar_proxima_fala()


func _fechar_dialogo() -> void:
	visible = false
	if get_tree() != null:
		get_tree().paused = false
	var input_ctx = get_node_or_null("/root/InputContextManager")
	if input_ctx != null:
		input_ctx.pop_context()
	dialogo_concluido.emit()
