extends Node

signal contracts_changed

const CONTRACT_PERIOD_SECONDS: int = 24 * 60 * 60
const CONTRACT_DEFINITIONS: Array[Dictionary] = [
	{"id": "play_matches", "title": "Play matches", "target": 5, "reward": 100},
	{"id": "win_matches", "title": "Win matches", "target": 3, "reward": 150},
]

## Hook chain (owner request 2026-12-23): title -> description ->
## screenshots -> the game itself must hook in its first seconds.
## EVERY launch skips the menu and drops the hero into a zombie ring
## already closing in. The earlier "first 5 launches, then menu" rule
## hid the hook from returning players (and from the owner testing
## with a veteran save), so the menu is no longer the front door at
## all: it is one tap away inside the opening scene (MENU button,
## then pause -> exit), never a wait before the action.

var nickname: String = ""
var current_level: int = 0
var launch_count: int = 0
## Spotlight tutorial (joystick -> aim -> dash -> reload) shows once,
## inside the opening action scene, then never again.
var tutorial_done: bool = false
var _launch_registered: bool = false
var _instant_action_pending: bool = false
var current_mode: String = "battle_royale"
var session_id: int = 0
var coins: int = 0
var wins: int = 0
var matches_played: int = 0
# Best endless-classic run, shown on the defeat panel as the target.
var classic_best_wave: int = 0
var classic_best_kills: int = 0
var classic_best_seconds: int = 0
var contracts: Array[Dictionary] = []
# Permanent upgrades bought with banked coins (the coin sink): each level
# costs base_cost * (level + 1), capped at max_level.
const UPGRADE_DEFINITIONS: Array[Dictionary] = [
	{"id": "vitality", "title": "Vitality", "base_cost": 50, "max_level": 5},
	{"id": "power", "title": "Power", "base_cost": 60, "max_level": 5},
	{"id": "speed", "title": "Speed", "base_cost": 40, "max_level": 5},
]
var upgrades: Dictionary = {"vitality": 0, "power": 0, "speed": 0}
# Unix timestamp of the last reset's UTC midnight; zero means no saved period.
var contracts_last_reset_date: int = 0

const SETTINGS_PATH := "user://settings.cfg"

func _ready() -> void:
	load_settings()

func load_settings() -> void:
	var config := ConfigFile.new()
	_initialize_contracts()
	contracts_last_reset_date = 0
	if config.load(SETTINGS_PATH) == OK:
		nickname = str(config.get_value("player", "nickname", "")).strip_edges()
		coins = int(config.get_value("progress", "coins", coins))
		wins = int(config.get_value("progress", "wins", wins))
		matches_played = int(config.get_value("progress", "matches", matches_played))
		classic_best_wave = maxi(0, int(config.get_value("progress", "classic_best_wave", 0)))
		classic_best_kills = maxi(0, int(config.get_value("progress", "classic_best_kills", 0)))
		classic_best_seconds = maxi(0, int(config.get_value("progress", "classic_best_seconds", 0)))
		if config.has_section_key("progress", "launches"):
			launch_count = maxi(0, int(config.get_value("progress", "launches", 0)))
		tutorial_done = bool(config.get_value("progress", "tutorial_done", false))
		contracts_last_reset_date = maxi(0, int(config.get_value("contracts", "last_reset_date", 0)))
		for definition: Dictionary in UPGRADE_DEFINITIONS:
			var upgrade_id: String = definition["id"]
			upgrades[upgrade_id] = clampi(
				int(config.get_value("upgrades", upgrade_id, 0)), 0, int(definition["max_level"])
			)
		for contract: Dictionary in contracts:
			var id: String = contract["id"]
			contract["progress"] = clampi(
				int(config.get_value("contracts", id + "_progress", 0)), 0, contract["target"]
			)
			contract["claimed"] = (
				bool(config.get_value("contracts", id + "_claimed", false))
				and contract["progress"] >= contract["target"]
			)
	if nickname.is_empty():
		nickname = "Player"
	refresh_contracts()

## Pure rule, unit-tested: every real launch opens straight into
## the action scene, first visit and fiftieth alike.
static func should_instant_start(launches: int) -> bool:
	return launches >= 1


## Called once by the Boot scene. Counts this launch, persists it and
## arms the one-shot instant-action staging for the Game scene.
## Returns true when Boot should skip the menu.
func register_launch() -> bool:
	if _launch_registered:
		return _instant_action_pending
	_launch_registered = true
	launch_count += 1
	_instant_action_pending = should_instant_start(launch_count)
	_save_progress()
	return _instant_action_pending


## One-shot: the Game scene consumes the staging exactly once, so
## leaving to the menu and starting a normal match never re-rings
## the hero. A match started from the menu is never staged.
func mark_tutorial_done() -> void:
	if tutorial_done:
		return
	tutorial_done = true
	_save_progress()


func consume_instant_action() -> bool:
	var pending: bool = _instant_action_pending
	_instant_action_pending = false
	return pending


func _initialize_contracts() -> void:
	contracts.clear()
	for definition: Dictionary in CONTRACT_DEFINITIONS:
		var contract: Dictionary = definition.duplicate(true)
		contract["progress"] = 0
		contract["claimed"] = false
		contracts.append(contract)

# Call before reading or changing contracts, including after returning from a match.
# UTC calendar days keep the reset independent of the device's time zone.
func refresh_contracts() -> bool:
	var now: int = int(Time.get_unix_time_from_system())
	var period_start: int = now - now % CONTRACT_PERIOD_SECONDS
	if contracts_last_reset_date > 0 and period_start < contracts_last_reset_date + CONTRACT_PERIOD_SECONDS:
		return false
	_initialize_contracts()
	contracts_last_reset_date = period_start
	_save_progress()
	contracts_changed.emit()
	return true

# Return a copy so a future screen cannot accidentally mutate saved progress.
func get_contracts() -> Array[Dictionary]:
	refresh_contracts()
	return contracts.duplicate(true)

# IDs: play_matches, win_matches.
func add_contract_progress(contract_id: String, amount: int = 1) -> bool:
	refresh_contracts()
	if not _advance_contract_progress(contract_id, amount):
		return false
	_save_progress()
	contracts_changed.emit()
	return true

# Update in memory so match results and all contract events can be saved together.
func _advance_contract_progress(contract_id: String, amount: int) -> bool:
	if amount <= 0:
		return false
	for contract: Dictionary in contracts:
		if contract["id"] != contract_id:
			continue
		var progress: int = contract["progress"]
		var target: int = contract["target"]
		if contract["claimed"] or progress >= target:
			return false
		contract["progress"] = progress + mini(amount, target - progress)
		return true
	return false

func claim_contract_reward(contract_id: String) -> bool:
	refresh_contracts()
	for contract: Dictionary in contracts:
		if contract["id"] != contract_id:
			continue
		if contract["claimed"] or contract["progress"] < contract["target"]:
			return false
		var reward: int = contract["reward"]
		contract["claimed"] = true
		coins += reward
		# Save the coins and claim together; a failed save must not grant a reward.
		if _save_progress() != OK:
			coins -= reward
			contract["claimed"] = false
			return false
		contracts_changed.emit()
		return true
	return false

func set_nickname(value: String) -> void:
	nickname = value.strip_edges()
	if nickname.is_empty():
		nickname = "Player"
	_save_progress()

## Bank coins earned inside a match into the persistent balance.
## Returns false (and rolls back) when the save fails, like contract claims.
func add_coins(amount: int) -> bool:
	if amount <= 0:
		return true
	coins += amount
	if _save_progress() != OK:
		coins -= amount
		return false
	contracts_changed.emit()
	return true


func get_upgrade_level(upgrade_id: String) -> int:
	return clampi(int(upgrades.get(upgrade_id, 0)), 0, 5)


func get_upgrade_levels() -> Dictionary:
	return {
		"vitality": get_upgrade_level("vitality"),
		"power": get_upgrade_level("power"),
		"speed": get_upgrade_level("speed"),
	}


## Cost of the next level, or -1 when maxed / unknown.
func upgrade_cost(upgrade_id: String) -> int:
	for definition: Dictionary in UPGRADE_DEFINITIONS:
		if definition["id"] != upgrade_id:
			continue
		var level: int = get_upgrade_level(upgrade_id)
		if level >= int(definition["max_level"]):
			return -1
		return int(definition["base_cost"]) * (level + 1)
	return -1


## Spend banked coins on the next upgrade level. Rolls back on save
## failure, like contract claims, so coins never vanish without a level.
func buy_upgrade(upgrade_id: String) -> bool:
	var cost: int = upgrade_cost(upgrade_id)
	if cost < 0 or coins < cost:
		return false
	coins -= cost
	upgrades[upgrade_id] = get_upgrade_level(upgrade_id) + 1
	if _save_progress() != OK:
		coins += cost
		upgrades[upgrade_id] = get_upgrade_level(upgrade_id) - 1
		return false
	contracts_changed.emit()
	return true


func record_match(won: bool) -> void:
	refresh_contracts()
	matches_played += 1
	if won:
		wins += 1
		coins += 25
	else:
		coins += 5
	var changed: bool = _advance_contract_progress("play_matches", 1)
	if won:
		if _advance_contract_progress("win_matches", 1):
			changed = true
	_save_progress()
	if changed:
		contracts_changed.emit()

## Save an endless-classic run if it beats the stored best (wave
## first, then kills). Returns true on a new record.
func record_classic_run(wave: int, kills: int, seconds: int) -> bool:
	if wave < classic_best_wave or (wave == classic_best_wave and kills <= classic_best_kills):
		return false
	classic_best_wave = wave
	classic_best_kills = kills
	classic_best_seconds = seconds
	_save_progress()
	return true


func _save_progress() -> Error:
	var config := ConfigFile.new()
	# Audio settings share this file; retain all existing sections.
	config.load(SETTINGS_PATH)
	if config.has_section_key("player", "brawler"):
		config.erase_section_key("player", "brawler")
	if config.has_section_key("progress", "trophies"):
		config.erase_section_key("progress", "trophies")
	config.set_value("player", "nickname", nickname)
	config.set_value("progress", "coins", coins)
	config.set_value("progress", "wins", wins)
	config.set_value("progress", "matches", matches_played)
	config.set_value("progress", "classic_best_wave", classic_best_wave)
	config.set_value("progress", "classic_best_kills", classic_best_kills)
	config.set_value("progress", "classic_best_seconds", classic_best_seconds)
	config.set_value("progress", "launches", launch_count)
	config.set_value("progress", "tutorial_done", tutorial_done)
	config.set_value("contracts", "last_reset_date", contracts_last_reset_date)
	for definition: Dictionary in UPGRADE_DEFINITIONS:
		var upgrade_id: String = definition["id"]
		config.set_value("upgrades", upgrade_id, get_upgrade_level(upgrade_id))
	for contract: Dictionary in contracts:
		var id: String = contract["id"]
		config.set_value("contracts", id + "_progress", contract["progress"])
		config.set_value("contracts", id + "_claimed", contract["claimed"])
	var error: Error = config.save(SETTINGS_PATH)
	if error != OK:
		push_warning("Cannot save settings.cfg: %d" % error)
	return error
