extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (autoloads required)
# Regression: secrets shelf on the contracts screen (roadmap
# layer 3) -- Dark Hunter (15 kills in one eclipse) and Thunder
# Lord (10 lightning kills in one storm) and Family Reunion
# (splitter + all minis in 6 s) join the Chest Keeper.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _labels_text(node: Node) -> String:
	var text: String = ""
	if node is Label:
		text += (node as Label).text + "\n"
	for child: Node in node.get_children():
		text += _labels_text(child)
	return text


func _run() -> void:
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	var game_script: GDScript = load("res://scripts/game.gd") as GDScript

	# Threshold: 14 kills in the dark is not the secret, 15 is.
	_check(not game_script.eclipse_secret_reached(0),
			"zero eclipse kills must not reach the secret")
	_check(not game_script.eclipse_secret_reached(14),
			"14 eclipse kills must not reach the secret")
	_check(game_script.eclipse_secret_reached(15),
			"15 eclipse kills must reach the Dark Hunter secret")
	_check(game_script.eclipse_secret_reached(40),
			"past-threshold eclipse kills must stay reached")

	# Catalog: all shipped secrets are on the shelf, in order.
	_check(GameState.SECRET_IDS == ["chest_keeper", "dark_hunter",
			"thunder_lord", "family_reunion", "rift_child", "matador",
			"wind_rider", "silenced_mender", "mole_whacker",
			"first_to_crate", "anti_air", "sudden_guest", "cut_the_line",
			"golden_catch", "doorstep", "caught_thief", "friendly_fire",
			"ice_statues", "acid_bath", "chain_reaction", "whirlpool",
			"wildfire"],
			"secret shelf catalog must list all shipped secrets")

	# Count only counts shelf secrets, not unknown legacy ids.
	var saved: Dictionary = GameState.secrets_found.duplicate()
	GameState.secrets_found = {"chest_keeper": true, "legacy_x": true}
	_check(GameState.secrets_found_count() == 1,
			"secrets_found_count must ignore unknown ids")

	# Shelf scene: found secret named, locked one stays ??? + hint.
	var scene: PackedScene = load("res://scenes/Contracts.tscn")
	var screen: Node = scene.instantiate()
	root.add_child(screen)
	await process_frame
	await process_frame
	var shelf: Node = screen.get_node_or_null(
			"Margin/Content/Scroll/Column/SecretsShelf")
	_check(shelf != null, "contracts screen must show the secrets shelf")
	if shelf != null:
		var text: String = _labels_text(shelf)
		_check(text.contains("1 / 22"),
				"shelf must show the found count")
		_check(text.contains("???"),
				"locked secret must stay a ??? silhouette")
		_check(not text.contains("DARK HUNTER")
				and not text.contains("THUNDER LORD")
				and not text.contains("FAMILY REUNION")
			and not text.contains("RIFT CHILD")
				and not text.contains("MATADOR")
				and not text.contains("WIND RIDER")
				and not text.contains("SILENCED MENDER")
				and not text.contains("MOLE WHACKER")
				and not text.contains("FIRST TO THE CRATE")
				and not text.contains("ANTI-AIR")
				and not text.contains("SUDDEN GUEST")
				and not text.contains("CUT THE LINE")
				and not text.contains("GOLDEN CATCH")
				and not text.contains("DOORSTEP")
				and not text.contains("CAUGHT THE THIEF")
				and not text.contains("FRIENDLY FIRE")
				and not text.contains("ICE STATUES")
				and not text.contains("ACID BATH")
				and not text.contains("CHAIN REACTION")
				and not text.contains("WHIRLPOOL")
				and not text.contains("WILDFIRE"),
				"locked secret names must not be spoiled")
	# Layout: the daily card's Play button must be on the first
	# screen (the shelf scrolls below it, never squeezes it out).
	var play_daily: Control = screen.find_child(
			"PlayDaily", true, false) as Control
	_check(play_daily != null, "daily card must have a Play button")
	if play_daily != null:
		var rect: Rect2 = play_daily.get_global_rect()
		_check(rect.position.y >= 0.0
				and rect.position.y + rect.size.y <= play_daily.get_viewport_rect().size.y + 1.0,
				"daily Play button must fit the first screen, rect=%s viewport=%s"
				% [rect, play_daily.get_viewport_rect().size])
	screen.queue_free()
	await process_frame

	# All found: names show, no silhouette left.
	GameState.secrets_found = {"chest_keeper": true,
			"dark_hunter": true, "thunder_lord": true,
			"family_reunion": true, "rift_child": true, "matador": true,
			"wind_rider": true, "silenced_mender": true,
			"mole_whacker": true, "first_to_crate": true,
			"anti_air": true, "sudden_guest": true,
			"cut_the_line": true, "golden_catch": true,
			"doorstep": true, "caught_thief": true,
			"friendly_fire": true,
			"ice_statues": true,
			"acid_bath": true,
			"chain_reaction": true,
			"whirlpool": true,
			"wildfire": true}
	screen = scene.instantiate()
	root.add_child(screen)
	await process_frame
	await process_frame
	shelf = screen.get_node_or_null("Margin/Content/Scroll/Column/SecretsShelf")
	if shelf != null:
		var text: String = _labels_text(shelf)
		_check(text.contains("22 / 22"), "full shelf must show 22 / 22")
		_check(not text.contains("???"),
				"full shelf must have no locked silhouette")
	screen.queue_free()
	await process_frame
	GameState.secrets_found = saved

	# Wiring: eclipse kills feed the secret, analytics event exists.
	var game_source: String = FileAccess.get_file_as_string(
			"res://scripts/game.gd")
	_check(game_source.contains("_note_eclipse_kill()"),
			"kill credit must feed the eclipse secret")
	_check(game_source.contains("\"secret_dark_hunter\""),
			"secret_dark_hunter analytics event missing")
	_check(game_source.contains("_eclipse_kills = 0"),
			"eclipse kill counter must reset per eclipse")

	quit(0 if failures == 0 else 1)
