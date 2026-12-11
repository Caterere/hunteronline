class_name CharacterSelectionUI
extends Control

signal personagem_selecionado

const CharacterRendererScript = preload("res://entities/character_creator/CharacterRenderer.gd")
const CharacterAssetDatabase = preload("res://entities/character_creator/CharacterAssetDatabase.gd")
const CharacterAppearance = preload("res://entities/character_creator/CharacterAppearance.gd")
const NEN_QUIZ_SCENE_PATH := "res://ui/CharacterSelection/NenPersonalityQuizUI.tscn"

# ============================================================
# HUNTER ONLINE - CHARACTER SELECTION & CREATION UI (3 SLOTS)
# ============================================================
#
# Menu inicial de seleção de personagem (3 slots de save).
# Criação visual Style Lock B: preview animado + peças + cores
# → questionário de personalidade (seed secreta).
# Afinidade natal só é revelada no Teste da Água (Wing).
#
# ============================================================

# Painéis
var panel_slots: VBoxContainer
var panel_criacao: PanelContainer

# Sub-elementos de Criação
var slot_criacao_atual: int = 1
var line_edit_nome: LineEdit
var picker_cabelo: ColorPickerButton
var picker_roupa: ColorPickerButton
var picker_calca: ColorPickerButton
var picker_olhos: ColorPickerButton
var picker_pele: ColorPickerButton
var lbl_afinidade_nome: Label
var lbl_afinidade_desc: Label
var lbl_peca_cabelo: Label
var lbl_peca_olhos: Label
var lbl_peca_camisa: Label
var lbl_peca_calca: Label
var lbl_peca_acessorio: Label
var lbl_preview_hint: Label
var quiz_overlay = null
var preview_host: SubViewportContainer
var preview_viewport: SubViewport
var preview_renderer: Node2D = null
var draft_appearance: CharacterAppearance = null
var idx_hair: int = 0
var idx_eyes: int = 0
var idx_shirt: int = 0
var idx_pants: int = 0
var idx_acc: int = 0
var idx_skin: int = 0

var _ja_carregando: bool = false
var _quiz_scores: Dictionary = {}
var _quiz_seed: String = ""
var _quiz_feito: bool = false


func _ready() -> void:
	_ja_carregando = false
	if PlayerData != null:
		PlayerData.is_character_ready = false
	if GameManager != null:
		GameManager.set_flow_state(GameManager.GameFlowState.SAVE_SELECT)
		GameManager.change_state(GameManager.GameState.MAIN_MENU)
	var input_ctx = get_node_or_null("/root/InputContextManager")
	if input_ctx != null:
		input_ctx.set_context("CHARACTER_CREATION")
	if AudioManager != null:
		AudioManager.tocar_musica("the_world_of_adventurers")
	_construir_ui()
	_atualizar_slots()


func _construir_ui() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	# Fundo
	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.08, 0.12, 1.0)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_bottom", 8)
	add_child(margin)
	
	var vbox_main := VBoxContainer.new()
	vbox_main.add_theme_constant_override("separation", 4)
	margin.add_child(vbox_main)
	
	# Cabeçalho
	var hbox_hdr := HBoxContainer.new()
	vbox_main.add_child(hbox_hdr)
	
	var lbl_titulo := Label.new()
	lbl_titulo.text = "HUNTER ONLINE — SELEÇÃO DE SLOTS"
	lbl_titulo.add_theme_font_size_override("font_size", 8)
	lbl_titulo.add_theme_color_override("font_color", Color(1, 0.8, 0.2, 1))
	lbl_titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hbox_hdr.add_child(lbl_titulo)

	var lbl_version := Label.new()
	var ver = ContentVersionConfig.get_version_info()
	lbl_version.text = "v%s · conteúdo %s · save %s" % [
		str(ver.get("game_version", "?")),
		str(ver.get("content_version", "?")),
		str(ver.get("save_version", "?")),
	]
	lbl_version.add_theme_font_size_override("font_size", 5)
	lbl_version.add_theme_color_override("font_color", Color(0.55, 0.75, 0.95, 1))
	lbl_version.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hbox_hdr.add_child(lbl_version)
	
	var btn_dev_lvl100 := Button.new()
	btn_dev_lvl100.text = "⚡ Gerar Save Lvl 100 (Slot 3)"
	btn_dev_lvl100.add_theme_font_size_override("font_size", 5)
	btn_dev_lvl100.add_theme_color_override("font_color", Color(0.3, 1.0, 0.5, 1.0))
	btn_dev_lvl100.pressed.connect(_gerar_save_teste_lvl100)
	hbox_hdr.add_child(btn_dev_lvl100)
	
	# Conteúdo dos 3 Slots
	panel_slots = VBoxContainer.new()
	panel_slots.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel_slots.add_theme_constant_override("separation", 3)
	vbox_main.add_child(panel_slots)
	
	# Painel de Criação (oculto por padrão)
	_construir_painel_criacao()


func _construir_painel_criacao() -> void:
	panel_criacao = PanelContainer.new()
	panel_criacao.custom_minimum_size = Vector2(560, 268)
	panel_criacao.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel_criacao.visible = false
	panel_criacao.add_theme_stylebox_override("panel", HunterUIStyle.criar_style_painel_principal(HunterUIStyle.COLOR_AURA_CYAN, 4))
	add_child(panel_criacao)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_bottom", 6)
	panel_criacao.add_child(margin)

	var root_hbox := HBoxContainer.new()
	root_hbox.add_theme_constant_override("separation", 10)
	margin.add_child(root_hbox)

	# --- Preview animado (esquerda) ---
	var preview_col := VBoxContainer.new()
	preview_col.custom_minimum_size = Vector2(160, 0)
	preview_col.add_theme_constant_override("separation", 4)
	root_hbox.add_child(preview_col)

	var lbl_preview_title := Label.new()
	lbl_preview_title.text = "PREVIEW"
	lbl_preview_title.add_theme_font_size_override("font_size", 6)
	lbl_preview_title.add_theme_color_override("font_color", Color(0.85, 0.95, 1.0, 1))
	lbl_preview_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preview_col.add_child(lbl_preview_title)

	var preview_frame := PanelContainer.new()
	preview_frame.custom_minimum_size = Vector2(120, 120)
	preview_frame.add_theme_stylebox_override("panel", HunterUIStyle.criar_style_card_interno(HunterUIStyle.COLOR_BORDER_SUBTLE, 3))
	preview_col.add_child(preview_frame)

	preview_host = SubViewportContainer.new()
	preview_host.stretch = true
	preview_host.custom_minimum_size = Vector2(112, 112)
	preview_frame.add_child(preview_host)

	preview_viewport = SubViewport.new()
	preview_viewport.size = Vector2i(112, 112)
	preview_viewport.transparent_bg = true
	preview_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	preview_host.add_child(preview_viewport)

	var preview_bg := ColorRect.new()
	preview_bg.color = Color(0.08, 0.12, 0.18, 1.0)
	preview_bg.size = Vector2(112, 112)
	preview_viewport.add_child(preview_bg)

	preview_renderer = CharacterRendererScript.new()
	preview_renderer.name = "CreatorPreviewRenderer"
	preview_renderer.position = Vector2(56, 78)
	preview_renderer.preview_scale = 2.5
	preview_viewport.add_child(preview_renderer)

	lbl_preview_hint = Label.new()
	lbl_preview_hint.text = "Style Lock B · preview 3×"
	lbl_preview_hint.add_theme_font_size_override("font_size", 4)
	lbl_preview_hint.add_theme_color_override("font_color", Color(0.55, 0.7, 0.85, 1))
	lbl_preview_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preview_col.add_child(lbl_preview_hint)

	var preview_btns := HBoxContainer.new()
	preview_btns.alignment = BoxContainer.ALIGNMENT_CENTER
	preview_col.add_child(preview_btns)

	var btn_girar := Button.new()
	btn_girar.text = "Girar"
	btn_girar.add_theme_font_size_override("font_size", 5)
	btn_girar.pressed.connect(_preview_girar)
	preview_btns.add_child(btn_girar)

	var btn_anim := Button.new()
	btn_anim.text = "Andar/Idle"
	btn_anim.add_theme_font_size_override("font_size", 5)
	btn_anim.pressed.connect(_preview_toggle_anim)
	preview_btns.add_child(btn_anim)

	# --- Controles (direita) ---
	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 3)
	root_hbox.add_child(vbox)

	var lbl_cria_title := Label.new()
	lbl_cria_title.text = "CRIAR PERSONAGEM — VISUAL"
	lbl_cria_title.add_theme_font_size_override("font_size", 7)
	lbl_cria_title.add_theme_color_override("font_color", Color(0.3, 0.8, 1, 1))
	lbl_cria_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(lbl_cria_title)

	line_edit_nome = LineEdit.new()
	line_edit_nome.placeholder_text = "Digite seu Nome Hunter..."
	line_edit_nome.add_theme_font_size_override("font_size", 5)
	line_edit_nome.alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(line_edit_nome)

	lbl_afinidade_nome = Label.new()
	lbl_afinidade_nome.text = "Natureza de Nen: Selada"
	lbl_afinidade_nome.add_theme_font_size_override("font_size", 5)
	lbl_afinidade_nome.add_theme_color_override("font_color", Color(1, 0.85, 0.2, 1))
	lbl_afinidade_nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(lbl_afinidade_nome)

	lbl_afinidade_desc = Label.new()
	lbl_afinidade_desc.text = "Estilo, cor dos olhos, cabelo e roupa separados. Perfil de personalidade vem em seguida; afinidade natal só no Teste da Água (Wing)."
	lbl_afinidade_desc.add_theme_font_size_override("font_size", 4)
	lbl_afinidade_desc.autowrap_mode = TextServer.AUTOWRAP_WORD
	lbl_afinidade_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(lbl_afinidade_desc)

	lbl_peca_cabelo = _criar_linha_ciclo(vbox, "Cabelo", func(): _ciclo_peca("hair", -1), func(): _ciclo_peca("hair", 1))
	lbl_peca_olhos = _criar_linha_ciclo(vbox, "Olhos", func(): _ciclo_peca("eyes", -1), func(): _ciclo_peca("eyes", 1))
	lbl_peca_camisa = _criar_linha_ciclo(vbox, "Camisa", func(): _ciclo_peca("shirt", -1), func(): _ciclo_peca("shirt", 1))
	lbl_peca_calca = _criar_linha_ciclo(vbox, "Calça", func(): _ciclo_peca("pants", -1), func(): _ciclo_peca("pants", 1))
	lbl_peca_acessorio = _criar_linha_ciclo(vbox, "Acessório", func(): _ciclo_peca("acc", -1), func(): _ciclo_peca("acc", 1))

	var hbox_custom := HBoxContainer.new()
	hbox_custom.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox_custom.add_theme_constant_override("separation", 4)
	vbox.add_child(hbox_custom)

	picker_pele = _criar_picker_cor(hbox_custom, "Pele", Color(1.0, 0.88, 0.76, 1.0))
	picker_cabelo = _criar_picker_cor(hbox_custom, "Cabelo", Color(0.15, 0.15, 0.15, 1.0))
	picker_olhos = _criar_picker_cor(hbox_custom, "Olhos", Color(0.15, 0.45, 0.85, 1.0))
	picker_roupa = _criar_picker_cor(hbox_custom, "Camisa", Color(0.2, 0.6, 0.3, 1.0))
	picker_calca = _criar_picker_cor(hbox_custom, "Calça", Color(0.15, 0.45, 0.2, 1.0))

	var presets := HBoxContainer.new()
	presets.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(presets)
	for p in ["GON", "KILLUA", "KURAPIKA", "LEORIO", "HISOKA"]:
		var b := Button.new()
		b.text = p.capitalize()
		b.add_theme_font_size_override("font_size", 5)
		var pname: String = str(p)
		b.pressed.connect(func(): _aplicar_preset_criacao(pname))
		presets.add_child(b)

	var hbox_btns := HBoxContainer.new()
	vbox.add_child(hbox_btns)

	var btn_cancelar := Button.new()
	btn_cancelar.text = "Cancelar"
	btn_cancelar.add_theme_font_size_override("font_size", 5)
	btn_cancelar.pressed.connect(func():
		panel_criacao.visible = false
		if GameManager != null:
			GameManager.set_flow_state(GameManager.GameFlowState.SAVE_SELECT)
			GameManager.change_state(GameManager.GameState.MAIN_MENU)
	)
	hbox_btns.add_child(btn_cancelar)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox_btns.add_child(spacer)

	var btn_confirmar := Button.new()
	btn_confirmar.text = "PRÓXIMO: PERFIL →"
	btn_confirmar.add_theme_font_size_override("font_size", 5)
	btn_confirmar.pressed.connect(_abrir_questionario_personalidade)
	hbox_btns.add_child(btn_confirmar)

	_reset_draft_appearance()


func _criar_linha_ciclo(parent: VBoxContainer, titulo: String, on_prev: Callable, on_next: Callable) -> Label:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	parent.add_child(row)

	var btn_prev := Button.new()
	btn_prev.text = "<"
	btn_prev.custom_minimum_size = Vector2(18, 14)
	btn_prev.add_theme_font_size_override("font_size", 5)
	btn_prev.pressed.connect(on_prev)
	row.add_child(btn_prev)

	var lbl := Label.new()
	lbl.text = "%s: —" % titulo
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 5)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(lbl)

	var btn_next := Button.new()
	btn_next.text = ">"
	btn_next.custom_minimum_size = Vector2(18, 14)
	btn_next.add_theme_font_size_override("font_size", 5)
	btn_next.pressed.connect(on_next)
	row.add_child(btn_next)
	return lbl


func _criar_picker_cor(parent: HBoxContainer, titulo: String, cor_inicial: Color) -> ColorPickerButton:
	var lbl := Label.new()
	lbl.text = titulo
	lbl.add_theme_font_size_override("font_size", 4)
	parent.add_child(lbl)
	var picker := ColorPickerButton.new()
	picker.custom_minimum_size = Vector2(18, 12)
	picker.color = cor_inicial
	picker.color_changed.connect(_on_cor_preview_changed)
	parent.add_child(picker)
	return picker


func _aplicar_cores_pickers_do_draft() -> void:
	if draft_appearance == null:
		return
	if picker_cabelo != null:
		picker_cabelo.color = draft_appearance.hair_color
	if picker_roupa != null:
		picker_roupa.color = draft_appearance.shirt_color
	if picker_calca != null:
		picker_calca.color = draft_appearance.pants_color
	if picker_olhos != null:
		picker_olhos.color = draft_appearance.eyes_color
	if picker_pele != null:
		picker_pele.color = draft_appearance.skin_tone


func _reset_draft_appearance() -> void:
	draft_appearance = CharacterAssetDatabase.obter_preset("GON") as CharacterAppearance
	idx_hair = 0
	idx_eyes = 0
	idx_shirt = 0
	idx_pants = 0
	idx_acc = 0
	idx_skin = 0
	_aplicar_cores_pickers_do_draft()
	_sincronizar_preview()


func _aplicar_preset_criacao(nome: String) -> void:
	draft_appearance = CharacterAssetDatabase.obter_preset(nome) as CharacterAppearance
	if draft_appearance == null:
		return
	_aplicar_cores_pickers_do_draft()
	if preview_renderer != null:
		preview_renderer.set_direction(0) # DOWN
		preview_renderer.play_animation("idle")
	_sincronizar_preview()


func _ciclo_peca(tipo: String, delta: int) -> void:
	if draft_appearance == null:
		_reset_draft_appearance()
	match tipo:
		"hair":
			idx_hair = (idx_hair + delta + CharacterAssetDatabase.HAIR_STYLES.size()) % CharacterAssetDatabase.HAIR_STYLES.size()
			var h = CharacterAssetDatabase.HAIR_STYLES[idx_hair]
			draft_appearance.hair_id = h["id"]
			draft_appearance.hair_color = h.get("color", draft_appearance.hair_color)
			picker_cabelo.color = draft_appearance.hair_color
		"eyes":
			idx_eyes = (idx_eyes + delta + CharacterAssetDatabase.EYE_STYLES.size()) % CharacterAssetDatabase.EYE_STYLES.size()
			var e = CharacterAssetDatabase.EYE_STYLES[idx_eyes]
			draft_appearance.eyes_id = e["id"]
			draft_appearance.eyes_color = e.get("color", draft_appearance.eyes_color)
			picker_olhos.color = draft_appearance.eyes_color
		"shirt":
			idx_shirt = (idx_shirt + delta + CharacterAssetDatabase.SHIRT_STYLES.size()) % CharacterAssetDatabase.SHIRT_STYLES.size()
			var s = CharacterAssetDatabase.SHIRT_STYLES[idx_shirt]
			draft_appearance.shirt_id = s["id"]
			draft_appearance.shirt_color = s.get("color", draft_appearance.shirt_color)
			picker_roupa.color = draft_appearance.shirt_color
		"pants":
			idx_pants = (idx_pants + delta + CharacterAssetDatabase.PANTS_STYLES.size()) % CharacterAssetDatabase.PANTS_STYLES.size()
			var p = CharacterAssetDatabase.PANTS_STYLES[idx_pants]
			draft_appearance.pants_id = p["id"]
			draft_appearance.pants_color = p.get("color", draft_appearance.pants_color)
			picker_calca.color = draft_appearance.pants_color
		"acc":
			idx_acc = (idx_acc + delta + CharacterAssetDatabase.ACCESSORY_STYLES.size()) % CharacterAssetDatabase.ACCESSORY_STYLES.size()
			var a = CharacterAssetDatabase.ACCESSORY_STYLES[idx_acc]
			draft_appearance.accessory_id = a["id"]
			draft_appearance.accessory_color = a.get("color", Color.WHITE)
	_sincronizar_preview()


func _on_cor_preview_changed(_c: Color = Color.WHITE) -> void:
	if draft_appearance == null:
		return
	draft_appearance.hair_color = picker_cabelo.color
	draft_appearance.shirt_color = picker_roupa.color
	draft_appearance.pants_color = picker_calca.color if picker_calca != null else picker_roupa.color.darkened(0.12)
	draft_appearance.eyes_color = picker_olhos.color if picker_olhos != null else draft_appearance.eyes_color
	draft_appearance.skin_tone = picker_pele.color
	_sincronizar_preview()


func _sincronizar_preview() -> void:
	if draft_appearance == null or preview_renderer == null:
		return
	if preview_renderer.has_method("set_appearance"):
		preview_renderer.set_appearance(draft_appearance)
	if lbl_peca_cabelo != null:
		lbl_peca_cabelo.text = "Cabelo: %s" % _nome_peca(CharacterAssetDatabase.HAIR_STYLES, draft_appearance.hair_id)
	if lbl_peca_olhos != null:
		lbl_peca_olhos.text = "Olhos: %s" % _nome_peca(CharacterAssetDatabase.EYE_STYLES, draft_appearance.eyes_id)
	if lbl_peca_camisa != null:
		lbl_peca_camisa.text = "Camisa: %s" % _nome_peca(CharacterAssetDatabase.SHIRT_STYLES, draft_appearance.shirt_id)
	if lbl_peca_calca != null:
		lbl_peca_calca.text = "Calça: %s" % _nome_peca(CharacterAssetDatabase.PANTS_STYLES, draft_appearance.pants_id)
	if lbl_peca_acessorio != null:
		lbl_peca_acessorio.text = "Acessório: %s" % _nome_peca(CharacterAssetDatabase.ACCESSORY_STYLES, draft_appearance.accessory_id)
	if lbl_preview_hint != null and preview_renderer.has_method("obter_resumo_visual"):
		lbl_preview_hint.text = preview_renderer.obter_resumo_visual()


func _nome_peca(lista: Array, id: String) -> String:
	for item in lista:
		if str(item.get("id", "")) == id:
			return str(item.get("name", id))
	return id


func _preview_girar() -> void:
	if preview_renderer == null:
		return
	var d = int(preview_renderer.current_direction)
	preview_renderer.set_direction((d + 1) % 4)


func _preview_toggle_anim() -> void:
	if preview_renderer == null:
		return
	if preview_renderer.current_animation == "idle":
		preview_renderer.play_animation("walk")
	else:
		preview_renderer.play_animation("idle")


func _atualizar_slots() -> void:
	for child in panel_slots.get_children():
		child.queue_free()
		
	for slot_idx in range(1, 4):
		var resumo: Dictionary = SaveManager.obter_resumo_slot(slot_idx)
		var panel := PanelContainer.new()
		panel.custom_minimum_size = Vector2(0, 42)
		panel.add_theme_stylebox_override("panel", HunterUIStyle.criar_style_card_interno(HunterUIStyle.COLOR_BORDER_GOLD if resumo["existe"] else HunterUIStyle.COLOR_BORDER_SUBTLE, 3))
		
		var margin := MarginContainer.new()
		margin.add_theme_constant_override("margin_left", 6)
		margin.add_theme_constant_override("margin_top", 4)
		margin.add_theme_constant_override("margin_right", 6)
		margin.add_theme_constant_override("margin_bottom", 4)
		panel.add_child(margin)
		
		var hbox := HBoxContainer.new()
		margin.add_child(hbox)
		
		var lbl_slot_num := Label.new()
		lbl_slot_num.text = "[SLOT %d]" % slot_idx
		lbl_slot_num.add_theme_font_size_override("font_size", 5)
		lbl_slot_num.add_theme_color_override("font_color", HunterUIStyle.COLOR_AURA_CYAN)
		hbox.add_child(lbl_slot_num)
		
		var spacer := Control.new()
		spacer.custom_minimum_size = Vector2(10, 0)
		hbox.add_child(spacer)
		
		if resumo["existe"]:
			var info_vbox := VBoxContainer.new()
			info_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hbox.add_child(info_vbox)
			
			var lbl_nome := Label.new()
			var af_label := "Aura Oculta"
			if bool(resumo.get("nen_affinity_revealed", false)):
				af_label = NenAffinityData.obter_nome_afinidade(resumo["afinidade"])
			lbl_nome.text = "%s (Lv. %d) — %s" % [resumo["nome"], resumo["nivel"], af_label]
			lbl_nome.add_theme_font_size_override("font_size", 5)
			lbl_nome.add_theme_color_override("font_color", HunterUIStyle.COLOR_GOLD_LIGHT)
			info_vbox.add_child(lbl_nome)
			
			var btn_jogar := Button.new()
			btn_jogar.text = "SOLO >"
			btn_jogar.add_theme_font_size_override("font_size", 5)
			HunterUIStyle.aplicar_estilo_botao(btn_jogar, HunterUIStyle.COLOR_BORDER_GREEN)
			btn_jogar.pressed.connect(func(): _jogar_com_slot(slot_idx))
			hbox.add_child(btn_jogar)

			var btn_multi := Button.new()
			btn_multi.text = "MULTIPLAYER >"
			btn_multi.add_theme_font_size_override("font_size", 5)
			HunterUIStyle.aplicar_estilo_botao(btn_multi, HunterUIStyle.COLOR_BORDER_CYAN)
			btn_multi.pressed.connect(func(): _jogar_multiplayer_com_slot(slot_idx))
			hbox.add_child(btn_multi)

			var btn_del := Button.new()
			btn_del.text = "Deletar"
			btn_del.add_theme_font_size_override("font_size", 5)
			HunterUIStyle.aplicar_estilo_botao(btn_del, Color(0.9, 0.3, 0.3, 0.9))
			btn_del.pressed.connect(func():
				SaveManager.deletar_save(slot_idx)
				_atualizar_slots()
			)
			hbox.add_child(btn_del)
		else:
			var lbl_vazio := Label.new()
			lbl_vazio.text = "--- Slot Vazio ---"
			lbl_vazio.add_theme_font_size_override("font_size", 5)
			lbl_vazio.add_theme_color_override("font_color", HunterUIStyle.COLOR_TEXT_MUTED)
			lbl_vazio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hbox.add_child(lbl_vazio)
			
			var btn_criar := Button.new()
			btn_criar.text = "+ Criar Personagem"
			btn_criar.add_theme_font_size_override("font_size", 5)
			HunterUIStyle.aplicar_estilo_botao(btn_criar, HunterUIStyle.COLOR_BORDER_GREEN)
			btn_criar.pressed.connect(func(): _abrir_criacao_para_slot(slot_idx))
			hbox.add_child(btn_criar)
			
		panel_slots.add_child(panel)


func _abrir_criacao_para_slot(slot_idx: int) -> void:
	slot_criacao_atual = slot_idx
	_quiz_feito = false
	_quiz_scores.clear()
	_quiz_seed = ""
	if GameManager != null:
		GameManager.set_flow_state(GameManager.GameFlowState.CHARACTER_CREATION)
		GameManager.change_state(GameManager.GameState.CHARACTER_CREATION)
	line_edit_nome.text = ""
	lbl_afinidade_nome.text = "Natureza de Nen: Selada"
	lbl_afinidade_desc.text = "Escolha peças e cores. O perfil de personalidade vem em seguida; a afinidade natal só revela no Teste da Água (Wing)."
	_reset_draft_appearance()
	panel_criacao.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel_criacao.visible = true
	line_edit_nome.grab_focus()


func _abrir_questionario_personalidade() -> void:
	if quiz_overlay != null and is_instance_valid(quiz_overlay):
		return
	var nome: String = line_edit_nome.text.strip_edges()
	if nome.is_empty():
		nome = "Hunter"
		line_edit_nome.text = nome

	panel_criacao.visible = false
	var quiz_scene = load(NEN_QUIZ_SCENE_PATH)
	if quiz_scene == null:
		push_error("[CharacterSelection] Falha ao carregar NenPersonalityQuizUI")
		panel_criacao.visible = true
		return
	quiz_overlay = quiz_scene.instantiate()
	add_child(quiz_overlay)
	quiz_overlay.configurar(nome)
	quiz_overlay.quiz_concluido.connect(_on_quiz_concluido)
	quiz_overlay.quiz_cancelado.connect(_on_quiz_cancelado)


func _on_quiz_concluido(scores: Dictionary, seed_str: String, _answer_indices: Array) -> void:
	_quiz_scores = scores.duplicate(true)
	_quiz_seed = str(seed_str)
	_quiz_feito = true
	quiz_overlay = null
	_concluir_criacao_personagem()


func _on_quiz_cancelado() -> void:
	quiz_overlay = null
	panel_criacao.visible = true
	line_edit_nome.grab_focus()


func _concluir_criacao_personagem() -> void:
	if _ja_carregando:
		return
	if not _quiz_feito:
		_abrir_questionario_personalidade()
		return
	_ja_carregando = true

	var nome: String = line_edit_nome.text.strip_edges()
	if nome.is_empty():
		nome = "Hunter"
		
	# Inicializar atributos e identidade do novo personagem
	PlayerData.slot_ativo = slot_criacao_atual
	PlayerData.gerar_novo_character_id()
	PlayerData.nome_personagem = nome
	# Placeholder interno — bônus/UI só após revelação no Wing.
	PlayerData.afinidade_nen = NenAffinityData.CategoriaAfinidade.INTENSIFICACAO
	PlayerData.nen_affinity_revealed = false
	if not _quiz_scores.is_empty():
		PlayerData.registrar_questionario_personalidade(_quiz_scores, _quiz_seed, 1)
	else:
		PlayerData.nen_quiz_version = 0
		PlayerData.nen_personality_scores.clear()
		PlayerData.nen_personality_seed = ""
	PlayerData.mapa_atual_salvo = "res://world/lobby.tscn"
	PlayerData.posicao_salva = Vector2.ZERO
	
	if draft_appearance == null:
		_reset_draft_appearance()
	_on_cor_preview_changed()
	draft_appearance.name = nome
	PlayerData.character_colors["cabelo"] = draft_appearance.hair_color
	PlayerData.character_colors["roupa"] = draft_appearance.shirt_color
	PlayerData.character_colors["calca"] = draft_appearance.pants_color
	PlayerData.character_colors["pele"] = draft_appearance.skin_tone
	PlayerData.character_appearance = draft_appearance.to_dict()

	PlayerData.attributes = {
		"vida": 100, "vida_max": 100,
		"forca": 10, "defesa": 10, "velocidade": 10,
		"aura": 0.0, "aura_max": 0.0,
		"nivel_nen": 0, "xp_nen": 0, "nivel": 1, "gold": 100
	}
	PlayerData.quest_states.clear()
	PlayerData.inventory.clear()
	PlayerData.hatsu_criados.clear()
	PlayerData.hatsu_slots = [-1, -1, -1, -1]
	PlayerData.despertou_nen = false
	PlayerData.hatsu_desbloqueado = false
	PlayerData.besta_nen_desbloqueada = false
	PlayerData.besta_nen_equipada = null
	
	# Sem bônus de afinidade até o Teste da Água
	PlayerData.recalcular_todos_atributos()
	
	print("[CHARACTER]")
	print("  Novo Personagem Criado: ", nome, " | ID: ", PlayerData.character_id, " | Slot: ", slot_criacao_atual)
	print("  Perfil Nen selado (seed=%s)" % ("sim" if not PlayerData.nen_personality_seed.is_empty() else "não"))

	# Salvar no slot correspondente
	SaveManager.salvar_jogo(slot_criacao_atual)
	PlayerData.is_character_ready = true
	if GameManager != null:
		GameManager.set_flow_state(GameManager.GameFlowState.CHARACTER_CONFIRMATION)
	
	var input_ctx = get_node_or_null("/root/InputContextManager")
	if input_ctx != null:
		input_ctx.set_context("GAMEPLAY")
		
	personagem_selecionado.emit()
	var trans = get_node_or_null("/root/SceneTransition")
	if trans != null and trans.has_method("mudar_cena"):
		trans.mudar_cena("res://world/lobby.tscn", "Capital dos Caçadores", "Hunter Plaza — Hub Central")
	else:
		get_tree().change_scene_to_file("res://world/lobby.tscn")


func _jogar_com_slot(slot_idx: int) -> void:
	if _ja_carregando:
		return
	_ja_carregando = true

	print("============================================================")
	print("[CHARACTER]")
	print("  Selected Slot: ", slot_idx)
	print("[CHARACTER]")
	print("  Loading character...")

	if GameManager != null:
		GameManager.set_flow_state(GameManager.GameFlowState.LOADING_SAVE)

	var sucesso: bool = SaveManager.carregar_jogo(slot_idx)

	if not sucesso:
		_ja_carregando = false
		print("[ERROR]")
		print("  Character load failed: Arquivo de save ausente ou corrompido.")
		if EventBus != null and EventBus.has_signal("toast_requested"):
			EventBus.emit_toast("Não foi possível carregar este personagem.\nSeu progresso não foi apagado. Tente novamente.", Color(1.0, 0.4, 0.4))
		if GameManager != null:
			GameManager.set_flow_state(GameManager.GameFlowState.SAVE_SELECT)
			GameManager.change_state(GameManager.GameState.MAIN_MENU)
		return

	print("[SAVE]")
	print("  Character found: true")
	print("[SAVE]")
	print("  Character valid: true")
	print("[PLAYER]")
	print("  PlayerData loaded: true | ID: ", PlayerData.character_id, " | Nome: ", PlayerData.nome_personagem, " | Lvl: ", PlayerData.attributes.get("nivel", 1))

	PlayerData.is_character_ready = true
	if GameManager != null:
		GameManager.set_flow_state(GameManager.GameFlowState.SAVE_LOADED)

	var input_ctx = get_node_or_null("/root/InputContextManager")
	if input_ctx != null:
		input_ctx.set_context("GAMEPLAY")

	personagem_selecionado.emit()

	var mapa_alvo: String = PlayerData.mapa_atual_salvo
	if not SaveManager.is_valid_world_map(mapa_alvo):
		mapa_alvo = "res://world/lobby.tscn"
		PlayerData.mapa_atual_salvo = mapa_alvo

	print("[WORLD]")
	print("  Loading world: ", mapa_alvo)
	print("[WORLD]")
	print("  Spawn valid: true (Pos: ", PlayerData.posicao_salva, ")")
	print("[SCENE]")
	print("  Transitioning to world...")
	print("============================================================")

	var trans = get_node_or_null("/root/SceneTransition")
	if trans != null and trans.has_method("mudar_cena"):
		trans.mudar_cena(mapa_alvo)
	else:
		get_tree().change_scene_to_file(mapa_alvo)


func _jogar_multiplayer_com_slot(slot_idx: int) -> void:
	if _ja_carregando:
		return
	_ja_carregando = true

	print("[CHARACTER] Carregando personagem para Multiplayer LAN (Slot %d)..." % slot_idx)
	var sucesso: bool = SaveManager.carregar_jogo(slot_idx)
	if not sucesso:
		_ja_carregando = false
		if EventBus != null and EventBus.has_signal("toast_requested"):
			EventBus.emit_toast("Erro ao carregar personagem para o multiplayer.", Color(1.0, 0.4, 0.4))
		return

	PlayerData.is_character_ready = true
	get_tree().change_scene_to_file("res://ui/multiplayer/MultiplayerMenuUI.tscn")


func _gerar_save_teste_lvl100() -> void:
	PlayerData.slot_ativo = 3
	PlayerData.gerar_novo_character_id()
	PlayerData.nome_personagem = "Hunter Supremo (Lvl 100)"
	PlayerData.afinidade_nen = NenAffinityData.CategoriaAfinidade.ESPECIALIZACAO
	PlayerData.nen_affinity_revealed = true
	PlayerData.dificuldade = PlayerData.Dificuldade.NORMAL
	PlayerData.potencial = 1.0
	PlayerData.reputacao_hunter = 99999
	PlayerData.arco_atual = 9
	PlayerData.etapa_quest_arco = 1
	PlayerData.max_arco_desbloqueado = 9
	PlayerData.modo_historia_concluido = true
	PlayerData.parallel_quests_concluidas = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
	PlayerData.mapa_atual_salvo = "res://world/lobby.tscn"
	PlayerData.posicao_salva = Vector2.ZERO
	
	PlayerData.character_colors["cabelo"] = Color(1.0, 0.85, 0.2, 1.0)
	PlayerData.character_colors["roupa"] = Color(0.12, 0.56, 1.0, 1.0)
	
	PlayerData.inventory = {
		"item_licenca_hunter": 1,
		"potion_hp_grande": 99,
		"potion_aura_grande": 99,
		"cristal_aura": 50,
		"cartao_greed_island_001": 1,
		"reliquia_imperial_kakin": 10,
		"essencia_continente_negro": 10,
		"elixir_deus_nen": 10
	}
	
	# Elevar e configurar personagem com pipeline canônica
	PlayerData.debug_create_level_100_hunter(true)
	
	SaveManager.salvar_jogo(3)
	_atualizar_slots()