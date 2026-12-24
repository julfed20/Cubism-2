extends SceneTree
# Regression (owner playtest 2026-12-24): every ranged attack must
# show where it will land BEFORE it fires. Tar bomb: aim preview arc
# + landing ring while selected, ring == blast radius, preview
# landing == real landing (wall-shortened too). Boss: stone arc +
# landing ring during the whole throw windup, bat strike ring during
# the bat windup. Spitter/runner/exploder/screamer telegraphs already
# exist and are covered by dash_threats/elite tests.

class Arena extends "res://scripts/game.gd":
	func _ready() -> void:
		pass

	func _process(_delta: float) -> void:
		pass

	func _physics_process(_delta: float) -> void:
		pass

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
	var blast_radius: float = float(ItemDB.get_item("tar_bomb").get("blast_radius", 0.0))
	var throw_range: float = float(ItemDB.get_item("tar_bomb").get("throw_range", 0.0))

	# Arc math matches the flying visual's hop.
	_check(ThrowPreview.arc_point(Vector2.ZERO, Vector2(260, 0), 0.0) == Vector2.ZERO,
			"preview arc must start at the hero")
	_check(ThrowPreview.arc_point(Vector2.ZERO, Vector2(260, 0), 1.0)
			.distance_to(Vector2(260, 0)) < 0.01,
			"preview arc must end at the landing point")
	_check(is_equal_approx(
			ThrowPreview.arc_point(Vector2.ZERO, Vector2(260, 0), 0.5).y, -42.0),
			"preview arc hop must match the thrown visual")

	var game: Arena = Arena.new()
	var map_container: Node = _child(game, Node2D.new(), "MapContainer")
	var navigation: Node = _child(map_container, NavigationRegion2D.new(), "NavigationRegion2D")
	_child(navigation, Node2D.new(), "MapRoot")
	var entities: Node = _child(map_container, Node2D.new(), "Entities")
	for node_name: String in ["PlayerSpawner", "BulletSpawner", "PickupSpawner", "ChestSpawner"]:
		_child(game, MultiplayerSpawner.new(), node_name)
	_child(game, AudioStreamPlayer.new(), "MatchMusic")
	root.add_child(game)
	current_scene = game
	game.load_map(load("res://scenes/maps/Island.tscn") as PackedScene)

	var origin := Vector2(50000, 50000)
	var player: GamePlayer = load("res://scenes/objects/Player.tscn").instantiate() as GamePlayer
	entities.add_child(player)
	player.global_position = origin
	player.set_physics_process(false)
	await physics_frame

	# Open ground: preview landing is exactly throw_range ahead and
	# the ring is the blast radius.
	var preview: Dictionary = game.throw_preview_for(player, "tar_bomb", Vector2.RIGHT)
	_check(not preview.is_empty(), "tar bomb preview data missing")
	_check(Vector2(preview["landing"]).distance_to(origin + Vector2(throw_range, 0)) < 1.0,
			"preview landing is not the real throw landing")
	_check(is_equal_approx(float(preview["radius"]), blast_radius),
			"preview ring is not the blast radius")

	# Wall in the way: preview shortens exactly like the throw, and
	# the thrown visual then targets the previewed point.
	var wall := StaticBody2D.new()
	wall.name = "PreviewTestWall"
	wall.collision_layer = 1
	wall.collision_mask = 0
	var wall_shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(14, 200)
	wall_shape.shape = rectangle
	wall.add_child(wall_shape)
	entities.add_child(wall)
	wall.global_position = origin + Vector2(150, 0)
	await physics_frame
	await physics_frame
	var walled: Dictionary = game.throw_preview_for(player, "tar_bomb", Vector2.RIGHT)
	var walled_landing: Vector2 = walled["landing"]
	_check(walled_landing.x < origin.x + 150.0
			and walled_landing.x > origin.x + 100.0,
			"preview must shorten at the wall like the real throw")
	_check(player.inventory.add_item("tar_bomb", 1), "could not add tar bomb")
	game.throw_resin_bomb(player, Vector2.RIGHT, _slot_with_item(player, "tar_bomb"))
	var thrown: GameThrownItemVisual = null
	for entity: Node in entities.get_children():
		if entity is GameThrownItemVisual:
			thrown = entity as GameThrownItemVisual
	_check(thrown != null, "thrown bomb visual was not spawned")
	if thrown != null:
		_check(thrown.target_position().distance_to(walled_landing) < 1.0,
				"real landing differs from the previewed landing")

	# Selected tar bomb shows the preview node; other selections hide it.
	_check(player.inventory.add_item("tar_bomb", 1), "could not add second tar bomb")
	player.select_inventory_slot(_slot_with_item(player, "tar_bomb"))
	player.set_process(true)
	await process_frame
	await process_frame
	var preview_node: Node2D = player.get_node_or_null("ThrowPreview") as Node2D
	_check(preview_node != null, "throw preview node missing on local hero")
	if preview_node != null:
		_check(preview_node.call("is_showing"),
				"preview must show while the tar bomb is selected")
		_check(is_equal_approx(float(preview_node.call("preview_radius")), blast_radius),
				"shown preview ring is not the blast radius")
	player.select_inventory_slot(0)
	await process_frame
	await process_frame
	if preview_node != null:
		_check(not preview_node.call("is_showing"),
				"preview must hide when another item is selected")
	player.set_process(false)

	# Boss stone: arc + ring telegraph during the windup, locked to
	# the aim point (hero standing still: aim == hero position).
	var boss: GameZombie = load("res://scenes/objects/Zombie.tscn").instantiate() as GameZombie
	boss.is_boss = true
	boss.hunts_always = true
	boss.speed = 0.0
	entities.add_child(boss)
	boss.global_position = origin + Vector2(2000, 0)
	player.global_position = boss.global_position + Vector2(430, 0)
	player.velocity = Vector2.ZERO
	await physics_frame
	boss.set("_can_attack", true)
	boss.call("_boss_throw_attack", player)
	_check(boss.boss_action_code == GameZombie.BOSS_ACTION_THROW_WINDUP,
			"boss throw windup did not start")
	_check(boss.telegraph_direction.distance_to(Vector2.RIGHT) < 0.01,
			"boss telegraph must point at the locked aim")
	_check(absf(boss.telegraph_length - 430.0) < 1.0,
			"boss telegraph length must reach the aim point")
	boss.call("_update_attack_telegraph", 0.016)
	var telegraph: Node2D = boss.get_node_or_null("AttackTelegraph") as Node2D
	_check(telegraph != null and telegraph.visible,
			"boss stone telegraph must be visible during the windup")
	if telegraph != null:
		_check(int(telegraph.get("kind")) == 6,
				"boss stone telegraph kind must be the arc+ring")
	await create_timer(1.8).timeout
	_check(boss.telegraph_direction == Vector2.ZERO,
			"boss telegraph must clear after the throw")

	# Boss bat: strike ring during the windup.
	player.global_position = boss.global_position + Vector2(120, 0)
	boss.set("_can_attack", true)
	boss.call("_boss_bat_attack", player)
	_check(boss.boss_action_code == GameZombie.BOSS_ACTION_BAT_WINDUP,
			"boss bat windup did not start")
	_check(is_equal_approx(boss.telegraph_length, GameZombie.BOSS_BAT_STRIKE_RANGE),
			"bat telegraph ring must be the exact strike radius")
	boss.call("_update_attack_telegraph", 0.016)
	if telegraph != null:
		_check(telegraph.visible and int(telegraph.get("kind")) == 7,
				"boss bat telegraph must show the strike ring")
	await create_timer(1.6).timeout

	print("aim_telegraphs_test failures: %d" % failures)
	quit(failures)
