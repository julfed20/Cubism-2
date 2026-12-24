extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (autoloads required)
# Regression: secret boss (roadmap layer 2, first secret). Opening
# every chest by wave 6 of a classic run wakes the golden Chest
# Keeper; the discovery persists in the secret collection.

var failures: int = 0


class StubGame:
	extends Node2D
	var zone_center: Vector2 = Vector2.ZERO
	var boss_defeated_secret: bool = false
	var boss_defeated_calls: int = 0

	func drop_zombie_rewards(_at: Vector2, _bonus: int = 0,
			_is_boss: bool = false) -> void:
		pass

	func on_boss_defeated(secret_boss: bool = false,
			_at: Vector2 = Vector2.ZERO) -> void:
		boss_defeated_calls += 1
		boss_defeated_secret = secret_boss


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	var game_script: GDScript = load("res://scripts/game.gd") as GDScript

	# Trigger: all chests, classic, by wave 6, once.
	_check(game_script.secret_boss_trigger(4, 4, 3, false, false,
			false, false),
			"all Island chests by wave 3 must wake the keeper")
	_check(game_script.secret_boss_trigger(8, 8, 6, false, false,
			false, false),
			"all Desert chests on wave 6 must wake the keeper")
	_check(not game_script.secret_boss_trigger(3, 4, 3, false, false,
			false, false),
			"one chest left must not wake the keeper")
	_check(not game_script.secret_boss_trigger(4, 4, 7, false, false,
			false, false),
			"late chest sweep must not wake the keeper")
	_check(not game_script.secret_boss_trigger(16, 16, 2, true, false,
			false, false),
			"Battle Royale must not wake the keeper")
	_check(not game_script.secret_boss_trigger(4, 4, 3, false, true,
			false, false),
			"opening ring must not wake the keeper")
	_check(not game_script.secret_boss_trigger(4, 4, 3, false, false,
			true, false),
			"tutorial must not wake the keeper")
	_check(not game_script.secret_boss_trigger(4, 4, 3, false, false,
			false, true),
			"keeper must wake only once per match")
	_check(not game_script.secret_boss_trigger(2, 2, 2, false, false,
			false, false),
			"a 2-chest map is too trivial for the secret")
	_check(game_script.secret_boss_hp(3) > 400.0
			and game_script.secret_boss_hp(6)
			> game_script.secret_boss_hp(3),
			"keeper hp must be a boss wall that grows with wave")

	# Chest counter status translates with its numbers (RU).
	var previous_locale: String = TranslationServer.get_locale()
	TranslationServer.set_locale("ru")
	_check(game_script.translate_match_status(
			"Chests opened: 2/4 — something stirs…")
			== "Сундуков открыто: 2/4 — что-то шевелится…",
			"chest counter status does not translate")
	TranslationServer.set_locale(previous_locale)
	var language_source: String = FileAccess.get_file_as_string(
			"res://autoloads/LanguageManager.gd")
	_check(language_source.contains("ХРАНИТЕЛЬ СУНДУКОВ"),
			"Russian keeper text missing")
	_check(language_source.contains("СУНДУК ХАРАБЫЛА"),
			"SAH keeper text missing")

	# Secret collection persists and celebrates only the first time.
	GameState.secrets_found.erase("test_secret")
	_check(GameState.mark_secret_found("test_secret"),
			"first discovery must report first_time")
	_check(GameState.secret_found("test_secret"),
			"discovery must be recorded")
	_check(not GameState.mark_secret_found("test_secret"),
			"second discovery must not be first_time again")
	GameState.secrets_found.erase("test_secret")
	GameState._save_progress()

	# The keeper itself: boss mechanics, gold look, sack, name plate,
	# and its death reports the secret to the game.
	var arena := StubGame.new()
	arena.zone_center = Vector2(30000, 30000)
	root.add_child(arena)
	current_scene = arena
	var keeper: GameZombie = load("res://scenes/objects/Zombie.tscn") \
			.instantiate() as GameZombie
	keeper.name = "SecretBossTest"
	keeper.zombie_id = "secret_boss_wave3"
	keeper.is_boss = true
	keeper.is_secret_boss = true
	keeper.hunts_always = true
	keeper.speed = 62.0
	keeper.get_node("Health").set("max_health", 455.0)
	keeper.get_node("Health").set("current_health", 455.0)
	keeper.global_position = Vector2(30000, 30000)
	arena.add_child(keeper)
	await process_frame
	_check(keeper.modulate.is_equal_approx(GameZombie.CARAVAN_TINT),
			"keeper is not tinted gold")
	_check(keeper.get_node_or_null("SecretBossMark") != null,
			"keeper gold ring mark missing")
	_check(keeper.get_node_or_null("LootSack") != null,
			"keeper loot sack missing")
	var plate: Label = keeper.get_node_or_null("BossPlate") as Label
	_check(plate != null and plate.text.length() > 0
			and plate.text != "ZOMBIE BOSS",
			"keeper name plate must differ from the normal boss")
	keeper.take_damage(9999.0, Vector2(29900, 30000), 100.0)
	_check(arena.boss_defeated_calls == 1
			and arena.boss_defeated_secret,
			"keeper death must report the secret defeat")

	# Wiring guards: chest opens reach the counter in single player,
	# and the keeper replicates to clients + late joiners.
	var chest_source: String = FileAccess.get_file_as_string(
			"res://scripts/chest.gd")
	_check(chest_source.contains("notify_chest_opened"),
			"chest open must notify the game")
	var game_source: String = FileAccess.get_file_as_string(
			"res://scripts/game.gd")
	_check(game_source.contains("secret_boss_"),
			"late-joiner sync must include the keeper")
	_check(game_source.contains("\"secret_boss\""),
			"secret_boss analytics event missing")

	quit(0 if failures == 0 else 1)
