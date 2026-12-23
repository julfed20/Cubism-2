extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (autoloads required)
# Regression: endless waves scaled zombie HP forever while ammo only
# came from finite chests, so the hero starved by wave 9 and match
# coins could not be spent until after the match. Now zombies drop
# renewable field packs (12% + 7-kill pity, 2% medkit, boss supply),
# clearing a classic wave drops supply beside the hero, and the
# field shop sells ammo/medkit/bomb/beacon for match coins with
# caps and no charge on failure.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _offer(state: Array, offer_id: String) -> Dictionary:
	for offer_value: Variant in state:
		var offer: Dictionary = offer_value
		if str(offer.get("id", "")) == offer_id:
			return offer
	return {}


func _pickup_count(game: Node, item_id: String) -> int:
	var count: int = 0
	for node: Node in game.get_node("MapContainer/Entities").get_children():
		if node is GamePickup and (node as GamePickup).item_id == item_id:
			count += 1
	return count


func _ammo_pickup_count(game: Node) -> int:
	var count: int = 0
	for node: Node in game.get_node("MapContainer/Entities").get_children():
		if node is GamePickup \
				and (node as GamePickup).item_id.begins_with("ammo_"):
			count += 1
	return count


func _ammo_pickup_count_near(game: Node, at: Vector2,
		radius: float) -> int:
	# Count only around the drop point: supply beside the hero can be
	# collected mid-test, which must not flake the boss/pity counts.
	var count: int = 0
	for node: Node in game.get_node("MapContainer/Entities").get_children():
		if node is GamePickup \
				and (node as GamePickup).item_id.begins_with("ammo_") \
				and (node as Node2D).global_position.distance_to(at) <= radius:
			count += 1
	return count


func _run() -> void:
	var game_script: GDScript = load("res://scripts/game.gd")

	# Drop roll: 12% ammo, next 2% medkit, 7th kill guaranteed ammo.
	_check(game_script.resource_drop_kind(0, 0) == "ammo",
			"supply: roll 0 must drop ammo")
	_check(game_script.resource_drop_kind(0, 11) == "ammo",
			"supply: roll 11 must drop ammo")
	_check(game_script.resource_drop_kind(0, 12) == "medkit",
			"supply: roll 12 must drop a medkit")
	_check(game_script.resource_drop_kind(0, 13) == "medkit",
			"supply: roll 13 must drop a medkit")
	_check(game_script.resource_drop_kind(0, 14) == "",
			"supply: roll 14 must drop nothing")
	_check(game_script.resource_drop_kind(5, 99) == "",
			"supply: 6th kill is not pity yet")
	_check(game_script.resource_drop_kind(6, 99) == "ammo",
			"supply: 7th kill must guarantee ammo")
	_check(game_script.resource_drop_kind(99, 99) == "ammo",
			"supply: pity must stay guaranteed")

	# Field packs are damage-normalized; shop sells two packs.
	_check(game_script.field_ammo_pack("pistol") == 12,
			"supply: pistol field pack must be 12")
	_check(game_script.field_ammo_pack("smg") == 30,
			"supply: SMG field pack must be 30")
	_check(game_script.field_ammo_pack("shotgun") == 3,
			"supply: shotgun field pack must be 3 shells")
	_check(game_script.field_ammo_pack("rifle") == 10,
			"supply: rifle field pack must be 10")
	_check(game_script.supply_offer_amount("ammo", "pistol") == 24,
			"supply: shop pistol ammo must be 24")
	_check(game_script.supply_offer_amount("ammo", "shotgun") == 6,
			"supply: shop shotgun ammo must be 6")
	_check(game_script.supply_offer_price("ammo") == 45,
			"supply: ammo must cost 45 coins")
	_check(game_script.supply_offer_price("medkit") == 100,
			"supply: medkit must cost 100 coins")
	_check(game_script.supply_offer_price("tar_bomb") == 80,
			"supply: tar bomb must cost 80 coins")
	_check(game_script.supply_offer_price("echo_beacon") == 90,
			"supply: echo beacon must cost 90 coins")
	_check(game_script.supply_offer_price("nope") == -1,
			"supply: unknown offer must have no price")
	_check(game_script.supply_offer_amount("ammo", "nope") == 0,
			"supply: ammo for an unknown weapon must be 0")
	_check(is_equal_approx(game_script.WAVE_INTERMISSION, 7.0),
			"supply: intermission must leave time to collect/shop")

	# Supply status translates with its wave number.
	var previous_locale: String = TranslationServer.get_locale()
	TranslationServer.set_locale("ru")
	_check(game_script.translate_match_status(
			"Wave 8 cleared — supply dropped!")
			== "Волна 8 отбита — снабжение сброшено!",
			"supply: wave supply status must translate")
	TranslationServer.set_locale(previous_locale)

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
	_check(player != null, "supply: local player did not spawn")
	if player == null:
		game.queue_free()
		GameState.current_mode = previous_mode
		GameState.current_level = previous_level
		print("supply_economy_test failures: %d" % failures)
		quit(0 if failures == 0 else 1)
		return

	# Scarcest weapon compares field packs, and the equipped dry gun wins.
	_check(player.collect_item("shotgun", 1),
			"supply: shotgun pickup failed")
	_check(player.scarcest_weapon_id() == "pistol",
			"supply: pistol (2 packs) is scarcer than shotgun (4 packs)")
	player.magazine["pistol"] = 0
	player.inventory.remove_item("ammo_pistol", 12)
	_check(player.scarcest_weapon_id() == "pistol",
			"supply: dry equipped pistol must be fed first")
	var shotgun_slot: int = -1
	var pistol_slot: int = -1
	for index: int in range(player.inventory.max_slots):
		var slot_id: String = str(player.inventory.get_slot(index).get("id", ""))
		if slot_id == "shotgun":
			shotgun_slot = index
		elif slot_id == "pistol":
			pistol_slot = index
	player.select_inventory_slot(shotgun_slot)
	player.magazine["shotgun"] = 0
	player.inventory.remove_item("ammo_shotgun", 6)
	_check(player.scarcest_weapon_id() == "shotgun",
			"supply: dry equipped shotgun must be fed first")
	player.select_inventory_slot(pistol_slot)

	# Shop state explains why a card cannot be bought.
	player.coins = 44
	var state: Array = game.get_supply_shop_state(player)
	_check(state.size() == 4, "supply: shop must offer 4 cards")
	_check(not bool(_offer(state, "ammo").get("can_buy", true))
			and str(_offer(state, "ammo").get("reason", "")) == "coins",
			"supply: 44 coins must not afford 45-coin ammo")
	player.coins = 45
	state = game.get_supply_shop_state(player)
	_check(bool(_offer(state, "ammo").get("can_buy", false)),
			"supply: 45 coins must afford ammo")

	# Buying ammo charges once, grants two packs and auto-reloads.
	_check(game.buy_supply_authoritative(1, "ammo", "pistol"),
			"supply: ammo purchase failed")
	_check(player.coins == 0, "supply: ammo purchase must charge 45")
	_check(int(player.magazine.get("pistol", 0)) == 12,
			"supply: bought ammo must reload the dry pistol")
	_check(player.reserve_ammo_for("pistol") == 12,
			"supply: 24 bought rounds - 12 loaded = 12 reserve")

	# Consumables: exact prices, no charge on failure.
	_check(not game.buy_supply_authoritative(1, "medkit"),
			"supply: medkit must fail with 0 coins")
	_check(player.item_count("medkit") == 0 and player.coins == 0,
			"supply: failed medkit buy must grant and charge nothing")
	player.coins = 100
	_check(game.buy_supply_authoritative(1, "medkit"),
			"supply: medkit purchase failed")
	_check(player.coins == 0 and player.item_count("medkit") == 1,
			"supply: medkit must cost 100 and grant 1")
	player.coins = 79
	_check(not game.buy_supply_authoritative(1, "tar_bomb"),
			"supply: tar bomb must fail with 79 coins")
	player.coins = 80
	_check(game.buy_supply_authoritative(1, "tar_bomb"),
			"supply: tar bomb purchase failed")
	_check(player.coins == 0 and player.item_count("tar_bomb") == 1,
			"supply: tar bomb must cost 80 and grant 1")
	player.coins = 90
	_check(game.buy_supply_authoritative(1, "echo_beacon"),
			"supply: echo beacon purchase failed")
	_check(player.coins == 0 and player.item_count("pulse_beacon") == 1,
			"supply: echo beacon must cost 90 and grant 1")

	# Caps and invalid claims never charge.
	player.coins = 1000
	player.inventory.add_item("ammo_pistol", 60)
	_check(player.reserve_ammo_for("pistol") == 72,
			"supply: test setup must reach the 6-pack reserve cap")
	_check(not game.buy_supply_authoritative(1, "ammo", "pistol"),
			"supply: ammo buy at reserve cap must fail")
	_check(player.coins == 1000,
			"supply: capped ammo buy must not charge")
	player.inventory.add_item("medkit", 4)
	_check(not game.buy_supply_authoritative(1, "medkit"),
			"supply: medkit buy at max stack must fail")
	_check(not game.buy_supply_authoritative(1, "ammo", "rifle"),
			"supply: ammo for an unowned rifle must fail")
	_check(not game.buy_supply_authoritative(1, "nope"),
			"supply: unknown offer must fail")
	_check(player.coins == 1000,
			"supply: failed buys must never charge")

	# HUD: big shop button, overlay with 4 cards, single-player pause.
	var hud: Node = game.get_node_or_null("HUD")
	_check(hud != null, "supply: HUD missing from game scene")
	if hud != null:
		var shop_button: Button = hud.get_node_or_null(
				"HUDRoot/ShopButton") as Button
		_check(shop_button != null, "supply: ShopButton missing from HUD")
		if shop_button != null:
			_check(shop_button.size.y >= 88.0,
					"supply: ShopButton too small for a thumb: %s"
							% shop_button.size)
		hud.call("open_shop")
		_check(bool(hud.call("is_shop_open")),
				"supply: open_shop must open the overlay")
		_check(get_tree().paused,
				"supply: single-player shop must pause the match")
		var cards: Node = hud.get_node("ShopOverlay").find_child(
				"ShopCards", true, false)
		_check(cards != null and cards.get_child_count() == 4,
				"supply: shop overlay must show 4 cards")
		hud.call("close_shop")
		_check(not bool(hud.call("is_shop_open"))
				and not get_tree().paused,
				"supply: close_shop must close and unpause")

	# Clearing a classic wave drops supply beside the hero; every
	# fifth wave adds a medkit.
	var ammo_before: int = _ammo_pickup_count(game)
	game.wave_number = 4
	game._on_classic_wave_cleared()
	await process_frame
	await process_frame
	_check(_ammo_pickup_count(game) == ammo_before + 1,
			"supply: cleared wave must drop one ammo pack")
	_check(str(game.match_status).contains("supply dropped"),
			"supply: cleared wave must announce the supply drop")
	var medkits_before: int = _pickup_count(game, "medkit")
	game.wave_number = 5
	game._on_classic_wave_cleared()
	await process_frame
	await process_frame
	_check(_pickup_count(game, "medkit") == medkits_before + 1,
			"supply: fifth cleared wave must drop a medkit")

	# Pity: the 7th kill since the last ammo drop always drops a pack.
	var pity_at: Vector2 = player.global_position + Vector2(320, 0)
	ammo_before = _ammo_pickup_count_near(game, pity_at, 160.0)
	game._kills_since_ammo_drop = 6
	game.drop_zombie_rewards(pity_at, 0, false)
	await process_frame
	await process_frame
	_check(_ammo_pickup_count_near(game, pity_at, 160.0) == ammo_before + 1,
			"supply: pity kill must drop an ammo pack")
	_check(game._kills_since_ammo_drop == 0,
			"supply: pity drop must reset the counter")

	# Boss supply: three ammo packs and a medkit.
	var boss_at: Vector2 = player.global_position + Vector2(-420, 0)
	ammo_before = _ammo_pickup_count_near(game, boss_at, 160.0)
	medkits_before = _pickup_count(game, "medkit")
	game.drop_zombie_rewards(boss_at, 70, true)
	await process_frame
	await process_frame
	_check(_ammo_pickup_count_near(game, boss_at, 160.0) == ammo_before + 3,
			"supply: boss must drop three ammo packs")
	_check(_pickup_count(game, "medkit") == medkits_before + 1,
			"supply: boss must drop a medkit")

	# Renewable drops expire instead of carpeting the map forever.
	var expiring: GamePickup = load(
			"res://scenes/objects/Pickup.tscn").instantiate() as GamePickup
	expiring.item_id = "medkit"
	expiring.amount = 1
	expiring.lifetime_seconds = 0.05
	expiring.global_position = Vector2(9000, 9000)
	root.add_child(expiring)
	await create_timer(0.2).timeout
	_check(not is_instance_valid(expiring),
			"supply: expired drop must free itself")

	get_tree().paused = false
	game.queue_free()
	await process_frame
	GameState.current_mode = previous_mode
	GameState.current_level = previous_level
	print("supply_economy_test failures: %d" % failures)
	quit(0 if failures == 0 else 1)
