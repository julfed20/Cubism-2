extends Node
# Menu music that survives scene changes between menu screens, so the loop
# does not restart every time the player opens Settings/Contracts/etc.
# Lobby and Game have their own music players; this manager stays silent
# there to avoid two tracks playing at once.

const MENU_SCENES: Array[String] = [
	"res://scenes/MainMenu.tscn",
	"res://scenes/Settings.tscn",
	"res://scenes/Contracts.tscn",
	"res://scenes/CreateRoom.tscn",
	"res://scenes/JoinRoom.tscn",
	"res://scenes/LevelSelect.tscn",
]
const MENU_MUSIC_PATH: String = "res://sounds/music/lobby_music.ogg"

var _player: AudioStreamPlayer
var _check_timer: float = 0.0


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.name = "MenuMusic"
	_player.bus = "Music"
	_player.volume_db = -6.0
	var stream: AudioStreamOggVorbis = load(MENU_MUSIC_PATH) as AudioStreamOggVorbis
	if stream != null:
		stream.loop = true
	_player.stream = stream
	add_child(_player)
	_update_playback()


func _process(delta: float) -> void:
	_check_timer -= delta
	if _check_timer > 0.0:
		return
	_check_timer = 0.5
	_update_playback()


func _update_playback() -> void:
	if _player == null or _player.stream == null:
		return
	var scene: Node = get_tree().current_scene
	var scene_path: String = scene.scene_file_path if scene != null else ""
	var should_play: bool = scene_path in MENU_SCENES
	if should_play and not _player.playing:
		_player.play()
	elif not should_play and _player.playing:
		_player.stop()
