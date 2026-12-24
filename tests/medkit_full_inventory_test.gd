extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (autoloads required)
# Regression (owner playtest 2026-12-24, video HP 77->59->51): low
# HP, the medkit lesson sent the hero to a chest, the medkit dropped
# -- and all 9 inventory slots were full, so the pickup silently
# failed and the medkit lay on the ground unusable. Owner
# correction the same evening: the auto-swap is allowed ONLY while
# the lesson explicitly tells the hero to pick up the medkit. In
# every other case (normal match, low-HP tip, other tutorial
# steps) the inventory is never touched.

var failures: int = 0
var _game: Node
var _player: GamePlayer
var _hud: Node


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


## Drive the lesson state directly (the real lesson also spawns a
## chest and dim overlay; the gate only reads these two fields).
func _set_lesson(phase: String) -> void:
	_hud.set("_medkit_lesson_active", not phase.is_empty())
	_hud.set("_medkit_phase", phase)
	_hud.set("_medkit_start_hp", 30.0)
	_hud.set("_tutorial_step", -1)
	_hud.set("_tip_id", "")


func _set_hp(value: float) -> void:
	_player.health.set("current_health", value)
	_player.hp = value


func _clear_ground() -> void:
	for node: Node in _game.get_node("MapContainer/Entities").get_children():
		if node is GamePickup:
			node.queue_free()


func _ground(item_id: String) -> GamePickup:
	for node: Node in _game.get_node("MapContainer/Entities").get_children():
		if node is GamePickup and not node.is_queued_for_deletion() \
				and (node as GamePickup).item_id == item_id:
			return node as GamePickup
	return null


func _ground_count() -> int:
	var total: int = 0
	for node: Node in _game.get_node("MapContainer/Entities").get_children():
		if node is GamePickup and not node.is_queued_for_deletion():
			total += 1
	return total


func _has(item_id: String) -> bool:
	for index: int in range(_player.inventory.max_slots):
		if str(_player.inventory.get_slot(index).get("id", "")) == item_id:
			return true
	return false


func _amount(item_id: String) -> int:
	var total: int = 0
	for index: int in range(_player.inventory.max_slots):
		var slot: Dictionary = _player.inventory.get_slot(index)
		if str(slot.get("id", "")) == item_id:
			total += int(slot.get("amount", 0))
	return total


func _is_full() -> bool:
	for index: int in range(_player.inventory.max_slots):
		if _player.inventory.get_slot(index).is_empty():
			return false
	return true


## Reset to an empty inventory, then add the given items (weapon
## reserve ammo arrives automatically, like a real pickup).
func _setup(items: Array) -> void:
	var empty: Array = []
	for index: int in range(_player.inventory.max_slots):
		empty.append({})
	_player.equipped_armor = {"head": "", "chest": ""}
	_player.inventory.apply_snapshot(empty, -1)
	_player.magazine.clear()
	for entry: Variant in items:
		var pair: Array = entry as Array
		_player.inventory.add_item(str(pair[0]), int(pair[1]))
	_player.select_inventory_slot(0)


func _run() -> void:
	var previous_mode: String = GameState.current_mode
	var previous_level: int = GameState.current_level
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	GameState.current_mode = "classic"
	GameState.current_level = 1
	_game = load("res://scenes/Game.tscn").instantiate()
	root.add_child(_game)
	current_scene = _game
	await process_frame
	await process_frame
	await physics_frame
	for node: Node in _game.get_node("MapContainer/Entities").get_children():
		if node is GamePlayer:
			_player = node as GamePlayer
	_check(_player != null, "medkit swap: local player did not spawn")
	if _player == null:
		_done(previous_mode, previous_level)
		return
	_hud = _game.get_node_or_null("HUD")
	var hud: Node = _hud

	# (a) Lesson says "take the medkit" + full inventory + ammo
	# for a missing weapon: the useless ammo goes to the ground,
	# the medkit comes in selected, everything else stays.
	_clear_ground()
	await process_frame
	_setup([["pistol", 1], ["ammo_rifle", 20], ["tar_bomb", 2],
			["pulse_beacon", 1], ["noise_lure", 1],
			["sentry_tower", 1], ["miner_helmet", 1],
			["bulletproof_vest", 1]])
	_check(_is_full(), "medkit swap (a): setup must fill all 9 slots")
	_set_hp(51.0)
	_set_lesson("pickup")
	_check(_player.collect_item("medkit", 1),
			"medkit swap (a): wounded full-inventory pickup must succeed")
	_check(_has("medkit"), "medkit swap (a): medkit must be in inventory")
	_check(str(_player.inventory.get_selected().get("id", "")) == "medkit",
			"medkit swap (a): medkit must become the selected slot")
	_check(not _has("ammo_rifle"),
			"medkit swap (a): ammo for the missing rifle must leave")
	_check(_has("pistol") and _has("tar_bomb") and _has("pulse_beacon"),
			"medkit swap (a): useful items must stay")
	await process_frame
	await process_frame
	var dropped: GamePickup = _ground("ammo_rifle")
	_check(dropped != null and dropped.amount == 20,
			"medkit swap (a): dropped ammo must lie on the ground whole")
	_check(dropped != null and dropped.pickup_delay_seconds > 0.0,
			"medkit swap (a): dropped item needs the anti-cycle delay")
	_check(hud != null and hud.get_node("HUDRoot/MedkitSwapToast").visible,
			"medkit swap (a): toast must be visible")
	# Anti-cycle: touching it during the delay does nothing; after
	# the delay the still-full inventory refuses it; after healing
	# (medkit consumed, slot free) it picks back up.
	if dropped != null:
		dropped.flying = false
		dropped._on_body_entered(_player)
		_check(is_instance_valid(dropped) and not _has("ammo_rifle"),
				"medkit swap (a): delay must block instant re-pickup")
		dropped.set("_age", dropped.pickup_delay_seconds + 0.1)
		dropped._on_body_entered(_player)
		_check(not _has("ammo_rifle"),
				"medkit swap (a): full inventory must not re-take it")
		_player.use_item(_player.inventory.selected_slot)
		_check(_player.hp > 51.0 and not _has("medkit"),
				"medkit swap (a): selected medkit must heal when used")
		dropped._on_body_entered(_player)
		_check(_has("ammo_rifle") and _amount("ammo_rifle") == 20,
				"medkit swap (a): dropped item must be re-pickable after healing")

	# (b) Outside the lesson: wounded + full inventory must NOT
	# swap -- the medkit stays on the ground, nothing is dropped,
	# the player decides for himself (owner correction).
	_clear_ground()
	await process_frame
	_setup([["pistol", 1], ["ammo_rifle", 20], ["tar_bomb", 2],
			["pulse_beacon", 1], ["noise_lure", 1],
			["sentry_tower", 1], ["miner_helmet", 1],
			["bulletproof_vest", 1]])
	_set_hp(40.0)
	_set_lesson("")
	var ground_before_b: int = _ground_count()
	_check(not _player.collect_item("medkit", 1),
			"medkit swap (b): no lesson, no swap")
	_check(_has("ammo_rifle") and not _has("medkit")
			and str(_player.inventory.get_selected().get("id", ""))
				== "pistol",
			"medkit swap (b): inventory untouched outside the lesson")
	await process_frame
	_check(_ground_count() == ground_before_b,
			"medkit swap (b): nothing dropped outside the lesson")

	# (c) Tutorial active but the step is not about the medkit
	# (and the low-HP tip is showing): still no swap.
	_set_lesson("")
	_hud.set("_tutorial_step", 1)
	_hud.set("_tip_id", "low_hp")
	_check(not _player.collect_item("medkit", 1),
			"medkit swap (c): other tutorial step must not swap")
	_check(_has("ammo_rifle") and not _has("medkit"),
			"medkit swap (c): inventory untouched on other steps")
	_hud.set("_tutorial_step", -1)
	_hud.set("_tip_id", "")
	# The lesson "use" phase (medkit already in hand) is not a
	# pickup step either.
	_set_lesson("use")
	_check(not _player.collect_item("medkit", 1),
			"medkit swap (c): use phase must not swap")
	_set_lesson("")

	# (d) Lesson + no "100% useless" item: the least valuable consumable
	# (noise lure) goes; selected gun, spare gun and worn armor stay.
	_clear_ground()
	await process_frame
	_setup([["pistol", 1], ["bulletproof_vest", 1], ["tar_bomb", 2],
			["pulse_beacon", 1], ["noise_lure", 1],
			["sentry_tower", 1], ["smg", 1]])
	_player.equip_armor("bulletproof_vest")
	_player.select_inventory_slot(0)
	_check(_is_full(), "medkit swap (d): setup must fill all 9 slots")
	_set_hp(40.0)
	_set_lesson("chest")
	_check(_player.collect_item("medkit", 1),
			"medkit swap (d): pickup must succeed without useless items")
	_check(_has("medkit") and not _has("noise_lure"),
			"medkit swap (d): least valuable consumable must go")
	_check(_has("pistol") and _has("smg"),
			"medkit swap (d): weapons must stay")
	_check(_player.is_armor_equipped("bulletproof_vest")
			and _has("bulletproof_vest"),
			"medkit swap (d): worn armor must stay worn")
	await process_frame
	await process_frame
	_check(_ground("noise_lure") != null,
			"medkit swap (d): consumable must lie on the ground, not vanish")

	# (e) Lesson active but full HP: no swap, the medkit stays and the
	# inventory is untouched.
	_clear_ground()
	await process_frame
	_setup([["pistol", 1], ["ammo_rifle", 20], ["tar_bomb", 2],
			["pulse_beacon", 1], ["noise_lure", 1],
			["sentry_tower", 1], ["miner_helmet", 1],
			["bulletproof_vest", 1]])
	_set_hp(_player.max_hp)
	_set_lesson("pickup")
	var ground_before: int = _ground_count()
	_check(not _player.collect_item("medkit", 1),
			"medkit swap (e): full HP must not swap")
	_check(_has("ammo_rifle") and not _has("medkit"),
			"medkit swap (e): inventory must be untouched at full HP")
	await process_frame
	_check(_ground_count() == ground_before,
			"medkit swap (e): nothing may be dropped at full HP")

	# (f) Room in the medkit stack: ordinary pickup, no drop, the
	# selected slot does not change.
	_clear_ground()
	await process_frame
	_setup([["pistol", 1], ["medkit", 2], ["ammo_rifle", 20],
			["tar_bomb", 2], ["pulse_beacon", 1], ["noise_lure", 1],
			["sentry_tower", 1], ["miner_helmet", 1]])
	_check(_is_full(), "medkit swap (f): setup must fill all 9 slots")
	_set_hp(51.0)
	_set_lesson("")
	ground_before = _ground_count()
	_check(_player.collect_item("medkit", 1),
			"medkit swap (f): stack pickup must succeed")
	_check(_amount("medkit") == 3 and _has("ammo_rifle"),
			"medkit swap (f): medkit must stack, nothing thrown out")
	_check(str(_player.inventory.get_selected().get("id", "")) == "pistol",
			"medkit swap (f): ordinary pickup keeps the selected slot")
	await process_frame
	_check(_ground_count() == ground_before,
			"medkit swap (f): nothing may be dropped for a stack pickup")

	# (g) Lesson + weaker armor under a stronger worn piece is "100%
	# useless" too: it goes before any consumable.
	_clear_ground()
	await process_frame
	_setup([["pistol", 1], ["combat_helmet", 1], ["miner_helmet", 1],
			["tar_bomb", 2], ["pulse_beacon", 1], ["noise_lure", 1],
			["sentry_tower", 1], ["bulletproof_vest", 1]])
	_player.equip_armor("combat_helmet")
	_player.select_inventory_slot(0)
	_check(_is_full(), "medkit swap (g): setup must fill all 9 slots")
	_set_hp(51.0)
	_set_lesson("pickup")
	_check(_player.collect_item("medkit", 1),
			"medkit swap (g): pickup must succeed")
	_check(_has("medkit") and not _has("miner_helmet")
			and _has("noise_lure")
			and _player.is_armor_equipped("combat_helmet"),
			"medkit swap (g): weaker duplicate armor must go first")

	_set_lesson("")
	_done(previous_mode, previous_level)


func _done(previous_mode: String, previous_level: int) -> void:
	get_tree().paused = false
	if is_instance_valid(_game):
		_game.queue_free()
	GameState.current_mode = previous_mode
	GameState.current_level = previous_level
	print("medkit_full_inventory_test failures: %d" % failures)
	quit(0 if failures == 0 else 1)
