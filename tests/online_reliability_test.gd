extends SceneTree
# Regression: online reliability (PC + phone must actually connect).
# Live probes of the real matchmaker (2026-12-23) showed it serves dead
# rooms FIFO until they "fill up" (classic 4, battle royale 20), accepts
# empty-OID rooms, and answers no_room instantly. The client therefore
# needs bounded backoff (never a tight reconnect loop), long find
# retries that burn dead rooms, a web gate, and translated statuses.
# No network is touched here.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	var nm: GDScript = load("res://autoloads/NetworkManager.gd")
	# Web gate: ENet/UDP + Noray TCP cannot work in a browser export.
	_check(not nm.platform_online_supported(true), "web must be gated")
	_check(nm.platform_online_supported(false), "desktop/mobile online allowed")
	# Backoff: first retry is quick, then it grows and stays bounded.
	_check(nm.mm_retry_delay(1) == 1.0, "first mm retry after 1s")
	_check(nm.mm_retry_delay(2) > nm.mm_retry_delay(1), "mm backoff grows")
	_check(nm.mm_retry_delay(3) > nm.mm_retry_delay(2), "mm backoff keeps growing")
	_check(nm.mm_retry_delay(50) <= 15.0, "mm backoff is capped, no tight loop")
	_check(nm.mm_retry_delay(50) >= 1.0, "mm retry never spins instantly")
	# Dead-room burning: a dead battle-royale room can be served 19
	# times, so the client must outlast that before giving up.
	_check(nm.find_should_retry(1, 10.0), "retry after first dead room")
	_check(nm.find_should_retry(19, 120.0), "retry past 19 dead BR servings")
	_check(not nm.find_should_retry(24, 120.0), "join attempts are bounded")
	_check(not nm.find_should_retry(1, 9999.0), "find search time is bounded")
	# Every status the player can see is translated RU + SAH.
	var status_keys: Array[String] = [
		nm.STATUS_WAKING, nm.STATUS_CONNECTING, nm.STATUS_PREPARING,
		nm.STATUS_CREATING, nm.STATUS_SEARCHING, nm.STATUS_NO_ROOMS,
		nm.STATUS_ROOM_FOUND, nm.STATUS_ROOM_DEAD, nm.STATUS_CONNECTED,
		nm.STATUS_WAITING_PLAYERS, nm.STATUS_RECONNECTING,
		nm.STATUS_WEB_UNSUPPORTED, nm.STATUS_SETUP_FAILED,
		nm.STATUS_SERVER_UNREACHABLE, nm.STATUS_HOST_NO_ANSWER,
		"Room code: %s • %s • %s",
		"Waiting for players… Friend: Find Match → %s → %s → Play",
		"Connected! Waiting for the host to start…",
		"Players ready: %d. Press Start Game!",
		"Online play: Windows / Android version",
	]
	var translations: Dictionary = LanguageManager.TRANSLATIONS
	for lang: String in ["ru", "sah"]:
		var entries: Dictionary = translations[lang]
		for key: String in status_keys:
			_check(entries.has(key), "missing %s translation: %s" % [lang, key])
			_check(not str(entries.get(key, "")).is_empty(),
				"empty %s translation: %s" % [lang, key])
	# Lobby/Create/Join must listen to status + errors (no silent hang).
	for path: String in ["res://scripts/lobby.gd", "res://scripts/create_room.gd",
			"res://scripts/join_room.gd"]:
		var source: String = FileAccess.get_file_as_string(path)
		_check(source.contains("status_changed"), path + " shows live status")
		_check(source.contains("network_error"), path + " shows final errors")
	# The empty-OID poison room must never be published again.
	var nm_source: String = FileAccess.get_file_as_string("res://autoloads/NetworkManager.gd")
	_check(nm_source.contains("room_id.is_empty()"),
		"create_room guards empty OID")
	_check(not nm_source.contains("_reconnect_attempted"),
		"old infinite-reconnect flag is gone")
	# Web gate on the room screens themselves: every control that
	# starts online play is off, Back stays live, and a network
	# error must not resurrect Create (it used to re-enable it).
	var join_scene: PackedScene = load("res://scenes/JoinRoom.tscn")
	_check(join_scene != null, "JoinRoom scene failed to load")
	if join_scene != null:
		var join_room: Control = join_scene.instantiate() as Control
		root.add_child(join_room)
		await process_frame
		join_room.call("_apply_online_gate", false)
		for node: Node in join_room.find_children("*", "BaseButton", true, false):
			var button := node as BaseButton
			if button.name == "Back":
				_check(not button.disabled, "JoinRoom Back disabled on web")
			else:
				_check(button.disabled,
					"JoinRoom %s stays live on web" % button.name)
		var join_status := join_room.get_node_or_null("Status") as Label
		_check(join_status != null and join_status.text.length() > 20,
			"JoinRoom web status explanation missing")
		join_room.queue_free()
		await process_frame
	var create_scene: PackedScene = load("res://scenes/CreateRoom.tscn")
	_check(create_scene != null, "CreateRoom scene failed to load")
	if create_scene != null:
		var create_room: Control = create_scene.instantiate() as Control
		root.add_child(create_room)
		await process_frame
		create_room.call("_apply_online_gate", false)
		var create_button := create_room.find_child("Create", true, false) as Button
		var back_button := create_room.find_child("Back", true, false) as Button
		_check(create_button != null and create_button.disabled,
			"Create stays live on web")
		_check(back_button != null and not back_button.disabled,
			"CreateRoom Back disabled on web")
		# The error handler re-enables Create only where online
		# can work; pin that line (desktop test cannot fake web).
		var create_source: String = FileAccess.get_file_as_string(
			"res://scripts/create_room.gd")
		_check(create_source.contains(
			"create_button.disabled = not NetworkManager.online_supported()"),
			"CreateRoom error handler can resurrect Create on web")
		create_room.queue_free()
		await process_frame
	quit(0 if failures == 0 else 1)
