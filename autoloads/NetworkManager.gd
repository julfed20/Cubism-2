extends Node

## Матчмейкер + noray + ENet.
## Хост создаёт комнату (create_room), клиенты подключаются (find_match).
##
## Reliability rules (learned from live probes of the real matchmaker
## 2026-12-23): the server serves rooms FIFO and keeps serving a room
## whose host already left until its player count fills up (classic 4,
## battle royale 20) or a ~30 s sweep removes it. It also accepts rooms
## with an empty Noray OID. So the client must never give up after one
## dead room: it keeps searching, burns dead rooms by re-finding, and
## always shows a human status instead of hanging silently. The
## matchmaker itself sleeps on Render (cold start ~17 s), so connecting
## retries with backoff for about a minute and says so on screen.

signal queued()
signal waiting_for_host(host_nickname: String)
signal match_found()
signal connected_to_server()
signal connection_failed()
signal server_disconnected()
signal network_error(message: String)
signal player_connected(id: int, player_name: String)
signal player_disconnected(id: int)
signal lobby_updated(players: Dictionary)
signal game_started_received(map_name: String, game_mode: String)
signal room_created(match_id: String)
## Human-readable progress for Create/Join/Lobby screens. `key` is an
## English source string for tr(); `args` fills its % placeholders.
signal status_changed(key: String, args: Array)

enum Mode { SINGLE, HOST, CLIENT }

const NORAY_HOST: String = "tomfol.io"
const NORAY_PORT: int = 8890
const MAX_PLAYERS: int = 20
const SNAPSHOT_BUFFER_MAX: int = 8
## One matchmaker connect attempt; Render cold start measured ~17 s.
const MATCHMAKER_CONNECT_TIMEOUT: float = 30.0
## Total budget for waking/connecting to the matchmaker.
const MATCHMAKER_TOTAL_TIMEOUT: float = 90.0
## How long find_match keeps searching (no_room + dead rooms) in total.
const FIND_TOTAL_SECONDS: float = 240.0
## Dead-room servings to burn through before giving up. A dead battle
## royale room can be served 19 times, so this must stay above that.
const JOIN_MAX_ATTEMPTS: int = 24
const FIND_RETRY_DELAY: float = 3.0
const REPLY_TIMEOUT: float = 15.0
const ENET_CONNECT_TIMEOUT: float = 10.0

const STATUS_WAKING: String = "Waking up the server… this can take up to a minute"
const STATUS_CONNECTING: String = "Connecting to the server…"
const STATUS_PREPARING: String = "Preparing connection…"
const STATUS_CREATING: String = "Creating room…"
const STATUS_SEARCHING: String = "Searching for a room…"
const STATUS_NO_ROOMS: String = "No open rooms yet. Ask your friend to create a room (%s, %s). Still searching…"
const STATUS_ROOM_FOUND: String = "Room found! Connecting to the host…"
const STATUS_ROOM_DEAD: String = "That room did not answer. Looking for another room… (try %d)"
const STATUS_CONNECTED: String = "Connected to the host!"
const STATUS_WAITING_PLAYERS: String = "Waiting for players…"
const STATUS_RECONNECTING: String = "Reconnecting to the server…"
const STATUS_WEB_UNSUPPORTED: String = "Online play is not available in the browser version yet. Play online in the Windows or Android version."
const STATUS_SETUP_FAILED: String = "Connection setup failed. Check your internet and try again."
const STATUS_SERVER_UNREACHABLE: String = "Could not reach the server. Check your internet and try again."
const STATUS_HOST_NO_ANSWER: String = "No answer from the host. Ask your friend to create the room again, then search again."

var matchmaker_url: String = "wss://matchmaker-jpk1.onrender.com"
var _mm_socket: WebSocketPeer = null
var _mm_connected: bool = false
var _queue_mode: String = "battle_royale"
var _queue_map: String = "Island"
var _queue_max: int = 20
var my_match_id: String = ""

var mode: Mode = Mode.SINGLE
var is_single: bool = true
var is_host: bool = false
var is_client: bool = false
var nickname: String = "Player"
var room_id: String = ""
var room_name: String = "Match"
var room_host_id: int = 1
var game_mode: String = "battle_royale"
var map_name: String = "Island"
var map_path: String = "res://scenes/maps/Island.tscn"
var current_map_index: int = 0
var game_started: bool = false
var my_id: int = 1
var room_players: Dictionary = {}

var _enet_peer: ENetMultiplayerPeer = null
var _noray_busy: bool = false
var _identity_ready: bool = false
var _got_noray_oid: bool = false
var _got_noray_pid: bool = false
var _endpoint_address: String = ""
var _endpoint_port: int = 0
var _match_emitted: bool = false
var _ping_timer: float = 20.0
var _snapshot_buffer: Array[Dictionary] = []
var _last_snapshot: Dictionary = {}
var _prev_snapshot: Dictionary = {}

# --- reliability state machine ---
var _action: String = ""  # "", "create" or "find" while the user waits
var _generation: int = 0  # bumped on reset/new action; cancels async work
var _action_elapsed: float = 0.0
var _mm_attempts: int = 0
var _mm_connect_timer: float = 0.0
var _mm_retry_timer: float = -1.0
var _reply_timer: float = -1.0
var _find_retry_timer: float = -1.0
var _join_attempts: int = 0
var _join_in_progress: bool = false
var _enet_connected: bool = false
var _enet_connect_timer: float = -1.0
var _hosting: bool = false  # room registered (or re-registering) as host
var _host_ready: bool = false  # ENet server is up, OID is valid
var _status_key: String = ""
var _status_args: Array = []


func _ready() -> void:
	Noray.on_oid.connect(_on_noray_oid)
	Noray.on_pid.connect(_on_noray_pid)
	Noray.on_connect_nat.connect(_on_noray_endpoint)
	Noray.on_connect_relay.connect(_on_noray_endpoint)
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_enet_connected)
	multiplayer.connection_failed.connect(_on_enet_connection_failed)
	multiplayer.server_disconnected.connect(_on_enet_server_disconnected)


func set_mode(new_mode: Mode) -> void:
	# The daily challenge is a single-player run; going online can
	# never carry its mutator into a shared match.
	if new_mode != Mode.SINGLE:
		GameState.clear_daily_challenge()
	mode = new_mode
	is_single = new_mode == Mode.SINGLE
	is_host = new_mode == Mode.HOST
	is_client = new_mode == Mode.CLIENT


# ============ PURE HELPERS (unit-tested) ============

static func platform_online_supported(is_web: bool) -> bool:
	# ENet/UDP and Noray's StreamPeerTCP do not exist in Godot web
	# exports, so the browser build cannot use this transport at all.
	return not is_web


func online_supported() -> bool:
	return platform_online_supported(OS.has_feature("web"))


static func mm_retry_delay(attempt: int) -> float:
	var delays: Array[float] = [1.0, 2.0, 4.0, 8.0, 15.0]
	return delays[clampi(attempt - 1, 0, delays.size() - 1)]


static func find_should_retry(join_attempts: int, elapsed: float) -> bool:
	return join_attempts < JOIN_MAX_ATTEMPTS and elapsed < FIND_TOTAL_SECONDS


func current_status_key() -> String:
	return _status_key


func current_status_args() -> Array:
	return _status_args


func _set_status(key: String, args: Array = []) -> void:
	_status_key = key
	_status_args = args
	if not key.is_empty():
		print("[Network] ", key % args if not args.is_empty() else key)
	status_changed.emit(key, args)


func _mode_label(p_mode: String) -> String:
	return tr("Classic mode") if p_mode == "classic" else tr("Battle Royale mode")


# ============ MATCHMAKER CONNECTION ============

func connect_to_matchmaker() -> void:
	if _mm_socket != null:
		var st: int = _mm_socket.get_ready_state()
		if st == WebSocketPeer.STATE_CONNECTING or st == WebSocketPeer.STATE_OPEN:
			return
	_mm_retry_timer = -1.0
	_mm_socket = WebSocketPeer.new()
	_mm_connected = false
	_mm_connect_timer = 0.0
	var error: int = _mm_socket.connect_to_url(matchmaker_url)
	if error != OK:
		_mm_socket = null
		_on_mm_unavailable()
		return
	print("[Matchmaker] Connecting to ", matchmaker_url)


func _on_mm_unavailable() -> void:
	# Bounded retries with backoff; never a tight reconnect loop.
	if _action == "" and not _hosting:
		return
	if _action != "" and _action_elapsed > MATCHMAKER_TOTAL_TIMEOUT and not _mm_connected:
		_fail_final(STATUS_SERVER_UNREACHABLE)
		return
	_mm_attempts += 1
	_mm_retry_timer = mm_retry_delay(_mm_attempts)
	_set_status(STATUS_WAKING if _action != "" else STATUS_RECONNECTING)


func _process(delta: float) -> void:
	if _action != "":
		_action_elapsed += delta
	# Scheduled matchmaker reconnect.
	if _mm_retry_timer > 0.0:
		_mm_retry_timer -= delta
		if _mm_retry_timer <= 0.0:
			connect_to_matchmaker()
	# Scheduled find_match retry (no_room / dead room).
	if _find_retry_timer > 0.0:
		_find_retry_timer -= delta
		if _find_retry_timer <= 0.0 and _action == "find":
			if _mm_connected:
				_send_find_match()
			else:
				connect_to_matchmaker()
	# Matchmaker reply timeout (room_created / match_ready / no_room).
	if _reply_timer > 0.0:
		_reply_timer -= delta
		if _reply_timer <= 0.0:
			_on_reply_timeout()
	# ENet client connect timeout.
	if _enet_connect_timer > 0.0:
		_enet_connect_timer -= delta
		if _enet_connect_timer <= 0.0 and not _enet_connected:
			print("[ENet] Connect timed out")
			_on_join_failed(_generation)
	if _mm_socket == null:
		return
	_mm_socket.poll()
	var state: int = _mm_socket.get_ready_state()
	if state == WebSocketPeer.STATE_CONNECTING:
		_mm_connect_timer += delta
		if _mm_connect_timer > 6.0 and _action != "" and _status_key == STATUS_CONNECTING:
			_set_status(STATUS_WAKING)
		if _mm_connect_timer >= MATCHMAKER_CONNECT_TIMEOUT:
			_mm_socket.close()
			_mm_socket = null
			_mm_connected = false
			_on_mm_unavailable()
			return
	if state == WebSocketPeer.STATE_OPEN:
		if not _mm_connected:
			_mm_connected = true
			_mm_attempts = 0
			print("[Matchmaker] Connected")
			_on_mm_connected()
		_ping_timer -= delta
		if _ping_timer <= 0.0:
			_ping_timer = 20.0
			_send_mm({"type": "ping"})
		while _mm_socket.get_available_packet_count() > 0:
			var packet: PackedByteArray = _mm_socket.get_packet()
			var parsed: Variant = JSON.parse_string(packet.get_string_from_utf8())
			if parsed is Dictionary:
				_handle_mm_message(parsed as Dictionary)
	elif state == WebSocketPeer.STATE_CLOSED:
		var close_code: int = _mm_socket.get_close_code()
		var close_reason: String = _mm_socket.get_close_reason()
		print("[Matchmaker] Connection closed. Code: %d, reason: %s" % [close_code, close_reason])
		_mm_socket = null
		_mm_connected = false
		_on_mm_unavailable()


func _on_mm_connected() -> void:
	if _action == "create":
		_begin_create(_generation)
	elif _action == "find" and not _join_in_progress and _find_retry_timer <= 0.0:
		_send_find_match()
	elif _hosting and _host_ready:
		# Re-register the same OID after a matchmaker restart/drop so
		# friends can still find this room.
		_send_create_room_message()


func _on_reply_timeout() -> void:
	if _action == "find" and not _join_in_progress:
		print("[Matchmaker] No reply to find_match; searching again")
		_send_find_match()
	elif _action == "create":
		print("[Matchmaker] No reply to create_room; reconnecting")
		if _mm_socket != null:
			_mm_socket.close()
			_mm_socket = null
		_mm_connected = false
		_on_mm_unavailable()


func _send_mm(message: Dictionary) -> void:
	if _mm_socket == null or _mm_socket.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return
	_mm_socket.send_text(JSON.stringify(message))


# ============ SNAPSHOT TRAJECTORY BUFFER ============

func push_snapshot(snapshot: Dictionary) -> void:
	if snapshot.is_empty():
		return
	_prev_snapshot = _last_snapshot
	_last_snapshot = snapshot
	_snapshot_buffer.append(snapshot)
	while _snapshot_buffer.size() > SNAPSHOT_BUFFER_MAX:
		_snapshot_buffer.pop_front()


func get_trajectory_for(id: String, is_zombie: bool) -> Dictionary:
	if _last_snapshot.is_empty() or _prev_snapshot.is_empty():
		return {}
	var key: String = "zombies" if is_zombie else "players"
	var last_group: Dictionary = _last_snapshot.get(key, {}) as Dictionary
	var prev_group: Dictionary = _prev_snapshot.get(key, {}) as Dictionary
	var last_data: Dictionary = last_group.get(id, {}) as Dictionary
	var prev_data: Dictionary = prev_group.get(id, {}) as Dictionary
	if last_data.is_empty():
		return {}
	var pos: Vector2 = Vector2(float(last_data.get("x", 0.0)), float(last_data.get("y", 0.0)))
	var vel: Vector2 = Vector2.ZERO
	# Teleports start a new movement epoch, never a long trajectory.
	var same_movement: bool = is_zombie or (
		int(last_data.get("movement_revision", 0)) == int(prev_data.get("movement_revision", 0))
	)
	if not prev_data.is_empty() and same_movement:
		vel = Vector2(
			float(last_data.get("x", 0.0)) - float(prev_data.get("x", 0.0)),
			float(last_data.get("y", 0.0)) - float(prev_data.get("y", 0.0))
		)
	return {"pos": pos, "vel": vel}


func clear_snapshots() -> void:
	_snapshot_buffer.clear()
	_last_snapshot.clear()
	_prev_snapshot.clear()


# ============ CREATE ROOM (хост) ============

func create_room(p_mode: String = "battle_royale", p_map_name: String = "Island", p_max: int = 20) -> void:
	if not online_supported():
		_fail_final(STATUS_WEB_UNSUPPORTED)
		return
	if _action != "":
		return
	_generation += 1
	_action = "create"
	_action_elapsed = 0.0
	_join_attempts = 0
	_queue_mode = _normalize_mode(p_mode)
	_queue_map = MapManager.normalize_name(p_map_name)
	_queue_max = clampi(p_max, 2, 20)
	game_mode = _queue_mode
	map_name = _queue_map
	map_path = "res://scenes/maps/%s.tscn" % map_name
	current_map_index = MapManager.index_for_name(map_name)
	nickname = SettingsManager.nickname
	if nickname.strip_edges().is_empty():
		nickname = "Player"
	_match_emitted = false
	game_started = false
	_set_status(STATUS_CONNECTING if not _mm_connected else STATUS_PREPARING)
	if _mm_connected:
		_begin_create(_generation)
	else:
		connect_to_matchmaker()


func _begin_create(gen: int) -> void:
	if gen != _generation or _action != "create":
		return
	if _host_ready:
		_send_create_room_message()
		return
	_set_status(STATUS_PREPARING)
	var error: int = await _host_room_via_noray(gen)
	if gen != _generation or _action != "create":
		return
	if error != OK:
		# Never publish a room without a valid OID: the matchmaker
		# would happily serve that poisoned room to every finder.
		_fail_final(STATUS_SETUP_FAILED)
		return
	_host_ready = true
	if _mm_connected:
		_send_create_room_message()
	else:
		_set_status(STATUS_WAKING)
		connect_to_matchmaker()


func _send_create_room_message() -> void:
	if room_id.is_empty() or not _host_ready:
		_fail_final(STATUS_SETUP_FAILED)
		return
	_set_status(STATUS_CREATING)
	_send_mm({
		"type": "create_room",
		"noray_oid": room_id,
		"mode": _queue_mode,
		"map": _queue_map,
		"host_nickname": nickname,
		"max_players": _queue_max,
	})
	if _action == "create":
		_reply_timer = REPLY_TIMEOUT


# ============ FIND MATCH (клиент) ============

func find_match(p_mode: String = "battle_royale", p_map_name: String = "Island") -> void:
	if not online_supported():
		_fail_final(STATUS_WEB_UNSUPPORTED)
		return
	if _action != "":
		return
	print("[Matchmaker] find_match: mode=", p_mode, " map=", p_map_name)
	_generation += 1
	_action = "find"
	_action_elapsed = 0.0
	_join_attempts = 0
	_join_in_progress = false
	_queue_mode = _normalize_mode(p_mode)
	_queue_map = MapManager.normalize_name(p_map_name)
	game_mode = _queue_mode
	map_name = _queue_map
	map_path = "res://scenes/maps/%s.tscn" % map_name
	current_map_index = MapManager.index_for_name(map_name)
	nickname = SettingsManager.nickname
	if nickname.strip_edges().is_empty():
		nickname = "Player"
	_match_emitted = false
	game_started = false
	queued.emit()
	_set_status(STATUS_CONNECTING if not _mm_connected else STATUS_SEARCHING)
	if _mm_connected:
		_send_find_match()
	else:
		connect_to_matchmaker()


func _send_find_match() -> void:
	if _action != "find" or _join_in_progress:
		return
	_set_status(STATUS_SEARCHING)
	_send_mm({
		"type": "find_match",
		"nickname": nickname,
		"mode": _queue_mode,
		"map": _queue_map,
	})
	_reply_timer = REPLY_TIMEOUT


func _retry_find() -> void:
	# The room we were given is dead (host left, empty OID, NAT+relay
	# both failed). Each re-find also burns one serving of that dead
	# room on the server, so eventually the live room behind it wins.
	_cleanup_enet_peer()
	room_players = {}
	_join_in_progress = false
	_enet_connect_timer = -1.0
	if not find_should_retry(_join_attempts, _action_elapsed):
		_fail_final(STATUS_HOST_NO_ANSWER)
		return
	_set_status(STATUS_ROOM_DEAD, [_join_attempts + 1])
	_find_retry_timer = 1.0


func _on_join_failed(gen: int) -> void:
	if gen != _generation or _action != "find":
		return
	_retry_find()


# ============ MESSAGE HANDLING ============

func _handle_mm_message(message: Dictionary) -> void:
	var t: String = str(message.get("type", ""))
	match t:
		"room_created":
			_reply_timer = -1.0
			my_match_id = str(message.get("match_id", ""))
			print("[Matchmaker] Room created: ", my_match_id, " OID=", room_id)
			_hosting = true
			if _action == "create":
				_action = ""
				_set_status(STATUS_WAITING_PLAYERS)
			room_created.emit(my_match_id)
			_emit_match_found()
		"no_room":
			_reply_timer = -1.0
			if _action != "find" or _join_in_progress:
				return
			if _action_elapsed > FIND_TOTAL_SECONDS:
				_fail_final(STATUS_HOST_NO_ANSWER)
				return
			# Not an error: the friend may not have created the room
			# yet, or picked another mode/map. Keep searching.
			_set_status(STATUS_NO_ROOMS, [_mode_label(_queue_mode), tr(_queue_map)])
			_find_retry_timer = FIND_RETRY_DELAY
		"match_ready":
			_reply_timer = -1.0
			if _action != "find" or _join_in_progress:
				return
			_join_attempts += 1
			my_match_id = str(message.get("match_id", my_match_id))
			apply_game_config(str(message.get("mode", _queue_mode)), str(message.get("map", _queue_map)), false)
			var host_oid: String = str(message.get("noray_oid", ""))
			print("[Matchmaker] Match ready: ", my_match_id, " attempt ", _join_attempts)
			if host_oid.is_empty():
				_retry_find()
				return
			_join_in_progress = true
			_set_status(STATUS_ROOM_FOUND)
			set_mode(Mode.CLIENT)
			# Enter the lobby before creating the ENet client. Otherwise a fast
			# host can send the start-game RPC while this handler is still about
			# to switch from JoinRoom to Lobby, which would send the client back.
			var current_scene: Node = get_tree().current_scene
			if current_scene == null or current_scene.scene_file_path != "res://scenes/Lobby.tscn":
				var lobby_error: int = get_tree().change_scene_to_file("res://scenes/Lobby.tscn")
				if lobby_error != OK:
					_join_in_progress = false
					_retry_find()
					return
				await get_tree().process_frame
			var gen: int = _generation
			var join_error: int = await _join_room_via_noray(host_oid, gen)
			if gen != _generation or _action != "find":
				return
			if join_error != OK:
				_on_join_failed(gen)
				return
			_enet_connect_timer = ENET_CONNECT_TIMEOUT
		"start_match":
			pass  # хост сам запустит
		"pong":
			pass
		"room_closed":
			if _action == "find":
				_retry_find()
		"error":
			print("[Matchmaker] Server error: ", str(message.get("message", "")))
			if _action == "find" and not _join_in_progress:
				_find_retry_timer = FIND_RETRY_DELAY
		_:
			print("[Matchmaker] Unknown message: ", t)


# ============ NORAY HOST ============

func _host_room_via_noray(gen: int) -> int:
	if _noray_busy:
		return ERR_BUSY
	_noray_busy = true
	var error: int = await _prepare_noray()
	if gen != _generation:
		_noray_busy = false
		return ERR_TIMEOUT
	if error != OK:
		_noray_busy = false
		print("[Noray] Host setup failed: ", error)
		return error
	_enet_peer = ENetMultiplayerPeer.new()
	error = _enet_peer.create_server(Noray.local_port, MAX_PLAYERS)
	if error != OK:
		_noray_busy = false
		print("[Noray] ENet create_server failed: ", error)
		return error
	multiplayer.multiplayer_peer = _enet_peer
	# ENet may still be CONNECTING for a frame after create_server(). Noray
	# clients can arrive as soon as we publish the room, so wait until the UDP
	# server socket is actually ready to answer PacketHandshake packets.
	var server_start_timeout: float = 3.0
	while _enet_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTING and server_start_timeout > 0.0:
		await get_tree().process_frame
		server_start_timeout -= get_process_delta_time()
	if _enet_peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		var server_status: int = _enet_peer.get_connection_status()
		print("[Noray] ENet server did not become ready. Status: ", server_status)
		multiplayer.multiplayer_peer = null
		_enet_peer.close()
		_enet_peer = null
		_noray_busy = false
		return ERR_TIMEOUT
	set_mode(Mode.HOST)
	my_id = 1
	room_host_id = 1
	room_id = Noray.oid
	room_players = {1: {"id": 1, "nickname": nickname}}
	lobby_updated.emit(room_players)
	_noray_busy = false
	print("[Noray] Host ready. OID: ", room_id, ", UDP port: ", Noray.local_port, ", ENet status: ", _enet_peer.get_connection_status())
	return OK


# ============ NORAY CLIENT ============

func _join_room_via_noray(host_oid: String, gen: int) -> int:
	if _noray_busy:
		return ERR_BUSY
	_noray_busy = true
	var error: int = await _prepare_noray()
	if gen != _generation:
		_noray_busy = false
		return ERR_TIMEOUT
	if error != OK:
		_noray_busy = false
		print("[Noray] Client setup failed: ", error)
		return error
	_endpoint_address = ""
	_endpoint_port = 0
	error = Noray.connect_nat(host_oid)
	if error == OK:
		await _wait_for_endpoint(2.5)
	var nat_handshake_error: int = ERR_TIMEOUT
	if not _endpoint_address.is_empty():
		nat_handshake_error = await _perform_client_handshake(_endpoint_address, _endpoint_port)
		print("[Noray] NAT handshake result: ", nat_handshake_error, " via ", _endpoint_address, ":", _endpoint_port)
	else:
		print("[Noray] No NAT endpoint received; trying relay")
	if gen != _generation:
		_noray_busy = false
		return ERR_TIMEOUT

	# A NAT endpoint can be returned even when the routers/firewalls do not pass
	# the punch-through packets (same-Wi-Fi hairpin, mobile CGNAT). Retry
	# through Noray's UDP relay in that case.
	if _endpoint_address.is_empty() or (nat_handshake_error != OK and nat_handshake_error != ERR_BUSY):
		var nat_address: String = _endpoint_address
		var nat_port: int = _endpoint_port
		_endpoint_address = ""
		_endpoint_port = 0
		error = Noray.connect_relay(host_oid)
		if error != OK:
			_noray_busy = false
			print("[Noray] Relay request failed: ", error)
			return error
		await _wait_for_endpoint(4.0)
		if _endpoint_address.is_empty():
			_noray_busy = false
			print("[Noray] No relay endpoint after NAT failed (%s:%d, error %d)" % [nat_address, nat_port, nat_handshake_error])
			return ERR_TIMEOUT
		error = await _perform_client_handshake(_endpoint_address, _endpoint_port)
		print("[Noray] Relay handshake result: ", error, " via ", _endpoint_address, ":", _endpoint_port)
		if error != OK and error != ERR_BUSY:
			_noray_busy = false
			return error
	if gen != _generation:
		_noray_busy = false
		return ERR_TIMEOUT
	_enet_peer = ENetMultiplayerPeer.new()
	error = _enet_peer.create_client(_endpoint_address, _endpoint_port, 0, 0, 0, Noray.local_port)
	if error != OK:
		print("[Noray] ENet create_client failed: ", error, " address=", _endpoint_address, ":", _endpoint_port)
		_noray_busy = false
		return error
	multiplayer.multiplayer_peer = _enet_peer
	_enet_connected = false
	set_mode(Mode.CLIENT)
	room_id = host_oid
	_noray_busy = false
	print("[Noray] ENet client -> ", _endpoint_address, ":", _endpoint_port)
	return OK


# ============ NORAY HELPERS ============

func _prepare_noray() -> int:
	# Reuse the registered identity/port across join retries: burning a
	# dead room must be fast, and re-registering takes seconds.
	if Noray.is_connected_to_host() and _identity_ready \
			and not Noray.oid.is_empty() and not Noray.pid.is_empty() \
			and Noray.local_port > 0:
		return OK
	if not Noray.is_connected_to_host():
		var connect_error: int = await Noray.connect_to_host(NORAY_HOST, NORAY_PORT)
		if connect_error != OK:
			return connect_error
	_identity_ready = false
	_got_noray_oid = false
	_got_noray_pid = false
	var register_error: int = Noray.register_host()
	if register_error != OK:
		return register_error
	var identity_error: int = await _wait_for_identity(8.0)
	if identity_error != OK:
		return identity_error
	return await Noray.register_remote()


func _wait_for_identity(timeout: float) -> int:
	while timeout > 0.0:
		if _identity_ready and not Noray.oid.is_empty() and not Noray.pid.is_empty():
			return OK
		await get_tree().create_timer(0.1).timeout
		timeout -= 0.1
	return ERR_TIMEOUT


func _wait_for_endpoint(timeout: float) -> void:
	while timeout > 0.0 and _endpoint_address.is_empty():
		await get_tree().create_timer(0.1).timeout
		timeout -= 0.1


func _perform_client_handshake(address: String, port: int) -> int:
	var udp := PacketPeerUDP.new()
	var error: int = udp.bind(Noray.local_port)
	if error != OK:
		return error
	error = udp.set_dest_address(address, port)
	if error != OK:
		udp.close()
		return error
	error = await PacketHandshake.over_packet_peer(udp, 2.5, 0.1)
	udp.close()
	return error


func _on_noray_oid(_oid: String) -> void:
	_got_noray_oid = true
	_identity_ready = _got_noray_oid and _got_noray_pid


func _on_noray_pid(_pid: String) -> void:
	_got_noray_pid = true
	_identity_ready = _got_noray_oid and _got_noray_pid


func _on_noray_endpoint(address: String, port: int) -> void:
	print("[Noray] on_noray_endpoint: ", address, ":", port, " is_host=", is_host, " has_peer=", _enet_peer != null)
	if is_host and _enet_peer != null:
		print("[Noray] Host is answering the handshake")
		await _answer_host_handshake(address, port)
	elif _join_in_progress:
		_endpoint_address = address
		_endpoint_port = port


func _answer_host_handshake(address: String, port: int) -> void:
	if _enet_peer == null:
		print("[Noray] _enet_peer is null; cannot answer")
		return
	print("[Noray] Host handshake start: ", address, ":", port)
	var result: Variant = await PacketHandshake.over_enet_peer(_enet_peer, address, port, 4.0, 0.1)
	print("[Noray] Host handshake result: ", result)


func _cleanup_enet_peer() -> void:
	if _enet_peer != null:
		_enet_peer.close()
	_enet_peer = null
	if multiplayer.multiplayer_peer != null and not is_host:
		multiplayer.multiplayer_peer = null
	_enet_connected = false


# ============ ENet EVENTS ============

func _on_enet_connected() -> void:
	my_id = multiplayer.get_unique_id()
	_enet_connected = true
	_enet_connect_timer = -1.0
	_join_in_progress = false
	_action = ""
	_set_status(STATUS_CONNECTED)
	print("[ENet] Connected. Peer ID: ", my_id, ", nickname: ", nickname)
	connected_to_server.emit()
	register_player.rpc_id(1, nickname)
	UISoundManager.play_ui_sound("connect.wav")


func _on_enet_connection_failed() -> void:
	print("[ENet] Connection failed")
	if _action == "find":
		_on_join_failed(_generation)
	else:
		_fail_final(STATUS_HOST_NO_ANSWER)


func _on_enet_server_disconnected() -> void:
	server_disconnected.emit()
	UISoundManager.play_ui_sound("error.wav")
	reset()
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")


func _on_peer_connected(peer_id: int) -> void:
	if is_host:
		room_players[peer_id] = {"id": peer_id, "nickname": "Player%d" % peer_id}
		_sync_roster.rpc(room_players)
	var peer_data: Dictionary = room_players.get(peer_id, {}) as Dictionary
	player_connected.emit(peer_id, str(peer_data.get("nickname", "")))


func _on_peer_disconnected(peer_id: int) -> void:
	var peer_data: Dictionary = room_players.get(peer_id, {}) as Dictionary
	print("[ENet] Disconnected: %s (#%d)" % [str(peer_data.get("nickname", "Player")), peer_id])
	# Someone leaving was silent while joining plays connect.wav;
	# disconnect.wav shipped unused until 2026-12-25.
	UISoundManager.play_ui_sound("disconnect.wav")
	room_players.erase(peer_id)
	if is_host:
		_sync_roster.rpc(room_players)
	else:
		lobby_updated.emit(room_players.duplicate(true))
	player_disconnected.emit(peer_id)


@rpc("any_peer", "call_remote", "reliable")
func register_player(player_name: String) -> void:
	if not is_host:
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	var clean_name: String = player_name.strip_edges()
	if clean_name.is_empty():
		clean_name = "Player%d" % sender_id
	room_players[sender_id] = {"id": sender_id, "nickname": clean_name}
	print("[ENet] Registered nickname: %s (#%d)" % [clean_name, sender_id])
	_sync_roster.rpc(room_players)
	if game_started:
		_start_game.rpc_id(sender_id, map_name, game_mode)
	else:
		_enter_lobby.rpc_id(sender_id)


@rpc("authority", "call_remote", "reliable")
func _enter_lobby() -> void:
	_emit_match_found()


@rpc("authority", "call_local", "reliable")
func _sync_roster(players: Dictionary) -> void:
	room_players = players.duplicate(true)
	my_id = multiplayer.get_unique_id()
	lobby_updated.emit(room_players)


# ============ GAME START ============

func start_game() -> void:
	if is_host:
		print("[Network] Host starting game: map=", map_name, " mode=", game_mode, " peers=", multiplayer.get_peers())
		_start_game.rpc(map_name, game_mode)
	else:
		print("[Network] Ignored start_game request because this peer is not host")


@rpc("authority", "call_local", "reliable")
func _start_game(p_map_name: String, p_game_mode: String) -> void:
	apply_game_config(p_game_mode, p_map_name, true)
	print("[Network] _start_game received on peer ", multiplayer.get_unique_id(), ": map=", map_name, " mode=", game_mode)
	game_started_received.emit(map_name, game_mode)
	var current_scene: Node = get_tree().current_scene
	if current_scene == null or current_scene.scene_file_path != "res://scenes/Game.tscn":
		var change_error: int = get_tree().change_scene_to_file("res://scenes/Game.tscn")
		if change_error != OK:
			push_error("[Network] Could not enter Game.tscn on peer %d, error %d" % [multiplayer.get_unique_id(), change_error])


func _emit_match_found() -> void:
	if _match_emitted:
		return
	_match_emitted = true
	match_found.emit()


# ============ ACTIONS ============

func quantize(value: float) -> int:
	# Godot Variant int переносит квантованное значение без потери диапазона карты.
	return roundi(value * 100.0)


func dequantize(value: int) -> float:
	return float(value) / 100.0


func send_move(quantized_x: int, quantized_y: int, movement_revision: int = 0) -> void:
	if not is_client:
		return
	var game: Node = get_tree().current_scene
	if game != null:
		game.rpc_id(1, "request_move", Vector2i(quantized_x, quantized_y), movement_revision)


func send_shoot(direction: Vector2) -> void:
	var game: Node = get_tree().current_scene
	if game == null or is_single:
		return
	if is_host and game.has_method("request_shoot_for_player"):
		game.request_shoot_for_player(1, direction)
	else:
		game.rpc_id(1, "request_shoot", direction)


func send_action(action: Dictionary) -> void:
	var game: Node = get_tree().current_scene
	if game == null or is_single:
		return
	if is_host and game.has_method("handle_network_action"):
		game.handle_network_action(1, action)
	else:
		game.rpc_id(1, "request_action", action)


func request_pickup(pickup_id: String) -> void:
	send_action({"type": "pickup", "entity_id": pickup_id})


func request_open_chest(chest_id: String) -> void:
	send_action({"type": "open_chest", "entity_id": chest_id})


func use_item(slot_index: int) -> void:
	send_action({"type": "use_item", "slot": slot_index})


# ============ UTILITY ============

func apply_game_config(p_game_mode: String, p_map_name: String, p_started: bool = true) -> void:
	game_mode = _normalize_mode(p_game_mode)
	map_name = MapManager.normalize_name(p_map_name)
	map_path = "res://scenes/maps/%s.tscn" % map_name
	current_map_index = MapManager.index_for_name(map_name)
	game_started = p_started


func leave_game() -> void:
	_generation += 1
	_action = ""
	_hosting = false
	_host_ready = false
	if _enet_peer != null:
		_enet_peer.close()
	_enet_peer = null
	multiplayer.multiplayer_peer = null
	clear_snapshots()
	if _mm_socket != null:
		_mm_socket.close(1000, "leave")
	_mm_socket = null
	_mm_connected = false
	if Noray.is_connected_to_host():
		Noray.disconnect_from_host()
	reset_state()


func reset() -> void:
	leave_game()


func reset_state() -> void:
	_generation += 1
	_action = ""
	_action_elapsed = 0.0
	_mm_attempts = 0
	_mm_retry_timer = -1.0
	_reply_timer = -1.0
	_find_retry_timer = -1.0
	_join_attempts = 0
	_join_in_progress = false
	_enet_connected = false
	_enet_connect_timer = -1.0
	_hosting = false
	_host_ready = false
	set_mode(Mode.SINGLE)
	clear_snapshots()
	my_id = 1
	GameState.current_mode = "battle_royale"
	my_match_id = ""
	room_id = ""
	room_players = {}
	game_started = false
	game_mode = "battle_royale"
	map_name = "Island"
	map_path = "res://scenes/maps/Island.tscn"
	_match_emitted = false
	_noray_busy = false
	_identity_ready = false
	_got_noray_oid = false
	_got_noray_pid = false
	_endpoint_address = ""
	_endpoint_port = 0
	_set_status("")


func _normalize_mode(value: String) -> String:
	var normalized: String = value.to_lower().strip_edges()
	if normalized in ["classic", "классический", "классика"]:
		return "classic"
	return "battle_royale"


## Final failure: stop retrying, tell the player in plain language.
## Intermediate problems (dead room, sleeping server) never reach here.
func _fail_final(message_key: String) -> void:
	_action = ""
	_reply_timer = -1.0
	_find_retry_timer = -1.0
	_mm_retry_timer = -1.0
	_join_in_progress = false
	_enet_connect_timer = -1.0
	push_error("[NetworkManager] " + message_key)
	_set_status(message_key)
	network_error.emit(message_key)
	connection_failed.emit()
	UISoundManager.play_ui_sound("error.wav")


# Offline matches use the same player identity as a local host.
func get_local_player_id() -> int:
	if multiplayer.multiplayer_peer == null:
		return 1
	return multiplayer.get_unique_id()


## Средний RTT ENet в миллисекундах. На хосте возвращает худший RTT среди клиентов.
## -1 означает, что сетевой RTT сейчас недоступен.
func get_debug_ping_ms() -> int:
	if is_single or _enet_peer == null or multiplayer.multiplayer_peer == null:
		return -1
	if is_client:
		return _get_peer_rtt_ms(1)
	if is_host:
		var worst_rtt: int = -1
		for peer_id: int in multiplayer.get_peers():
			worst_rtt = maxi(worst_rtt, _get_peer_rtt_ms(peer_id))
		return worst_rtt
	return -1


func _get_peer_rtt_ms(peer_id: int) -> int:
	if _enet_peer == null:
		return -1
	var packet_peer: ENetPacketPeer = _enet_peer.get_peer(peer_id)
	if packet_peer == null:
		return -1
	return roundi(float(packet_peer.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)))
