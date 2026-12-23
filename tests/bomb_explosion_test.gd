extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (autoloads required)
# Regression: the tar bomb must show its exact blast zone while flying,
# explode with area damage/knockback falloff, respect walls, leave resin,
# and keep a scorched crater after the resin would have faded.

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


func _zombie(entities: Node, at: Vector2, zombie_name: String) -> GameZombie:
	var zombie: GameZombie = load("res://scenes/objects/Zombie.tscn").instantiate() as GameZombie
	zombie.name = zombie_name
	entities.add_child(zombie)
	zombie.global_position = at
	zombie.set_process(false)
	zombie.set_physics_process(false)
	return zombie


func _run() -> void:
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	var game_script: GDScript = load("res://scripts/game.gd") as GDScript
	var item_data: Dictionary = ItemDB.get_item("tar_bomb")
	var blast_radius: float = float(item_data.get("blast_radius", 0.0))
	var max_damage: float = float(item_data.get("blast_damage", 0.0))
	var min_damage: float = float(item_data.get("blast_min_damage", 0.0))
	_check(blast_radius >= 100.0, "tar bomb blast radius is too small to read")
	_check(max_damage > min_damage and min_damage > 0.0,
		"tar bomb damage falloff is not configured")
	_check(is_equal_approx(game_script.blast_damage_for_distance(
		0.0, blast_radius, max_damage, min_damage), max_damage),
		"blast centre does not deal full damage")
	_check(is_equal_approx(game_script.blast_damage_for_distance(
		blast_radius, blast_radius, max_damage, min_damage), min_damage),
		"blast edge does not deal minimum damage")
	_check(game_script.blast_damage_for_distance(
		blast_radius + 1.0, blast_radius, max_damage, min_damage) == 0.0,
		"blast damages outside its marked zone")
	_check(game_script.blast_knockback_for_distance(0.0, blast_radius, 560.0) >
		game_script.blast_knockback_for_distance(blast_radius, blast_radius, 560.0),
		"blast knockback does not fall off toward the edge")
	_check(ResourceLoader.exists("res://sounds/bomb_explosion.wav"),
		"bomb explosion sound is missing")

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
	var ground_layer: TileMapLayer = null
	for node: Node in game.map_root.find_children("*", "TileMapLayer", true, false):
		ground_layer = node as TileMapLayer
	_check(ground_layer != null and ground_layer.z_index == -3,
		"ground tiles must sit below scorch/resin/warning effects")

	var origin := Vector2(50000, 50000)
	var landing: Vector2 = origin + Vector2(260, 0)
	var player: GamePlayer = load("res://scenes/objects/Player.tscn").instantiate() as GamePlayer
	entities.add_child(player)
	player.global_position = origin
	player.set_process(false)
	player.set_physics_process(false)

	var centre_zombie: GameZombie = _zombie(entities, landing, "BombCentreZombie")
	var edge_zombie: GameZombie = _zombie(entities,
		landing + Vector2(blast_radius - 8.0, 0), "BombEdgeZombie")
	var outside_zombie: GameZombie = _zombie(entities,
		landing + Vector2(blast_radius + 24.0, 0), "BombOutsideZombie")
	var sheltered_zombie: GameZombie = _zombie(entities,
		landing + Vector2(80, -80), "BombShelteredZombie")
	var wall := StaticBody2D.new()
	wall.name = "BombTestWall"
	wall.collision_layer = 1
	wall.collision_mask = 0
	var wall_shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(14, 90)
	wall_shape.shape = rectangle
	wall.add_child(wall_shape)
	entities.add_child(wall)
	wall.global_position = landing + Vector2(40, -70)
	await physics_frame

	var explosion_baseline: int = get_nodes_in_group("bomb_explosion").size()
	var resin_baseline: int = get_nodes_in_group("resin_patch").size()
	var player_hp_before: float = player.hp
	_check(player.inventory.add_item("tar_bomb", 1), "could not add tar bomb")
	game.throw_resin_bomb(player, Vector2.RIGHT, _slot_with_item(player, "tar_bomb"))

	var thrown: GameThrownItemVisual = null
	for entity: Node in entities.get_children():
		if entity is GameThrownItemVisual:
			thrown = entity as GameThrownItemVisual
	_check(thrown != null, "thrown bomb visual was not spawned")
	if thrown != null:
		_check(is_equal_approx(thrown.blast_radius, blast_radius),
			"flying bomb does not show the exact blast radius")
		_check(thrown.target_position().distance_to(landing) < 1.0,
			"blast warning ring is not centred on the landing point")
		# Textured ring sprite, not per-frame vector arcs (phone lag fix).
		var ring: Sprite2D = thrown.get_node_or_null("BlastWarningRing") as Sprite2D
		_check(ring != null and ring.texture != null,
			"blast warning ring is not a textured sprite")
		if ring != null:
			_check(absf(ring.scale.x * GameThrownItemVisual.RING_TEXTURE_RADIUS
				- blast_radius) < blast_radius * 0.03,
				"warning ring texture is not scaled to the blast radius")

	await create_timer(0.62).timeout
	_check(centre_zombie.dead or centre_zombie.hp <= 0.0,
		"zombie in the blast centre survived full damage")
	_check(edge_zombie.hp < edge_zombie.max_hp and edge_zombie.hp > 0.0,
		"zombie near the blast edge did not take falloff damage")
	_check(edge_zombie.knockback_velocity.length() > 100.0,
		"blast edge did not knock the zombie back")
	_check(is_equal_approx(outside_zombie.hp, outside_zombie.max_hp),
		"zombie outside the marked zone took blast damage")
	_check(is_equal_approx(sheltered_zombie.hp, sheltered_zombie.max_hp),
		"blast damage passed through a wall")
	_check(is_equal_approx(player.hp, player_hp_before),
		"thrower outside the zone took blast damage")
	_check(get_nodes_in_group("resin_patch").size() == resin_baseline + 1,
		"detonation did not leave the slowing resin puddle")

	var explosion: GameBombExplosion = null
	for entity: Node in entities.get_children():
		if entity is GameBombExplosion:
			explosion = entity as GameBombExplosion
	_check(explosion != null, "detonation did not spawn an explosion/scorch node")
	_check(get_nodes_in_group("bomb_explosion").size() == explosion_baseline + 1,
		"explosion group count did not increase by one")
	if explosion != null:
		_check(is_equal_approx(explosion.blast_radius, blast_radius),
			"explosion animation radius differs from the damage zone")
		_check(explosion.is_animation_playing(),
			"explosion animation was not playing after landing")
		# Textured animated sprite sheet, not vector draw calls or CPU
		# particles (the phone-lag fix the owner asked for).
		var explosion_sprite: AnimatedSprite2D = explosion.get_node_or_null(
			"ExplosionSprite") as AnimatedSprite2D
		_check(explosion_sprite != null and explosion_sprite.is_playing(),
			"explosion is not a playing animated texture")
		if explosion_sprite != null and explosion_sprite.sprite_frames != null:
			_check(explosion_sprite.sprite_frames.get_frame_count("explode")
				== GameBombExplosion.FRAME_COUNT,
				"explosion sprite sheet frame count changed")
		var scorch_sprite: Sprite2D = explosion.get_node_or_null(
			"ScorchSprite") as Sprite2D
		_check(scorch_sprite != null and scorch_sprite.texture != null,
			"scorched crater is not a textured sprite")
		_check(explosion.get_node_or_null("ExplosionSparks") == null
			and explosion.get_node_or_null("ExplosionSmoke") == null,
			"explosion still spawns CPU particles")
		var resin: ResinPatch = null
		for entity: Node in entities.get_children():
			if entity is ResinPatch:
				resin = entity as ResinPatch
		_check(resin != null, "resin puddle node missing after detonation")
		if resin != null:
			var puddle_sprite: AnimatedSprite2D = resin.get_node_or_null(
				"PuddleSprite") as AnimatedSprite2D
			_check(puddle_sprite != null and puddle_sprite.is_playing(),
				"resin puddle is not a playing animated texture")
		_check(explosion.scorch_alpha() > 0.0,
			"scorched crater is invisible during the explosion")
		# Fast-forward past the 6 s resin puddle: the crater must remain.
		explosion._process(7.0)
		_check(explosion.remaining_scorch_seconds() > 9.0,
			"scorch mark does not outlive the resin puddle")
		_check(explosion.scorch_alpha() > 0.0,
			"scorch mark faded with the resin puddle")
		explosion._process(20.0)
		await process_frame
		_check(not is_instance_valid(explosion),
			"scorch mark never expires")

	# Free the whole arena: its Island navigation region, zombies and
	# player otherwise stay in the tree and pollute later tests in
	# run_all (the pathfinding crowd wedged on this leftover island).
	game.queue_free()
	await process_frame
	await physics_frame

	print("Bomb explosion regression failures: %d" % failures)
	quit(1 if failures > 0 else 0)
