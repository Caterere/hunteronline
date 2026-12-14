extends Node

# ============================================================
# Hunter Menu + HUD theme HXH (grafite / licença / associação)
# godot --headless --path . res://scratch/test_hunter_menu_hud_theme_suite.tscn
# ============================================================

const HunterMenuUIScript = preload("res://ui/HunterMenu/HunterMenuUI.gd")

var _passed: int = 0
var _failed: int = 0


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  PASS: ", msg)
	else:
		_failed += 1
		print("  FAIL: ", msg)


func _ready() -> void:
	print("\n========== TEST HUNTER MENU HUD THEME ==========")
	await get_tree().process_frame
	_test_theme_resource()
	_test_palette_hxh()
	await _test_menu_license_and_associacao()
	_test_bestiary_tracking()
	_test_affinity_copy()

	print("========== RESULTADO: %d ok / %d fail ==========" % [_passed, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func _test_theme_resource() -> void:
	print("\n[1] hunter_theme.tres")
	_assert(ResourceLoader.exists("res://ui/theme/hunter_theme.tres"), "arquivo existe")
	var theme: Theme = HunterUIStyle.obter_hunter_theme()
	_assert(theme != null, "obter_hunter_theme()")
	_assert(theme != null, "theme carregável")


func _test_palette_hxh() -> void:
	print("\n[2] Paleta grafite / esmeralda / ouro")
	_assert(HunterUIStyle.COLOR_HX_GRAPHITE.is_equal_approx(Color.html("#11151C")), "grafite #11151C")
	_assert(HunterUIStyle.COLOR_HX_EMERALD.is_equal_approx(Color.html("#2EC4B6")), "esmeralda #2EC4B6")
	_assert(HunterUIStyle.COLOR_HX_GOLD.is_equal_approx(Color.html("#E9C46A")), "ouro #E9C46A")
	var panel: StyleBoxFlat = HunterUIStyle.criar_style_painel_hxh()
	_assert(panel.bg_color.r < 0.1 and panel.bg_color.b < 0.15, "painel grafite escuro")
	_assert(panel.border_color.is_equal_approx(HunterUIStyle.COLOR_HX_GOLD), "borda ouro")


func _test_menu_license_and_associacao() -> void:
	print("\n[3] Abas Licença Hunter + Site Associação + Tween")
	var hm: HunterMenuUI = HunterMenuUIScript.new()
	add_child(hm)
	await get_tree().process_frame
	hm.abrir()
	_assert(hm.visible, "menu aberto")
	_assert(hm.panel_main != null and hm.panel_main.theme != null, "theme no panel_main")
	_assert(hm.OPEN_TWEEN_SEC > 0.1, "OPEN_TWEEN_SEC")

	var idx_lic: int = hm.obter_indice_aba("Licença")
	var idx_lic2: int = hm.obter_indice_aba("Licença Hunter")
	_assert(idx_lic == idx_lic2, "alias Licença → Licença Hunter")
	hm.definir_aba_ativa(idx_lic)
	await get_tree().process_frame
	_assert(hm.license_host != null and hm.license_host.get_child_count() > 0, "cartão licença montado")

	var idx_ass: int = hm.obter_indice_aba("Site Associação")
	_assert(idx_ass > 0, "aba Associação existe")
	hm.definir_aba_ativa(idx_ass)
	await get_tree().process_frame
	_assert(hm.associacao_host != null and hm.associacao_host.get_child_count() >= 3, "sagas+contratos+bestiário")

	var tab_n: int = hm.tab_container.get_tab_count()
	_assert(tab_n >= 10, "10 abas (got %d)" % tab_n)
	hm.queue_free()


func _test_bestiary_tracking() -> void:
	print("\n[4] Bestiário — CollectionManager kills")
	_assert(CollectionManager != null, "CollectionManager")
	_assert(CollectionManager.has_method("registrar_derrota_inimigo"), "registrar_derrota_inimigo")
	CollectionManager.registrar_derrota_inimigo("slime")
	CollectionManager.registrar_derrota_inimigo("slime")
	_assert(CollectionManager.has_discovered("enemies", "slime"), "slime no códex enemies")
	_assert(CollectionManager.obter_kills_inimigo("slime") >= 2, "kills slime >= 2")
	var ordered: Array = CollectionManager.obter_bestiario_ordenado()
	_assert(not ordered.is_empty(), "bestiário ordenado não vazio")


func _test_affinity_copy() -> void:
	print("\n[5] Texto afinidade selada")
	var revealed_before: bool = PlayerData.nen_affinity_revealed if PlayerData != null else false
	if PlayerData != null:
		PlayerData.nen_affinity_revealed = false
	var hm2: HunterMenuUI = HunterMenuUIScript.new()
	var txt: String = hm2._texto_afinidade_licenca()
	_assert(txt.contains("Desconhecida"), "copia Desconhecida")
	_assert(txt.contains("Teste da Água"), "copia Teste da Água")
	if PlayerData != null:
		PlayerData.nen_affinity_revealed = revealed_before
	hm2.free()
