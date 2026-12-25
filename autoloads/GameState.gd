extends Node

signal contracts_changed

const CONTRACT_PERIOD_SECONDS: int = 24 * 60 * 60
const CONTRACT_DEFINITIONS: Array[Dictionary] = [
	{"id": "play_matches", "title": "Play matches", "target": 5, "reward": 100},
	{"id": "win_matches", "title": "Win matches", "target": 3, "reward": 150},
]

## Daily challenge (roadmap layer 3, "a reason to return tomorrow"):
## one date-seeded mutator run per UTC day, same for every player that
## day, rotating through the pool so tomorrow always plays differently.
## Started only from the Contracts screen (classic Island, single
## player); normal and online matches never see the mutator. Reach
## the target wave to complete the day's contract and claim coins;
## the best wave today and ever is the personal record.
const DAILY_MUTATORS: Array[Dictionary] = [
	{"id": "swift_horde", "title": "Swift Horde",
		"desc": "Koryagi move 18% faster. Reach the target wave!",
		"target_wave": 6, "reward": 150},
	{"id": "rich_run", "title": "Rich Run",
		"desc": "Every coin you pick up counts double. Reach the target wave!",
		"target_wave": 7, "reward": 120},
	{"id": "dash_fury", "title": "Dash Fury",
		"desc": "Dash recharges almost twice as fast, and you run 10% faster. Reach the target wave!",
		"target_wave": 7, "reward": 120},
	{"id": "no_shop", "title": "No Shop",
		"desc": "The field shop is closed today. Survive on what you find!",
		"target_wave": 5, "reward": 180},
	{"id": "glass_hero", "title": "Glass Hero",
		"desc": "You hit 30% harder, but take 50% more damage. Reach the target wave!",
		"target_wave": 6, "reward": 170},
]

## Veteran-or-newcomer test (owner design 2026-12-23, final form):
## the first launch is the action scene -- hero already surrounded,
## no help at all. Win it and the game smoothly goes to the menu,
## and every later launch is the menu: a veteran needs no teaching.
## Lose (die) and the player is a newcomer: a safe tutorial with
## tasks one by one (move, an enemy appears -- shoot it, a bullet
## flies -- dash away, reload), then the menu. The stage persists
## across launches; quitting mid-stage retries it next launch.
const STAGE_RING: int = 0
const STAGE_TUTORIAL: int = 1
const STAGE_DONE: int = 2

var nickname: String = ""
var current_level: int = 0
var launch_count: int = 0
## Spotlight tutorial (joystick -> aim -> dash -> reload) shows once,
## after the first death, then never again.
var tutorial_done: bool = false
## Contextual lessons (owner design 2026-12-23): teaching arrives by
## situation, not all at once -- dash when a runner/spitter/boss is
## about to hit, reload on an empty magazine, chest, zone, low HP.
## Each tip shows once ever, in any mode including online.
var context_tips_done: Dictionary = {}
## Secret collection (roadmap layers 2+3): discoveries that persist
## between sessions, e.g. "chest_keeper" for waking the hidden boss.
## SECRET_IDS is the shelf order on the contracts screen; add new
## secrets here when they ship so the shelf count stays honest.
const SECRET_IDS: Array[String] = ["chest_keeper", "dark_hunter",
		"thunder_lord", "family_reunion", "rift_child", "matador",
	"wind_rider", "silenced_mender", "mole_whacker",
	"first_to_crate", "anti_air", "sudden_guest", "cut_the_line",
		"golden_catch", "doorstep", "caught_thief", "friendly_fire",
		"ice_statues", "acid_bath", "chain_reaction", "whirlpool",
		"wildfire"]
var secrets_found: Dictionary = {}
var onboarding_stage: int = STAGE_RING
## Adaptive horde memory (owner idea 2026-12-24): per-map habit data
## (favorite ground/bush, dash direction, fight range, gun) the
## zombies learn from. Stored locally only, faded between runs by
## AdaptiveHorde.from_dict; never sent anywhere.
var adaptive_habits: Dictionary = {}
var _launch_registered: bool = false
var _instant_action_pending: bool = false
var _tutorial_pending: bool = false
var _launch_stage: int = STAGE_RING
var _onboarding_advanced: bool = false
var current_mode: String = "battle_royale"
var session_id: int = 0
var coins: int = 0
var wins: int = 0
var matches_played: int = 0
# Best endless-classic run, shown on the defeat panel as the target.
var classic_best_wave: int = 0
var classic_best_kills: int = 0
var classic_best_seconds: int = 0
# Best solo Battle Royale run (kills first, then survival time),
# shown next to the classic record on the contracts screen.
var br_best_kills: int = 0
var br_best_seconds: int = 0
var contracts: Array[Dictionary] = []
# Daily challenge state. daily_active_mutator is runtime-only: set by
# start_daily_challenge(), cleared when the run is recorded or a
# normal match starts, never saved (quitting mid-run cannot leak the
# mutator into tomorrow or into online).
var daily_active_mutator: String = ""
var daily_best_wave_today: int = 0
var daily_best_wave_ever: int = 0
var daily_record_date: int = 0
# Streak of consecutive UTC days with a played daily challenge.
# daily_streak_last_date is the period_start of the last played day;
# the saved counter is only rewritten by the next run, display goes
# through daily_streak_current() so a dead streak never looks alive.
var daily_streak: int = 0
var daily_streak_last_date: int = 0
var daily_streak_best: int = 0
# Permanent upgrades bought with banked coins (the coin sink): each level
# costs base_cost * (level + 1), capped at max_level.
const UPGRADE_DEFINITIONS: Array[Dictionary] = [
	{"id": "vitality", "title": "Vitality", "base_cost": 50, "max_level": 5},
	{"id": "power", "title": "Power", "base_cost": 60, "max_level": 5},
	{"id": "speed", "title": "Speed", "base_cost": 40, "max_level": 5},
	{"id": "dash", "title": "Dash", "base_cost": 70, "max_level": 5},
	{"id": "magnet", "title": "Magnet", "base_cost": 45, "max_level": 5},
	{"id": "toughness", "title": "Toughness", "base_cost": 80, "max_level": 5},
]
var upgrades: Dictionary = {"vitality": 0, "power": 0, "speed": 0, "dash": 0, "magnet": 0, "toughness": 0}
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
		br_best_kills = maxi(0, int(config.get_value("progress", "br_best_kills", 0)))
		br_best_seconds = maxi(0, int(config.get_value("progress", "br_best_seconds", 0)))
		if config.has_section_key("progress", "launches"):
			launch_count = maxi(0, int(config.get_value("progress", "launches", 0)))
		tutorial_done = bool(config.get_value("progress", "tutorial_done", false))
		for tip_id: String in str(config.get_value(
				"progress", "context_tips", "")).split(",", false):
			context_tips_done[tip_id] = true
		for secret_id: String in str(config.get_value(
				"progress", "secrets_found", "")).split(",", false):
			secrets_found[secret_id] = true
		onboarding_stage = clampi(int(config.get_value(
				"progress", "onboarding_stage", STAGE_RING)),
				STAGE_RING, STAGE_DONE)
		var habits_json: String = str(config.get_value(
				"progress", "adaptive_habits", ""))
		if not habits_json.is_empty():
			var parsed: Variant = JSON.parse_string(habits_json)
			if parsed is Dictionary:
				adaptive_habits = parsed
		contracts_last_reset_date = maxi(0, int(config.get_value("contracts", "last_reset_date", 0)))
		daily_best_wave_today = maxi(0, int(config.get_value("daily", "best_wave_today", 0)))
		daily_best_wave_ever = maxi(0, int(config.get_value("daily", "best_wave_ever", 0)))
		daily_record_date = maxi(0, int(config.get_value("daily", "record_date", 0)))
		daily_streak = maxi(0, int(config.get_value("daily", "streak", 0)))
		daily_streak_last_date = maxi(0, int(config.get_value("daily", "streak_last_date", 0)))
		daily_streak_best = maxi(0, int(config.get_value("daily", "streak_best", 0)))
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

## Pure chain rule, unit-tested: where the next launch goes after
## this stage is won or lost.
static func next_onboarding_stage(stage: int, won: bool) -> int:
	match stage:
		STAGE_RING:
			return STAGE_DONE if won else STAGE_TUTORIAL
		STAGE_TUTORIAL:
			return STAGE_DONE
	return STAGE_DONE


## Pure launch plan for a stage: menu, or which mode/level boots
## straight into the game. Level 1 = Island, 2 = City.
static func launch_plan_for_stage(stage: int) -> Dictionary:
	match stage:
		STAGE_RING:
			return {"menu": false, "mode": "classic", "level": 1,
					"ring": true, "tutorial": false}
		STAGE_TUTORIAL:
			return {"menu": false, "mode": "classic", "level": 1,
					"ring": false, "tutorial": true}
	return {"menu": true, "mode": "", "level": 0,
			"ring": false, "tutorial": false}


func launch_plan() -> Dictionary:
	return launch_plan_for_stage(_launch_stage)


func launch_stage() -> int:
	return _launch_stage


## Called once by the Boot scene. Counts this launch, persists it and
## arms the one-shot staging for the Game scene. Returns true when
## Boot should skip the menu (every stage except DONE).
func register_launch() -> bool:
	if _launch_registered:
		return not bool(launch_plan().get("menu", true))
	_launch_registered = true
	launch_count += 1
	_launch_stage = onboarding_stage
	var plan: Dictionary = launch_plan()
	_instant_action_pending = bool(plan.get("ring", false))
	_tutorial_pending = bool(plan.get("tutorial", false))
	_save_progress()
	return not bool(plan.get("menu", true))


## The staged match ended: move the chain on for the next launch.
## Once per launch, and only for the stage this launch armed.
func advance_onboarding(won: bool) -> void:
	if _onboarding_advanced or _launch_stage >= STAGE_DONE:
		return
	_onboarding_advanced = true
	onboarding_stage = next_onboarding_stage(_launch_stage, won)
	_save_progress()


## One-shot: the Game scene consumes the staging exactly once, so
## leaving to the menu and starting a normal match never re-rings
## the hero. A match started from the menu is never staged.
func mark_tutorial_done() -> void:
	if tutorial_done:
		return
	tutorial_done = true
	_save_progress()


func adaptive_habits_for(map_key: String) -> Dictionary:
	var data: Variant = adaptive_habits.get(map_key, {})
	return data if data is Dictionary else {}


func save_adaptive_habits(map_key: String, data: Dictionary) -> void:
	adaptive_habits[map_key] = data
	_save_progress()


func context_tip_done(tip_id: String) -> bool:
	return bool(context_tips_done.get(tip_id, false))


func mark_context_tip_done(tip_id: String) -> void:
	if context_tip_done(tip_id):
		return
	context_tips_done[tip_id] = true
	_save_progress()


func secret_found(secret_id: String) -> bool:
	return bool(secrets_found.get(secret_id, false))


## How many shelf secrets are found (unknown legacy ids do not count).
func secrets_found_count() -> int:
	var count: int = 0
	for secret_id: String in SECRET_IDS:
		if secret_found(secret_id):
			count += 1
	return count


## Records a discovery once; returns true only the first time, so
## the game can celebrate a NEW secret instead of repeating itself.
func mark_secret_found(secret_id: String) -> bool:
	if secret_found(secret_id):
		return false
	secrets_found[secret_id] = true
	_save_progress()
	return true


## Peek without consuming: staged onboarding (ring/tutorial) keeps its
## fixed clearing spawn; only a normal Classic run spawns at random.
func has_pending_onboarding() -> bool:
	return _instant_action_pending or _tutorial_pending


func consume_instant_action() -> bool:
	var pending: bool = _instant_action_pending
	_instant_action_pending = false
	return pending


func consume_tutorial() -> bool:
	var pending: bool = _tutorial_pending
	_tutorial_pending = false
	return pending


## Death in the ring sends the player straight into the safe
## tutorial in the same session (no relaunch needed).
func arm_tutorial_launch() -> void:
	_launch_stage = STAGE_TUTORIAL
	_onboarding_advanced = false
	_tutorial_pending = true
	onboarding_stage = STAGE_TUTORIAL
	_save_progress()


## Tutorial finished (owner 2026-12-24): do not throw the newcomer
## into the menu -- let them play Classic right away, same session.
## Onboarding is DONE, so the classic run that follows is a normal
## unstaged match and later launches boot to the menu as usual.
func arm_classic_after_tutorial() -> void:
	_launch_stage = STAGE_DONE
	_onboarding_advanced = true
	_instant_action_pending = false
	_tutorial_pending = false
	onboarding_stage = STAGE_DONE
	current_mode = "classic"
	current_level = 1
	_save_progress()


func _initialize_contracts() -> void:
	contracts.clear()
	for definition: Dictionary in CONTRACT_DEFINITIONS:
		var contract: Dictionary = definition.duplicate(true)
		contract["progress"] = 0
		contract["claimed"] = false
		contracts.append(contract)
	# The daily challenge is a contract too, so progress/claim/reward
	# ride the same saved flow; only its target and reward come from
	# today's mutator instead of a fixed definition.
	var mutator: Dictionary = daily_mutator_today()
	contracts.append({
		"id": "daily_challenge", "title": "Daily challenge",
		"target": int(mutator["target_wave"]),
		"reward": int(mutator["reward"]),
		"progress": 0, "claimed": false,
	})


## Pure date seed: the mutator for a UTC day index (unix / 86400).
## Rotates the whole pool, so consecutive days never repeat and every
## player gets the same challenge on the same day.
static func daily_mutator_for_day(day_index: int) -> Dictionary:
	return DAILY_MUTATORS[posmod(day_index, DAILY_MUTATORS.size())].duplicate(true)


static func daily_mutator_for_unix(unix_time: int) -> Dictionary:
	return daily_mutator_for_day(int(unix_time / CONTRACT_PERIOD_SECONDS))


func daily_mutator_today() -> Dictionary:
	return daily_mutator_for_unix(int(Time.get_unix_time_from_system()))


## Arm today's challenge run. The caller switches to single player
## and opens the Game scene; mode/level are pinned here so the run
## is always classic Island whatever was played before.
func start_daily_challenge() -> Dictionary:
	var mutator: Dictionary = daily_mutator_today()
	daily_active_mutator = str(mutator["id"])
	current_mode = "classic"
	current_level = 1
	return mutator


func clear_daily_challenge() -> void:
	daily_active_mutator = ""


static func daily_mutator_by_id(mutator_id: String) -> Dictionary:
	for mutator: Dictionary in DAILY_MUTATORS:
		if str(mutator["id"]) == mutator_id:
			return mutator.duplicate(true)
	return {}


func is_daily_mutator(mutator_id: String) -> bool:
	return not daily_active_mutator.is_empty() \
			and daily_active_mutator == mutator_id


## Pure streak step: playing again the same UTC day keeps the
## streak, playing the day after grows it, any gap restarts at 1.
static func daily_streak_after(last_date: int, streak: int,
		period_start: int, period_seconds: int) -> int:
	if last_date == period_start:
		return maxi(streak, 1)
	if last_date == period_start - period_seconds:
		return streak + 1
	return 1


## The streak as the player should see it today: a series whose
## last played day is older than yesterday is already dead, even
## though the saved counter is only rewritten by the next run.
func daily_streak_current() -> int:
	var now: int = int(Time.get_unix_time_from_system())
	var period_start: int = now - now % CONTRACT_PERIOD_SECONDS
	if daily_streak_last_date < period_start - CONTRACT_PERIOD_SECONDS:
		return 0
	return daily_streak


## The daily run ended at this wave: update today's and all-time
## best, advance the daily contract to the best wave reached, and
## step the day streak (counted for showing up, not for the wave:
## the streak is about coming back tomorrow).
## Returns true on a new all-time record. No-op without an armed
## challenge, so normal matches can call it unconditionally.
func record_daily_run(wave: int) -> bool:
	if daily_active_mutator.is_empty() or wave <= 0:
		return false
	refresh_contracts()
	var new_record: bool = wave > daily_best_wave_ever
	daily_best_wave_today = maxi(daily_best_wave_today, wave)
	daily_best_wave_ever = maxi(daily_best_wave_ever, wave)
	var now: int = int(Time.get_unix_time_from_system())
	var period_start: int = now - now % CONTRACT_PERIOD_SECONDS
	daily_streak = daily_streak_after(daily_streak_last_date,
			daily_streak, period_start, CONTRACT_PERIOD_SECONDS)
	daily_streak_last_date = period_start
	daily_streak_best = maxi(daily_streak_best, daily_streak)
	for contract: Dictionary in contracts:
		if contract["id"] == "daily_challenge":
			contract["progress"] = clampi(
					maxi(int(contract["progress"]), wave),
					0, int(contract["target"]))
	_save_progress()
	contracts_changed.emit()
	return new_record

# Call before reading or changing contracts, including after returning from a match.
# UTC calendar days keep the reset independent of the device's time zone.
func refresh_contracts() -> bool:
	var now: int = int(Time.get_unix_time_from_system())
	var period_start: int = now - now % CONTRACT_PERIOD_SECONDS
	if contracts_last_reset_date > 0 and period_start < contracts_last_reset_date + CONTRACT_PERIOD_SECONDS:
		# Same contract day; still roll the daily record if it is
		# stamped with an older day (e.g. first launch after update).
		if daily_record_date < period_start:
			daily_best_wave_today = 0
			daily_record_date = period_start
			_save_progress()
		return false
	_initialize_contracts()
	contracts_last_reset_date = period_start
	daily_best_wave_today = 0
	daily_record_date = period_start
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
	for definition: Dictionary in UPGRADE_DEFINITIONS:
		if definition["id"] == upgrade_id:
			return clampi(int(upgrades.get(upgrade_id, 0)), 0,
					int(definition["max_level"]))
	return 0


func get_upgrade_levels() -> Dictionary:
	var levels: Dictionary = {}
	for definition: Dictionary in UPGRADE_DEFINITIONS:
		var upgrade_id: String = definition["id"]
		levels[upgrade_id] = get_upgrade_level(upgrade_id)
	return levels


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


## Save a solo Battle Royale run if it beats the stored best
## (kills first, then survival time). Returns true on a new record.
func record_br_run(kills: int, seconds: int) -> bool:
	if kills < br_best_kills or (kills == br_best_kills and seconds <= br_best_seconds):
		return false
	br_best_kills = kills
	br_best_seconds = seconds
	_save_progress()
	return true


## Any local record worth showing on the contracts screen yet?
func has_any_record() -> bool:
	return classic_best_wave > 0 or br_best_kills > 0 \
			or br_best_seconds > 0 or daily_best_wave_ever > 0 \
			or matches_played > 0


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
	config.set_value("progress", "br_best_kills", br_best_kills)
	config.set_value("progress", "br_best_seconds", br_best_seconds)
	config.set_value("progress", "launches", launch_count)
	config.set_value("progress", "tutorial_done", tutorial_done)
	config.set_value("progress", "context_tips",
			",".join(PackedStringArray(context_tips_done.keys())))
	config.set_value("progress", "secrets_found",
			",".join(PackedStringArray(secrets_found.keys())))
	config.set_value("progress", "onboarding_stage", onboarding_stage)
	config.set_value("progress", "adaptive_habits",
			JSON.stringify(adaptive_habits))
	config.set_value("contracts", "last_reset_date", contracts_last_reset_date)
	config.set_value("daily", "best_wave_today", daily_best_wave_today)
	config.set_value("daily", "best_wave_ever", daily_best_wave_ever)
	config.set_value("daily", "record_date", daily_record_date)
	config.set_value("daily", "streak", daily_streak)
	config.set_value("daily", "streak_last_date", daily_streak_last_date)
	config.set_value("daily", "streak_best", daily_streak_best)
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
