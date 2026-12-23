extends Node
## Monitor half of tools/online_harness.gd; lives under the tree root.

var role: String = "host"
var game_mode: String = "classic"
var map_name: String = "Island"
var nick: String = "Harness"
var delay_sec: float = 0.0
var timeout_sec: float = 150.0
var mm_url: String = ""

var _t: float = 0.0
var _started: bool = false
var _start_pressed: bool = false
var _game_at: float = -1.0
var _move_sent_at: float = -1.0
var _move_from: Vector2 = Vector2.ZERO
var _move_target: Vector2 = Vector2.ZERO
var _remote_start_pos: Vector2 = Vector2.ZERO
var _remote_pos_recorded: bool = false
var _remote_seen: bool = false
var _remote_seen_at: float = 0.0
var _report_timer: float = 0.0
var _finished: bool = false
var _saw_lobby_two: bool = false
var _saw_game: bool = false
var _saw_two_players_in_game: bool = false
var _errors: Array[String] = []


func _ready() -> void:
	SettingsManager.nickname = nick
	if not mm_url.is_empty():
		NetworkManager.matchmaker_url = mm_url
		print("[HARNESS] matchmaker override: ", mm_url)
	NetworkManager.network_error.connect(func(m: String) -> void:
		_errors.append(m)
		print("[HARNESS %s t=%.1f] network_error: %s" % [role, _t, m]))
	NetworkManager.room_created.connect(func(id: String) -> void:
		print("[HARNESS %s t=%.1f] room_created match_id=%s oid=%s" % [role, _t, id, NetworkManager.room_id]))
	NetworkManager.match_found.connect(func() -> void:
		print("[HARNESS %s t=%.1f] match_found scene=%s" % [role, _t, _scene()]))
	NetworkManager.connected_to_server.connect(func() -> void:
		print("[HARNESS %s t=%.1f] connected_to_server my_id=%d" % [role, _t, NetworkManager.my_id]))
	NetworkManager.player_connected.connect(func(id: int, n: String) -> void:
		print("[HARNESS %s t=%.1f] player_connected id=%d name=%s roster=%s" % [role, _t, id, n, str(NetworkManager.room_players)]))
	NetworkManager.lobby_updated.connect(func(p: Dictionary) -> void:
		print("[HARNESS %s t=%.1f] lobby_updated %s" % [role, _t, str(p)]))
	if NetworkManager.has_signal("status_changed"):
		NetworkManager.status_changed.connect(func(k: String, a: Array) -> void:
			print("[HARNESS %s t=%.1f] status: %s" % [role, _t, k % a if not a.is_empty() else k]))
	print("[HARNESS %s] start mode=%s map=%s nick=%s delay=%.1f" % [role, game_mode, map_name, nick, delay_sec])


func _scene() -> String:
	var s: Node = get_tree().current_scene
	return s.scene_file_path if s != null else "<none>"


func _players_in_game() -> Array:
	var out: Array = []
	for node: Node in get_tree().get_nodes_in_group("player"):
		out.append(node)
	return out


func _process(delta: float) -> void:
	if _finished:
		return
	_t += delta
	if not _started and _t >= delay_sec:
		_started = true
		if role.begins_with("local-"):
			_start_local()
		elif role == "host":
			print("[HARNESS host t=%.1f] create_room(%s, %s)" % [_t, game_mode, map_name])
			NetworkManager.create_room(game_mode, map_name, 20)
		else:
			print("[HARNESS client t=%.1f] find_match(%s, %s)" % [_t, game_mode, map_name])
			NetworkManager.find_match(game_mode, map_name)
	_report_timer -= delta
	if _report_timer <= 0.0:
		_report_timer = 5.0
		print("[HARNESS %s t=%.1f] scene=%s is_host=%s is_client=%s my_id=%d peers=%s roster=%s errors=%s" % [
			role, _t, _scene(), str(NetworkManager.is_host), str(NetworkManager.is_client),
			NetworkManager.my_id, str(multiplayer.get_peers()), str(NetworkManager.room_players), str(_errors)])
	if _scene() == "res://scenes/Lobby.tscn" and NetworkManager.room_players.size() >= 2:
		if not _saw_lobby_two:
			_saw_lobby_two = true
			print("[HARNESS %s t=%.1f] LOBBY WITH 2 PLAYERS roster=%s" % [role, _t, str(NetworkManager.room_players)])
		if role in ["host", "local-host", "local-ws-host"] and not _start_pressed:
			_start_pressed = true
			print("[HARNESS host t=%.1f] pressing START in 1s" % _t)
			await get_tree().create_timer(1.0).timeout
			NetworkManager.start_game()
	if _scene() == "res://scenes/Game.tscn":
		if not _saw_game:
			_saw_game = true
			_game_at = _t
			print("[HARNESS %s t=%.1f] ENTERED GAME mode=%s map=%s" % [role, _t, NetworkManager.game_mode, NetworkManager.map_name])
		var players: Array = _players_in_game()
		if players.size() >= 2 and not _saw_two_players_in_game:
			_saw_two_players_in_game = true
			var desc: Array[String] = []
			for p: Node in players:
				desc.append("peer_id=%s pos=%s" % [str(p.get("peer_id")), str((p as Node2D).global_position)])
			print("[HARNESS %s t=%.1f] GAME HAS %d PLAYERS: %s" % [role, _t, players.size(), ", ".join(desc)])
		# Client: prove movement reaches the host via request_move.
		if role in ["client", "local-client", "local-ws-client"] and _move_sent_at < 0.0 and _t - _game_at > 4.0:
			for p: Node in players:
				if int(str(p.get("peer_id"))) == NetworkManager.my_id:
					_move_from = (p as Node2D).global_position
					_move_target = _move_from + Vector2(140.0, 0.0)
					_move_sent_at = _t
					print("[HARNESS client t=%.1f] send_move from=%s to=%s revision=%d" % [
						_t, str(_move_from), str(_move_target), int(p.get("movement_revision"))])
					NetworkManager.send_move(
						NetworkManager.quantize(_move_target.x),
						NetworkManager.quantize(_move_target.y),
						int(p.get("movement_revision")))
		# Host: watch the remote player move.
		if role in ["host", "local-host", "local-ws-host"] and players.size() >= 2:
			for p: Node in players:
				if int(str(p.get("peer_id"))) != 1:
					var pos: Vector2 = (p as Node2D).global_position
					if not _remote_pos_recorded:
						_remote_pos_recorded = true
						_remote_start_pos = pos
						print("[HARNESS host t=%.1f] remote player start pos=%s" % [_t, str(pos)])
					elif pos.distance_to(_remote_start_pos) > 60.0 and not _remote_seen:
						_remote_seen = true
						_remote_seen_at = _t
						print("[HARNESS host t=%.1f] REMOTE MOVEMENT SEEN pos=%s moved=%.1f" % [
							_t, str(pos), pos.distance_to(_remote_start_pos)])
					elif _remote_seen and _t - _remote_seen_at > 5.0:
						_finish(true, "host saw client movement")
						return
		if role in ["client", "local-client", "local-ws-client"] and _move_sent_at > 0.0 and _t - _move_sent_at > 3.0:
			# Snapshot back from host should reflect the moved position.
			for p: Node in players:
				if int(str(p.get("peer_id"))) == NetworkManager.my_id:
					var pos: Vector2 = (p as Node2D).global_position
					print("[HARNESS client t=%.1f] own pos after move=%s target=%s dist=%.1f" % [
						_t, str(pos), str(_move_target), pos.distance_to(_move_target)])
			_finish(_saw_two_players_in_game, "client in game with 2 players, move sent")
			return
	if _remote_seen and _t - _remote_seen_at > 5.0:
		_finish(true, "host saw client movement")
		return
	if _t >= timeout_sec:
		_finish(false, "timeout scene=%s roster=%s peers=%s errors=%s lobby2=%s game=%s players2=%s" % [
			_scene(), str(NetworkManager.room_players), str(multiplayer.get_peers()),
			str(_errors), str(_saw_lobby_two), str(_saw_game), str(_saw_two_players_in_game)])


func _finish(ok: bool, why: String) -> void:
	if _finished:
		return
	_finished = true
	print("[HARNESS %s t=%.1f] RESULT %s: %s (lobby2=%s game=%s players2=%s errors=%s)" % [
		role, _t, "PASS" if ok else "FAIL", why, str(_saw_lobby_two), str(_saw_game),
		str(_saw_two_players_in_game), str(_errors)])
	get_tree().quit(0 if ok else 1)


## Loopback ENet without matchmaker/Noray: proves Lobby + Game sync
## when the transport connects (used where UDP egress is blocked).
func _start_local() -> void:
	NetworkManager.apply_game_config(game_mode, map_name, false)
	NetworkManager.nickname = nick
	if role.begins_with("local-ws-"):
		var ws_peer := WebSocketMultiplayerPeer.new()
		if role == "local-ws-host":
			var werr: int = ws_peer.create_server(24569)
			print("[HARNESS local-ws-host] create_server err=", werr)
			multiplayer.multiplayer_peer = ws_peer
			NetworkManager.set_mode(NetworkManager.Mode.HOST)
			NetworkManager.my_id = 1
			NetworkManager.room_host_id = 1
			NetworkManager.room_id = "local-ws"
			NetworkManager.room_players = {1: {"id": 1, "nickname": nick}}
		else:
			var werr2: int = ws_peer.create_client("ws://127.0.0.1:24569")
			print("[HARNESS local-ws-client] create_client err=", werr2)
			multiplayer.multiplayer_peer = ws_peer
			NetworkManager.set_mode(NetworkManager.Mode.CLIENT)
		get_tree().change_scene_to_file("res://scenes/Lobby.tscn")
		return
	var peer := ENetMultiplayerPeer.new()
	if role == "local-host":
		var err: int = peer.create_server(24567, 20)
		print("[HARNESS local-host] create_server err=", err)
		multiplayer.multiplayer_peer = peer
		NetworkManager.set_mode(NetworkManager.Mode.HOST)
		NetworkManager.my_id = 1
		NetworkManager.room_host_id = 1
		NetworkManager.room_id = "local"
		NetworkManager.room_players = {1: {"id": 1, "nickname": nick}}
		get_tree().change_scene_to_file("res://scenes/Lobby.tscn")
	else:
		var err2: int = peer.create_client("127.0.0.1", 24567)
		print("[HARNESS local-client] create_client err=", err2)
		multiplayer.multiplayer_peer = peer
		NetworkManager.set_mode(NetworkManager.Mode.CLIENT)
		get_tree().change_scene_to_file("res://scenes/Lobby.tscn")
