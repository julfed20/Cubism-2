extends Area2D
class_name GameChest

@export var pickup_scene: PackedScene = preload("res://scenes/objects/Pickup.tscn")
@export var chest_id: String = ""

var opened: bool = false
## Medkit lesson (owner 2026-12-24): when set, this chest is
## guaranteed to contain the item (100%), on top of normal loot.
var forced_loot_id: String = ""
var _open_requested: bool = false
var _request_generation: int = 0
# A client request can be silently dropped by the host (its copy of
# the hero was still >100 px away when the action arrived, lag, a
# lost packet). Without a retry the chest stayed _open_requested
# forever and could never be opened again, so an unanswered request
# expires and re-asks while the hero is still standing on the chest.
var open_request_timeout: float = 2.5

const LOOT_TABLE: Array[Dictionary] = [
	{"id": "pistol", "weight": 20},
	{"id": "smg", "weight": 15},
	{"id": "shotgun", "weight": 10},
	{"id": "rifle", "weight": 5},
	{"id": "medkit", "weight": 25},
	{"id": "tar_bomb", "weight": 12},
	{"id": "pulse_beacon", "weight": 12},
	# A tactical item: it can turn a fight, so keep its chest appearance rare.
	{"id": "noise_lure", "weight": 3},
	{"id": "sentry_tower", "weight": 2},
	{"id": "ammo_pistol", "weight": 20},
	{"id": "ammo_smg", "weight": 15},
	{"id": "ammo_shotgun", "weight": 10},
	{"id": "ammo_rifle", "weight": 10},
]

const WEAPON_IDS: Array[String] = ["pistol", "smg", "shotgun", "rifle"]
# Armor is the exciting find, so it rides on top of the normal loot:
# 45% of chests also drop one piece (head or chest, better tiers
# rarer). It is worn on the skin and equipped from the inventory.
const ARMOR_CHANCE: float = 0.45
const ARMOR_LOOT_TABLE: Array[Dictionary] = [
	{"id": "miner_helmet", "weight": 30},
	{"id": "bulletproof_vest", "weight": 30},
	{"id": "combat_helmet", "weight": 22},
	{"id": "steel_chestplate", "weight": 18},
]
const CONSUMABLE_LOOT_TABLE: Array[Dictionary] = [
	{"id": "medkit", "weight": 25},
	{"id": "tar_bomb", "weight": 12},
	{"id": "pulse_beacon", "weight": 12},
	{"id": "noise_lure", "weight": 3},
	{"id": "sentry_tower", "weight": 3},
	{"id": "ammo_pistol", "weight": 20},
	{"id": "ammo_smg", "weight": 15},
	{"id": "ammo_shotgun", "weight": 10},
	{"id": "ammo_rifle", "weight": 10},
]


func _ready() -> void:
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if opened or _open_requested or not body is GamePlayer:
		return
	if NetworkManager.is_single or NetworkManager.is_host:
		_open()
	elif NetworkManager.is_client:
		_open_requested = true
		_request_generation += 1
		NetworkManager.request_open_chest(chest_id)
		_watch_open_request(_request_generation)


func _watch_open_request(generation: int) -> void:
	await get_tree().create_timer(open_request_timeout).timeout
	if opened or generation != _request_generation or not is_inside_tree():
		return
	_open_requested = false
	for body in get_overlapping_bodies():
		if body is GamePlayer:
			_on_body_entered(body)
			break


func _open() -> void:
	if opened:
		return
	opened = true
	if NetworkManager.is_host or NetworkManager.is_single:
		var game: Node = get_tree().current_scene
		if game != null and game.has_method("notify_chest_opened"):
			game.notify_chest_opened(chest_id)
	_spawn_loot()
	play_open_animation()


func _spawn_loot() -> void:
	var game := get_tree().current_scene
	if game == null or not game.has_method("spawn_pickup"):
		return
	var count := randi_range(2, 4)
	var loot: Array[String] = []
	# Every chest contains at least one weapon and one consumable.
	loot.append(WEAPON_IDS[randi_range(0, WEAPON_IDS.size() - 1)])
	var consumable_count := randi_range(1, mini(2, count - 1))
	for _index in consumable_count:
		loot.append(_pick_random_consumable())
	while loot.size() < count:
		loot.append(_pick_random_loot())
	if randf() < ARMOR_CHANCE:
		loot.append(pick_armor_id(randi() % 100))
	if not forced_loot_id.is_empty() and forced_loot_id not in loot:
		loot.append(forced_loot_id)
	loot.shuffle()
	for index in loot.size():
		var item_id := loot[index]
		var amount: int = loot_amount(item_id, randi_range(1, 3))
		var angle := TAU * float(index) / float(loot.size()) + randf_range(-0.25, 0.25)
		var offset := Vector2.from_angle(angle) * randf_range(28.0, 58.0)
		game.spawn_pickup(item_id, amount, global_position + offset)


## How many of an item one chest drop grants. Ammo comes as a real
## bundle (a magazine's worth, ItemDB "bundle") — the old 1-3 loose
## rounds could not reload anything and made chest weapons dead loot.
## Other stackables keep the small 1-3 roll. Pure, unit-tested.
static func loot_amount(item_id: String, stack_roll: int) -> int:
	var item_data: Dictionary = ItemDB.get_item(item_id)
	if item_data.is_empty():
		return 1
	if str(item_data.get("type", "")) == "ammo":
		return maxi(1, int(item_data.get("bundle", 1)))
	if not bool(item_data.get("stackable", false)):
		return 1
	var stack_limit: int = maxi(1, int(item_data.get("max_stack", 1)))
	return clampi(stack_roll, 1, mini(3, stack_limit))


## Weighted armor pick from a 0-99 roll. Pure, unit-tested.
static func pick_armor_id(roll: int) -> String:
	var total := 0
	for item: Dictionary in ARMOR_LOOT_TABLE:
		total += int(item.get("weight", 0))
	var clamped_roll: int = clampi(roll, 0, maxi(0, total - 1))
	var acc := 0
	for item: Dictionary in ARMOR_LOOT_TABLE:
		acc += int(item.get("weight", 0))
		if clamped_roll < acc:
			return str(item.get("id", "miner_helmet"))
	return "miner_helmet"


func _pick_random_loot() -> String:
	return _pick_weighted_item(LOOT_TABLE)


func _pick_random_consumable() -> String:
	return _pick_weighted_item(CONSUMABLE_LOOT_TABLE)


func _pick_weighted_item(table: Array[Dictionary]) -> String:
	var total := 0
	for item: Dictionary in table:
		total += int(item.get("weight", 0))
	if total <= 0:
		return str(table[0].get("id", "medkit"))
	var roll := randi() % total
	var acc := 0
	for item: Dictionary in table:
		acc += int(item.get("weight", 0))
		if roll < acc:
			return str(item.get("id", table[0].get("id", "medkit")))
	return str(table[0].get("id", "medkit"))


func play_open_animation() -> void:
	play_open()
	await $AnimatedSprite2D.animation_finished
	if is_instance_valid(self):
		queue_free()


func play_open() -> void:
	UISoundManager.play_ui_sound("chest_open.wav")
	$AnimatedSprite2D.play("opening")

func server_opened() -> void:
	if not opened:
		opened = true
		_open_requested = false
		play_open_animation()
