extends RefCounted
class_name AdaptiveHorde

## Adaptive horde (owner idea 2026-12-24): "a recipe that learns
## from your decisions" -- the zombies study the hero and use it to
## beat him. The game remembers habits (favorite ground on a heat
## map, the bush he always runs through, the direction he dashes,
## the range he fights at, the gun in his hand) and a growing share
## of each wave acts on it: ambush at the favorite place, wait hidden
## in the favorite bush, cut the route back, lead shots toward the
## habitual dash.
##
## Fairness is the design, not an afterthought: adaptation never
## adds speed or damage, every attack keeps its telegraph, only a
## minority of the wave is adaptive (share grows with waves, capped
## below half), and every memory decays -- change your habits and
## the horde is studying a hero who no longer exists. Pure logic,
## no scene access, so the learning itself is unit-tested.

const CELL_SIZE: float = 256.0
## Samples (one per 0.5 s of play) before a favorite zone is trusted.
const MIN_POSITION_SAMPLES: int = 24
## The top cell must hold at least this share of the heat, else the
## hero roams too evenly to ambush.
const MIN_ZONE_SHARE: float = 0.16
## Per-sample decay: after ~2 minutes of new habits an old favorite
## keeps about a third of its weight. Forgetting is the counterplay.
const DECAY_PER_SAMPLE: float = 0.994
## Between runs the memory fades harder, so yesterday's route is a
## hint, not a sentence.
const BETWEEN_RUNS_DECAY: float = 0.55
## Bush visits before the horde posts an ambush in it.
const MIN_BUSH_VISITS: float = 3.0
## Cap on the adaptive share: most of the wave stays honest dumb
## zombies the hero can read at a glance.
const MAX_ADAPTIVE_SHARE: float = 0.45
## Lead applied to telegraphed shots toward the habitual dash, px.
## Capped well inside the acid puddle / leap lane so a late dash
## the other way still dodges.
const MAX_DASH_LEAD: float = 84.0

var _heat: Dictionary = {} # Vector2i cell -> float weight
var _heat_total: float = 0.0
var _position_samples: int = 0
var _bush_heat: Dictionary = {} # Vector2 (rounded) -> float visits
var _bush_total: float = 0.0
var _dash_vector: Vector2 = Vector2.ZERO # decaying sum of dash dirs
var _dash_samples: int = 0
var _combat_distance: float = 0.0 # EMA of nearest-zombie distance
var _combat_samples: int = 0
var _weapon_counts: Dictionary = {} # weapon id -> decaying count
var _habitual_velocity: Vector2 = Vector2.ZERO # EMA of hero velocity
var _velocity_samples: int = 0
## Strafe rhythm (owner example): hero paces left-right, up-down or
## diagonally in the same pattern, so the boss knows where he will
## run next. Tracked per axis (2D): sign flips with an EMA period
## between flips on x and on y independently.
var _strafe_time: float = 0.0
var _strafe: Array[Dictionary] = [
	{"sign": 0.0, "last_flip": -1.0, "period": 0.0, "flips": 0,
			"speed": 0.0},
	{"sign": 0.0, "last_flip": -1.0, "period": 0.0, "flips": 0,
			"speed": 0.0},
]


static func cell_of(at: Vector2) -> Vector2i:
	return Vector2i(floori(at.x / CELL_SIZE), floori(at.y / CELL_SIZE))


static func cell_center(cell: Vector2i) -> Vector2:
	return Vector2((float(cell.x) + 0.5) * CELL_SIZE,
			(float(cell.y) + 0.5) * CELL_SIZE)


## Share of a wave that acts on the learned habits. Zero while the
## hero is still learning the game (waves 1-2), then grows and caps
## below half -- noticeable, never the whole wave.
static func adaptive_share(wave: int) -> float:
	if wave < 3:
		return 0.0
	return minf(0.15 + 0.05 * float(wave - 3), MAX_ADAPTIVE_SHARE)


## Deterministic spawn flags for a wave: an accumulator turns the
## share into evenly spread adaptive zombies (no clumping, no RNG
## streaks where a whole wave suddenly knows everything).
static func adaptive_spawn_flags(wave: int, count: int) -> Array[bool]:
	var flags: Array[bool] = []
	var share: float = adaptive_share(wave)
	var credit: float = 0.0
	for i: int in maxi(count, 0):
		credit += share
		if credit >= 1.0:
			credit -= 1.0
			flags.append(true)
		else:
			flags.append(false)
	return flags


func observe_position(at: Vector2) -> void:
	_decay_heat()
	var cell: Vector2i = cell_of(at)
	_heat[cell] = float(_heat.get(cell, 0.0)) + 1.0
	_heat_total += 1.0
	_position_samples += 1


func observe_bush(at: Vector2) -> void:
	for key: Vector2 in _bush_heat.keys():
		_bush_heat[key] = float(_bush_heat[key]) * 0.92
	_bush_total *= 0.92
	var key := Vector2(roundf(at.x / 64.0) * 64.0,
			roundf(at.y / 64.0) * 64.0)
	_bush_heat[key] = float(_bush_heat.get(key, 0.0)) + 1.0
	_bush_total += 1.0


func observe_dash(direction: Vector2) -> void:
	if direction.length_squared() < 0.01:
		return
	_dash_vector = _dash_vector * 0.82 + direction.normalized()
	_dash_samples += 1


func observe_combat_distance(distance: float) -> void:
	if distance <= 0.0 or distance > 1400.0:
		return
	if _combat_samples == 0:
		_combat_distance = distance
	else:
		_combat_distance = lerpf(_combat_distance, distance, 0.08)
	_combat_samples += 1


func observe_velocity(velocity: Vector2) -> void:
	if velocity.length() < 20.0:
		return
	if _velocity_samples == 0:
		_habitual_velocity = velocity
	else:
		_habitual_velocity = _habitual_velocity.lerp(velocity, 0.05)
	_velocity_samples += 1


func habitual_velocity() -> Vector2:
	return _habitual_velocity if _velocity_samples >= 12 else Vector2.ZERO


## Sniper prediction (owner example): where the hero will be after
## `seconds`, from his current velocity blended with his habitual
## velocity, plus the habitual dash lead. Pure math, unit-tested.
## The shot's telegraph still shows the lane, so changing direction
## after the windup starts dodges it -- prediction, not aimbot.
static func predict_position(position: Vector2, velocity: Vector2,
		habitual: Vector2, dash_lead_offset: Vector2,
		seconds: float) -> Vector2:
	var blended: Vector2 = velocity * 0.72 + habitual * 0.28
	return position + blended * seconds + dash_lead_offset


## Feed every frame (or tick) with the hero velocity. A flip is a
## sign change on an axis at real speed; x and y learn separately,
## so diagonal pacing is a pattern on both axes at once.
func observe_strafe(velocity: Vector2, delta: float) -> void:
	_strafe_time += delta
	for axis: int in 2:
		var component: float = velocity.x if axis == 0 else velocity.y
		if absf(component) < 80.0:
			continue
		var state: Dictionary = _strafe[axis]
		var sign_now: float = signf(component)
		var speed: float = float(state["speed"])
		state["speed"] = lerpf(speed, absf(component), 0.08) \
				if speed > 0.0 else absf(component)
		if float(state["sign"]) == 0.0:
			state["sign"] = sign_now
			state["last_flip"] = _strafe_time
			continue
		if sign_now != float(state["sign"]):
			var interval: float = _strafe_time - float(state["last_flip"])
			if interval >= 0.25 and interval <= 2.5:
				var period: float = float(state["period"])
				state["period"] = interval if period <= 0.0 \
						else lerpf(period, interval, 0.35)
				state["flips"] = int(state["flips"]) + 1
			else:
				# A long pause or a jitter flip breaks the rhythm.
				state["flips"] = maxi(0, int(state["flips"]) - 1)
			state["sign"] = sign_now
			state["last_flip"] = _strafe_time


func _axis_pattern(axis: int) -> Dictionary:
	var state: Dictionary = _strafe[axis]
	var period: float = float(state["period"])
	if int(state["flips"]) < 4 or period < 0.25 or period > 2.5 \
			or float(state["speed"]) <= 80.0 \
			or _strafe_time - float(state["last_flip"]) >= period * 1.6:
		return {}
	return {"sign": float(state["sign"]),
			"speed": float(state["speed"]), "period": period,
			"to_flip": maxf(period
					- (_strafe_time - float(state["last_flip"])), 0.02)}


func has_strafe_pattern() -> bool:
	return not _axis_pattern(0).is_empty() \
			or not _axis_pattern(1).is_empty()


## Pattern snapshot for arming a zombie (boss/spitter): per-axis
## sign/speed/period/time-to-flip, {} per axis without a rhythm.
func strafe_pattern() -> Dictionary:
	if not has_strafe_pattern():
		return {}
	return {"x": _axis_pattern(0), "y": _axis_pattern(1)}


## Displacement along the strafe axis over `seconds`, integrating
## the sign flips at the learned period. Pure math, unit-tested:
## pacing right, flip in 0.3 s, period 0.8 s, speed 200 ->
## 0.3 s right, then left for the rest of the window.
static func pattern_displacement(axis: int, sign_now: float,
		speed: float, period: float, to_flip: float,
		seconds: float) -> Vector2:
	if period <= 0.0 or speed <= 0.0 or seconds <= 0.0:
		return Vector2.ZERO
	var remaining: float = seconds
	var until_flip: float = maxf(to_flip, 0.0)
	var sign_current: float = sign_now
	var travelled: float = 0.0
	while remaining > 0.0001:
		var step: float = minf(remaining, until_flip) \
				if until_flip > 0.0001 else minf(remaining, period)
		travelled += sign_current * speed * step
		remaining -= step
		until_flip -= step
		if until_flip <= 0.0001 and remaining > 0.0001:
			sign_current = -sign_current
			until_flip = period
	return Vector2(travelled, 0.0) if axis == 0 \
			else Vector2(0.0, travelled)


func observe_weapon(weapon_id: String) -> void:
	if weapon_id.is_empty():
		return
	for key: String in _weapon_counts.keys():
		_weapon_counts[key] = float(_weapon_counts[key]) * 0.995
	_weapon_counts[weapon_id] = float(_weapon_counts.get(weapon_id, 0.0)) + 1.0


func _decay_heat() -> void:
	for cell: Vector2i in _heat.keys():
		var weight: float = float(_heat[cell]) * DECAY_PER_SAMPLE
		if weight < 0.02:
			_heat.erase(cell)
		else:
			_heat[cell] = weight
	_heat_total *= DECAY_PER_SAMPLE


## The hero's favorite ground, or {} while the data is too thin or
## too even to call. point = heat-weighted centre of the top cell
## and its neighbours, share = top cell's slice of all heat.
func favorite_zone() -> Dictionary:
	if _position_samples < MIN_POSITION_SAMPLES or _heat_total <= 0.0:
		return {}
	var best_cell := Vector2i.ZERO
	var best_weight: float = 0.0
	for cell: Vector2i in _heat.keys():
		var weight: float = float(_heat[cell])
		if weight > best_weight:
			best_weight = weight
			best_cell = cell
	var share: float = best_weight / _heat_total
	if share < MIN_ZONE_SHARE:
		return {}
	var weighted := Vector2.ZERO
	var weight_sum: float = 0.0
	for dx: int in [-1, 0, 1]:
		for dy: int in [-1, 0, 1]:
			var cell := best_cell + Vector2i(dx, dy)
			var weight: float = float(_heat.get(cell, 0.0))
			weighted += cell_center(cell) * weight
			weight_sum += weight
	return {"point": weighted / maxf(weight_sum, 0.001),
			"share": share, "samples": _position_samples}


func has_favorite_zone() -> bool:
	return not favorite_zone().is_empty()


## The bush the hero keeps running through (owner example: he
## always cuts through that bush -- one day something waits in it).
## {} until he has used one bush often enough to be a habit.
func favorite_bush() -> Dictionary:
	var best := Vector2.ZERO
	var best_visits: float = 0.0
	for key: Vector2 in _bush_heat.keys():
		var visits: float = float(_bush_heat[key])
		if visits > best_visits:
			best_visits = visits
			best = key
	if best_visits < MIN_BUSH_VISITS:
		return {}
	return {"point": best, "visits": best_visits,
			"share": best_visits / maxf(_bush_total, 0.001)}


## Habitual dash direction as a lead offset for telegraphed shots.
## Needs a real habit (several dashes, mostly one way); a hero who
## dashes every direction gives the horde nothing to aim at.
func dash_lead() -> Vector2:
	if _dash_samples < 4:
		return Vector2.ZERO
	var strength: float = clampf(_dash_vector.length() / 3.0, 0.0, 1.0)
	if strength < 0.35:
		return Vector2.ZERO
	return _dash_vector.normalized() * MAX_DASH_LEAD * strength


func combat_distance() -> float:
	return _combat_distance if _combat_samples >= 8 else 0.0


## True when the hero habitually fights close (shotgun brawler):
## adaptive spitters then keep a wider band instead of feeding him.
func fights_close() -> bool:
	var distance: float = combat_distance()
	return distance > 0.0 and distance < 300.0


func favorite_weapon() -> String:
	var best: String = ""
	var best_count: float = 0.0
	for key: String in _weapon_counts.keys():
		var count: float = float(_weapon_counts[key])
		if count > best_count:
			best_count = count
			best = key
	return best if best_count >= 20.0 else ""


## Where an adaptive zombie heads instead of straight at the hero:
## the favorite zone (ambush / cut the route back). A close-range
## gun pushes the ambush ring wider so the pack is not standing in
## shotgun range when he arrives; a rifle pulls it tighter.
func ambush_point(hero_position: Vector2) -> Vector2:
	var zone: Dictionary = favorite_zone()
	if zone.is_empty():
		return hero_position
	var point: Vector2 = zone["point"]
	var ring: float = 0.0
	match favorite_weapon():
		"shotgun":
			ring = 190.0
		"smg":
			ring = 110.0
		"rifle":
			ring = -60.0
	if ring != 0.0:
		var away: Vector2 = point - hero_position
		if away.length() > 1.0:
			point += away.normalized() * ring
	return point


## Anything worth acting on yet?
func has_habits() -> bool:
	return has_favorite_zone() or not favorite_bush().is_empty() \
			or dash_lead() != Vector2.ZERO or has_strafe_pattern()


## Local persistence between runs (per map, in GameState settings):
## the horde remembers across matches, faded by BETWEEN_RUNS_DECAY
## on load so old habits start as a hint.
func to_dict() -> Dictionary:
	var heat_data: Dictionary = {}
	for cell: Vector2i in _heat.keys():
		heat_data["%d,%d" % [cell.x, cell.y]] = float(_heat[cell])
	var bush_data: Dictionary = {}
	for key: Vector2 in _bush_heat.keys():
		bush_data["%d,%d" % [int(key.x), int(key.y)]] = float(_bush_heat[key])
	return {
		"heat": heat_data, "heat_total": _heat_total,
		"samples": _position_samples,
		"bush": bush_data, "bush_total": _bush_total,
		"dash": [_dash_vector.x, _dash_vector.y],
		"dash_samples": _dash_samples,
		"combat_distance": _combat_distance,
		"combat_samples": _combat_samples,
		"weapons": _weapon_counts.duplicate(),
		"velocity": [_habitual_velocity.x, _habitual_velocity.y],
		"velocity_samples": _velocity_samples,
	}


func from_dict(data: Dictionary) -> void:
	_heat.clear()
	var heat_data: Dictionary = data.get("heat", {})
	for key: String in heat_data.keys():
		var parts: PackedStringArray = key.split(",")
		if parts.size() == 2:
			_heat[Vector2i(int(parts[0]), int(parts[1]))] = \
					float(heat_data[key]) * BETWEEN_RUNS_DECAY
	_heat_total = float(data.get("heat_total", 0.0)) * BETWEEN_RUNS_DECAY
	_position_samples = int(float(data.get("samples", 0))
			* BETWEEN_RUNS_DECAY)
	_bush_heat.clear()
	var bush_data: Dictionary = data.get("bush", {})
	for key: String in bush_data.keys():
		var parts: PackedStringArray = key.split(",")
		if parts.size() == 2:
			_bush_heat[Vector2(float(parts[0]), float(parts[1]))] = \
					float(bush_data[key]) * BETWEEN_RUNS_DECAY
	_bush_total = float(data.get("bush_total", 0.0)) * BETWEEN_RUNS_DECAY
	var dash: Array = data.get("dash", [0.0, 0.0])
	if dash.size() == 2:
		_dash_vector = Vector2(float(dash[0]), float(dash[1])) \
				* BETWEEN_RUNS_DECAY
	_dash_samples = int(float(data.get("dash_samples", 0))
			* BETWEEN_RUNS_DECAY)
	_combat_distance = float(data.get("combat_distance", 0.0))
	_combat_samples = int(float(data.get("combat_samples", 0))
			* BETWEEN_RUNS_DECAY)
	_weapon_counts = (data.get("weapons", {}) as Dictionary).duplicate()
	var vel: Array = data.get("velocity", [0.0, 0.0])
	if vel.size() == 2:
		_habitual_velocity = Vector2(float(vel[0]), float(vel[1])) \
				* BETWEEN_RUNS_DECAY
	_velocity_samples = int(float(data.get("velocity_samples", 0))
			* BETWEEN_RUNS_DECAY)
