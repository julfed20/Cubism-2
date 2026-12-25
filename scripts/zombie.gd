extends CharacterBody2D
class_name GameZombie

const SNAPSHOT_INTERVAL: float = 0.033
# Threat tuning 2026-12-23: zombies were 55 px/s vs the hero's 200, so
# kiting was trivial and waves took 12-24 s to arrive, yet the attack
# was an instant untelegraphed hit from 80 px. Now: faster zombies, a
# visible 0.35 s windup the hero can dash/strafe out of, map zombies
# only aggro inside AGGRO_RADIUS (wave zombies always hunt), and a
# fast orange runner variant. Numbers checked with a strong-model
# design consult (claude-opus-5-5 via Ocean API).
const ATTACK_WINDUP: float = 0.35
const ATTACK_STRIKE_TOLERANCE: float = 14.0
const AGGRO_RADIUS: float = 620.0
## Core pressure (owner reversal 2026-12-24): wave zombies hunt
## the nearest living hero directly, across the whole map -- no
## zombie calls, screams or radio operators relay the position.
## Only map-placed zombies wait for sight/gunfire memory.
const SIGHT_RADIUS: float = 620.0
const BOSS_SIGHT_RADIUS: float = 880.0
const KNOWN_POSITION_SECONDS: float = 7.0
const RUNNER_TINT := Color(1.4, 0.72, 0.42)
const NAV_TARGET_REFRESH_INTERVAL: float = 0.15
const PLAYER_TARGET_REFRESH_INTERVAL: float = 0.2
# Hybrid pathfinding (owner playtest 2026-12-23: zombies got stuck
# on blocks and stood there dumbly). Reproduced headless: the baked
# navmesh keeps exactly the body's half-width (20 px) from walls, so
# the old square 40x40 body caught a building corner and slid at
# 0.05 px/s forever (the body is a circle now, so corners slide).
# Steering follows the owner's rule: free
# line to the target -> smooth direct ("circular") movement; blocked
# or stuck -> square + diagonal grid path over the tile cells
# (AStarGrid2D, no corner cutting) through cell centres, which keep
# 25 px clearance. A stuck detector (tried to move, barely moved)
# forces the grid route, and a zombie standing inside a solid block
# first escapes to the nearest free cell.
const GRID_DECISION_INTERVAL: float = 0.15
const GRID_REPATH_INTERVAL: float = 0.45
const GRID_WAYPOINT_REACH: float = 20.0
const BOSS_WAYPOINT_REACH: float = 26.0
const STUCK_CHECK_INTERVAL: float = 0.7
const STUCK_MIN_PROGRESS: float = 14.0
const FORCE_GRID_AFTER_STUCK: float = 1.4
const ESCAPE_TIMEOUT: float = 1.6
# Zombie boss (owner request 2026-12-23): a huge zombie with a
# backpack full of stones. Up close it swings a bat; at mid range it
# pulls a stone out of the backpack and lobs it in an arc onto a
# marked ring the hero can dash out of. Below 35% HP it enrages:
# faster, and throws three stones at once.
const BOSS_SCALE: float = 1.15
const BOSS_TINT := Color.WHITE
const BOSS_BAT_RANGE: float = 168.0
const BOSS_BAT_STRIKE_RANGE: float = 196.0
const BOSS_BAT_WINDUP: float = 0.55
const BOSS_THROW_MIN_RANGE: float = 270.0
const BOSS_THROW_MAX_RANGE: float = 800.0
const BOSS_THROW_WINDUP: float = 0.65
const BOSS_STONE_RADIUS: float = 88.0
const BOSS_STONE_FLIGHT: float = 0.8
const BOSS_ENRAGE_RATIO: float = 0.35
const BOSS_ACTION_NONE: int = 0
const BOSS_ACTION_BAT_WINDUP: int = 1
const BOSS_ACTION_THROW_WINDUP: int = 2
const BOSS_ACTION_BAT_SWING: int = 3
# Dash-demanding threats (owner playtest 2026-12-23: "why dash?
# zombies are slow, there are no bullets to dodge"). The runner now
# lunges faster than the hero can run, and the spitter shoots acid
# globs that leave a puddle dash i-frames cross safely. Numbers from
# a strong-model design consult (gpt-6.3-astra via TeamoRouter):
# walking straight away from a lunge gets caught, an early sidestep
# works, a late reaction needs the dash.
const SPECIAL_NONE: int = 0
const SPECIAL_LUNGE_WINDUP: int = 1
const SPECIAL_LUNGE_LEAP: int = 2
const SPECIAL_SPIT_WINDUP: int = 3
## Elite exploder (roadmap layer 2, first elite behaviour): a red,
## bigger zombie that stops at FUSE_TRIGGER_RANGE, lights a fuse for
## FUSE_SECONDS with the exact blast ring on the ground, then
## detonates -- hurting the hero AND its own pack, so kiting it into
## the horde is a weapon. Counterplay is readable: dash out of the
## ring, kill it during the fuse (defused, bonus coins), melee-shove
## it (windup interrupt) or echo-stun it. If it detonates it drops
## nothing: the explosion was the price of ignoring it.
const SPECIAL_FUSE: int = 4
## Elite charger (roadmap layer 2): a big orange zombie that paws
## the ground, telegraphs a wide lane and charges through it --
## trampling its own pack on the way, so the counterplay is to
## sidestep and let the horde behind you eat the charge. Crashing
## into a wall stuns it: bait the lane into a building and it
## hands you a free damage window. Echo-stun / a solid shove
## interrupt the windup; the charge itself cannot be stopped.
const SPECIAL_CHARGE_WINDUP: int = 5
const SPECIAL_CHARGE_RUN: int = 8
const CHARGER_TINT := Color(1.62, 0.82, 0.30)
const CHARGE_MIN_RANGE: float = 260.0
const CHARGE_MAX_RANGE: float = 540.0
const CHARGE_WINDUP: float = 0.80
const CHARGE_SPEED: float = 640.0
const CHARGE_DURATION: float = 0.85
const CHARGE_HIT_RADIUS: float = 58.0
const CHARGE_HERO_DAMAGE_MULT: float = 1.6
const CHARGE_TRAMPLE_DAMAGE: float = 90.0
const CHARGE_COOLDOWN: float = 5.0
const CHARGE_RECOVERY: float = 0.9
const CHARGE_CRASH_STUN: float = 2.2
## Elite mender (roadmap layer 2): a pale zombie with a green
## cross that stops and channels a heal ring over its wounded
## pack -- focus it first, shove/echo-stun the channel, or kill
## it mid-cast (eighth secret). Boss and caravan never mend.
const SPECIAL_MEND: int = 9
const MENDER_TINT := Color(0.75, 1.55, 0.85)
const MEND_RADIUS: float = 300.0
const MEND_WINDUP: float = 1.1
const MEND_COOLDOWN: float = 6.0
const MEND_HEAL_FRACTION: float = 0.35
## Elite burrower (roadmap layer 2): a brown zombie that dives
## underground and the dirt mound hunts the hero, then it erupts
## inside an exact ring -- dash out of the ring, or wound it
## before the dive and finish it right after it surfaces (ninth
## secret). Underground it cannot be shot; the echo beacon
## flushes it out harmless and stunned. Its eruption also
## shoves its own pack, so baiting the mound into the horde
## scatters them. Boss and caravan never burrow.
const SPECIAL_BURROW: int = 10
const SPECIAL_BURROW_EMERGE: int = 11
const BURROWER_TINT := Color(1.38, 0.96, 0.52)
const BURROW_MIN_RANGE: float = 300.0
const BURROW_MAX_RANGE: float = 620.0
const BURROW_DIVE_TIME: float = 0.45
const BURROW_TRAVEL_TIME: float = 2.0
const BURROW_SPEED: float = 315.0
const BURROW_TURN_RATE: float = 1.7
const BURROW_EMERGE_WINDUP: float = 0.55
const BURROW_EMERGE_RADIUS: float = 132.0
const BURROW_HERO_DAMAGE_MULT: float = 1.4
const BURROW_PACK_DAMAGE: float = 40.0
const BURROW_COOLDOWN: float = 7.0
const BURROW_RECOVERY: float = 0.8
const BURROW_SECRET_WINDOW_MSEC: int = 1500
## Elite leaper (roadmap layer 2): a teal zombie that crouches,
## telegraphs the exact landing ring on the hero, then arcs
## through the air and slams down -- hero inside takes a heavy
## hit, its own pack gets shoved, so baiting the ring into the
## horde scatters them. Shove/echo-stun interrupt the crouch;
## killing it mid-flight earns the eleventh secret. Boss and
## caravan never leap.
const SPECIAL_LEAP_WINDUP: int = 12
const SPECIAL_LEAP_AIR: int = 13
const LEAPER_TINT := Color(0.35, 1.45, 1.35)
const LEAP_MIN_RANGE: float = 300.0
const LEAP_MAX_RANGE: float = 620.0
const LEAP_WINDUP: float = 0.65
const LEAP_FLIGHT: float = 0.60
const LEAP_RADIUS: float = 132.0
const LEAP_HERO_DAMAGE_MULT: float = 1.35
const LEAP_PACK_DAMAGE: float = 45.0
const LEAP_COOLDOWN: float = 6.5
const LEAP_RECOVERY: float = 0.8
## Elite hooker (roadmap layer 2): an indigo zombie that casts a
## hook on a chain -- telegraph line + exact catch ring on the
## predicted hero spot, then reels a caught hero toward the pack.
## Sidestep the ring, dash to snap the chain, or kill it mid-reel
## for the thirteenth secret. Shove/echo interrupt the cast.
const SPECIAL_HOOK_WINDUP: int = 14
const SPECIAL_HOOK_REEL: int = 15
const HOOKER_TINT := Color(0.55, 0.65, 1.60)
const HOOK_MIN_RANGE: float = 340.0
const HOOK_MAX_RANGE: float = 640.0
const HOOK_WINDUP: float = 0.70
const HOOK_CATCH_RADIUS: float = 76.0
const HOOK_REEL_TIME: float = 1.0
const HOOK_REEL_SPEED: float = 360.0
const HOOK_REEL_STOP: float = 120.0
const HOOK_COOLDOWN: float = 7.0
const HOOK_RECOVERY: float = 0.7
## Elite blinker (roadmap layer 2): a magenta zombie that channels
## a portal ring behind the hero, vanishes, and appears inside it
## with a slam -- the first elite that attacks your back, so the
## counterplay is watching the ring, not the zombie: dash out of
## it, aim at it and kill the blinker the moment it appears
## (fifteenth secret), or shove/echo interrupt the channel. The
## slam also shoves its own pack, so baiting the ring into the
## horde scatters them. Boss and caravan never blink.
const SPECIAL_BLINK_CHANNEL: int = 16
const SPECIAL_BLINK_GONE: int = 17
const BLINKER_TINT := Color(1.60, 0.55, 1.10)
const BLINK_MIN_RANGE: float = 360.0
const BLINK_MAX_RANGE: float = 680.0
const BLINK_CHANNEL: float = 0.75
const BLINK_GONE_TIME: float = 0.28
const BLINK_RADIUS: float = 96.0
const BLINK_BEHIND: float = 84.0
const BLINK_HERO_DAMAGE_MULT: float = 1.25
const BLINK_PACK_DAMAGE: float = 35.0
const BLINK_COOLDOWN: float = 7.5
const BLINK_RECOVERY: float = 0.85
const BLINK_SECRET_WINDOW_MSEC: int = 1400
## Elite thief (roadmap layer 2): an olive zombie with a gold
## coin mark that does not bite first -- it snatches match coins
## off the hero and runs. Chase it down before the flee clock
## ends and the stolen coins drop back with interest; let it
## slip away and it keeps them, then comes back for more.
## Killing it inside the short window after the snatch earns
## the sixteenth secret. Boss and caravan never steal.
const SPECIAL_THIEF_FLEE: int = 18
const THIEF_TINT := Color(0.62, 0.92, 0.38)
const THIEF_STEAL_MAX: int = 25
const THIEF_FLEE_SECONDS: float = 6.0
const THIEF_FLEE_SPEED: float = 182.0
const THIEF_COOLDOWN: float = 9.0
const THIEF_SECRET_WINDOW_MSEC: int = 5000
## Elite planter (roadmap layer 2): a crimson zombie with a bomb
## mark that channels a blast ring on the predicted hero spot and
## plants a ticking bomb there. The ring is the exact blast
## radius and the shrinking inner ring is the fuse clock: dash
## out, or bait the ring into the horde -- the blast hurts its
## own pack too, and five pack kills from one bomb earn the
## seventeenth secret. Shove/echo interrupt the channel; the
## planted bomb ticks on even if the planter dies. Boss and
## caravan never plant.
const SPECIAL_PLANT_CHANNEL: int = 19
const PLANTER_TINT := Color(1.55, 0.30, 0.30)
const PLANT_MIN_RANGE: float = 300.0
const PLANT_MAX_RANGE: float = 680.0
const PLANT_CHANNEL: float = 0.70
const PLANT_RADIUS: float = 150.0
const PLANT_FUSE: float = 1.4
const PLANT_HERO_DAMAGE_MULT: float = 1.4
const PLANT_PACK_DAMAGE: float = 90.0
const PLANT_SECRET_PACK_KILLS: int = 5
const PLANT_COOLDOWN: float = 7.0
const PLANT_RECOVERY: float = 0.6
## Elite freezer (roadmap layer 2): an ice-blue zombie with a
## snowflake mark that channels a frost ring around itself and
## novas: the hero inside is slowed hard, its own pack inside
## freezes into statues that take shatter damage. Bait the ring
## into the horde, step out, and shoot the statues -- four
## shattered before they thaw earn the eighteenth secret.
## Shove/echo interrupt the channel. Boss and caravan never
## freeze solid (boss/elites thaw twice as fast, caravan exempt).
const SPECIAL_FROST_CHANNEL: int = 20
const FREEZER_TINT := Color(0.55, 1.35, 1.65)
const FROST_TRIGGER_RANGE: float = 440.0
const FROST_CHANNEL: float = 0.85
const FROST_RADIUS: float = 250.0
const FROST_PACK_SECONDS: float = 2.4
const FROST_HERO_SLOW: float = 0.5
const FROST_HERO_SECONDS: float = 2.2
const FROST_SHATTER_MULT: float = 1.5
const FROST_COOLDOWN: float = 8.0
const FROST_RECOVERY: float = 0.6
## Elite lobber (roadmap layer 2): an acid-chartreuse zombie
## with a droplet mark that channels a landing ring on the
## predicted hero spot and lobs a mortar glob of acid along a
## high arc. The splash hurts, and the pool it leaves melts
## whoever stands in it -- hero and its own pack alike -- so
## baiting the ring into the horde and kiting around the pool
## turns it into your weapon; five pack kills from one pool
## earn the nineteenth secret. Unlike the ordinary spitter's
## flat glob, this one is artillery: leave the ring before it
## lands. Shove/echo interrupt the channel; a glob already in
## the air lands even if the lobber dies. Boss and caravan
## never lob.
const SPECIAL_LOB_CHANNEL: int = 21
const LOBBER_TINT := Color(0.55, 1.55, 0.30)
const LOB_MIN_RANGE: float = 340.0
const LOB_MAX_RANGE: float = 720.0
const LOB_CHANNEL: float = 0.80
const LOB_FLIGHT: float = 0.75
const LOB_RADIUS: float = 150.0
const LOB_SPLASH_HERO_MULT: float = 1.2
const LOB_SPLASH_PACK_DAMAGE: float = 70.0
const LOB_POOL_SECONDS: float = 4.0
const LOB_POOL_TICK: float = 0.5
const LOB_POOL_PACK_DAMAGE: float = 30.0
const LOB_POOL_HERO_MULT: float = 0.25
const LOB_SECRET_PACK_KILLS: int = 5
const LOB_COOLDOWN: float = 7.5
const LOB_RECOVERY: float = 0.6
## Elite shocker (roadmap layer 2): a blue-violet zombie with a
## lightning-bolt mark that channels a storm ring around itself
## and novas: hero inside takes a zap and is slowed, its own
## pack inside takes chain damage and stands stunned. Bait the
## ring into the horde, step out, and five pack kills from one
## nova earn the twentieth secret. Shove/echo interrupt the
## channel. Boss and caravan never shock.
const SPECIAL_SHOCK_CHANNEL: int = 22
const SHOCKER_TINT := Color(0.55, 0.65, 1.75)
const SHOCK_TRIGGER_RANGE: float = 460.0
const SHOCK_CHANNEL: float = 0.85
const SHOCK_RADIUS: float = 270.0
const SHOCK_HERO_DAMAGE_MULT: float = 1.1
const SHOCK_HERO_SLOW: float = 0.6
const SHOCK_HERO_SECONDS: float = 1.5
const SHOCK_PACK_DAMAGE: float = 70.0
const SHOCK_PACK_STUN: float = 1.4
const SHOCK_SECRET_PACK_KILLS: int = 5
const SHOCK_COOLDOWN: float = 8.0
const SHOCK_RECOVERY: float = 0.6
## Elite vortex (roadmap layer 2): a teal zombie with a spiral
## mark that channels a whirlpool ring around itself, then
## spins: hero and its own pack inside are dragged toward the
## centre, and pack zombies reaching the core are crushed.
## Bait the ring into the horde, dash out against the pull,
## and five pack kills from one vortex earn the twenty-first
## secret. Shove/echo interrupt the channel and stop the spin.
## Boss and caravan never spin.
const SPECIAL_VORTEX_CHANNEL: int = 23
const VORTEX_TINT := Color(0.70, 1.45, 1.35)
const VORTEX_TRIGGER_RANGE: float = 480.0
const VORTEX_CHANNEL: float = 0.85
const VORTEX_RADIUS: float = 300.0
const VORTEX_SPIN_SECONDS: float = 1.6
const VORTEX_TICK: float = 0.1
const VORTEX_HERO_PULL: float = 230.0
const VORTEX_PACK_PULL: float = 360.0
const VORTEX_CORE_RADIUS: float = 110.0
const VORTEX_CORE_PACK_DAMAGE: float = 34.0
const VORTEX_CORE_HERO_MULT: float = 0.4
const VORTEX_SECRET_PACK_KILLS: int = 5
const VORTEX_COOLDOWN: float = 8.5
const VORTEX_RECOVERY: float = 0.6
## Elite ember (roadmap layer 2): an ember-orange zombie with
## a flame mark that channels a fire ring around itself, then
## ignites everything inside: its own pack burns over time and
## the fire spreads zombie to zombie, the hero inside burns
## too. Bait the ring into the horde, dash out, and five pack
## kills from one fire earn the twenty-second secret. Shove/
## echo interrupt the channel; killing the ember puts the
## fire out. Boss and caravan never ignite.
const SPECIAL_EMBER_CHANNEL: int = 24
const EMBER_TINT := Color(1.55, 0.82, 0.48)
const EMBER_TRIGGER_RANGE: float = 470.0
const EMBER_CHANNEL: float = 0.85
const EMBER_RADIUS: float = 260.0
const EMBER_BURN_SECONDS: float = 3.2
const EMBER_TICK: float = 0.4
const EMBER_PACK_TICK_DAMAGE: float = 22.0
const EMBER_HERO_TICK_MULT: float = 0.35
const EMBER_SPREAD_RADIUS: float = 95.0
const EMBER_SECRET_PACK_KILLS: int = 5
const EMBER_COOLDOWN: float = 8.5
const EMBER_RECOVERY: float = 0.6
## Elite shieldbearer (roadmap layer 2): a
## slate zombie carrying a big wooden door-shield. Bullets hitting
## the shield cone in front of it clank off and crack the shield
## instead of wounding it; the cone is drawn on the ground so the
## flank is honest. Counterplay is position: dash behind it (the
## shield turns at SHIELD_TURN_RATE, slower than a dash), smash
## through with a melee shove or a bomb (heavy knockback), or echo-
## stun it so the shield drops. Frontal fire still works, just
## slower: SHIELD_MAX_HP of absorbed damage shatters the shield
## (overflow passes through) and the zombie comes on faster.
const SHIELDBEARER_TINT := Color(0.72, 0.84, 1.05)
const SHIELD_MAX_HP: float = 90.0
const SHIELD_BLOCK_DOT: float = 0.35
const SHIELD_TURN_RATE: float = 2.4
const SHIELD_HEAVY_KNOCKBACK: float = 200.0
const SHIELD_TEXTURES: Array[String] = [
	"res://sprites/zombie/shield_0.png",
	"res://sprites/zombie/shield_1.png",
	"res://sprites/zombie/shield_2.png",
]
## Elite splitter (roadmap layer 2): a bloated violet zombie that
## bursts into SPLIT_MINI_COUNT fast minis when it dies, so killing
## it point-blank trades one slow problem for three quick ones.
## Counterplay is range and area damage: shoot it from afar, let
## the pop happen away from you, then AoE/perk/storm the minis as
## they scatter. The three orbiting dots on its ground ring count
## the minis inside before it ever dies. Zone death dissolves it
## whole -- no split, no free minis in the ring.
const SPLITTER_TINT := Color(1.28, 0.58, 1.52)
const SPLIT_MINI_COUNT: int = 3
const SPLIT_MINI_SCALE: float = 0.62
const SPLIT_POP_SPEED: float = 340.0
const EXPLODER_TINT := Color(1.58, 0.36, 0.32)
const CARAVAN_TINT := Color(1.70, 1.35, 0.35)
const CARAVAN_ESCAPE_SECONDS: float = 28.0
## Fourteenth secret window: catch the caravan within this many
## seconds of it appearing (Golden Catch). The bright outer arc
## on CaravanMark closes over exactly this window.
const CARAVAN_SECRET_WINDOW_SECONDS: float = 10.0
const CARAVAN_COIN_INTERVAL: float = 1.4
const CARAVAN_SACK_TEXTURE: String = "res://sprites/zombie/loot_sack.png"
const FUSE_TRIGGER_RANGE: float = 128.0
const FUSE_SECONDS: float = 1.1
const BLAST_RADIUS: float = 168.0
const BLAST_HERO_DAMAGE_MULT: float = 1.7
const BLAST_ZOMBIE_DAMAGE: float = 75.0
const LUNGE_MIN_RANGE: float = 120.0
const LUNGE_MAX_RANGE: float = 190.0
const LUNGE_WINDUP: float = 0.50
const LUNGE_SPEED: float = 820.0
const LUNGE_DURATION: float = 0.42
const LUNGE_HIT_RADIUS: float = 44.0
const LUNGE_DAMAGE_MULTIPLIER: float = 1.25
const LUNGE_COOLDOWN: float = 3.4
const LUNGE_RECOVERY: float = 0.60
const SPITTER_TINT := Color(0.88, 1.20, 0.60)
const SPIT_MIN_RANGE: float = 300.0
const SPIT_MAX_RANGE: float = 560.0
const SPIT_WINDUP: float = 0.65
const SPIT_COOLDOWN: float = 4.0
const ACID_GLOB_SPEED: float = 560.0
const ACID_GLOB_RADIUS: float = 22.0
const ACID_GLOB_HIT_RADIUS: float = 42.0
const ACID_GLOB_MAX_RANGE: float = 760.0
const ACID_DAMAGE_MULTIPLIER: float = 0.75
const ACID_PUDDLE_RADIUS: float = 52.0
const ACID_PUDDLE_DURATION: float = 2.4
const ACID_PUDDLE_SLOW: float = 0.85
const ACID_PUDDLE_TICK: float = 0.5


## Ground shadow + enrage aura under the boss sprite. The crown,
## backpack and bat are part of the boss sprite sheets now
## (tools/generate_boss_sprites.py) -- no vector gear glued on top.
class BossShadow:
	extends Node2D
	var enraged: bool = false
	var _time: float = 0.0

	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()

	func _draw() -> void:
		var points := PackedVector2Array()
		for i: int in 28:
			var a: float = TAU * float(i) / 28.0
			points.append(Vector2(cos(a) * 62.0, 66.0 + sin(a) * 15.0))
		draw_colored_polygon(points, Color(0, 0, 0, 0.28))
		if enraged:
			var pulse: float = 0.5 + 0.5 * sin(_time * 7.0)
			draw_arc(Vector2(0, 66), 68.0 + pulse * 8.0, 0.0, TAU, 48,
					Color(0.867, 0.392, 0.282, 0.35 + 0.3 * pulse), 6.0, true)


## A stone lobbed by the boss: arcs from the backpack to a marked
## ring, then lands with a crater. Damage is host/single only;
## clients spawn the same visual from an RPC.
class BossStone:
	extends Node2D
	var from_pos: Vector2
	var to_pos: Vector2
	var damage: float = 18.0
	var authoritative: bool = false
	var _elapsed: float = 0.0

	func _ready() -> void:
		z_index = 6
		global_position = from_pos

	func _process(delta: float) -> void:
		_elapsed += delta
		var t: float = clampf(_elapsed / 0.8, 0.0, 1.0)
		global_position = from_pos.lerp(to_pos, t)
		if t >= 1.0:
			_land()
			return
		queue_redraw()

	func _draw() -> void:
		var t: float = clampf(_elapsed / 0.8, 0.0, 1.0)
		var ring_center: Vector2 = to_pos - global_position
		var pulse: float = 0.5 + 0.5 * sin(_elapsed * 18.0)
		draw_circle(ring_center, 88.0, Color(0.863, 0.361, 0.259, 0.16))
		draw_arc(ring_center, 88.0, 0.0, TAU, 56,
				Color(0.867, 0.416, 0.282, 0.65 + 0.35 * pulse), 6.0, true)
		draw_arc(ring_center, 88.0 * (1.0 - t) + 10.0, 0.0, TAU, 48,
				Color(0.89, 0.784, 0.408, 0.9), 5.0, true)
		var height: float = sin(PI * t) * 88.0
		var shadow_scale: float = lerpf(0.45, 1.0, t)
		draw_circle(Vector2.ZERO, 26.0 * shadow_scale, Color(0, 0, 0, 0.3))
		var stone_center := Vector2(0, -height)
		for i: int in 3:
			var back_t: float = maxf(t - 0.05 * float(i + 1), 0.0)
			var back_pos: Vector2 = from_pos.lerp(to_pos, back_t) \
					- global_position + Vector2(0, -sin(PI * back_t) * 88.0)
			draw_circle(back_pos, 16.0 - float(i) * 4.0,
					Color(0.702, 0.737, 0.776, 0.22 - 0.06 * float(i)))
		var points := PackedVector2Array()
		for i: int in 8:
			var a: float = _elapsed * 9.0 + TAU * float(i) / 8.0
			var r: float = 30.0 * (0.85 + 0.15 * sin(float(i) * 2.3))
			points.append(stone_center + Vector2(cos(a), sin(a)) * r)
		draw_colored_polygon(points, Color(0.424, 0.467, 0.518))
		draw_circle(stone_center + Vector2(-9, -10), 11.0,
				Color(0.643, 0.698, 0.757))

	func _land() -> void:
		var parent: Node = get_parent()
		if parent != null:
			var crater := BossCrater.new()
			parent.add_child(crater)
			crater.global_position = to_pos
		UISoundManager.play_ui_sound("hit.wav")
		if authoritative:
			for node: Node in get_tree().get_nodes_in_group("player"):
				if not node is GamePlayer:
					continue
				var hero := node as GamePlayer
				if hero.visible and not hero.is_hidden \
						and not hero.is_airborne and hero.hp > 0.0 \
						and hero.global_position.distance_to(to_pos) <= 88.0:
					hero.take_contact_damage(damage, to_pos, 340.0)
		queue_free()


## Fading crater + dust ring where a boss stone landed.
class BossCrater:
	extends Node2D
	var _age: float = 0.0

	func _ready() -> void:
		z_index = -1

	func _process(delta: float) -> void:
		_age += delta
		if _age >= 2.6:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var fade: float = 1.0 - clampf(_age / 2.6, 0.0, 1.0)
		var points := PackedVector2Array()
		for i: int in 28:
			var a: float = TAU * float(i) / 28.0
			var r: float = 62.0 * (0.85 + 0.15 * sin(float(i) * 3.1))
			points.append(Vector2(cos(a) * r, sin(a) * r * 0.55))
		draw_colored_polygon(points, Color(0.157, 0.122, 0.094, 0.55 * fade))
		for i: int in 6:
			var a: float = TAU * float(i) / 6.0 + 0.4
			draw_line(Vector2(cos(a) * 18.0, sin(a) * 10.0),
					Vector2(cos(a) * 74.0, sin(a) * 40.0),
					Color(0.102, 0.078, 0.059, 0.6 * fade), 5.0)
		var dust_radius: float = 30.0 + _age * 130.0
		if dust_radius < 150.0:
			draw_arc(Vector2.ZERO, dust_radius, 0.0, TAU, 48,
					Color(0.773, 0.69, 0.588, 0.5 * (1.0 - dust_radius / 150.0)),
					12.0, true)

## Ground telegraph for the dash-demanding attacks, drawn along +X
## and rotated to the locked aim: an orange leap lane for the runner
## lunge, a dashed green aim line + puddle ring for the spitter.
## The lane/ring are the exact danger area, so the read is honest.
class AttackTelegraph:
	extends Node2D
	var kind: int = 0
	var length: float = 0.0
	# Boss enrage fan: three landing rings instead of one.
	var fan: bool = false
	var _time: float = 0.0

	func _ready() -> void:
		z_index = -1

	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()

	func _draw() -> void:
		if kind == 0 or length <= 0.0:
			return
		var pulse: float = 0.5 + 0.5 * sin(_time * 16.0)
		if kind == 1:
			# Runner lunge lane.
			var half_width: float = 44.0
			var lane := PackedVector2Array([
				Vector2(24, -half_width * 0.45), Vector2(length, -half_width),
				Vector2(length, half_width), Vector2(24, half_width * 0.45)])
			draw_colored_polygon(lane, Color(0.859, 0.439, 0.243, 0.16 + 0.10 * pulse))
			draw_polyline(PackedVector2Array([lane[0], lane[1], lane[2], lane[3], lane[0]]),
					Color(0.867, 0.537, 0.282, 0.55 + 0.40 * pulse), 4.0, true)
			var dash_x: float = 40.0
			while dash_x < length - 30.0:
				draw_line(Vector2(dash_x, 0), Vector2(minf(dash_x + 26.0, length - 24.0), 0),
						Color(0.898, 0.788, 0.451, 0.75), 6.0, true)
				dash_x += 44.0
			draw_arc(Vector2(length, 0), 44.0, 0.0, TAU, 40,
					Color(0.863, 0.467, 0.259, 0.65 + 0.35 * pulse), 5.0, true)
		elif kind == 3:
			# Spitter aim line + exact puddle ring at the target point.
			var dash_x: float = 36.0
			while dash_x < length - 20.0:
				var dash_end: float = minf(dash_x + 24.0, length)
				draw_line(Vector2(dash_x, 0), Vector2(dash_end, 0),
						Color(0.122, 0.29, 0.067, 0.75), 9.0, true)
				draw_line(Vector2(dash_x, 0), Vector2(dash_end, 0),
						Color(0.612, 0.89, 0.408, 0.70 + 0.30 * pulse), 5.0, true)
				dash_x += 42.0
			draw_circle(Vector2(length, 0), 52.0, Color(0.471, 0.863, 0.337, 0.13 + 0.08 * pulse))
			draw_arc(Vector2(length, 0), 52.0, 0.0, TAU, 44,
					Color(0.561, 0.89, 0.408, 0.65 + 0.35 * pulse), 5.0, true)
			draw_arc(Vector2(length, 0), 52.0 * (0.35 + 0.55 * pulse), 0.0, TAU, 36,
					Color(0.8, 0.914, 0.537, 0.8), 4.0, true)
		elif kind == 4:
			# Exploder fuse: the ring IS the blast radius, shrinking
		# inner ring is the fuse clock. No guessing the safe edge.
			draw_circle(Vector2.ZERO, length, Color(0.863, 0.30, 0.20, 0.13 + 0.09 * pulse))
			draw_arc(Vector2.ZERO, length, 0.0, TAU, 64,
					Color(0.95, 0.36, 0.22, 0.70 + 0.30 * pulse), 7.0, true)
			draw_arc(Vector2.ZERO, length * (0.25 + 0.65 * pulse), 0.0, TAU, 56,
					Color(0.98, 0.75, 0.30, 0.85), 5.0, true)
		elif kind == 5:
			# Charger lane: wide, exact trample width, chevrons run
			# down it so the charge direction reads at a glance.
			var half_w: float = 58.0
			var lane := PackedVector2Array([
				Vector2(20, -half_w), Vector2(length, -half_w),
				Vector2(length, half_w), Vector2(20, half_w)])
			draw_colored_polygon(lane,
					Color(0.90, 0.45, 0.16, 0.15 + 0.10 * pulse))
			draw_polyline(PackedVector2Array([lane[0], lane[1],
					lane[2], lane[3], lane[0]]),
					Color(0.95, 0.55, 0.20, 0.60 + 0.40 * pulse), 5.0, true)
			var chev_x: float = 70.0 + fmod(_time * 260.0, 64.0)
			while chev_x < length - 30.0:
				draw_polyline(PackedVector2Array([
						Vector2(chev_x - 22.0, -34.0),
						Vector2(chev_x + 14.0, 0.0),
						Vector2(chev_x - 22.0, 34.0)]),
						Color(0.98, 0.72, 0.30, 0.85), 8.0, true)
				chev_x += 64.0
		elif kind == 10 or kind == 11:
			# Burrower mound: the ring IS the eruption radius and
			# travels with the mound; kind 11 is the final shake
			# before it erupts, so the ring burns hotter.
			var hot: float = 1.0 if kind == 11 else 0.55
			draw_circle(Vector2.ZERO, length,
					Color(0.85, 0.45, 0.18, (0.08 + 0.10 * hot)
					+ 0.06 * pulse))
			draw_arc(Vector2.ZERO, length, 0.0, TAU, 64,
					Color(0.95, 0.55, 0.22,
					(0.45 + 0.45 * hot) + 0.10 * pulse), 7.0, true)
			draw_arc(Vector2.ZERO, length * (0.30 + 0.55 * pulse),
					0.0, TAU, 56, Color(0.98, 0.78, 0.38, 0.85),
					5.0, true)
			# The mound itself: a shaking dirt dome with cracks.
			var shake: float = (2.0 + 5.0 * hot) \
					* sin(_time * (18.0 + 22.0 * hot))
			var dome := PackedVector2Array()
			for i: int in 25:
				var a: float = PI * float(i) / 24.0
				dome.append(Vector2(shake + cos(a) * 58.0,
						34.0 - sin(a) * 40.0))
			dome.append(Vector2(shake - 58.0, 40.0))
			dome.append(Vector2(shake + 58.0, 40.0))
			draw_colored_polygon(dome, Color(0.42, 0.29, 0.16, 0.96))
			draw_polyline(dome + PackedVector2Array([dome[0]]),
					Color(0.20, 0.13, 0.07, 0.95), 5.0, true)
			for k: int in 4:
				var cx: float = shake - 36.0 + 24.0 * float(k)
				draw_line(Vector2(cx, 30.0),
						Vector2(cx + 10.0, 6.0 + 6.0 * float(k % 2)),
						Color(0.16, 0.10, 0.05, 0.9), 5.0, true)
			for k: int in 6:
				var da: float = _time * 6.0 + TAU * float(k) / 6.0
				draw_circle(Vector2(shake + cos(da) * 66.0,
						30.0 + sin(da) * 12.0), 5.0,
						Color(0.55, 0.38, 0.20, 0.9))
		elif kind == 12 or kind == 13:
			# Leaper: dotted arc to the exact landing ring; kind 13
			# is mid-flight, the ring burns hotter as it closes in.
			var hot: float = 1.0 if kind == 13 else 0.55
			for i: int in range(1, 10):
				var t: float = float(i) / 10.0
				var point := Vector2(length * t,
						-sin(t * PI) * 110.0)
				draw_circle(point, 6.0,
						Color(0.10, 0.25, 0.25, 0.85))
				draw_circle(point, 4.0,
						Color(0.35, 0.95, 0.90, 0.55 + 0.45 * t))
			draw_circle(Vector2(length, 0), 132.0,
					Color(0.20, 0.85, 0.80,
						(0.08 + 0.10 * hot) + 0.06 * pulse))
			draw_arc(Vector2(length, 0), 132.0, 0.0, TAU, 64,
					Color(0.25, 0.95, 0.88,
						(0.45 + 0.45 * hot) + 0.10 * pulse), 7.0, true)
			draw_arc(Vector2(length, 0),
					132.0 * (0.30 + 0.55 * pulse), 0.0, TAU, 56,
					Color(0.65, 1.0, 0.95, 0.85), 5.0, true)
		elif kind == 14 or kind == 15:
			# Hooker: dashed cast line to the exact catch ring;
			# kind 15 is the live chain, taut to the caught hero.
			var hot: float = 1.0 if kind == 15 else 0.55
			var dash_x: float = 36.0
			while dash_x < length - 16.0:
				var dash_end: float = minf(dash_x + (30.0 if kind == 15 else 22.0), length)
				draw_line(Vector2(dash_x, 0), Vector2(dash_end, 0),
						Color(0.08, 0.10, 0.30, 0.9), 9.0, true)
				draw_line(Vector2(dash_x, 0), Vector2(dash_end, 0),
						Color(0.55, 0.70, 1.0, 0.55 + 0.45 * hot), 5.0, true)
				dash_x += 34.0 if kind == 15 else 42.0
			# The hook itself at the end of the chain.
			draw_arc(Vector2(length, -18), 24.0, -0.4, PI * 1.25, 24,
					Color(0.85, 0.90, 1.0, 0.95), 8.0, true)
			draw_line(Vector2(length + 22, -26), Vector2(length + 34, -44),
					Color(0.85, 0.90, 1.0, 0.95), 7.0, true)
			if kind == 14:
				draw_circle(Vector2(length, 0), 76.0,
						Color(0.35, 0.50, 1.0, 0.10 + 0.06 * pulse))
				draw_arc(Vector2(length, 0), 76.0, 0.0, TAU, 48,
						Color(0.55, 0.70, 1.0, 0.65 + 0.35 * pulse), 7.0, true)
				draw_arc(Vector2(length, 0), 76.0 * (0.30 + 0.55 * pulse),
						0.0, TAU, 40, Color(0.80, 0.88, 1.0, 0.85), 5.0, true)
		elif kind == 16 or kind == 17:
			# Blinker: dotted portal trail to the exact appear ring
			# behind the hero; kind 17 is the gone beat, ring burns
			# hottest while the body is nowhere.
			var hot: float = 1.0 if kind == 17 else 0.55
			for i: int in range(1, 10):
				var t: float = float(i) / 10.0
				var point := Vector2(length * t,
						-sin(t * PI) * 46.0)
				draw_circle(point, 7.0, Color(0.30, 0.05, 0.22, 0.85))
				draw_circle(point, 4.5,
						Color(1.0, 0.45, 0.85, 0.45 + 0.55 * t))
			draw_circle(Vector2(length, 0), 96.0,
					Color(0.95, 0.35, 0.80,
						(0.08 + 0.10 * hot) + 0.06 * pulse))
			draw_arc(Vector2(length, 0), 96.0, 0.0, TAU, 56,
					Color(1.0, 0.45, 0.85,
						(0.45 + 0.45 * hot) + 0.10 * pulse), 7.0, true)
			draw_arc(Vector2(length, 0),
					96.0 * (0.30 + 0.55 * pulse), 0.0, TAU, 48,
					Color(1.0, 0.80, 0.95, 0.85), 5.0, true)
			# Portal swirl standing in the ring.
			for k: int in 3:
				var swirl_r: float = 26.0 + 16.0 * float(k)
				var start_a: float = _time * 6.0 + float(k) * 2.1
				draw_arc(Vector2(length, -34.0), swirl_r, start_a,
						start_a + PI * 1.25, 28,
						Color(1.0, 0.55, 0.90, 0.55 + 0.35 * hot),
						6.0, true)
		elif kind == 19:
			# Planter channel: dashed line to the exact blast ring
			# where the bomb will sit; the ring burns hotter as the
			# channel closes, so leaving it is the whole read.
			var dash_x: float = 36.0
			while dash_x < length - 20.0:
				var dash_end: float = minf(dash_x + 24.0, length)
				draw_line(Vector2(dash_x, 0), Vector2(dash_end, 0),
						Color(0.30, 0.05, 0.05, 0.85), 9.0, true)
				draw_line(Vector2(dash_x, 0), Vector2(dash_end, 0),
						Color(1.0, 0.45, 0.30, 0.65 + 0.35 * pulse), 5.0, true)
				dash_x += 42.0
			draw_circle(Vector2(length, 0), 150.0,
					Color(0.95, 0.30, 0.20, 0.10 + 0.07 * pulse))
			draw_arc(Vector2(length, 0), 150.0, 0.0, TAU, 64,
					Color(1.0, 0.40, 0.25, 0.70 + 0.30 * pulse), 7.0, true)
			draw_arc(Vector2(length, 0), 150.0 * (0.30 + 0.55 * pulse),
					0.0, TAU, 56, Color(1.0, 0.80, 0.40, 0.85), 5.0, true)
		elif kind == 20:
			# Freezer channel: the ice ring IS the nova radius,
			# centred on the freezer; snowflake spokes spin faster
			# as the channel closes, so leaving it is the read.
			draw_circle(Vector2.ZERO, length,
					Color(0.45, 0.85, 1.0, 0.10 + 0.07 * pulse))
			draw_arc(Vector2.ZERO, length, 0.0, TAU, 64,
					Color(0.55, 0.92, 1.0, 0.70 + 0.30 * pulse), 7.0, true)
			draw_arc(Vector2.ZERO, length * (0.25 + 0.65 * pulse),
					0.0, TAU, 56, Color(0.85, 0.98, 1.0, 0.85), 5.0, true)
			for k: int in 6:
				var a: float = _time * 2.6 + TAU * float(k) / 6.0
				var dir := Vector2(cos(a), sin(a))
				draw_line(dir * length * 0.55, dir * length * 0.92,
						Color(0.80, 0.96, 1.0, 0.75), 6.0, true)
				var tip: Vector2 = dir * length * 0.92
				var side := Vector2(-dir.y, dir.x)
				draw_line(tip, tip - dir * 34.0 + side * 20.0,
						Color(0.80, 0.96, 1.0, 0.75), 5.0, true)
				draw_line(tip, tip - dir * 34.0 - side * 20.0,
						Color(0.80, 0.96, 1.0, 0.75), 5.0, true)
		elif kind == 21:
			# Lobber channel: dotted mortar arc to the exact
			# landing ring; the ring is the pool radius, so
			# leaving it before the glob lands is the read.
			for i: int in range(1, 12):
				var t: float = float(i) / 12.0
				var point := Vector2(length * t,
						-sin(t * PI) * 130.0)
				var dot_radius: float = lerpf(4.5, 9.0, t)
				draw_circle(point, dot_radius + 2.5,
						Color(0.05, 0.18, 0.02, 0.85))
				draw_circle(point, dot_radius,
						Color(0.62, 1.0, 0.25, 0.55 + 0.45 * t))
			draw_circle(Vector2(length, 0), 150.0,
					Color(0.45, 0.95, 0.20, 0.10 + 0.07 * pulse))
			draw_arc(Vector2(length, 0), 150.0, 0.0, TAU, 64,
					Color(0.62, 1.0, 0.25, 0.70 + 0.30 * pulse), 7.0, true)
			draw_arc(Vector2(length, 0), 150.0 * (0.30 + 0.55 * pulse),
					0.0, TAU, 56, Color(0.90, 1.0, 0.55, 0.85), 5.0, true)
		elif kind == 22:
			# Shocker channel: the storm ring IS the nova radius,
			# centred on the shocker; jagged arcs crawl the rim
			# faster as the channel closes.
			draw_circle(Vector2.ZERO, length,
					Color(0.45, 0.55, 1.0, 0.10 + 0.07 * pulse))
			draw_arc(Vector2.ZERO, length, 0.0, TAU, 64,
					Color(0.60, 0.75, 1.0, 0.70 + 0.30 * pulse), 7.0, true)
			draw_arc(Vector2.ZERO, length * (0.25 + 0.65 * pulse),
					0.0, TAU, 56, Color(1.0, 0.95, 0.45, 0.85), 5.0, true)
			for k: int in 8:
				var a: float = _time * 3.4 + TAU * float(k) / 8.0
				var p0: Vector2 = Vector2(cos(a), sin(a)) * length * 0.45
				var p1: Vector2 = Vector2(cos(a + 0.18), sin(a + 0.18)) * length * 0.68
				var p2: Vector2 = Vector2(cos(a - 0.10), sin(a - 0.10)) * length * 0.92
				draw_polyline(PackedVector2Array([p0, p1, p2]),
						Color(1.0, 0.92, 0.35, 0.90), 6.0, true)
		elif kind == 23:
			# Vortex channel/spin: the ring IS the pull radius,
			# centred on the vortex; spiral arms wind inward so
			# the drag direction reads before it starts.
			draw_circle(Vector2.ZERO, length,
					Color(0.25, 0.85, 0.80, 0.10 + 0.07 * pulse))
			draw_arc(Vector2.ZERO, length, 0.0, TAU, 64,
					Color(0.45, 0.95, 0.90, 0.70 + 0.30 * pulse), 7.0, true)
			draw_arc(Vector2.ZERO, 110.0, 0.0, TAU, 48,
					Color(0.90, 1.0, 0.95, 0.85), 5.0, true)
			for k: int in 3:
				var arm := PackedVector2Array()
				for step: int in 13:
					var t: float = float(step) / 12.0
					var a: float = _time * 4.2 + TAU * float(k) / 3.0 \
							+ t * 2.4
					arm.append(Vector2(cos(a), sin(a)) \
							* length * (1.0 - 0.72 * t))
				draw_polyline(arm, Color(0.75, 1.0, 0.95, 0.90), 6.0, true)
		elif kind == 24:
			# Ember channel/burn: the ring IS the ignite radius,
			# centred on the ember; flame tongues lick upward
			# around the rim so the fire reads before it starts.
			draw_circle(Vector2.ZERO, length,
					Color(1.0, 0.42, 0.10, 0.10 + 0.07 * pulse))
			draw_arc(Vector2.ZERO, length, 0.0, TAU, 64,
					Color(1.0, 0.55, 0.15, 0.75 + 0.25 * pulse), 7.0, true)
			for k: int in 12:
				var a: float = TAU * float(k) / 12.0 + _time * 1.5
				var base_p: Vector2 = Vector2(cos(a), sin(a)) * length
				var flick: float = 26.0 + 16.0 * sin(_time * 11.0 + float(k) * 1.7)
				var tongue := PackedVector2Array([
					base_p + Vector2(-13, 0).rotated(a),
					base_p + Vector2(0, -flick - 18.0),
					base_p + Vector2(13, 0).rotated(a)])
				draw_colored_polygon(tongue,
						Color(1.0, 0.62, 0.16, 0.85))
		elif kind == 9:
			# Mender channel: green ring IS the heal radius.
			draw_circle(Vector2.ZERO, length, Color(0.30, 0.95, 0.45, 0.10 + 0.06 * pulse))
			draw_arc(Vector2.ZERO, length, 0.0, TAU, 64,
					Color(0.35, 1.0, 0.50, 0.65 + 0.35 * pulse), 7.0, true)
			draw_arc(Vector2.ZERO, length * (0.25 + 0.65 * pulse), 0.0, TAU, 56,
					Color(0.75, 1.0, 0.80, 0.85), 5.0, true)
		elif kind == 6:
			# Boss stone throw (owner request 2026-12-24): the arc the
			# stone will fly (same 88 px hop as BossStone) plus the
			# landing ring at the exact damage radius, shown during
			# the whole windup so the dodge starts before the throw.
			# Enraged fan shows all three rings.
			var centres: Array[Vector2] = [Vector2(length, 0)]
			if fan:
				centres = [Vector2(length, 0), Vector2(length, 145.0),
						Vector2(length, -145.0)]
			for centre: Vector2 in centres:
				draw_circle(centre, 88.0,
						Color(0.863, 0.361, 0.259, 0.13 + 0.07 * pulse))
				draw_arc(centre, 88.0, 0.0, TAU, 56,
						Color(0.145, 0.086, 0.043, 0.85), 9.0, true)
				draw_arc(centre, 88.0, 0.0, TAU, 56,
						Color(0.867, 0.416, 0.282, 0.70 + 0.30 * pulse), 5.0, true)
				draw_arc(centre, 88.0 * (0.30 + 0.45 * pulse), 0.0, TAU, 44,
						Color(0.89, 0.784, 0.408, 0.85), 4.0, true)
			for i: int in range(1, 10):
				var t: float = float(i) / 10.0
				var point := Vector2(length * t, -sin(t * PI) * 88.0)
				var dot_radius: float = lerpf(4.5, 8.0, t)
				draw_circle(point, dot_radius + 2.5,
						Color(0.145, 0.086, 0.043, 0.85))
				draw_circle(point, dot_radius,
						Color(0.98, 0.72, 0.36, 0.55 + 0.45 * t))
		elif kind == 7:
			# Boss bat windup: the swing hits everyone inside the
			# strike radius, so the telegraph is that exact ring.
			draw_circle(Vector2.ZERO, length,
					Color(0.863, 0.361, 0.259, 0.10 + 0.06 * pulse))
			draw_arc(Vector2.ZERO, length, 0.0, TAU, 64,
					Color(0.145, 0.086, 0.043, 0.85), 9.0, true)
			draw_arc(Vector2.ZERO, length, 0.0, TAU, 64,
					Color(0.867, 0.416, 0.282, 0.70 + 0.30 * pulse), 5.0, true)


## Dust ring + forward chevrons under the charger so it reads as
## "that one is about to run through us" from across the screen.
class ChargerMark:
	extends Node2D
	var _time: float = 0.0

	func _ready() -> void:
		z_index = -1

	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()

	func _draw() -> void:
		var pulse: float = 0.5 + 0.5 * sin(_time * 7.0)
		var points := PackedVector2Array()
		for i: int in 32:
			var a: float = TAU * float(i) / 32.0
			points.append(Vector2(cos(a) * 52.0, sin(a) * 26.0 + 30.0))
		draw_polyline(points + PackedVector2Array([points[0]]),
				Color(0.95, 0.55, 0.20, 0.55 + 0.35 * pulse), 6.0, true)
		for k: int in 3:
			var cx: float = -30.0 + 30.0 * float(k)
			draw_polyline(PackedVector2Array([
					Vector2(cx - 12.0, 14.0), Vector2(cx + 12.0, 30.0),
					Vector2(cx - 12.0, 46.0)]),
					Color(0.98, 0.72, 0.30, 0.75), 7.0, true)

## Green cross over the mender so focus-fire reads at a glance.
class MenderMark:
	extends Node2D
	var _time: float = 0.0
	func _ready() -> void:
		z_index = 3
	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()
	func _draw() -> void:
		var bob: float = sin(_time * 5.0) * 4.0
		var c := Vector2(0, -86.0 + bob)
		draw_rect(Rect2(c + Vector2(-7, -22), Vector2(14, 44)),
				Color(0.25, 0.95, 0.45, 0.95))
		draw_rect(Rect2(c + Vector2(-22, -7), Vector2(44, 14)),
				Color(0.25, 0.95, 0.45, 0.95))
		draw_arc(Vector2(0, 30), 46.0, 0, TAU, 40,
				Color(0.35, 1.0, 0.50, 0.55), 5.0, true)

## Dirt ring + claw slashes over the burrower so the one that
## dives under your feet reads before it ever digs.
class BurrowerMark:
	extends Node2D
	var _time: float = 0.0
	func _ready() -> void:
		z_index = 3
	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()
	func _draw() -> void:
		var pulse: float = 0.5 + 0.5 * sin(_time * 7.0)
		var ring := PackedVector2Array()
		for i: int in 33:
			var a: float = TAU * float(i) / 32.0
			ring.append(Vector2(cos(a) * 50.0,
					36.0 + sin(a) * 16.0))
		draw_polyline(ring, Color(0.85, 0.55, 0.24,
				0.55 + 0.40 * pulse), 6.0, true)
		var bob: float = sin(_time * 5.0) * 4.0
		for k: int in 3:
			var cx: float = -26.0 + 26.0 * float(k)
			draw_line(Vector2(cx - 8.0, -90.0 + bob),
					Vector2(cx + 6.0, -62.0 + bob),
					Color(0.98, 0.72, 0.34, 0.95), 7.0, true)

## Teal ring + up-chevrons over the leaper so the one that
## jumps on your head reads before it ever crouches.
class LeaperMark:
	extends Node2D
	var _time: float = 0.0
	func _ready() -> void:
		z_index = 3
	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()
	func _draw() -> void:
		var pulse: float = 0.5 + 0.5 * sin(_time * 7.0)
		var ring := PackedVector2Array()
		for i: int in 33:
			var a: float = TAU * float(i) / 32.0
			ring.append(Vector2(cos(a) * 50.0,
					36.0 + sin(a) * 16.0))
		draw_polyline(ring, Color(0.25, 0.95, 0.88,
				0.55 + 0.40 * pulse), 6.0, true)
		var bob: float = sin(_time * 5.0) * 4.0
		for k: int in 2:
			var cy: float = -78.0 - 20.0 * float(k) + bob
			draw_polyline(PackedVector2Array([
					Vector2(-18, cy + 12), Vector2(0, cy - 8),
					Vector2(18, cy + 12)]),
					Color(0.35, 0.98, 0.92, 0.95), 7.0, true)


## Indigo ring + hook over the hooker so the one that drags you
## into the pack reads before it ever casts.
class HookerMark:
	extends Node2D
	var _time: float = 0.0
	func _ready() -> void:
		z_index = 3
	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()
	func _draw() -> void:
		var pulse: float = 0.5 + 0.5 * sin(_time * 7.0)
		var ring := PackedVector2Array()
		for i: int in 33:
			var a: float = TAU * float(i) / 32.0
			ring.append(Vector2(cos(a) * 50.0,
					36.0 + sin(a) * 16.0))
		draw_polyline(ring, Color(0.45, 0.62, 1.0,
				0.55 + 0.40 * pulse), 6.0, true)
		var bob: float = sin(_time * 5.0) * 4.0
		draw_line(Vector2(0, -104 + bob), Vector2(0, -84 + bob),
				Color(0.55, 0.70, 1.0, 0.95), 6.0, true)
		draw_arc(Vector2(0, -68 + bob), 17.0, -0.4, PI * 1.25, 24,
				Color(0.85, 0.90, 1.0, 0.98), 8.0, true)
		draw_line(Vector2(15, -74 + bob), Vector2(25, -90 + bob),
				Color(0.85, 0.90, 1.0, 0.98), 7.0, true)


## Magenta ring + portal swirl over the blinker so the one that
## appears behind you reads before it ever channels.
class BlinkerMark:
	extends Node2D
	var _time: float = 0.0
	func _ready() -> void:
		z_index = 3
	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()
	func _draw() -> void:
		var pulse: float = 0.5 + 0.5 * sin(_time * 7.0)
		var ring := PackedVector2Array()
		for i: int in 33:
			var a: float = TAU * float(i) / 32.0
			ring.append(Vector2(cos(a) * 50.0,
					36.0 + sin(a) * 16.0))
		draw_polyline(ring, Color(1.0, 0.45, 0.85,
				0.55 + 0.40 * pulse), 6.0, true)
		var bob: float = sin(_time * 5.0) * 4.0
		for k: int in 3:
			var swirl_r: float = 12.0 + 9.0 * float(k)
			var start_a: float = _time * 6.0 + float(k) * 2.1
			draw_arc(Vector2(0, -82.0 + bob), swirl_r, start_a,
					start_a + PI * 1.25, 24,
					Color(1.0, 0.55, 0.90, 0.95), 6.0, true)


## Gold ring + coin over the thief so the one that robs you
## reads before it ever reaches your pocket. The coin spins
## faster while it flees with your money.
class ThiefMark:
	extends Node2D
	var _time: float = 0.0
	var fleeing: bool = false
	func _ready() -> void:
		z_index = 3
	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()
	func _draw() -> void:
		var pulse: float = 0.5 + 0.5 * sin(_time * 7.0)
		var ring := PackedVector2Array()
		for i: int in 33:
			var a: float = TAU * float(i) / 32.0
			ring.append(Vector2(cos(a) * 50.0,
					36.0 + sin(a) * 16.0))
		draw_polyline(ring, Color(1.0, 0.80, 0.25,
				0.55 + 0.40 * pulse), 6.0, true)
		var bob: float = sin(_time * (9.0 if fleeing else 5.0)) * 4.0
		var spin: float = absf(cos(_time * (10.0 if fleeing else 4.0)))
		var coin_r: float = 15.0
		var coin := PackedVector2Array()
		for i: int in 25:
			var a: float = TAU * float(i) / 24.0
			coin.append(Vector2(cos(a) * coin_r * maxf(spin, 0.18),
					-64.0 + bob + sin(a) * coin_r))
		draw_colored_polygon(coin, Color(1.0, 0.82, 0.28, 0.98))
		draw_polyline(coin, Color(0.72, 0.50, 0.10, 0.98), 4.0, true)
		if spin > 0.45:
			draw_line(Vector2(0, -74.0 + bob), Vector2(0, -54.0 + bob),
					Color(0.72, 0.50, 0.10, 0.95), 4.0, true)


## Crimson ring + bomb over the planter so the one that mines
## your next step reads before it ever channels. The fuse spark
## sputters faster while it channels.
class PlanterMark:
	extends Node2D
	var _time: float = 0.0
	func _ready() -> void:
		z_index = 3
	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()
	func _draw() -> void:
		var pulse: float = 0.5 + 0.5 * sin(_time * 7.0)
		var ring := PackedVector2Array()
		for i: int in 33:
			var a: float = TAU * float(i) / 32.0
			ring.append(Vector2(cos(a) * 50.0,
					36.0 + sin(a) * 16.0))
		draw_polyline(ring, Color(1.0, 0.42, 0.28,
				0.55 + 0.40 * pulse), 6.0, true)
		var bob: float = sin(_time * 5.0) * 4.0
		var c := Vector2(0, -72.0 + bob)
		draw_circle(c, 20.0, Color(0.13, 0.13, 0.18, 0.98))
		draw_arc(c, 20.0, 0.0, TAU, 32,
				Color(0.85, 0.30, 0.22, 0.95), 4.0, true)
		draw_circle(c + Vector2(-6, -6), 5.0,
				Color(0.75, 0.78, 0.88, 0.9))
		draw_rect(Rect2(c + Vector2(-4, -24), Vector2(8, 8)),
				Color(0.45, 0.32, 0.16, 0.98))
		var spark: float = 3.0 + 3.0 * absf(sin(_time * 13.0))
		draw_circle(c + Vector2(7, -27), spark,
				Color(1.0, 0.80, 0.30, 0.95))


## Ice ring + snowflake over the freezer so the one that freezes
## the whole street reads before it ever channels.
class FreezerMark:
	extends Node2D
	var _time: float = 0.0
	func _ready() -> void:
		z_index = 3
	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()
	func _draw() -> void:
		var pulse: float = 0.5 + 0.5 * sin(_time * 7.0)
		var ring := PackedVector2Array()
		for i: int in 33:
			var a: float = TAU * float(i) / 32.0
			ring.append(Vector2(cos(a) * 50.0,
					36.0 + sin(a) * 16.0))
		draw_polyline(ring, Color(0.55, 0.92, 1.0,
				0.55 + 0.40 * pulse), 6.0, true)
		var bob: float = sin(_time * 5.0) * 4.0
		var c := Vector2(0, -74.0 + bob)
		for k: int in 6:
			var a: float = _time * 1.8 + TAU * float(k) / 6.0
			var dir := Vector2(cos(a), sin(a))
			draw_line(c - dir * 21.0, c + dir * 21.0,
					Color(0.05, 0.30, 0.55, 0.95), 10.0, true)
			draw_line(c - dir * 20.0, c + dir * 20.0,
					Color(0.85, 0.97, 1.0, 0.98), 6.0, true)
			var side := Vector2(-dir.y, dir.x)
			draw_line(c + dir * 20.0,
					c + dir * 9.0 + side * 8.0,
					Color(0.85, 0.97, 1.0, 0.98), 5.0, true)
			draw_line(c + dir * 20.0,
					c + dir * 9.0 - side * 8.0,
					Color(0.85, 0.97, 1.0, 0.98), 5.0, true)
		draw_circle(c, 6.0, Color(0.55, 0.92, 1.0, 0.98))


## Ice shell over a frozen zombie: a translucent block with
## cracks, so a statue reads as frozen (and shatter-weak) at a
## glance on host and clients alike.
class FrostShell:
	extends Node2D
	var _time: float = 0.0
	func _ready() -> void:
		z_index = 4
	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()
	func _draw() -> void:
		var pulse: float = 0.5 + 0.5 * sin(_time * 9.0)
		var block := PackedVector2Array([
			Vector2(-34, 38), Vector2(-40, -30), Vector2(-18, -58),
			Vector2(16, -64), Vector2(38, -34), Vector2(34, 38)])
		draw_colored_polygon(block,
				Color(0.62, 0.90, 1.0, 0.34 + 0.10 * pulse))
		draw_polyline(block + PackedVector2Array([block[0]]),
				Color(0.85, 0.97, 1.0, 0.95), 5.0, true)
		draw_line(Vector2(-18, -58), Vector2(-4, -18),
				Color(0.92, 0.99, 1.0, 0.9), 4.0, true)
		draw_line(Vector2(-4, -18), Vector2(14, -40),
				Color(0.92, 0.99, 1.0, 0.9), 4.0, true)
		draw_line(Vector2(-4, -18), Vector2(2, 22),
				Color(0.92, 0.99, 1.0, 0.9), 4.0, true)
		draw_line(Vector2(-30, 6), Vector2(-4, -2),
				Color(0.92, 0.99, 1.0, 0.8), 4.0, true)


## Acid ring + droplet over the lobber so the artillery reads
## before it ever channels. The droplet swells and drips.
class LobberMark:
	extends Node2D
	var _time: float = 0.0
	func _ready() -> void:
		z_index = 3
	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()
	func _draw() -> void:
		var pulse: float = 0.5 + 0.5 * sin(_time * 7.0)
		var ring := PackedVector2Array()
		for i: int in 33:
			var a: float = TAU * float(i) / 32.0
			ring.append(Vector2(cos(a) * 50.0,
					36.0 + sin(a) * 16.0))
		draw_polyline(ring, Color(0.62, 1.0, 0.25,
				0.55 + 0.40 * pulse), 6.0, true)
		var bob: float = sin(_time * 5.0) * 4.0
		var c := Vector2(0, -66.0 + bob)
		var drop := PackedVector2Array([
				c + Vector2(0, -26),
				c + Vector2(15, 2), c + Vector2(11, 16),
				c + Vector2(-11, 16), c + Vector2(-15, 2)])
		draw_colored_polygon(drop, Color(0.55, 0.95, 0.20, 0.98))
		draw_polyline(drop + PackedVector2Array([drop[0]]),
				Color(0.08, 0.32, 0.04, 0.98), 4.0, true)
		draw_circle(c + Vector2(-5, 6), 4.5,
				Color(0.92, 1.0, 0.75, 0.95))
		var drip_y: float = fmod(_time * 90.0, 34.0)
		draw_circle(c + Vector2(0, 20.0 + drip_y),
				3.5 * (1.0 - drip_y / 40.0),
				Color(0.62, 1.0, 0.25, 0.9))


## Bolt mark over the shocker so the storm reads at a glance.
class ShockerMark:
	extends Node2D
	var _time: float = 0.0
	func _ready() -> void:
		z_index = 3
	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()
	func _draw() -> void:
		var pulse: float = 0.5 + 0.5 * sin(_time * 9.0)
		var ring := PackedVector2Array()
		for i: int in 33:
			var a: float = TAU * float(i) / 32.0
			ring.append(Vector2(cos(a) * 50.0,
					36.0 + sin(a) * 16.0))
		draw_polyline(ring, Color(0.55, 0.70, 1.0,
				0.55 + 0.40 * pulse), 6.0, true)
		var bob: float = sin(_time * 6.0) * 4.0
		var c := Vector2(0, -72.0 + bob)
		var bolt := PackedVector2Array([
			c + Vector2(8, -30), c + Vector2(-14, 4),
			c + Vector2(-1, 4), c + Vector2(-9, 30),
			c + Vector2(15, -6), c + Vector2(2, -6)])
		draw_colored_polygon(bolt, Color(1.0, 0.88, 0.25, 0.98))
		draw_polyline(bolt + PackedVector2Array([bolt[0]]),
				Color(0.35, 0.20, 0.02, 0.98), 4.0, true)


## Spiral mark over the vortex so the whirlpool reads at a glance.
class VortexMark:
	extends Node2D
	var _time: float = 0.0
	func _ready() -> void:
		z_index = 3
	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()
	func _draw() -> void:
		var pulse: float = 0.5 + 0.5 * sin(_time * 9.0)
		var ring := PackedVector2Array()
		for i: int in 33:
			var a: float = TAU * float(i) / 32.0
			ring.append(Vector2(cos(a) * 50.0,
					36.0 + sin(a) * 16.0))
		draw_polyline(ring, Color(0.45, 0.95, 0.90,
				0.55 + 0.40 * pulse), 6.0, true)
		var bob: float = sin(_time * 6.0) * 4.0
		var c := Vector2(0, -72.0 + bob)
		for k: int in 3:
			var arm := PackedVector2Array()
			for step: int in 11:
				var t: float = float(step) / 10.0
				var a: float = _time * 5.0 + TAU * float(k) / 3.0 + t * 2.6
				arm.append(c + Vector2(cos(a), sin(a)) * (30.0 - 22.0 * t))
			draw_polyline(arm, Color(0.10, 0.35, 0.35, 0.95), 8.0, true)
			draw_polyline(arm, Color(0.80, 1.0, 0.95, 0.98), 4.5, true)


## Flame mark over the ember so the fire reads at a glance.
class EmberMark:
	extends Node2D
	var _time: float = 0.0
	func _ready() -> void:
		z_index = 3
	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()
	func _draw() -> void:
		var pulse: float = 0.5 + 0.5 * sin(_time * 9.0)
		var ring := PackedVector2Array()
		for i: int in 33:
			var a: float = TAU * float(i) / 32.0
			ring.append(Vector2(cos(a) * 50.0,
					36.0 + sin(a) * 16.0))
		draw_polyline(ring, Color(1.0, 0.55, 0.15,
				0.55 + 0.40 * pulse), 6.0, true)
		var bob: float = sin(_time * 6.0) * 4.0
		var c := Vector2(0, -74.0 + bob)
		var sway: float = sin(_time * 7.0) * 5.0
		var outer := PackedVector2Array([
			c + Vector2(-17, 20), c + Vector2(-19, -2),
			c + Vector2(-8, -14), c + Vector2(sway, -38),
			c + Vector2(9, -12), c + Vector2(18, 0),
			c + Vector2(16, 20)])
		draw_colored_polygon(outer, Color(0.35, 0.12, 0.02, 0.95))
		var mid := PackedVector2Array([
			c + Vector2(-12, 18), c + Vector2(-13, 0),
			c + Vector2(-5, -10), c + Vector2(sway * 0.7, -28),
			c + Vector2(7, -8), c + Vector2(12, 2),
			c + Vector2(11, 18)])
		draw_colored_polygon(mid, Color(1.0, 0.50, 0.12, 0.98))
		var inner := PackedVector2Array([
			c + Vector2(-6, 17), c + Vector2(-6, 4),
			c + Vector2(sway * 0.4, -14), c + Vector2(6, 5),
			c + Vector2(6, 17)])
		draw_colored_polygon(inner, Color(1.0, 0.85, 0.35, 0.98))


## Burning shell on a zombie the ember fire caught: flickering
## flame tongues around the body. Host ticks the burn; clients
## mirror the shell through show_burn.
class BurnShell:
	extends Node2D
	var _time: float = 0.0
	func _ready() -> void:
		z_index = 4
	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()
	func _draw() -> void:
		for k: int in 5:
			var x: float = -30.0 + 15.0 * float(k)
			var flick: float = 30.0 + 18.0 * sin(_time * 13.0 + float(k) * 2.1)
			var sway: float = sin(_time * 9.0 + float(k)) * 6.0
			var tongue := PackedVector2Array([
				Vector2(x - 10, 34), Vector2(x + sway, 34 - flick - 26.0),
				Vector2(x + 10, 34)])
			draw_colored_polygon(tongue, Color(1.0, 0.48, 0.10, 0.80))
			var inner := PackedVector2Array([
				Vector2(x - 5, 34), Vector2(x + sway * 0.6, 34 - flick * 0.6 - 12.0),
				Vector2(x + 5, 34)])
			draw_colored_polygon(inner, Color(1.0, 0.85, 0.35, 0.90))


## Chain-lightning arcs of one shocker nova: a free-standing
## visual that fades fast; the host owns damage and stun.
class ShockArcs:
	extends Node2D
	var targets: Array[Vector2] = []
	var _left: float = 0.38
	func _ready() -> void:
		z_index = 6
	func _process(delta: float) -> void:
		_left -= delta
		if _left <= 0.0:
			queue_free()
			return
		queue_redraw()
	func _draw() -> void:
		var alpha: float = clampf(_left / 0.38, 0.0, 1.0)
		draw_circle(Vector2.ZERO, 46.0,
				Color(0.65, 0.80, 1.0, 0.35 * alpha))
		for target: Vector2 in targets:
			var points := PackedVector2Array([Vector2(0, -40)])
			for step: int in range(1, 6):
				var t: float = float(step) / 6.0
				var jitter := Vector2(
						sin(float(step) * 12.9 + target.x) * 26.0,
						cos(float(step) * 7.7 + target.y) * 26.0)
				points.append(Vector2(0, -40).lerp(
						target + Vector2(0, -34), t) + jitter)
			points.append(target + Vector2(0, -34))
			draw_polyline(points, Color(0.20, 0.30, 0.85, 0.85 * alpha),
					9.0, true)
			draw_polyline(points, Color(1.0, 0.94, 0.45, 0.98 * alpha),
					5.0, true)


## The lobbed acid glob and the pool it leaves: a free-standing
## node, so it lands and melts on even if the lobber dies.
## Host/single copies splash and tick damage; client copies
## are visual only (the host owns the melt and its kills).
## The ring IS the pool radius -- no guessing the safe edge.
class AcidMortar:
	extends Node2D
	var from_offset: Vector2 = Vector2.ZERO
	var flight_left: float = 0.75
	var flight_total: float = 0.75
	var pool_left: float = 4.0
	var pool_total: float = 4.0
	var radius: float = 150.0
	var hero_damage: float = 12.0
	var damaging: bool = false
	var _time: float = 0.0
	var _landed: bool = false
	var _tick_left: float = 0.5
	var _hero_hit: bool = false
	var _pack_kills: int = 0
	var _secret_sent: bool = false
	func _ready() -> void:
		z_index = -1
	func _process(delta: float) -> void:
		_time += delta
		if not _landed:
			flight_left -= delta
			if flight_left <= 0.0:
				_land()
		else:
			pool_left -= delta
			if damaging:
				_tick_left -= delta
				if _tick_left <= 0.0:
					_tick_left += GameZombie.LOB_POOL_TICK
					_pool_tick()
			if pool_left <= 0.0:
				if damaging:
					Analytics.track("elite_event",
							{"elite": "lobber",
							"outcome": "hero_hit" if _hero_hit
									else ("pack_melt"
											if _pack_kills > 0
											else "dodged")})
				queue_free()
				return
		queue_redraw()
	func _draw() -> void:
		var pulse: float = 0.5 + 0.5 * sin(_time * 9.0)
		if not _landed:
			var frac: float = clampf(
					1.0 - flight_left / flight_total, 0.0, 1.0)
			draw_circle(Vector2.ZERO, radius,
					Color(0.45, 0.95, 0.20, 0.10 + 0.08 * pulse))
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 64,
					Color(0.62, 1.0, 0.25, 0.75 + 0.25 * pulse),
					7.0, true)
			draw_arc(Vector2.ZERO, radius * frac, 0.0, TAU, 56,
					Color(0.90, 1.0, 0.55, 0.9), 5.0, true)
			var glob: Vector2 = from_offset * (1.0 - frac) \
					+ Vector2(0, -sin(frac * PI) * 150.0 - 30.0)
			var r: float = lerpf(16.0, 30.0, frac)
			draw_circle(glob, r, Color(0.55, 0.95, 0.20, 0.98))
			draw_arc(glob, r, 0.0, TAU, 32,
					Color(0.08, 0.32, 0.04, 0.95), 4.0, true)
			draw_circle(glob + Vector2(-r * 0.35, -r * 0.35),
					r * 0.28, Color(0.92, 1.0, 0.75, 0.95))
			return
		var fade: float = clampf(pool_left / 0.8, 0.0, 1.0)
		draw_circle(Vector2.ZERO, radius,
				Color(0.45, 0.95, 0.20, (0.20 + 0.06 * pulse) * fade))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 64,
				Color(0.62, 1.0, 0.25, 0.85 * fade), 7.0, true)
		draw_arc(Vector2.ZERO, radius * clampf(
				pool_left / pool_total, 0.0, 1.0), 0.0, TAU, 56,
				Color(0.90, 1.0, 0.55, 0.85 * fade), 5.0, true)
		for i: int in 14:
			var seed_a: float = float(i) * 2.39996
			var seed_r: float = radius * 0.82 * sqrt(
					fmod(float(i) * 0.61803, 1.0))
			var at := Vector2(cos(seed_a) * seed_r,
					sin(seed_a) * seed_r * 0.92)
			var bubble: float = 4.0 + 5.0 * absf(sin(
					_time * 3.2 + float(i) * 1.7))
			draw_arc(at, bubble, 0.0, TAU, 20,
					Color(0.85, 1.0, 0.55, 0.75 * fade), 3.5, true)
	func _land() -> void:
		_landed = true
		UISoundManager.play_ui_sound("lobber_splash.wav")
		if not damaging:
			return
		for node: Node in get_tree().get_nodes_in_group("player"):
			if not node is GamePlayer:
				continue
			var hero := node as GamePlayer
			if not hero.visible or hero.is_hidden \
					or hero.is_airborne or hero.hp <= 0.0:
				continue
			if hero.global_position.distance_to(global_position) \
					<= radius:
				_hero_hit = true
				hero.take_contact_damage(
						hero_damage * GameZombie.LOB_SPLASH_HERO_MULT,
						global_position, 380.0)
		_melt_pack(GameZombie.LOB_SPLASH_PACK_DAMAGE)
	func _pool_tick() -> void:
		for node: Node in get_tree().get_nodes_in_group("player"):
			if not node is GamePlayer:
				continue
			var hero := node as GamePlayer
			if not hero.visible or hero.is_hidden \
					or hero.is_airborne or hero.hp <= 0.0:
				continue
			if hero.global_position.distance_to(global_position) \
					<= radius:
				_hero_hit = true
				hero.take_contact_damage(
						hero_damage * GameZombie.LOB_POOL_HERO_MULT,
						global_position, 120.0)
		_melt_pack(GameZombie.LOB_POOL_PACK_DAMAGE)
	func _melt_pack(amount: float) -> void:
		for node: Node in get_tree().get_nodes_in_group("enemy"):
			if not node is GameZombie:
				continue
			var other := node as GameZombie
			if other.dead or other.is_caravan:
				continue
			if other.global_position.distance_to(global_position) \
					<= radius:
				var dmg: float = amount
				if other.is_boss or other.is_exploder \
						or other.is_shieldbearer \
						or other.is_splitter or other.is_charger \
						or other.is_mender or other.is_burrower \
						or other.is_leaper or other.is_hooker \
						or other.is_blinker or other.is_thief \
						or other.is_planter or other.is_freezer \
						or other.is_lobber or other.is_shocker or other.is_vortex or other.is_ember:
					dmg *= 0.5
				other.take_damage(dmg, global_position, 60.0)
				if other.dead:
					_pack_kills += 1
		if _pack_kills >= GameZombie.LOB_SECRET_PACK_KILLS \
				and not _secret_sent:
			_secret_sent = true
			var game: Node = get_tree().current_scene
			if game != null and game.has_method("note_acid_bath"):
				game.call("note_acid_bath")


## Expanding blast ring left where a planter bomb went off.
class BlastFlash:
	extends Node2D
	var radius: float = 150.0
	var _age: float = 0.0
	func _ready() -> void:
		z_index = 4
	func _process(delta: float) -> void:
		_age += delta
		queue_redraw()
		if _age >= 0.30:
			queue_free()
	func _draw() -> void:
		var frac: float = clampf(_age / 0.30, 0.0, 1.0)
		var r: float = lerpf(30.0, radius * 1.15, frac)
		draw_circle(Vector2.ZERO, r,
				Color(1.0, 0.55, 0.25, 0.35 * (1.0 - frac)))
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 64,
				Color(1.0, 0.75, 0.35, 0.9 * (1.0 - frac)), 10.0, true)


## The planted bomb itself: a free-standing node, so it ticks on
## even if the planter dies. The ring IS the blast radius and
## the shrinking inner ring is the fuse clock -- no guessing the
## safe edge. Host/single bombs damage; client copies are visual
## only (the host owns the blast and its kills).
class PlanterBomb:
	extends Node2D
	var fuse_left: float = 1.4
	var fuse_total: float = 1.4
	var radius: float = 150.0
	var hero_damage: float = 14.0
	var damaging: bool = false
	var _time: float = 0.0
	var _beeped: int = 0
	var _exploded: bool = false
	func _ready() -> void:
		z_index = -1
	func _process(delta: float) -> void:
		if _exploded:
			return
		_time += delta
		fuse_left -= delta
		var beeps_due: int = int((1.0 - fuse_left / fuse_total) * 5.0)
		if beeps_due > _beeped:
			_beeped = beeps_due
			UISoundManager.play_ui_sound("planter_fuse.wav")
		queue_redraw()
		if fuse_left <= 0.0:
			_explode()
	func _draw() -> void:
		var pulse: float = 0.5 + 0.5 * sin(_time * 18.0)
		var frac: float = clampf(fuse_left / fuse_total, 0.0, 1.0)
		draw_circle(Vector2.ZERO, radius,
				Color(0.95, 0.30, 0.20, 0.12 + 0.10 * pulse))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 64,
				Color(1.0, 0.40, 0.25, 0.75 + 0.25 * pulse), 7.0, true)
		draw_arc(Vector2.ZERO, radius * frac, 0.0, TAU, 56,
				Color(1.0, 0.80, 0.40, 0.9), 5.0, true)
		var c := Vector2(0, -14)
		var squash: float = 1.0 + 0.10 * sin(_time * 18.0)
		draw_circle(c, 27.0 * squash, Color(0.13, 0.13, 0.18, 0.98))
		draw_arc(c, 27.0 * squash, 0.0, TAU, 36,
				Color(0.85, 0.30, 0.22, 0.95), 4.0, true)
		draw_circle(c + Vector2(-7, -7), 6.0,
				Color(0.75, 0.78, 0.88, 0.9))
		draw_rect(Rect2(c + Vector2(-4, -28), Vector2(8, 9)),
				Color(0.45, 0.32, 0.16, 0.98))
		var spark: float = 3.0 + 4.0 * absf(sin(_time * 21.0))
		draw_circle(c + Vector2(8, -31), spark,
				Color(1.0, 0.80, 0.30, 0.95))
	func _explode() -> void:
		_exploded = true
		UISoundManager.play_ui_sound("planter_boom.wav")
		if damaging:
			var hero_hit: bool = false
			for node: Node in get_tree().get_nodes_in_group("player"):
				if not node is GamePlayer:
					continue
				var hero := node as GamePlayer
				if not hero.visible or hero.is_hidden \
						or hero.is_airborne or hero.hp <= 0.0:
					continue
				if hero.global_position.distance_to(global_position) \
						<= radius:
					hero_hit = true
					hero.take_contact_damage(hero_damage,
							global_position, 460.0)
			var pack_kills: int = 0
			for node: Node in get_tree().get_nodes_in_group("enemy"):
				if not node is GameZombie:
					continue
				var other := node as GameZombie
				if other.dead or other.is_caravan:
					continue
				if other.global_position.distance_to(global_position) \
						<= radius:
					var dmg: float = GameZombie.PLANT_PACK_DAMAGE
					if other.is_boss or other.is_exploder \
							or other.is_shieldbearer \
							or other.is_splitter or other.is_charger \
							or other.is_mender or other.is_burrower \
							or other.is_leaper or other.is_hooker \
							or other.is_blinker or other.is_thief \
							or other.is_planter or other.is_freezer or other.is_lobber or other.is_shocker or other.is_vortex or other.is_ember:
						dmg *= 0.5
					other.take_damage(dmg, global_position, 420.0)
					if other.dead:
						pack_kills += 1
			Analytics.track("elite_event", {"elite": "planter",
					"outcome": "hero_hit" if hero_hit \
						else ("pack_blast" if pack_kills > 0
							else "dodged")})
			if pack_kills >= GameZombie.PLANT_SECRET_PACK_KILLS:
				var game: Node = get_tree().current_scene
				if game != null and game.has_method(
						"note_planter_friendly_fire"):
					game.call("note_planter_friendly_fire")
		# Blast flash: expanding ring, then gone.
		var flash := BlastFlash.new()
		flash.radius = radius
		flash.global_position = global_position
		get_parent().add_child(flash)
		visible = false
		queue_free()


## Acid drip from the mouth so the spitter reads as a different
## zombie at a glance, on top of its acid-green tint.
class SpitterMark:
	extends Node2D
	var _time: float = 0.0

	func _ready() -> void:
		z_index = 2

	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()

	func _draw() -> void:
		# Vector cheek circles read as glued-on balloons over the
		# pixel sprite (screenshot QA), so the mark is just the acid
		# drip from the mouth; tint + behaviour carry the identity.
		var drip_y: float = -6.0 + fmod(_time * 22.0, 14.0)
		draw_circle(Vector2(0, -13), 4.0, Color(0.486, 0.863, 0.337, 0.95))
		draw_circle(Vector2(0, drip_y), 2.8, Color(0.545, 0.89, 0.408, 0.75))


## Ember ring under the exploder so it reads as "that one is
## dangerous" from across the screen, before the fuse ever lights.
class ExploderMark:
	extends Node2D
	var _time: float = 0.0

	func _ready() -> void:
		z_index = -1

	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()

	func _draw() -> void:
		var pulse: float = 0.5 + 0.5 * sin(_time * 6.0)
		var points := PackedVector2Array()
		for i: int in 28:
			var a: float = TAU * float(i) / 28.0
			points.append(Vector2(cos(a) * 46.0, 52.0 + sin(a) * 13.0))
		draw_colored_polygon(points, Color(0.10, 0.05, 0.04, 0.30))
		var ring := PackedVector2Array()
		for i: int in 33:
			var a: float = TAU * float(i) / 32.0
			ring.append(Vector2(cos(a) * (48.0 + pulse * 5.0),
					52.0 + sin(a) * (14.0 + pulse * 2.0)))
		draw_polyline(ring, Color(0.95, 0.42, 0.20, 0.45 + 0.35 * pulse),
				5.0, true)
		for i: int in 5:
			var a: float = _time * 2.2 + TAU * float(i) / 5.0
			draw_circle(Vector2(cos(a) * 40.0, 52.0 + sin(a) * 11.0),
					3.2, Color(0.98, 0.72, 0.28, 0.85))


## Amber ring under an eclipse zombie: the tint alone drowns in the
## CanvasModulate darkness, the ring (drawn HDR-bright) punches
## through and reads as "this one runs faster in the dark".
class EclipseMark:
	extends Node2D
	var _time: float = 0.0

	func _ready() -> void:
		z_index = -1

	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()

	func _draw() -> void:
		var pulse: float = 0.5 + 0.5 * sin(_time * 6.0)
		var ring := PackedVector2Array()
		for i: int in 33:
			var a: float = TAU * float(i) / 32.0
			ring.append(Vector2(cos(a) * (38.0 + pulse * 4.0),
					34.0 + sin(a) * (10.5 + pulse * 1.5)))
		draw_polyline(ring, Color(2.4, 1.45, 0.35, 0.45 + 0.35 * pulse),
				5.0, true)


## Gold ring + orbiting coin glints under the loot caravan, so the
## fleeing prize reads across the screen before the tip explains it.
class CaravanMark:
	extends Node2D
	var _time: float = 0.0

	## Share of the Golden Catch window still open (1 at spawn,
	## 0 once it closes). Age-based, so clients draw the same arc
	## without extra sync, like the supply-drop gold ring.
	func secret_left() -> float:
		return clampf((CARAVAN_SECRET_WINDOW_SECONDS - _time)
				/ CARAVAN_SECRET_WINDOW_SECONDS, 0.0, 1.0)

	func _ready() -> void:
		z_index = -1

	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()

	func _draw() -> void:
		var pulse: float = 0.5 + 0.5 * sin(_time * 7.0)
		var points := PackedVector2Array()
		for i: int in 28:
			var a: float = TAU * float(i) / 28.0
			points.append(Vector2(cos(a) * 46.0, 52.0 + sin(a) * 13.0))
		draw_colored_polygon(points, Color(0.12, 0.08, 0.02, 0.30))
		var ring := PackedVector2Array()
		for i: int in 33:
			var a: float = TAU * float(i) / 32.0
			ring.append(Vector2(cos(a) * (48.0 + pulse * 6.0),
					52.0 + sin(a) * (14.0 + pulse * 2.0)))
		draw_polyline(ring, Color(0.98, 0.78, 0.30, 0.55 + 0.40 * pulse),
				6.0, true)
		# Golden Catch arc: while it lasts, a fast catch is a secret.
		var left: float = secret_left()
		if left > 0.0:
			var arc := PackedVector2Array()
			var steps: int = maxi(2, int(40.0 * left))
			for i: int in range(steps + 1):
				var a: float = -PI / 2.0 + TAU * left * float(i) / float(steps)
				arc.append(Vector2(cos(a) * 64.0, 52.0 + sin(a) * 21.0))
			draw_polyline(arc, Color(2.3, 1.55, 0.30, 0.75 + 0.25 * pulse),
					8.0, true)
		for i: int in 6:
			var a: float = _time * 3.0 + TAU * float(i) / 6.0
			var at := Vector2(cos(a) * 44.0, 52.0 + sin(a) * 12.0)
			draw_circle(at, 5.0, Color(0.95, 0.75, 0.39, 0.95))
			draw_arc(at, 5.0, 0.0, TAU, 12, Color(0.72, 0.49, 0.16, 0.95),
					2.0, true)


## Slate ring + the exact shield cone on the ground, so the flank
## the player must take is drawn, not guessed. Sparks burst on the
## shield face when a bullet clanks off.
class ShieldMark:
	extends Node2D
	var facing_angle: float = 0.0
	var shield_up: bool = true
	var spark_timer: float = 0.0
	var _time: float = 0.0

	func _ready() -> void:
		z_index = -1

	func _process(delta: float) -> void:
		_time += delta
		spark_timer = maxf(0.0, spark_timer - delta)
		queue_redraw()

	func _draw() -> void:
		var pulse: float = 0.5 + 0.5 * sin(_time * 5.0)
		var points := PackedVector2Array()
		for i: int in 28:
			var a: float = TAU * float(i) / 28.0
			points.append(Vector2(cos(a) * 46.0, 52.0 + sin(a) * 12.0))
		draw_colored_polygon(points, Color(0.05, 0.07, 0.10, 0.30))
		var ring := PackedVector2Array()
		for i: int in 33:
			var a: float = TAU * float(i) / 32.0
			ring.append(Vector2(cos(a) * (48.0 + pulse * 4.0),
					52.0 + sin(a) * (13.0 + pulse * 2.0)))
		draw_polyline(ring, Color(0.62, 0.72, 0.84, 0.45 + 0.30 * pulse),
				5.0, true)
		if not shield_up:
			return
		# The blocked cone: half-angle acos(SHIELD_BLOCK_DOT).
		var half: float = acos(GameZombie.SHIELD_BLOCK_DOT)
		var fan := PackedVector2Array([Vector2(0, 34)])
		for i: int in 17:
			var a: float = facing_angle - half + 2.0 * half * float(i) / 16.0
			fan.append(Vector2(cos(a) * 62.0, 34.0 + sin(a) * 40.0))
		draw_colored_polygon(fan, Color(0.62, 0.72, 0.84, 0.22))
		var edge := PackedVector2Array()
		for i: int in 17:
			var a: float = facing_angle - half + 2.0 * half * float(i) / 16.0
			edge.append(Vector2(cos(a) * 62.0, 34.0 + sin(a) * 40.0))
		draw_polyline(edge, Color(0.78, 0.86, 0.96, 0.80), 5.0, true)
		if spark_timer > 0.0:
			var centre: Vector2 = Vector2(cos(facing_angle),
					sin(facing_angle)) * 36.0 + Vector2(0, 2)
			for i: int in 6:
				var a: float = facing_angle + (float(i) - 2.5) * 0.45
				var dir := Vector2(cos(a), sin(a))
				draw_line(centre + dir * 8.0,
						centre + dir * (26.0 + spark_timer * 60.0),
						Color(1.0, 0.85, 0.45, spark_timer * 5.0), 4.0, true)


## Violet ring under a splitter (or its mini): three dots orbit
## the ring, one per mini waiting inside, so the burst is promised
## on the ground before the zombie ever dies. Minis get the same
## ring smaller, with no dots -- nothing left inside them.
class SplitterMark:
	extends Node2D
	var mini: bool = false
	var _time: float = 0.0

	func _ready() -> void:
		z_index = -1

	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()

	func _draw() -> void:
		var pulse: float = 0.5 + 0.5 * sin(_time * 6.5)
		var radius: float = 30.0 if mini else 50.0
		var ground_y: float = 16.0 if mini else 30.0
		var points := PackedVector2Array()
		for i: int in 28:
			var a: float = TAU * float(i) / 28.0
			points.append(Vector2(cos(a) * radius,
					ground_y + sin(a) * radius * 0.28))
		draw_colored_polygon(points, Color(0.09, 0.04, 0.13, 0.30))
		var ring := PackedVector2Array()
		for i: int in 33:
			var a: float = TAU * float(i) / 32.0
			ring.append(Vector2(cos(a) * (radius + 2.0 + pulse * 5.0),
					ground_y + sin(a) * (radius * 0.28 + pulse * 2.0)))
		draw_polyline(ring, Color(0.78, 0.42, 1.0, 0.50 + 0.35 * pulse),
				5.0, true)
		if mini:
			return
		for i: int in GameZombie.SPLIT_MINI_COUNT:
			var a: float = _time * 2.6 + TAU * float(i) \
					/ float(GameZombie.SPLIT_MINI_COUNT)
			var at := Vector2(cos(a) * (radius - 6.0),
					ground_y + sin(a) * (radius * 0.28 - 2.0))
			draw_circle(at, 7.0, Color(0.72, 0.38, 0.98, 0.95))
			draw_arc(at, 7.0, 0.0, TAU, 16,
					Color(0.30, 0.12, 0.48, 0.95), 2.5, true)
			draw_circle(at + Vector2(-2.0, -2.0), 2.2,
					Color(0.95, 0.85, 1.0, 0.9))


## Acid glob spat by the spitter: fast, swept collision so it cannot
## tunnel through the hero, walls block it, and wherever it splats
## it leaves an acid puddle. Damage is host/single only; clients
## spawn the same visual from an RPC and splat it locally.
class AcidGlob:
	extends Node2D
	var velocity: Vector2 = Vector2.ZERO
	var damage: float = 8.0
	var authoritative: bool = false
	var _traveled: float = 0.0
	var _age: float = 0.0

	func _ready() -> void:
		z_index = 6
		add_to_group("acid_glob")

	func _physics_process(delta: float) -> void:
		_age += delta
		var from_pos: Vector2 = global_position
		var to_pos: Vector2 = from_pos + velocity * delta
		# Walls block the glob: splat on the wall face.
		var query := PhysicsRayQueryParameters2D.create(from_pos, to_pos, 1)
		query.collide_with_bodies = true
		query.collide_with_areas = false
		var wall_hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
		if not wall_hit.is_empty():
			global_position = Vector2(wall_hit.get("position", to_pos)) - velocity.normalized() * 10.0
			_splat(null)
			return
		for node: Node in get_tree().get_nodes_in_group("player"):
			if not node is GamePlayer:
				continue
			var hero := node as GamePlayer
			if not hero.visible or hero.is_hidden or hero.is_airborne or hero.hp <= 0.0:
				continue
			if _segment_distance(hero.global_position, from_pos, to_pos) <= 42.0:
				global_position = hero.global_position
				_splat(hero)
				return
		global_position = to_pos
		_traveled += velocity.length() * delta
		if _traveled >= 760.0:
			_splat(null)
			return
		queue_redraw()

	static func _segment_distance(point: Vector2, a: Vector2, b: Vector2) -> float:
		var ab: Vector2 = b - a
		var length_sq: float = ab.length_squared()
		if length_sq <= 0.001:
			return point.distance_to(a)
		var t: float = clampf((point - a).dot(ab) / length_sq, 0.0, 1.0)
		return point.distance_to(a + ab * t)

	func _draw() -> void:
		var dir: Vector2 = velocity.normalized()
		for i: int in 4:
			var back: Vector2 = -dir * (18.0 + float(i) * 16.0)
			draw_circle(back, 15.0 - float(i) * 3.0,
					Color(0.486, 0.863, 0.337, 0.28 - 0.06 * float(i)))
		var wobble: float = 1.0 + 0.10 * sin(_age * 30.0)
		draw_circle(Vector2.ZERO, 22.0 * wobble, Color(0.514, 0.831, 0.231, 0.95))
		draw_circle(Vector2(-7, -8), 9.0, Color(0.71, 0.91, 0.51, 0.95))
		draw_circle(Vector2(8, 6), 5.0, Color(0.247, 0.533, 0.137, 0.9))

	func _splat(hero: GamePlayer) -> void:
		var parent: Node = get_parent()
		if parent != null:
			var puddle := AcidPuddle.new()
			puddle.damage = damage
			puddle.authoritative = authoritative
			parent.add_child(puddle)
			puddle.global_position = global_position
		UISoundManager.play_ui_sound("hit.wav")
		if authoritative and hero != null:
			# Dash i-frames make this a whiff: the glob still splats,
			# but the hero crosses the puddle unharmed.
			hero.take_contact_damage(damage,
					global_position - velocity.normalized() * 30.0, 170.0)
		queue_free()


## Acid puddle left by a splat: exact-radius boundary, 15% slow
## while standing in it (dash ignores slow), tick damage only after
## 0.5 s of exposure so crossing it is safe but camping is not.
## Slow applies locally on every peer; damage is host/single only.
class AcidPuddle:
	extends Node2D
	var damage: float = 8.0
	var authoritative: bool = false
	var _age: float = 0.0
	var _exposure: Dictionary = {}
	var _slowed: Dictionary = {}

	func _ready() -> void:
		z_index = -1
		add_to_group("acid_puddle")

	func _process(delta: float) -> void:
		_age += delta
		if _age >= 2.4:
			_clear_slows()
			queue_free()
			return
		_update_slows()
		queue_redraw()

	func _physics_process(delta: float) -> void:
		if not authoritative:
			return
		for node: Node in get_tree().get_nodes_in_group("player"):
			if not node is GamePlayer:
				continue
			var hero := node as GamePlayer
			var hero_id: int = hero.get_instance_id()
			if not _covers(hero) or not _is_primary_for(hero):
				_exposure.erase(hero_id)
				continue
			var exposed: float = float(_exposure.get(hero_id, 0.0)) + delta
			if exposed >= 0.5:
				exposed -= 0.5
				hero.take_contact_damage(maxf(1.0, damage * 0.22),
						global_position, 0.0)
			_exposure[hero_id] = exposed

	func _covers(hero: GamePlayer) -> bool:
		return hero.visible and not hero.is_hidden and not hero.is_airborne \
				and hero.hp > 0.0 \
				and hero.global_position.distance_to(global_position) <= 52.0

	## Overlapping puddles never stack ticks: the oldest one owns it.
	func _is_primary_for(hero: GamePlayer) -> bool:
		for node: Node in get_tree().get_nodes_in_group("acid_puddle"):
			if node == self or not node is AcidPuddle:
				continue
			var other := node as AcidPuddle
			if other.authoritative and other.get_instance_id() < get_instance_id() \
					and other._covers(hero):
				return false
		return true

	func _update_slows() -> void:
		var inside_now: Dictionary = {}
		for node: Node in get_tree().get_nodes_in_group("player"):
			if not node is GamePlayer:
				continue
			var hero := node as GamePlayer
			# Clients slow only their own hero (movement is local);
			# the host/single puddle slows every copy it owns.
			if not authoritative and not hero.is_local:
				continue
			if not _covers(hero):
				continue
			inside_now[hero.get_instance_id()] = hero
			if not _slowed.has(hero.get_instance_id()):
				_slowed[hero.get_instance_id()] = weakref(hero)
				hero.add_resin_slow(get_instance_id(), 0.85)
		for hero_id: int in _slowed.keys():
			if not inside_now.has(hero_id):
				_remove_slow(hero_id)

	func _remove_slow(hero_id: int) -> void:
		var ref: WeakRef = _slowed.get(hero_id)
		if ref != null:
			var hero: Object = ref.get_ref()
			if hero != null and is_instance_valid(hero) \
					and hero.has_method("remove_resin_slow"):
				hero.call("remove_resin_slow", get_instance_id())
		_slowed.erase(hero_id)

	func _clear_slows() -> void:
		for hero_id: int in _slowed.keys():
			_remove_slow(hero_id)

	func _exit_tree() -> void:
		_clear_slows()

	func _draw() -> void:
		var fade: float = clampf((2.4 - _age) / 0.5, 0.0, 1.0)
		var grow: float = clampf(_age / 0.18, 0.0, 1.0)
		var radius: float = 52.0 * lerpf(0.45, 1.0, grow)
		var points := PackedVector2Array()
		for i: int in 26:
			var a: float = TAU * float(i) / 26.0
			var r: float = radius * (0.90 + 0.10 * sin(float(i) * 2.7 + _age * 2.0))
			points.append(Vector2(cos(a) * r, sin(a) * r * 0.82))
		draw_colored_polygon(points, Color(0.486, 0.675, 0.149, 0.58 * fade))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 44,
				Color(0.584, 0.894, 0.427, 0.85 * fade), 4.0, true)
		for i: int in 5:
			var bubble_pos := Vector2(sin(float(i) * 2.4 + _age * 1.7) * radius * 0.55,
					cos(float(i) * 3.1) * radius * 0.38)
			var bubble_r: float = 4.0 + 2.5 * (0.5 + 0.5 * sin(_age * 6.0 + float(i) * 1.9))
			draw_circle(bubble_pos, bubble_r, Color(0.69, 0.906, 0.494, 0.75 * fade))


@export var speed: float = 80.0
@export var attack_range: float = 72.0
@export var attack_damage: float = 10.0
@export var attack_cooldown: float = 1.0
@export var zombie_id: String = ""

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var health: Node = $Health
@onready var navigation_agent: NavigationAgent2D = $NavigationAgent2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var network_position: Vector2 = Vector2.ZERO
var network_health: float = 30.0
var trajectory_pos: Vector2 = Vector2.ZERO
var trajectory_vel: Vector2 = Vector2.ZERO
var has_trajectory: bool = false
var hp: float = 30.0
var max_hp: float = 30.0
var network_alive: bool = true
var is_attacking: bool = false
var is_winding_up: bool = false
var is_runner: bool = false
var is_spitter: bool = false
var is_boss: bool = false
## Secret boss: the golden Chest Keeper (is_boss mechanics, gold
## look + loot sack + own name plate). See game.gd secret trigger.
var is_secret_boss: bool = false
var is_exploder: bool = false
var _exploder_mark: ExploderMark
var is_shieldbearer: bool = false
## Elite splitter + its minis. split_family_id ties a mini to the
## splitter it burst from ("" for everyone else); the game uses it
## for the family-reunion secret. Minis never split again.
var is_splitter: bool = false
var is_split_mini: bool = false
var split_family_id: String = ""
var _splitter_mark: SplitterMark
var is_charger: bool = false
var _charger_mark: ChargerMark
var is_mender: bool = false
var _mender_mark: MenderMark
var _mend_cooldown: float = 2.0
var is_burrower: bool = false
var _burrower_mark: BurrowerMark
var _burrow_cooldown: float = 2.4
var _burrow_timer: float = 0.0
var _burrow_direction: Vector2 = Vector2.RIGHT
var _burrow_flushed: bool = false
var _burrow_emerged_msec: int = -1000000
var is_leaper: bool = false
var _leaper_mark: LeaperMark
var _leap_cooldown: float = 2.6
var _leap_timer: float = 0.0
var _leap_from: Vector2 = Vector2.ZERO
var _leap_to: Vector2 = Vector2.ZERO
var _leap_air_time: float = 0.0
var is_hooker: bool = false
var _hooker_mark: HookerMark
var _hook_cooldown: float = 2.8
var is_blinker: bool = false
var _blinker_mark: BlinkerMark
var _blink_cooldown: float = 3.0
var _blink_appeared_msec: int = -1000000
var is_thief: bool = false
var _thief_mark: ThiefMark
var _thief_sack: Sprite2D
var _steal_cooldown: float = 2.0
var stolen_coins: int = 0
var _flee_timer: float = 0.0
var _steal_msec: int = -1000000
var is_planter: bool = false
var _planter_mark: PlanterMark
var _plant_cooldown: float = 3.2
var is_freezer: bool = false
var _freezer_mark: FreezerMark
var _frost_cooldown: float = 3.4
var is_lobber: bool = false
var _lobber_mark: LobberMark
var _lob_cooldown: float = 3.6
var is_shocker: bool = false
var _shocker_mark: ShockerMark
var _shock_cooldown: float = 3.8
var is_vortex: bool = false
var _vortex_mark: VortexMark
var _vortex_cooldown: float = 4.0
var is_ember: bool = false
var _ember_mark: EmberMark
var _ember_cooldown: float = 4.2
## Seconds of ember fire left on this zombie (visual shell;
## the ember's own loop owns the burn damage on the host).
var _burn_timer: float = 0.0
var _burn_shell: BurnShell
## Frozen solid by a freezer nova: seconds left as a statue.
## Host ticks the authoritative timer; clients mirror it for
## the ice shell through show_frost.
var _frost_timer: float = 0.0
var _frost_shell: FrostShell
var _charge_cooldown: float = 1.2
var _charge_timer: float = 0.0
var _charge_direction: Vector2 = Vector2.ZERO
var _charge_has_hit_hero: bool = false
var _charge_trampled: Dictionary = {}
var _charge_trample_kills: int = 0
var _charge_crashed: bool = false
var _split_birth_timer: float = 0.0
var _split_visual_time: float = 0.0
## Loot caravan (random match event): a golden zombie with a sack of
## coins that never attacks -- it flees the nearest hero, drops a coin
## trail, and escapes after CARAVAN_ESCAPE_SECONDS if not caught.
var is_caravan: bool = false
## Last-known hero spot (sight/gunfire memory) for map-placed
## zombies; wave zombies hunt directly and refresh it on sight.
var _known_hero_pos: Vector2 = Vector2.ZERO
var _known_hero_timer: float = 0.0
var _search_goal: Vector2 = Vector2.ZERO
var _search_timer: float = 0.0
var _home_pos: Vector2 = Vector2.ZERO
var _caravan_mark: CaravanMark
var _caravan_sack: Sprite2D
var _caravan_timer: float = CARAVAN_ESCAPE_SECONDS
var _caravan_coin_timer: float = CARAVAN_COIN_INTERVAL
var _shield_mark: ShieldMark
var _shield_sprite: Sprite2D
## Shield state: facing + remaining integrity replicate so clients
## draw the same cone, cracks and break. Host owns the damage math.
var shield_facing: Vector2 = Vector2.RIGHT
var shield_ratio: float = 1.0
var _shield_hp: float = SHIELD_MAX_HP
var _shield_broken: bool = false
var _shield_flash_timer: float = 0.0
var _shield_fall_started: bool = false
var _shield_visual_time: float = 0.0
## Eclipse event (game.gd): amber glow + faster feet while the sun
## is out. Set by the game on every zombie (spawn + start/end);
## clients get it from the mirrored eclipse timer, no extra sync.
var eclipse_active: bool = false
var _eclipse_mark: EclipseMark
const ECLIPSE_SPEED_MULT: float = 1.18
## Hard cap: a capped runner (165) must stay escapable in the dark.
const ECLIPSE_SPEED_CAP: float = 175.0
var _eclipse_visual_time: float = 0.0
var _exploded: bool = false
## Replicated dash-threat state so clients draw the same telegraph:
## which special attack is winding up, its locked aim and length.
var special_action_code: int = SPECIAL_NONE
var telegraph_direction: Vector2 = Vector2.ZERO
var telegraph_length: float = 0.0
var _lunge_cooldown: float = 0.8
var _spit_cooldown: float = 1.4
var _lunge_timer: float = 0.0
var _lunge_direction: Vector2 = Vector2.ZERO
var _lunge_has_hit: bool = false
var _leap_ghost_timer: float = 0.0
var _telegraph: AttackTelegraph
var _spitter_mark: SpitterMark
## Replicated so clients animate the bat / held stone too.
var boss_action_code: int = BOSS_ACTION_NONE
var boss_stone_damage: float = 18.0
var boss_enraged: bool = false
var _boss_shadow: BossShadow
var _boss_base_speed: float = 0.0
var _throw_cooldown: float = 1.2
var _boss_windup_duration: float = BOSS_BAT_WINDUP
## Wave zombies hunt across the whole map; map-placed zombies wait
## until a hero comes inside AGGRO_RADIUS or hurts them.
var hunts_always: bool = false
## Adaptive horde (owner idea 2026-12-24): this zombie acts on the
## hero's learned habits (scripts/adaptive_horde.gd). No extra speed
## or damage -- smarter ground only: head for the favorite zone /
## cut the route back, wait hidden in the favorite bush, lead
## telegraphed shots toward the habitual dash and predicted spot.
var is_adaptive: bool = false
var adaptive_goal: Vector2 = Vector2.ZERO
var has_adaptive_goal: bool = false
var adaptive_lead: Vector2 = Vector2.ZERO
var adaptive_habitual_velocity: Vector2 = Vector2.ZERO
var adaptive_keep_distance: bool = false
## Learned strafe rhythm (boss/spitter prediction): axis/sign/speed/
## period of the hero's left-right pacing and time to the next flip.
var adaptive_strafe: Dictionary = {}
## Bush ambush: 0 none, 1 walking to the bush, 2 hidden waiting,
## 3 revealing (rustle + alert, planted -- the fair warning).
var ambush_state: int = 0
var _ambush_wait_timer: float = 0.0
var _ambush_reveal_timer: float = 0.0
const AMBUSH_TRIGGER_RANGE: float = 300.0
const AMBUSH_REVEAL_SECONDS: float = 0.45
const AMBUSH_MAX_WAIT: float = 25.0
## Opening ring: zombies hold their ground while the FIGHT text is
## up, then close in as it fades (owner playtest: they attacked
## before the text had even disappeared).
var hold_seconds: float = 0.0
var facing_left: bool = false
var dead: bool = false
## Killed by the Battle Royale zone, not by a hero: no coin reward
## and no kill credit (owner fairness rule 2026-12-24).
var died_to_zone: bool = false
var _taking_zone_damage: bool = false
var _can_attack: bool = true
var knockback_velocity: Vector2 = Vector2.ZERO
var _resin_slows: Dictionary = {}
var _hurt_flash_timer: float = 0.0
## Echo Beacon stun: seconds left standing scrambled in place. Set by
## the host/single game; clients only mirror it for the visual.
var _echo_stun_timer: float = 0.0
var _echo_stun_elapsed: float = 0.0
var _echo_stun_label: Label = null
var _invuln_timer: float = 0.0
var _last_network_health: float = 30.0
var _noise_lures: Dictionary = {}
var _ai_moving: bool = false
var _nav_target_refresh_timer: float = 0.0
var _player_target_refresh_timer: float = 0.0
var _current_target: GamePlayer
var _alerted: bool = false
var _windup_interrupted: bool = false
var _windup_time: float = 0.0
var _last_hit_physics_frame: int = -1
var _base_modulate: Color = Color.WHITE
var _base_sprite_scale: float = 1.0
## Hybrid steering state (see GRID_* constants). The solid-cell grid
## is shared by every zombie on the same tilemap.
static var _grid_cache: Dictionary = {}
var _tilemap_ref: WeakRef
var _grid_path: Array[Vector2] = []
var _grid_path_index: int = 0
var _grid_target_cell: Vector2i = Vector2i.ZERO
var _has_grid_target_cell: bool = false
var _use_grid_path: bool = false
var _grid_decision_timer: float = 0.0
var _grid_repath_timer: float = 0.0
var _force_grid_timer: float = 0.0
var _no_pull_timer: float = 0.0
var _escape_active: bool = false
var _escape_point: Vector2 = Vector2.ZERO
var _escape_timer: float = 0.0
var _escape_attempt: int = 0
var _stuck_anchor: Vector2 = Vector2.ZERO
var _stuck_timer: float = 0.0
var _stuck_tracking: bool = false


func _ready() -> void:
	if zombie_id.is_empty():
		zombie_id = str(name)
	add_to_group("enemy")
	collision_layer = 4
	collision_mask = 1 | 2
	navigation_agent.path_desired_distance = 8.0
	navigation_agent.target_desired_distance = attack_range * 0.75
	navigation_agent.radius = 20.0
	navigation_agent.avoidance_enabled = true
	if not navigation_agent.velocity_computed.is_connected(_on_safe_velocity_computed):
		navigation_agent.velocity_computed.connect(_on_safe_velocity_computed)
	if is_boss:
		_apply_boss_look()
	elif is_runner:
		_apply_runner_look()
	elif is_spitter:
		_apply_spitter_look()
	elif is_exploder:
		_apply_exploder_look()
	elif is_shieldbearer:
		_apply_shieldbearer_look()
	elif is_splitter or is_split_mini:
		_apply_splitter_look()
	elif is_charger:
		_apply_charger_look()
	elif is_mender:
		_apply_mender_look()
	elif is_burrower:
		_apply_burrower_look()
	elif is_leaper:
		_apply_leaper_look()
	elif is_hooker:
		_apply_hooker_look()
	elif is_blinker:
		_apply_blinker_look()
	elif is_thief:
		_apply_thief_look()
	elif is_planter:
		_apply_planter_look()
	elif is_freezer:
		_apply_freezer_look()
	elif is_lobber:
		_apply_lobber_look()
	elif is_shocker:
		_apply_shocker_look()
	elif is_vortex:
		_apply_vortex_look()
	elif is_ember:
		_apply_ember_look()
	elif is_caravan:
		_apply_caravan_look()
	elif WinterTheme.is_active() and animated_sprite != null:
		# Hat painted into the winter zombie sheets, frame by frame.
		animated_sprite.sprite_frames = _winter_zombie_frames("zombie")
	# Stagger steering decisions so a whole wave does not repath on
	# the same physics frame.
	_grid_decision_timer = randf() * GRID_DECISION_INTERVAL
	_grid_repath_timer = randf() * GRID_REPATH_INTERVAL
	_home_pos = global_position
	_search_timer = randf_range(1.5, 3.5)
	if network_position == Vector2.ZERO:
		network_position = global_position
	_last_network_health = float(health.get("current_health"))
	hp = _last_network_health
	max_hp = float(health.get("max_health"))


func _physics_process(delta: float) -> void:
	var was_moving: bool = _ai_moving
	_ai_moving = false
	if dead:
		return
	if NetworkManager.is_client:
		return
	_nav_target_refresh_timer = maxf(0.0, _nav_target_refresh_timer - delta)
	_player_target_refresh_timer = maxf(0.0, _player_target_refresh_timer - delta)
	_grid_decision_timer = maxf(0.0, _grid_decision_timer - delta)
	_grid_repath_timer = maxf(0.0, _grid_repath_timer - delta)
	_force_grid_timer = maxf(0.0, _force_grid_timer - delta)
	_no_pull_timer = maxf(0.0, _no_pull_timer - delta)
	_escape_timer = maxf(0.0, _escape_timer - delta)
	_update_stuck_tracking(delta, was_moving)
	_tick_echo_stun(delta)
	_process_hurt(delta)
	_throw_cooldown = maxf(0.0, _throw_cooldown - delta)
	_lunge_cooldown = maxf(0.0, _lunge_cooldown - delta)
	_charge_cooldown = maxf(0.0, _charge_cooldown - delta)
	_mend_cooldown = maxf(0.0, _mend_cooldown - delta)
	_burrow_cooldown = maxf(0.0, _burrow_cooldown - delta)
	_leap_cooldown = maxf(0.0, _leap_cooldown - delta)
	_hook_cooldown = maxf(0.0, _hook_cooldown - delta)
	_blink_cooldown = maxf(0.0, _blink_cooldown - delta)
	_steal_cooldown = maxf(0.0, _steal_cooldown - delta)
	_plant_cooldown = maxf(0.0, _plant_cooldown - delta)
	_frost_cooldown = maxf(0.0, _frost_cooldown - delta)
	_lob_cooldown = maxf(0.0, _lob_cooldown - delta)
	_shock_cooldown = maxf(0.0, _shock_cooldown - delta)
	_vortex_cooldown = maxf(0.0, _vortex_cooldown - delta)
	_ember_cooldown = maxf(0.0, _ember_cooldown - delta)
	_burn_timer = maxf(0.0, _burn_timer - delta)
	_tick_frost(delta)
	_spit_cooldown = maxf(0.0, _spit_cooldown - delta)
	_tick_shield(delta)
	_tick_ambush(delta)
	if is_caravan and _tick_caravan(delta):
		return
	if _frost_timer > 0.0:
		# Frozen statue: no hunting, no fleeing, no biting.
		velocity = Vector2.ZERO
		return
	if _flee_timer > 0.0:
		_process_thief_flee(delta)
		return
	if _burrow_timer > 0.0:
		_process_burrow(delta)
		return
	if _leap_timer > 0.0:
		_process_leap_air(delta)
		return
	if _charge_timer > 0.0:
		_process_charge_run(delta)
		return
	if _lunge_timer > 0.0:
		_process_lunge_leap(delta)
		return
	if knockback_velocity.length_squared() > 1.0:
		velocity = knockback_velocity
		move_and_slide()
		network_position = global_position
		return
	if hold_seconds > 0.0:
		hold_seconds -= delta
		velocity = Vector2.ZERO
		return
	_process_authoritative_ai()


func _process(delta: float) -> void:
	if dead:
		return
	if is_boss and _boss_shadow == null:
		_apply_boss_look()
	if is_spitter and _spitter_mark == null:
		_apply_spitter_look()
	if is_exploder and _exploder_mark == null:
		_apply_exploder_look()
	if is_shieldbearer and _shield_mark == null:
		_apply_shieldbearer_look()
	if is_caravan and _caravan_mark == null:
		_apply_caravan_look()
	if (is_splitter or is_split_mini) and _splitter_mark == null:
		_apply_splitter_look()
	if is_charger and _charger_mark == null:
		_apply_charger_look()
	if is_mender and _mender_mark == null:
		_apply_mender_look()
	if is_burrower and _burrower_mark == null:
		_apply_burrower_look()
	if is_leaper and _leaper_mark == null:
		_apply_leaper_look()
	if is_hooker and _hooker_mark == null:
		_apply_hooker_look()
	if is_blinker and _blinker_mark == null:
		_apply_blinker_look()
	if is_thief and _thief_mark == null:
		_apply_thief_look()
	if is_planter and _planter_mark == null:
		_apply_planter_look()
	if _planter_mark != null:
		_planter_mark.visible = not dead
	if is_freezer and _freezer_mark == null:
		_apply_freezer_look()
	if _freezer_mark != null:
		_freezer_mark.visible = not dead
	if is_lobber and _lobber_mark == null:
		_apply_lobber_look()
	if _lobber_mark != null:
		_lobber_mark.visible = not dead
	if is_shocker and _shocker_mark == null:
		_apply_shocker_look()
	if _shocker_mark != null:
		_shocker_mark.visible = not dead
	if is_vortex and _vortex_mark == null:
		_apply_vortex_look()
	if _vortex_mark != null:
		_vortex_mark.visible = not dead
	if is_ember and _ember_mark == null:
		_apply_ember_look()
	if _ember_mark != null:
		_ember_mark.visible = not dead
	if _burn_timer > 0.0 and _burn_shell == null:
		_burn_shell = BurnShell.new()
		_burn_shell.name = "BurnShell"
		add_child(_burn_shell)
	if _burn_shell != null:
		_burn_shell.visible = _burn_timer > 0.0 and not dead
	if _frost_timer > 0.0 and _frost_shell == null:
		_frost_shell = FrostShell.new()
		_frost_shell.name = "FrostShell"
		add_child(_frost_shell)
	if _frost_shell != null:
		_frost_shell.visible = _frost_timer > 0.0 and not dead
	if _thief_mark != null:
		_thief_mark.fleeing = special_action_code == SPECIAL_THIEF_FLEE
		_thief_mark.visible = not dead
	if _thief_sack != null:
		_thief_sack.visible = special_action_code == SPECIAL_THIEF_FLEE \
				and not dead
	# Underground the sprite is gone and only the mound shows;
	# derived from replicated state so clients match the host.
	var underground: bool = special_action_code == SPECIAL_BURROW_EMERGE \
			or (special_action_code == SPECIAL_BURROW \
			and telegraph_length > 0.0)
	# Blinker gone beat: body is nowhere, only the ring shows;
	# derived from replicated state so clients match the host.
	var blink_gone: bool = special_action_code == SPECIAL_BLINK_GONE
	if animated_sprite != null:
		animated_sprite.visible = (not underground \
				and not blink_gone) or dead
	if _burrower_mark != null:
		_burrower_mark.visible = not underground and not dead
	if _blinker_mark != null:
		_blinker_mark.visible = not blink_gone and not dead
	if is_shieldbearer:
		_update_shield_visual(delta)
	if eclipse_active:
		_eclipse_visual_time += delta
	if eclipse_active and not is_caravan and _eclipse_mark == null:
		_eclipse_mark = EclipseMark.new()
		_eclipse_mark.name = "EclipseMark"
		add_child(_eclipse_mark)
	if _eclipse_mark != null:
		_eclipse_mark.visible = eclipse_active and not is_caravan
	_update_attack_telegraph(delta)
	_update_telegraph_visual(delta)
	if _boss_shadow != null:
		_boss_shadow.enraged = boss_enraged
	if NetworkManager.is_client:
		# Clients mirror the stun timer for the visual only; the host
		# ticks the authoritative one in _physics_process.
		_tick_echo_stun(delta)
		_tick_frost(delta)
		_process_hurt(delta)
	if not NetworkManager.is_client:
		return
	if not has_trajectory:
		_apply_network_state()
		_update_animation(false)
		return
	var old_position: Vector2 = global_position
	var snapshot_step: float = delta / SNAPSHOT_INTERVAL
	trajectory_pos += trajectory_vel * snapshot_step
	var damping: float = 1.0 - pow(0.9, snapshot_step)
	trajectory_vel = trajectory_vel.lerp(Vector2.ZERO, damping)
	global_position = global_position.lerp(trajectory_pos, clampf(15.0 * delta, 0.0, 1.0))
	_apply_network_state()
	_update_animation(old_position.distance_squared_to(global_position) > 0.05)


func add_resin_slow(source_id: int, multiplier: float) -> void:
	_resin_slows[source_id] = clampf(multiplier, 0.1, 1.0)


func remove_resin_slow(source_id: int) -> void:
	_resin_slows.erase(source_id)


func is_echo_stunned() -> bool:
	return _echo_stun_timer > 0.0


func echo_stun_remaining() -> float:
	return maxf(0.0, _echo_stun_timer)


## Standing in resin (tar bomb or Tar Trail): Ricochet pays full
## damage into slowed targets.
func is_slowed() -> bool:
	return not _resin_slows.is_empty()


## Peer id of the hero who last hurt this zombie (0 = nobody / world).
## Set by bullets, melee and perk effects; game.on_zombie_killed uses
## it for kill-credit perks (Second Wind, Resonance).
var last_attacker_id: int = 0


## Echo Beacon pulse caught this zombie: freeze it in place and cancel
## a bite that was already winding up. Host/single only; clients get
## the visual through show_echo_stun. Returns true when applied.
func apply_echo_stun(duration: float) -> bool:
	if not NetworkManager.is_single and not NetworkManager.is_host:
		return false
	if dead or hp <= 0.0 or not is_finite(duration) or duration <= 0.0:
		return false
	# The boss shrugs the echo off faster: a beacon buys a breath,
	# not a free kill window.
	var effective: float = duration * (0.45 if is_boss else 1.0)
	_echo_stun_timer = maxf(_echo_stun_timer, effective)
	_echo_stun_elapsed = 0.0
	_show_echo_stun_label()
	if is_winding_up:
		_windup_interrupted = true
	if special_action_code == SPECIAL_FUSE:
		# The pulse snuffs the fuse: defused, no detonation.
		_windup_interrupted = true
	if _charge_timer > 0.0:
		_charge_timer = 0.0
		special_action_code = SPECIAL_NONE
		telegraph_direction = Vector2.ZERO
	if _lunge_timer > 0.0:
		# The pulse also stops a leap already in the air.
		_lunge_timer = 0.0
		special_action_code = SPECIAL_NONE
		telegraph_direction = Vector2.ZERO
	if _leap_timer > 0.0:
		# The pulse also drops a leaper out of the air.
		_leap_timer = 0.0
		special_action_code = SPECIAL_NONE
		telegraph_direction = Vector2.ZERO
		telegraph_length = 0.0
		collision_mask = 1 | 2
	if special_action_code == SPECIAL_HOOK_REEL:
		# The pulse snaps the chain: the hero goes free.
		_windup_interrupted = true
	if special_action_code == SPECIAL_BLINK_GONE:
		# The pulse catches the blinker between places: it still
		# appears in the ring, but the slam is cancelled.
		_windup_interrupted = true
	if _burrow_timer > 0.0 \
			or special_action_code == SPECIAL_BURROW_EMERGE:
		# The pulse flushes the burrower out: it surfaces where
		# it is, harmless and stunned, instead of erupting.
		_burrow_flushed = true
		_burrow_timer = minf(_burrow_timer, 0.01)
	velocity = Vector2.ZERO
	if NetworkManager.is_host:
		show_echo_stun.rpc(effective)
	return true


@rpc("authority", "call_local", "reliable")
func show_echo_stun(duration: float) -> void:
	# Visual mirror for clients (call_local also lands on the host,
	# where the timer is already set -- maxf keeps it harmless).
	if dead or not is_finite(duration) or duration <= 0.0:
		return
	_echo_stun_timer = maxf(_echo_stun_timer, duration)
	_echo_stun_elapsed = 0.0
	_show_echo_stun_label()


func is_frozen() -> bool:
	return _frost_timer > 0.0


## Freezer nova caught this zombie: freeze it into a statue and
## cancel a windup already in flight. Host/single only; clients
## get the shell through show_frost. Returns true when applied.
func apply_frost(duration: float) -> bool:
	if not NetworkManager.is_single and not NetworkManager.is_host:
		return false
	if dead or hp <= 0.0 or is_caravan or not is_finite(duration) \
			or duration <= 0.0:
		return false
	# Boss and elites thaw twice as fast: a breath, not a statue
	# gallery of the whole elite line.
	var elite: bool = is_boss or is_exploder or is_shieldbearer \
			or is_splitter or is_charger or is_mender or is_burrower \
			or is_leaper or is_hooker or is_blinker or is_thief \
			or is_planter or is_freezer or is_lobber or is_shocker or is_vortex or is_ember
	var effective: float = duration * (0.5 if elite else 1.0)
	_frost_timer = maxf(_frost_timer, effective)
	if is_winding_up:
		_windup_interrupted = true
	if _charge_timer > 0.0:
		_charge_timer = 0.0
		special_action_code = SPECIAL_NONE
		telegraph_direction = Vector2.ZERO
	if _lunge_timer > 0.0:
		_lunge_timer = 0.0
		special_action_code = SPECIAL_NONE
		telegraph_direction = Vector2.ZERO
	if _leap_timer > 0.0:
		_leap_timer = 0.0
		special_action_code = SPECIAL_NONE
		telegraph_direction = Vector2.ZERO
		telegraph_length = 0.0
		collision_mask = 1 | 2
	velocity = Vector2.ZERO
	if NetworkManager.is_host:
		show_frost.rpc(effective)
	return true


@rpc("authority", "call_local", "reliable")
func show_frost(duration: float) -> void:
	if dead or not is_finite(duration) or duration <= 0.0:
		return
	_frost_timer = maxf(_frost_timer, duration)


func _tick_frost(delta: float) -> void:
	if _frost_timer > 0.0:
		_frost_timer = maxf(0.0, _frost_timer - delta)


func _show_echo_stun_label() -> void:
	if is_instance_valid(_echo_stun_label):
		return
	var label := Label.new()
	label.name = "EchoStunLabel"
	label.text = "* * *"
	label.add_theme_font_size_override("font_size", 40)
	label.add_theme_color_override("font_color", Color(0.537, 0.914, 0.902))
	label.add_theme_color_override("font_outline_color", Color(0.082, 0.118, 0.157))
	label.add_theme_constant_override("outline_size", 8)
	label.z_index = 11
	add_child(label)
	label.position = Vector2(-45.0, -150.0 if is_boss else -68.0)
	_echo_stun_label = label


func _clear_echo_stun_label() -> void:
	if is_instance_valid(_echo_stun_label):
		_echo_stun_label.queue_free()
	_echo_stun_label = null


func _tick_echo_stun(delta: float) -> void:
	if _echo_stun_timer <= 0.0:
		return
	_echo_stun_timer = maxf(0.0, _echo_stun_timer - delta)
	_echo_stun_elapsed += delta
	if _echo_stun_timer <= 0.0:
		_clear_echo_stun_label()
		if animated_sprite != null:
			animated_sprite.rotation = 0.0


func _resin_speed_multiplier() -> float:
	if _resin_slows.is_empty():
		return 1.0
	var multiplier: float = 1.0
	for value: Variant in _resin_slows.values():
		multiplier = minf(multiplier, float(value))
	return multiplier


func set_trajectory(pos: Vector2, vel: Vector2) -> void:
	trajectory_pos = pos
	trajectory_vel = vel
	has_trajectory = true


func _process_authoritative_ai() -> void:
	if not NetworkManager.is_single and not NetworkManager.is_host:
		return
	if _frost_timer > 0.0:
		velocity = Vector2.ZERO
		navigation_agent.velocity = Vector2.ZERO
		_update_animation(false)
		return
	if is_echo_stunned():
		# Scrambled by the Echo Beacon: no hunting, no biting, planted
		# in place until the pulse wears off. Knockback still shoves.
		velocity = Vector2.ZERO
		navigation_agent.velocity = Vector2.ZERO
		_update_animation(false)
		return
	if is_attacking:
		# Winding up / recovering: planted in place so the telegraph
		# reads and the hero can step out of the strike.
		velocity = Vector2.ZERO
		navigation_agent.velocity = Vector2.ZERO
		_update_animation(false)
		return
	if is_caravan:
		_process_caravan_ai()
		return
	if _seek_zone_if_outside():
		return
	var lure: NoiseLure = _find_noise_lure()
	if lure != null:
		# Stop attacking players while distracted, but retain the attack cooldown.
		is_attacking = false
		_move_toward_position(lure.global_position, 12.0)
		return
	var delta: float = get_physics_process_delta_time()
	_known_hero_timer = maxf(0.0, _known_hero_timer - delta)
	if _player_target_refresh_timer <= 0.0 or not _is_current_target_valid():
		# Core: wave zombies (hunts_always) go straight for the
		# nearest living hero anywhere on the map. Map-placed
		# zombies still wait until a hero is inside sight radius.
		var sight: float = INF if hunts_always else \
				(BOSS_SIGHT_RADIUS if is_boss else SIGHT_RADIUS)
		_current_target = _find_nearest_alive_player(sight)
		if _current_target != null:
			learn_hero_position(_current_target.global_position)
			if not _alerted:
				_alert()
		_player_target_refresh_timer = PLAYER_TARGET_REFRESH_INTERVAL
	var target: GamePlayer = _current_target
	if target == null:
		# No living hero to hunt (hidden/airborne/dead): sit in
		# the adaptive ambush or search the last-known spot.
		if ambush_state == 2 or ambush_state == 3:
			velocity = Vector2.ZERO
			navigation_agent.velocity = Vector2.ZERO
			_update_animation(false)
			if ambush_state == 2:
				var near: GamePlayer = _find_nearest_alive_player(
						AMBUSH_TRIGGER_RANGE)
				if near != null:
					_begin_ambush_reveal()
			return
		if is_adaptive and has_adaptive_goal and not is_boss \
				and global_position.distance_to(adaptive_goal) > 90.0:
			_move_toward_position(adaptive_goal, 60.0)
			return
		if ambush_state == 1 and has_adaptive_goal \
				and global_position.distance_to(adaptive_goal) <= 90.0:
			ambush_state = 2
			_ambush_wait_timer = AMBUSH_MAX_WAIT
			velocity = Vector2.ZERO
			navigation_agent.velocity = Vector2.ZERO
			_update_animation(false)
			return
		_tick_search(delta)
		return
	var offset: Vector2 = target.global_position - global_position
	if ambush_state == 2:
		# Hidden in the bush, waiting for the hero's usual route.
		velocity = Vector2.ZERO
		navigation_agent.velocity = Vector2.ZERO
		_update_animation(false)
		if offset.length() <= AMBUSH_TRIGGER_RANGE:
			_begin_ambush_reveal()
		return
	if ambush_state == 3:
		velocity = Vector2.ZERO
		navigation_agent.velocity = Vector2.ZERO
		_update_animation(false)
		return
	if is_boss and _can_attack:
		if offset.length() <= BOSS_BAT_RANGE:
			velocity = Vector2.ZERO
			_boss_bat_attack(target)
			_update_animation(false)
			return
		if _throw_cooldown <= 0.0 and offset.length() >= BOSS_THROW_MIN_RANGE \
				and offset.length() <= BOSS_THROW_MAX_RANGE:
			velocity = Vector2.ZERO
			_boss_throw_attack(target)
			_update_animation(false)
			return
	var distance: float = offset.length()
	# Runner lunge: the dash-demanding attack. Inside LUNGE_MIN_RANGE
	# the normal bite takes over; beyond LUNGE_MAX_RANGE it just runs.
	if is_runner and _can_attack and _lunge_cooldown <= 0.0 \
			and distance >= LUNGE_MIN_RANGE and distance <= LUNGE_MAX_RANGE:
		if _dash_threat_slot_free():
			velocity = Vector2.ZERO
			_runner_lunge_attack(target)
			_update_animation(false)
			return
		# Another dash-threat is already telegraphing: stagger this
		# one so two attacks never demand the dash at the same time.
		_lunge_cooldown = 0.3
	if is_spitter and distance > attack_range:
		_process_spitter_ai(target, offset, distance)
		return
	if is_charger and _can_attack and _charge_cooldown <= 0.0 \
			and distance >= CHARGE_MIN_RANGE \
			and distance <= CHARGE_MAX_RANGE:
		if _dash_threat_slot_free():
			velocity = Vector2.ZERO
			_charger_charge_attack(target)
			_update_animation(false)
			return
		_charge_cooldown = 0.3
	if is_mender and _can_attack and _mend_cooldown <= 0.0 \
			and _wounded_allies().size() >= 2:
		velocity = Vector2.ZERO
		_mender_mend_attack()
		_update_animation(false)
		return
	if is_burrower and _can_attack and _burrow_cooldown <= 0.0 \
			and distance >= BURROW_MIN_RANGE \
			and distance <= BURROW_MAX_RANGE:
		if _dash_threat_slot_free():
			velocity = Vector2.ZERO
			_burrower_burrow_attack(target)
			_update_animation(false)
			return
		_burrow_cooldown = 0.3
	if is_leaper and _can_attack and _leap_cooldown <= 0.0 \
			and distance >= LEAP_MIN_RANGE \
			and distance <= LEAP_MAX_RANGE:
		if _dash_threat_slot_free():
			velocity = Vector2.ZERO
			_leaper_leap_attack(target)
			_update_animation(false)
			return
		_leap_cooldown = 0.3
	if is_hooker and _can_attack and _hook_cooldown <= 0.0 \
			and distance >= HOOK_MIN_RANGE \
			and distance <= HOOK_MAX_RANGE:
		if _dash_threat_slot_free():
			velocity = Vector2.ZERO
			_hooker_hook_attack(target)
			_update_animation(false)
			return
		_hook_cooldown = 0.3
	if is_blinker and _can_attack and _blink_cooldown <= 0.0 \
			and distance >= BLINK_MIN_RANGE \
			and distance <= BLINK_MAX_RANGE:
		if _dash_threat_slot_free():
			velocity = Vector2.ZERO
			_blinker_blink_attack(target)
			_update_animation(false)
			return
		_blink_cooldown = 0.3
	if is_planter and _can_attack and _plant_cooldown <= 0.0 \
				and distance >= PLANT_MIN_RANGE \
				and distance <= PLANT_MAX_RANGE:
		if _dash_threat_slot_free():
			velocity = Vector2.ZERO
			_planter_plant_attack(target)
			_update_animation(false)
			return
		_plant_cooldown = 0.3
	if is_freezer and _can_attack and _frost_cooldown <= 0.0 \
				and distance <= FROST_TRIGGER_RANGE:
		if _dash_threat_slot_free():
			velocity = Vector2.ZERO
			_freezer_frost_attack(target)
			_update_animation(false)
			return
		_frost_cooldown = 0.3
	if is_lobber and _can_attack and _lob_cooldown <= 0.0 \
				and distance >= LOB_MIN_RANGE \
				and distance <= LOB_MAX_RANGE:
		if _dash_threat_slot_free():
			velocity = Vector2.ZERO
			_lobber_lob_attack(target)
			_update_animation(false)
			return
		_lob_cooldown = 0.3
	if is_shocker and _can_attack and _shock_cooldown <= 0.0 \
				and distance <= SHOCK_TRIGGER_RANGE:
		if _dash_threat_slot_free():
			velocity = Vector2.ZERO
			_shocker_shock_attack(target)
			_update_animation(false)
			return
		_shock_cooldown = 0.3
	if is_vortex and _can_attack and _vortex_cooldown <= 0.0 \
				and distance <= VORTEX_TRIGGER_RANGE:
		if _dash_threat_slot_free():
			velocity = Vector2.ZERO
			_vortex_spin_attack(target)
			_update_animation(false)
			return
		_vortex_cooldown = 0.3
	if is_ember and _can_attack and _ember_cooldown <= 0.0 \
				and distance <= EMBER_TRIGGER_RANGE:
		if _dash_threat_slot_free():
			velocity = Vector2.ZERO
			_ember_ignite_attack(target)
			_update_animation(false)
			return
		_ember_cooldown = 0.3
	if is_exploder and _can_attack and distance <= FUSE_TRIGGER_RANGE:
		velocity = Vector2.ZERO
		_exploder_fuse_attack(target)
		_update_animation(false)
		return
	if distance <= attack_range:
		velocity = Vector2.ZERO
		if _can_attack:
			if is_thief and _steal_cooldown <= 0.0 \
					and target.coins > 0:
				_thief_steal_attack(target)
			else:
				_attack(target)
		_update_animation(false)
		return
	if is_adaptive and has_adaptive_goal and not is_boss \
			and distance > 520.0 \
			and global_position.distance_to(adaptive_goal) > 90.0:
		# Ambush / cut-off: head for the hero's favorite ground (or
		# the bush on his usual route) instead of chasing him. Once
		# he is close, normal hunting takes over.
		_move_toward_position(adaptive_goal, 60.0)
		return
	if ambush_state == 1 and has_adaptive_goal \
			and global_position.distance_to(adaptive_goal) <= 90.0 \
			and distance > AMBUSH_TRIGGER_RANGE + 60.0:
		# Arrived at the bush unseen: settle in and wait.
		ambush_state = 2
		_ambush_wait_timer = AMBUSH_MAX_WAIT
		velocity = Vector2.ZERO
		navigation_agent.velocity = Vector2.ZERO
		_update_animation(false)
		return
	_move_toward_position(target.global_position,
			BOSS_BAT_RANGE * 0.8 if is_boss else attack_range * 0.75)


## Spitter positioning: keep the acid range band. Too close and it
## backpedals (the hero can still corner it and melee-interrupt the
## spit); in band it strafes slowly between spits instead of
## standing as a free target.
func _process_spitter_ai(target: GamePlayer, offset: Vector2,
		distance: float) -> void:
	# Adaptive spitter vs a close-range brawler: keep a wider band
	# instead of standing in shotgun range. Same speed, smarter ground.
	var min_range: float = SPIT_MIN_RANGE + (70.0 if is_adaptive
			and adaptive_keep_distance else 0.0)
	if distance < min_range:
		_move_toward_position(
				global_position - offset.normalized() * 280.0, 12.0)
		return
	if distance > SPIT_MAX_RANGE:
		_move_toward_position(target.global_position, SPIT_MAX_RANGE * 0.85)
		return
	if _can_attack and _spit_cooldown <= 0.0:
		if _dash_threat_slot_free():
			velocity = Vector2.ZERO
			_spitter_attack(target)
			_update_animation(false)
			return
		_spit_cooldown = 0.3
	var strafe_sign: float = 1.0 if absi(hash(zombie_id)) % 2 == 0 else -1.0
	velocity = offset.normalized().orthogonal() * strafe_sign \
			* _move_speed() * 0.45 * _resin_speed_multiplier()
	var zone: Dictionary = _zone_state()
	if not zone.is_empty():
		var center: Vector2 = zone["center"]
		if (global_position + velocity * 0.6).distance_to(center) \
				> float(zone["radius"]) - 40.0:
			velocity = (center - global_position).normalized() \
					* _move_speed() * 0.45 * _resin_speed_multiplier()
	facing_left = offset.x < 0.0
	move_and_slide()
	network_position = global_position
	_update_animation(true)


## Attack director: only one dash-demanding telegraph at a time
## (lunge, spit, boss windups), so the hero is never asked to dash
## in two directions during one cooldown.
func _dash_threat_slot_free() -> bool:
	for node: Node in get_tree().get_nodes_in_group("enemy"):
		if node == self or not node is GameZombie:
			continue
		var other := node as GameZombie
		if other.dead:
			continue
		if other.special_action_code != SPECIAL_NONE:
			return false
		if other.boss_action_code == BOSS_ACTION_BAT_WINDUP \
				or other.boss_action_code == BOSS_ACTION_THROW_WINDUP:
			return false
	return true


func hear_noise_lure(lure: NoiseLure) -> void:
	if not NetworkManager.is_single and not NetworkManager.is_host:
		return
	if dead or hp <= 0.0 or not is_instance_valid(lure) or not lure.can_attract(global_position):
		return
	_noise_lures[lure.get_instance_id()] = weakref(lure)


func forget_noise_lure(source_id: int) -> void:
	_noise_lures.erase(source_id)


func _find_noise_lure() -> NoiseLure:
	if _noise_lures.is_empty():
		return null
	if not NetworkManager.is_single and not NetworkManager.is_host:
		return null
	var nearest: NoiseLure = null
	var nearest_distance: float = INF
	for source_id: int in _noise_lures.keys():
		var reference: WeakRef = _noise_lures[source_id]
		var lure: NoiseLure = reference.get_ref() as NoiseLure
		if not is_instance_valid(lure) or not lure.can_attract(global_position):
			_noise_lures.erase(source_id)
			continue
		var distance: float = global_position.distance_squared_to(lure.global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = lure
	return nearest


func _move_toward_position(at: Vector2, stopping_distance: float) -> void:
	# Never steer out of the Battle Royale circle: a hero, lure or
	# ambush bush outside pulls the zombie only to the safe edge.
	at = _zone_clamped_point(at)
	var offset: Vector2 = at - global_position
	if not is_equal_approx(navigation_agent.target_desired_distance, stopping_distance):
		navigation_agent.target_desired_distance = stopping_distance
	if offset.length() <= stopping_distance:
		velocity = Vector2.ZERO
		navigation_agent.velocity = Vector2.ZERO
		_update_animation(false)
		return
	# Keep the agent's target current: avoidance (velocity_computed)
	# only runs while the agent has an active navigation target, and
	# the navmesh route stays warm as the fallback.
	var target_changed: bool = navigation_agent.target_position.distance_squared_to(at) >= 24.0 * 24.0
	if _nav_target_refresh_timer <= 0.0 or target_changed:
		navigation_agent.target_position = at
		_nav_target_refresh_timer = NAV_TARGET_REFRESH_INTERVAL
	var direction: Vector2 = _steering_direction(at)
	if direction == Vector2.ZERO:
		direction = offset.normalized()
	if absf(direction.x) > 0.05:
		facing_left = direction.x < 0.0
	_ai_moving = true
	# The NavigationAgent is kept for RVO avoidance between zombies;
	# the desired direction itself comes from the hybrid steering.
	navigation_agent.velocity = direction * _move_speed() * _resin_speed_multiplier()
	_update_animation(true)


## Free line -> direct smooth movement; blocked or stuck -> square +
## diagonal grid path. Falls back to the baked navmesh when there is
## no tilemap or the grid has no route (target off-map, sealed room).
func _steering_direction(at: Vector2) -> Vector2:
	var tm: TileMapLayer = _ground_tilemap()
	if tm == null:
		return _nav_agent_direction(at)
	var margin: float = 42.0 if is_boss else 20.0
	var data: Dictionary = _grid_data(tm)
	var solid: Dictionary = data["solid"]
	var my_cell: Vector2i = tm.local_to_map(tm.to_local(global_position))
	# Standing inside a solid block (knocked in, spawned in): get out
	# to the nearest free cell centre before doing anything else.
	if solid.has(my_cell) or _escape_active:
		if not _escape_active:
			_start_escape(tm, data, my_cell)
		if _escape_active:
			var reach: float = BOSS_WAYPOINT_REACH if is_boss else GRID_WAYPOINT_REACH
			if not solid.has(my_cell) \
					and global_position.distance_to(_escape_point) <= reach:
				_escape_active = false
				_escape_attempt = 0
				_force_grid_timer = maxf(_force_grid_timer, 0.6)
				_grid_repath_timer = 0.0
			elif _escape_timer > 0.0:
				return (_escape_point - global_position).normalized()
			else:
				# That exit did not work; try the next candidate.
				_escape_active = false
				_escape_attempt += 1
	if _grid_decision_timer <= 0.0:
		_grid_decision_timer = GRID_DECISION_INTERVAL
		_use_grid_path = _force_grid_timer > 0.0 \
				or not has_clear_line(tm, global_position, at, margin + 4.0)
		if not _use_grid_path:
			_grid_path.clear()
			_grid_path_index = 0
	if not _use_grid_path:
		return (at - global_position).normalized()
	var target_cell: Vector2i = tm.local_to_map(tm.to_local(at))
	if _grid_path.is_empty() or _grid_repath_timer <= 0.0 \
			or not _has_grid_target_cell \
			or _grid_target_cell.distance_squared_to(target_cell) >= 4:
		_recompute_grid_path(tm, at, target_cell, margin)
	if _grid_path.is_empty():
		return _nav_agent_direction(at)
	_advance_grid_waypoints(tm, margin)
	if _grid_path_index >= _grid_path.size():
		return (at - global_position).normalized()
	var direction: Vector2 = (_grid_path[_grid_path_index] - global_position).normalized()
	return direction if direction != Vector2.ZERO \
			else (at - global_position).normalized()


func _recompute_grid_path(tm: TileMapLayer, at: Vector2,
		target_cell: Vector2i, margin: float) -> void:
	_grid_repath_timer = GRID_REPATH_INTERVAL
	_grid_target_cell = target_cell
	_has_grid_target_cell = true
	var my_cell: Vector2i = tm.local_to_map(tm.to_local(global_position))
	var cells: Array[Vector2i] = grid_path_cells(tm, my_cell, target_cell, is_boss)
	if cells.is_empty() and is_boss:
		# No corridor wide enough for the boss body; squeeze through
		# the normal grid instead of giving up.
		cells = grid_path_cells(tm, my_cell, target_cell, false)
	_grid_path.clear()
	_grid_path_index = 0
	var solid: Dictionary = _grid_data(tm)["solid"]
	for cell: Vector2i in cells:
		# Shift waypoints away from neighbouring blocks: a cell
		# centre is only 25 px from the next cell's wall, less than
		# the boss body's 42 px radius, so unshifted centres wedge
		# the boss on building corners. Normal zombies (20 px) need
		# no shift.
		var point: Vector2 = tm.to_global(tm.map_to_local(cell)) \
				+ _clearance_offset(solid, cell, margin)
		_grid_path.append(point)
	if not _grid_path.is_empty():
		_grid_path.append(at)
		_advance_grid_waypoints(tm, margin)


static func _clearance_offset(solid: Dictionary, cell: Vector2i,
		margin: float) -> Vector2:
	var push: float = clampf(margin + 4.0 - 25.0, 0.0, 24.0)
	if push <= 0.0:
		return Vector2.ZERO
	var offset := Vector2.ZERO
	if solid.has(cell + Vector2i(0, 1)):
		offset.y -= push
	if solid.has(cell + Vector2i(0, -1)):
		offset.y += push
	if solid.has(cell + Vector2i(1, 0)):
		offset.x -= push
	if solid.has(cell + Vector2i(-1, 0)):
		offset.x += push
	return offset


## Drop waypoints already reached, and string-pull: skip ahead while
## the line to the next waypoint is clear for the whole body, so the
## square/diagonal route still reads as smooth movement.
func _advance_grid_waypoints(tm: TileMapLayer, margin: float) -> void:
	var reach: float = BOSS_WAYPOINT_REACH if is_boss else GRID_WAYPOINT_REACH
	var advanced: bool = true
	while advanced and _grid_path_index < _grid_path.size():
		advanced = false
		if global_position.distance_to(_grid_path[_grid_path_index]) <= reach:
			_grid_path_index += 1
			advanced = true
		elif _no_pull_timer <= 0.0 \
				and _grid_path_index + 1 < _grid_path.size() \
				and has_clear_line(tm, global_position,
						_grid_path[_grid_path_index + 1], margin + 6.0, 0.0):
			_grid_path_index += 1
			advanced = true


func _start_escape(tm: TileMapLayer, data: Dictionary, my_cell: Vector2i) -> void:
	var candidates: Array[Vector2i] = _escape_candidates(data, my_cell)
	if candidates.is_empty():
		return
	var cell: Vector2i = candidates[mini(_escape_attempt, candidates.size() - 1)]
	_escape_point = tm.to_global(tm.map_to_local(cell))
	_escape_active = true
	_escape_timer = ESCAPE_TIMEOUT
	_grid_path.clear()
	_grid_path_index = 0


## Tried to move but barely moved: pressed against a block corner,
## wedged in a crowd, or inside a wall. Force the grid route; if
## already on it, skip the waypoint we are pressed against.
func _update_stuck_tracking(delta: float, was_moving: bool) -> void:
	if not was_moving or is_attacking or is_echo_stunned() \
			or knockback_velocity.length_squared() > 1.0:
		_stuck_tracking = false
		_stuck_timer = 0.0
		return
	if not _stuck_tracking:
		_stuck_tracking = true
		_stuck_anchor = global_position
		_stuck_timer = 0.0
		return
	_stuck_timer += delta
	if _stuck_timer < STUCK_CHECK_INTERVAL:
		return
	var progress: float = global_position.distance_to(_stuck_anchor)
	_stuck_anchor = global_position
	_stuck_timer = 0.0
	if progress >= STUCK_MIN_PROGRESS:
		return
	_force_grid_timer = FORCE_GRID_AFTER_STUCK
	# Follow cell centres strictly for a while: string-pulling is
	# what shaved the corner we just wedged on.
	_no_pull_timer = FORCE_GRID_AFTER_STUCK
	_grid_decision_timer = 0.0
	if _escape_active:
		_escape_active = false
		_escape_attempt += 1
		_grid_path.clear()
		_grid_path_index = 0
		_grid_repath_timer = 0.0
	elif _use_grid_path and _grid_path_index < _grid_path.size() - 1:
		_grid_path_index += 1
		_grid_repath_timer = GRID_REPATH_INTERVAL
	else:
		_grid_path.clear()
		_grid_path_index = 0
		_grid_repath_timer = 0.0


func _ground_tilemap() -> TileMapLayer:
	if _tilemap_ref != null:
		var cached: Object = _tilemap_ref.get_ref()
		if cached is TileMapLayer and is_instance_valid(cached):
			return cached as TileMapLayer
	var tm: TileMapLayer = get_tree().get_first_node_in_group("ground_tiles") as TileMapLayer
	_tilemap_ref = weakref(tm) if tm != null else null
	return tm


## Old navmesh steering, kept as the fallback route.
func _nav_agent_direction(at: Vector2) -> Vector2:
	var target_changed: bool = navigation_agent.target_position.distance_squared_to(at) >= 24.0 * 24.0
	if _nav_target_refresh_timer <= 0.0 or target_changed:
		navigation_agent.target_position = at
		_nav_target_refresh_timer = NAV_TARGET_REFRESH_INTERVAL
	var next_position: Vector2 = navigation_agent.get_next_path_position()
	var direction: Vector2 = (next_position - global_position).normalized()
	return direction if direction != Vector2.ZERO \
			else (at - global_position).normalized()


## Shared solid-cell grid for a tilemap, built once per map. A cell
## is solid when it has no tile or its tile carries a collision
## polygon -- the same definition physics uses. The boss grid also
## marks cells whose clearance-shifted centre would come within the
## 84 px boss body's radius of a block, so the boss only routes
## through gaps it actually fits (a street pinched between a
## building and a prop is fine for a normal zombie, not the boss).
static func _grid_data(tm: TileMapLayer) -> Dictionary:
	var key: int = tm.get_instance_id()
	var cached: Dictionary = _grid_cache.get(key, {})
	if not cached.is_empty():
		var ref: WeakRef = cached.get("tilemap_ref")
		if ref != null and ref.get_ref() == tm:
			return cached
	var rect: Rect2i = tm.get_used_rect()
	var solid: Dictionary = {}
	for y: int in range(rect.position.y, rect.end.y):
		for x: int in range(rect.position.x, rect.end.x):
			var cell := Vector2i(x, y)
			var tile_data: TileData = tm.get_cell_tile_data(cell)
			if tile_data == null or tile_data.get_collision_polygons_count(0) > 0:
				solid[cell] = true
	var built: Dictionary = {
		"tilemap_ref": weakref(tm),
		"rect": rect,
		"solid": solid,
		"astar": _make_astar(tm, rect, solid, false),
		"astar_boss": _make_astar(tm, rect, solid, true),
	}
	_grid_cache[key] = built
	return built


static func _make_astar(tm: TileMapLayer, rect: Rect2i,
		solid: Dictionary, boss_body: bool) -> AStarGrid2D:
	var astar := AStarGrid2D.new()
	astar.region = rect
	astar.cell_size = Vector2(tm.tile_set.tile_size) if tm.tile_set != null \
			else Vector2(50.0, 50.0)
	# Square + diagonal steps, but never cut a solid corner.
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	astar.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	astar.update()
	for cell: Vector2i in solid.keys():
		astar.set_point_solid(cell, true)
	if boss_body:
		for y: int in range(rect.position.y, rect.end.y):
			for x: int in range(rect.position.x, rect.end.x):
				var cell := Vector2i(x, y)
				if not solid.has(cell) \
						and not _boss_fits_at(solid, cell):
					astar.set_point_solid(cell, true)
	return astar


## Can the boss body (radius 42) sit at this cell's clearance-
## shifted centre without touching a neighbouring block?
static func _boss_fits_at(solid: Dictionary, cell: Vector2i) -> bool:
	var point: Vector2 = _clearance_offset(solid, cell, 42.0)
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			if not solid.has(cell + Vector2i(dx, dy)):
				continue
			var rect_min := Vector2(float(dx) * 50.0 - 25.0,
					float(dy) * 50.0 - 25.0)
			var rect_max := rect_min + Vector2(50.0, 50.0)
			var gap := Vector2(
					maxf(maxf(rect_min.x - point.x, point.x - rect_max.x), 0.0),
					maxf(maxf(rect_min.y - point.y, point.y - rect_max.y), 0.0))
			if gap.length() < 40.0:
				return false
	return true


## Square/diagonal cell route between two cells. Start or goal
## inside a solid block resolves to the nearest free cell, so a
## zombie in a wall still gets a route out.
static func grid_path_cells(tm: TileMapLayer, from_cell: Vector2i,
		to_cell: Vector2i, wide: bool = false) -> Array[Vector2i]:
	var data: Dictionary = _grid_data(tm)
	var rect: Rect2i = data["rect"]
	if not rect.has_point(from_cell) or not rect.has_point(to_cell):
		return []
	var astar: AStarGrid2D = data["astar_boss"] if wide else data["astar"]
	var start: Variant = from_cell if not astar.is_point_solid(from_cell) \
			else _nearest_free_cell(data, from_cell, wide)
	var goal: Variant = to_cell if not astar.is_point_solid(to_cell) \
			else _nearest_free_cell(data, to_cell, wide)
	if start == null or goal == null:
		return []
	return astar.get_id_path(start, goal)


static func _nearest_free_cell(data: Dictionary, origin: Vector2i,
		wide: bool) -> Variant:
	var rect: Rect2i = data["rect"]
	var solid: Dictionary = data["solid"]
	var astar: AStarGrid2D = data["astar_boss"] if wide else data["astar"]
	for radius: int in range(0, 9):
		var best: Variant = null
		var best_distance: float = INF
		for dy: int in range(-radius, radius + 1):
			for dx: int in range(-radius, radius + 1):
				if maxi(absi(dx), absi(dy)) != radius:
					continue
				var cell: Vector2i = origin + Vector2i(dx, dy)
				if not rect.has_point(cell):
					continue
				var blocked: bool = astar.is_point_solid(cell) if wide \
						else solid.has(cell)
				if blocked:
					continue
				var distance: float = float(dx * dx + dy * dy)
				if distance < best_distance:
					best_distance = distance
					best = cell
		if best != null:
			return best
	return null


## Free cells near a point, nearest first: escape exits from inside
## a solid block, in the order to try them.
static func _escape_candidates(data: Dictionary,
		origin: Vector2i) -> Array[Vector2i]:
	var rect: Rect2i = data["rect"]
	var solid: Dictionary = data["solid"]
	var candidates: Array[Vector2i] = []
	for dy: int in range(-6, 7):
		for dx: int in range(-6, 7):
			var cell: Vector2i = origin + Vector2i(dx, dy)
			if rect.has_point(cell) and not solid.has(cell):
				candidates.append(cell)
	candidates.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return a.distance_squared_to(origin) < b.distance_squared_to(origin))
	return candidates


## Is the straight line clear for a square body of half-width
## `margin`? Samples the four body corners along the segment; the
## first/last few px are skipped so a wall right behind the zombie
## or right behind the hero does not force the grid route.
static func has_clear_line(tm: TileMapLayer, from_pos: Vector2,
		to_pos: Vector2, margin: float, endpoint_skip: float = 12.0) -> bool:
	var data: Dictionary = _grid_data(tm)
	var solid: Dictionary = data["solid"]
	var distance: float = from_pos.distance_to(to_pos)
	if distance < 1.0:
		return true
	var steps: int = maxi(1, int(ceil(distance / 12.0)))
	var corners: Array[Vector2] = [
		Vector2(-margin, -margin), Vector2(margin, -margin),
		Vector2(-margin, margin), Vector2(margin, margin),
	]
	for i: int in range(steps + 1):
		var travelled: float = distance * float(i) / float(steps)
		if travelled < endpoint_skip or travelled > distance - endpoint_skip:
			continue
		var point: Vector2 = from_pos.lerp(to_pos, float(i) / float(steps))
		for corner: Vector2 in corners:
			var cell: Vector2i = tm.local_to_map(tm.to_local(point + corner))
			if solid.has(cell):
				return false
	return true


func _on_safe_velocity_computed(safe_velocity: Vector2) -> void:
	if dead or NetworkManager.is_client or is_attacking or not _ai_moving:
		return
	velocity = safe_velocity
	move_and_slide()
	network_position = global_position


## A seen/heard hero position: hunt this spot, then search
## around it. It is a memory, not a homing lock -- it expires.
func learn_hero_position(at: Vector2) -> void:
	_known_hero_pos = at
	_known_hero_timer = KNOWN_POSITION_SECONDS
	_search_timer = 0.0


func knows_hero_position() -> bool:
	return _known_hero_timer > 0.0


## Search behaviour for map-placed zombies without contact: go
## to the last-known spot (sight/gunfire memory), then sweep
## widening points around it; with no knowledge at all, wander
## around home ground. Wave zombies never land here while a
## hero lives -- they hunt him directly (see hunts_always).
func _tick_search(delta: float) -> void:
	_search_timer -= delta
	if _known_hero_timer > 0.0:
		if global_position.distance_to(_known_hero_pos) > 70.0:
			_move_toward_position(_known_hero_pos, 50.0)
			return
		if _search_timer <= 0.0:
			_search_timer = randf_range(2.0, 3.5)
			var angle: float = randf() * TAU
			_search_goal = _known_hero_pos \
					+ Vector2.from_angle(angle) * randf_range(180.0, 420.0)
		_move_toward_position(_search_goal, 50.0)
		return
	if _search_goal == Vector2.ZERO and _search_timer > 0.0:
		velocity = Vector2.ZERO
		navigation_agent.velocity = Vector2.ZERO
		_update_animation(false)
		return
	if _search_timer <= 0.0 \
			or global_position.distance_to(_search_goal) <= 60.0:
		_search_timer = randf_range(3.0, 5.0)
		var wander_angle: float = randf() * TAU
		_search_goal = _home_pos \
				+ Vector2.from_angle(wander_angle) * randf_range(150.0, 520.0)
	_move_toward_position(_search_goal, 50.0)


func _find_nearest_alive_player(max_distance: float = INF) -> GamePlayer:
	var nearest: GamePlayer = null
	var nearest_distance: float = max_distance * max_distance
	for node: Node in get_tree().get_nodes_in_group("player"):
		if not node is GamePlayer:
			continue
		var candidate := node as GamePlayer
		if not candidate.visible or candidate.is_hidden or candidate.is_airborne or candidate.hp <= 0.0:
			continue
		var distance: float = global_position.distance_squared_to(candidate.global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = candidate
	return nearest


func _is_current_target_valid() -> bool:
	return is_instance_valid(_current_target) and _current_target.visible and not _current_target.is_hidden and not _current_target.is_airborne and _current_target.hp > 0.0


## Battle Royale zone state from the game node, or {} outside BR.
## Zombies read the same circle the heroes burn outside of.
func _zone_state() -> Dictionary:
	var game: Node = _find_game()
	if game == null or not game.has_method("is_position_outside_zone"):
		return {}
	if not bool(game.call("is_battle_royale_mode")):
		return {}
	return {"center": game.get("zone_center"),
			"radius": float(game.get("zone_radius")),
			"outside": bool(game.call("is_position_outside_zone",
					global_position))}


## Destination pulled inside the zone (see game.zone_safe_point);
## unchanged outside Battle Royale.
func _zone_clamped_point(at: Vector2) -> Vector2:
	var zone: Dictionary = _zone_state()
	if zone.is_empty():
		return at
	var center: Vector2 = zone["center"]
	var radius: float = float(zone["radius"])
	var offset: Vector2 = at - center
	var limit: float = maxf(radius - 70.0, 0.0)
	if offset.length() <= limit or offset.length_squared() < 0.01:
		return at
	return center + offset.normalized() * limit


## Outside the circle: abandon the hunt / ambush and run for the
## safe edge (boss and elites too). Returns true when steering.
func _seek_zone_if_outside() -> bool:
	var zone: Dictionary = _zone_state()
	if zone.is_empty() or not bool(zone["outside"]):
		return false
	if ambush_state == 2 or ambush_state == 3:
		ambush_state = 0
	var center: Vector2 = zone["center"]
	var radius: float = float(zone["radius"])
	var safe: Vector2 = _zone_clamped_point(global_position)
	if safe.distance_to(center) >= radius:
		safe = center
	_move_toward_position(safe, 12.0)
	return true


## Zone burn: same tick the heroes take. Bypasses the shield (the
## zone is not a bullet) and pays no coins / kill credit on death.
func take_zone_damage(amount: float, zone_center: Vector2) -> void:
	if dead or hp <= 0.0 or amount <= 0.0:
		return
	if amount >= hp:
		died_to_zone = true
		last_attacker_id = 0
	# Source at own feet: no knockback, no shield block facing.
	_taking_zone_damage = true
	take_damage(amount, global_position, 0.0)
	_taking_zone_damage = false


func take_damage(amount: float, source_pos: Vector2 = Vector2.ZERO, knockback_force: float = 0.0) -> void:
	if not _taking_zone_damage and special_action_code \
			== SPECIAL_BLINK_GONE:
		# Between places: bullets and shoves hit empty air. The
		# BR zone still burns it -- the ring is no shelter.
		return
	if not _taking_zone_damage and (special_action_code \
			== SPECIAL_BURROW_EMERGE or (special_action_code \
			== SPECIAL_BURROW and telegraph_length > 0.0)):
		# Underground: bullets and shoves hit dirt. The BR zone
		# still burns it -- hiding under the ring is no shelter.
		return
	if ambush_state == 2:
		# Shot in the bush: no free ambush after being spotted.
		_begin_ambush_reveal()
	if NetworkManager.is_client or dead or hp <= 0.0 or amount <= 0.0:
		return
	# Brief i-frames stop double-taps, but pellets of one shotgun blast
	# land in the same physics frame and must all count -- before this
	# a point-blank blast dealt 12 damage instead of 96 and the SMG
	# lost half its shots into the window.
	var physics_frame: int = Engine.get_physics_frames()
	if _invuln_timer > 0.0 and physics_frame != _last_hit_physics_frame:
		return
	_last_hit_physics_frame = physics_frame
	_invuln_timer = 0.03
	if not _alerted and not _taking_zone_damage:
		_alert()
	if _frost_timer > 0.0:
		# Shatter: a frozen statue is brittle.
		amount *= FROST_SHATTER_MULT
	if shield_blocks_hit(source_pos, knockback_force):
		# Frontal bullet: the shield eats it and cracks. Overflow
		# past the shield's last integrity passes into the zombie.
		var overflow: float = amount - _shield_hp
		_shield_hp -= amount
		shield_ratio = clampf(_shield_hp / SHIELD_MAX_HP, 0.0, 1.0)
		_shield_flash_timer = 0.18
		if _shield_mark != null:
			_shield_mark.spark_timer = 0.18
		UISoundManager.play_ui_sound("shield_clank.wav")
		if _shield_hp <= 0.0:
			_break_shield()
			amount = overflow
		else:
			amount = 0.0
		knockback_force *= 0.2
		if amount <= 0.0:
			if knockback_force > 0.0 and source_pos != Vector2.ZERO:
				knockback_velocity = (global_position - source_pos) \
						.normalized() * knockback_force
			return
	elif is_shieldbearer and not _shield_broken \
			and knockback_force >= SHIELD_HEAVY_KNOCKBACK \
			and _shield_front_dot(source_pos) > SHIELD_BLOCK_DOT:
		# Melee shove / bomb blast smashes through and wrecks the
		# shield on the way in.
		_shield_hp -= amount * 1.5
		shield_ratio = clampf(_shield_hp / SHIELD_MAX_HP, 0.0, 1.0)
		_shield_flash_timer = 0.18
		if _shield_hp <= 0.0:
			_break_shield()
	_hurt_flash_timer = 0.15
	if is_boss:
		knockback_force *= 0.15
	if is_winding_up and knockback_force >= (450.0 if is_boss else 200.0):
		# A solid melee shove interrupts the windup: counterplay.
		_windup_interrupted = true
	if knockback_force > 0.0 and source_pos != Vector2.ZERO:
		var direction: Vector2 = (global_position - source_pos).normalized()
		knockback_velocity = direction * knockback_force
	health.call("take_damage", amount)
	network_health = float(health.get("current_health"))
	hp = network_health
	_last_network_health = network_health
	UISoundManager.play_ui_sound("zombie_hit.wav")
	_spawn_damage_number(amount, hp <= 0.0)
	_update_boss_enrage()
	if hp <= 0.0:
		_on_death(source_pos)


func _spawn_damage_number(amount: float, killing_blow: bool) -> void:
	# Floating damage numbers make hits readable in gameplay and in Shorts;
	# before this the only hit feedback was a 0.15 s red flash.
	var parent: Node = get_parent()
	if parent == null or amount <= 0.0:
		return
	var label := Label.new()
	label.text = str(maxi(1, int(round(amount))))
	label.add_theme_font_size_override("font_size", 34 if killing_blow else 26)
	label.add_theme_color_override("font_color",
			Color(0.875, 0.482, 0.325) if killing_blow else Color(0.898, 0.831, 0.451))
	label.add_theme_color_override("font_outline_color", Color(0.082, 0.118, 0.157))
	label.add_theme_constant_override("outline_size", 8)
	label.z_index = 10
	label.position = global_position + Vector2(randf_range(-14.0, 14.0), -98.0 if is_boss else -52.0)
	parent.add_child(label)
	label.global_position = global_position + Vector2(randf_range(-14.0, 14.0), -98.0 if is_boss else -52.0)
	label.pivot_offset = label.size * 0.5
	label.scale = Vector2(0.6, 0.6)
	var tween: Tween = label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "position:y", label.position.y - 44.0, 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.3).set_delay(0.35)
	tween.chain().tween_callback(label.queue_free)


func _process_hurt(delta: float) -> void:
	_invuln_timer = maxf(0.0, _invuln_timer - delta)
	if _hurt_flash_timer > 0.0:
		_hurt_flash_timer = maxf(0.0, _hurt_flash_timer - delta)
		pass # tint is owned by _update_telegraph_visual
	if knockback_velocity.length() > 5.0:
		knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, 1200.0 * delta)
	else:
		knockback_velocity = Vector2.ZERO


## The game node: current_scene in a real match, an ancestor in
## harnesses/tests that embed the game scene.
func _find_game() -> Node:
	var scene: Node = get_tree().current_scene
	if scene != null and scene.has_method("drop_zombie_rewards"):
		return scene
	var node: Node = get_parent()
	while node != null:
		if node.has_method("drop_zombie_rewards"):
			return node
		node = node.get_parent()
	return scene


func _on_death(_source_pos: Vector2 = Vector2.ZERO) -> void:
	if dead:
		return
	if _frost_timer > 0.0 and not is_caravan and not is_boss:
		var game_frost: Node = _find_game()
		if game_frost != null and game_frost.has_method(
					"note_frozen_shattered"):
			game_frost.call("note_frozen_shattered")
	if is_mender and special_action_code == SPECIAL_MEND:
		var game0: Node = _find_game()
		if game0 != null and game0.has_method("note_mender_silenced"):
			game0.call("note_mender_silenced")
	if is_burrower and Time.get_ticks_msec() - _burrow_emerged_msec \
			<= BURROW_SECRET_WINDOW_MSEC:
		var game1: Node = _find_game()
		if game1 != null and game1.has_method("note_burrower_whacked"):
			game1.call("note_burrower_whacked")
	if is_leaper and special_action_code == SPECIAL_LEAP_AIR:
		var game2: Node = _find_game()
		if game2 != null and game2.has_method("note_leaper_shot_down"):
			game2.call("note_leaper_shot_down")
	if is_hooker and special_action_code == SPECIAL_HOOK_REEL:
		var game3: Node = _find_game()
		if game3 != null and game3.has_method("note_hooker_cut"):
			game3.call("note_hooker_cut")
	if is_blinker and Time.get_ticks_msec() - _blink_appeared_msec \
			<= BLINK_SECRET_WINDOW_MSEC:
		var game4: Node = _find_game()
		if game4 != null and game4.has_method("note_blinker_doorstep"):
			game4.call("note_blinker_doorstep")
	if is_thief and stolen_coins > 0:
		# Caught: the stolen coins drop back (bonus below), and a
		# fast catch inside the window earns the secret.
		Analytics.track("elite_event", {"elite": "thief",
				"outcome": "caught"})
		if Time.get_ticks_msec() - _steal_msec \
				<= THIEF_SECRET_WINDOW_MSEC:
			var game5: Node = _find_game()
			if game5 != null and game5.has_method("note_thief_caught"):
				game5.call("note_thief_caught")
	if is_exploder and special_action_code == SPECIAL_FUSE and not _exploded:
		# Killed with the fuse lit: defused by damage.
		Analytics.track("elite_event", {"elite": "exploder",
				"outcome": "defused"})
	# Authoritative death (host/single only; clients get die_network):
	# the game drops the coin reward so it replicates via the spawner.
	var game: Node = _find_game()
	if died_to_zone:
		# The zone got this one: honest death, wave quota counts it,
		# but no coins, no caravan payout, no kill credit.
		if is_boss and game != null and game.has_method("on_boss_defeated"):
			game.call("on_boss_defeated", is_secret_boss, global_position)
		if NetworkManager.is_single:
			_die()
		else:
			die_network.rpc()
		return
	if game != null and game.has_method("drop_zombie_rewards"):
		game.call("drop_zombie_rewards", global_position,
				70 if is_boss else (60 if is_caravan else (10 if is_exploder or is_shieldbearer or is_splitter or is_charger or is_mender or is_burrower or is_leaper or is_hooker or is_blinker or is_thief or is_planter or is_freezer or is_lobber or is_shocker or is_vortex or is_ember else (4 if is_runner else 0))) + stolen_coins, is_boss)
	if is_caravan and game != null and game.has_method("on_caravan_caught"):
		game.call("on_caravan_caught", global_position,
				CARAVAN_ESCAPE_SECONDS - _caravan_timer)
	elif game != null and game.has_method("drop_zombie_coins"):
		game.call("drop_zombie_coins", global_position,
				70 if is_boss else (10 if is_exploder or is_shieldbearer or is_splitter or is_charger or is_mender or is_burrower or is_leaper or is_hooker or is_blinker or is_thief or is_planter or is_freezer or is_lobber or is_shocker or is_vortex or is_ember else (6 if is_spitter else (4 if is_runner else 0))) + stolen_coins)
	if is_boss and game != null and game.has_method("on_boss_defeated"):
		game.call("on_boss_defeated", is_secret_boss, global_position)
	if game != null and game.has_method("on_zombie_killed"):
		game.call("on_zombie_killed", last_attacker_id, global_position,
				is_boss, is_echo_stunned())
	# Splitter burst (host/single authoritative; clients receive the
	# minis through sync_wave_zombie). A mini's death feeds the
	# family-reunion secret clock the split started.
	if is_splitter and game != null \
			and game.has_method("spawn_split_minis"):
		game.call("spawn_split_minis", self)
	elif is_split_mini and game != null \
			and game.has_method("note_split_mini_killed"):
		game.call("note_split_mini_killed", split_family_id,
				last_attacker_id)
	if NetworkManager.is_single:
		_die()
	else:
		die_network.rpc()


@rpc("authority", "call_local", "reliable")
func die_network() -> void:
	_die()


func _die() -> void:
	if dead:
		return
	dead = true
	boss_action_code = BOSS_ACTION_NONE
	special_action_code = SPECIAL_NONE
	telegraph_direction = Vector2.ZERO
	telegraph_length = 0.0
	_lunge_timer = 0.0
	if _telegraph != null:
		_telegraph.visible = false
	if _boss_shadow != null:
		_boss_shadow.visible = false
	if _shield_mark != null:
		_shield_mark.visible = false
	if _splitter_mark != null:
		_splitter_mark.visible = false
	if _charger_mark != null:
		_charger_mark.visible = false
	if _mender_mark != null:
		_mender_mark.visible = false
	if _burrower_mark != null:
		_burrower_mark.visible = false
	if _leaper_mark != null:
		_leaper_mark.visible = false
	if _hooker_mark != null:
		_hooker_mark.visible = false
	if _blinker_mark != null:
		_blinker_mark.visible = false
	if _thief_mark != null:
		_thief_mark.visible = false
	if _thief_sack != null:
		_thief_sack.visible = false
	if _planter_mark != null:
		_planter_mark.visible = false
	if _freezer_mark != null:
		_freezer_mark.visible = false
	if _lobber_mark != null:
		_lobber_mark.visible = false
	if _shocker_mark != null:
		_shocker_mark.visible = false
	if _vortex_mark != null:
		_vortex_mark.visible = false
	if _ember_mark != null:
		_ember_mark.visible = false
	if _burn_shell != null:
		_burn_shell.visible = false
	if _frost_shell != null:
		_frost_shell.visible = false
	if _frost_timer > 0.0:
		UISoundManager.play_ui_sound("freezer_shatter.wav")
	_leap_timer = 0.0
	_burrow_timer = 0.0
	collision_mask = 1 | 2
	if animated_sprite != null:
		animated_sprite.visible = true
		animated_sprite.position = Vector2.ZERO
	_charge_timer = 0.0
	if is_splitter:
		# Every peer hears the pop: _die runs host, single and
		# clients (die_network is call_local).
		UISoundManager.play_ui_sound("splitter_pop.wav")
	if _shield_sprite != null:
		_shield_sprite.visible = false
	if _caravan_mark != null:
		_caravan_mark.visible = false
	if _eclipse_mark != null:
		_eclipse_mark.visible = false
	if _caravan_sack != null:
		_caravan_sack.visible = false
	_noise_lures.clear()
	eclipse_active = false
	_echo_stun_timer = 0.0
	_clear_echo_stun_label()
	if animated_sprite != null:
		# Death must play even if the zombie died frozen mid-stun.
		animated_sprite.rotation = 0.0
		animated_sprite.speed_scale = 1.0
	network_alive = false
	hp = 0.0
	network_health = 0.0
	modulate = Color(0.502, 0.502, 0.502, 0.5)
	velocity = Vector2.ZERO
	collision_shape.set_deferred("disabled", true)
	navigation_agent.avoidance_enabled = false
	UISoundManager.play_ui_sound("zombie_death.wav")
	if animated_sprite.sprite_frames != null and animated_sprite.sprite_frames.has_animation("death"):
		animated_sprite.play("death")
		await animated_sprite.animation_finished
	if is_instance_valid(self):
		queue_free()


func _apply_network_state() -> void:
	if absf(network_health - _last_network_health) > 0.01:
		var damage_amount: float = _last_network_health - network_health
		var was_hurt: bool = network_health < _last_network_health
		_last_network_health = network_health
		hp = network_health
		if health.has_method("set_network_health"):
			health.call("set_network_health", network_health)
		if was_hurt and hp > 0.0:
			_hurt_flash_timer = 0.15
			_spawn_damage_number(damage_amount, false)
		_update_boss_enrage()
	if not network_alive:
		_die()


## Where the hero will be: plain velocity lead for a normal zombie;
## an adaptive one blends in the habitual velocity and the habitual
## dash (sniper prediction, owner example). The telegraph shows the
## lane either way, so a direction change still dodges.
func _predicted_target_position(target: GamePlayer,
		lead_time: float) -> Vector2:
	if not is_adaptive:
		return target.global_position + target.velocity * lead_time
	var predicted: Vector2 = AdaptiveHorde.predict_position(
			target.global_position, target.velocity,
			adaptive_habitual_velocity, adaptive_lead, lead_time)
	if not adaptive_strafe.is_empty():
		# He paces in a rhythm (any direction, both axes): replace
		# the linear guess on each patterned axis with where the
		# pattern actually puts him. The telegraph still shows the
		# lane -- break the rhythm to dodge.
		for axis: int in 2:
			var axis_pattern: Dictionary = adaptive_strafe.get(
					"x" if axis == 0 else "y", {})
			if axis_pattern.is_empty():
				continue
			var pattern: Vector2 = AdaptiveHorde.pattern_displacement(
					axis, float(axis_pattern.get("sign", 1.0)),
					float(axis_pattern.get("speed", 0.0)),
					float(axis_pattern.get("period", 0.0)),
					float(axis_pattern.get("to_flip", 0.0)), lead_time)
			if axis == 0:
				predicted.x = target.global_position.x + pattern.x \
						+ adaptive_lead.x
			else:
				predicted.y = target.global_position.y + pattern.y \
						+ adaptive_lead.y
	return predicted


func _begin_ambush_reveal() -> void:
	ambush_state = 3
	_ambush_reveal_timer = AMBUSH_REVEAL_SECONDS
	_windup_time = 0.0
	modulate = _base_modulate
	_show_alert_label()
	UISoundManager.play_ui_sound("weapon_swing.wav")


func _tick_ambush(delta: float) -> void:
	if ambush_state == 2:
		_ambush_wait_timer -= delta
		if _ambush_wait_timer <= 0.0:
			# The hero changed his route: give up the bush and hunt.
			# A wave must never stall on a zombie waiting forever.
			ambush_state = 0
			has_adaptive_goal = false
			modulate = _base_modulate
	elif ambush_state == 3:
		_ambush_reveal_timer -= delta
		if _ambush_reveal_timer <= 0.0:
			ambush_state = 0
			has_adaptive_goal = false
			modulate = _base_modulate


func _attack(target: GamePlayer) -> void:
	# Telegraph first, strike second: the zombie plants, flashes and
	# swells for ATTACK_WINDUP, then hits only if the hero is still in
	# reach -- dashing or strafing out makes it whiff.
	_can_attack = false
	is_attacking = true
	is_winding_up = true
	# Face the hero being struck: facing was only updated while moving,
	# so a zombie could swipe away from its target.
	facing_left = target.global_position.x < global_position.x
	_windup_interrupted = false
	_windup_time = 0.0
	_update_animation(false)
	await get_tree().create_timer(ATTACK_WINDUP).timeout
	is_winding_up = false
	if is_instance_valid(self) and not dead and not _windup_interrupted \
			and is_instance_valid(target) and target.hp > 0.0 \
			and not target.is_airborne and not target.is_hidden \
			and global_position.distance_to(target.global_position) \
				<= attack_range + ATTACK_STRIKE_TOLERANCE:
		target.take_contact_damage(attack_damage, global_position, 180.0)
	await get_tree().create_timer(attack_cooldown).timeout
	if is_instance_valid(self) and not dead:
		_can_attack = true
		is_attacking = false


## Runner lunge: crouch telegraph with the leap lane on the ground,
## aim locked at telegraph start (with lead, so running straight
## away still gets caught), then a leap faster than the hero runs.
## An early sidestep or a late dash both whiff it; a miss overshoots
## into a vulnerable recovery.
func _runner_lunge_attack(target: GamePlayer) -> void:
	_can_attack = false
	is_attacking = true
	is_winding_up = true
	special_action_code = SPECIAL_LUNGE_WINDUP
	var distance: float = global_position.distance_to(target.global_position)
	var lead_time: float = (LUNGE_WINDUP + distance / LUNGE_SPEED) * 0.85
	var predicted: Vector2 = _predicted_target_position(target, lead_time)
	telegraph_direction = (predicted - global_position).normalized()
	telegraph_length = LUNGE_SPEED * LUNGE_DURATION
	facing_left = telegraph_direction.x < 0.0
	_windup_interrupted = false
	_windup_time = 0.0
	_update_animation(false)
	await get_tree().create_timer(LUNGE_WINDUP).timeout
	is_winding_up = false
	var leapt: bool = false
	if is_instance_valid(self) and not dead and not _windup_interrupted \
			and not is_echo_stunned():
		leapt = true
		special_action_code = SPECIAL_LUNGE_LEAP
		_lunge_direction = telegraph_direction
		_lunge_timer = LUNGE_DURATION
		_lunge_has_hit = false
		_lunge_cooldown = LUNGE_COOLDOWN
		UISoundManager.play_ui_sound("weapon_swing.wav")
		await get_tree().create_timer(LUNGE_DURATION + 0.05).timeout
	else:
		_lunge_cooldown = maxf(_lunge_cooldown, 1.6)
	if not is_instance_valid(self):
		return
	special_action_code = SPECIAL_NONE
	telegraph_direction = Vector2.ZERO
	telegraph_length = 0.0
	await get_tree().create_timer(LUNGE_RECOVERY if leapt else 0.25).timeout
	if is_instance_valid(self) and not dead:
		_can_attack = true
		is_attacking = false


## Leap movement, host/single physics: swept hit check so 820 px/s
## cannot tunnel through the hero, one hit per leap (dash i-frames
## turn it into a whiff), walls stop the leap early.
func _process_lunge_leap(delta: float) -> void:
	var from_pos: Vector2 = global_position
	velocity = _lunge_direction * LUNGE_SPEED
	move_and_slide()
	network_position = global_position
	if not _lunge_has_hit:
		for node: Node in get_tree().get_nodes_in_group("player"):
			if not node is GamePlayer:
				continue
			var hero := node as GamePlayer
			if not hero.visible or hero.is_hidden or hero.is_airborne \
					or hero.hp <= 0.0:
				continue
			if AcidGlob._segment_distance(hero.global_position,
					from_pos, global_position) <= LUNGE_HIT_RADIUS:
				_lunge_has_hit = true
				hero.take_contact_damage(
						attack_damage * LUNGE_DAMAGE_MULTIPLIER,
						global_position - _lunge_direction * 40.0, 320.0)
				break
	_lunge_timer = maxf(0.0, _lunge_timer - delta)
	for i: int in get_slide_collision_count():
		var collision: KinematicCollision2D = get_slide_collision(i)
		if collision.get_normal().dot(_lunge_direction) < -0.5:
			_lunge_timer = 0.0
	if _lunge_timer <= 0.0:
		velocity = Vector2.ZERO
	_update_animation(false)


## Spitter attack: swell telegraph with a dashed aim line and the
## puddle ring at the predicted point, then a fast acid glob.
## Keeping running in a straight line gets hit; changing direction
## early or dashing late both dodge it.
func _spitter_attack(target: GamePlayer) -> void:
	_can_attack = false
	is_attacking = true
	is_winding_up = true
	special_action_code = SPECIAL_SPIT_WINDUP
	var distance: float = global_position.distance_to(target.global_position)
	var lead_time: float = (SPIT_WINDUP + distance / ACID_GLOB_SPEED) * 0.8
	var predicted: Vector2 = _predicted_target_position(target, lead_time)
	telegraph_direction = (predicted - global_position).normalized()
	telegraph_length = global_position.distance_to(predicted)
	facing_left = telegraph_direction.x < 0.0
	_windup_interrupted = false
	_windup_time = 0.0
	_update_animation(false)
	await get_tree().create_timer(SPIT_WINDUP).timeout
	is_winding_up = false
	special_action_code = SPECIAL_NONE
	if is_instance_valid(self) and not dead and not _windup_interrupted \
			and not is_echo_stunned():
		_spit_cooldown = SPIT_COOLDOWN
		_launch_acid_glob(telegraph_direction)
	else:
		_spit_cooldown = maxf(_spit_cooldown, 1.6)
	if not is_instance_valid(self):
		return
	telegraph_direction = Vector2.ZERO
	telegraph_length = 0.0
	await get_tree().create_timer(0.45).timeout
	if is_instance_valid(self) and not dead:
		_can_attack = true
		is_attacking = false


## Exploder fuse: plant, swell, ring on the ground for FUSE_SECONDS.
## Killing it, shoving it (melee knockback interrupt) or echo-stunning
## it defuses; otherwise it detonates where it stands.
func _exploder_fuse_attack(target: GamePlayer) -> void:
	_can_attack = false
	is_attacking = true
	is_winding_up = true
	special_action_code = SPECIAL_FUSE
	telegraph_direction = Vector2.RIGHT
	telegraph_length = BLAST_RADIUS
	facing_left = target.global_position.x < global_position.x
	_windup_interrupted = false
	_windup_time = 0.0
	_update_animation(false)
	UISoundManager.play_ui_sound("hit.wav")
	await get_tree().create_timer(FUSE_SECONDS).timeout
	is_winding_up = false
	if not is_instance_valid(self) or dead:
		return
	if _windup_interrupted or is_echo_stunned():
		Analytics.track("elite_event", {"elite": "exploder",
				"outcome": "defused"})
		special_action_code = SPECIAL_NONE
		telegraph_direction = Vector2.ZERO
		telegraph_length = 0.0
		await get_tree().create_timer(1.2).timeout
		if is_instance_valid(self) and not dead:
			_can_attack = true
			is_attacking = false
		return
	_detonate()


## Detonation (host/single): blast hurts heroes and the pack alike,
## falloff to 40% at the ring edge. No coin drop -- the zombie spent
## itself. Clients see the shared bomb-explosion visual via the game.
func _detonate() -> void:
	if dead or _exploded:
		return
	_exploded = true
	special_action_code = SPECIAL_NONE
	telegraph_direction = Vector2.ZERO
	telegraph_length = 0.0
	Analytics.track("elite_event", {"elite": "exploder",
			"outcome": "exploded"})
	var at: Vector2 = global_position
	var game: Node = _find_game()
	if game != null and game.has_method("spawn_elite_explosion_visual"):
		game.call("spawn_elite_explosion_visual", at, BLAST_RADIUS)
	else:
		UISoundManager.play_ui_sound("bomb_explosion.wav")
	for node: Node in get_tree().get_nodes_in_group("player"):
		if not node is GamePlayer:
			continue
		var hero := node as GamePlayer
		if not hero.visible or hero.is_hidden or hero.is_airborne or hero.hp <= 0.0:
			continue
		var dist: float = hero.global_position.distance_to(at)
		if dist <= BLAST_RADIUS:
			hero.take_contact_damage(
					blast_damage(attack_damage * BLAST_HERO_DAMAGE_MULT, dist),
					at, 430.0)
	for node: Node in get_tree().get_nodes_in_group("enemy"):
		if node == self or not node is GameZombie:
			continue
		var other := node as GameZombie
		if other.dead:
			continue
		var dist: float = other.global_position.distance_to(at)
		if dist <= BLAST_RADIUS:
			var dmg: float = blast_damage(BLAST_ZOMBIE_DAMAGE, dist)
			if other.is_boss:
				dmg *= 0.5
			other.take_damage(dmg, at, 380.0)
	# Spend itself without rewards or kill credit.
	hp = 0.0
	if NetworkManager.is_single:
		_die()
	else:
		die_network.rpc()


## Blast falloff: full at the centre, 40% at the ring edge, zero
## outside. Pure, unit-tested.
static func blast_damage(max_damage: float, distance: float) -> float:
	if distance > BLAST_RADIUS or max_damage <= 0.0:
		return 0.0
	var ratio: float = clampf(distance / BLAST_RADIUS, 0.0, 1.0)
	return max_damage * lerpf(1.0, 0.4, ratio)


## Eclipse feet: +18% but never past the cap, and never for the
## boss (enrage already speeds it) or the caravan (chase stays fair).
func _move_speed() -> float:
	if eclipse_active and not is_boss and not is_caravan:
		return minf(speed * ECLIPSE_SPEED_MULT, ECLIPSE_SPEED_CAP)
	return speed


func _launch_acid_glob(direction: Vector2) -> void:
	var from_pos: Vector2 = global_position + Vector2(0, -34)
	_spawn_acid_glob(from_pos, direction * ACID_GLOB_SPEED, true)
	UISoundManager.play_ui_sound("acid_spit.wav")
	if NetworkManager.is_host:
		sync_acid_glob.rpc(from_pos, direction * ACID_GLOB_SPEED)


@rpc("authority", "call_remote", "reliable")
func sync_acid_glob(from_pos: Vector2, glob_velocity: Vector2) -> void:
	_spawn_acid_glob(from_pos, glob_velocity, false)
	UISoundManager.play_ui_sound("acid_spit.wav")


func _spawn_acid_glob(from_pos: Vector2, glob_velocity: Vector2,
		authoritative: bool) -> void:
	var parent: Node = get_parent()
	if parent == null:
		return
	var glob := AcidGlob.new()
	glob.velocity = glob_velocity
	glob.damage = attack_damage * ACID_DAMAGE_MULTIPLIER
	glob.authoritative = authoritative and not NetworkManager.is_client
	parent.add_child(glob)
	glob.global_position = from_pos


## Ground telegraph node follows the replicated special-attack
## state, so host and clients draw the same lane/aim line. During
## the leap itself the runner leaves orange ghosts instead.
func _update_attack_telegraph(delta: float) -> void:
	if _telegraph == null:
		_telegraph = AttackTelegraph.new()
		_telegraph.name = "AttackTelegraph"
		add_child(_telegraph)
	var winding: bool = special_action_code == SPECIAL_LUNGE_WINDUP \
			or special_action_code == SPECIAL_SPIT_WINDUP \
			or special_action_code == SPECIAL_FUSE \
			or special_action_code == SPECIAL_CHARGE_WINDUP \
			or special_action_code == SPECIAL_MEND \
			or special_action_code == SPECIAL_BURROW \
			or special_action_code == SPECIAL_BURROW_EMERGE \
			or special_action_code == SPECIAL_LEAP_WINDUP \
			or special_action_code == SPECIAL_LEAP_AIR \
			or special_action_code == SPECIAL_HOOK_WINDUP \
			or special_action_code == SPECIAL_HOOK_REEL \
			or special_action_code == SPECIAL_BLINK_CHANNEL \
			or special_action_code == SPECIAL_BLINK_GONE \
			or special_action_code == SPECIAL_PLANT_CHANNEL \
			or special_action_code == SPECIAL_FROST_CHANNEL \
			or special_action_code == SPECIAL_LOB_CHANNEL \
			or special_action_code == SPECIAL_SHOCK_CHANNEL \
			or special_action_code == SPECIAL_VORTEX_CHANNEL \
			or special_action_code == SPECIAL_EMBER_CHANNEL
	# Boss windups telegraph too: stone arc + landing ring (kind 6),
	# bat strike ring (kind 7). Aim state replicates like the rest.
	var boss_kind: int = 0
	if boss_action_code == BOSS_ACTION_THROW_WINDUP:
		boss_kind = 6
	elif boss_action_code == BOSS_ACTION_BAT_WINDUP:
		boss_kind = 7
	_telegraph.visible = (winding or boss_kind != 0) \
			and telegraph_direction != Vector2.ZERO and not dead
	if _telegraph.visible:
		_telegraph.kind = boss_kind if boss_kind != 0 else special_action_code
		_telegraph.length = telegraph_length
		_telegraph.fan = boss_kind == 6 and boss_enraged
		_telegraph.rotation = telegraph_direction.angle()
	if (special_action_code == SPECIAL_LUNGE_LEAP \
			or special_action_code == SPECIAL_CHARGE_RUN \
			or special_action_code == SPECIAL_LEAP_AIR \
			or special_action_code == SPECIAL_BLINK_CHANNEL) \
			and not dead:
		_leap_ghost_timer -= delta
		if _leap_ghost_timer <= 0.0:
			_leap_ghost_timer = 0.03
			_spawn_leap_ghost()


func _spawn_leap_ghost() -> void:
	var parent: Node = get_parent()
	if parent == null or animated_sprite == null \
			or animated_sprite.sprite_frames == null:
		return
	var texture: Texture2D = animated_sprite.sprite_frames.get_frame_texture(
			animated_sprite.animation, animated_sprite.frame)
	if texture == null:
		return
	var ghost := Sprite2D.new()
	ghost.texture = texture
	ghost.flip_h = animated_sprite.flip_h
	ghost.global_position = global_position
	ghost.scale = animated_sprite.scale
	ghost.z_index = 1
	ghost.modulate = Color(1.0, 0.45, 0.85, 0.45) \
		if special_action_code == SPECIAL_BLINK_CHANNEL \
		else Color(0.875, 0.545, 0.325, 0.45)
	parent.add_child(ghost)
	var tween: Tween = ghost.create_tween()
	tween.tween_property(ghost, "modulate:a", 0.0, 0.22)
	tween.tween_callback(ghost.queue_free)


func _apply_spitter_look() -> void:
	if _spitter_mark != null:
		return
	if animated_sprite != null:
		# Dedicated bulky spitter tree with the acid-orb belly in
		# both seasons; winter wears the Santa hat.
		animated_sprite.sprite_frames = _koryaga_frames(
				"spitter", WinterTheme.is_active())
	_base_modulate = Color.WHITE
	_base_sprite_scale = 1.08
	modulate = _base_modulate
	if animated_sprite != null:
		animated_sprite.scale = Vector2.ONE * _base_sprite_scale
		animated_sprite.speed_scale = 0.9
	_spitter_mark = SpitterMark.new()
	_spitter_mark.name = "SpitterMark"
	add_child(_spitter_mark)


func _apply_exploder_look() -> void:
	if _exploder_mark != null:
		return
	_base_modulate = EXPLODER_TINT
	_base_sprite_scale = 1.18
	modulate = _base_modulate
	if animated_sprite != null:
		animated_sprite.scale = Vector2.ONE * _base_sprite_scale
		animated_sprite.speed_scale = 0.95
	_exploder_mark = ExploderMark.new()
	_exploder_mark.name = "ExploderMark"
	add_child(_exploder_mark)


func _apply_shieldbearer_look() -> void:
	if _shield_mark != null:
		return
	_base_modulate = SHIELDBEARER_TINT
	_base_sprite_scale = 1.18
	modulate = _base_modulate
	if animated_sprite != null:
		animated_sprite.scale = Vector2.ONE * _base_sprite_scale
		animated_sprite.speed_scale = 0.9
	shield_facing = Vector2.LEFT if facing_left else Vector2.RIGHT
	_shield_mark = ShieldMark.new()
	_shield_mark.name = "ShieldMark"
	add_child(_shield_mark)
	_shield_sprite = Sprite2D.new()
	_shield_sprite.name = "ShieldSprite"
	_shield_sprite.texture = load(SHIELD_TEXTURES[0]) as Texture2D
	_shield_sprite.scale = Vector2.ONE * 0.74
	_shield_sprite.z_index = 2
	add_child(_shield_sprite)
	_update_shield_visual(0.0)


## Cosine between the shield facing and the direction the hit came
## from; > SHIELD_BLOCK_DOT means the hit lands on the shield face.
func _shield_front_dot(source_pos: Vector2) -> float:
	if source_pos == Vector2.ZERO:
		return -1.0
	var to_source: Vector2 = source_pos - global_position
	if to_source.length_squared() < 1.0:
		return -1.0
	return shield_facing.normalized().dot(to_source.normalized())


## A light hit (bullet, ricochet) on the shield face is blocked.
## Heavy hits smash through; an echo-stunned shieldbearer drops
## its guard entirely.
func shield_blocks_hit(source_pos: Vector2, knockback_force: float) -> bool:
	return is_shieldbearer and not _shield_broken and _shield_hp > 0.0 \
			and not is_echo_stunned() \
			and knockback_force < SHIELD_HEAVY_KNOCKBACK \
			and _shield_front_dot(source_pos) > SHIELD_BLOCK_DOT


func _break_shield() -> void:
	if _shield_broken:
		return
	_shield_broken = true
	_shield_hp = 0.0
	shield_ratio = 0.0
	speed *= 1.15
	UISoundManager.play_ui_sound("shield_break.wav")
	Analytics.track("elite_event", {"elite": "shieldbearer",
			"outcome": "shield_broken"})


## Host: the shield tracks the hero at a limited turn rate, so a
## dash behind it genuinely opens the back before it swings round.
func _tick_shield(delta: float) -> void:
	if not is_shieldbearer or _shield_broken or is_echo_stunned():
		return
	var desired: Vector2 = Vector2.ZERO
	if _is_current_target_valid():
		desired = _current_target.global_position - global_position
	elif velocity.length_squared() > 100.0:
		desired = velocity
	if desired.length_squared() < 1.0:
		return
	var turn: float = clampf(angle_difference(shield_facing.angle(),
			desired.angle()), -SHIELD_TURN_RATE * delta,
			SHIELD_TURN_RATE * delta)
	shield_facing = shield_facing.rotated(turn).normalized()


## Clients and host alike: cone, crack stage, flash, break fall.
func _update_shield_visual(delta: float) -> void:
	_shield_visual_time += delta
	_shield_flash_timer = maxf(0.0, _shield_flash_timer - delta)
	var broken: bool = _shield_broken or shield_ratio <= 0.0
	if _shield_mark != null:
		_shield_mark.facing_angle = shield_facing.angle()
		_shield_mark.shield_up = not broken and not is_echo_stunned()
	if _shield_sprite == null:
		return
	if broken:
		if not _shield_fall_started:
			_shield_fall_started = true
			var fall := create_tween()
			fall.set_parallel(true)
			fall.tween_property(_shield_sprite, "position",
					_shield_sprite.position + shield_facing * 46.0
					+ Vector2(0, 34), 0.45) \
					.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			fall.tween_property(_shield_sprite, "rotation",
					_shield_sprite.rotation + 1.9, 0.45)
			fall.tween_property(_shield_sprite, "modulate:a", 0.0, 0.45)
			fall.chain().tween_callback(_shield_sprite.hide)
		return
	var stage: int = 0 if shield_ratio > 0.66 else (1 if shield_ratio > 0.33 else 2)
	var texture: Texture2D = load(SHIELD_TEXTURES[stage]) as Texture2D
	if _shield_sprite.texture != texture:
		_shield_sprite.texture = texture
	var lowered: bool = is_echo_stunned()
	var bob: float = sin(_shield_visual_time * 7.0) * 2.5
	var shake: Vector2 = Vector2.ZERO
	if _shield_flash_timer > 0.0:
		shake = Vector2(randf_range(-3.0, 3.0), randf_range(-3.0, 3.0))
	_shield_sprite.position = shield_facing * (24.0 if lowered else 36.0) \
			+ Vector2(0, 8.0 + bob) + shake
	_shield_sprite.rotation = shield_facing.x * 0.16 \
			+ (0.55 if lowered else 0.0)
	_shield_sprite.modulate = Color(2.0, 2.0, 2.0) \
			if _shield_flash_timer > 0.0 else Color.WHITE


func _apply_splitter_look() -> void:
	if _splitter_mark != null:
		return
	_base_modulate = SPLITTER_TINT
	_base_sprite_scale = SPLIT_MINI_SCALE if is_split_mini else 1.24
	modulate = _base_modulate
	if animated_sprite != null:
		animated_sprite.scale = Vector2.ONE * _base_sprite_scale
		animated_sprite.speed_scale = 1.35 if is_split_mini else 0.9
	if is_split_mini:
		# Born in a pop: scale in over a blink instead of appearing
		# full-size inside the hero's face (see visual branch).
		_split_birth_timer = 0.28
	_splitter_mark = SplitterMark.new()
	_splitter_mark.name = "SplitterMark"
	_splitter_mark.mini = is_split_mini
	add_child(_splitter_mark)


func _apply_charger_look() -> void:
	if _charger_mark != null:
		return
	_base_modulate = CHARGER_TINT
	_base_sprite_scale = 1.22
	modulate = _base_modulate
	if animated_sprite != null:
		animated_sprite.scale = Vector2.ONE * _base_sprite_scale
		animated_sprite.speed_scale = 0.85
	_charger_mark = ChargerMark.new()
	_charger_mark.name = "ChargerMark"
	add_child(_charger_mark)


## Charger attack: pawing windup with the exact trample lane on the
## ground, aim locked with a little lead, then a charge faster than
## the hero runs. Sidestep and it ploughs through its own pack;
## bait it into a wall and the crash stuns it.
func _charger_charge_attack(target: GamePlayer) -> void:
	_can_attack = false
	is_attacking = true
	is_winding_up = true
	special_action_code = SPECIAL_CHARGE_WINDUP
	var distance: float = global_position.distance_to(target.global_position)
	var lead_time: float = (CHARGE_WINDUP + distance / CHARGE_SPEED) * 0.45
	var predicted: Vector2 = _predicted_target_position(target, lead_time)
	telegraph_direction = (predicted - global_position).normalized()
	telegraph_length = CHARGE_SPEED * CHARGE_DURATION
	facing_left = telegraph_direction.x < 0.0
	_windup_interrupted = false
	_windup_time = 0.0
	_update_animation(false)
	UISoundManager.play_ui_sound("charger_snort.wav")
	await get_tree().create_timer(CHARGE_WINDUP).timeout
	is_winding_up = false
	var charged: bool = false
	if is_instance_valid(self) and not dead and not _windup_interrupted \
			and not is_echo_stunned():
		charged = true
		special_action_code = SPECIAL_CHARGE_RUN
		_charge_direction = telegraph_direction
		_charge_timer = CHARGE_DURATION
		_charge_has_hit_hero = false
		_charge_trampled.clear()
		_charge_trample_kills = 0
		_charge_crashed = false
		_charge_cooldown = CHARGE_COOLDOWN
		await get_tree().create_timer(CHARGE_DURATION + 0.05).timeout
	else:
		_charge_cooldown = maxf(_charge_cooldown, 1.6)
	if not is_instance_valid(self):
		return
	special_action_code = SPECIAL_NONE
	telegraph_direction = Vector2.ZERO
	telegraph_length = 0.0
	if charged and not dead:
		Analytics.track("elite_event", {"elite": "charger",
				"outcome": "crashed" if _charge_crashed else "charged"})
		var game: Node = _find_game()
		if game != null and game.has_method("note_charger_trample"):
			game.call("note_charger_trample", _charge_trample_kills)
	await get_tree().create_timer(CHARGE_RECOVERY if charged else 0.25).timeout
	if is_instance_valid(self) and not dead:
		_can_attack = true
		is_attacking = false


## Charge movement, host/single physics: swept checks so 640 px/s
## cannot tunnel -- hero takes one heavy hit, every zombie in the
## lane is trampled once (boss/elites a chunk, caravan exempt),
## a wall stops the charge and crashes the charger into a stun.
func _process_charge_run(delta: float) -> void:
	var from_pos: Vector2 = global_position
	velocity = _charge_direction * CHARGE_SPEED
	move_and_slide()
	network_position = global_position
	if not _charge_has_hit_hero:
		for node: Node in get_tree().get_nodes_in_group("player"):
			if not node is GamePlayer:
				continue
			var hero := node as GamePlayer
			if not hero.visible or hero.is_hidden or hero.is_airborne \
					or hero.hp <= 0.0:
				continue
			if AcidGlob._segment_distance(hero.global_position,
					from_pos, global_position) <= CHARGE_HIT_RADIUS:
				_charge_has_hit_hero = true
				hero.take_contact_damage(
						attack_damage * CHARGE_HERO_DAMAGE_MULT,
						global_position - _charge_direction * 40.0, 460.0)
				break
	for node: Node in get_tree().get_nodes_in_group("enemy"):
		if node == self or not node is GameZombie:
			continue
		var other := node as GameZombie
		if other.dead or other.is_caravan:
			continue
		if _charge_trampled.has(other.get_instance_id()):
			continue
		if AcidGlob._segment_distance(other.global_position,
				from_pos, global_position) <= CHARGE_HIT_RADIUS:
			_charge_trampled[other.get_instance_id()] = true
			var dmg: float = CHARGE_TRAMPLE_DAMAGE
			if other.is_boss or other.is_exploder \
					or other.is_shieldbearer or other.is_splitter \
					or other.is_charger or other.is_mender \
					or other.is_burrower:
				dmg *= 0.5
			var side: float = signf(_charge_direction.orthogonal().dot(
					other.global_position - global_position))
			if side == 0.0:
				side = 1.0
			var was_alive: bool = not other.dead
			other.take_damage(dmg, global_position
					- _charge_direction.orthogonal() * side * 30.0, 420.0)
			if was_alive and other.dead:
				_charge_trample_kills += 1
	_charge_timer = maxf(0.0, _charge_timer - delta)
	for i: int in get_slide_collision_count():
		var collision: KinematicCollision2D = get_slide_collision(i)
		if collision.get_normal().dot(_charge_direction) < -0.5:
			if _charge_timer > 0.0 and not _charge_crashed:
				_charge_crashed = true
				UISoundManager.play_ui_sound("charger_crash.wav")
				apply_echo_stun(CHARGE_CRASH_STUN)
			_charge_timer = 0.0
	if _charge_timer <= 0.0:
		velocity = Vector2.ZERO
	_update_animation(false)

func _apply_mender_look() -> void:
	if _mender_mark != null:
		return
	_base_modulate = MENDER_TINT
	_base_sprite_scale = 1.14
	modulate = _base_modulate
	if animated_sprite != null:
		animated_sprite.scale = Vector2.ONE * _base_sprite_scale
	_mender_mark = MenderMark.new()
	_mender_mark.name = "MenderMark"
	add_child(_mender_mark)


func _apply_burrower_look() -> void:
	if _burrower_mark != null:
		return
	_base_modulate = BURROWER_TINT
	_base_sprite_scale = 1.12
	modulate = _base_modulate
	if animated_sprite != null:
		animated_sprite.scale = Vector2.ONE * _base_sprite_scale
		animated_sprite.speed_scale = 0.95
	_burrower_mark = BurrowerMark.new()
	_burrower_mark.name = "BurrowerMark"
	add_child(_burrower_mark)


func _apply_leaper_look() -> void:
	if _leaper_mark != null:
		return
	_base_modulate = LEAPER_TINT
	_base_sprite_scale = 1.12
	modulate = _base_modulate
	if animated_sprite != null:
		animated_sprite.scale = Vector2.ONE * _base_sprite_scale
		animated_sprite.speed_scale = 1.05
	_leaper_mark = LeaperMark.new()
	_leaper_mark.name = "LeaperMark"
	add_child(_leaper_mark)


## Leaper attack: crouch with the exact landing ring on the
## predicted hero spot, then arc through the air and slam down.
## Moving during the crouch or the flight both dodge the ring;
## baiting it into the horde shoves the pack instead.
func _leaper_leap_attack(target: GamePlayer) -> void:
	_can_attack = false
	is_attacking = true
	is_winding_up = true
	special_action_code = SPECIAL_LEAP_WINDUP
	var aim: Vector2 = _predicted_target_position(target,
			(LEAP_WINDUP + LEAP_FLIGHT) * 0.45)
	aim = _zone_clamped_point(aim)
	telegraph_direction = (aim - global_position).normalized()
	if telegraph_direction == Vector2.ZERO:
		telegraph_direction = Vector2.RIGHT
	telegraph_length = global_position.distance_to(aim)
	facing_left = telegraph_direction.x < 0.0
	_windup_interrupted = false
	_windup_time = 0.0
	_update_animation(false)
	UISoundManager.play_ui_sound("leap_crouch.wav")
	await get_tree().create_timer(LEAP_WINDUP).timeout
	is_winding_up = false
	if not is_instance_valid(self):
		return
	if dead or _windup_interrupted or is_echo_stunned():
		special_action_code = SPECIAL_NONE
		telegraph_direction = Vector2.ZERO
		telegraph_length = 0.0
		_leap_cooldown = maxf(_leap_cooldown, 2.0)
		await get_tree().create_timer(0.25).timeout
		if is_instance_valid(self) and not dead:
			_can_attack = true
			is_attacking = false
		return
	# Airborne: flies over obstacles to the locked ring.
	special_action_code = SPECIAL_LEAP_AIR
	_leap_from = global_position
	_leap_to = aim
	_leap_timer = LEAP_FLIGHT
	_leap_air_time = 0.0
	_leap_cooldown = LEAP_COOLDOWN
	collision_mask = 0
	UISoundManager.play_ui_sound("leap_jump.wav")
	while _leap_timer > 0.0 and is_instance_valid(self) and not dead:
		await get_tree().create_timer(0.05).timeout
	if not is_instance_valid(self):
		return
	_leap_timer = 0.0
	if dead:
		return
	_leap_land()


## Leap flight, host/single physics: straight arc to the locked
## ring; the shrinking telegraph length replicates so clients
## watch the same ring close in.
func _process_leap_air(delta: float) -> void:
	knockback_velocity = Vector2.ZERO
	_leap_timer = maxf(0.0, _leap_timer - delta)
	var t: float = 1.0 - _leap_timer / LEAP_FLIGHT
	global_position = _leap_from.lerp(_leap_to, clampf(t, 0.0, 1.0))
	network_position = global_position
	telegraph_length = global_position.distance_to(_leap_to)
	velocity = Vector2.ZERO
	_update_animation(false)


## Landing slam (host/single): hero inside the ring takes a
## heavy hit, the pack inside is shoved (elites/boss half,
## caravan exempt), crater + dust sell the impact.
func _leap_land() -> void:
	special_action_code = SPECIAL_NONE
	telegraph_direction = Vector2.ZERO
	telegraph_length = 0.0
	collision_mask = 1 | 2
	global_position = _leap_to
	network_position = global_position
	if animated_sprite != null:
		animated_sprite.position = Vector2.ZERO
		animated_sprite.scale = _base_sprite_scale \
				* Vector2(1.25, 0.75)
		var pop: Tween = animated_sprite.create_tween()
		pop.tween_property(animated_sprite, "scale",
				Vector2.ONE * _base_sprite_scale, 0.22) \
				.set_trans(Tween.TRANS_BACK) \
				.set_ease(Tween.EASE_OUT)
	UISoundManager.play_ui_sound("leap_land.wav")
	var parent: Node = get_parent()
	if parent != null:
		var crater := BossCrater.new()
		parent.add_child(crater)
		crater.global_position = global_position
	var outcome: String = "dodged"
	for node: Node in get_tree().get_nodes_in_group("player"):
		if not node is GamePlayer:
			continue
		var hero := node as GamePlayer
		if not hero.visible or hero.is_hidden or hero.is_airborne \
				or hero.hp <= 0.0:
			continue
		if hero.global_position.distance_to(global_position) \
				<= LEAP_RADIUS:
			outcome = "landed"
			hero.take_contact_damage(
					attack_damage * LEAP_HERO_DAMAGE_MULT,
					global_position, 420.0)
	for node: Node in get_tree().get_nodes_in_group("enemy"):
		if node == self or not node is GameZombie:
			continue
		var other := node as GameZombie
		if other.dead or other.is_caravan:
			continue
		if other.global_position.distance_to(global_position) \
				<= LEAP_RADIUS:
			var dmg: float = LEAP_PACK_DAMAGE
			if other.is_boss or other.is_exploder \
					or other.is_shieldbearer \
					or other.is_splitter or other.is_charger \
					or other.is_mender or other.is_burrower \
					or other.is_leaper or other.is_hooker or other.is_blinker or other.is_thief or other.is_planter or other.is_freezer or other.is_lobber or other.is_shocker or other.is_vortex or other.is_ember:
				dmg *= 0.5
			other.take_damage(dmg, global_position, 380.0)
	Analytics.track("elite_event", {"elite": "leaper",
			"outcome": outcome})
	await get_tree().create_timer(LEAP_RECOVERY).timeout
	if is_instance_valid(self) and not dead:
		_can_attack = true
		is_attacking = false


func _apply_hooker_look() -> void:
	if _hooker_mark != null:
		return
	_base_modulate = HOOKER_TINT
	_base_sprite_scale = 1.10
	modulate = _base_modulate
	if animated_sprite != null:
		animated_sprite.scale = Vector2.ONE * _base_sprite_scale
		animated_sprite.speed_scale = 1.0
	_hooker_mark = HookerMark.new()
	_hooker_mark.name = "HookerMark"
	add_child(_hooker_mark)


## Hooker attack: cast with the exact catch ring on the predicted
## hero spot, then reel a caught hero toward the pack. Sidestep
## the ring, dash to snap the chain, echo/shove interrupt the
## cast; killing it mid-reel earns the thirteenth secret.
func _hooker_hook_attack(target: GamePlayer) -> void:
	_can_attack = false
	is_attacking = true
	is_winding_up = true
	special_action_code = SPECIAL_HOOK_WINDUP
	var aim: Vector2 = _predicted_target_position(target,
			HOOK_WINDUP * 0.55)
	aim = _zone_clamped_point(aim)
	telegraph_direction = (aim - global_position).normalized()
	if telegraph_direction == Vector2.ZERO:
		telegraph_direction = Vector2.RIGHT
	telegraph_length = global_position.distance_to(aim)
	facing_left = telegraph_direction.x < 0.0
	_windup_interrupted = false
	_windup_time = 0.0
	_update_animation(false)
	UISoundManager.play_ui_sound("hook_cast.wav")
	await get_tree().create_timer(HOOK_WINDUP).timeout
	is_winding_up = false
	if not is_instance_valid(self):
		return
	if dead or _windup_interrupted or is_echo_stunned():
		special_action_code = SPECIAL_NONE
		telegraph_direction = Vector2.ZERO
		telegraph_length = 0.0
		_hook_cooldown = maxf(_hook_cooldown, 2.0)
		await get_tree().create_timer(0.25).timeout
		if is_instance_valid(self) and not dead:
			_can_attack = true
			is_attacking = false
		return
	_hook_cooldown = HOOK_COOLDOWN
	var outcome: String = "missed"
	if is_instance_valid(target) and not target.is_hidden \
			and not target.is_airborne and target.hp > 0.0 \
			and target.global_position.distance_to(aim) \
				<= HOOK_CATCH_RADIUS:
		outcome = "reeled"
		special_action_code = SPECIAL_HOOK_REEL
		is_winding_up = true
		_windup_time = 0.0
		UISoundManager.play_ui_sound("hook_catch.wav")
		var reel_left: float = HOOK_REEL_TIME
		while reel_left > 0.0 and is_instance_valid(self) \
				and not dead and is_instance_valid(target) \
				and target.hp > 0.0:
			if _windup_interrupted or is_echo_stunned():
				outcome = "snapped"
				break
			if target.is_dashing():
				outcome = "snapped"
				UISoundManager.play_ui_sound("hook_snap.wav")
				break
			var to_hooker: Vector2 = global_position \
					- target.global_position
			if to_hooker.length() <= HOOK_REEL_STOP:
				break
			telegraph_direction = -to_hooker.normalized()
			telegraph_length = to_hooker.length()
			target.global_position += to_hooker.normalized() \
					* HOOK_REEL_SPEED * 0.05
			reel_left -= 0.05
			await get_tree().create_timer(0.05).timeout
		is_winding_up = false
	if not is_instance_valid(self) or dead:
		return
	Analytics.track("elite_event", {"elite": "hooker",
			"outcome": outcome})
	special_action_code = SPECIAL_NONE
	telegraph_direction = Vector2.ZERO
	telegraph_length = 0.0
	await get_tree().create_timer(HOOK_RECOVERY).timeout
	if is_instance_valid(self) and not dead:
		_can_attack = true
		is_attacking = false



func _apply_blinker_look() -> void:
	if _blinker_mark != null:
		return
	_base_modulate = BLINKER_TINT
	_base_sprite_scale = 1.10
	modulate = _base_modulate
	if animated_sprite != null:
		animated_sprite.scale = Vector2.ONE * _base_sprite_scale
		animated_sprite.speed_scale = 1.05
	_blinker_mark = BlinkerMark.new()
	_blinker_mark.name = "BlinkerMark"
	add_child(_blinker_mark)


## Blinker attack: channel a portal ring behind the predicted
## hero spot, vanish, appear inside it with a slam. Watch the
## ring, not the zombie: dash out, bait it into the pack, or
## kill it right as it appears for the fifteenth secret.
## Shove/echo interrupt the channel; echo in the gone beat
## cancels the slam but it still appears.
func _blinker_blink_attack(target: GamePlayer) -> void:
	_can_attack = false
	is_attacking = true
	is_winding_up = true
	special_action_code = SPECIAL_BLINK_CHANNEL
	var predicted: Vector2 = _predicted_target_position(target,
			BLINK_CHANNEL * 0.5)
	var behind_dir: Vector2 = predicted - global_position
	if behind_dir.length_squared() < 1.0:
		behind_dir = Vector2.RIGHT
	var aim: Vector2 = _zone_clamped_point(
			predicted + behind_dir.normalized() * BLINK_BEHIND)
	telegraph_direction = (aim - global_position).normalized()
	if telegraph_direction == Vector2.ZERO:
		telegraph_direction = Vector2.RIGHT
	telegraph_length = global_position.distance_to(aim)
	facing_left = telegraph_direction.x < 0.0
	_windup_interrupted = false
	_windup_time = 0.0
	_update_animation(false)
	UISoundManager.play_ui_sound("blink_channel.wav")
	await get_tree().create_timer(BLINK_CHANNEL).timeout
	is_winding_up = false
	if not is_instance_valid(self):
		return
	if dead or _windup_interrupted or is_echo_stunned():
		special_action_code = SPECIAL_NONE
		telegraph_direction = Vector2.ZERO
		telegraph_length = 0.0
		modulate = _base_modulate
		_blink_cooldown = maxf(_blink_cooldown, 2.0)
		await get_tree().create_timer(0.25).timeout
		if is_instance_valid(self) and not dead:
			_can_attack = true
			is_attacking = false
		return
	_blink_cooldown = BLINK_COOLDOWN
	# Gone beat: body nowhere, ring burns at the destination;
	# clients hide the sprite from the replicated code and their
	# position lerp crosses while it is invisible.
	special_action_code = SPECIAL_BLINK_GONE
	collision_mask = 0
	velocity = Vector2.ZERO
	knockback_velocity = Vector2.ZERO
	UISoundManager.play_ui_sound("blink_vanish.wav")
	await get_tree().create_timer(BLINK_GONE_TIME).timeout
	if not is_instance_valid(self):
		return
	collision_mask = 1 | 2
	if dead:
		special_action_code = SPECIAL_NONE
		telegraph_direction = Vector2.ZERO
		telegraph_length = 0.0
		return
	var slam_cancelled: bool = _windup_interrupted \
			or is_echo_stunned()
	global_position = aim
	network_position = global_position
	_blink_appeared_msec = Time.get_ticks_msec()
	special_action_code = SPECIAL_NONE
	telegraph_direction = Vector2.ZERO
	telegraph_length = 0.0
	modulate = _base_modulate
	if is_instance_valid(target):
		facing_left = target.global_position.x < global_position.x
	if animated_sprite != null:
		animated_sprite.visible = true
		animated_sprite.scale = _base_sprite_scale \
				* Vector2(1.30, 0.72)
		var pop: Tween = animated_sprite.create_tween()
		pop.tween_property(animated_sprite, "scale",
				Vector2.ONE * _base_sprite_scale, 0.22) \
				.set_trans(Tween.TRANS_BACK) \
				.set_ease(Tween.EASE_OUT)
	UISoundManager.play_ui_sound("blink_pop.wav")
	var outcome: String = "dodged"
	if not slam_cancelled:
		for node: Node in get_tree().get_nodes_in_group("player"):
			if not node is GamePlayer:
				continue
			var hero := node as GamePlayer
			if not hero.visible or hero.is_hidden \
					or hero.is_airborne or hero.hp <= 0.0:
				continue
			if hero.global_position.distance_to(global_position) \
					<= BLINK_RADIUS:
				outcome = "landed"
				hero.take_contact_damage(
						attack_damage * BLINK_HERO_DAMAGE_MULT,
						global_position, 420.0)
		for node: Node in get_tree().get_nodes_in_group("enemy"):
			if node == self or not node is GameZombie:
				continue
			var other := node as GameZombie
			if other.dead or other.is_caravan:
				continue
			if other.global_position.distance_to(global_position) \
					<= BLINK_RADIUS:
				var dmg: float = BLINK_PACK_DAMAGE
				if other.is_boss or other.is_exploder \
						or other.is_shieldbearer \
						or other.is_splitter or other.is_charger \
						or other.is_mender or other.is_burrower \
						or other.is_leaper or other.is_hooker \
						or other.is_blinker or other.is_thief or other.is_planter or other.is_freezer or other.is_lobber or other.is_shocker or other.is_vortex or other.is_ember:
					dmg *= 0.5
				other.take_damage(dmg, global_position, 380.0)
	Analytics.track("elite_event", {"elite": "blinker",
			"outcome": outcome})
	await get_tree().create_timer(BLINK_RECOVERY).timeout
	if is_instance_valid(self) and not dead:
		_can_attack = true
		is_attacking = false


func _apply_thief_look() -> void:
	if _thief_mark != null:
		return
	_base_modulate = THIEF_TINT
	_base_sprite_scale = 1.02
	modulate = _base_modulate
	if animated_sprite != null:
		animated_sprite.scale = Vector2.ONE * _base_sprite_scale
		animated_sprite.speed_scale = 1.15
	_thief_mark = ThiefMark.new()
	_thief_mark.name = "ThiefMark"
	add_child(_thief_mark)
	_thief_sack = Sprite2D.new()
	_thief_sack.name = "ThiefSack"
	_thief_sack.texture = load(CARAVAN_SACK_TEXTURE) as Texture2D
	_thief_sack.scale = Vector2.ONE * 0.40
	_thief_sack.position = Vector2(32.0, 0.0)
	_thief_sack.rotation = 0.18
	_thief_sack.z_index = 2
	_thief_sack.visible = false
	add_child(_thief_sack)


## Thief attack: instead of a bite it snatches match coins off
## the hero (never banked coins, never more than he carries)
## and bolts. The flee clock is the chase: kill it before it
## runs out and the coins drop back; let it slip away and it
## keeps them, then hunts again after the cooldown.
func _thief_steal_attack(target: GamePlayer) -> void:
	_can_attack = false
	is_attacking = true
	is_winding_up = true
	facing_left = target.global_position.x < global_position.x
	_windup_interrupted = false
	_windup_time = 0.0
	_update_animation(false)
	await get_tree().create_timer(ATTACK_WINDUP).timeout
	is_winding_up = false
	if not is_instance_valid(self) or dead:
		return
	if not _windup_interrupted and not is_echo_stunned() \
			and is_instance_valid(target) and target.hp > 0.0 \
			and not target.is_airborne and not target.is_hidden \
			and target.coins > 0 \
			and global_position.distance_to(target.global_position) \
				<= attack_range + ATTACK_STRIKE_TOLERANCE:
		var snatched: int = mini(THIEF_STEAL_MAX, target.coins)
		target.coins -= snatched
		stolen_coins += snatched
		_steal_msec = Time.get_ticks_msec()
		_flee_timer = THIEF_FLEE_SECONDS
		_steal_cooldown = THIEF_COOLDOWN
		special_action_code = SPECIAL_THIEF_FLEE
		telegraph_direction = (global_position \
				- target.global_position).normalized()
		if telegraph_direction == Vector2.ZERO:
			telegraph_direction = Vector2.RIGHT
		telegraph_length = float(snatched)
		UISoundManager.play_ui_sound("thief_snatch.wav")
		Analytics.track("elite_event", {"elite": "thief",
				"outcome": "stole"})
		var game: Node = _find_game()
		if game != null and game.has_method("note_thief_stole"):
			game.call("note_thief_stole", snatched)
	else:
		_steal_cooldown = maxf(_steal_cooldown, 1.5)
	await get_tree().create_timer(0.25).timeout
	if is_instance_valid(self) and not dead:
		_can_attack = true
		is_attacking = false


## Flee movement, host/single physics: straight away from the
## nearest hero, bent toward the arena centre like the caravan
## so the chase loops instead of pinning on a border. Faster
## than its hunting speed, still slower than the hero -- the
## catch is about cutting the corner, not raw pace. Echo stun
## plants it: a free catch window. Clock out: it keeps the
## coins and turns hunter again.
func _process_thief_flee(delta: float) -> void:
	_flee_timer -= delta
	if _flee_timer <= 0.0:
		_flee_timer = 0.0
		special_action_code = SPECIAL_NONE
		telegraph_direction = Vector2.ZERO
		telegraph_length = 0.0
		if stolen_coins > 0:
			Analytics.track("elite_event", {"elite": "thief",
					"outcome": "escaped"})
			UISoundManager.play_ui_sound("thief_escape.wav")
		stolen_coins = 0
		velocity = Vector2.ZERO
		_update_animation(false)
		return
	if is_echo_stunned():
		velocity = Vector2.ZERO
		navigation_agent.velocity = Vector2.ZERO
		_update_animation(false)
		return
	var hero: GamePlayer = _find_nearest_alive_player(INF)
	if hero == null:
		velocity = Vector2.ZERO
		_update_animation(false)
		return
	var centre: Vector2 = global_position
	var game: Node = _find_game()
	if game != null and "zone_center" in game:
		centre = game.get("zone_center")
	var heading: Vector2 = caravan_flee_direction(
			global_position, hero.global_position, centre)
	telegraph_direction = heading
	if _thief_sack != null:
		_thief_sack.position = Vector2(
				-32.0 if heading.x > 0.0 else 32.0, 0.0)
		_thief_sack.rotation = -0.18 if heading.x > 0.0 else 0.18
	# Direct velocity at flee speed (the steering helper moves
	# at hunting speed); slide keeps it out of walls.
	velocity = heading * THIEF_FLEE_SPEED \
			* _resin_speed_multiplier() + knockback_velocity
	if absf(heading.x) > 0.05:
		facing_left = heading.x < 0.0
	_ai_moving = true
	move_and_slide()
	network_position = global_position
	_update_animation(true)


func _apply_planter_look() -> void:
	if _planter_mark != null:
		return
	_base_modulate = PLANTER_TINT
	_base_sprite_scale = 1.08
	modulate = _base_modulate
	if animated_sprite != null:
		animated_sprite.scale = Vector2.ONE * _base_sprite_scale
		animated_sprite.speed_scale = 1.0
	_planter_mark = PlanterMark.new()
	_planter_mark.name = "PlanterMark"
	add_child(_planter_mark)


## Planter attack: channel the blast ring on the predicted hero
## spot, then plant the ticking bomb there. Dash out of the ring
## or bait it into the horde -- the blast hurts its own pack, and
## five pack kills from one bomb earn the seventeenth secret.
## Shove/echo interrupt the channel; a planted bomb ticks on
## even if the planter dies right after.
func _planter_plant_attack(target: GamePlayer) -> void:
	_can_attack = false
	is_attacking = true
	is_winding_up = true
	special_action_code = SPECIAL_PLANT_CHANNEL
	var aim: Vector2 = _predicted_target_position(target,
			PLANT_CHANNEL * 0.5)
	aim = _zone_clamped_point(aim)
	telegraph_direction = (aim - global_position).normalized()
	if telegraph_direction == Vector2.ZERO:
		telegraph_direction = Vector2.RIGHT
	telegraph_length = global_position.distance_to(aim)
	facing_left = telegraph_direction.x < 0.0
	_windup_interrupted = false
	_windup_time = 0.0
	_update_animation(false)
	UISoundManager.play_ui_sound("planter_plant.wav")
	await get_tree().create_timer(PLANT_CHANNEL).timeout
	is_winding_up = false
	if not is_instance_valid(self):
		return
	if dead or _windup_interrupted or is_echo_stunned():
		special_action_code = SPECIAL_NONE
		telegraph_direction = Vector2.ZERO
		telegraph_length = 0.0
		_plant_cooldown = maxf(_plant_cooldown, 2.0)
		Analytics.track("elite_event", {"elite": "planter",
				"outcome": "interrupted"})
		await get_tree().create_timer(0.25).timeout
		if is_instance_valid(self) and not dead:
			_can_attack = true
			is_attacking = false
		return
	_plant_cooldown = PLANT_COOLDOWN
	special_action_code = SPECIAL_NONE
	telegraph_direction = Vector2.ZERO
	telegraph_length = 0.0
	var game: Node = _find_game()
	if game != null and game.has_method("spawn_planter_bomb"):
		game.call("spawn_planter_bomb", aim,
				attack_damage * PLANT_HERO_DAMAGE_MULT)
	Analytics.track("elite_event", {"elite": "planter",
			"outcome": "planted"})
	await get_tree().create_timer(PLANT_RECOVERY).timeout
	if is_instance_valid(self) and not dead:
		_can_attack = true
		is_attacking = false


func _apply_freezer_look() -> void:
	if _freezer_mark != null:
		return
	_base_modulate = FREEZER_TINT
	_base_sprite_scale = 1.08
	modulate = _base_modulate
	if animated_sprite != null:
		animated_sprite.scale = Vector2.ONE * _base_sprite_scale
		animated_sprite.speed_scale = 1.0
	_freezer_mark = FreezerMark.new()
	_freezer_mark.name = "FreezerMark"
	add_child(_freezer_mark)


## Freezer attack: channel the frost ring around itself, then
## nova -- hero inside is slowed hard, its own pack inside
## freezes into brittle statues. Bait the ring into the horde,
## step out, shatter four statues for the eighteenth secret.
## Shove/echo interrupt the channel.
func _freezer_frost_attack(target: GamePlayer) -> void:
	_can_attack = false
	is_attacking = true
	is_winding_up = true
	special_action_code = SPECIAL_FROST_CHANNEL
	telegraph_direction = (target.global_position
			- global_position).normalized()
	if telegraph_direction == Vector2.ZERO:
		telegraph_direction = Vector2.RIGHT
	telegraph_length = FROST_RADIUS
	facing_left = telegraph_direction.x < 0.0
	_windup_interrupted = false
	_windup_time = 0.0
	_update_animation(false)
	UISoundManager.play_ui_sound("freezer_channel.wav")
	await get_tree().create_timer(FROST_CHANNEL).timeout
	is_winding_up = false
	if not is_instance_valid(self):
		return
	if dead or _windup_interrupted or is_echo_stunned() \
			or _frost_timer > 0.0:
		special_action_code = SPECIAL_NONE
		telegraph_direction = Vector2.ZERO
		telegraph_length = 0.0
		_frost_cooldown = maxf(_frost_cooldown, 2.0)
		Analytics.track("elite_event", {"elite": "freezer",
				"outcome": "interrupted"})
		await get_tree().create_timer(0.25).timeout
		if is_instance_valid(self) and not dead:
			_can_attack = true
			is_attacking = false
		return
	_frost_cooldown = FROST_COOLDOWN
	special_action_code = SPECIAL_NONE
	telegraph_direction = Vector2.ZERO
	telegraph_length = 0.0
	UISoundManager.play_ui_sound("freezer_nova.wav")
	var game: Node = _find_game()
	if game != null and game.has_method("note_frost_nova"):
		game.call("note_frost_nova")
	var hero_slowed: bool = false
	for node: Node in get_tree().get_nodes_in_group("player"):
		if not node is GamePlayer:
			continue
		var hero := node as GamePlayer
		if not hero.visible or hero.is_hidden or hero.is_airborne \
				or hero.hp <= 0.0:
			continue
		if hero.global_position.distance_to(global_position) \
				<= FROST_RADIUS:
			hero_slowed = true
			var source_id: int = get_instance_id()
			hero.add_resin_slow(source_id, FROST_HERO_SLOW)
			var thaw: SceneTreeTimer = get_tree().create_timer(
					FROST_HERO_SECONDS)
			thaw.timeout.connect(func() -> void:
				if is_instance_valid(hero):
					hero.remove_resin_slow(source_id))
	var pack_frozen: int = 0
	for node: Node in get_tree().get_nodes_in_group("enemy"):
		if node == self or not node is GameZombie:
			continue
		var other := node as GameZombie
		if other.dead or other.is_caravan:
			continue
		# Underground / between places: the nova finds no body.
		if other.special_action_code == SPECIAL_BLINK_GONE:
			continue
		if other.special_action_code == SPECIAL_BURROW_EMERGE \
				or (other.special_action_code == SPECIAL_BURROW
						and other.telegraph_length > 0.0):
			continue
		if other.global_position.distance_to(global_position) \
				<= FROST_RADIUS:
			if other.apply_frost(FROST_PACK_SECONDS):
				pack_frozen += 1
	Analytics.track("elite_event", {"elite": "freezer",
			"outcome": "hero_slowed" if hero_slowed
				else ("pack_frozen" if pack_frozen > 0
						else "dodged")})
	await get_tree().create_timer(FROST_RECOVERY).timeout
	if is_instance_valid(self) and not dead:
		_can_attack = true
		is_attacking = false


func _apply_lobber_look() -> void:
	if _lobber_mark != null:
		return
	_base_modulate = LOBBER_TINT
	_base_sprite_scale = 1.12
	modulate = _base_modulate
	if animated_sprite != null:
		animated_sprite.scale = Vector2.ONE * _base_sprite_scale
		animated_sprite.speed_scale = 1.0
	_lobber_mark = LobberMark.new()
	_lobber_mark.name = "LobberMark"
	add_child(_lobber_mark)


## Lobber attack: channel the landing ring on the predicted
## hero spot, then lob the acid glob along the arc. Dash out
## of the ring or bait it into the horde -- the pool melts its
## own pack, and five pack kills from one pool earn the
## nineteenth secret. Shove/echo interrupt the channel; a glob
## already in the air lands even if the lobber dies right after.
func _lobber_lob_attack(target: GamePlayer) -> void:
	_can_attack = false
	is_attacking = true
	is_winding_up = true
	special_action_code = SPECIAL_LOB_CHANNEL
	var aim: Vector2 = _predicted_target_position(target,
			LOB_CHANNEL * 0.5 + LOB_FLIGHT * 0.5)
	aim = _zone_clamped_point(aim)
	telegraph_direction = (aim - global_position).normalized()
	if telegraph_direction == Vector2.ZERO:
		telegraph_direction = Vector2.RIGHT
	telegraph_length = global_position.distance_to(aim)
	facing_left = telegraph_direction.x < 0.0
	_windup_interrupted = false
	_windup_time = 0.0
	_update_animation(false)
	UISoundManager.play_ui_sound("lobber_channel.wav")
	await get_tree().create_timer(LOB_CHANNEL).timeout
	is_winding_up = false
	if not is_instance_valid(self):
		return
	if dead or _windup_interrupted or is_echo_stunned() \
			or _frost_timer > 0.0:
		special_action_code = SPECIAL_NONE
		telegraph_direction = Vector2.ZERO
		telegraph_length = 0.0
		_lob_cooldown = maxf(_lob_cooldown, 2.0)
		Analytics.track("elite_event", {"elite": "lobber",
				"outcome": "interrupted"})
		await get_tree().create_timer(0.25).timeout
		if is_instance_valid(self) and not dead:
			_can_attack = true
			is_attacking = false
		return
	_lob_cooldown = LOB_COOLDOWN
	special_action_code = SPECIAL_NONE
	telegraph_direction = Vector2.ZERO
	telegraph_length = 0.0
	UISoundManager.play_ui_sound("lobber_spit.wav")
	var game: Node = _find_game()
	if game != null and game.has_method("spawn_acid_mortar"):
		game.call("spawn_acid_mortar", global_position, aim,
				attack_damage)
	Analytics.track("elite_event", {"elite": "lobber",
			"outcome": "lobbed"})
	await get_tree().create_timer(LOB_RECOVERY).timeout
	if is_instance_valid(self) and not dead:
		_can_attack = true
		is_attacking = false


func _apply_shocker_look() -> void:
	if _shocker_mark != null:
		return
	_base_modulate = SHOCKER_TINT
	_base_sprite_scale = 1.10
	modulate = _base_modulate
	if animated_sprite != null:
		animated_sprite.scale = Vector2.ONE * _base_sprite_scale
		animated_sprite.speed_scale = 1.0
	_shocker_mark = ShockerMark.new()
	_shocker_mark.name = "ShockerMark"
	add_child(_shocker_mark)


## Shocker attack: channel the storm ring around itself, then
## nova -- hero inside is zapped and slowed, its own pack inside
## takes chain damage and stands stunned. Bait the ring into
## the horde, step out, five pack kills earn the twentieth
## secret. Shove/echo interrupt the channel.
func _shocker_shock_attack(target: GamePlayer) -> void:
	_can_attack = false
	is_attacking = true
	is_winding_up = true
	special_action_code = SPECIAL_SHOCK_CHANNEL
	telegraph_direction = (target.global_position
			- global_position).normalized()
	if telegraph_direction == Vector2.ZERO:
		telegraph_direction = Vector2.RIGHT
	telegraph_length = SHOCK_RADIUS
	facing_left = telegraph_direction.x < 0.0
	_windup_interrupted = false
	_windup_time = 0.0
	_update_animation(false)
	UISoundManager.play_ui_sound("shocker_channel.wav")
	await get_tree().create_timer(SHOCK_CHANNEL).timeout
	is_winding_up = false
	if not is_instance_valid(self):
		return
	if dead or _windup_interrupted or is_echo_stunned() \
			or _frost_timer > 0.0:
		special_action_code = SPECIAL_NONE
		telegraph_direction = Vector2.ZERO
		telegraph_length = 0.0
		_shock_cooldown = maxf(_shock_cooldown, 2.0)
		Analytics.track("elite_event", {"elite": "shocker",
				"outcome": "interrupted"})
		await get_tree().create_timer(0.25).timeout
		if is_instance_valid(self) and not dead:
			_can_attack = true
			is_attacking = false
		return
	_shock_cooldown = SHOCK_COOLDOWN
	special_action_code = SPECIAL_NONE
	telegraph_direction = Vector2.ZERO
	telegraph_length = 0.0
	UISoundManager.play_ui_sound("shocker_nova.wav")
	var arc_targets: Array[Vector2] = []
	var hero_hit: bool = false
	for node: Node in get_tree().get_nodes_in_group("player"):
		if not node is GamePlayer:
			continue
		var hero := node as GamePlayer
		if not hero.visible or hero.is_hidden or hero.is_airborne \
				or hero.hp <= 0.0:
			continue
		if hero.global_position.distance_to(global_position) \
				<= SHOCK_RADIUS:
			hero_hit = true
			arc_targets.append(hero.global_position - global_position)
			hero.take_contact_damage(
					attack_damage * SHOCK_HERO_DAMAGE_MULT,
					global_position, 260.0)
			var source_id: int = get_instance_id()
			hero.add_resin_slow(source_id, SHOCK_HERO_SLOW)
			var thaw: SceneTreeTimer = get_tree().create_timer(
					SHOCK_HERO_SECONDS)
			thaw.timeout.connect(func() -> void:
				if is_instance_valid(hero):
					hero.remove_resin_slow(source_id))
	var pack_kills: int = 0
	var pack_hit: int = 0
	for node: Node in get_tree().get_nodes_in_group("enemy"):
		if node == self or not node is GameZombie:
			continue
		var other := node as GameZombie
		if other.dead or other.is_caravan:
			continue
		if other.special_action_code == SPECIAL_BLINK_GONE:
			continue
		if other.special_action_code == SPECIAL_BURROW_EMERGE \
				or (other.special_action_code == SPECIAL_BURROW
						and other.telegraph_length > 0.0):
			continue
		if other.global_position.distance_to(global_position) \
				<= SHOCK_RADIUS:
			pack_hit += 1
			arc_targets.append(other.global_position - global_position)
			var dmg: float = SHOCK_PACK_DAMAGE
			if other.is_boss or other.is_exploder \
					or other.is_shieldbearer \
					or other.is_splitter or other.is_charger \
					or other.is_mender or other.is_burrower \
					or other.is_leaper or other.is_hooker \
					or other.is_blinker or other.is_thief \
					or other.is_planter or other.is_freezer \
					or other.is_lobber or other.is_shocker or other.is_vortex or other.is_ember:
				dmg *= 0.5
			other.take_damage(dmg, global_position, 120.0)
			if other.dead:
				pack_kills += 1
			else:
				other.apply_echo_stun(SHOCK_PACK_STUN)
	if not arc_targets.is_empty():
		var arcs := ShockArcs.new()
		arcs.name = "ShockArcs"
		arcs.targets = arc_targets
		add_child(arcs)
		if NetworkManager.is_host:
			show_shock_arcs.rpc(arc_targets)
	if pack_kills >= SHOCK_SECRET_PACK_KILLS:
		var game: Node = _find_game()
		if game != null and game.has_method("note_chain_reaction"):
			game.call("note_chain_reaction")
	Analytics.track("elite_event", {"elite": "shocker",
			"outcome": "hero_hit" if hero_hit
				else ("pack_shocked" if pack_hit > 0
						else "dodged")})
	await get_tree().create_timer(SHOCK_RECOVERY).timeout
	if is_instance_valid(self) and not dead:
		_can_attack = true
		is_attacking = false


@rpc("authority", "call_remote", "reliable")
func show_shock_arcs(targets: Array[Vector2]) -> void:
	if dead:
		return
	var arcs := ShockArcs.new()
	arcs.name = "ShockArcs"
	arcs.targets = targets
	add_child(arcs)


func _apply_vortex_look() -> void:
	if _vortex_mark != null:
		return
	_base_modulate = VORTEX_TINT
	_base_sprite_scale = 1.10
	modulate = _base_modulate
	if animated_sprite != null:
		animated_sprite.scale = Vector2.ONE * _base_sprite_scale
		animated_sprite.speed_scale = 1.0
	_vortex_mark = VortexMark.new()
	_vortex_mark.name = "VortexMark"
	add_child(_vortex_mark)


## Vortex attack: channel the whirlpool ring around itself,
## then spin -- hero and its own pack inside are dragged to
## the centre, pack zombies in the core are crushed. Bait the
## ring into the horde, dash out against the pull, five pack
## kills earn the twenty-first secret. Shove/echo interrupt
## the channel and stop the spin.
func _vortex_spin_attack(target: GamePlayer) -> void:
	_can_attack = false
	is_attacking = true
	is_winding_up = true
	special_action_code = SPECIAL_VORTEX_CHANNEL
	telegraph_direction = (target.global_position
			- global_position).normalized()
	if telegraph_direction == Vector2.ZERO:
		telegraph_direction = Vector2.RIGHT
	telegraph_length = VORTEX_RADIUS
	facing_left = telegraph_direction.x < 0.0
	_windup_interrupted = false
	_windup_time = 0.0
	_update_animation(false)
	UISoundManager.play_ui_sound("vortex_channel.wav")
	await get_tree().create_timer(VORTEX_CHANNEL).timeout
	is_winding_up = false
	if not is_instance_valid(self):
		return
	if dead or _windup_interrupted or is_echo_stunned() \
			or _frost_timer > 0.0:
		special_action_code = SPECIAL_NONE
		telegraph_direction = Vector2.ZERO
		telegraph_length = 0.0
		_vortex_cooldown = maxf(_vortex_cooldown, 2.0)
		Analytics.track("elite_event", {"elite": "vortex",
				"outcome": "interrupted"})
		await get_tree().create_timer(0.25).timeout
		if is_instance_valid(self) and not dead:
			_can_attack = true
			is_attacking = false
		return
	_vortex_cooldown = VORTEX_COOLDOWN
	UISoundManager.play_ui_sound("vortex_spin.wav")
	var hero_pulled: bool = false
	var pack_pulled: int = 0
	var pack_kills: int = 0
	var steps: int = int(VORTEX_SPIN_SECONDS / VORTEX_TICK)
	for step: int in steps:
		if not is_instance_valid(self) or dead \
				or _windup_interrupted or is_echo_stunned() \
				or _frost_timer > 0.0:
			break
		for node: Node in get_tree().get_nodes_in_group("player"):
			if not node is GamePlayer:
				continue
			var hero := node as GamePlayer
			if not hero.visible or hero.is_hidden or hero.is_airborne \
					or hero.hp <= 0.0:
				continue
			var hero_dist: float = hero.global_position \
					.distance_to(global_position)
			if hero_dist <= VORTEX_RADIUS and hero_dist > 40.0:
				hero_pulled = true
				hero.apply_knockback((global_position
						- hero.global_position).normalized()
						* VORTEX_HERO_PULL)
			if hero_dist <= VORTEX_CORE_RADIUS and step % 4 == 3:
				hero.take_contact_damage(
						attack_damage * VORTEX_CORE_HERO_MULT,
						global_position, 120.0)
		for node: Node in get_tree().get_nodes_in_group("enemy"):
			if node == self or not node is GameZombie:
				continue
			var other := node as GameZombie
			if other.dead or other.is_caravan:
				continue
			if other.special_action_code == SPECIAL_BLINK_GONE:
				continue
			if other.special_action_code == SPECIAL_BURROW_EMERGE \
					or (other.special_action_code == SPECIAL_BURROW
							and other.telegraph_length > 0.0):
				continue
			var dist: float = other.global_position \
					.distance_to(global_position)
			if dist > VORTEX_RADIUS:
				continue
			var elite: bool = other.is_boss or other.is_exploder \
					or other.is_shieldbearer \
					or other.is_splitter or other.is_charger \
					or other.is_mender or other.is_burrower \
					or other.is_leaper or other.is_hooker \
					or other.is_blinker or other.is_thief \
					or other.is_planter or other.is_freezer \
					or other.is_lobber or other.is_shocker \
					or other.is_vortex or other.is_ember
			if dist > 40.0:
				pack_pulled += 1
				other.knockback_velocity = (global_position
						- other.global_position).normalized() \
						* VORTEX_PACK_PULL * (0.5 if elite else 1.0)
			if dist <= VORTEX_CORE_RADIUS and step % 4 == 3:
				var dmg: float = VORTEX_CORE_PACK_DAMAGE
				if elite:
					dmg *= 0.5
				other.take_damage(dmg, global_position, 60.0)
				if other.dead:
					pack_kills += 1
		await get_tree().create_timer(VORTEX_TICK).timeout
	special_action_code = SPECIAL_NONE
	telegraph_direction = Vector2.ZERO
	telegraph_length = 0.0
	if pack_kills >= VORTEX_SECRET_PACK_KILLS:
		var game: Node = _find_game()
		if game != null and game.has_method("note_whirlpool"):
			game.call("note_whirlpool")
	Analytics.track("elite_event", {"elite": "vortex",
			"outcome": "hero_pulled" if hero_pulled
				else ("pack_crushed" if pack_kills > 0
						else ("pack_pulled" if pack_pulled > 0
								else "dodged"))})
	await get_tree().create_timer(VORTEX_RECOVERY).timeout
	if is_instance_valid(self) and not dead:
		_can_attack = true
		is_attacking = false


func _apply_ember_look() -> void:
	if _ember_mark != null:
		return
	_base_modulate = EMBER_TINT
	_base_sprite_scale = 1.10
	modulate = _base_modulate
	if animated_sprite != null:
		animated_sprite.scale = Vector2.ONE * _base_sprite_scale
		animated_sprite.speed_scale = 1.0
	_ember_mark = EmberMark.new()
	_ember_mark.name = "EmberMark"
	add_child(_ember_mark)


## Ember fire caught this zombie: light the burning shell.
## Host/single owns the burn ticks in the ember's loop;
## clients mirror the shell through show_burn.
func apply_burn_visual(duration: float) -> void:
	if dead or hp <= 0.0 or is_caravan or not is_finite(duration) \
			or duration <= 0.0:
		return
	_burn_timer = maxf(_burn_timer, duration)
	if NetworkManager.is_host:
		show_burn.rpc(duration)


@rpc("authority", "call_local", "reliable")
func show_burn(duration: float) -> void:
	if dead or not is_finite(duration) or duration <= 0.0:
		return
	_burn_timer = maxf(_burn_timer, duration)


func _ember_eligible(other: GameZombie) -> bool:
	if other == self or other.dead or other.is_caravan:
		return false
	if other.special_action_code == SPECIAL_BLINK_GONE:
		return false
	if other.special_action_code == SPECIAL_BURROW_EMERGE \
			or (other.special_action_code == SPECIAL_BURROW
					and other.telegraph_length > 0.0):
		return false
	return true


func _ember_is_elite(other: GameZombie) -> bool:
	return other.is_boss or other.is_exploder \
			or other.is_shieldbearer \
			or other.is_splitter or other.is_charger \
			or other.is_mender or other.is_burrower \
			or other.is_leaper or other.is_hooker \
			or other.is_blinker or other.is_thief \
			or other.is_planter or other.is_freezer \
			or other.is_lobber or other.is_shocker \
			or other.is_vortex or other.is_ember


## Ember attack: channel the fire ring around itself, then
## ignite its own pack inside -- the pack burns over time and
## the fire spreads zombie to zombie; the hero inside the
## ring burns too. Bait the ring into the horde, dash out,
## five pack kills from one fire earn the twenty-second
## secret. Shove/echo interrupt the channel; killing the
## ember puts the fire out.
func _ember_ignite_attack(target: GamePlayer) -> void:
	_can_attack = false
	is_attacking = true
	is_winding_up = true
	special_action_code = SPECIAL_EMBER_CHANNEL
	telegraph_direction = (target.global_position
			- global_position).normalized()
	if telegraph_direction == Vector2.ZERO:
		telegraph_direction = Vector2.RIGHT
	telegraph_length = EMBER_RADIUS
	facing_left = telegraph_direction.x < 0.0
	_windup_interrupted = false
	_windup_time = 0.0
	_update_animation(false)
	UISoundManager.play_ui_sound("ember_channel.wav")
	await get_tree().create_timer(EMBER_CHANNEL).timeout
	is_winding_up = false
	if not is_instance_valid(self):
		return
	if dead or _windup_interrupted or is_echo_stunned() \
			or _frost_timer > 0.0:
		special_action_code = SPECIAL_NONE
		telegraph_direction = Vector2.ZERO
		telegraph_length = 0.0
		_ember_cooldown = maxf(_ember_cooldown, 2.0)
		Analytics.track("elite_event", {"elite": "ember",
				"outcome": "interrupted"})
		await get_tree().create_timer(0.25).timeout
		if is_instance_valid(self) and not dead:
			_can_attack = true
			is_attacking = false
		return
	_ember_cooldown = EMBER_COOLDOWN
	UISoundManager.play_ui_sound("ember_ignite.wav")
	var hero_burned: bool = false
	var pack_kills: int = 0
	var burning: Array[GameZombie] = []
	for node: Node in get_tree().get_nodes_in_group("enemy"):
		if not node is GameZombie:
			continue
		var other := node as GameZombie
		if not _ember_eligible(other):
			continue
		if other.global_position.distance_to(global_position) \
				<= EMBER_RADIUS:
			burning.append(other)
			other.apply_burn_visual(EMBER_BURN_SECONDS + 0.2)
	var steps: int = int(EMBER_BURN_SECONDS / EMBER_TICK)
	for step: int in steps:
		if not is_instance_valid(self) or dead \
				or _windup_interrupted or is_echo_stunned() \
				or _frost_timer > 0.0:
			break
		await get_tree().create_timer(EMBER_TICK).timeout
		if not is_instance_valid(self) or dead:
			break
		# Fire spreads: neighbours of a burning zombie catch.
		var newly: Array[GameZombie] = []
		for node: Node in get_tree().get_nodes_in_group("enemy"):
			if not node is GameZombie:
				continue
			var other := node as GameZombie
			if not _ember_eligible(other) or other in burning:
				continue
			for lit: GameZombie in burning:
				if is_instance_valid(lit) and not lit.dead \
						and other.global_position.distance_to(
								lit.global_position) \
							<= EMBER_SPREAD_RADIUS:
					newly.append(other)
					break
		for other: GameZombie in newly:
			burning.append(other)
			other.apply_burn_visual(EMBER_BURN_SECONDS)
		for other: GameZombie in burning:
			if not is_instance_valid(other) or other.dead:
				continue
			var dmg: float = EMBER_PACK_TICK_DAMAGE
			if _ember_is_elite(other):
				dmg *= 0.5
			other.take_damage(dmg, global_position, 40.0)
			if other.dead:
				pack_kills += 1
		for node: Node in get_tree().get_nodes_in_group("player"):
			if not node is GamePlayer:
				continue
			var hero := node as GamePlayer
			if not hero.visible or hero.is_hidden or hero.is_airborne \
					or hero.hp <= 0.0:
				continue
			if hero.global_position.distance_to(global_position) \
					<= EMBER_RADIUS:
				hero_burned = true
				hero.take_contact_damage(
						attack_damage * EMBER_HERO_TICK_MULT,
						global_position, 100.0)
	special_action_code = SPECIAL_NONE
	telegraph_direction = Vector2.ZERO
	telegraph_length = 0.0
	if pack_kills >= EMBER_SECRET_PACK_KILLS:
		var game: Node = _find_game()
		if game != null and game.has_method("note_wildfire"):
			game.call("note_wildfire")
	Analytics.track("elite_event", {"elite": "ember",
			"outcome": "hero_burned" if hero_burned
				else ("pack_burned" if pack_kills > 0
						else ("pack_lit" if not burning.is_empty()
								else "dodged"))})
	await get_tree().create_timer(EMBER_RECOVERY).timeout
	if is_instance_valid(self) and not dead:
		_can_attack = true
		is_attacking = false


## Burrower attack: dive (shove/echo interrupt), the mound hunts
## the hero underground where it cannot be shot, a shaking ring
## telegraphs the exact eruption radius, then it bursts out --
## hero inside takes a heavy hit, its own pack gets shoved.
func _burrower_burrow_attack(target: GamePlayer) -> void:
	_can_attack = false
	is_attacking = true
	is_winding_up = true
	special_action_code = SPECIAL_BURROW
	telegraph_direction = Vector2.RIGHT
	telegraph_length = 0.0
	_burrow_flushed = false
	_windup_interrupted = false
	_windup_time = 0.0
	_update_animation(false)
	UISoundManager.play_ui_sound("burrow_dive.wav")
	await get_tree().create_timer(BURROW_DIVE_TIME).timeout
	is_winding_up = false
	if not is_instance_valid(self):
		return
	if dead or _windup_interrupted or is_echo_stunned():
		special_action_code = SPECIAL_NONE
		telegraph_direction = Vector2.ZERO
		telegraph_length = 0.0
		modulate = _base_modulate
		_burrow_cooldown = maxf(_burrow_cooldown, 2.0)
		await get_tree().create_timer(0.25).timeout
		if is_instance_valid(self) and not dead:
			_can_attack = true
			is_attacking = false
		return
	# Underground: only the mound and its ring show.
	telegraph_length = BURROW_EMERGE_RADIUS
	_burrow_direction = (target.global_position
			- global_position).normalized()
	if _burrow_direction == Vector2.ZERO:
		_burrow_direction = Vector2.RIGHT
	_burrow_timer = BURROW_TRAVEL_TIME
	collision_mask = 0
	while _burrow_timer > 0.0 and is_instance_valid(self) and not dead:
		await get_tree().create_timer(0.05).timeout
	if not is_instance_valid(self):
		return
	_burrow_timer = 0.0
	if dead:
		return
	# Final shake: stationary, ring is the exact danger area.
	special_action_code = SPECIAL_BURROW_EMERGE
	is_winding_up = true
	_windup_time = 0.0
	UISoundManager.play_ui_sound("burrow_rumble.wav")
	await get_tree().create_timer(BURROW_EMERGE_WINDUP).timeout
	is_winding_up = false
	if not is_instance_valid(self) or dead:
		return
	# Eruption.
	special_action_code = SPECIAL_NONE
	telegraph_direction = Vector2.ZERO
	telegraph_length = 0.0
	collision_mask = 1 | 2
	modulate = _base_modulate
	if animated_sprite != null:
		animated_sprite.visible = true
		animated_sprite.scale = _base_sprite_scale \
				* Vector2(1.25, 0.75)
		var pop: Tween = animated_sprite.create_tween()
		pop.tween_property(animated_sprite, "scale",
				Vector2.ONE * _base_sprite_scale, 0.22) \
				.set_trans(Tween.TRANS_BACK) \
				.set_ease(Tween.EASE_OUT)
	_burrow_emerged_msec = Time.get_ticks_msec()
	_burrow_cooldown = BURROW_COOLDOWN
	UISoundManager.play_ui_sound("burrow_emerge.wav")
	var parent: Node = get_parent()
	if parent != null:
		var crater := BossCrater.new()
		parent.add_child(crater)
		crater.global_position = global_position
	var outcome: String = "flushed" if _burrow_flushed else "dodged"
	if not _burrow_flushed:
		for node: Node in get_tree().get_nodes_in_group("player"):
			if not node is GamePlayer:
				continue
			var hero := node as GamePlayer
			if not hero.visible or hero.is_hidden or hero.is_airborne \
					or hero.hp <= 0.0:
				continue
			if hero.global_position.distance_to(global_position) \
					<= BURROW_EMERGE_RADIUS:
				outcome = "emerged"
				hero.take_contact_damage(
						attack_damage * BURROW_HERO_DAMAGE_MULT,
						global_position, 420.0)
		for node: Node in get_tree().get_nodes_in_group("enemy"):
			if node == self or not node is GameZombie:
				continue
			var other := node as GameZombie
			if other.dead or other.is_caravan:
				continue
			if other.global_position.distance_to(global_position) \
					<= BURROW_EMERGE_RADIUS:
				var dmg: float = BURROW_PACK_DAMAGE
				if other.is_boss or other.is_exploder \
						or other.is_shieldbearer \
						or other.is_splitter or other.is_charger \
						or other.is_mender or other.is_burrower or other.is_leaper \
					or other.is_hooker or other.is_blinker or other.is_thief or other.is_planter or other.is_freezer or other.is_lobber or other.is_shocker or other.is_vortex or other.is_ember:
					dmg *= 0.5
				other.take_damage(dmg, global_position, 380.0)
	Analytics.track("elite_event", {"elite": "burrower",
			"outcome": outcome})
	await get_tree().create_timer(BURROW_RECOVERY).timeout
	if is_instance_valid(self) and not dead:
		_can_attack = true
		is_attacking = false


## Underground travel, host/single physics: the mound steers
## toward the nearest hero with a limited turn rate, faster
## than he runs -- a straight sprint gets caught, a sharp turn
## or a dash breaks the ring. Walls do not stop dirt.
func _process_burrow(delta: float) -> void:
	knockback_velocity = Vector2.ZERO
	var hero: GamePlayer = _find_nearest_alive_player()
	if hero != null:
		if global_position.distance_to(hero.global_position) <= 60.0:
			# Arrived under his feet: stop and shake -- the ring
			# plus BURROW_EMERGE_WINDUP is his dash window.
			_burrow_timer = 0.0
			velocity = Vector2.ZERO
			network_position = global_position
			return
		var desired: Vector2 = (hero.global_position
				- global_position).normalized()
		if desired != Vector2.ZERO:
			var turn: float = clampf(
					_burrow_direction.angle_to(desired),
					-BURROW_TURN_RATE * delta,
					BURROW_TURN_RATE * delta)
			_burrow_direction = _burrow_direction.rotated(turn)
	facing_left = _burrow_direction.x < 0.0
	velocity = _burrow_direction * BURROW_SPEED
	move_and_slide()
	network_position = global_position
	_burrow_timer = maxf(0.0, _burrow_timer - delta)


## Wounded pack inside the mend ring (boss/caravan never mend).
func _wounded_allies() -> Array:
	var out: Array = []
	for node: Node in get_tree().get_nodes_in_group("enemy"):
		if node == self or not node is GameZombie:
			continue
		var other := node as GameZombie
		if other.dead or other.is_boss or other.is_caravan:
			continue
		if other.hp < other.max_hp * 0.85 \
				and global_position.distance_to(other.global_position) <= MEND_RADIUS:
			out.append(other)
	return out


func _mender_mend_attack() -> void:
	_can_attack = false
	is_attacking = true
	is_winding_up = true
	special_action_code = SPECIAL_MEND
	telegraph_direction = Vector2.RIGHT
	telegraph_length = MEND_RADIUS
	_windup_interrupted = false
	_windup_time = 0.0
	_update_animation(false)
	UISoundManager.play_ui_sound("mender_channel.wav")
	await get_tree().create_timer(MEND_WINDUP).timeout
	is_winding_up = false
	var healed: int = 0
	if is_instance_valid(self) and not dead and not _windup_interrupted \
			and not is_echo_stunned():
		for other: GameZombie in _wounded_allies():
			var amount: float = other.max_hp * MEND_HEAL_FRACTION
			other.hp = minf(other.max_hp, other.hp + amount)
			other.network_health = other.hp
			var health: Node = other.get_node_or_null("Health")
			if health != null:
				health.set("current_health", other.hp)
			other._spawn_heal_number(amount)
			healed += 1
		_mend_cooldown = MEND_COOLDOWN
		UISoundManager.play_ui_sound("mender_heal.wav")
	else:
		_mend_cooldown = maxf(_mend_cooldown, 2.0)
	if not is_instance_valid(self):
		return
	special_action_code = SPECIAL_NONE
	telegraph_direction = Vector2.ZERO
	telegraph_length = 0.0
	Analytics.track("elite_event", {"elite": "mender",
			"outcome": "healed" if healed > 0 else "interrupted"})
	await get_tree().create_timer(0.35).timeout
	if is_instance_valid(self) and not dead:
		_can_attack = true
		is_attacking = false


func _spawn_heal_number(amount: float) -> void:
	var parent: Node = get_parent()
	if parent == null or amount <= 0.0:
		return
	var label := Label.new()
	label.text = "+" + str(maxi(1, int(round(amount))))
	label.add_theme_font_size_override("font_size", 30)
	label.add_theme_color_override("font_color", Color(0.45, 1.0, 0.55))
	label.add_theme_color_override("font_outline_color", Color(0.082, 0.118, 0.157))
	label.add_theme_constant_override("outline_size", 8)
	label.z_index = 10
	parent.add_child(label)
	label.global_position = global_position + Vector2(-16, -64)
	var tween: Tween = label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 46.0, 0.7)
	tween.tween_property(label, "modulate:a", 0.0, 0.35).set_delay(0.35)
	tween.chain().tween_callback(label.queue_free)


func _apply_caravan_look() -> void:
	if _caravan_mark != null:
		return
	_base_modulate = CARAVAN_TINT
	_base_sprite_scale = 1.12
	modulate = _base_modulate
	if animated_sprite != null:
		animated_sprite.scale = Vector2.ONE * _base_sprite_scale
		animated_sprite.speed_scale = 1.35
	_caravan_mark = CaravanMark.new()
	_caravan_mark.name = "CaravanMark"
	add_child(_caravan_mark)
	_caravan_sack = Sprite2D.new()
	_caravan_sack.name = "LootSack"
	_caravan_sack.texture = load(CARAVAN_SACK_TEXTURE) as Texture2D
	_caravan_sack.scale = Vector2.ONE * 0.46
	_caravan_sack.position = Vector2(34.0, -2.0)
	_caravan_sack.rotation = 0.18
	_caravan_sack.z_index = 2
	add_child(_caravan_sack)


## Host/single: escape clock + coin trail. Returns true when the
## caravan escaped this tick (despawned, no rewards).
func _tick_caravan(delta: float) -> bool:
	_caravan_timer -= delta
	_caravan_coin_timer -= delta
	if _caravan_coin_timer <= 0.0:
		_caravan_coin_timer = CARAVAN_COIN_INTERVAL
		var game: Node = _find_game()
		if game != null and game.has_method("drop_caravan_coin"):
			game.call("drop_caravan_coin", global_position)
	if _caravan_timer > 0.0:
		return false
	var game: Node = _find_game()
	if game != null and game.has_method("on_caravan_escaped"):
		game.call("on_caravan_escaped")
	if NetworkManager.is_single:
		_despawn_caravan()
	else:
		_despawn_caravan.rpc()
	return true


@rpc("authority", "call_local", "reliable")
func _despawn_caravan() -> void:
	dead = true
	network_alive = false
	velocity = Vector2.ZERO
	queue_free()


## Pure flee heading: straight away from the hero, bent toward the
## arena centre so the chase loops around the map instead of pinning
## the caravan on a border wall. Unit-tested.
static func caravan_flee_direction(at: Vector2, hero: Vector2,
		centre: Vector2) -> Vector2:
	var away: Vector2 = at - hero
	if away.length_squared() < 1.0:
		away = Vector2.RIGHT
	var to_centre: Vector2 = centre - at
	var centre_weight: float = clampf(to_centre.length() / 900.0, 0.0, 0.55)
	var heading: Vector2 = away.normalized() \
			+ to_centre.normalized() * centre_weight
	if to_centre.length() > 900.0 \
			and away.normalized().dot(to_centre.normalized()) < -0.5:
		# Fleeing straight out from the centre: the pull above only
		# cancels on paper and the caravan would pin itself on the
		# border, so bend the run sideways along the arena edge.
		heading += away.normalized().orthogonal() * centre_weight * 1.6
	if heading.length_squared() < 0.01:
		return away.normalized()
	return heading.normalized()


func _process_caravan_ai() -> void:
	if _seek_zone_if_outside():
		return
	var hero: GamePlayer = _find_nearest_alive_player(INF)
	if hero == null:
		velocity = Vector2.ZERO
		navigation_agent.velocity = Vector2.ZERO
		_update_animation(false)
		return
	var centre: Vector2 = global_position
	var game: Node = _find_game()
	if game != null and "zone_center" in game:
		centre = game.get("zone_center")
	var heading: Vector2 = caravan_flee_direction(
			global_position, hero.global_position, centre)
	# Sack bounces on the back, opposite the run direction.
	if _caravan_sack != null:
		_caravan_sack.position = Vector2(
			-34.0 if heading.x > 0.0 else 34.0, -2.0)
		_caravan_sack.rotation = -0.18 if heading.x > 0.0 else 0.18
	_move_toward_position(global_position + heading * 420.0, 12.0)


func _apply_runner_look() -> void:
	# Runners bite softer than the wave's normal zombie (10 -> 8 at
	# wave 1) at every wave, instead of a flat 8 forever.
	attack_damage *= 0.8
	if animated_sprite != null:
		# Dedicated lean runner tree in both seasons; winter wears
		# the Santa hat painted into its sheets.
		animated_sprite.sprite_frames = _koryaga_frames(
				"runner", WinterTheme.is_active())
	_base_modulate = Color.WHITE
	_base_sprite_scale = 0.92
	modulate = _base_modulate
	if animated_sprite != null:
		animated_sprite.scale = Vector2.ONE * _base_sprite_scale
		animated_sprite.speed_scale = 1.45


func _update_telegraph_visual(delta: float) -> void:
	if _hurt_flash_timer > 0.0:
		modulate = Color(1.5, 0.3, 0.3, 1.0)
	elif is_echo_stunned():
		# Cyan echo tint, frozen pose, dizzy sway: readable at a glance
		# that this zombie is out of the fight for a moment.
		var echo_pulse: float = 0.5 + 0.5 * sin(_echo_stun_elapsed * 14.0)
		modulate = _base_modulate.lerp(Color(0.2, 1.9, 2.2), 0.6 + 0.35 * echo_pulse)
		if is_instance_valid(_echo_stun_label):
			_echo_stun_label.position = Vector2(
				-45.0 + sin(_echo_stun_elapsed * 9.0) * 8.0,
				(-150.0 if is_boss else -68.0) + cos(_echo_stun_elapsed * 11.0) * 4.0)
		if animated_sprite != null:
			animated_sprite.rotation = sin(_echo_stun_elapsed * 9.0) * 0.13
			if not is_equal_approx(animated_sprite.scale.x, _base_sprite_scale):
				animated_sprite.scale = Vector2.ONE * _base_sprite_scale
		return
	elif is_winding_up:
		_windup_time += delta
		var pulse: float = 0.5 + 0.5 * sin(_windup_time * 28.0)
		if special_action_code == SPECIAL_SPIT_WINDUP:
			# Acid-green swell: cheeks inflate before the glob.
			modulate = _base_modulate.lerp(Color(0.70, 1.70, 0.70),
					0.25 + 0.30 * pulse)
			if animated_sprite != null:
				var swell: float = _base_sprite_scale * (1.0 + 0.20 * pulse)
				animated_sprite.scale = Vector2.ONE * swell
		elif special_action_code == SPECIAL_FUSE:
			# Fuse swell: faster, hotter pulse as the ring clock runs.
			var fuse_pulse: float = 0.5 + 0.5 * sin(_windup_time * 34.0)
			modulate = _base_modulate.lerp(Color(2.2, 0.85, 0.30),
					0.35 + 0.55 * fuse_pulse)
			if animated_sprite != null:
				var swell: float = _base_sprite_scale * (1.0 + 0.22 * fuse_pulse)
				animated_sprite.scale = Vector2.ONE * swell
		elif special_action_code == SPECIAL_BURROW:
			# Diving: squash down and fade into the dirt.
			var sink: float = clampf(_windup_time / BURROW_DIVE_TIME,
					0.0, 1.0)
			modulate = Color(_base_modulate.r, _base_modulate.g,
					_base_modulate.b, 1.0 - 0.75 * sink)
			if animated_sprite != null:
				animated_sprite.scale = _base_sprite_scale \
						* Vector2(1.0 + 0.25 * sink,
						1.0 - 0.55 * sink)
		elif special_action_code == SPECIAL_MEND:
			modulate = _base_modulate.lerp(Color(0.55, 2.2, 0.85),
					0.35 + 0.45 * pulse)
			if animated_sprite != null:
				animated_sprite.scale = _base_sprite_scale \
						* Vector2(1.0 + 0.10 * pulse, 1.0 + 0.10 * pulse)
		elif special_action_code == SPECIAL_CHARGE_WINDUP:
			# Pawing the ground: fast low squash, hot orange flash.
			var paw: float = 0.5 + 0.5 * sin(_windup_time * 36.0)
			modulate = _base_modulate.lerp(Color(2.2, 1.15, 0.30),
					0.35 + 0.50 * paw)
			if animated_sprite != null:
				animated_sprite.scale = _base_sprite_scale \
						* Vector2(1.0 + 0.14 * paw, 1.0 - 0.18 * paw)
		elif special_action_code == SPECIAL_LEAP_WINDUP:
			# Deep crouch before the jump, teal flash.
			modulate = _base_modulate.lerp(Color(0.35, 2.0, 1.9),
					0.40 + 0.45 * pulse)
			if animated_sprite != null:
				animated_sprite.scale = _base_sprite_scale \
						* Vector2(1.0 + 0.20 * pulse,
								1.0 - 0.26 * pulse)
		elif special_action_code == SPECIAL_HOOK_WINDUP \
				or special_action_code == SPECIAL_HOOK_REEL:
			# Leaning back on the chain, indigo flash.
			modulate = _base_modulate.lerp(Color(0.45, 0.60, 2.0),
					0.40 + 0.45 * pulse)
			if animated_sprite != null:
				animated_sprite.scale = _base_sprite_scale \
						* Vector2(1.0 + 0.14 * pulse,
								1.0 - 0.10 * pulse)
		elif special_action_code == SPECIAL_BLINK_CHANNEL:
			# Flickering out of phase: magenta flash, alpha strobes
			# harder as the portal ring closes.
			var flicker: float = 0.5 + 0.5 * sin(_windup_time * 40.0)
			modulate = _base_modulate.lerp(Color(2.0, 0.55, 1.70),
					0.40 + 0.45 * pulse)
			modulate.a = 0.45 + 0.55 * flicker
			if animated_sprite != null:
				animated_sprite.scale = _base_sprite_scale \
						* Vector2(1.0 - 0.10 * pulse,
							1.0 + 0.16 * pulse)
		elif special_action_code == SPECIAL_FROST_CHANNEL:
			# Frost gathering: pale-blue swell, shivering scale.
			var shiver: float = 0.5 + 0.5 * sin(_windup_time * 38.0)
			modulate = _base_modulate.lerp(Color(0.75, 1.9, 2.2),
					0.35 + 0.45 * pulse)
			if animated_sprite != null:
				animated_sprite.scale = _base_sprite_scale \
						* Vector2(1.0 + 0.08 * shiver,
								1.0 + 0.12 * pulse)
		elif special_action_code == SPECIAL_LUNGE_WINDUP:
			# Crouch squash before the leap, orange flash.
			modulate = _base_modulate.lerp(Color(2.0, 1.1, 0.25),
					0.45 + 0.45 * pulse)
			if animated_sprite != null:
				animated_sprite.scale = _base_sprite_scale \
						* Vector2(1.0 + 0.18 * pulse, 1.0 - 0.22 * pulse)
		else:
			modulate = _base_modulate.lerp(Color(2.0, 1.1, 0.25),
					0.45 + 0.45 * pulse)
			if animated_sprite != null:
				var swell: float = _base_sprite_scale * (1.0 + 0.16 * pulse)
				animated_sprite.scale = Vector2.ONE * swell
		return
	elif special_action_code == SPECIAL_LEAP_AIR:
		# Airborne: sprite rides the arc over its ground ring,
		# derived from replicated state so clients match.
		_leap_air_time += delta
		var air_t: float = clampf(_leap_air_time / LEAP_FLIGHT,
				0.0, 1.0)
		modulate = _base_modulate
		if animated_sprite != null:
			animated_sprite.position = Vector2(0.0,
					-sin(PI * air_t) * 110.0)
			var lift: float = 1.0 + 0.25 * sin(PI * air_t)
			animated_sprite.scale = _base_sprite_scale \
					* Vector2(lift, lift)
		return
	elif ambush_state == 2:
		# Hidden in the favorite bush: mostly leaves, a faint shape
		# and a slow rustle swell -- spotable up close, not invisible.
		var rustle: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)
		modulate = Color(_base_modulate.r, _base_modulate.g,
				_base_modulate.b, 0.32 + 0.10 * rustle)
		if animated_sprite != null:
			animated_sprite.scale = _base_sprite_scale \
					* Vector2(1.0 + 0.05 * rustle, 1.0 - 0.04 * rustle)
		return
	elif ambush_state == 3:
		# Revealing: bright flash + swell, planted. This is the
		# warning that makes the ambush fair -- dash now.
		var reveal_pulse: float = 0.5 + 0.5 * sin(_windup_time * 30.0)
		_windup_time += delta
		modulate = _base_modulate.lerp(Color(2.0, 1.6, 0.4),
				0.4 + 0.4 * reveal_pulse)
		if animated_sprite != null:
			animated_sprite.scale = Vector2.ONE * _base_sprite_scale \
					* (1.0 + 0.18 * reveal_pulse)
		return
	elif _split_birth_timer > 0.0:
		# Mini popping out of the splitter: grow from a third of its
		# size with a squash overshoot, so the burst reads as birth,
		# not a teleport.
		_split_birth_timer = maxf(0.0, _split_birth_timer - delta)
		var born: float = 1.0 - _split_birth_timer / 0.28
		var grow: float = lerpf(0.35, 1.12, born) \
				if born < 0.75 else lerpf(1.12, 1.0, (born - 0.75) / 0.25)
		modulate = _base_modulate
		if animated_sprite != null:
			animated_sprite.scale = _base_sprite_scale * grow \
					* Vector2(1.0 + 0.15 * (1.0 - born),
							1.0 - 0.12 * (1.0 - born))
		return
	elif is_splitter:
		# Bloated breathing: the belly full of minis swells and
		# settles, faster as it takes damage.
		_split_visual_time += delta
		var hurt_ratio: float = 1.0 - clampf(hp / maxf(max_hp, 1.0),
				0.0, 1.0)
		var breath: float = 0.5 + 0.5 * sin(_split_visual_time
				* (5.0 + 6.0 * hurt_ratio))
		modulate = _base_modulate.lerp(Color(1.65, 0.75, 2.0),
				0.18 + 0.30 * hurt_ratio * breath)
		if animated_sprite != null:
			animated_sprite.scale = _base_sprite_scale \
					* Vector2(1.0 + 0.07 * breath,
							1.0 - 0.05 * breath)
		return
	elif eclipse_active and not is_caravan:
		# Amber eclipse glow: readable in the dark, reads as "faster".
		var eclipse_pulse: float = 0.5 + 0.5 * sin(_eclipse_visual_time * 6.0)
		modulate = _base_modulate.lerp(Color(2.7, 1.75, 0.65),
				0.55 + 0.25 * eclipse_pulse)
	else:
		modulate = _base_modulate
	_leap_air_time = 0.0
	if animated_sprite != null \
			and animated_sprite.position != Vector2.ZERO:
		animated_sprite.position = Vector2.ZERO
	if animated_sprite != null and not is_equal_approx(animated_sprite.scale.x, _base_sprite_scale):
		animated_sprite.scale = Vector2.ONE * _base_sprite_scale


func _alert() -> void:
	if _alerted or dead:
		return
	_alerted = true
	if NetworkManager.is_single:
		_show_alert_label()
	elif NetworkManager.is_host:
		show_alert.rpc()


@rpc("authority", "call_local", "reliable")
func show_alert() -> void:
	_alerted = true
	_show_alert_label()


func _show_alert_label() -> void:
	if get_parent() == null or get_node_or_null("AlertLabel") != null:
		return
	var label := Label.new()
	label.name = "AlertLabel"
	label.text = "!"
	label.add_theme_font_size_override("font_size", 52)
	label.add_theme_color_override("font_color", Color(0.859, 0.529, 0.243))
	label.add_theme_color_override("font_outline_color", Color(0.082, 0.118, 0.157))
	label.add_theme_constant_override("outline_size", 10)
	label.z_index = 11
	add_child(label)
	label.position = Vector2(-10.0, -126.0 if is_boss else -86.0)
	var tween: Tween = label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", -152.0 if is_boss else -112.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.35).set_delay(0.4)
	tween.chain().tween_callback(label.queue_free)


func _update_animation(moving: bool) -> void:
	animated_sprite.flip_h = facing_left
	if is_echo_stunned():
		# Frozen mid-pose while scrambled; the sway in the telegraph
		# visual carries the read.
		animated_sprite.speed_scale = 0.0
		return
	# Attack frames are timed to the windup/strike/cooldown clock
	# (ZombieFrames.tres), so they always play at 1x -- the runner's
	# 1.45x cycle speed would land the swipe before the damage does.
	# Enraged boss moves 1.35x faster, so its steps speed up too --
	# otherwise the feet slide against the ground.
	# Walk cycle rate follows the REAL ground speed (velocity), so feet
	# plant instead of sliding when slowed, hasted or enraged.  The
	# per-type factor is the rate at that type's cruise speed.
	var cruise := 1.45 if is_runner else (0.9 if is_spitter else \
			(1.5 if is_split_mini else (0.85 if is_splitter else 1.0)))
	var ground_speed := velocity.length()
	if moving and ground_speed > 4.0 and speed > 1.0:
		cruise *= clampf(ground_speed / speed, 0.45, 1.9)
	animated_sprite.speed_scale = 1.0 if is_attacking else cruise
	if is_attacking and is_boss:
		# Bat and stone throw have their own sheets, timed to the
		# windup clocks; during recovery the action code clears, so
		# keep whichever sheet is already playing.
		var desired: String = "attack"
		if boss_action_code == BOSS_ACTION_THROW_WINDUP:
			desired = "throw"
		elif boss_action_code == BOSS_ACTION_NONE \
				and animated_sprite.animation in ["attack", "throw"]:
			desired = animated_sprite.animation
		# A finished sheet must restart on the next windup: when the
		# hero stays in bat range the next swing starts the tick the
		# recovery ends, the animation is still "attack" frozen on
		# its last bat-down frame, and play() was never re-called --
		# the boss swung with no visible windup at all (owner
		# playtest 2026-12-24). Recovery keeps the frozen frame.
		var winding: bool = boss_action_code \
				in [BOSS_ACTION_BAT_WINDUP, BOSS_ACTION_THROW_WINDUP]
		if animated_sprite.animation != desired \
				or (winding and not animated_sprite.is_playing()):
			animated_sprite.play(desired)
	elif is_attacking and animated_sprite.sprite_frames.has_animation("attack"):
		# Same restart rule for the bite sheet: repeat bites on a
		# hero who stays in reach must raise the arms again, not
		# freeze on the last swipe frame.
		if animated_sprite.animation != "attack" \
				or (is_winding_up and not animated_sprite.is_playing()):
			animated_sprite.play("attack")
	elif moving and animated_sprite.sprite_frames.has_animation("walk"):
		if animated_sprite.animation != "walk":
			animated_sprite.play("walk")
	elif animated_sprite.sprite_frames.has_animation("idle") and animated_sprite.animation != "idle":
		animated_sprite.play("idle")


## Winter zombie SpriteFrames: hats painted into every frame of the
## winter sheets (tools/generate_winter_character_sprites.py), with
## the same animation timing as ZombieFrames.tres.  Runner/spitter
## sheets also bake their body tint in.  Cached per variant.
static var _winter_frames_cache: Dictionary = {}


static func _winter_zombie_frames(prefix: String) -> SpriteFrames:
	return _koryaga_frames(prefix, true)


## Dedicated generated-art sheets per type (tools/slice_koryaga_studio.py):
## runner and spitter have their own adult tree bodies in both seasons,
## not a tinted walker.  96 px frames, same timing as ZombieFrames.tres.
static func _koryaga_frames(prefix: String, winter: bool) -> SpriteFrames:
	var cache_key := prefix + ("_winter" if winter else "_summer")
	if _winter_frames_cache.has(cache_key):
		return _winter_frames_cache[cache_key] as SpriteFrames
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	var sheets: Dictionary = {
		"idle": [4, true, 4.0, []],
		"walk": [6, true, 8.0, []],
		"attack": [5, false, 10.0, [1.75, 1.75, 1.5, 4.25, 4.25]],
		"death": [5, false, 6.0, []],
	}
	for anim_name: String in sheets:
		var spec: Array = sheets[anim_name]
		var sheet_path := ("res://sprites/winter/characters/%s_%s.png"
				if winter else "res://sprites/zombie/%s_%s.png") \
				% [prefix, anim_name]
		var sheet := load(sheet_path) as Texture2D
		frames.add_animation(anim_name)
		frames.set_animation_loop(anim_name, bool(spec[1]))
		frames.set_animation_speed(anim_name, float(spec[2]))
		var durations: Array = spec[3]
		for i: int in int(spec[0]):
			var atlas := AtlasTexture.new()
			atlas.atlas = sheet
			atlas.region = Rect2(i * 96, 0, 96, 96)
			frames.add_frame(anim_name, atlas,
					float(durations[i]) if i < durations.size() else 1.0)
	_winter_frames_cache[cache_key] = frames
	return frames


const BOSS_IDLE_SHEET: Texture2D = preload("res://sprites/zombie/boss_idle.png")
const BOSS_WALK_SHEET: Texture2D = preload("res://sprites/zombie/boss_walk.png")
const BOSS_BAT_SHEET: Texture2D = preload("res://sprites/zombie/boss_bat.png")
const BOSS_THROW_SHEET: Texture2D = preload("res://sprites/zombie/boss_throw.png")
const BOSS_DEATH_SHEET: Texture2D = preload("res://sprites/zombie/boss_death.png")
static var _boss_frames_cache: Dictionary = {}


## Boss sprite sheets (192 px frames, tools/slice_koryaga_studio.py):
## one integrated character -- stone backpack, bat, no crown -- with
## idle/walk/bat/throw/death animations. The walk sheet is a full
## Creative Studio regeneration (tools/boss_walk_studio_source.jpg,
## sliced by tools/slice_boss_walk_studio.py): 8 frames with real
## stepping leg poses, after the first generated sheet's walk
## poses were near-identical and the boss glided with frozen legs. Bat and throw frame durations sum
## to the windup clocks, so the swing/release frame lands exactly
## when the damage/stone does.
static func _boss_sprite_frames() -> SpriteFrames:
	# Winter boss sheets have the torn Santa hat painted into every
	# frame; cache per season so a forced override cannot leak.
	var winter: bool = WinterTheme.is_active()
	if _boss_frames_cache.has(winter):
		return _boss_frames_cache[winter] as SpriteFrames
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	var sheet := func(anim_name: String, summer: Texture2D) -> Texture2D:
		if winter:
			return load("res://sprites/winter/characters/boss_%s.png"
				% anim_name) as Texture2D
		return summer
	var sheets: Dictionary = {
		"idle": [sheet.call("idle", BOSS_IDLE_SHEET), 4, true, 4.0, []],
		"walk": [sheet.call("walk", BOSS_WALK_SHEET), 8, true, 8.0, []],
		"attack": [sheet.call("bat", BOSS_BAT_SHEET), 5, false, 1.0,
				[0.16, 0.19, 0.20, 0.10, 0.42]],
		"throw": [sheet.call("throw", BOSS_THROW_SHEET), 5, false, 1.0,
				[0.20, 0.20, 0.25, 0.15, 0.40]],
		"death": [sheet.call("death", BOSS_DEATH_SHEET), 5, false, 1.0,
				[0.12, 0.14, 0.16, 0.20, 0.35]],
	}
	for anim_name: String in sheets:
		var spec: Array = sheets[anim_name]
		frames.add_animation(anim_name)
		frames.set_animation_loop(anim_name, bool(spec[2]))
		frames.set_animation_speed(anim_name, float(spec[3]))
		var durations: Array = spec[4]
		for i: int in int(spec[1]):
			var atlas := AtlasTexture.new()
			atlas.atlas = spec[0]
			atlas.region = Rect2(i * 192, 0, 192, 192)
			frames.add_frame(anim_name, atlas,
					float(durations[i]) if i < durations.size() else 1.0)
	_boss_frames_cache[winter] = frames
	return frames


## Huge boss look: dedicated sprite sheets, fat collision, ground
## shadow and a name plate. Idempotent; safe on host/single/clients.
func _apply_boss_look() -> void:
	if _boss_shadow != null:
		return
	_base_modulate = CARAVAN_TINT if is_secret_boss else BOSS_TINT
	_base_sprite_scale = BOSS_SCALE
	modulate = _base_modulate
	attack_range = BOSS_BAT_RANGE
	if _boss_base_speed <= 0.0:
		_boss_base_speed = speed
	if animated_sprite != null:
		animated_sprite.sprite_frames = _boss_sprite_frames()
		animated_sprite.scale = Vector2.ONE * BOSS_SCALE
		animated_sprite.play("idle")
	if collision_shape != null:
		collision_shape.scale = Vector2(2.1, 2.1)
	if navigation_agent != null:
		navigation_agent.radius = 46.0
		navigation_agent.target_desired_distance = BOSS_BAT_RANGE * 0.8
	_boss_shadow = BossShadow.new()
	_boss_shadow.name = "BossShadow"
	_boss_shadow.z_index = -1
	add_child(_boss_shadow)
	var plate := Label.new()
	plate.name = "BossPlate"
	plate.text = tr("CHEST KEEPER") if is_secret_boss \
		else tr("KORYAGA BOSS")
	plate.add_theme_font_size_override("font_size", 24)
	plate.add_theme_color_override("font_color",
			Color(0.914, 0.706, 0.298) if is_secret_boss
			else Color(0.882, 0.498, 0.369))
	plate.add_theme_color_override("font_outline_color", Color(0.082, 0.118, 0.157))
	plate.add_theme_constant_override("outline_size", 9)
	plate.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plate.size = Vector2(280, 48)
	plate.position = Vector2(-140, -112)
	plate.z_index = 11
	add_child(plate)
	if is_secret_boss:
		# Gold ring + the loot sack he guards, big on the boss body.
		_caravan_mark = CaravanMark.new()
		_caravan_mark.name = "SecretBossMark"
		_caravan_mark.scale = Vector2.ONE * 1.9
		add_child(_caravan_mark)
		_caravan_sack = Sprite2D.new()
		_caravan_sack.name = "LootSack"
		_caravan_sack.texture = load(CARAVAN_SACK_TEXTURE) as Texture2D
		_caravan_sack.scale = Vector2.ONE * 0.85
		_caravan_sack.position = Vector2(64.0, -6.0)
		_caravan_sack.rotation = 0.18
		_caravan_sack.z_index = 2
		add_child(_caravan_sack)


func boss_hp_ratio() -> float:
	return clampf(hp / maxf(max_hp, 1.0), 0.0, 1.0)


func _update_boss_enrage() -> void:
	if not is_boss or boss_enraged or dead or hp <= 0.0:
		return
	if boss_hp_ratio() > BOSS_ENRAGE_RATIO:
		return
	boss_enraged = true
	_base_modulate = Color(1.3, 0.78, 0.72)
	if _boss_base_speed > 0.0 and not NetworkManager.is_client:
		speed = _boss_base_speed * 1.35
	_show_alert_label()
	UISoundManager.play_ui_sound("zombie_death.wav")


## Bat swing: long raised-bat telegraph, then a heavy arc hit with
## big knockback. Stepping/dashing out of BOSS_BAT_STRIKE_RANGE
## makes it whiff, same fairness rule as the normal zombie bite.
func _boss_bat_attack(target: GamePlayer) -> void:
	_can_attack = false
	is_attacking = true
	is_winding_up = true
	boss_action_code = BOSS_ACTION_BAT_WINDUP
	_boss_windup_duration = BOSS_BAT_WINDUP
	facing_left = target.global_position.x < global_position.x
	# Ground ring = exact strike radius for the whole windup.
	telegraph_direction = Vector2.RIGHT
	telegraph_length = BOSS_BAT_STRIKE_RANGE
	_windup_interrupted = false
	_windup_time = 0.0
	_update_animation(false)
	await get_tree().create_timer(BOSS_BAT_WINDUP).timeout
	is_winding_up = false
	boss_action_code = BOSS_ACTION_BAT_SWING
	telegraph_direction = Vector2.ZERO
	telegraph_length = 0.0
	UISoundManager.play_ui_sound("weapon_swing.wav")
	if is_instance_valid(self) and not dead and not _windup_interrupted \
			and is_instance_valid(target) and target.hp > 0.0 \
			and not target.is_airborne and not target.is_hidden \
			and global_position.distance_to(target.global_position) \
				<= BOSS_BAT_STRIKE_RANGE:
		target.take_contact_damage(attack_damage, global_position, 430.0)
	await get_tree().create_timer(0.32).timeout
	boss_action_code = BOSS_ACTION_NONE
	await get_tree().create_timer(0.85).timeout
	if is_instance_valid(self) and not dead:
		_can_attack = true
		is_attacking = false


## Stone throw: pull a stone from the backpack (visible windup),
## lob it at where the hero is heading; the landing ring is the
## exact damage radius. Enraged: three stones in a fan.
func _boss_throw_attack(target: GamePlayer) -> void:
	_can_attack = false
	is_attacking = true
	is_winding_up = true
	boss_action_code = BOSS_ACTION_THROW_WINDUP
	_boss_windup_duration = BOSS_THROW_WINDUP
	facing_left = target.global_position.x < global_position.x
	_windup_interrupted = false
	_windup_time = 0.0
	_update_animation(false)
	# Aim locks when the windup starts: moving during the windup or
	# the flight both dodge the ring. Re-aiming at launch would
	# punish exactly the dodge the telegraph asks for.
	var aim: Vector2 = _predicted_target_position(target, 0.32)
	# Arc + landing ring from the first windup frame, locked to the
	# same aim the stone will use (replicates via telegraph state).
	telegraph_direction = (aim - global_position).normalized()
	telegraph_length = global_position.distance_to(aim)
	await get_tree().create_timer(BOSS_THROW_WINDUP).timeout
	is_winding_up = false
	boss_action_code = BOSS_ACTION_NONE
	telegraph_direction = Vector2.ZERO
	telegraph_length = 0.0
	_throw_cooldown = 1.7 if boss_enraged else 2.7
	if is_instance_valid(self) and not dead and not _windup_interrupted \
			and is_instance_valid(target) and target.hp > 0.0:
		var offsets: Array[Vector2] = [Vector2.ZERO]
		if boss_enraged:
			var side: Vector2 = (aim - global_position).normalized().orthogonal()
			offsets = [Vector2.ZERO, side * 145.0, -side * 145.0]
		for offset: Vector2 in offsets:
			_launch_boss_stone(aim + offset)
	await get_tree().create_timer(0.55).timeout
	if is_instance_valid(self) and not dead:
		_can_attack = true
		is_attacking = false


func _launch_boss_stone(to_pos: Vector2) -> void:
	var from_pos: Vector2 = global_position + Vector2(0, -96)
	_spawn_boss_stone(from_pos, to_pos, true)
	if NetworkManager.is_host:
		sync_boss_stone.rpc(from_pos, to_pos)


@rpc("authority", "call_remote", "reliable")
func sync_boss_stone(from_pos: Vector2, to_pos: Vector2) -> void:
	_spawn_boss_stone(from_pos, to_pos, false)


func _spawn_boss_stone(from_pos: Vector2, to_pos: Vector2,
		authoritative: bool) -> void:
	var parent: Node = get_parent()
	if parent == null:
		return
	var stone := BossStone.new()
	stone.from_pos = from_pos
	stone.to_pos = to_pos
	stone.damage = boss_stone_damage
	stone.authoritative = authoritative and not NetworkManager.is_client
	parent.add_child(stone)
