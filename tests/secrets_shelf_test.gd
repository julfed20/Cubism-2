extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (autoloads required)
# Regression: second secret (Dark Hunter, 15 kills in one eclipse)
# + secrets shelf on the contracts screen (roadmap layer 3).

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

	# Catalog: both shipped secrets are on the shelf, in order.
	_check(GameState.SECRET_IDS == ["chest_keeper", "dark_hunter"],
			"secret shelf catalog must list both shipped secrets")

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
			"Margin/Content/SecretsShelf")
	_check(shelf != null, "contracts screen must show the secrets shelf")
	if shelf != null:
		var text: String = _labels_text(shelf)
		_check(text.contains("1 / 2"),
				"shelf must show the found count")
		_check(text.contains("???"),
				"locked secret must stay a ??? silhouette")
		_check(not text.contains("DARK HUNTER"),
				"locked secret name must not be spoiled")
	screen.queue_free()
	await process_frame

	# Both found: names show, no silhouette left.
	GameState.secrets_found = {"chest_keeper": true, "dark_hunter": true}
	screen = scene.instantiate()
	root.add_child(screen)
	await process_frame
	await process_frame
	shelf = screen.get_node_or_null("Margin/Content/SecretsShelf")
	if shelf != null:
		var text: String = _labels_text(shelf)
		_check(text.contains("2 / 2"), "full shelf must show 2 / 2")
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
