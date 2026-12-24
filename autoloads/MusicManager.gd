extends Node
# Central soundtrack for the whole game (owner request 2026-12-23: one
# menu loop and one match loop got boring). Every situation has its own
# playlist of CC0 tracks (see sounds/README.md) and the manager rotates
# through it in shuffled order without repeats, crossfading between
# tracks instead of looping one song forever:
#
#   menu             main menu / settings / contracts / shop / rooms
#   lobby            waiting for players
#   classic          endless zombie waves, early game
#   classic_intense  classic from wave 6 on
#   battle_royale    BR match
#   boss             while a zombie boss is alive
#   finished         match over panel
#
# A new wave also brings a new track, a boss fight switches to boss
# music immediately and back afterwards, and pausing ducks the music
# instead of leaving it blasting over the pause overlay. Scene-local
# music players (Lobby/Game) are intentionally empty: this autoload is
# the single source of music, so two tracks can never overlap.

const MENU_SCENES: Array[String] = [
	"res://scenes/MainMenu.tscn",
	"res://scenes/Settings.tscn",
	"res://scenes/Contracts.tscn",
	"res://scenes/CreateRoom.tscn",
	"res://scenes/JoinRoom.tscn",
	"res://scenes/LevelSelect.tscn",
	"res://scenes/Shop.tscn",
]
const LOBBY_SCENE: String = "res://scenes/Lobby.tscn"
const GAME_SCENE: String = "res://scenes/Game.tscn"

const CONTEXT_MENU: String = "menu"
const CONTEXT_LOBBY: String = "lobby"
const CONTEXT_CLASSIC: String = "classic"
const CONTEXT_CLASSIC_INTENSE: String = "classic_intense"
const CONTEXT_BATTLE_ROYALE: String = "battle_royale"
const CONTEXT_BOSS: String = "boss"
const CONTEXT_FINISHED: String = "finished"

## Classic switches to the intense playlist from this wave on.
const INTENSE_FROM_WAVE: int = 6
const CROSSFADE_SECONDS: float = 1.6
const BOSS_CROSSFADE_SECONDS: float = 0.9
const PAUSE_DUCK_DB: float = -13.0
const SILENCE_DB: float = -60.0

# "repeats" is how many seamless loops a short track plays before the
# rotation moves on, so every track gets roughly a minute of airtime.
const PLAYLISTS: Dictionary = {
	CONTEXT_MENU: [
		{"path": "res://sounds/music/lobby_music.ogg",
				"title": "Forest Menu", "repeats": 1},
		{"path": "res://sounds/music/menu_zombie_groove.ogg",
				"title": "Koryaga Groove", "repeats": 2},
		{"path": "res://sounds/music/menu_banana_jazz.ogg",
				"title": "Banana Jazz", "repeats": 1},
		{"path": "res://sounds/music/menu_swing.ogg",
				"title": "Swinging Sweet", "repeats": 2},
	],
	CONTEXT_LOBBY: [
		{"path": "res://sounds/music/lobby_wisdom.ogg",
				"title": "A Brand New Wisdom", "repeats": 3},
		{"path": "res://sounds/music/lobby_just_saying.ogg",
				"title": "Just Saying Tho", "repeats": 2},
		{"path": "res://sounds/music/lobby_music.ogg",
				"title": "Forest Menu", "repeats": 1},
	],
	CONTEXT_CLASSIC: [
		{"path": "res://sounds/music/match_music.ogg",
				"title": "Koryaga Run", "repeats": 1},
		{"path": "res://sounds/music/classic_chip_1.ogg",
				"title": "Root Chiptune 1", "repeats": 2},
		{"path": "res://sounds/music/classic_chip_2.ogg",
				"title": "Root Chiptune 2", "repeats": 2},
	],
	CONTEXT_CLASSIC_INTENSE: [
		{"path": "res://sounds/music/classic_chip_3.ogg",
				"title": "Root Chiptune 3", "repeats": 2},
		{"path": "res://sounds/music/battle_techno.ogg",
				"title": "Technological Messup", "repeats": 1},
		{"path": "res://sounds/music/classic_chip_2.ogg",
				"title": "Root Chiptune 2", "repeats": 2},
	],
	CONTEXT_BATTLE_ROYALE: [
		{"path": "res://sounds/music/battle_techno.ogg",
				"title": "Technological Messup", "repeats": 1},
		{"path": "res://sounds/music/battle_cynic.ogg",
				"title": "Cynic Battle", "repeats": 2},
		{"path": "res://sounds/music/classic_chip_3.ogg",
				"title": "Root Chiptune 3", "repeats": 2},
	],
	CONTEXT_BOSS: [
		{"path": "res://sounds/music/boss_epic.ogg",
				"title": "Epic Boss Battle", "repeats": 1},
		{"path": "res://sounds/music/battle_cynic.ogg",
				"title": "Cynic Battle", "repeats": 2},
	],
	CONTEXT_FINISHED: [
		{"path": "res://sounds/music/ending_chip.ogg",
				"title": "Ending Chiptune", "repeats": 1},
		{"path": "res://sounds/music/menu_zombie_groove.ogg",
				"title": "Koryaga Groove", "repeats": 2},
	],
}

const CONTEXT_VOLUME_DB: Dictionary = {
	CONTEXT_MENU: -7.0,
	CONTEXT_LOBBY: -8.0,
	CONTEXT_CLASSIC: -7.5,
	CONTEXT_CLASSIC_INTENSE: -7.0,
	CONTEXT_BATTLE_ROYALE: -7.0,
	CONTEXT_BOSS: -5.5,
	CONTEXT_FINISHED: -8.0,
}

## Contexts where clearing into a new wave also rotates the track.
const WAVE_ADVANCE_CONTEXTS: Array[String] = [
	CONTEXT_CLASSIC, CONTEXT_CLASSIC_INTENSE, CONTEXT_BATTLE_ROYALE,
]

var _players: Array[AudioStreamPlayer] = []
var _current: AudioStreamPlayer = null
var _previous: AudioStreamPlayer = null
var _context: String = ""
var _track_path: String = ""
var _track_title: String = ""
var _slot_elapsed: float = 0.0
var _slot_duration: float = 0.0
var _fade_elapsed: float = 0.0
var _fade_duration: float = 0.0
var _current_volume_db: float = -7.0
var _previous_volume_db: float = -7.0
var _duck_db: float = 0.0
var _poll_timer: float = 0.0
var _last_wave: int = 0
var _bags: Dictionary = {}
var _rng := RandomNumberGenerator.new()


## Winter event: the original sleigh-bell loop joins (and leads) the
## menu and lobby playlists in December-January.
const WINTER_TRACK: Dictionary = {
	"path": "res://sounds/music/menu_winter_bells.ogg",
	"title": "Winter Bells", "repeats": 2,
}


static func playlist_for(context: String) -> Array:
	var playlist: Array = PLAYLISTS.get(context, [])
	if context in [CONTEXT_MENU, CONTEXT_LOBBY] and WinterTheme.is_active():
		return [WINTER_TRACK] + playlist
	return playlist


static func all_track_paths() -> Array[String]:
	var paths: Array[String] = []
	for context: String in PLAYLISTS:
		for entry: Dictionary in playlist_for(context):
			var path: String = String(entry["path"])
			if path not in paths:
				paths.append(path)
	return paths


## Pure context decision, unit-tested in tests/music_variety_test.gd.
static func context_for_scene(scene_path: String, game_mode: String,
		wave: int, boss_alive: bool, match_finished: bool) -> String:
	if scene_path in MENU_SCENES:
		return CONTEXT_MENU
	if scene_path == LOBBY_SCENE:
		return CONTEXT_LOBBY
	if scene_path != GAME_SCENE:
		return ""
	if match_finished:
		return CONTEXT_FINISHED
	if boss_alive:
		return CONTEXT_BOSS
	if game_mode == "battle_royale":
		return CONTEXT_BATTLE_ROYALE
	if wave >= INTENSE_FROM_WAVE:
		return CONTEXT_CLASSIC_INTENSE
	return CONTEXT_CLASSIC


## A shuffled order of playlist indices that never starts with the
## track that is already playing (when there is an alternative).
static func make_bag(count: int, avoid_index: int,
		seed_value: int) -> Array[int]:
	var bag: Array[int] = []
	for i: int in count:
		bag.append(i)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i: int in range(count - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: int = bag[i]
		bag[i] = bag[j]
		bag[j] = tmp
	if count > 1 and bag[0] == avoid_index:
		var tmp: int = bag[0]
		bag[0] = bag[count - 1]
		bag[count - 1] = tmp
	return bag


func _ready() -> void:
	# Music (and its crossfades / pause ducking) must keep running
	# while the match tree is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	for player_name: String in ["MenuMusic", "MusicCrossfade"]:
		var player := AudioStreamPlayer.new()
		player.name = player_name
		player.bus = "Music"
		player.volume_db = SILENCE_DB
		player.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(player)
		_players.append(player)
	_poll_context()


func get_current_context() -> String:
	return _context


func get_current_track_path() -> String:
	return _track_path


func get_current_track_title() -> String:
	return _track_title


## Skip to the next track of the current playlist (Settings button).
func next_track() -> void:
	if _context != "":
		_play_next(_context, 0.8)


func _process(delta: float) -> void:
	_poll_timer -= delta
	if _poll_timer <= 0.0:
		_poll_timer = 0.25
		_poll_context()
	_update_duck(delta)
	if _current != null and _context != "":
		_slot_elapsed += delta
		if _previous == null and _slot_duration > 0.0 \
				and _slot_elapsed >= _slot_duration - CROSSFADE_SECONDS:
			_play_next(_context, CROSSFADE_SECONDS)
	_update_fade(delta)


func _poll_context() -> void:
	var scene: Node = get_tree().current_scene
	var scene_path: String = scene.scene_file_path if scene != null else ""
	var game_mode: String = ""
	var wave: int = 0
	var boss_alive: bool = false
	var match_finished: bool = false
	if scene_path == GAME_SCENE and scene != null:
		var network: Node = get_node_or_null("/root/NetworkManager")
		if network != null:
			game_mode = String(network.get("game_mode"))
		wave = int(scene.get("wave_number"))
		match_finished = bool(scene.get("match_finished"))
		if scene.has_method("get_boss_hud_state"):
			var boss_state: Dictionary = scene.call("get_boss_hud_state")
			boss_alive = bool(boss_state.get("visible", false))
	var context: String = context_for_scene(scene_path, game_mode, wave,
			boss_alive, match_finished)
	if context != _context:
		_switch_context(context)
	elif wave > _last_wave and _last_wave >= 1 \
			and context in WAVE_ADVANCE_CONTEXTS:
		# New wave, new song: variety the player actually notices.
		_play_next(context, 1.2)
	_last_wave = wave


func _switch_context(context: String) -> void:
	_context = context
	if context == "":
		_fade_to_silence()
		return
	var fade: float = BOSS_CROSSFADE_SECONDS if context == CONTEXT_BOSS \
			else CROSSFADE_SECONDS
	_play_next(context, fade)


func _play_next(context: String, fade_seconds: float) -> void:
	var playlist: Array = playlist_for(context)
	if playlist.is_empty():
		return
	var index: int = _draw_index(context, playlist)
	var entry: Dictionary = playlist[index]
	var stream: AudioStreamOggVorbis = load(String(entry["path"])) \
			as AudioStreamOggVorbis
	if stream == null:
		push_warning("MusicManager: cannot load " + String(entry["path"]))
		return
	stream.loop = true
	var player: AudioStreamPlayer = _free_player()
	player.stream = stream
	player.volume_db = SILENCE_DB
	player.play()
	if _previous != null and _previous != player:
		_previous.stop()
	_previous = _current
	_previous_volume_db = _current_volume_db
	_current = player
	_current_volume_db = float(CONTEXT_VOLUME_DB.get(context, -7.0))
	_track_path = String(entry["path"])
	_track_title = String(entry["title"])
	_slot_elapsed = 0.0
	_slot_duration = maxf(stream.get_length(), 1.0) \
			* float(entry.get("repeats", 1))
	_fade_elapsed = 0.0
	_fade_duration = maxf(fade_seconds, 0.01)


func _fade_to_silence() -> void:
	if _previous != null:
		_previous.stop()
	_previous = _current
	_previous_volume_db = _current_volume_db
	_current = null
	_track_path = ""
	_track_title = ""
	_slot_duration = 0.0
	_fade_elapsed = 0.0
	_fade_duration = CROSSFADE_SECONDS


func _free_player() -> AudioStreamPlayer:
	for player: AudioStreamPlayer in _players:
		if player != _current and player != _previous:
			return player
	# Both busy (a fade is still running): reuse the fading-out one.
	if _previous != null:
		_previous.stop()
		var reused: AudioStreamPlayer = _previous
		_previous = null
		return reused
	return _players[0]


func _draw_index(context: String, playlist: Array) -> int:
	var avoid_index: int = -1
	for i: int in playlist.size():
		if String(playlist[i]["path"]) == _track_path:
			avoid_index = i
	var bag: Array = _bags.get(context, [])
	if bag.is_empty():
		bag = make_bag(playlist.size(), avoid_index, _rng.randi())
	elif playlist.size() > 1 and int(bag[0]) == avoid_index:
		bag.append(bag.pop_front())
	var index: int = int(bag.pop_front())
	_bags[context] = bag
	return index


func _update_duck(delta: float) -> void:
	var duck_target: float = 0.0
	if get_tree().paused and _context in WAVE_ADVANCE_CONTEXTS + [CONTEXT_BOSS]:
		duck_target = PAUSE_DUCK_DB
	_duck_db = move_toward(_duck_db, duck_target, 30.0 * delta)


func _update_fade(delta: float) -> void:
	if _fade_duration <= 0.0:
		_apply_volumes(1.0)
		return
	_fade_elapsed += delta
	var t: float = clampf(_fade_elapsed / _fade_duration, 0.0, 1.0)
	_apply_volumes(t)
	if t >= 1.0:
		if _previous != null:
			_previous.stop()
			_previous = null
		_fade_duration = 0.0


func _apply_volumes(t: float) -> void:
	# Equal-power crossfade so the middle does not dip in loudness.
	if _current != null:
		var gain: float = sin(t * PI * 0.5)
		_current.volume_db = _current_volume_db + _duck_db \
				+ (20.0 * log(maxf(gain, 0.001)) / log(10.0) if t < 1.0 else 0.0)
	if _previous != null:
		var gain: float = cos(t * PI * 0.5)
		_previous.volume_db = _previous_volume_db + _duck_db \
				+ 20.0 * log(maxf(gain, 0.001)) / log(10.0)
