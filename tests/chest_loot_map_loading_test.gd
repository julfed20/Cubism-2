extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (autoloads required)
# Regression (backlog QA remainder): chest loot and loading every map
# had no tests, and a client chest whose open request the host silently
# dropped (hero still >100 px away on the host copy) stayed
# _open_requested forever and could never be opened again.

var failures: int = 0


class FakeGame:
	extends Node2D
	var spawned: Array = []

	func spawn_pickup(item_id: String, amount: int, p_position: Vector2) -> void:
		spawned.append({"id": item_id, "amount": amount, "position": p_position})


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	seed(20261223)

	# Every loot id must exist in ItemDB with a positive weight, or a
	# chest would drop an item the inventory cannot describe.
	for table: Array in [GameChest.LOOT_TABLE, GameChest.CONSUMABLE_LOOT_TABLE,
			GameChest.ARMOR_LOOT_TABLE]:
		for entry: Dictionary in table:
			var item_id := str(entry.get("id", ""))
			_check(not ItemDB.get_item(item_id).is_empty(),
				"chest loot id missing from ItemDB: " + item_id)
			_check(int(entry.get("weight", 0)) > 0,
				"chest loot weight is not positive: " + item_id)
	for weapon_id: String in GameChest.WEAPON_IDS:
		_check(not ItemDB.get_item(weapon_id).is_empty(),
			"chest weapon missing from ItemDB: " + weapon_id)
	for entry: Dictionary in GameChest.CONSUMABLE_LOOT_TABLE:
		_check(str(entry.get("id", "")) not in GameChest.WEAPON_IDS,
			"consumable table contains a weapon: " + str(entry.get("id", "")))
	# Armor pick boundaries follow the weights 30/30/22/18.
	_check(GameChest.pick_armor_id(0) == "miner_helmet", "armor roll 0 wrong")
	_check(GameChest.pick_armor_id(29) == "miner_helmet", "armor roll 29 wrong")
	_check(GameChest.pick_armor_id(30) == "bulletproof_vest", "armor roll 30 wrong")
	_check(GameChest.pick_armor_id(60) == "combat_helmet", "armor roll 60 wrong")
	_check(GameChest.pick_armor_id(82) == "steel_chestplate", "armor roll 82 wrong")
	_check(GameChest.pick_armor_id(99) == "steel_chestplate", "armor roll 99 wrong")
	_check(GameChest.loot_amount("no_such_item", 3) == 1, "unknown loot amount changed")
	_check(GameChest.loot_amount("steel_chestplate", 3) == 1, "armor loot amount changed")

	# Open many chests against a recording fake game: each one drops
	# 2-4 items (+1 armor piece 45% of the time), always at least one
	# weapon and one consumable, amounts sane, loot lands near the chest.
	var arena := Node2D.new()
	root.add_child(arena)
	# current_scene must be a direct child of the root.
	var fake := FakeGame.new()
	root.add_child(fake)
	current_scene = fake
	var chest_scene: PackedScene = load("res://scenes/objects/Chest.tscn")
	var armor_drops := 0
	for trial in 60:
		fake.spawned.clear()
		var chest: GameChest = chest_scene.instantiate() as GameChest
		chest.position = Vector2(50000, 50000)
		arena.add_child(chest)
		chest._open()
		_check(chest.opened, "chest did not open")
		_check(fake.spawned.size() >= 2 and fake.spawned.size() <= 5,
			"chest dropped %d items" % fake.spawned.size())
		var weapons := 0
		var consumables := 0
		for drop: Dictionary in fake.spawned:
			var drop_id := str(drop["id"])
			_check(int(drop["amount"]) >= 1, "chest drop amount < 1: " + drop_id)
			_check((drop["position"] as Vector2).distance_to(Vector2(50000, 50000)) <= 59.0,
				"chest loot landed too far away: " + drop_id)
			if drop_id in GameChest.WEAPON_IDS:
				weapons += 1
			elif str(ItemDB.get_item(drop_id).get("type", "")) == "armor":
				armor_drops += 1
			else:
				consumables += 1
		_check(weapons >= 1, "chest dropped no weapon")
		_check(consumables >= 1, "chest dropped no consumable")
		chest.queue_free()
	_check(armor_drops >= 8 and armor_drops <= 48,
		"armor dropped in %d/60 chests, expected roughly 45%%" % armor_drops)

	# A dropped client request must expire instead of hanging forever.
	# Far from (500, 500): earlier tests leak a GamePlayer standing
	# exactly there (dash/hero_animation/last_stand never free their
	# arena), and expiry re-asks while a hero stands on the chest --
	# by design -- so a leaked hero kept _open_requested true forever
	# and this check flaked in full run_all runs under load.
	var far := Vector2(50000, 50000)
	var player: GamePlayer = load("res://scenes/objects/Player.tscn").instantiate() as GamePlayer
	player.position = far + Vector2(-2000, -2000)
	arena.add_child(player)
	var client_chest: GameChest = chest_scene.instantiate() as GameChest
	client_chest.position = far
	client_chest.chest_id = "ChestTest"
	client_chest.open_request_timeout = 0.15
	arena.add_child(client_chest)
	await physics_frame
	current_scene = null
	NetworkManager.set_mode(NetworkManager.Mode.CLIENT)
	client_chest._on_body_entered(player)
	_check(client_chest._open_requested, "client chest did not send open request")
	await create_timer(0.5).timeout
	_check(not client_chest._open_requested,
		"unanswered client chest request never expired")
	client_chest._on_body_entered(player)
	_check(client_chest._open_requested,
		"client chest could not re-request after expiry")
	# Standing on the chest, expiry re-asks on its own instead of
	# giving up: the generation advances and the request stays live.
	player.position = far
	await physics_frame
	await physics_frame
	var generation_before: int = client_chest._request_generation
	await create_timer(0.4).timeout
	_check(client_chest._request_generation > generation_before
			and client_chest._open_requested,
		"client chest did not re-ask while the hero stood on it")
	client_chest.server_opened()
	_check(client_chest.opened and not client_chest._open_requested,
		"server_opened did not settle the client chest")
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)

	# Every playable map loads and carries what game.gd looks up:
	# ground tiles, a player spawn and chest spawn markers.
	var map_manager: Node = load("res://scripts/map_manager.gd").new()
	arena.add_child(map_manager)
	_check(map_manager.maps.size() >= 2, "map list shrank below Island+City")
	for index in map_manager.maps.size():
		var packed: PackedScene = map_manager.get_map_by_index(index)
		_check(packed != null, "map %d failed to load" % index)
		if packed == null:
			continue
		var map: Node = packed.instantiate()
		arena.add_child(map)
		await physics_frame
		var grounds := 0
		var chest_spawns := 0
		var player_spawns := 0
		for node: Node in map.find_children("*", "", true, false):
			if node.is_in_group("ground_tiles"):
				grounds += 1
				_check((node as TileMapLayer).get_used_cells().size() > 100,
					"map %d ground tilemap is nearly empty" % index)
			if node.is_in_group("chest_spawn"):
				chest_spawns += 1
			if node.is_in_group("player_spawn"):
				player_spawns += 1
		_check(grounds >= 1, "map %d has no ground_tiles layer" % index)
		_check(chest_spawns >= 4, "map %d has only %d chest spawns" % [index, chest_spawns])
		_check(player_spawns >= 1, "map %d has no player spawn" % index)
		map.queue_free()
		await physics_frame

	# Do not leak this test's nodes into later tests in the same
	# process: a leaked hero/chest at a shared coordinate is exactly
	# what made this test flake (see the client-chest section).
	arena.queue_free()
	fake.queue_free()
	await process_frame

	quit(0 if failures == 0 else 1)
