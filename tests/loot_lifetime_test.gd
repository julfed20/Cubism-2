extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (autoloads required)
# Regression (owner 2026-12-24): chest loot and dropped inventory
# lay on the ground forever and carpeted the map with junk, and
# there was no way to throw an item away. Now every ground item
# expires (weapons/armor live longest, blink warning before
# vanishing), lying loot is capped oldest-ordinary-first, and
# dragging a slot out of the inventory bar drops the stack.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _ground_pickups(game: Node) -> Array:
	var result: Array = []
	for node: Node in game.get_node("MapContainer/Entities").get_children():
		if node is GamePickup and not node.is_queued_for_deletion():
			result.append(node)
	return result


func _find_ground(game: Node, item_id: String) -> GamePickup:
	for node: Node in _ground_pickups(game):
		if (node as GamePickup).item_id == item_id:
			return node as GamePickup
	return null


func _run() -> void:
	var game_script: GDScript = load("res://scripts/game.gd")

	# Lifetime by value: valuable loot outlives ordinary loot.
	_check(game_script.ground_loot_lifetime("rifle", "weapon")
			> game_script.ground_loot_lifetime("medkit", "healing"),
			"loot: weapon must outlive a medkit on the ground")
	_check(game_script.ground_loot_lifetime("steel_chestplate", "armor")
			== game_script.ground_loot_lifetime("rifle", "weapon"),
			"loot: armor must share the valuable lifetime")
	_check(game_script.ground_loot_lifetime("ammo_pistol", "ammo") > 0.0,
			"loot: ammo must expire, not lie forever")
	_check(game_script.ground_loot_lifetime("coin", "currency") > 0.0,
			"loot: coins must expire")

	var previous_mode: String = GameState.current_mode
	var previous_level: int = GameState.current_level
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	GameState.current_mode = "classic"
	GameState.current_level = 1
	var game: Node2D = load("res://scenes/Game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	await process_frame
	await physics_frame

	var player: GamePlayer = null
	for node: Node in game.get_node("MapContainer/Entities").get_children():
		if node is GamePlayer:
			player = node as GamePlayer
	_check(player != null, "loot: local player did not spawn")
	if player == null:
		game.queue_free()
		GameState.current_mode = previous_mode
		GameState.current_level = previous_level
		print("loot_lifetime_test failures: %d" % failures)
		quit(0 if failures == 0 else 1)
		return

	# Chest-style spawn (no lifetime passed) still expires, and a
	# weapon gets the long valuable lifetime.
	var far: Vector2 = player.global_position + Vector2(2400, 2400)
	game.spawn_pickup("rifle", 1, far)
	game.spawn_pickup("medkit", 1, far + Vector2(120, 0))
	await process_frame
	await process_frame
	var rifle: GamePickup = _find_ground(game, "rifle")
	var medkit: GamePickup = _find_ground(game, "medkit")
	_check(rifle != null and rifle.lifetime_seconds
			== game_script.VALUABLE_LOOT_LIFETIME,
			"loot: chest weapon must get the valuable lifetime")
	_check(medkit != null and medkit.lifetime_seconds
			== game_script.GROUND_LOOT_LIFETIME,
			"loot: chest medkit must get the ordinary lifetime")
	_check(rifle != null and rifle.is_valuable()
			and medkit != null and not medkit.is_valuable(),
			"loot: weapon is valuable, medkit is ordinary")
	_check(rifle != null and rifle.expiry_warning_seconds() >= 5.0,
			"loot: expiry must warn by blinking before vanishing")

	# Drag-drop: throwing a stack removes it from the slot and puts
	# an expiring pickup on the ground beside the hero.
	player.inventory.add_item("tar_bomb", 2)
	var bomb_slot: int = -1
	for index: int in range(player.inventory.max_slots):
		if str(player.inventory.get_slot(index).get("id", "")) == "tar_bomb":
			bomb_slot = index
	_check(bomb_slot >= 0, "loot: tar bomb slot missing in setup")
	_check(player.drop_inventory_slot(bomb_slot),
			"loot: drag-drop of a stack must succeed")
	_check(player.inventory.get_slot(bomb_slot).is_empty(),
			"loot: dropped stack must leave the slot")
	await process_frame
	await process_frame
	var dropped: GamePickup = _find_ground(game, "tar_bomb")
	_check(dropped != null and dropped.amount == 2,
			"loot: dropped stack must lie on the ground whole")
	_check(dropped != null and dropped.lifetime_seconds > 0.0,
			"loot: dropped item must expire, not add to the junk")
	_check(not player.drop_inventory_slot(bomb_slot),
			"loot: dropping an empty slot must fail cleanly")

	# Cap: flooding the ground sweeps oldest ordinary loot first
	# and keeps the valuable weapon.
	for i: int in game_script.MAX_GROUND_PICKUPS + 6:
		game.spawn_pickup("medkit", 1,
				far + Vector2(300 + i * 40, 300))
	await process_frame
	await process_frame
	await process_frame
	var items: Array = []
	for node: Node in _ground_pickups(game):
		if (node as GamePickup).item_id != "coin":
			items.append(node)
	_check(items.size() <= game_script.MAX_GROUND_PICKUPS,
			"loot: ground items must stay under the cap, got %d"
			% items.size())
	_check(_find_ground(game, "rifle") != null,
			"loot: cap sweep must spare valuable loot")

	get_tree().paused = false
	game.queue_free()
	await process_frame
	GameState.current_mode = previous_mode
	GameState.current_level = previous_level
	print("loot_lifetime_test failures: %d" % failures)
	quit(0 if failures == 0 else 1)
