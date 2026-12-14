extends NPC

# ============================================================
# HUNTER ONLINE - NPC: BISCUIT KRUEGER (ARCO 5 — GREED ISLAND)
# ============================================================
#
# Mestra de Hatsu de Shingen-ryu.
# Desbloqueia e gerencia a criação de Hatsu para o jogador
# exclusivamente após a conclusão da Saga de Greed Island.
# Em GI mid-arc, libera Ko/Shu/Ken/Ryu sob pressão (StoryNenGate).
#
# ============================================================

const StoryNenGateScript = preload("res://scripts/story/StoryNenGate.gd")
const StoryCutsceneManagerScript = preload("res://scripts/cutscenes/StoryCutsceneManager.gd")
const ProgressionSystemsPrimerScript = preload("res://scripts/story/ProgressionSystemsPrimer.gd")

@export var quest: Quest

var modal_menu: CanvasLayer = null


func _ready() -> void:
	super()
	npc_name = "Biscuit"
	if quest == null:
		quest = load("res://data/quests/arco5_treino_biscuit.tres") as Quest


func _on_interacted(_player: CharacterBody2D) -> void:
	if QuestSystem != null and QuestSystem.has_method("register_npc_visit"):
		QuestSystem.register_npc_visit(&"biscuit")

	var visual_dialogue = get_tree().get_first_node_in_group("visual_dialogue_ui")
	var arco := int(PlayerData.arco_atual) if PlayerData != null else 0
	var etapa := int(PlayerData.etapa_quest_arco) if PlayerData != null else 0

	# CASO 0: Treino sob pressão em Greed Island (etapas 7–11)
	if arco == 5 and etapa >= 7 and etapa <= 11 and PlayerData != null and PlayerData.despertou_nen:
		_tratar_treino_gi(etapa, visual_dialogue)
		return

	# CASO 1: Jogador ainda nem despertou Nen
	if PlayerData == null or not PlayerData.despertou_nen:
		if visual_dialogue != null:
			visual_dialogue.exibir_sequencia_falas([
				{"falante": "Biscuit Krueger", "texto": "Ora ora! Vejo que você ainda nem despertou seus nós de Nen!"},
				{"falante": "Biscuit Krueger", "texto": "🔒 REQUISITO: Vá falar primeiro com o Mestre Wing na Arena Celestial para realizar o Teste da Água e aprender os fundamentos (Ten e Ren) antes de vir treinar comigo!"}
			])
		return

	# CASO 2: Slot 1 (Hatsu Inicial) deve vir do Wing / Arena
	var slot1_ok: bool = false
	if HatsuProgressionManager != null:
		slot1_ok = HatsuProgressionManager.is_slot_unlocked(1)
	else:
		slot1_ok = PlayerData.hatsu_creation_unlocked or PlayerData.hatsu_desbloqueado

	if not slot1_ok:
		if visual_dialogue != null:
			visual_dialogue.exibir_sequencia_falas([
				{"falante": "Biscuit Krueger", "texto": "Você ainda não forjou o Hatsu Inicial com o Wing!"},
				{"falante": "Biscuit Krueger", "texto": "🔒 Vá à Arena Celestial, complete o pacote Nen do Mestre Wing e forje Slot 1. Depois eu libero Slot 2 e votos avançados."}
			])
		return

	# CASO 3: Slot 2 + votos avançados — marco Greed Island / Biscuit
	var slot2_ok: bool = HatsuProgressionManager != null and HatsuProgressionManager.is_slot_unlocked(2)
	if not slot2_ok:
		var pode_slot2: bool = false
		if HatsuProgressionManager != null:
			var check2: Dictionary = HatsuProgressionManager.can_unlock_slot(2)
			pode_slot2 = bool(check2.get("can_unlock", false))
		else:
			pode_slot2 = PlayerData.is_greed_island_concluida()

		if not pode_slot2:
			if visual_dialogue != null:
				visual_dialogue.exibir_sequencia_falas([
					{"falante": "Biscuit Krueger", "texto": "Seu Hatsu Inicial existe — ótimo. Agora falta lapidar."},
					{"falante": "Biscuit Krueger", "texto": "🔒 Complete Greed Island (Arco 5). Aí eu libero o Slot 2 e os votos/restrições avançadas."}
				])
			return

		if HatsuProgressionManager != null:
			HatsuProgressionManager.unlock_slot(2)
		if PlayerData != null and PlayerData.has_method("desbloquear_hatsu_avancado_biscuit"):
			PlayerData.desbloquear_hatsu_avancado_biscuit()

		if TutorialManager != null and TutorialManager.has_method("disparar_tutorial_contextual"):
			TutorialManager.disparar_tutorial_contextual("hatsu_desbloqueio")

		StoryCutsceneManagerScript.executar_biscuit_forja_hatsu(get_tree(), func():
			_abrir_menu_interacao()
		)
		return

	_abrir_menu_interacao()


func _tratar_treino_gi(etapa: int, visual_dialogue: Node) -> void:
	StoryNenGateScript.garantir_pacote_biscuit(get_tree(), etapa)
	var falas: Array[Dictionary] = []
	match etapa:
		7:
			StoryNenGateScript.concluir_treino_marco(get_tree(), "ko_basico_biscuit")
			falas = [
				{"falante": "Biscuit Krueger", "texto": "Chega perto. Ko vai doer — e eu preciso que você entenda por quê antes de quebrar a rocha."},
				{"falante": "Biscuit Krueger", "texto": "Depois do que eu te falar: posto do desfiladeiro com Gyo, então a pedra. [G]"},
			]
			_exibir_e_cutscene(falas, visual_dialogue)
			return
		9:
			falas = [
				{"falante": "Biscuit Krueger", "texto": "Shu é intimidade com a arma: aura nela, corpo em silêncio. Eu confio que você aguenta o contraste."},
				{"falante": "Biscuit Krueger", "texto": "Colinas furtivas. Aura acesa = monstro em cima de você. [Z]"},
			]
		10:
			falas = [
				{"falante": "Biscuit Krueger", "texto": "Ken é Ren no corpo inteiro — blindagem passiva. Se cair no meio da leitura, você morre — e eu não enterro aluno preguiçoso."},
				{"falante": "Biscuit Krueger", "texto": "[G] no rastro Trace. A árvore segura o Ken; você segura a disciplina."},
			]
		11:
			falas = [
				{"falante": "Biscuit Krueger", "texto": "Ryu é conversa com a própria aura: 70/30, 80/20 — sob pergunta, sem mentir pro corpo."},
				{"falante": "Biscuit Krueger", "texto": "Quiz das 100 Cartas. Errar a proporção custa o round. [G]"},
			]
		_:
			falas = [
				{"falante": "Biscuit Krueger", "texto": "Um exercício de cada vez. GPS marca o próximo — sem pular."},
			]
	if visual_dialogue != null and visual_dialogue.has_method("exibir_sequencia_falas"):
		visual_dialogue.exibir_sequencia_falas(falas)
	else:
		_abrir_menu_interacao()


func _exibir_e_cutscene(falas: Array[Dictionary], visual_dialogue: Node) -> void:
	if visual_dialogue != null and visual_dialogue.has_method("exibir_sequencia_falas"):
		visual_dialogue.exibir_sequencia_falas(falas)
		if visual_dialogue.has_signal("dialogo_concluido"):
			visual_dialogue.dialogo_concluido.connect(func():
				StoryCutsceneManagerScript.executar_biscuit_pressao_ko(get_tree())
			, CONNECT_ONE_SHOT)
	else:
		StoryCutsceneManagerScript.executar_biscuit_pressao_ko(get_tree())


func _abrir_menu_interacao() -> void:
	if modal_menu != null and is_instance_valid(modal_menu):
		modal_menu.queue_free()

	modal_menu = CanvasLayer.new()
	modal_menu.layer = 25
	modal_menu.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(modal_menu)
	if get_tree() != null:
		get_tree().paused = true

	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.7)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_menu.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_menu.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(280, 190)
	panel.add_theme_stylebox_override("panel", HunterUIStyle.criar_style_painel_principal(HunterUIStyle.COLOR_BORDER_GOLD, 4))
	center.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_bottom", 8)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 5)
	margin.add_child(vbox)

	# Cabeçalho
	var lbl_titulo := Label.new()
	lbl_titulo.text = "🥋 BISCUIT KRUEGER — MESTRA DE NEN"
	lbl_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_titulo.add_theme_font_size_override("font_size", 10)
	lbl_titulo.add_theme_color_override("font_color", HunterUIStyle.COLOR_GOLD_LIGHT)
	lbl_titulo.add_theme_color_override("font_shadow_color", Color.BLACK)
	vbox.add_child(lbl_titulo)

	var lbl_sub := Label.new()
	lbl_sub.text = "Mestra de Shingen-ryu (Greed Island)"
	lbl_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_sub.add_theme_font_size_override("font_size", 8)
	lbl_sub.add_theme_color_override("font_color", HunterUIStyle.COLOR_AURA_CYAN)
	vbox.add_child(lbl_sub)

	var sep := HSeparator.new()
	sep.modulate = HunterUIStyle.COLOR_BORDER_SUBTLE
	vbox.add_child(sep)

	# Botões de Opção
	_criar_botao("💬 Conversar (Hatsu · Votos · Combate)", vbox, _on_opcao_conversar)
	_criar_botao("🥋 Treinar (Fundamentos de Ken & Ryu)", vbox, _on_opcao_treinar)
	_criar_botao("✨ Aprender / Criar Hatsu", vbox, _on_opcao_criar_hatsu)
	_criar_botao("❌ Fechar [ESC]", vbox, _fechar_menu_interacao)


func _criar_botao(texto: String, parent: Node, callback: Callable) -> Button:
	var btn := Button.new()
	btn.text = texto
	btn.add_theme_font_size_override("font_size", 8)
	btn.custom_minimum_size = Vector2(0, 22)
	HunterUIStyle.aplicar_estilo_botao(btn, HunterUIStyle.COLOR_BORDER_GREEN)
	btn.pressed.connect(callback)
	parent.add_child(btn)
	return btn


func _fechar_menu_interacao() -> void:
	if modal_menu != null and is_instance_valid(modal_menu):
		modal_menu.queue_free()
		modal_menu = null
	if get_tree() != null:
		get_tree().paused = false


func _on_opcao_conversar() -> void:
	_fechar_menu_interacao()
	ProgressionSystemsPrimerScript.abrir_menu_guia(
		self,
		func(falas: Array):
			var visual_dialogue = get_tree().get_first_node_in_group("visual_dialogue_ui") if get_tree() != null else null
			if visual_dialogue == null:
				return
			var arr: Array[Dictionary] = []
			for f in falas:
				if f is Dictionary:
					arr.append(f)
			visual_dialogue.exibir_sequencia_falas(arr),
		Callable(),
		"🥋 BISCUIT — TIRA DÚVIDAS",
		"Hatsu · votos · combate · Nen avançado",
		ProgressionSystemsPrimerScript.topicos_biscuit()
	)


func _on_opcao_treinar() -> void:
	_fechar_menu_interacao()
	var ts: TrainingSystem = TrainingSystem.obter_ou_criar(get_tree())
	var visual_dialogue = get_tree().get_first_node_in_group("visual_dialogue_ui") if get_tree() != null else null

	if ts == null:
		if visual_dialogue != null:
			visual_dialogue.exibir_sequencia_falas([
				{"falante": "Biscuit Krueger", "texto": "O dojo ainda não está preparado. Volte em breve!"}
			])
		return

	# Preferência: Ko básico (GI) → Ren → Ko avançado
	var ordem: Array[String] = ["ko_basico_biscuit", "ren_intensificacao", "fluxo_ko"]
	var escolhido: String = ""
	for tid in ordem:
		var check: Dictionary = ts.pode_iniciar_treino(tid)
		if check.get("pode", false):
			escolhido = tid
			break

	if escolhido.is_empty():
		var msgs: Array[Dictionary] = [
			{"falante": "Biscuit Krueger", "texto": "Ken e Ryu são os pilares para sustentar seu Hatsu em combate!"},
		]
		if ts.ja_concluiu_treino("ko_basico_biscuit") and ts.ja_concluiu_treino("ren_intensificacao") and ts.ja_concluiu_treino("fluxo_ko"):
			msgs.append({"falante": "Biscuit Krueger", "texto": "Você já absorveu meus treinos. Continue forjando seu Hatsu e refine na Árvore de Nen [N]!"})
		elif int(PlayerData.attributes.get("nivel", 1)) < 15:
			msgs.append({"falante": "Biscuit Krueger", "texto": "Ko básico já está no desfiladeiro. Ren Explosivo no Nível 15. Corpo fraco, aura fraca!"})
		else:
			msgs.append({"falante": "Biscuit Krueger", "texto": "Pré-requisitos: Ko básico (GI) · Ren Nv.15 · Ko extremo Nv.30."})
		if visual_dialogue != null:
			visual_dialogue.exibir_sequencia_falas(msgs)
		return

	var resultado: Dictionary = ts.executar_sessao_treino(escolhido, get_tree())
	if visual_dialogue != null:
		if resultado.get("sucesso", false):
			visual_dialogue.exibir_sequencia_falas([
				{"falante": "Biscuit Krueger", "texto": "Isso! Sessão dura: %s." % str(resultado.get("treino", ""))},
				{"falante": "Biscuit Krueger", "texto": "Seu corpo mudou de verdade: %s. Não desperdice." % str(resultado.get("recompensa", ""))},
			])
			if escolhido == "ren_intensificacao" and not PlayerData.tem_item(&"pingente_nen"):
				PlayerData.adicionar_item(&"pingente_nen", 1)
				if EventBus != null:
					EventBus.emit_toast("🎁 Biscuit lhe deu: Pingente de Nen!", Color(1.0, 0.85, 0.35))
		else:
			visual_dialogue.exibir_sequencia_falas([
				{"falante": "Biscuit Krueger", "texto": str(resultado.get("mensagem", "Ainda não."))},
			])


func _on_opcao_criar_hatsu() -> void:
	_fechar_menu_interacao()
	var visual_dialogue = get_tree().get_first_node_in_group("visual_dialogue_ui") if get_tree() != null else null
	if visual_dialogue != null:
		visual_dialogue.exibir_sequencia_falas([
			{"falante": "Biscuit Krueger", "texto": "Então você finalmente está pronto para começar a desenvolver seu próprio Hatsu. Vamos forjar sua técnica definitiva!"}
		])
		await visual_dialogue.dialogo_concluido

	_abrir_hatsu_creator()


func _abrir_hatsu_creator() -> void:
	print("[BISCUIT] Opening Hatsu Creator")
	var root_node = get_tree().root if get_tree() != null else null
	var creation_ui: HatsuCreationUI = null

	if root_node != null:
		creation_ui = root_node.get_node_or_null("HatsuCreationUI") as HatsuCreationUI

	if creation_ui == null:
		creation_ui = get_node_or_null("HatsuCreationUI") as HatsuCreationUI

	if creation_ui == null:
		var scn_creation = load("res://ui/Hatsu/HatsuCreationUI.gd")
		if scn_creation:
			creation_ui = scn_creation.new()
			creation_ui.name = "HatsuCreationUI"
			add_child(creation_ui)

	if creation_ui != null and creation_ui.has_method("abrir"):
		creation_ui.abrir()
