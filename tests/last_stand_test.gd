extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (autoloads required)
# Regression: Last Stand mercy -- once per match a lethal hit leaves the
# hero on exactly 1 HP behind a golden shield instead of killing, damage
# at low HP is quietly softened, respawning does not re-arm it.
# Owner rule (2026-12-23): the mercy is NEVER announced -- no HUD hint,
# no floating label, no translation strings. The player must feel the
# save was their own clutch, not the game rescuing them.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _clear_timers(player: GamePlayer) -> void:
	player.set("_invuln_timer", 0.0)
	player.set("_shield_timer", 0.0)
	player.set("_last_stand_timer", 0.0)


func _run() -> void:
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	var arena := Node2D.new()
	root.add_child(arena)
	current_scene = arena

	# Pure mercy math: full damage above 30% HP, softened at/below it.
	_check(GamePlayer.mercy_adjusted_damage(20.0, 100.0, 100.0) == 20.0,
		"mercy softened damage at full HP")
	_check(GamePlayer.mercy_adjusted_damage(20.0, 31.0, 100.0) == 20.0,
		"mercy softened damage above the threshold")
	_check(is_equal_approx(GamePlayer.mercy_adjusted_damage(20.0, 30.0, 100.0), 15.0),
		"mercy did not soften damage at the threshold")

	var player: GamePlayer = load("res://scenes/objects/Player.tscn").instantiate() as GamePlayer
	arena.add_child(player)
	player.global_position = Vector2(500, 500)
	await physics_frame
	_check(player.is_last_stand_available(), "last stand should start armed")

	var signals: Array = []
	player.last_stand_triggered.connect(func(_id: int) -> void: signals.append(1))

	# A lethal hit from full HP: survive on exactly 1 HP, shielded.
	_check(player.take_damage(999.0, player.global_position + Vector2.LEFT, 0.0),
		"lethal hit was not registered")
	_check(player.hp == 1.0, "last stand did not leave exactly 1 HP (hp=%s)" % player.hp)
	_check(not bool(player.get("_dead")), "hero died through last stand")
	_check(not player.is_last_stand_available(), "last stand stayed armed after triggering")
	_check(player.is_last_stand_active() and player.is_shielded(),
		"last stand shield is not active")
	_check(signals.size() == 1, "last_stand_triggered signal did not fire once")
	var label: Node = arena.get_node_or_null("LastStandLabel")
	_check(label == null,
		"a LastStandLabel was spawned -- the mercy must stay unannounced")

	# The shield window really blocks the follow-up hit.
	_check(not player.take_damage(50.0, player.global_position + Vector2.LEFT, 0.0),
		"damage landed during last stand shield")
	_check(player.hp == 1.0, "HP changed during last stand shield")

	# Respawn inside the same match must not re-arm the mercy.
	player.restore_respawn_state(player.global_position)
	_clear_timers(player)
	_check(not player.is_last_stand_available(), "respawn re-armed last stand")
	_check(player.take_damage(999.0, player.global_position + Vector2.LEFT, 0.0),
		"second lethal hit was not registered")
	_check(player.hp <= 0.0 and bool(player.get("_dead")),
		"hero survived a second lethal hit in the same match")

	# Low-HP softening in a real hit: 25 HP, 30 damage -> 22.5 taken,
	# hero walks away on 2.5 HP with last stand still armed.
	var player2: GamePlayer = load("res://scenes/objects/Player.tscn").instantiate() as GamePlayer
	arena.add_child(player2)
	player2.global_position = Vector2(900, 500)
	await physics_frame
	player2.health.set("current_health", 25.0)
	player2.hp = 25.0
	_check(player2.take_damage(30.0, player2.global_position + Vector2.LEFT, 0.0),
		"low-HP hit was not registered")
	_check(is_equal_approx(player2.hp, 2.5),
		"low-HP softening wrong (hp=%s, expected 2.5)" % player2.hp)
	_check(player2.is_last_stand_available(),
		"softened non-lethal hit consumed last stand")

	# Wiring: the mercy stays hidden (no hint text anywhere a player
	# could read it), owner RPC still delivers the wordless feedback.
	var hud_source: String = FileAccess.get_file_as_string("res://scripts/hud.gd")
	_check(not hud_source.contains("Last stand ready"),
		"HUD still hints at the last-stand mercy")
	_check(hud_source.contains("tr(\"Low health!\")"),
		"plain low-health warning missing from HUD")
	var language_source: String = FileAccess.get_file_as_string("res://autoloads/LanguageManager.gd")
	_check(not language_source.contains("LAST STAND"),
		"LAST STAND translation strings still present")
	_check(not language_source.contains("Последний шанс"),
		"Russian last-chance string still present")
	var player_source: String = FileAccess.get_file_as_string("res://scripts/player.gd")
	_check(not player_source.contains("_spawn_last_stand_label"),
		"player still spawns a last-stand label")
	_check(player_source.contains("show_last_stand.rpc_id"),
		"last stand owner RPC missing")

	print("Last stand regression failures: %d" % failures)
	quit(1 if failures > 0 else 0)
