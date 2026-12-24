extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (autoloads required)
# Regression: armor equipment (owner request 2026-12-23). Helmets and
# chestplates drop from chests, are worn on the hero skin (overlay
# sheet synced to the body animation), equip/unequip/swap through the
# inventory, cut incoming damage, show in the HUD, replicate to other
# peers, and drop on death like weapons do.

class Arena extends "res://scripts/game.gd":
	var dropped_ids: Array[String] = []

	func _ready() -> void:
		pass

	func _process(_delta: float) -> void:
		pass

	func _physics_process(_delta: float) -> void:
		pass

	func spawn_pickup(item_id: String, _amount: int, _p_position: Vector2,
			_throw_velocity: Vector2 = Vector2.ZERO,
			_p_pickup_id: String = "", _lifetime: float = 0.0,
			_pickup_delay: float = 0.0) -> GamePickup:
		dropped_ids.append(item_id)
		return null

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _child(parent: Node, child: Node, child_name: String) -> Node:
	child.name = child_name
	parent.add_child(child)
	return child


func _slot_with_item(player: GamePlayer, item_id: String) -> int:
	for index: int in range(player.inventory.max_slots):
		if str(player.inventory.get_slot(index).get("id", "")) == item_id:
			return index
	return -1


func _run() -> void:
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)

	# Item definitions: two head pieces, two chest pieces, real art.
	var expected: Dictionary = {
		"miner_helmet": ["head", 0.10],
		"combat_helmet": ["head", 0.18],
		"bulletproof_vest": ["chest", 0.20],
		"steel_chestplate": ["chest", 0.30],
	}
	for item_id: String in expected.keys():
		var data: Dictionary = ItemDB.get_item(item_id)
		_check(str(data.get("type", "")) == "armor",
				"%s is not armor" % item_id)
		_check(str(data.get("armor_slot", "")) == str(expected[item_id][0]),
				"%s has the wrong armor slot" % item_id)
		_check(is_equal_approx(float(data.get("defense", 0.0)),
				float(expected[item_id][1])),
				"%s has the wrong defense" % item_id)
		_check(ResourceLoader.exists(str(data.get("sprite", ""))),
				"%s icon is missing" % item_id)
		_check(ResourceLoader.exists(str(data.get("overlay", ""))),
				"%s overlay sheet is missing" % item_id)
		_check(GameChest.loot_amount(item_id, 3) == 1,
				"%s chest drop amount is not 1" % item_id)

	# Chest armor table: weighted tiers, every roll maps to a piece.
	_check(GameChest.pick_armor_id(0) == "miner_helmet", "armor roll 0")
	_check(GameChest.pick_armor_id(29) == "miner_helmet", "armor roll 29")
	_check(GameChest.pick_armor_id(30) == "bulletproof_vest", "armor roll 30")
	_check(GameChest.pick_armor_id(59) == "bulletproof_vest", "armor roll 59")
	_check(GameChest.pick_armor_id(60) == "combat_helmet", "armor roll 60")
	_check(GameChest.pick_armor_id(81) == "combat_helmet", "armor roll 81")
	_check(GameChest.pick_armor_id(82) == "steel_chestplate", "armor roll 82")
	_check(GameChest.pick_armor_id(99) == "steel_chestplate", "armor roll 99")
	_check(GameChest.ARMOR_CHANCE > 0.3 and GameChest.ARMOR_CHANCE < 0.6,
			"armor chest chance is off")

	# Worn armor replicates to other peers (skin + defense agree).
	var player_scene_text: String = FileAccess.get_file_as_string(
			"res://scenes/objects/Player.tscn")
	_check(player_scene_text.contains(".:equipped_armor"),
			"equipped_armor is not in the replication config")

	var game: Arena = Arena.new()
	var map_container: Node = _child(game, Node2D.new(), "MapContainer")
	var navigation: Node = _child(map_container, NavigationRegion2D.new(),
			"NavigationRegion2D")
	_child(navigation, Node2D.new(), "MapRoot")
	var entities: Node = _child(map_container, Node2D.new(), "Entities")
	for node_name: String in ["PlayerSpawner", "BulletSpawner",
			"PickupSpawner", "ChestSpawner"]:
		_child(game, MultiplayerSpawner.new(), node_name)
	_child(game, AudioStreamPlayer.new(), "MatchMusic")
	root.add_child(game)
	current_scene = game

	var player: GamePlayer = load("res://scenes/objects/Player.tscn") \
			.instantiate() as GamePlayer
	entities.add_child(player)
	player.set_process(false)
	player.set_physics_process(false)
	player.global_position = Vector2(400, 400)
	await physics_frame

	_check(player.get_armor_reduction() == 0.0, "bare hero has armor")
	var head_sprite: Sprite2D = player.get_node_or_null(
			"ArmorSprite_head") as Sprite2D
	var chest_sprite: Sprite2D = player.get_node_or_null(
			"ArmorSprite_chest") as Sprite2D
	_check(head_sprite != null and chest_sprite != null,
			"armor overlay sprites were not built")
	_check(not head_sprite.visible and not chest_sprite.visible,
			"armor overlays show on a bare hero")

	# Looting a helmet wears it at once and changes the skin.
	_check(player.collect_item("miner_helmet"), "miner helmet not collected")
	_check(player.is_armor_equipped("miner_helmet"),
			"miner helmet was not auto-equipped")
	_check(head_sprite.visible and head_sprite.texture != null,
			"miner helmet is not visible on the skin")
	_check(is_equal_approx(player.get_armor_reduction(), 0.10),
			"miner helmet reduction is not 10%")
	# A duplicate piece stays on the ground for a teammate.
	_check(not player.collect_item("miner_helmet"),
			"duplicate miner helmet ate an inventory slot")

	# Chest piece stacks multiplicatively: 1 - 0.9 * 0.8 = 28%.
	_check(player.collect_item("bulletproof_vest"), "vest not collected")
	_check(player.is_armor_equipped("bulletproof_vest"),
			"vest was not auto-equipped")
	_check(chest_sprite.visible and chest_sprite.texture != null,
			"vest is not visible on the skin")
	_check(is_equal_approx(player.get_armor_reduction(), 0.28),
			"helmet+vest reduction is not 28%")

	# Damage actually drops by the armor amount.
	player.hp = 100.0
	player.health.set("current_health", 100.0)
	player.set("_invuln_timer", 0.0)
	_check(player.take_damage(50.0), "armored hit did not land")
	_check(is_equal_approx(player.hp, 64.0),
			"50 damage through 28%% armor left %f HP, not 64" % player.hp)

	# A stronger helmet swaps in; the old one stays in the inventory.
	_check(player.collect_item("combat_helmet"), "combat helmet not collected")
	_check(player.is_armor_equipped("combat_helmet"),
			"stronger helmet did not swap in")
	_check(not player.is_armor_equipped("miner_helmet"),
			"miner helmet is still worn after the swap")
	_check(_slot_with_item(player, "miner_helmet") >= 0,
			"swapped-out helmet left the inventory")
	_check(is_equal_approx(player.get_armor_reduction(), 1.0 - 0.82 * 0.8),
			"combat helmet + vest reduction is wrong")

	# Inventory use unequips, then re-equips; action info follows.
	var combat_slot: int = _slot_with_item(player, "combat_helmet")
	player.select_inventory_slot(combat_slot)
	var action: Dictionary = player.get_selected_action_info()
	_check(str(action.get("label", "")) == player.tr("UNEQUIP"),
			"worn armor action is not UNEQUIP")
	player.use_item(combat_slot)
	_check(not player.is_armor_equipped("combat_helmet"),
			"inventory use did not unequip the helmet")
	_check(not head_sprite.visible, "unequipped helmet still on the skin")
	action = player.get_selected_action_info()
	_check(str(action.get("label", "")) == player.tr("EQUIP"),
			"unworn armor action is not EQUIP")
	player.use_item(combat_slot)
	_check(player.is_armor_equipped("combat_helmet"),
			"inventory use did not re-equip the helmet")

	# Swapping back to the weaker piece through the inventory works.
	player.use_item(_slot_with_item(player, "miner_helmet"))
	_check(player.is_armor_equipped("miner_helmet"),
			"inventory swap back to miner helmet failed")

	# Steel chestplate: best combo stays under the cap.
	_check(player.collect_item("steel_chestplate"),
			"steel chestplate not collected")
	_check(player.is_armor_equipped("steel_chestplate"),
			"steel chestplate did not swap in")
	_check(player.get_armor_reduction() <= GamePlayer.MAX_ARMOR_REDUCTION,
			"armor reduction exceeds the cap")

	# Overlay tracks the body animation frame and facing.
	player.body_sprite.frame = GamePlayer.HERO_WALK_FRAME_BASE + 3
	player.body_sprite.flip_h = true
	player._sync_armor_visual()
	_check(head_sprite.frame == player.body_sprite.frame
			and chest_sprite.frame == player.body_sprite.frame,
			"armor overlay frame is not synced to the body")
	_check(head_sprite.flip_h and chest_sprite.flip_h,
			"armor overlay does not flip with the body")

	# HUD: star badge on worn pieces, armor plate, readable label.
	var hud: GameHUD = load("res://scenes/ui/HUD.tscn").instantiate() as GameHUD
	hud.player = player
	root.add_child(hud)
	await process_frame
	await process_frame
	hud._on_inventory_changed()
	var steel_slot: int = _slot_with_item(player, "steel_chestplate")
	_check(steel_slot >= 0 and hud.slot_badges[steel_slot].visible,
			"worn chestplate has no star badge in the HUD")
	var vest_slot: int = _slot_with_item(player, "bulletproof_vest")
	_check(vest_slot >= 0 and not hud.slot_badges[vest_slot].visible,
			"unworn vest shows a star badge in the HUD")
	hud._last_armor_reduction = -1.0
	hud._update_armor_panel()
	_check(hud.armor_panel.visible, "armor plate is hidden while armored")
	_check(hud.armor_label.text.contains("%"),
			"armor plate does not show the defense percent")
	player.select_inventory_slot(steel_slot)
	hud._update_selected_item_label()
	_check(hud.selected_item_label.text.contains("30%"),
			"selected armor label does not show its defense")
	# Badge follows equip/unequip on its own (no manual HUD refresh):
	# equipping changes no slot contents, so this guards the signal.
	player.use_item(steel_slot)
	await process_frame
	_check(not hud.slot_badges[steel_slot].visible,
			"badge stayed after unequipping the chestplate")
	player.use_item(steel_slot)
	await process_frame
	_check(hud.slot_badges[steel_slot].visible,
			"badge did not return after re-equipping the chestplate")
	hud.queue_free()
	await process_frame

	# Death drops every armor piece and respawn starts bare.
	player.set("_last_stand_used", true)
	player.hp = 10.0
	player.health.set("current_health", 10.0)
	player.set("_invuln_timer", 0.0)
	player.take_damage(1000.0)
	_check(str(player.equipped_armor.get("head", "x")).is_empty()
			and str(player.equipped_armor.get("chest", "x")).is_empty(),
			"death did not clear worn armor")
	for item_id: String in expected.keys():
		_check(item_id in game.dropped_ids,
				"death did not drop %s" % item_id)
		_check(_slot_with_item(player, item_id) == -1,
				"%s stayed in the inventory after death" % item_id)
	_check(player.get_armor_reduction() == 0.0,
			"dead hero still has armor reduction")

	await process_frame
	print("Armor equipment failures: %d" % failures)
	quit(1 if failures > 0 else 0)
