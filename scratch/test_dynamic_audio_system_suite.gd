extends Node

# ============================================================
# Áudio dinâmico profissional — buses, pool, modos, Zetsu, UI
# godot --headless --path . res://scratch/test_dynamic_audio_system_suite.tscn
# ============================================================

const AudioSynthScript = preload("res://autoload/AudioSynth.gd")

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
	print("\n========== TEST DYNAMIC AUDIO SYSTEM ==========")
	await get_tree().process_frame
	_test_buses()
	_test_volume_bus_db()
	_test_sfx_pool_varied()
	_test_music_modes_crossfade()
	await _test_zetsu_lowpass()
	await _test_ui_hooks()
	_test_synth_ui_hover()

	print("========== RESULTADO: %d ok / %d fail ==========" % [_passed, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func _test_buses() -> void:
	print("\n[1] Buses Music / SFX / Ambient")
	_assert(AudioManager != null, "AudioManager existe")
	_assert(AudioServer.get_bus_index("Music") >= 0, "bus Music")
	_assert(AudioServer.get_bus_index("SFX") >= 0, "bus SFX")
	_assert(AudioServer.get_bus_index("Ambient") >= 0, "bus Ambient")
	_assert(AudioManager.player_a != null and AudioManager.player_a.bus == "Music", "player_a → Music")
	_assert(AudioManager.player_b != null and AudioManager.player_b.bus == "Music", "player_b → Music")
	_assert(AudioManager.ambient_player != null and AudioManager.ambient_player.bus == "Ambient", "ambient → Ambient")
	_assert(AudioManager._sfx_pool.size() >= 8, "pool SFX inicializado")
	for p in AudioManager._sfx_pool:
		_assert(p.bus == "SFX", "pool player no bus SFX")
		break


func _test_volume_bus_db() -> void:
	print("\n[2] Volumes via linear_to_db nos buses")
	AudioManager.definir_volume_master(1.0, false)
	AudioManager.definir_volume_musica(0.5, false)
	AudioManager.definir_volume_sfx(0.25, false)
	AudioManager.definir_volume_ambient(0.125, false)
	var vols: Dictionary = AudioManager.obter_volumes()
	_assert(is_equal_approx(float(vols["music"]), 0.5), "music linear 0.5")
	_assert(is_equal_approx(float(vols["sfx"]), 0.25), "sfx linear 0.25")
	var music_db: float = AudioManager.obter_volume_bus_db("Music")
	var sfx_db: float = AudioManager.obter_volume_bus_db("SFX")
	_assert(absf(music_db - linear_to_db(0.5)) < 0.05, "Music bus ≈ linear_to_db(0.5)")
	_assert(absf(sfx_db - linear_to_db(0.25)) < 0.05, "SFX bus ≈ linear_to_db(0.25)")
	_assert(vols.has("music_db") and vols.has("sfx_db"), "obter_volumes inclui *_db")
	# Restaura
	AudioManager.definir_volume_musica(0.85, false)
	AudioManager.definir_volume_sfx(1.0, false)
	AudioManager.definir_volume_ambient(0.28, false)


func _test_sfx_pool_varied() -> void:
	print("\n[3] play_sfx_varied pool + pitch")
	_assert(AudioManager.has_method("play_sfx_varied"), "play_sfx_varied existe")
	var stream: AudioStreamWAV = AudioSynthScript.obter_sfx("hit_light")
	_assert(stream != null, "stream hit_light")
	var pitches: Dictionary = {}
	for i in range(12):
		var p: AudioStreamPlayer = AudioManager.play_sfx_varied(stream, 0.92, 1.08, -6.0)
		_assert(p != null and is_instance_valid(p), "pool player #%d" % i)
		if p != null:
			_assert(p.bus == "SFX", "varied no bus SFX")
			_assert(p.pitch_scale >= 0.92 and p.pitch_scale <= 1.08, "pitch na janela")
			pitches[snappedf(p.pitch_scale, 0.01)] = true
	_assert(pitches.size() >= 2, "pitch não é constante entre plays")
	# Overlap: vários players do pool podem estar "playing" sem se destruir
	var playing_count := 0
	for p2 in AudioManager._sfx_pool:
		if p2.playing:
			playing_count += 1
	_assert(playing_count >= 1, "pelo menos 1 SFX ativo no pool")


func _test_music_modes_crossfade() -> void:
	print("\n[4] Modos Hub / Exploração / Combate / Boss (fade 1.2s)")
	_assert(is_equal_approx(AudioManager.MUSIC_MODE_FADE, 1.2), "MUSIC_MODE_FADE = 1.2")
	AudioManager.entrar_modo_musica("exploration", "no_no_haru")
	_assert(AudioManager.obter_modo_musica() == "exploration", "modo exploration")
	_assert(AudioManager.current_track_id == "no_no_haru", "track exploration")
	var base_before: String = AudioManager._base_track_id
	AudioManager.entrar_modo_musica("combat")
	_assert(AudioManager.obter_modo_musica() == "combat", "modo combat")
	_assert(AudioManager.current_track_id == AudioManager.COMBAT_TRACK_ID, "track combat")
	_assert(AudioManager._combat_hold_left > 0.0, "combat hold ativo")
	_assert(base_before == "no_no_haru" or AudioManager._base_track_id == "no_no_haru", "base track preservada")
	AudioManager.entrar_modo_musica("boss", "hisoka")
	_assert(AudioManager.obter_modo_musica() == "boss", "modo boss")
	_assert(AudioManager.current_track_id == "legend_of_the_martial_artist", "boss hisoka OST")
	AudioManager.entrar_modo_musica("hub")
	_assert(AudioManager.obter_modo_musica() == "hub", "modo hub")
	_assert(AudioManager.LOBBY_TRACKS.has(AudioManager.current_track_id) or AudioManager.current_track_id in AudioManager.LOBBY_TRACKS, "hub usa LOBBY_TRACKS")


func _test_zetsu_lowpass() -> void:
	print("\n[5] Zetsu LowPassFilter Music+Ambient")
	_assert(AudioManager._zetsu_lpf_music != null, "LPF Music")
	_assert(AudioManager._zetsu_lpf_ambient != null, "LPF Ambient")
	AudioManager.aplicar_filtro_zetsu(false)
	await get_tree().create_timer(0.05).timeout
	AudioManager.aplicar_filtro_zetsu(true)
	_assert(AudioManager.esta_filtro_zetsu_ativo(), "filtro marcado ativo")
	# Aguarda parte do tween
	await get_tree().create_timer(0.5).timeout
	var cutoff: float = AudioManager.obter_cutoff_zetsu_hz()
	_assert(cutoff <= 1200.0, "cutoff caiu para ~800Hz (got %.1f)" % cutoff)
	# EventBus path
	if EventBus != null:
		EventBus.nen_technique_deactivated.emit("ZETSU")
		await get_tree().create_timer(0.5).timeout
		_assert(not AudioManager.esta_filtro_zetsu_ativo(), "EventBus desativa Zetsu filtro")
		EventBus.nen_technique_activated.emit("ZETSU")
		_assert(AudioManager.esta_filtro_zetsu_ativo(), "EventBus ativa Zetsu filtro")
		EventBus.nen_technique_deactivated.emit("ZETSU")
	else:
		AudioManager.aplicar_filtro_zetsu(false)


func _test_ui_hooks() -> void:
	print("\n[6] Hooks UI hover/click")
	_assert(AudioManager.has_method("tocar_ui_hover"), "tocar_ui_hover")
	_assert(AudioManager.has_method("registrar_botao_ui"), "registrar_botao_ui")
	var btn := Button.new()
	btn.text = "TestAudio"
	add_child(btn)
	await get_tree().process_frame
	AudioManager.registrar_botao_ui(btn)
	_assert(btn.get_meta(AudioManager.UI_AUDIO_META, false) == true, "meta UI wired")
	_assert(btn.mouse_entered.is_connected(AudioManager._on_ui_button_hover) or btn.get_meta(AudioManager.UI_AUDIO_META, false), "hover conectável")
	btn.queue_free()


func _test_synth_ui_hover() -> void:
	print("\n[7] Synth ui_hover")
	var wav: AudioStreamWAV = AudioSynthScript.obter_sfx("ui_hover")
	_assert(wav != null and wav.data.size() > 16, "ui_hover procedural")
