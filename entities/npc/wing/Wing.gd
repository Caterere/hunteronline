extends NPC

# ============================================================
# HUNTER ONLINE - NPC: WING (ARCO 3 — ARENA CELESTIAL)
# ============================================================
#
# Mestre de Nen na Arena Celestial.
# Realiza o secreto Teste da Água (Water Divination Test),
# ensina Ten/Ren e oferece sessões do TrainingSystem.
# Guia SSOT: ProgressionSystemsPrimer (nível / Nen / Tree / Hatsu).
#
# ============================================================

const ProgressionSystemsPrimerScript = preload("res://scripts/story/ProgressionSystemsPrimer.gd")
const StoryNenGateScript = preload("res://scripts/story/StoryNenGate.gd")
const StoryCutsceneManagerScript = preload("res://scripts/cutscenes/StoryCutsceneManager.gd")

@export var quest: Quest

var modal_menu: CanvasLayer = null


func _ready() -> void:
	npc_name = "Wing"
	super()


func _on_interacted(_player: CharacterBody2D) -> void:
	print("[Wing] Interagindo com Mestre Wing...")
	var am = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("tocar_bark_mentor"):
		am.tocar_bark_mentor("wing")
	if QuestSystem != null and QuestSystem.has_method("register_npc_visit"):
		QuestSystem.register_npc_visit(&"wing")

	var falas_wing: Array[Dictionary] = []
	var etapa_atual: int = PlayerData.etapa_quest_arco if PlayerData != null else 1
	var arco_atual: int = PlayerData.arco_atual if PlayerData != null else 1

	if arco_atual == 3 and etapa_atual == 10:
		falas_wing.append({"falante": "Mestre Wing", "texto": "Para descobrir qual das 6 categorias de Nen você nasceu com, realizaremos o TESTE DA ÁGUA (Water Divination Test)!"})
		falas_wing.append({"falante": "Mestre Wing", "texto": "Posicione suas mãos ao redor do copo d'água com a folha na mesa logo ao meu lado [E] e libere sua aura!"})
		_exibir_falas(falas_wing)
		return

	elif not PlayerData.despertou_nen and arco_atual < 3:
		# Canon HxH: Nen só após o Exame, com Wing na Arena Celestial — não no Lobby.
		falas_wing.append({"falante": "Mestre Wing", "texto": "Ainda não. Conclua o 287º Exame Hunter primeiro."})
		falas_wing.append({"falante": "Mestre Wing", "texto": "Nen se ensina na Arena Celestial — depois da licença. Vá falar com Elena / Guia da História."})
		_exibir_falas(falas_wing)
		return

	elif not PlayerData.despertou_nen or (arco_atual == 3 and etapa_atual == 11):
		# Revela a afinidade a partir da seed do questionário (90% candidata / 10% Specialist).
		PlayerData.revelar_afinidade_nen()
		var afinidade_nome: String = NenAffinityData.obter_nome_afinidade(PlayerData.afinidade_nen)
		var afinidade_desc: String = NenAffinityData.obter_descricao_afinidade(PlayerData.afinidade_nen)
		var QuizScript = load("res://resource/nen/NenPersonalityQuiz.gd")
		var traco := ""
		if QuizScript != null:
			traco = QuizScript.traco_hisoka(int(PlayerData.afinidade_nen))

		PlayerData.despertou_nen = true
		PlayerData.aplicar_nivel_nen(1)
		PlayerData.aplicar_bonuses_afinidade()
		StoryNenGateScript.garantir_tecnica(get_tree(), &"ten")
		StoryNenGateScript.concluir_treino_marco(get_tree(), "ten_resistencia")

		# Handoff íntimo curto → cutscene aula completa (evita ORDEM seca duplicada)
		if int(PlayerData.afinidade_nen) == NenAffinityData.CategoriaAfinidade.ESPECIALIZACAO:
			falas_wing.append({"falante": "Mestre Wing", "texto": "Hmm… a água não se encaixa em nenhuma das cinco. Sua aura %s — Especialização. Raro demais pra eu fingir surpresa fria." % traco})
		else:
			falas_wing.append({"falante": "Mestre Wing", "texto": "A água reagiu à sua personalidade… %s. Afinidade: %s." % [traco, afinidade_nome.to_upper()]})
		falas_wing.append({"falante": "Mestre Wing", "texto": afinidade_desc})
		falas_wing.append({"falante": "Mestre Wing", "texto": "Agora olha pra mim. Vou te ensinar o que segura o seu corpo vivo no 200º — sem pressa, sem mentira."})
		PlayerData.quest_states["wing_tutorial_progresso"] = 2
		if not PlayerData.tem_item(&"amuleto_forca"):
			PlayerData.adicionar_item(&"amuleto_forca", 1)
		if not PlayerData.tem_item(&"faixa_concentracao"):
			PlayerData.adicionar_item(&"faixa_concentracao", 1)
		if TutorialManager != null and TutorialManager.has_method("disparar_tutorial_contextual"):
			TutorialManager.disparar_tutorial_contextual("nen_despertar")
		if EventBus != null:
			EventBus.emit_toast("🥋 Nen despertado! Afinidade: %s" % afinidade_nome, Color(0.35, 1.0, 0.55))
		if PlayerData != null:
			PlayerData.tutorial_concluido = true
			PlayerData.tour_lobby_concluido = true
		if SaveManager != null:
			SaveManager.salvar_jogo()
		_exibir_falas(falas_wing, func():
			StoryCutsceneManagerScript.executar_wing_principios_nen(get_tree())
		)
		return

	elif arco_atual == 3 and etapa_atual == 12:
		StoryNenGateScript.garantir_pacote_wing(get_tree(), 12)
		StoryNenGateScript.concluir_treino_marco(get_tree(), "ren_basico_wing")
		falas_wing.append({"falante": "Mestre Wing", "texto": "Sinto sua aura ainda escapando pelas pontas dos dedos. Ren enche; Ten segura — no seu corpo, não no meu discurso."})
		falas_wing.append({"falante": "Mestre Wing", "texto": "Inspecione o resíduo no tatame. Sem Gyo, o exercício não conta. [G]"})
		falas_wing.append({"falante": "Mestre Wing", "texto": "Depois: corredor Zetsu → pista Gyo. Eu espero você do outro lado."})
		_exibir_falas(falas_wing, func(): _abrir_menu_treino())
		return

	elif arco_atual == 3 and etapa_atual == 13:
		StoryNenGateScript.garantir_pacote_wing(get_tree(), 13)
		falas_wing.append({"falante": "Mestre Wing", "texto": "Medo de sumir? Zetsu é isso — fechar tudo e confiar que você volta. Respira."})
		falas_wing.append({"falante": "Mestre Wing", "texto": "Corredor ao lado do dojo. Aura acesa = falha. [Z]"})
		_exibir_falas(falas_wing)
		return

	elif arco_atual == 3 and etapa_atual == 14:
		StoryNenGateScript.garantir_pacote_wing(get_tree(), 14)
		_liberar_hatsu_inicial_wing()
		falas_wing.append({"falante": "Mestre Wing", "texto": "Sem Gyo, o mundo mente pra você. Eu não quero que você lute cego — nunca mais."})
		falas_wing.append({"falante": "Mestre Wing", "texto": "Pista do corredor 190. A marca só aparece com foco. [G]"})
		falas_wing.append({"falante": "Mestre Wing", "texto": "Seu Nen já segura um Hatsu Inicial. Abra o forjador [H] — comece simples. Biscuit lapida votos depois."})
		_exibir_falas(falas_wing)
		return

	elif arco_atual == 3 and etapa_atual == 22:
		falas_wing.append({"falante": "Mestre Wing", "texto": "Kastro materializa um clone. O falso não toca o chão direito."})
		falas_wing.append({"falante": "Mestre Wing", "texto": "[G] na poeira dos pés. Depois o golpe — não antes."})
		_exibir_falas(falas_wing)
		return

	_abrir_menu_treino()


func _exibir_falas(falas: Array[Dictionary], ao_fim: Callable = Callable()) -> void:
	var visual_dialogue = get_tree().get_first_node_in_group("visual_dialogue_ui")
	if visual_dialogue != null:
		visual_dialogue.exibir_sequencia_falas(falas)
		if ao_fim.is_valid():
			visual_dialogue.dialogo_concluido.connect(ao_fim, CONNECT_ONE_SHOT)


func _abrir_menu_treino() -> void:
	if modal_menu != null and is_instance_valid(modal_menu):
		modal_menu.queue_free()

	var ts: TrainingSystem = TrainingSystem.obter_ou_criar(get_tree())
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
	panel.custom_minimum_size = Vector2(300, 200)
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

	var lbl_titulo := Label.new()
	lbl_titulo.text = "🥋 MESTRE WING — DOJO"
	lbl_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_titulo.add_theme_font_size_override("font_size", 10)
	lbl_titulo.add_theme_color_override("font_color", HunterUIStyle.COLOR_GOLD_LIGHT)
	vbox.add_child(lbl_titulo)

	var lbl_sub := Label.new()
	lbl_sub.text = "Fundamentos de Nen e condicionamento"
	lbl_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_sub.add_theme_font_size_override("font_size", 8)
	lbl_sub.add_theme_color_override("font_color", HunterUIStyle.COLOR_AURA_CYAN)
	vbox.add_child(lbl_sub)

	var sep := HSeparator.new()
	sep.modulate = HunterUIStyle.COLOR_BORDER_SUBTLE
	vbox.add_child(sep)

	_criar_botao("📖 Guia: Nen · Combate · Votos · Tree", vbox, _on_opcao_guia_progressao)
	_criar_botao("💬 Conselhos rápidos (íntimo)", vbox, _on_opcao_conversar)

	var treinos: Array[String] = []
	if ts != null:
		treinos = ts.listar_treinos_do_instrutor("wing")
	# Sempre oferecer o treino físico do dojo no hub/arena
	if not treinos.has("fortalecimento_fisico"):
		treinos.append("fortalecimento_fisico")

	for treino_id in treinos:
		var dados: Dictionary = TrainingSystem.CATALOGO_TREINOS.get(treino_id, {})
		var nome: String = str(dados.get("nome", treino_id))
		var ja: bool = ts != null and ts.ja_concluiu_treino(treino_id)
		var label_btn: String = ("✅ " if ja else "🥋 ") + nome
		var tid: String = treino_id
		_criar_botao(label_btn, vbox, func(): _iniciar_treino(tid), ja)

	_criar_botao("❌ Fechar [ESC]", vbox, _fechar_menu)


func _criar_botao(texto: String, parent: Node, callback: Callable, disabled: bool = false) -> Button:
	var btn := Button.new()
	btn.text = texto
	btn.disabled = disabled
	btn.add_theme_font_size_override("font_size", 8)
	btn.custom_minimum_size = Vector2(0, 22)
	HunterUIStyle.aplicar_estilo_botao(btn, HunterUIStyle.COLOR_BORDER_GREEN)
	btn.pressed.connect(callback)
	parent.add_child(btn)
	return btn


func _fechar_menu() -> void:
	if modal_menu != null and is_instance_valid(modal_menu):
		modal_menu.queue_free()
		modal_menu = null
	if get_tree() != null:
		get_tree().paused = false


func _on_opcao_guia_progressao() -> void:
	_fechar_menu()
	ProgressionSystemsPrimerScript.abrir_menu_guia(
		self,
		func(falas: Array):
			var arr: Array[Dictionary] = []
			for f in falas:
				if f is Dictionary:
					arr.append(f)
			_exibir_falas(arr),
		Callable(),
		"🥋 MESTRE WING — GUIA",
		"Pergunte tudo: Nen, combate, votos, Constelação, Hatsu"
	)


func _on_opcao_conversar() -> void:
	_fechar_menu()
	_exibir_falas([
		{"falante": "Mestre Wing", "texto": "Eu fico de olho em você. Ativas: [Z] Zetsu, [G] Gyo, [X] En — Zetsu cancela os outros. Passivas na Constelação [TAB]."},
		{"falante": "Mestre Wing", "texto": "Combo leve em três tempos; heavy quebra guarda; punish na janela. Equipe arma em [I] pro Shu."},
		{"falante": "Mestre Wing", "texto": "Dúvida grande? Abra o Guia no menu — combate e votos estão lá. Quando vacilar, volta."},
	])


func _liberar_hatsu_inicial_wing() -> void:
	if StoryManager != null:
		StoryManager.set_story_flag("wing_hatsu_inicial_unlocked", true)
	if PlayerData != null and PlayerData.has_method("desbloquear_hatsu_creator"):
		PlayerData.desbloquear_hatsu_creator()
	elif HatsuProgressionManager != null:
		if HatsuProgressionManager.has_method("force_unlock_slot"):
			HatsuProgressionManager.force_unlock_slot(1)
		else:
			HatsuProgressionManager.unlock_slot(1)
	if EventBus != null and EventBus.has_method("emit_toast"):
		EventBus.emit_toast("🥋 Hatsu Inicial liberado — forje em [H]", Color(0.45, 0.95, 1.0))
	if TutorialManager != null and TutorialManager.has_method("disparar_tutorial_contextual"):
		TutorialManager.disparar_tutorial_contextual("hatsu_inicial_wing")


func _iniciar_treino(treino_id: String) -> void:
	_fechar_menu()
	var ts: TrainingSystem = TrainingSystem.obter_ou_criar(get_tree())
	if ts == null:
		return
	var resultado: Dictionary = ts.executar_sessao_treino(treino_id, get_tree())
	var visual_dialogue = get_tree().get_first_node_in_group("visual_dialogue_ui")
	if visual_dialogue == null:
		return
	if resultado.get("sucesso", false):
		visual_dialogue.exibir_sequencia_falas([
			{"falante": "Mestre Wing", "texto": "Sessão concluída: %s." % str(resultado.get("treino", ""))},
			{"falante": "Mestre Wing", "texto": "Seu corpo reteve o aprendizado: %s. Isso é permanente." % str(resultado.get("recompensa", ""))},
		])
	else:
		visual_dialogue.exibir_sequencia_falas([
			{"falante": "Mestre Wing", "texto": str(resultado.get("mensagem", "Ainda não é hora deste treino."))},
		])
