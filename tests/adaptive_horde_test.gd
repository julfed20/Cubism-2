extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (autoloads required)
# Regression: adaptive horde (owner idea 2026-12-24) -- zombies learn
# the hero's habits (favorite ground, favorite bush, dash direction,
# strafe rhythm in any direction, fight range, gun) and a growing
# minority of the wave acts on it. Fair: no extra speed/damage,
# telegraphs stay, memory decays when habits change.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)

	# Share: nothing while learning, grows, capped below half.
	_check(AdaptiveHorde.adaptive_share(1) == 0.0,
			"wave 1 must have no adaptive zombies")
	_check(AdaptiveHorde.adaptive_share(2) == 0.0,
			"wave 2 must have no adaptive zombies")
	_check(AdaptiveHorde.adaptive_share(3) > 0.0,
			"wave 3 should start adapting")
	_check(AdaptiveHorde.adaptive_share(6)
			> AdaptiveHorde.adaptive_share(3),
			"adaptive share must grow with waves")
	_check(AdaptiveHorde.adaptive_share(30) <= 0.45,
			"adaptive share must stay a minority")
	var flags: Array[bool] = AdaptiveHorde.adaptive_spawn_flags(9, 20)
	var adaptive_count: int = 0
	for flag: bool in flags:
		if flag:
			adaptive_count += 1
	_check(adaptive_count >= 7 and adaptive_count <= 10,
			"wave 9 flags should be ~45%% adaptive, got %d" % adaptive_count)

	# Favorite zone: camping one place is learned and ambushed.
	var horde := AdaptiveHorde.new()
	_check(horde.favorite_zone().is_empty(),
			"no habits before any observation")
	for i: int in 60:
		horde.observe_position(Vector2(1000, 1000)
				+ Vector2(float(i % 5) * 20.0, float(i % 3) * 20.0))
	var zone: Dictionary = horde.favorite_zone()
	_check(not zone.is_empty(), "camping must produce a favorite zone")
	_check((zone["point"] as Vector2).distance_to(Vector2(1040, 1020)) < 300.0,
			"favorite zone must be where the hero camps")
	_check(horde.ambush_point(Vector2(3000, 1000))
			.distance_to(zone["point"]) < 1.0,
			"ambush point must be the favorite zone")

	# Forgetting: move camp elsewhere and the old favorite fades.
	for i: int in 160:
		horde.observe_position(Vector2(4000, 3000))
	var moved: Dictionary = horde.favorite_zone()
	_check(not moved.is_empty()
			and (moved["point"] as Vector2).distance_to(Vector2(4000, 3000)) < 300.0,
			"changed habits must replace the old favorite zone")

	# Roaming evenly: no favorite to ambush.
	var roamer := AdaptiveHorde.new()
	for i: int in 120:
		roamer.observe_position(Vector2(float(i % 12) * 700.0,
				float(i / 12) * 700.0))
	_check(roamer.favorite_zone().is_empty(),
			"even roaming must not invent a favorite zone")

	# Favorite bush: the bush he always runs through gets an ambush.
	var bush_horde := AdaptiveHorde.new()
	_check(bush_horde.favorite_bush().is_empty(),
			"no bush habit before visits")
	for i: int in 5:
		bush_horde.observe_bush(Vector2(640, 512))
	bush_horde.observe_bush(Vector2(3000, 3000))
	var bush: Dictionary = bush_horde.favorite_bush()
	_check(not bush.is_empty()
			and (bush["point"] as Vector2).distance_to(Vector2(640, 512)) < 1.0,
			"favorite bush must be the one he keeps using")

	# Dash habit: always dashing left gives a leftward lead, capped.
	var dasher := AdaptiveHorde.new()
	for i: int in 6:
		dasher.observe_dash(Vector2.LEFT)
	var lead: Vector2 = dasher.dash_lead()
	_check(lead.x < -40.0 and absf(lead.y) < 1.0,
			"habitual left dash must lead shots left")
	_check(lead.length() <= AdaptiveHorde.MAX_DASH_LEAD + 0.1,
			"dash lead must stay capped for fairness")
	var random_dasher := AdaptiveHorde.new()
	for dir: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP,
			Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		random_dasher.observe_dash(dir)
	_check(random_dasher.dash_lead().length() < 40.0,
			"unpredictable dashing must give no strong lead")

	# Sniper prediction: velocity + habitual velocity + dash lead.
	var predicted: Vector2 = AdaptiveHorde.predict_position(
			Vector2(100, 100), Vector2(200, 0), Vector2(200, 0),
			Vector2(-60, 0), 0.5)
	_check(predicted.distance_to(Vector2(140, 100)) < 1.0,
			"prediction must blend velocity, habit and dash lead")

	# Strafe rhythm, 2D: pacing diagonally flips both axes.
	var pacer := AdaptiveHorde.new()
	for step: int in 200:
		var phase: int = (step / 8) % 2 # flip every 0.8 s at dt 0.1
		var dir: float = 1.0 if phase == 0 else -1.0
		pacer.observe_strafe(Vector2(160, 120) * dir, 0.1)
	_check(pacer.has_strafe_pattern(),
			"diagonal pacing must be learned as a pattern")
	var pattern: Dictionary = pacer.strafe_pattern()
	_check(not (pattern["x"] as Dictionary).is_empty()
			and not (pattern["y"] as Dictionary).is_empty(),
			"strafe pattern must cover both axes")
	# Pattern math: right at 200, flip in 0.3 s, period 0.8 s,
	# window 1.0 s -> +60 right, then 0.7 s left = -80 net.
	var disp: Vector2 = AdaptiveHorde.pattern_displacement(
			0, 1.0, 200.0, 0.8, 0.3, 1.0)
	_check(absf(disp.x + 80.0) < 1.0 and disp.y == 0.0,
			"pattern displacement must flip at the learned period")
	var disp_y: Vector2 = AdaptiveHorde.pattern_displacement(
			1, -1.0, 200.0, 0.8, 0.3, 1.0)
	_check(absf(disp_y.y - 80.0) < 1.0 and disp_y.x == 0.0,
			"vertical pattern displacement must work too")

	# Fight range + gun habits.
	var brawler := AdaptiveHorde.new()
	for i: int in 30:
		brawler.observe_combat_distance(180.0)
		brawler.observe_weapon("shotgun")
	_check(brawler.fights_close(), "close fighter must be recognised")
	_check(brawler.favorite_weapon() == "shotgun",
			"favorite gun must be remembered")
	var ambush_far: Vector2 = Vector2.ZERO
	for i: int in 60:
		brawler.observe_position(Vector2(1000, 1000))
	ambush_far = brawler.ambush_point(Vector2(3000, 1000))
	_check(ambush_far.x < 1000.0,
			"shotgun ambush ring must stand off from the favorite zone")

	# Persistence round-trip, faded between runs.
	var saved: Dictionary = horde.to_dict()
	var restored := AdaptiveHorde.new()
	restored.from_dict(saved)
	_check(restored.has_favorite_zone(),
			"habits must survive a save/load round-trip")

	# Zombie behaviour: bush ambush hides, reveals with warning,
	# then hunts; adaptive prediction uses the pattern.
	var arena := Node2D.new()
	root.add_child(arena)
	current_scene = arena
	var player: GamePlayer = load("res://scenes/objects/Player.tscn") \
			.instantiate() as GamePlayer
	arena.add_child(player)
	await physics_frame
	player.global_position = Vector2(30000, 30000)

	var ambusher: GameZombie = load("res://scenes/objects/Zombie.tscn") \
			.instantiate() as GameZombie
	ambusher.is_adaptive = true
	ambusher.hunts_always = true
	ambusher.adaptive_goal = player.global_position + Vector2(900, 0)
	ambusher.has_adaptive_goal = true
	ambusher.ambush_state = 1
	ambusher.speed = 0.0
	ambusher.global_position = ambusher.adaptive_goal
	arena.add_child(ambusher)
	await physics_frame
	await physics_frame
	_check(ambusher.ambush_state == 2,
			"ambusher must settle hidden in the bush")
	# Hero walks his usual route into trigger range: reveal first,
	# planted, before any attack can land.
	player.global_position = ambusher.global_position + Vector2(200, 0)
	await physics_frame
	await physics_frame
	_check(ambusher.ambush_state == 3,
			"ambush must reveal with a warning before attacking")
	for i: int in 40:
		await physics_frame
	_check(ambusher.ambush_state == 0,
			"ambush must end after the reveal warning")

	# Adaptive prediction beats the plain linear guess on a pacer:
	# hero moving right but due to flip left in 0.2 s.
	var sniper: GameZombie = load("res://scenes/objects/Zombie.tscn") \
			.instantiate() as GameZombie
	sniper.is_adaptive = true
	sniper.is_spitter = true
	sniper.adaptive_strafe = {"x": {"sign": 1.0, "speed": 200.0,
			"period": 0.8, "to_flip": 0.2}, "y": {}}
	arena.add_child(sniper)
	player.velocity = Vector2(200, 0)
	var aim: Vector2 = sniper._predicted_target_position(player, 1.0)
	_check(aim.x < player.global_position.x,
			"sniper must aim where the pattern puts the hero, not ahead")

	# Wiring guards: game observes, arms, hints once, RU/SAH text.
	var game_source: String = FileAccess.get_file_as_string(
			"res://scripts/game.gd")
	_check(game_source.contains("_arm_adaptive_zombie"),
			"wave spawns must arm adaptive zombies")
	_check(game_source.contains("observe_bush"),
			"game must learn the favorite bush")
	_check(game_source.contains("The koryagi remembered your favorite places!"),
			"one-time honest hint missing")
	var language_source: String = FileAccess.get_file_as_string(
			"res://autoloads/LanguageManager.gd")
	_check(language_source.contains("Коряги запомнили твои любимые места!"),
			"Russian adaptive hint missing")
	_check(language_source.contains("таптыыр сирдэргин"),
			"SAH adaptive hint missing")
	var zombie_source: String = FileAccess.get_file_as_string(
			"res://scripts/zombie.gd")
	_check(zombie_source.contains("AMBUSH_REVEAL_SECONDS"),
			"bush ambush reveal warning missing")

	quit(0 if failures == 0 else 1)
