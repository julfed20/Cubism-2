extends SceneTree
# godot --headless --path . --script res://tests/audio_assets_test.gd
# Regression: every gameplay/UI sound the code asks for by filename must
# exist and load, music loops must exist, and the menu must have music
# (MusicManager autoload) instead of silence.

const SOUND_FILES: Array[String] = [
	"res://sounds/shoot_pistol.wav",
	"res://sounds/shoot_smg.wav",
	"res://sounds/shoot_shotgun.wav",
	"res://sounds/shoot_rifle.wav",
	"res://sounds/hit.wav",
	"res://sounds/zombie_hit.wav",
	"res://sounds/zombie_death.wav",
	"res://sounds/pickup.wav",
	"res://sounds/chest_open.wav",
	"res://sounds/heal.wav",
	"res://sounds/bomb_explosion.wav",
	"res://sounds/ui/click.wav",
	"res://sounds/ui/hover.wav",
	"res://sounds/ui/menu_open.wav",
	"res://sounds/ui/menu_close.wav",
	"res://sounds/ui/connect.wav",
	"res://sounds/ui/disconnect.wav",
	"res://sounds/ui/error.wav",
	"res://sounds/ui/empty_click.wav",
	"res://sounds/ui/player_hurt.wav",
	"res://sounds/ui/player_death.wav",
	"res://sounds/ui/step.wav",
	"res://sounds/ui/step_grass.wav",
	"res://sounds/ui/step_stone.wav",
	"res://sounds/ui/step_wood.wav",
	"res://sounds/music/lobby_music.ogg",
	"res://sounds/music/match_music.ogg",
	"res://sounds/music/menu_zombie_groove.ogg",
	"res://sounds/music/menu_banana_jazz.ogg",
	"res://sounds/music/menu_swing.ogg",
	"res://sounds/music/lobby_wisdom.ogg",
	"res://sounds/music/lobby_just_saying.ogg",
	"res://sounds/music/classic_chip_1.ogg",
	"res://sounds/music/classic_chip_2.ogg",
	"res://sounds/music/classic_chip_3.ogg",
	"res://sounds/music/battle_techno.ogg",
	"res://sounds/music/battle_cynic.ogg",
	"res://sounds/music/boss_epic.ogg",
	"res://sounds/music/ending_chip.ogg",
]

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	for path: String in SOUND_FILES:
		_check(ResourceLoader.exists(path), "Missing audio file: " + path)
		if ResourceLoader.exists(path):
			var stream: AudioStream = load(path) as AudioStream
			_check(stream != null, "Audio file does not load: " + path)
			if stream != null:
				_check(stream.get_length() > 0.03,
					"Audio file is suspiciously short: " + path)
	# Menu music: MusicManager autoload must exist with a loaded stream.
	var music_manager: Node = root.get_node_or_null("MusicManager")
	_check(music_manager != null, "MusicManager autoload is missing")
	if music_manager != null:
		await process_frame
		var player: AudioStreamPlayer = music_manager.get_node_or_null(
			"MenuMusic") as AudioStreamPlayer
		_check(player != null, "MusicManager has no MenuMusic player")
		if player != null:
			_check(player.stream != null, "MenuMusic player has no stream")
			_check(player.bus == &"Music", "MenuMusic is not on the Music bus")
	print("Audio assets regression failures: %d" % failures)
	quit(1 if failures > 0 else 0)
