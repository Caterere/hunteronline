class_name AudioManagerClass
extends Node

const AudioSynthScript = preload("res://autoload/AudioSynth.gd")

# ============================================================
# HUNTER ONLINE — AUDIO & MUSIC MANAGER (AUTOLOAD SINGLETON)
# ============================================================
#
# Gerenciador global de áudio e trilhas sonoras oficiais de Hunter x Hunter.
# Recursos:
# - Buses Godot: Music / SFX / Ambient (volume via AudioServer + linear_to_db).
# - Crossfade A/B 1.2s entre modos Hub / Exploração / Combate / Boss.
# - Pool de AudioStreamPlayer com pitch variado (play_sfx_varied).
# - Low-pass dinâmico em Music+Ambient durante Zetsu.
# - Hooks globais de hover/click em BaseButton.
# - Mapeamento canônico OST (9 arcos + 50 PQs) e ambient por bioma.
#
# ============================================================

signal musica_alterada(track_id: String, track_name: String)
signal music_mode_changed(mode: String)

enum MusicMode { HUB, EXPLORATION, COMBAT, BOSS }

const BUS_MUSIC := "Music"
const BUS_SFX := "SFX"
const BUS_AMBIENT := "Ambient"
const BUS_MASTER := "Master"
const MUSIC_MODE_FADE := 1.2
const COMBAT_HOLD_SEC := 8.0
const COMBAT_TRACK_ID := "riot"
const SFX_POOL_SIZE := 16
const ZETSU_CUTOFF_HZ := 800.0
const ZETSU_CUTOFF_OPEN_HZ := 20500.0
const ZETSU_FILTER_FADE := 0.45
const UI_AUDIO_META := "_hunter_ui_audio_wired"

var player_a: AudioStreamPlayer
var player_b: AudioStreamPlayer
var active_player_is_a: bool = true

var current_track_id: String = ""
var current_track_path: String = ""
var is_fading: bool = false
var fade_tween: Tween = null

var music_volume_linear: float = 0.85 # 0.0 a 1.0
var sfx_volume_linear: float = 1.0
var master_volume_linear: float = 1.0
var ambient_volume_linear: float = 0.28

var lobby_playlist_index: int = 0
var last_detected_scene_path: String = ""
var current_ambient_id: String = ""
var ambient_player: AudioStreamPlayer = null
var ambient_fade_tween: Tween = null

var current_music_mode: int = MusicMode.EXPLORATION
var _base_track_id: String = ""
var _combat_hold_left: float = 0.0
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_pool_cursor: int = 0
var _zetsu_lpf_music: AudioEffectLowPassFilter = null
var _zetsu_lpf_ambient: AudioEffectLowPassFilter = null
var _zetsu_filter_active: bool = false
var _zetsu_filter_tween: Tween = null
var _ui_tree_wired: bool = false

# Dicionário de caminhos oficiais das faixas da pasta osts/
const TRACKS: Dictionary = {
	"the_world_of_adventurers": {
		"title": "The World of Adventurers",
		"path": "res://osts/The World of Adventurers (Kanzenban) - Yoshihisa Hirano.mp3"
	},
	"kujirato_yori": {
		"title": "Kujirato Yori (Ilha da Baleia)",
		"path": "res://osts/Kujirato Yori - Yoshihisa Hirano.mp3"
	},
	"no_no_haru": {
		"title": "No no Haru (Primavera no Campo)",
		"path": "res://osts/No no Haru - Yoshihisa Hirano.mp3"
	},
	"tomodachi_ni_narouyo": {
		"title": "Tomodachi ni Narouyo (Vamos Ser Amigos)",
		"path": "res://osts/Hunter x Hunter (2011) OST - Tomodachi ni Narouyo - Anime Content.mp3"
	},
	"hashire": {
		"title": "Hashire! (Corra!)",
		"path": "res://osts/Hashire! - Yoshihisa Hirano.mp3"
	},
	"ginpatsu_no_shonen": {
		"title": "Ginpatsu no Shonen (Tema de Killua)",
		"path": "res://osts/Ginpatsu no Shonen - Yoshihisa Hirano.mp3"
	},
	"legend_of_the_martial_artist": {
		"title": "Legend of the Martial Artist",
		"path": "res://osts/Legend of the Martial Artist - Yoshihisa Hirano.mp3"
	},
	"auras": {
		"title": "Auras (Despertar de Nen)",
		"path": "res://osts/[HQ] Hunter x Hunter (2011) OST 2 - Auras - GonDonOOO.mp3"
	},
	"requiem_aranea": {
		"title": "Requiem Aranea (Tema da Trupe)",
		"path": "res://osts/Requiem Aranea - Yoshihisa Hirano.mp3"
	},
	"lacrimosa": {
		"title": "Lacrimosa (Réquiem de Chrollo)",
		"path": "res://osts/Mozart - Lacrimosa - Rosa Music.mp3"
	},
	"hiiro_no_hitomi_no_aika": {
		"title": "Hiiro no Hitomi no Aika (Olhos Escarlates)",
		"path": "res://osts/Hiiro no Hitomi no Aika - Yoshihisa Hirano.mp3"
	},
	"dirge_from_dark_side": {
		"title": "Dirge from Dark Side (Submundo)",
		"path": "res://osts/Dirge from Dark Side - Yoshihisa Hirano.mp3"
	},
	"kinpatsu_no_gankou": {
		"title": "Kinpatsu no Gankou (Olhar do Jovem Loiro)",
		"path": "res://osts/[HQ] Hunter x Hunter (2011) OST 2 - Kinpatsu no Gankou - GonDonOOO.mp3"
	},
	"try_your_luck": {
		"title": "Try Your Luck (Greed Island)",
		"path": "res://osts/[HQ] Hunter x Hunter (2011) OST 2 - Try Your Luck - GonDonOOO.mp3"
	},
	"latent_power": {
		"title": "Latent Power (Poder Oculto)",
		"path": "res://osts/Latent Power - Yoshihisa Hirano.mp3"
	},
	"kingdom_of_predators": {
		"title": "Kingdom of Predators (Reino dos Predadores)",
		"path": "res://osts/Hunter x Hunter 2011 OST 3 - 1 - Kingdom of Predators - DMPlace.mp3"
	},
	"in_the_palace_agitato": {
		"title": "In the Palace (Agitato)",
		"path": "res://osts/In the Palace (Agitato) - Yoshihisa Hirano.mp3"
	},
	"in_the_palace_suite": {
		"title": "In the Palace (Lamentoso / Agitato)",
		"path": "res://osts/Hunter x Hunter OST  In The Palace~Lamentoso_In The Palace~Agitato - Ank Sun Amunn.mp3"
	},
	"riot": {
		"title": "Riot (Rebelião / Fúria de Batalha)",
		"path": "res://osts/Hunter X Hunter (2011) Ost 3 - Riot (Quality Extended) - ServerArchive.mp3"
	},
	"elegy_of_the_dynast": {
		"title": "Elegy of the Dynast",
		"path": "res://osts/Elegy of the Dynast - Yoshihisa Hirano.mp3"
	},
	"invaders": {
		"title": "Invaders (Invasores)",
		"path": "res://osts/Invaders - Yoshihisa Hirano.mp3"
	},
	"new_mutation": {
		"title": "New Mutation (Nova Mutação)",
		"path": "res://osts/New Mutation - Yoshihisa Hirano.mp3"
	},
	"scariness": {
		"title": "Scariness (Pavor Sinistro)",
		"path": "res://osts/Hunter x Hunter 2011 OST 3 - 19 - Scariness - DMPlace.mp3"
	},
	"restriction_and_pledge": {
		"title": "Restriction and Pledge (Juramento de Gon)",
		"path": "res://osts/Restriction And Pledge - Yoshihisa Hirano.mp3"
	},
	"nowhere_to_escape": {
		"title": "Nowhere to Escape (Sem Escapatória)",
		"path": "res://osts/Nowhere to Escape - Yoshihisa Hirano.mp3"
	},
	"concentration": {
		"title": "Concentration (Foco Estratégico)",
		"path": "res://osts/Concentration - Yoshihisa Hirano.mp3"
	},
	"the_last_mission": {
		"title": "The Last Mission (A Última Missão)",
		"path": "res://osts/The Last Mission - Yoshihisa Hirano.mp3"
	}
}

## Aliases legados / IDs usados em cutscenes e mapas Padokia que não existem em TRACKS.
const TRACK_ALIASES: Dictionary = {
	"departure": "hashire",
	"hunting_for_your_dream": "no_no_haru",
	"world_adventure": "the_world_of_adventurers",
	"world_adventurers": "the_world_of_adventurers",
	"dungeon_theme": "dirge_from_dark_side",
	"dungeon_ruins": "dirge_from_dark_side",
	"training_theme": "auras",
	"town_peace": "kujirato_yori",
	"forest_theme": "no_no_haru",
}

# Músicas calmas e nostálgicas do início do anime para o Lobby e Hub Central
const LOBBY_TRACKS: Array[String] = [
	"the_world_of_adventurers",
	"kujirato_yori",
	"no_no_haru",
	"tomodachi_ni_narouyo"
]

# Mapeamento oficial dos 9 Arcos do Modo História
const ARC_TRACKS: Dictionary = {
	1: "hashire",                      # Arco 1: Exame Hunter (Maratona)
	2: "ginpatsu_no_shonen",            # Arco 2: Montanha Kukuroo (Família Zoldyck)
	3: "legend_of_the_martial_artist",  # Arco 3: Arena Celestial (Heavens Arena)
	4: "requiem_aranea",                # Arco 4: Yorknew City (Trupe Fantasma)
	5: "try_your_luck",                 # Arco 5: Greed Island
	6: "kingdom_of_predators",          # Arco 6: Formigas Chimera
	7: "scariness",                     # Arco 7: Eleição Hunter (Illumi / Zodíacos)
	8: "concentration",                 # Arco 8: Continente Negro
	9: "the_last_mission"               # Arco 9: Black Whale 1 (Guerra de Sucessão)
}

# Mapeamento por Caminho de Cena
const SCENE_TRACKS: Dictionary = {
	"res://ui/CharacterSelection/CharacterSelectionUI.tscn": "the_world_of_adventurers",
	"res://world/lobby.tscn": "the_world_of_adventurers",
	"res://world/maps/PlayerHouse.tscn": "kujirato_yori",
	"res://world/maps/CelestialTowerArena.tscn": "legend_of_the_martial_artist",
	"res://world/maps/exame_maratona.tscn": "hashire",
	"res://world/maps/montanha_kukuroo.tscn": "ginpatsu_no_shonen",
	"res://world/maps/arena_celestial.tscn": "legend_of_the_martial_artist",
	"res://world/maps/yorknew_city.tscn": "requiem_aranea",
	"res://world/maps/greed_island.tscn": "try_your_luck",
	"res://world/maps/ngl_formigas.tscn": "kingdom_of_predators",
	"res://world/maps/associacao_hunter.tscn": "scariness",
	"res://world/maps/continente_negro.tscn": "concentration",
	"res://world/maps/black_whale_1.tscn": "the_last_mission",
	# Mapas satélite / Padokia / dirigível
	"res://world/maps/dirigivel_hunter.tscn": "the_world_of_adventurers",
	"res://world/maps/estrada_padokia.tscn": "the_world_of_adventurers",
	"res://world/maps/floresta_vestigios.tscn": "no_no_haru",
	"res://world/maps/regiao_vale_padokia.tscn": "no_no_haru",
	"res://world/maps/dungeon_ruinas_zaban.tscn": "dirge_from_dark_side",
}

## Ambient procedural por bioma (sob a OST, volume baixo).
const SCENE_AMBIENTS: Dictionary = {
	"res://world/lobby.tscn": "ambient_city",
	"res://world/maps/PlayerHouse.tscn": "ambient_city",
	"res://world/maps/exame_maratona.tscn": "ambient_dungeon",
	"res://world/maps/montanha_kukuroo.tscn": "ambient_forest",
	"res://world/maps/arena_celestial.tscn": "ambient_arena",
	"res://world/maps/CelestialTowerArena.tscn": "ambient_arena",
	"res://world/maps/yorknew_city.tscn": "ambient_city",
	"res://world/maps/greed_island.tscn": "ambient_forest",
	"res://world/maps/ngl_formigas.tscn": "ambient_ruins",
	"res://world/maps/associacao_hunter.tscn": "ambient_city",
	"res://world/maps/continente_negro.tscn": "ambient_ruins",
	"res://world/maps/black_whale_1.tscn": "ambient_dungeon",
	"res://world/maps/regiao_vale_padokia.tscn": "ambient_forest",
	"res://world/maps/dungeon_ruinas_zaban.tscn": "ambient_ruins",
}
# Mapeamento Temático Específico das 50 Missões Paralelas (PQs)
const PARALLEL_QUEST_TRACKS: Dictionary = {
	# Tier 1: Exame Hunter & Kukuroo (1 a 10)
	1: "hashire",                      # PQ 01: O Duelo Real do Túnel (Gon & Killua)
	2: "scariness",                    # PQ 02: O Banquete Sombrio de Hisoka (Pantanal)
	3: "the_world_of_adventurers",     # PQ 03: A Fúria Gourmet de Menchi
	4: "dirge_from_dark_side",         # PQ 04: A Provação de Trick Tower (Johness)
	5: "hashire",                      # PQ 05: A Caçada de Placas na Ilha Zevil
	6: "ginpatsu_no_shonen",           # PQ 06: Invasão dos Mordomos Zoldyck
	7: "ginpatsu_no_shonen",           # PQ 07: O Desafio de Moedas de Gotoh
	8: "nowhere_to_escape",            # PQ 08: A Fúria Materna de Kikyo Zoldyck
	9: "the_world_of_adventurers",     # PQ 09: O Treino Pesado de Zebro (Portão de 4t)
	10: "ginpatsu_no_shonen",          # PQ 10: O Retorno de Canary e o Clã Meteor
	
	# Tier 2: Arena Celestial & Yorknew City (11 a 20)
	11: "legend_of_the_martial_artist", # PQ 11: O Teste dos 200 Andares
	12: "auras",                        # PQ 12: A Tempestade de Piões de Gido
	13: "legend_of_the_martial_artist", # PQ 13: O Duplo Perfeito de Kastro
	14: "legend_of_the_martial_artist", # PQ 14: A Provação dos Floor Masters
	15: "requiem_aranea",               # PQ 15: A Noite Carmesim da Trupe Fantasma
	16: "lacrimosa",                    # PQ 16: Zoldyck vs Chrollo Lucifer
	17: "dirge_from_dark_side",         # PQ 17: As Bestas Sombrias (Shadow Beasts)
	18: "requiem_aranea",               # PQ 18: A Vingança de Nobunaga & Machi
	19: "riot",                         # PQ 19: O Sol Incandescente de Feitan (Pain Packer)
	20: "hiiro_no_hitomi_no_aika",      # PQ 20: Kurapika vs Genei Ryodan (Chuva)
	
	# Tier 3: Greed Island & Formigas Chimera (21 a 35)
	21: "try_your_luck",                # PQ 21: O Jogo Mortal de Queimada de Razor
	22: "latent_power",                 # PQ 22: O Terror dos Bombardeiros de Genthru
	23: "latent_power",                 # PQ 23: A Provação da Mestra Biscuit Krueger
	24: "try_your_luck",                # PQ 24: O Torneio da Cidade do Amor: Aishy
	25: "the_world_of_adventurers",     # PQ 25: O Desafio dos 11 Criadores
	26: "invaders",                     # PQ 26: O Retorno dos Exterminadores de Chimera
	27: "riot",                         # PQ 27: A Fúria Devastadora de Menthuthuyoupi
	28: "in_the_palace_agitato",        # PQ 28: As Escamas Espirituais de Shaiapouf
	29: "in_the_palace_suite",          # PQ 29: Neferpitou (Terpsichora Sanguinária)
	30: "kingdom_of_predators",         # PQ 30: A Provação do Rei Supremo Meruem
	31: "elegy_of_the_dynast",          # PQ 31: O Desafio dos 100 Braços de Netero
	32: "restriction_and_pledge",       # PQ 32: O Despertar Furioso de Gon Adulto
	33: "riot",                         # PQ 33: A Fuga Elétrica de Killua Godspeed
	34: "invaders",                     # PQ 34: O Bloqueio de Fumaça de Morel & Knov
	35: "legend_of_the_martial_artist", # PQ 35: A Provação do Juros de APR de Knuckle
	
	# Tier 4: Eleição Hunter & Continente Negro (36 a 45)
	36: "scariness",                    # PQ 36: As Agulhas Sinistras de Illumi
	37: "concentration",                # PQ 37: A Revolta dos 12 Zodíacos
	38: "the_world_of_adventurers",     # PQ 38: O Golpe Remoto de Leorio
	39: "restriction_and_pledge",       # PQ 39: O Segredo de Nanika (Ai)
	40: "new_mutation",                 # PQ 40: As 5 Calamidades: A Besta Brion
	41: "scariness",                    # PQ 41: As 5 Calamidades: O Terror de Hellbell
	42: "dirge_from_dark_side",         # PQ 42: As 5 Calamidades: O Horror Imortal Zobae
	43: "new_mutation",                 # PQ 43: As 5 Calamidades: O Alimentador Papu
	44: "concentration",                # PQ 44: A Provação de Ging Freecss no Topo
	45: "the_last_mission",             # PQ 45: A Expedição de Beyond Netero
	
	# Tier 5: Guerra de Sucessão & Boss Rush (46 a 50)
	46: "dirge_from_dark_side",         # PQ 46: Noite de Sangue no Black Whale 1 (Morena)
	47: "the_last_mission",             # PQ 47: Julgamento de Benjamin e Camilla
	48: "nowhere_to_escape",            # PQ 48: O Santuário de Tserriednich
	49: "requiem_aranea",               # PQ 49: A Vingança da Trupe Fantasma
	50: "the_last_mission"              # PQ 50: O Boss Rush Supremo (Ápice dos Caçadores)
}


const AUDIO_SETTINGS_PATH := "user://audio_settings.cfg"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_garantir_buses()
	_garantir_zetsu_filters()

	# Canais A/B de música no bus Music
	player_a = AudioStreamPlayer.new()
	player_a.name = "MusicPlayer_A"
	player_a.bus = BUS_MUSIC
	add_child(player_a)

	player_b = AudioStreamPlayer.new()
	player_b.name = "MusicPlayer_B"
	player_b.bus = BUS_MUSIC
	add_child(player_b)

	player_a.finished.connect(_on_musica_finalizada)
	player_b.finished.connect(_on_musica_finalizada)

	# Ambient no bus Ambient
	ambient_player = AudioStreamPlayer.new()
	ambient_player.name = "AmbientPlayer"
	ambient_player.bus = BUS_AMBIENT
	ambient_player.volume_db = -80.0
	add_child(ambient_player)

	_inicializar_sfx_pool()
	carregar_preferencias_audio()
	_conectar_eventos_audio()
	_conectar_ui_audio_hooks()

	print("[AudioManager] Dinâmico: buses Music/SFX/Ambient, pool SFX, modos BGM, Zetsu LPF, UI hooks.")


func _garantir_buses() -> void:
	# Garante layout mesmo se default_bus_layout.tres não carregar (headless / CI).
	for bus_name in [BUS_MUSIC, BUS_SFX, BUS_AMBIENT]:
		if AudioServer.get_bus_index(bus_name) >= 0:
			continue
		var idx: int = AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, bus_name)
		AudioServer.set_bus_send(idx, BUS_MASTER)


func _garantir_zetsu_filters() -> void:
	_zetsu_lpf_music = _obter_ou_criar_lpf(BUS_MUSIC)
	_zetsu_lpf_ambient = _obter_ou_criar_lpf(BUS_AMBIENT)
	_aplicar_cutoff_zetsu(ZETSU_CUTOFF_OPEN_HZ, true)


func _obter_ou_criar_lpf(bus_name: String) -> AudioEffectLowPassFilter:
	var bus_idx: int = AudioServer.get_bus_index(bus_name)
	if bus_idx < 0:
		return null
	for i in range(AudioServer.get_bus_effect_count(bus_idx)):
		var fx: AudioEffect = AudioServer.get_bus_effect(bus_idx, i)
		if fx is AudioEffectLowPassFilter:
			return fx as AudioEffectLowPassFilter
	var lpf := AudioEffectLowPassFilter.new()
	lpf.cutoff_hz = ZETSU_CUTOFF_OPEN_HZ
	lpf.resonance = 0.55
	AudioServer.add_bus_effect(bus_idx, lpf)
	return lpf


func _inicializar_sfx_pool() -> void:
	_sfx_pool.clear()
	for i in range(SFX_POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.name = "SFXPool_%02d" % i
		p.bus = BUS_SFX
		p.volume_db = 0.0
		add_child(p)
		_sfx_pool.append(p)
	_sfx_pool_cursor = 0


func _conectar_eventos_audio() -> void:
	if EventBus == null:
		return
	if not EventBus.combat_hit_landed.is_connected(_on_combat_hit_landed):
		EventBus.combat_hit_landed.connect(_on_combat_hit_landed)
	if not EventBus.nen_level_up.is_connected(_on_nen_level_up):
		EventBus.nen_level_up.connect(_on_nen_level_up)
	if not EventBus.quest_completed.is_connected(_on_quest_completed):
		EventBus.quest_completed.connect(_on_quest_completed)
	if not EventBus.item_obtained.is_connected(_on_item_obtained):
		EventBus.item_obtained.connect(_on_item_obtained)
	if not EventBus.enemy_staggered.is_connected(_on_enemy_staggered):
		EventBus.enemy_staggered.connect(_on_enemy_staggered)
	if not EventBus.nen_technique_activated.is_connected(_on_nen_technique_activated):
		EventBus.nen_technique_activated.connect(_on_nen_technique_activated)
	if not EventBus.nen_technique_deactivated.is_connected(_on_nen_technique_deactivated):
		EventBus.nen_technique_deactivated.connect(_on_nen_technique_deactivated)
	if not EventBus.enemy_spawned.is_connected(_on_enemy_spawned_audio):
		EventBus.enemy_spawned.connect(_on_enemy_spawned_audio)
	if not EventBus.boss_phase_changed.is_connected(_on_boss_phase_changed_audio):
		EventBus.boss_phase_changed.connect(_on_boss_phase_changed_audio)


func _on_nen_technique_activated(tech_name: String) -> void:
	if str(tech_name).to_upper() == "ZETSU":
		aplicar_filtro_zetsu(true)


func _on_nen_technique_deactivated(tech_name: String) -> void:
	if str(tech_name).to_upper() == "ZETSU":
		aplicar_filtro_zetsu(false)


func _on_enemy_spawned_audio(_enemy_id: String, _position: Vector2) -> void:
	# Spawn próximo pode antecipar tensão; só estende hold se já em combate.
	if current_music_mode == MusicMode.COMBAT:
		_combat_hold_left = COMBAT_HOLD_SEC


func _on_boss_phase_changed_audio(boss_name: String, _new_phase: int) -> void:
	entrar_modo_musica("boss", boss_name)


func _on_combat_hit_landed(atacante: Node, alvo: Node, _dano: int, is_crit: bool) -> void:
	var hit_tipo: String = "hit_crit" if is_crit else "hit_flesh"
	var pos: Vector2 = Vector2.ZERO
	var tem_pos := false
	if alvo is Node2D and is_instance_valid(alvo):
		pos = (alvo as Node2D).global_position
		tem_pos = true
	elif atacante is Node2D and is_instance_valid(atacante):
		pos = (atacante as Node2D).global_position
		tem_pos = true
	if tem_pos:
		tocar_sfx_posicional(hit_tipo, pos, 1.15 if is_crit else 0.95)
	else:
		tocar_sfx_tipo(hit_tipo, 1.15 if is_crit else 0.90)

	# Vocalização de dor do alvo se for inimigo
	if alvo != null and is_instance_valid(alvo):
		var es = alvo.get_node_or_null("EnemySystem")
		if es == null and alvo.get_parent() != null:
			es = alvo.get_parent().get_node_or_null("EnemySystem")
		if es != null and es.has_method("obter_enemy_id_audio"):
			tocar_mob_voz("hurt", str(es.obter_enemy_id_audio()), pos if tem_pos else Vector2.ZERO, tem_pos)
		elif es != null and "enemy_id" in es:
			tocar_mob_voz("hurt", str(es.enemy_id), pos if tem_pos else Vector2.ZERO, tem_pos)

	# Sobe tensão musical (Combate) sem sobrescrever Boss
	_sinalizar_combate_audio()


func _on_nen_level_up(_novo_nivel: int) -> void:
	tocar_sfx_tipo("level_up", 1.20)


func _on_quest_completed(_quest_id: String, _xp: int, _gold: int) -> void:
	tocar_sfx_tipo("quest_stinger", 1.10)


func _on_item_obtained(_item_id: String, _qtd: int) -> void:
	tocar_sfx_tipo("item_pickup", 0.95)


func _on_enemy_staggered(enemy_node: Node) -> void:
	var pos: Vector2 = Vector2.ZERO
	var tem_pos := false
	if enemy_node is Node2D and is_instance_valid(enemy_node):
		pos = (enemy_node as Node2D).global_position
		tem_pos = true
	if tem_pos:
		tocar_sfx_posicional("stagger_break", pos, 1.10)
	else:
		tocar_sfx_tipo("stagger_break", 1.10)


func _process(delta: float) -> void:
	# Monitorar troca de cena e disparar música correspondente automaticamente
	var cur_scene := get_tree().current_scene
	if cur_scene != null:
		var scene_path := cur_scene.scene_file_path
		if not scene_path.is_empty() and scene_path != last_detected_scene_path:
			last_detected_scene_path = scene_path
			_ao_mudar_cena_detectada(scene_path)

	if current_music_mode == MusicMode.COMBAT and _combat_hold_left > 0.0:
		_combat_hold_left = maxf(0.0, _combat_hold_left - delta)
		if _combat_hold_left <= 0.0:
			_restaurar_musica_base(MUSIC_MODE_FADE)


func _ao_mudar_cena_detectada(scene_path: String) -> void:
	print("[AudioManager] Nova cena detectada: ", scene_path)
	_combat_hold_left = 0.0
	if scene_path == "res://world/maps/parallel_quest_arena.tscn":
		var pq_id = PlayerData.missao_paralela_ativa_id if PlayerData != null else 1
		tocar_musica_missao_paralela(pq_id)
		_definir_modo_musica(MusicMode.EXPLORATION, false)
	elif scene_path == "res://world/lobby.tscn":
		tocar_musica_lobby()
		_definir_modo_musica(MusicMode.HUB, false)
	else:
		garantir_musica_cena(scene_path)
		_definir_modo_musica(MusicMode.EXPLORATION, false)
	if not current_track_id.is_empty():
		_base_track_id = current_track_id
	tocar_ambient_por_cena(scene_path)


# ============================================================
# API PÚBLICA DE REPRODUÇÃO MUSICAL
# ============================================================

func _resolver_track_id(id_ou_path: String) -> String:
	var key := id_ou_path
	# Resolve aliases até achar uma chave canônica (máx. 4 hops)
	for _i in range(4):
		if TRACKS.has(key):
			return key
		if TRACK_ALIASES.has(key):
			key = str(TRACK_ALIASES[key])
			continue
		break
	return key


func tocar_musica(id_ou_path: String, fade_duration: float = MUSIC_MODE_FADE) -> void:
	if id_ou_path.is_empty():
		return
	var path: String = id_ou_path
	var track_key: String = _resolver_track_id(id_ou_path)
	
	if TRACKS.has(track_key):
		path = TRACKS[track_key]["path"]
	else:
		# Procurar por path reverso
		var found := false
		for k in TRACKS.keys():
			if TRACKS[k]["path"] == id_ou_path:
				track_key = k
				path = TRACKS[k]["path"]
				found = true
				break
		if not found and not id_ou_path.begins_with("res://"):
			push_warning("[AudioManager] ID de faixa desconhecido: '%s'" % id_ou_path)
			return

	# Se a música já está tocando no canal ativo, não reinicia
	var active_player: AudioStreamPlayer = player_a if active_player_is_a else player_b
	if current_track_path == path and active_player.playing:
		return

	var stream: AudioStream = _carregar_stream(path)
	if stream == null:
		push_warning("[AudioManager] Faixa não encontrada ou erro ao carregar: %s" % path)
		return

	current_track_id = track_key
	current_track_path = path
	if current_music_mode == MusicMode.HUB or current_music_mode == MusicMode.EXPLORATION:
		_base_track_id = track_key

	var title = TRACKS.get(track_key, {}).get("title", track_key)
	print("[AudioManager] Tocando: [%s] (%s)" % [title, path])
	musica_alterada.emit(track_key, title)

	_executar_crossfade(stream, fade_duration)


## Alias legado usado por mapas Padokia / RegionConfig (`tocar_bgm`).
func tocar_bgm(id_ou_path: String, fade_duration: float = MUSIC_MODE_FADE) -> void:
	tocar_musica(id_ou_path, fade_duration)


## Garante OST correta do mapa (saga hubs / load direto / checkpoint).
func garantir_musica_cena(scene_path: String) -> void:
	if scene_path.is_empty():
		return
	var expected_id := ""
	if SCENE_TRACKS.has(scene_path):
		expected_id = str(SCENE_TRACKS[scene_path])
	elif scene_path == "res://world/lobby.tscn":
		# Lobby usa playlist — só força se estiver em silêncio
		var active_lobby: AudioStreamPlayer = player_a if active_player_is_a else player_b
		if not active_lobby.playing:
			tocar_musica_lobby()
		return
	else:
		expected_id = _inferir_track_por_path(scene_path)
	if expected_id.is_empty():
		return
	var active_player: AudioStreamPlayer = player_a if active_player_is_a else player_b
	if current_track_id == expected_id and active_player.playing:
		return
	tocar_musica(expected_id, MUSIC_MODE_FADE)


func _inferir_track_por_path(scene_path: String) -> String:
	var p := scene_path.to_lower()
	if "exame" in p or "maratona" in p:
		return "hashire"
	if "kukuroo" in p:
		return "ginpatsu_no_shonen"
	if "arena" in p or "celestial" in p:
		return "legend_of_the_martial_artist"
	if "yorknew" in p:
		return "requiem_aranea"
	if "greed" in p:
		return "try_your_luck"
	if "ngl" in p or "formiga" in p:
		return "kingdom_of_predators"
	if "associacao" in p:
		return "scariness"
	if "continente" in p:
		return "concentration"
	if "whale" in p or "baleia" in p:
		return "the_last_mission"
	if "ruina" in p or "dungeon" in p or "zaban" in p:
		return "dirge_from_dark_side"
	if "padokia" in p or "floresta" in p or "vestigio" in p:
		return "no_no_haru"
	if "dirigivel" in p:
		return "the_world_of_adventurers"
	return ""


func _carregar_stream(path: String) -> AudioStream:
	# 1. Tentar carregar via ResourceLoader (se o editor já gerou .import)
	if ResourceLoader.exists(path):
		var res = ResourceLoader.load(path)
		if res is AudioStream:
			_aplicar_loop(res)
			return res

	# 2. Carregamento direto de arquivo MP3 via FileAccess e AudioStreamMP3 (robusto e universal)
	if FileAccess.file_exists(path):
		var file := FileAccess.open(path, FileAccess.READ)
		if file != null:
			var mp3_stream := AudioStreamMP3.new()
			mp3_stream.data = file.get_buffer(file.get_length())
			mp3_stream.loop = true
			return mp3_stream

	return null


func _aplicar_loop(stream: AudioStream) -> void:
	# Imports do projeto vêm com loop=false — força loop para OST contínua.
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
	elif stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	elif stream is AudioStreamWAV:
		(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD


func tocar_musica_lobby() -> void:
	# Seleciona uma faixa nostálgica de início de jornada do anime
	var track_id = LOBBY_TRACKS[lobby_playlist_index % LOBBY_TRACKS.size()]
	lobby_playlist_index += 1
	_definir_modo_musica(MusicMode.HUB, false)
	tocar_musica(track_id, MUSIC_MODE_FADE)


func tocar_musica_arco(arco: int) -> void:
	var track_id: String = ARC_TRACKS.get(arco, "the_world_of_adventurers")
	_definir_modo_musica(MusicMode.EXPLORATION, false)
	tocar_musica(track_id, MUSIC_MODE_FADE)


func tocar_musica_missao_paralela(pq_id: int) -> void:
	var track_id: String = PARALLEL_QUEST_TRACKS.get(pq_id, "the_world_of_adventurers")
	_definir_modo_musica(MusicMode.EXPLORATION, false)
	tocar_musica(track_id, MUSIC_MODE_FADE)


func tocar_musica_por_cena(scene_path: String) -> void:
	if scene_path == "res://world/lobby.tscn":
		tocar_musica_lobby()
	else:
		garantir_musica_cena(scene_path)
	tocar_ambient_por_cena(scene_path)


func parar_musica(fade_duration: float = 1.0) -> void:
	var active_player: AudioStreamPlayer = player_a if active_player_is_a else player_b
	if not active_player.playing:
		return
		
	if fade_tween != null and fade_tween.is_valid():
		fade_tween.kill()
		
	fade_tween = create_tween()
	fade_tween.tween_property(active_player, "volume_db", -80.0, fade_duration)
	fade_tween.tween_callback(func():
		active_player.stop()
		current_track_id = ""
		current_track_path = ""
	)


func pausar_musica() -> void:
	var active_player: AudioStreamPlayer = player_a if active_player_is_a else player_b
	active_player.stream_paused = true


func retomar_musica() -> void:
	var active_player: AudioStreamPlayer = player_a if active_player_is_a else player_b
	active_player.stream_paused = false


func obter_nome_musica_atual() -> String:
	if TRACKS.has(current_track_id):
		return TRACKS[current_track_id]["title"]
	return current_track_id


# ============================================================
# SISTEMA DE CROSSFADE SUAVE
# ============================================================

func _executar_crossfade(novo_stream: AudioStream, fade_duration: float) -> void:
	var outgoing_player: AudioStreamPlayer = player_a if active_player_is_a else player_b
	var incoming_player: AudioStreamPlayer = player_b if active_player_is_a else player_a

	active_player_is_a = not active_player_is_a

	if fade_tween != null and fade_tween.is_valid():
		fade_tween.kill()

	# Volume do usuário fica no bus Music; players usam 0 dB relativo no crossfade.
	var target_db: float = 0.0

	incoming_player.bus = BUS_MUSIC
	incoming_player.stream = novo_stream
	incoming_player.volume_db = -80.0
	incoming_player.play()

	fade_tween = create_tween()
	fade_tween.set_parallel(true)

	fade_tween.tween_property(incoming_player, "volume_db", target_db, fade_duration)

	if outgoing_player.playing:
		fade_tween.tween_property(outgoing_player, "volume_db", -80.0, fade_duration)
		fade_tween.chain().tween_callback(func():
			if not is_instance_valid(outgoing_player):
				return
			outgoing_player.stop()
		)


func _on_musica_finalizada() -> void:
	# Se a música terminar, refaz o loop ou toca a próxima se estiver no lobby
	var active_player: AudioStreamPlayer = player_a if active_player_is_a else player_b
	if not active_player.playing:
		if get_tree().current_scene != null and get_tree().current_scene.scene_file_path == "res://world/lobby.tscn":
			tocar_musica_lobby()
		elif not current_track_path.is_empty():
			active_player.play()


# ============================================================
# CONTROLE DE VOLUME (buses + linear_to_db)
# ============================================================

func _aplicar_volume_bus(bus_name: String, linear: float) -> void:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	var v: float = clampf(linear, 0.0, 1.0)
	if v <= 0.0001:
		AudioServer.set_bus_mute(idx, true)
		AudioServer.set_bus_volume_db(idx, -80.0)
	else:
		AudioServer.set_bus_mute(idx, false)
		AudioServer.set_bus_volume_db(idx, linear_to_db(v))


func _aplicar_todos_volumes_bus() -> void:
	_aplicar_volume_bus(BUS_MASTER, master_volume_linear)
	_aplicar_volume_bus(BUS_MUSIC, music_volume_linear)
	_aplicar_volume_bus(BUS_SFX, sfx_volume_linear)
	_aplicar_volume_bus(BUS_AMBIENT, ambient_volume_linear)


func obter_volume_bus_db(bus_name: String) -> float:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return -80.0
	return AudioServer.get_bus_volume_db(idx)


func definir_volume_musica(volume: float, persistir: bool = true) -> void:
	music_volume_linear = clamp(volume, 0.0, 1.0)
	_aplicar_volume_bus(BUS_MUSIC, music_volume_linear)
	if persistir:
		salvar_preferencias_audio()


func definir_volume_sfx(volume: float, persistir: bool = true) -> void:
	sfx_volume_linear = clamp(volume, 0.0, 1.0)
	_aplicar_volume_bus(BUS_SFX, sfx_volume_linear)
	if persistir:
		salvar_preferencias_audio()


func definir_volume_master(volume: float, persistir: bool = true) -> void:
	master_volume_linear = clamp(volume, 0.0, 1.0)
	_aplicar_volume_bus(BUS_MASTER, master_volume_linear)
	if persistir:
		salvar_preferencias_audio()


func obter_volumes() -> Dictionary:
	return {
		"master": master_volume_linear,
		"music": music_volume_linear,
		"sfx": sfx_volume_linear,
		"ambient": ambient_volume_linear,
		"master_db": obter_volume_bus_db(BUS_MASTER),
		"music_db": obter_volume_bus_db(BUS_MUSIC),
		"sfx_db": obter_volume_bus_db(BUS_SFX),
		"ambient_db": obter_volume_bus_db(BUS_AMBIENT),
	}


func carregar_preferencias_audio() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(AUDIO_SETTINGS_PATH) != OK:
		_aplicar_todos_volumes_bus()
		return
	master_volume_linear = clamp(float(cfg.get_value("audio", "master", master_volume_linear)), 0.0, 1.0)
	music_volume_linear = clamp(float(cfg.get_value("audio", "music", music_volume_linear)), 0.0, 1.0)
	sfx_volume_linear = clamp(float(cfg.get_value("audio", "sfx", sfx_volume_linear)), 0.0, 1.0)
	ambient_volume_linear = clamp(float(cfg.get_value("audio", "ambient", ambient_volume_linear)), 0.0, 1.0)
	_aplicar_todos_volumes_bus()


func salvar_preferencias_audio() -> void:
	var cfg := ConfigFile.new()
	cfg.load(AUDIO_SETTINGS_PATH) # ignore fail — cria novo
	cfg.set_value("audio", "master", master_volume_linear)
	cfg.set_value("audio", "music", music_volume_linear)
	cfg.set_value("audio", "sfx", sfx_volume_linear)
	cfg.set_value("audio", "ambient", ambient_volume_linear)
	cfg.save(AUDIO_SETTINGS_PATH)


# ============================================================
# EFEITOS SONOROS (SFX) — pool + pitch variation
# ============================================================

## Pool global: pitch aleatório para ataques/passos/hits/UI sem cortar uns aos outros.
func play_sfx_varied(
	stream: AudioStream,
	pitch_min: float = 0.92,
	pitch_max: float = 1.08,
	volume_db: float = 0.0
) -> AudioStreamPlayer:
	if stream == null:
		return null
	if _sfx_pool.is_empty():
		_inicializar_sfx_pool()
	var p: AudioStreamPlayer = _sfx_pool[_sfx_pool_cursor % _sfx_pool.size()]
	_sfx_pool_cursor = (_sfx_pool_cursor + 1) % maxi(1, _sfx_pool.size())
	p.stop()
	p.bus = BUS_SFX
	p.stream = stream
	p.pitch_scale = randf_range(minf(pitch_min, pitch_max), maxf(pitch_min, pitch_max))
	p.volume_db = volume_db
	p.play()
	return p


## Alias PT para a API de pitch variado.
func tocar_sfx_variado(
	stream: AudioStream,
	pitch_min: float = 0.92,
	pitch_max: float = 1.08,
	volume_db: float = 0.0
) -> AudioStreamPlayer:
	return play_sfx_varied(stream, pitch_min, pitch_max, volume_db)


func tocar_sfx(stream: AudioStream, volume_scale: float = 1.0) -> void:
	if stream == null:
		return
	var vol_db: float = linear_to_db(clamp(volume_scale, 0.0001, 2.0))
	play_sfx_varied(stream, 0.92, 1.08, vol_db)


func tocar_sfx_path(path: String, volume_scale: float = 1.0) -> void:
	if ResourceLoader.exists(path):
		var res = load(path)
		if res is AudioStream:
			tocar_sfx(res, volume_scale)
			return
	# Se não encontrar arquivo no disco, busca pelo nome no sintetizador procedural
	var file_name = path.get_file().get_basename().replace("audio_", "").replace("sfx_", "")
	tocar_sfx_tipo(file_name, volume_scale)


func tocar_sfx_tipo(tipo: String, volume_scale: float = 1.0) -> void:
	var stream: AudioStreamWAV = AudioSynthScript.obter_sfx(tipo)
	if stream != null:
		tocar_sfx(stream, volume_scale)


## SFX posicional 2D (AUDIO_BIBLE) — footsteps/hits/loot perto da câmera.
func tocar_sfx_posicional(tipo: String, world_pos: Vector2, volume_scale: float = 1.0) -> void:
	var stream: AudioStreamWAV = AudioSynthScript.obter_sfx(tipo)
	if stream == null:
		return
	var p := AudioStreamPlayer2D.new()
	p.stream = stream
	p.volume_db = linear_to_db(clamp(volume_scale, 0.0001, 2.0))
	p.pitch_scale = randf_range(0.92, 1.08)
	p.max_distance = 480.0
	p.attenuation = 1.2
	p.bus = BUS_SFX
	var root := get_tree().current_scene if get_tree() != null else null
	if root == null:
		tocar_sfx(stream, volume_scale)
		return
	root.add_child(p)
	p.global_position = world_pos
	p.play()
	p.finished.connect(func(): p.queue_free())


# Atalhos rápidos de jogabilidade
func tocar_hit(is_crit: bool = false) -> void:
	tocar_sfx_tipo("hit_crit" if is_crit else "hit_light")

func tocar_slash() -> void:
	tocar_sfx_tipo("slash")

func tocar_punch() -> void:
	tocar_sfx_tipo("hit_heavy")

func tocar_dodge() -> void:
	tocar_sfx_tipo("dodge")

func tocar_perfect_dodge() -> void:
	tocar_sfx_tipo("perfect_dodge", 1.25)

func tocar_bloqueio() -> void:
	tocar_sfx_tipo("block", 1.0)

func tocar_passo(tipo_piso: String = "grass") -> void:
	if tipo_piso == "stone":
		tocar_sfx_tipo("footstep_stone", 0.5)
	else:
		tocar_sfx_tipo("footstep_grass", 0.6)

func tocar_hurt() -> void:
	tocar_sfx_tipo("hurt", 0.9)

func tocar_ui_error() -> void:
	tocar_sfx_tipo("ui_error", 0.85)

func tocar_boss_intro() -> void:
	tocar_sfx_tipo("boss_intro", 1.3)

func tocar_boss_phase() -> void:
	tocar_sfx_tipo("boss_phase", 1.25)

func tocar_hatsu_categoria(categoria: String) -> void:
	var cat_lower := categoria.to_lower()
	if "intensif" in cat_lower or "enhancer" in cat_lower:
		tocar_sfx_tipo("hatsu_enhancer", 1.1)
	elif "transmut" in cat_lower:
		tocar_sfx_tipo("hatsu_transmuter", 1.05)
	elif "emiss" in cat_lower or "emitter" in cat_lower:
		tocar_sfx_tipo("hatsu_emitter", 1.0)
	elif "manipul" in cat_lower:
		tocar_sfx_tipo("hatsu_manipulator", 1.0)
	elif "conjur" in cat_lower:
		tocar_sfx_tipo("hatsu_conjurer", 1.0)
	elif "especial" in cat_lower or "special" in cat_lower:
		tocar_sfx_tipo("hatsu_specialist", 1.15)
	else:
		tocar_sfx_tipo("hatsu_cast", 1.0)

func tocar_musica_boss(boss_nome: String = "") -> void:
	entrar_modo_musica("boss", boss_nome)

func tocar_ui_click(is_confirm: bool = false) -> void:
	# UI: pitch quase fixo (só micro-variação) para feedback limpo
	var stream: AudioStreamWAV = AudioSynthScript.obter_sfx("ui_confirm" if is_confirm else "ui_click")
	if stream != null:
		play_sfx_varied(stream, 0.98, 1.02, linear_to_db(0.8))


func tocar_ui_hover() -> void:
	var stream: AudioStreamWAV = AudioSynthScript.obter_sfx("ui_hover")
	if stream != null:
		play_sfx_varied(stream, 0.97, 1.03, linear_to_db(0.45))


# ============================================================
# AMBIENT POR BIOMA + VOZES DE MOB + MURMUR
# ============================================================

func tocar_ambient_por_cena(scene_path: String) -> void:
	var ambient_id: String = str(SCENE_AMBIENTS.get(scene_path, ""))
	if ambient_id.is_empty():
		# Heurística por path
		var p: String = scene_path.to_lower()
		if "yorknew" in p or "lobby" in p or "associacao" in p or "house" in p:
			ambient_id = "ambient_city"
		elif "arena" in p or "celestial" in p:
			ambient_id = "ambient_arena"
		elif "dungeon" in p or "ruina" in p or "zaban" in p or "exame" in p or "whale" in p:
			ambient_id = "ambient_dungeon"
		elif "ngl" in p or "continente" in p or "ruin" in p:
			ambient_id = "ambient_ruins"
		elif "kukuroo" in p or "greed" in p or "padokia" in p or "floresta" in p:
			ambient_id = "ambient_forest"
		else:
			parar_ambient(0.6)
			return
	tocar_ambient(ambient_id)


func tocar_ambient(ambient_id: String, fade_duration: float = 1.2) -> void:
	if ambient_player == null:
		return
	if ambient_id == current_ambient_id and ambient_player.playing:
		return
	var stream: AudioStreamWAV = AudioSynthScript.obter_sfx(ambient_id)
	if stream == null:
		return
	current_ambient_id = ambient_id
	if ambient_fade_tween != null and ambient_fade_tween.is_valid():
		ambient_fade_tween.kill()
	ambient_player.bus = BUS_AMBIENT
	# Volume do usuário no bus Ambient; player em 0 dB relativo.
	var target_db: float = 0.0
	ambient_player.stream = stream
	ambient_player.volume_db = -80.0
	ambient_player.play()
	ambient_fade_tween = create_tween()
	ambient_fade_tween.tween_property(ambient_player, "volume_db", target_db, fade_duration)


func parar_ambient(fade_duration: float = 0.8) -> void:
	if ambient_player == null or not ambient_player.playing:
		current_ambient_id = ""
		return
	if ambient_fade_tween != null and ambient_fade_tween.is_valid():
		ambient_fade_tween.kill()
	ambient_fade_tween = create_tween()
	ambient_fade_tween.tween_property(ambient_player, "volume_db", -80.0, fade_duration)
	ambient_fade_tween.tween_callback(func():
		if is_instance_valid(ambient_player):
			ambient_player.stop()
		current_ambient_id = ""
	)


func definir_volume_ambient(volume: float, persistir: bool = true) -> void:
	ambient_volume_linear = clamp(volume, 0.0, 1.0)
	_aplicar_volume_bus(BUS_AMBIENT, ambient_volume_linear)
	if persistir:
		salvar_preferencias_audio()


func tocar_mob_voz(acao: String, enemy_id: String, world_pos: Vector2 = Vector2.ZERO, posicional: bool = false) -> void:
	var arch: String = AudioSynthScript.resolver_archetipo_mob(enemy_id)
	var tipo: String = "mob_%s_%s" % [acao, arch]
	# Fallback se ação inválida
	if acao not in ["growl", "hurt", "death"]:
		tipo = "mob_hurt_%s" % arch
	if posicional:
		tocar_sfx_posicional(tipo, world_pos, 0.95)
	else:
		tocar_sfx_tipo(tipo, 0.90)


func tocar_murmur_dialogo(variante: int = -1) -> void:
	var v: int = variante if variante >= 0 else randi() % 8
	var stream: AudioStreamWAV = AudioSynthScript.obter_sfx("dialogue_murmur", v)
	if stream != null:
		tocar_sfx(stream, 0.55)


## Stinger curto de recompensa (baú / Hatsu moment / mastery) — Steam §6.8
func tocar_stinger_reward(tipo: String = "reward") -> void:
	match tipo:
		"hatsu", "mastery":
			tocar_sfx_tipo("quest_stinger", 1.05)
		"chest", "bau", "loot":
			tocar_sfx_tipo("item_pickup", 1.15)
		"level", "level_up":
			tocar_sfx_tipo("level_up", 1.10)
		_:
			tocar_sfx_tipo("quest_stinger", 0.95)


## Bark curto de mentor (Wing / Elena / Biscuit) — murmur + identidade, sem sistema novo
func tocar_bark_mentor(mentor_id: String = "wing") -> void:
	tocar_murmur_dialogo()
	var id_l := mentor_id.to_lower()
	if id_l.contains("elena"):
		tocar_sfx_tipo("ui_confirm", 0.55)
	elif id_l.contains("biscuit") or id_l.contains("bisky"):
		tocar_sfx_tipo("ui_click", 0.65)
	else:
		tocar_sfx_tipo("ui_confirm", 0.45)


## Crossfade OST em story gate / checkpoint (usa canais BGM existentes)
func crossfade_story_gate(arco: int = -1, fade_duration: float = MUSIC_MODE_FADE) -> void:
	if arco >= 1:
		tocar_musica_arco(arco)
		return
	# Fallback: reforça a track da cena atual com fade
	var tree := get_tree()
	if tree != null and tree.current_scene != null:
		var path := str(tree.current_scene.scene_file_path)
		if SCENE_TRACKS.has(path):
			tocar_musica(SCENE_TRACKS[path], fade_duration)
		else:
			tocar_musica_lobby()
	else:
		tocar_musica_lobby()


# ============================================================
# MODOS DINÂMICOS: Hub / Exploração / Combate / Boss
# ============================================================

func obter_modo_musica() -> String:
	match current_music_mode:
		MusicMode.HUB:
			return "hub"
		MusicMode.COMBAT:
			return "combat"
		MusicMode.BOSS:
			return "boss"
		_:
			return "exploration"


func entrar_modo_musica(mode: String, hint: String = "") -> void:
	var m := mode.to_lower()
	match m:
		"hub":
			_definir_modo_musica(MusicMode.HUB, true)
			if hint.is_empty():
				tocar_musica_lobby()
			else:
				tocar_musica(hint, MUSIC_MODE_FADE)
		"exploration", "exploracao", "explore":
			_definir_modo_musica(MusicMode.EXPLORATION, true)
			var track := hint if not hint.is_empty() else _base_track_id
			if track.is_empty():
				track = "no_no_haru"
			tocar_musica(track, MUSIC_MODE_FADE)
		"combat", "combate":
			_sinalizar_combate_audio(true)
		"boss":
			_definir_modo_musica(MusicMode.BOSS, true)
			_combat_hold_left = 0.0
			var b := hint.to_lower()
			if "chrollo" in b or "kuroro" in b:
				tocar_musica("lacrimosa", MUSIC_MODE_FADE)
			elif "meruem" in b or "rei" in b:
				tocar_musica("in_the_palace_agitato", MUSIC_MODE_FADE)
			elif "hisoka" in b:
				tocar_musica("legend_of_the_martial_artist", MUSIC_MODE_FADE)
			elif "pitou" in b or "youpi" in b or "pouf" in b or "guarda" in b:
				tocar_musica("kingdom_of_predators", MUSIC_MODE_FADE)
			elif not hint.is_empty() and TRACKS.has(_resolver_track_id(hint)):
				tocar_musica(hint, MUSIC_MODE_FADE)
			else:
				tocar_musica("riot", MUSIC_MODE_FADE)
		_:
			push_warning("[AudioManager] Modo musical desconhecido: %s" % mode)


func _definir_modo_musica(mode: int, emit_signal_flag: bool = true) -> void:
	if current_music_mode == mode:
		return
	current_music_mode = mode
	if emit_signal_flag:
		music_mode_changed.emit(obter_modo_musica())


func _sinalizar_combate_audio(force_switch: bool = false) -> void:
	if current_music_mode == MusicMode.BOSS:
		return
	_combat_hold_left = COMBAT_HOLD_SEC
	if current_music_mode == MusicMode.COMBAT and not force_switch:
		return
	if current_track_id.is_empty() == false and current_music_mode != MusicMode.COMBAT:
		if current_music_mode == MusicMode.HUB or current_music_mode == MusicMode.EXPLORATION:
			_base_track_id = current_track_id
	_definir_modo_musica(MusicMode.COMBAT, true)
	if current_track_id != COMBAT_TRACK_ID:
		tocar_musica(COMBAT_TRACK_ID, MUSIC_MODE_FADE)


func _restaurar_musica_base(fade_duration: float = MUSIC_MODE_FADE) -> void:
	if current_music_mode == MusicMode.BOSS:
		return
	var target_mode: int = MusicMode.EXPLORATION
	var scene_path := ""
	if get_tree() != null and get_tree().current_scene != null:
		scene_path = str(get_tree().current_scene.scene_file_path)
	if scene_path == "res://world/lobby.tscn":
		target_mode = MusicMode.HUB
	_definir_modo_musica(target_mode, true)
	var track := _base_track_id
	if track.is_empty() or track == COMBAT_TRACK_ID:
		if not scene_path.is_empty() and SCENE_TRACKS.has(scene_path):
			track = str(SCENE_TRACKS[scene_path])
		elif target_mode == MusicMode.HUB:
			tocar_musica_lobby()
			return
		else:
			track = "no_no_haru"
	tocar_musica(track, fade_duration)


# ============================================================
# ZETSU — LowPassFilter suave em Music + Ambient
# ============================================================

func aplicar_filtro_zetsu(ativo: bool) -> void:
	_garantir_zetsu_filters()
	_zetsu_filter_active = ativo
	var target: float = ZETSU_CUTOFF_HZ if ativo else ZETSU_CUTOFF_OPEN_HZ
	_tween_cutoff_zetsu(target)


func esta_filtro_zetsu_ativo() -> bool:
	return _zetsu_filter_active


func obter_cutoff_zetsu_hz() -> float:
	if _zetsu_lpf_music != null:
		return _zetsu_lpf_music.cutoff_hz
	return ZETSU_CUTOFF_OPEN_HZ


func _aplicar_cutoff_zetsu(hz: float, enable_effect: bool = true) -> void:
	if _zetsu_lpf_music != null:
		_zetsu_lpf_music.cutoff_hz = hz
	if _zetsu_lpf_ambient != null:
		_zetsu_lpf_ambient.cutoff_hz = hz
	_set_bus_effect_enabled(BUS_MUSIC, _zetsu_lpf_music, enable_effect)
	_set_bus_effect_enabled(BUS_AMBIENT, _zetsu_lpf_ambient, enable_effect)


func _set_bus_effect_enabled(bus_name: String, effect: AudioEffect, enabled: bool) -> void:
	if effect == null:
		return
	var bus_idx: int = AudioServer.get_bus_index(bus_name)
	if bus_idx < 0:
		return
	for i in range(AudioServer.get_bus_effect_count(bus_idx)):
		if AudioServer.get_bus_effect(bus_idx, i) == effect:
			AudioServer.set_bus_effect_enabled(bus_idx, i, enabled)
			return


func _tween_cutoff_zetsu(target_hz: float) -> void:
	if _zetsu_lpf_music == null and _zetsu_lpf_ambient == null:
		return
	if _zetsu_filter_tween != null and _zetsu_filter_tween.is_valid():
		_zetsu_filter_tween.kill()
	_set_bus_effect_enabled(BUS_MUSIC, _zetsu_lpf_music, true)
	_set_bus_effect_enabled(BUS_AMBIENT, _zetsu_lpf_ambient, true)
	var start_hz: float = _zetsu_lpf_music.cutoff_hz if _zetsu_lpf_music != null else ZETSU_CUTOFF_OPEN_HZ
	_zetsu_filter_tween = create_tween()
	_zetsu_filter_tween.tween_method(_aplicar_cutoff_zetsu_tween, start_hz, target_hz, ZETSU_FILTER_FADE)


func _aplicar_cutoff_zetsu_tween(hz: float) -> void:
	_aplicar_cutoff_zetsu(hz, true)


# ============================================================
# UI HOOKS — hover / click em todos os BaseButton
# ============================================================

func _conectar_ui_audio_hooks() -> void:
	if _ui_tree_wired:
		return
	var tree := get_tree()
	if tree == null:
		return
	_ui_tree_wired = true
	if not tree.node_added.is_connected(_on_node_added_ui_audio):
		tree.node_added.connect(_on_node_added_ui_audio)
	# Wire botões já existentes na árvore
	call_deferred("_wire_existing_buttons")


func _wire_existing_buttons() -> void:
	var tree := get_tree()
	if tree == null or tree.root == null:
		return
	_wire_buttons_recursive(tree.root)


func _wire_buttons_recursive(node: Node) -> void:
	if node is BaseButton:
		registrar_botao_ui(node as BaseButton)
	for child in node.get_children():
		_wire_buttons_recursive(child)


func _on_node_added_ui_audio(node: Node) -> void:
	if node is BaseButton:
		call_deferred("registrar_botao_ui", node)


func registrar_botao_ui(btn: BaseButton) -> void:
	if btn == null or not is_instance_valid(btn):
		return
	if btn.get_meta(UI_AUDIO_META, false):
		return
	btn.set_meta(UI_AUDIO_META, true)
	if not btn.mouse_entered.is_connected(_on_ui_button_hover):
		btn.mouse_entered.connect(_on_ui_button_hover.bind(btn))
	if not btn.pressed.is_connected(_on_ui_button_pressed):
		btn.pressed.connect(_on_ui_button_pressed.bind(btn))
	# Foco teclado / gamepad
	if btn.has_signal("focus_entered") and not btn.focus_entered.is_connected(_on_ui_button_hover):
		btn.focus_entered.connect(_on_ui_button_hover.bind(btn))


func _on_ui_button_hover(btn: BaseButton = null) -> void:
	if btn != null and (btn.disabled or not btn.visible):
		return
	tocar_ui_hover()


func _on_ui_button_pressed(btn: BaseButton = null) -> void:
	if btn != null and btn.disabled:
		return
	tocar_ui_click(false)

