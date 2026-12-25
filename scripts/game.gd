extends Node2D

## Emitted on the buying client when the host answers a field-shop
## purchase, so the HUD can show bought/failed feedback.
signal supply_purchase_confirmed(success: bool, offer_id: String)
## In-run perks: the local hero must pick 1 of these ids (HUD cards),
## and the host confirmed a pick (close the cards, toast the perk).
signal perk_offer_received(offer_ids: Array, deadline_seconds: float,
		reason: String)
signal perk_choice_confirmed(perk_id: String)

const PLAYER_SCENE: PackedScene = preload("res://scenes/objects/Player.tscn")
const BULLET_SCENE: PackedScene = preload("res://scenes/objects/Bullet.tscn")
const PICKUP_SCENE: PackedScene = preload("res://scenes/objects/Pickup.tscn")
const CHEST_SCENE: PackedScene = preload("res://scenes/objects/Chest.tscn")
const NOISE_LURE_SCENE: PackedScene = preload("res://scenes/objects/NoiseLure.tscn")
const RESIN_PATCH_SCENE: PackedScene = preload("res://scenes/objects/ResinPatch.tscn")
const PULSE_BEACON_SCENE: PackedScene = preload("res://scenes/objects/PulseBeacon.tscn")
const THROWN_ITEM_VISUAL_SCENE: PackedScene = preload("res://scenes/objects/ThrownItemVisual.tscn")
const BOMB_EXPLOSION_SCRIPT: GDScript = preload("res://scripts/bomb_explosion.gd")
const STORM_STRIKE_SCRIPT: GDScript = preload("res://scripts/storm_strike.gd")
const SUPPLY_DROP_SCRIPT: GDScript = preload("res://scripts/supply_drop.gd")
const QUAKE_CRACK_SCRIPT: GDScript = preload("res://scripts/quake_crack.gd")
const WIND_GUST_SCRIPT: GDScript = preload("res://scripts/wind_gust.gd")
const ZOMBIE_SCENE: PackedScene = preload("res://scenes/objects/Zombie.tscn")

@export var map_scene: PackedScene = preload("res://scenes/maps/Island.tscn")

@onready var map_root: Node2D = $MapContainer/NavigationRegion2D/MapRoot
@onready var entities: Node2D = $MapContainer/Entities
@onready var navigation_region: NavigationRegion2D = $MapContainer/NavigationRegion2D
@onready var player_spawner: MultiplayerSpawner = $PlayerSpawner
@onready var bullet_spawner: MultiplayerSpawner = $BulletSpawner
@onready var pickup_spawner: MultiplayerSpawner = $PickupSpawner
@onready var chest_spawner: MultiplayerSpawner = $ChestSpawner
@onready var match_music: AudioStreamPlayer = $MatchMusic

var _next_pickup_id: int = 1
var _next_bullet_id: int = 1
var _next_noise_lure_id: int = 1
var _next_placed_item_id: int = 1
var _next_bomb_explosion_id: int = 1
var _server_fire_at: Dictionary = {}
## Host-side client movement budget (see request_move): peer id ->
## movement credit in px / last packet time in msec / drop snap used.
var _client_move_credit: Dictionary = {}
var _client_move_at_msec: Dictionary = {}
var _client_drop_snapped: Dictionary = {}
var sync_timer: float = 0.0
const SYNC_INTERVAL: float = 0.033


const MODE_CLASSIC := "classic"
const MODE_BATTLE_ROYALE := "battle_royale"
const ADAPTIVE_SYNC_INTERVAL: float = 0.25

# One shared cadence keeps the portal window readable in both supported modes.
# A short warning period prevents an immediate route change at match start.
const PORTAL_INITIAL_DELAY: float = 12.0
const PORTAL_OPEN_DURATION: float = 7.0
const PORTAL_COOLDOWN_DURATION: float = 15.0

var match_time_left: float = 180.0
var match_elapsed: float = 0.0
## Tech metrics: 1 s FPS samples over the match, reported as
## fps_avg/fps_bucket on match_end (see ANALYTICS.md).
var _fps_sample_timer: float = 0.0
var _fps_sample_sum: float = 0.0
var _fps_sample_count: int = 0
var match_finished: bool = false
var match_status: String = "Match starting"
## Winner peer id: -1 undecided, 0 draw / no sole winner, >0 that player.
var match_winner_id: int = -1
## Zombies defeated this match (host/single counted, synced to clients).
var zombies_defeated: int = 0
var _known_alive_zombie_ids: Dictionary = {}
var _match_had_multiple_players: bool = false
## Classic is endless survival (owner request 2026-12-23): waves keep
## coming and growing until every hero runs out of lives. No kill
## goal, no match timer -- the clock counts up, and the run is scored
## by wave reached, zombies defeated and time survived.
const CLASSIC_START_LIVES: int = 3
const CLASSIC_MAX_LIVES: int = 5
const CLASSIC_BONUS_LIFE_EVERY_WAVES: int = 5
const CLASSIC_WAVE_CLEAR_HEAL: float = 20.0
## Hard cap on simultaneously alive zombies: pending wave spawns wait
## instead of piling up, so a long endless run cannot melt the phone.
const WAVE_MAX_ALIVE: int = 36
## Lives left per player id, counting the life being played right now:
## a death spends one, respawn happens while the count stays above 0.
var _lives_by_player: Dictionary = {}
var _classic_new_record: bool = false
var _br_new_record: bool = false
var _progress_saved: bool = false
var _coins_banked: bool = false
var zone_center: Vector2 = Vector2.ZERO
var zone_radius: float = 1200.0
var zone_start_radius: float = 1200.0
var zone_target_radius: float = 260.0
var _state_sync_timer: float = 0.0
var _zone_damage_timer: float = 0.0
var _zone_shrink_ratio: float = 0.0
const ZONE_DAMAGE_TICK_SECONDS: float = 0.5
const ZONE_MIN_DAMAGE_PER_SECOND: float = 2.0
const ZONE_MAX_DAMAGE_PER_SECOND: float = 10.0
var _adaptive_sync_timer: float = 0.0
var _portal_pairs: Dictionary = {}
# Zombie waves: map-placed zombies are wave 1. A wave is cleared by
# defeating its kill quota (wave_size), not by hunting down every last
# scattered straggler — leftovers stay as ambient threats and count
# toward the next quota. Clearing starts the next, larger wave after
# a short breather; Battle Royale ends after wave 3.
# 7 s breather: time to grab the wave supply drop and use the field
# shop before the next wave arrives (owner playtest: ammo starvation).
const WAVE_INTERMISSION: float = 7.0
const WAVE_SPAWN_INTERVAL: float = 0.8
const BR_FINAL_WAVE: int = 3
# Instant-action hook (owner request 2026-12-23): every launch skips
# the menu and opens mid-fight -- a full ring of zombies already
# closing in, exactly the moment the page screenshots promise. Wave 3
# stats, an SMG in hand and a 2 s shield keep it hot but fair: the
# ring is visible on screen, not on top of the hero. For the first
# seconds the HUD teaches the controls inside the fight and shows a
# MENU button, so a returning player is never trapped in the scene.
# Owner tuning 2026-12-23: more zombies, farther away -- the player
# gets a beat to take in the situation and think while the horde
# closes in. Ellipse (y squashed) so the whole ring fits the wide
# screen at that distance.
const HOOK_RING_ZOMBIES: int = 24
const HOOK_RING_WAVE: int = 3
const HOOK_RING_RADIUS: float = 680.0
const HOOK_RING_Y_SQUASH: float = 0.60
const HOOK_SHIELD_SECONDS: float = 2.0
const OPENING_ACTION_SECONDS: float = 7.0
var opening_action_active: bool = false
# Safe tutorial (owner design 2026-12-23, gradual 2026-12-24):
# losing the ring test means newcomer. In a safe place, no waves,
# hero shielded: walk, explore the map, then an enemy appears
# (shoot it) -- then Classic begins right away. Dash, reload and
# perks are taught later, in real matches, when their situation
# first arrives (context tips in the HUD), never all at once and
# never repeated once learned.
var tutorial_active: bool = false
var tutorial_task: String = ""
var _tutorial_enemy: GameZombie
# Supply economy (owner playtest 2026-12-23: "ammo ends by wave 9,
# resources should appear and coins should be spendable"). Endless
# zombie HP scales forever, so ammo sources must renew: zombie field
# packs with a pity guarantee, a supply drop after every classic
# wave, and a field shop that takes match coins. Prices are fixed;
# unspent coins still bank for permanent upgrades, so every purchase
# is "survive now vs upgrade later". Balance consult: Astra via
# TeamoRouter (goal hidden_files/supply-economy/SPEC.md).
const RESOURCE_AMMO_CHANCE_PERCENT: int = 12
const RESOURCE_MEDKIT_CHANCE_PERCENT: int = 2
## The 7th kill since the last ammo drop always drops a field pack.
const RESOURCE_AMMO_PITY_KILLS: int = 7
const RESOURCE_DROP_LIFETIME: float = 35.0
const SUPPLY_DROP_LIFETIME: float = 45.0
const COIN_DROP_LIFETIME: float = 45.0
## Ground-loot hygiene (owner 2026-12-24): chest loot and dropped
## inventory used to lie forever, so a long run carpeted the map
## with junk. Everything on the ground now expires -- ordinary
## items in 90 s, weapons/armor (the finds worth returning for)
## in 180 s, with a blink warning before vanishing -- and the
## number of lying items is capped, oldest ordinary loot first.
const GROUND_LOOT_LIFETIME: float = 90.0
const VALUABLE_LOOT_LIFETIME: float = 180.0
const MAX_GROUND_PICKUPS: int = 36
const MAX_GROUND_COINS: int = 72
const SUPPLY_MEDKIT_EVERY_WAVES: int = 5
const SUPPLY_AMMO_PRICE: int = 45
const SUPPLY_MEDKIT_PRICE: int = 100
const SUPPLY_BOMB_PRICE: int = 80
const SUPPLY_BEACON_PRICE: int = 90
## Shop ammo is two field packs; buying stops at six packs of reserve
## so early waves cannot stockpile the whole endless run.
const SUPPLY_AMMO_PACKS_PER_BUY: int = 2
const SUPPLY_RESERVE_PACK_CAP: int = 6
const SUPPLY_OFFER_IDS: Array[String] = [
	"ammo", "medkit", "tar_bomb", "echo_beacon"]
var wave_number: int = 1
var _wave_anchors: Array[Vector2] = []
var _wave_pending_spawns: int = 0
var _wave_kill_quota: int = 0
var _wave_kills_baseline: int = 0
var _br_waves_done: bool = false
var _wave_spawn_timer: float = 0.0
var _wave_intermission_timer: float = -1.0
var _next_wave_zombie_id: int = 1
var _runners_this_wave: int = 0
var _spitters_this_wave: int = 0
var _exploders_this_wave: int = 0
var _shieldbearers_this_wave: int = 0
var _splitters_this_wave: int = 0
var _chargers_this_wave: int = 0
var _menders_this_wave: int = 0
var _burrowers_this_wave: int = 0
var _leapers_this_wave: int = 0
var _hookers_this_wave: int = 0
var _blinkers_this_wave: int = 0
var _thieves_this_wave: int = 0
var _planters_this_wave: int = 0
var _freezers_this_wave: int = 0
var _lobbers_this_wave: int = 0
var _shockers_this_wave: int = 0
var _vortexes_this_wave: int = 0
var _embers_this_wave: int = 0
## Split families awaiting their minis (family-reunion secret):
## family_id -> {deadline_msec, remaining}. Host/single only.
var _split_families: Dictionary = {}
var _boss_spawned_wave: int = 0
## Secret boss (roadmap layer 2): opening every chest on the map
## early in a classic run wakes the Chest Keeper. Host/single counts.
var _chests_total: int = 0
var _chests_opened_ids: Dictionary = {}
var _secret_boss_spawned: bool = false
## Eclipse (roadmap layer 2, second random match event): classic
## waves 6/12/18... go dark for ECLIPSE_SECONDS -- zombies run
## faster (capped, see zombie.gd) but every coin drop pays double,
## so the dark wave is a risk the hero wants to farm, not hide from.
## Host/single owns the timer; clients mirror it via match state.
const ECLIPSE_SECONDS: float = 40.0
## Second secret, Dark Hunter: this many hero kills inside ONE
## eclipse joins the secret collection (shelf hint only teases it).
const ECLIPSE_SECRET_KILLS: int = 15
var eclipse_time_left: float = 0.0
var _eclipse_kills: int = 0
var _eclipse_modulate: CanvasModulate = null
## Unstable portals (roadmap layer 2, third random match event):
## classic waves 8/17/26... the portals crackle magenta and stay
## OPEN the whole event -- a free escape hatch -- but the exit is
## scrambled: heroes are thrown to random safe ground 260-520 px
## from the exit end instead of landing on it. Risk for speed.
## Host/single owns the timer; clients mirror it via match state
## and the portal-state sync carries the unstable flag.
const UNSTABLE_PORTALS_SECONDS: float = 45.0
const UNSTABLE_EXIT_MIN: float = 260.0
const UNSTABLE_EXIT_MAX: float = 520.0
var unstable_portals_time_left: float = 0.0
## Thief stole: status line so the hero knows why his coins
## dropped and that the chase is on.
func note_thief_stole(amount: int) -> void:
	if not match_finished:
		match_status = tr("Thief stole %d coins! Catch it!") % amount


## Sixteenth secret, Caught the Thief: kill the thief inside
## the short window after it snatched your coins.
func note_thief_caught() -> void:
	if is_battle_royale_mode() or GameState.secret_found("caught_thief"):
		return
	var first_time: bool = GameState.mark_secret_found("caught_thief")
	Analytics.track("match_event", {"event": "secret_caught_thief",
			"outcome": "found", "wave": wave_number,
			"mode": "classic",
			"map": NetworkManager.map_name.to_lower(),
			"first_time": first_time})
	UISoundManager.play_ui_sound("caravan_jingle.wav")
	if not match_finished:
		match_status = "NEW SECRET FOUND!"


## Seventeenth secret, Friendly Fire: one planter bomb
## killed five of its own pack. Bait the ring, step out.
func note_planter_friendly_fire() -> void:
	if is_battle_royale_mode() or GameState.secret_found("friendly_fire"):
		return
	var first_time: bool = GameState.mark_secret_found("friendly_fire")
	Analytics.track("match_event", {"event": "secret_friendly_fire",
			"outcome": "found", "wave": wave_number,
			"mode": "classic",
			"map": NetworkManager.map_name.to_lower(),
			"first_time": first_time})
	UISoundManager.play_ui_sound("caravan_jingle.wav")
	if not match_finished:
		match_status = "NEW SECRET FOUND!"


## Eighteenth secret, Ice Statues: shatter this many frozen
## pack zombies from one freezer nova before they thaw. The
## nova opens the window; each frozen death inside it counts.
const FROST_SECRET_SHATTERS: int = 4
const FROST_SECRET_WINDOW_MSEC: int = 2700
var _frost_shatters: int = 0
var _frost_nova_msec: int = -1000000


func note_frost_nova() -> void:
	_frost_shatters = 0
	_frost_nova_msec = Time.get_ticks_msec()


func note_frozen_shattered() -> void:
	if Time.get_ticks_msec() - _frost_nova_msec \
			> FROST_SECRET_WINDOW_MSEC:
		return
	_frost_shatters += 1
	if _frost_shatters < FROST_SECRET_SHATTERS:
		return
	if is_battle_royale_mode() or GameState.secret_found("ice_statues"):
		return
	var first_time: bool = GameState.mark_secret_found("ice_statues")
	Analytics.track("match_event", {"event": "secret_ice_statues",
			"outcome": "found", "wave": wave_number,
			"mode": "classic",
			"map": NetworkManager.map_name.to_lower(),
			"first_time": first_time})
	UISoundManager.play_ui_sound("caravan_jingle.wav")
	if not match_finished:
		match_status = "NEW SECRET FOUND!"


## Nineteenth secret, Acid Bath: one lobber pool melted five
## of its own pack. Bait the ring, kite around the pool.
func note_acid_bath() -> void:
	if is_battle_royale_mode() or GameState.secret_found("acid_bath"):
		return
	var first_time: bool = GameState.mark_secret_found("acid_bath")
	Analytics.track("match_event", {"event": "secret_acid_bath",
			"outcome": "found", "wave": wave_number,
			"mode": "classic",
			"map": NetworkManager.map_name.to_lower(),
			"first_time": first_time})
	UISoundManager.play_ui_sound("caravan_jingle.wav")
	if not match_finished:
		match_status = "NEW SECRET FOUND!"


## Twentieth secret, Chain Reaction: one shocker nova killed
## five of its own pack. Bait the storm ring, step out.
func note_chain_reaction() -> void:
	if is_battle_royale_mode() or GameState.secret_found("chain_reaction"):
		return
	var first_time: bool = GameState.mark_secret_found("chain_reaction")
	Analytics.track("match_event", {"event": "secret_chain_reaction",
			"outcome": "found", "wave": wave_number,
			"mode": "classic",
			"map": NetworkManager.map_name.to_lower(),
			"first_time": first_time})
	UISoundManager.play_ui_sound("caravan_jingle.wav")
	if not match_finished:
		match_status = "NEW SECRET FOUND!"


## Twenty-first secret, Whirlpool: one vortex crushed five
## of its own pack in its core. Bait the ring, dash out.
func note_whirlpool() -> void:
	if is_battle_royale_mode() or GameState.secret_found("whirlpool"):
		return
	var first_time: bool = GameState.mark_secret_found("whirlpool")
	Analytics.track("match_event", {"event": "secret_whirlpool",
			"outcome": "found", "wave": wave_number,
			"mode": "classic",
			"map": NetworkManager.map_name.to_lower(),
			"first_time": first_time})
	UISoundManager.play_ui_sound("caravan_jingle.wav")
	if not match_finished:
		match_status = "NEW SECRET FOUND!"


## Twenty-second secret, Wildfire: one ember fire burned
## five of its own pack. Bait the ring, dash out.
func note_wildfire() -> void:
	if is_battle_royale_mode() or GameState.secret_found("wildfire"):
		return
	var first_time: bool = GameState.mark_secret_found("wildfire")
	Analytics.track("match_event", {"event": "secret_wildfire",
			"outcome": "found", "wave": wave_number,
			"mode": "classic",
			"map": NetworkManager.map_name.to_lower(),
			"first_time": first_time})
	UISoundManager.play_ui_sound("caravan_jingle.wav")
	if not match_finished:
		match_status = "NEW SECRET FOUND!"


## Twelfth secret, Sudden Guest: this many hero kills landed
## within PORTAL_SECRET_WINDOW seconds after exiting a portal,
## inside ONE unstable-portals event (each exit re-arms the
## window, kills accumulate across exits). The event stops being
## a pure escape hatch: jump in, land in the pack, strike fast.
const PORTAL_SECRET_KILLS: int = 6
const PORTAL_SECRET_WINDOW: float = 4.0
var _portal_secret_kills: int = 0
var _portal_exit_window_left: float = 0.0
## Storm (roadmap layer 2, fourth random match event): classic
## waves 14/23/32... a thunderstorm rolls over the map for
## STORM_SECONDS -- lightning telegraphs a ring, then strikes:
## zombies inside die, heroes inside take STORM_HERO_DAMAGE. The
## horde chases the hero, so the play is to bait the ring, step
## out, and let the sky do the killing. Host/single owns the
## timer and the strikes; clients mirror the timer via match
## state and watch telegraphs through an RPC.
const STORM_SECONDS: float = 40.0
const STORM_STRIKE_INTERVAL: float = 2.4
const STORM_TELEGRAPH_SECONDS: float = 0.9
const STORM_RADIUS: float = 150.0
const STORM_HERO_DAMAGE: float = 18.0
## Third secret, Thunder Lord: this many lightning kills inside
## ONE storm joins the secret collection (shelf hint teases it).
const STORM_SECRET_KILLS: int = 10
var storm_time_left: float = 0.0
var _storm_kills: int = 0
var _storm_strike_timer: float = 0.0
var _storm_modulate: CanvasModulate = null
var _storm_rain: CPUParticles2D = null
## Supply drop (roadmap layer 2, fifth random match event): classic
## waves 11/29/38... a parachute crate falls near the action and
## waits SUPPLY_DROP_WAIT_SECONDS on the ground. Reach it through
## the horde for coins + medkit + ammo; ignore it and it is gone.
## Host/single owns spawn/claim/expiry; clients get the crate by RPC.
const SUPPLY_DROP_WAIT_SECONDS: float = 35.0
const SUPPLY_DROP_CLAIM_RADIUS: float = 95.0
var _supply_drop: GameSupplyDrop = null
## Earthquake (roadmap layer 2, sixth random match event):
## classic waves 21/39/57... for QUAKE_SECONDS the ground splits
## along telegraphed lines near the action -- step off the band,
## let the horde chasing you stay on it. Host/single owns the
## timer and ruptures; clients mirror the timer via match state
## and watch cracks through an RPC.
const QUAKE_SECONDS: float = 36.0
const QUAKE_CRACK_INTERVAL: float = 2.8
const QUAKE_TELEGRAPH_SECONDS: float = 1.0
const QUAKE_LENGTH: float = 820.0
const QUAKE_HALF_WIDTH: float = 56.0
const QUAKE_HERO_DAMAGE: float = 16.0
## Fifth secret, Rift Child: this many crack kills inside ONE
## earthquake joins the secret collection (shelf hint teases it).
const QUAKE_SECRET_KILLS: int = 12
var quake_time_left: float = 0.0
var _quake_kills: int = 0
var _quake_crack_timer: float = 0.0
## Windstorm (roadmap layer 2, seventh random match event):
## classic waves 27/33/51... for WIND_SECONDS telegraphed gusts
## shove hero and horde the same way -- ride the push, shoot
## while the pack slides past. Host/single owns phases and the
## push; clients mirror the timer via match state and watch
## arrows through an RPC.
const WIND_SECONDS: float = 36.0
const WIND_GUST_INTERVAL: float = 4.2
const WIND_TELEGRAPH_SECONDS: float = 1.0
const WIND_GUST_SECONDS: float = 1.4
const WIND_HERO_PUSH: float = 260.0
const WIND_ZOMBIE_PUSH: float = 300.0
## Seventh secret, Wind Rider: this many hero kills landed
## while a gust is actually blowing, inside ONE windstorm.
const WIND_SECRET_KILLS: int = 8
var wind_time_left: float = 0.0
var _wind_kills: int = 0
var _wind_phase: int = 0 # 0 calm, 1 telegraph, 2 gust
var _wind_phase_timer: float = 0.0
var _wind_dir: Vector2 = Vector2.RIGHT
var _wind_hero_push_timer: float = 0.0
var _runner_hint_shown: bool = false
var _spitter_hint_shown: bool = false
var _kills_since_ammo_drop: int = 0
var _pending_portal_transfers: Dictionary = {}
# In-run perks (scripts/perks.gd): host/single drafts 1-of-3 offers at
# wave milestones, validates the pick, applies and replicates it.
var _perk_offers: Dictionary = {} # peer_id -> Array[String] pending
var _perk_deadlines: Dictionary = {} # peer_id -> seconds left (online)
var _perk_bargain_first_buy: Dictionary = {} # peer_id -> bool armed
var _perk_pending: Dictionary = {} # peer_id -> Array[String] queued milestone reasons
var _perk_kills_by_player: Dictionary = {} # peer_id -> personal kills (BR event)
var _br_event_perk_done: Dictionary = {} # peer_id -> bool, once per BR match
var _perk_rng := RandomNumberGenerator.new()
## Adaptive horde (owner idea 2026-12-24): zombies learn the hero's
## habits and a growing minority of each wave acts on them -- ambush
## at favorite ground, wait in the favorite bush, lead shots toward
## the habitual dash. Host/single only; clients mirror the result.
var adaptive_horde := AdaptiveHorde.new()
var _adaptive_observe_timer: float = 0.0
var _adaptive_save_timer: float = 20.0
var _adaptive_credit: float = 0.0
var _adaptive_was_dashing: bool = false
var _adaptive_was_hidden: bool = false
const ADAPTIVE_OBSERVE_INTERVAL: float = 0.5
const ADAPTIVE_MAX_BUSH_AMBUSHERS: int = 2
var _portal_effect_revisions: Dictionary = {}


func _portals_allowed() -> bool:
	# The onboarding ring and safe tutorial are staged inside a classic
	# match, but they are not classic: no portal toast over the FIGHT
	# scene (owner playtest 2026-12-23) and no teleporting out of the
	# ring or away from a tutorial task.
	return NetworkManager.game_mode in [MODE_CLASSIC, MODE_BATTLE_ROYALE] \
			and not opening_action_active and not tutorial_active


## Portals are configured in _ready before the onboarding staging sets
## its flags, so staging switches the pairs off explicitly.
func _disable_portals() -> void:
	for pair: PortalPair in _portal_pairs.values():
		pair.is_open = false
		pair.hide()
		pair.process_mode = Node.PROCESS_MODE_DISABLED
	_portal_pairs.clear()


func _configure_portals() -> void:
	_portal_pairs.clear()
	# The match advances pairs after player movement; clients only consume state.
	process_physics_priority = 10
	for node: Node in map_root.find_children("*", "", true, false):
		if not node is PortalPair:
			continue
		var pair: PortalPair = node as PortalPair
		pair.set_physics_process(false)
		if not _portals_allowed():
			pair.is_open = false
			pair.hide()
			pair.process_mode = Node.PROCESS_MODE_DISABLED
			continue
		if is_battle_royale_mode():
			# Both ends must start inside the zone (see br_loot_position);
			# direct assignment, set_endpoints is authority-only and
			# every peer must place its own copy identically.
			var taken: Array[Vector2] = []
			var world_a := _br_safe_position(pair.to_global(pair.point_a), taken)
			taken.append(world_a)
			var world_b := _br_safe_position(pair.to_global(pair.point_b), taken)
			pair.point_a = pair.to_local(world_a)
			pair.point_b = pair.to_local(world_b)
		pair.initial_delay = PORTAL_INITIAL_DELAY
		pair.open_duration = PORTAL_OPEN_DURATION
		pair.closed_duration = PORTAL_COOLDOWN_DURATION
		# Restart the phase so every map gets the same opening warning and cadence.
		pair._elapsed = 0.0
		pair._remaining = PORTAL_INITIAL_DELAY
		pair._set_open(false)
		var pair_id: String = str(map_root.get_path_to(pair))
		_portal_pairs[pair_id] = pair
		pair.open_state_changed.connect(_on_portal_open_changed.bind(pair_id))
		pair.player_teleported.connect(_on_portal_player_teleported.bind(pair_id))


func _physics_process(delta: float) -> void:
	if match_finished or not _portals_allowed():
		return
	if NetworkManager.is_single or NetworkManager.is_host:
		for pair: PortalPair in _portal_pairs.values():
			pair._physics_process(delta)


func _portal_states() -> Dictionary:
	var states: Dictionary = {}
	for pair_id: String in _portal_pairs:
		states[pair_id] = (_portal_pairs[pair_id] as PortalPair).get_open_state()
	return states


func _on_portal_open_changed(_open: bool, _pair_id: String) -> void:
	if NetworkManager.is_host:
		sync_portal_states.rpc(_portal_states())


@rpc("authority", "call_remote", "reliable")
func sync_portal_states(states: Dictionary) -> void:
	if not NetworkManager.is_client or not _portals_allowed():
		return
	for pair_id: Variant in states:
		var pair: PortalPair = _portal_pairs.get(pair_id) as PortalPair
		if pair != null and states[pair_id] is Dictionary:
			pair.apply_open_state(states[pair_id])


func _on_portal_player_teleported(player: GamePlayer, departure: Vector2, arrival: Vector2, pair_id: String) -> void:
	# Unstable portals: the exit throws the hero to scrambled safe
	# ground near the exit end (host/single decides, clients get
	# the final arrival in the transfer RPC below).
	var final_arrival: Vector2 = arrival
	if unstable_portals_time_left > 0.0 and not NetworkManager.is_client:
		final_arrival = _scrambled_portal_arrival(arrival, player)
		if final_arrival != arrival:
			player.global_position = final_arrival
			player.velocity = Vector2.ZERO
			player.knockback_velocity = Vector2.ZERO
			player.set_trajectory(final_arrival, Vector2.ZERO)
			player.network_position_q = Vector2i(
				NetworkManager.quantize(final_arrival.x),
				NetworkManager.quantize(final_arrival.y))
			var pair: PortalPair = _portal_pairs.get(pair_id) as PortalPair
			if pair != null:
				pair.play_transfer_effect(arrival, final_arrival)
	# Advance the movement epoch so old client packets cannot undo a portal transfer.
	player.movement_revision += 1
	if NetworkManager.is_host:
		sync_portal_transfer.rpc(pair_id, int(player.peer_id), departure, final_arrival, player.movement_revision)
	# Portal perks resolve where the teleport is authoritative.
	if not NetworkManager.is_client:
		if unstable_portals_time_left > 0.0:
			# Sudden Guest window: kills right after the exit count.
			_portal_exit_window_left = PORTAL_SECRET_WINDOW
		player.on_portal_exit_perks()
		if player.portal_blast_ready():
			player.arm_portal_blast_cooldown()
			_portal_blast(final_arrival, int(player.peer_id))


## Blast Exit perk: portal arrival wave -- knockback + 0.6 s stun
## within 160 px (boss gets knockback only, echo rules apply).
func _portal_blast(at: Vector2, owner_id: int) -> void:
	UISoundManager.play_ui_sound("dash.wav")
	for node: Node in get_tree().get_nodes_in_group("enemy"):
		if node is GameZombie and not (node as GameZombie).dead:
			var zombie := node as GameZombie
			if at.distance_to(zombie.global_position) <= 160.0:
				zombie.knockback_velocity = (zombie.global_position - at) \
						.normalized() * 560.0
				zombie.last_attacker_id = owner_id
				if not zombie.is_boss:
					zombie.apply_echo_stun(0.6)


@rpc("authority", "call_remote", "reliable")
func sync_portal_transfer(
	pair_id: String, player_id: int, departure: Vector2, arrival: Vector2,
	revision: int
) -> void:
	if not NetworkManager.is_client or not _portals_allowed():
		return
	var pair: PortalPair = _portal_pairs.get(pair_id) as PortalPair
	if pair == null or not departure.is_finite() or not arrival.is_finite() or revision < 0:
		return
	var effect_key: String = "%s:%d" % [pair_id, player_id]
	if revision <= int(_portal_effect_revisions.get(effect_key, -1)):
		return
	_portal_effect_revisions[effect_key] = revision
	pair.play_transfer_effect(departure, arrival)
	var transfer: Dictionary = {"position": arrival, "revision": revision}
	var player: GamePlayer = _find_player(player_id)
	if player == null:
		_pending_portal_transfers[player_id] = transfer
	else:
		_apply_portal_position(player, transfer)


func _apply_portal_position(player: GamePlayer, transfer: Dictionary) -> void:
	var revision: int = int(transfer["revision"])
	# A newer position snapshot may already have applied this movement epoch.
	if revision <= player.movement_revision:
		return
	var arrival: Vector2 = transfer["position"]
	player.apply_movement_snapshot(revision, arrival)
	player.knockback_velocity = Vector2.ZERO
	player.network_position_q = Vector2i(NetworkManager.quantize(arrival.x), NetworkManager.quantize(arrival.y))


func _apply_pending_portal_transfer(player: GamePlayer) -> void:
	var player_id: int = int(player.peer_id)
	if _pending_portal_transfers.has(player_id):
		_apply_portal_position(player, _pending_portal_transfers[player_id])
		_pending_portal_transfers.erase(player_id)


func is_battle_royale_mode() -> bool:
	return NetworkManager.game_mode == MODE_BATTLE_ROYALE


## Asked by the hero at the moment of death, before the death is
## booked: respawn only if a spare life remains after this one.
func can_respawn(player_id: int = 1) -> bool:
	if is_battle_royale_mode() or match_finished:
		return false
	return lives_left(player_id) > 1


func lives_left(player_id: int) -> int:
	return int(_lives_by_player.get(player_id, CLASSIC_START_LIVES))


## Total lives across the heroes currently in the match; 1 (not 0)
## while nobody has spawned yet, so an empty arena never "ends".
func _total_lives_left() -> int:
	var players: Array = _all_players()
	if players.is_empty():
		return 1
	var total: int = 0
	for player: GamePlayer in players:
		total += lives_left(int(player.peer_id))
	return total


static func lives_hearts(lives: int) -> String:
	var hearts: String = ""
	for i: int in maxi(lives, 0):
		hearts += "♥"
	for i: int in maxi(CLASSIC_START_LIVES - lives, 0):
		hearts += "♡"
	return hearts


## Zone damage ramps with the shrink: a forgiving 2 HP/s early (time to
## run back in) up to 10 HP/s in the final circle. It used to be a flat
## 40 HP/s, which killed anyone caught outside in 2.5 seconds.
static func zone_damage_per_second(shrink_ratio: float) -> float:
	return lerpf(ZONE_MIN_DAMAGE_PER_SECOND, ZONE_MAX_DAMAGE_PER_SECOND,
		clampf(shrink_ratio, 0.0, 1.0))


func is_position_outside_zone(world_position: Vector2) -> bool:
	return is_battle_royale_mode() and not match_finished \
		and world_position.distance_to(zone_center) > zone_radius


## Point pulled inside the circle keeping its direction, with a
## safety margin from the edge. Zombies steer to this instead of
## chasing a hero (or a lure / ambush bush) out of the zone.
static func zone_safe_point(point: Vector2, center: Vector2,
		radius: float, margin: float = 70.0) -> Vector2:
	var offset: Vector2 = point - center
	var limit: float = maxf(radius - margin, 0.0)
	if offset.length() <= limit or offset.length_squared() < 0.01:
		return point
	return center + offset.normalized() * limit


## Starting zone radius for a map with the given half-diagonal. Small
## maps keep the original 0.72 factor capped at 1400 (Island unchanged);
## a huge map (City, half-diagonal ~3965) must not scale linearly or
## the shrink loses all pressure and the run-in becomes a marathon, so
## beyond that the factor drops to 0.55 capped at 2200: the outer
## districts are lootable early, then the zone cuts them off.
static func zone_start_radius_for(half_diagonal: float) -> float:
	if half_diagonal <= 2000.0:
		return clampf(half_diagonal * 0.72, 650.0, 1400.0)
	return clampf(half_diagonal * 0.55, 1400.0, 2200.0)


## Parachute landing clamp for the map: the old fixed 1120 on Island,
## wider on a huge map so outer districts are real landing choices,
## always comfortably inside the starting zone.
static func drop_radius_for(zone_start_radius_value: float) -> float:
	return clampf(zone_start_radius_value * 0.75, 1120.0, 1650.0)


## BR loot fairness: chest/portal markers are authored for classic,
## where the whole map is in play. On wide maps (Desert, City) several
## sit far outside the starting zone -- past even the parachute clamp
## -- so in Battle Royale they were lootable only by taking zone
## damage, and both Desert portal ends teleported between two
## damaging spots. In BR such a point is pulled radially to just
## inside the starting circle: still edge loot the shrink soon cuts
## off, but reachable without damage. Pure and deterministic, so
## every peer derives the same portal ends; classic is untouched.
const BR_LOOT_EDGE_MARGIN := 140.0


static func br_loot_position(world_position: Vector2, center: Vector2,
		zone_start: float) -> Vector2:
	var offset := world_position - center
	var limit := maxf(zone_start - BR_LOOT_EDGE_MARGIN, 0.0)
	if offset.length() <= limit:
		return world_position
	return center + offset.normalized() * limit


## br_loot_position snapped to real walkable ground, kept clear of
## points already placed (two pulled chests must not stack). The
## spiral search is fixed-order, so host and clients agree.
func _br_safe_position(world_position: Vector2,
		taken: Array[Vector2]) -> Vector2:
	var wanted := br_loot_position(world_position, zone_center,
			zone_start_radius)
	if wanted == world_position:
		return world_position
	var limit := zone_start_radius - 80.0
	for ring in range(0, 13):
		var radius := float(ring) * 50.0
		var steps := 1 if ring == 0 else 16
		for step in steps:
			var candidate := wanted + Vector2.from_angle(
					TAU * float(step) / float(steps)) * radius
			if candidate.distance_to(zone_center) > limit:
				continue
			if not _is_spawn_point_clear(candidate):
				continue
			var crowded := false
			for other in taken:
				if candidate.distance_to(other) < 180.0:
					crowded = true
					break
			if not crowded:
				return candidate
	return wanted


## Centre and radii come from the loaded map's tile bounds, not a fixed
## (0, 0) / 1200: maps differ hugely in size, so one fixed circle
## either covers a small map whole or cuts a big one unfairly. Every
## peer loads the same map, so every peer derives the same centre.
func _configure_zone_for_map() -> void:
	zone_center = Vector2.ZERO
	zone_start_radius = 1200.0
	zone_target_radius = 260.0
	var best_layer: TileMapLayer = null
	var best_area: int = 0
	for node: Node in map_root.find_children("*", "TileMapLayer", true, false):
		var layer := node as TileMapLayer
		# The Backdrop layer (ocean / more city past the playable
		# rect) is visual only: its rect is bigger than the arena
		# and must not stretch the zone.
		if not layer.collision_enabled:
			continue
		var rect: Rect2i = layer.get_used_rect()
		if rect.get_area() > best_area:
			best_area = rect.get_area()
			best_layer = layer
	if best_layer != null and best_layer.tile_set != null:
		var rect: Rect2i = best_layer.get_used_rect()
		var half_tile: Vector2 = Vector2(best_layer.tile_set.tile_size) * 0.5
		var min_corner: Vector2 = best_layer.to_global(
			best_layer.map_to_local(rect.position) - half_tile)
		var max_corner: Vector2 = best_layer.to_global(
			best_layer.map_to_local(rect.position + rect.size - Vector2i.ONE) + half_tile)
		zone_center = (min_corner + max_corner) * 0.5
		var half_diagonal: float = min_corner.distance_to(max_corner) * 0.5
		zone_start_radius = zone_start_radius_for(half_diagonal)
		zone_target_radius = minf(260.0, zone_start_radius * 0.34)
	zone_radius = zone_start_radius
	_zone_shrink_ratio = 0.0
	_zone_damage_timer = 0.0


func _configure_match_rules() -> void:
	# Classic counts survival time up from zero; only BR counts down.
	match_time_left = 0.0 if NetworkManager.game_mode == MODE_CLASSIC else 210.0
	match_elapsed = 0.0
	_fps_sample_timer = 0.0
	_fps_sample_sum = 0.0
	_fps_sample_count = 0
	_lives_by_player.clear()
	_classic_new_record = false
	_br_new_record = false
	_configure_zone_for_map()
	match_status = "Classic battle" if NetworkManager.game_mode == MODE_CLASSIC else "Battle Royale"
	if has_node("MatchOverlay"):
		$MatchOverlay.configure(zone_center, zone_radius, is_battle_royale_mode())

## Anonymous funnel events (autoloads/Analytics.gd): mode/map/wave only,
## nothing personal; queued locally until an endpoint is approved.
func _track_match_start() -> void:
	# FTUE funnel: the ring and the tutorial are their own steps, so
	# "first real match" only counts a normal match start.
	var first_match: bool = not opening_action_active \
		and not tutorial_active and Analytics.first_time("match")
	Analytics.track("match_start", {
		"mode": "battle_royale" if is_battle_royale_mode() else "classic",
		"map": NetworkManager.map_name.to_lower(),
		"level": GameState.current_level,
		"online": not NetworkManager.is_single,
		"opening": opening_action_active,
		"tutorial": tutorial_active,
		"first_time": first_match,
	})
	# Heartbeat context: a session that vanishes mid-match still
	# shows mode/map/wave in its last heartbeat (Analytics.gd).
	Analytics.set_context(
		"battle_royale" if is_battle_royale_mode() else "classic",
		NetworkManager.map_name.to_lower(), wave_number,
		"tutorial" if tutorial_active else "match")


func _ready() -> void:
	NetworkManager.clear_snapshots()
	_configure_spawners()
	_start_music()
	_select_and_load_map()
	_load_adaptive_habits()
	_configure_match_rules()
	_configure_portals()
	_capture_wave_anchors()
	call_deferred("_configure_existing_entity_synchronizers")
	_setup_navigation.call_deferred()
	if NetworkManager.is_single:
		var player: GamePlayer = _spawn_player({"peer_id": 1, "position": _spawn_position(0)}) as GamePlayer
		entities.add_child(player, true)
		_bind_local_player(player)
		_spawn_chests()
		var instant_action: bool = GameState.consume_instant_action()
		if instant_action and not is_battle_royale_mode():
			_stage_instant_action(player)
		elif GameState.consume_tutorial() and not is_battle_royale_mode():
			_stage_safe_tutorial(player)
		_track_match_start()
		return
	if not NetworkManager.player_connected.is_connected(_on_peer_joined_game):
		NetworkManager.player_connected.connect(_on_peer_joined_game)
	if not NetworkManager.player_disconnected.is_connected(_on_peer_left_game):
		NetworkManager.player_disconnected.connect(_on_peer_left_game)
	await get_tree().process_frame
	await get_tree().process_frame
	if NetworkManager.is_host:
		_spawn_online_player(1)
		for peer: int in multiplayer.get_peers():
			_spawn_online_player(peer)
		_spawn_chests()
	else:
		await get_tree().process_frame
		_bind_existing_local_player()
		client_game_ready.rpc_id(1)
	_track_match_start()


## Ring offsets around the hero: one zombie at the top, alternating
## radii so the ring reads as a closing horde, not a parade circle.
## Pure, unit-tested.
static func hook_ring_offsets(count: int, radius: float) -> Array[Vector2]:
	var offsets: Array[Vector2] = []
	for i: int in maxi(count, 0):
		var angle: float = -PI * 0.5 + TAU * float(i) / float(maxi(count, 1))
		var ring_radius: float = radius * (0.92 if i % 2 == 0 else 1.1)
		offsets.append(Vector2.from_angle(angle) * ring_radius)
	return offsets


## First clear ground near the wanted ring slot: shrink/grow the
## radius and nudge the angle before giving up, so no ring zombie
## starts inside a wall, a ruin or the sea.
func _hook_ring_position(center: Vector2, offset: Vector2) -> Vector2:
	for scale: float in [1.0, 0.85, 1.18, 0.7, 1.35]:
		for nudge: float in [0.0, 0.18, -0.18, 0.36, -0.36]:
			var candidate: Vector2 = center + offset.rotated(nudge) * scale
			if _is_spawn_point_clear(candidate):
				return candidate
	return center + offset


## The hook itself: no menu, no intro, no quiet walk to the first
## zombie. The hero opens his eyes already surrounded at wave 3,
## SMG in hand, shield ticking -- break the ring or get eaten.
## Clearing it flows into wave 4 and the wave-5 boss, so the first
## minute keeps escalating instead of peaking at second one.
func _stage_instant_action(player: GamePlayer) -> void:
	opening_action_active = true
	_disable_portals()
	wave_number = HOOK_RING_WAVE
	# Winning the ring means killing the whole ring, not the quota.
	_wave_kill_quota = HOOK_RING_ZOMBIES
	_wave_kills_baseline = zombies_defeated
	_wave_pending_spawns = 0
	_wave_intermission_timer = -1.0
	_runners_this_wave = 0
	_spitters_this_wave = 0
	_exploders_this_wave = 0
	_shieldbearers_this_wave = 0
	_splitters_this_wave = 0
	_chargers_this_wave = 0
	_menders_this_wave = 0
	_burrowers_this_wave = 0
	_leapers_this_wave = 0
	_hookers_this_wave = 0
	_blinkers_this_wave = 0
	_thieves_this_wave = 0
	_planters_this_wave = 0
	_freezers_this_wave = 0
	_lobbers_this_wave = 0
	_shockers_this_wave = 0
	_vortexes_this_wave = 0
	_embers_this_wave = 0
	if player.inventory.add_item("smg"):
		for slot: int in player.inventory.max_slots:
			if str(player.inventory.get_slot(slot).get("id", "")) == "smg":
				player.select_inventory_slot(slot)
				break
	player.inventory.add_item("ammo_smg", 60)
	player.grant_landing_shield(HOOK_SHIELD_SECONDS)
	var offsets: Array[Vector2] = hook_ring_offsets(
		HOOK_RING_ZOMBIES, HOOK_RING_RADIUS)
	for i: int in offsets.size():
		var offset: Vector2 = offsets[i] * Vector2(1.0, HOOK_RING_Y_SQUASH)
		var at: Vector2 = _hook_ring_position(player.global_position, offset)
		var hp: float = wave_zombie_hp(wave_number)
		var speed: float = wave_zombie_speed(wave_number) * randf_range(0.92, 1.08)
		var is_runner: bool = i == 5
		if is_runner:
			_runners_this_wave += 1
			hp = runner_hp(hp)
			speed = minf(
				runner_speed(wave_zombie_speed(wave_number)), 165.0)
		entities.add_child(_make_wave_zombie(
			"hook_ring_%d" % i, at, hp, speed, is_runner,
			wave_zombie_damage(wave_number)), true)
	match_status = "SURROUNDED! Break the ring!"


## True only while the opening scene is teaching: the HUD banner and
## MENU button live exactly this long, then the fight is just the game.
func is_opening_action() -> bool:
	return opening_action_active and not match_finished \
		and match_elapsed < OPENING_ACTION_SECONDS


func _stage_safe_tutorial(player: GamePlayer) -> void:
	tutorial_active = true
	wave_number = 1
	_disable_portals()
	# Safe place: no waves, no ambient zombies, hero cannot die.
	_wave_pending_spawns = 0
	_wave_intermission_timer = -1.0
	for node: Node in get_tree().get_nodes_in_group("enemy"):
		node.queue_free()
	if player.inventory.add_item("smg"):
		for slot: int in player.inventory.max_slots:
			if str(player.inventory.get_slot(slot).get("id", "")) == "smg":
				player.select_inventory_slot(slot)
				break
	player.inventory.add_item("ammo_smg", 60)
	player.grant_landing_shield(9999.0)
	match_status = "Tutorial"
	var hud: Node = get_node_or_null("HUD")
	if hud != null and hud.has_method("start_tutorial"):
		hud.call_deferred("start_tutorial", false, true)


## HUD drives the task order; the game stages each task's prop.
func begin_tutorial_task(task: String) -> void:
	tutorial_task = task
	if task == "aim":
		_spawn_tutorial_enemy()


func _spawn_tutorial_enemy() -> void:
	var player: GamePlayer = _find_player(1)
	if player == null:
		return
	var at: Vector2 = _hook_ring_position(player.global_position,
			Vector2(280.0, -60.0))
	_tutorial_enemy = _make_wave_zombie("tutorial_enemy", at,
			30.0, 42.0, false, 0.0)
	entities.add_child(_tutorial_enemy, true)


func tutorial_enemy_alive() -> bool:
	return is_instance_valid(_tutorial_enemy) and not _tutorial_enemy.dead


func tutorial_enemy_screen_position() -> Vector2:
	if not tutorial_enemy_alive():
		return Vector2.ZERO
	return get_viewport().get_canvas_transform() \
			* _tutorial_enemy.global_position


## Owner 2026-12-24 playtest: losing the ring must NOT reload
## into another scene either -- the same scene becomes the safe
## tutorial. The hero gets up where he fell, the ring horde is
## cleared, lives/clock/kills reset for the run that follows, and
## the task lessons start in place. No fade, no scene change, no
## teleport. Returns false only if there is nothing to convert.
func begin_tutorial_after_ring_death() -> bool:
	if not opening_action_active or tutorial_active \
			or match_finished or not NetworkManager.is_single:
		return false
	var player: GamePlayer = _find_player(1)
	if player == null:
		return false
	opening_action_active = false
	GameState.advance_onboarding(false)
	GameState.arm_tutorial_launch()
	# Staging happens here, in this scene, so consume the one-shot
	# flag instead of leaving it armed for a later scene load.
	GameState.consume_tutorial()
	GameState.current_mode = "classic"
	GameState.current_level = 1
	_lives_by_player[1] = CLASSIC_START_LIVES
	match_elapsed = 0.0
	zombies_defeated = 0
	_kills_since_ammo_drop = 0
	# Get up exactly where he fell; the tutorial staging then
	# replaces the respawn shield with its safe-place shield.
	player.restore_respawn_state(player.global_position)
	_stage_safe_tutorial(player)
	_track_match_start()
	return true


## Owner 2026-12-24 (revised after playtest): the tutorial scene
## itself BECOMES the classic run -- no fade, no scene reload, no
## teleport to another mode. The hero keeps his place, inventory and
## the chests around him; fresh chests drop nearby and wave 1 starts
## growing in the very same scene, so learning flows natively into
## playing. Menu is earned after this run as usual.
func complete_tutorial() -> void:
	if not tutorial_active or match_finished:
		return
	tutorial_active = false
	tutorial_task = ""
	Analytics.track("match_end", {
		"won": true,
		"reason": Analytics.slugify("Tutorial complete"),
		"mode": "classic",
		"map": NetworkManager.map_name.to_lower(),
		"wave": wave_number,
		"kills": zombies_defeated,
		"duration_s": int(match_elapsed),
		"opening": false,
		"tutorial": true,
	})
	GameState.arm_classic_after_tutorial()
	# The classic run starts fresh here: clock, kills and lives
	# reset exactly like a newly loaded classic scene would, while
	# the hero, his inventory and the map around him stay put.
	match_elapsed = 0.0
	zombies_defeated = 0
	_kills_since_ammo_drop = 0
	_lives_by_player[1] = CLASSIC_START_LIVES
	var player: GamePlayer = _find_player(1)
	if player != null:
		# The safe-place invulnerability ends; a short grace shield
		# covers the first real wave arriving. Replace, not grant:
		# granting only extends, so the tutorial's 9999 s shield
		# survived graduation and no zombie could hurt the hero
		# for the whole classic run (owner playtest 2026-12-24).
		player.replace_shield(3.0)
		_spawn_tutorial_graduation_chests(player)
	# Wave 1 in this scene: quota/spawns armed exactly like a fresh
	# classic run, intermission gives a breath before zombies come.
	wave_number = 1
	_runners_this_wave = 0
	_spitters_this_wave = 0
	_exploders_this_wave = 0
	_shieldbearers_this_wave = 0
	_splitters_this_wave = 0
	_chargers_this_wave = 0
	_menders_this_wave = 0
	_burrowers_this_wave = 0
	_leapers_this_wave = 0
	_hookers_this_wave = 0
	_blinkers_this_wave = 0
	_thieves_this_wave = 0
	_planters_this_wave = 0
	_freezers_this_wave = 0
	_lobbers_this_wave = 0
	_shockers_this_wave = 0
	_vortexes_this_wave = 0
	_embers_this_wave = 0
	_wave_kill_quota = wave_kill_quota(1, 0)
	_wave_kills_baseline = zombies_defeated
	_wave_pending_spawns = wave_size(1)
	_wave_spawn_timer = 0.0
	_wave_intermission_timer = 2.5
	match_status = "Wave %d!" % wave_number
	_track_match_start()


## Fresh chests around the graduating hero (owner: "spawn new
## chests"): the tutorial map may already be looted, the classic
## run starting here must not begin empty.
func _spawn_tutorial_graduation_chests(player: GamePlayer) -> void:
	var placed: int = 0
	for i: int in 8:
		if placed >= 2:
			break
		var angle: float = TAU * float(i) / 8.0 + 0.4
		var at: Vector2 = player.global_position \
				+ Vector2.from_angle(angle) * 520.0
		if not _is_spawn_point_clear(at):
			continue
		var chest_id: String = "chest_grad_%d" % placed
		entities.add_child(_spawn_chest(
				{"id": chest_id, "position": at}), true)
		placed += 1
	_chests_total += placed


## Medkit lesson chest: guaranteed medkit inside, placed a real
## walk away so the dashed guide path has somewhere to lead.
func spawn_medkit_lesson_chest(player: GamePlayer) -> GameChest:
	for i: int in 12:
		var angle: float = TAU * float(i) / 12.0 + 0.3
		var at: Vector2 = player.global_position \
				+ Vector2.from_angle(angle) * 760.0
		if _is_spawn_point_clear(at):
			var chest := _spawn_chest(
					{"id": "chest_medkit_lesson", "position": at}) as GameChest
			chest.forced_loot_id = "medkit"
			entities.add_child(chest, true)
			_chests_total += 1
			return chest
	return null


## Live caravan node for the HUD guide arrow (null when none).
func caravan_node() -> GameZombie:
	for node: Node in entities.get_children():
		if node is GameZombie and (node as GameZombie).is_caravan \
				and not (node as GameZombie).dead:
			return node as GameZombie
	return null


## Gunfire memory for map-placed zombies: loud shots tell them
## roughly where the hero is (last-known spot, then search).
## Wave zombies need no report -- they hunt the hero directly.
## (Owner reversal 2026-12-24: no zombie calls, screams or
## radio operators relaying the position; they broke the core.)
func report_hero_position(at: Vector2, radius: float = INF) -> void:
	for node: Node in entities.get_children():
		if node is GameZombie and not (node as GameZombie).dead \
				and not (node as GameZombie).is_caravan:
			var zombie := node as GameZombie
			if zombie.global_position.distance_to(at) <= radius:
				zombie.learn_hero_position(at)


func on_hero_gunshot(at: Vector2) -> void:
	report_hero_position(at, 1100.0)

func _process(delta: float) -> void:
	_tick_eclipse(delta)
	_tick_unstable_portals(delta)
	_tick_storm(delta)
	_tick_supply_drop(delta)
	_tick_quake(delta)
	_tick_wind(delta)
	_tick_perk_deadlines(delta)
	# One FPS sample a second (first 2 s skipped: scene-load hitch is
	# load time, not match performance). Cheap enough for any phone.
	if not match_finished:
		_fps_sample_timer += delta
		if _fps_sample_timer >= 1.0:
			_fps_sample_timer = fmod(_fps_sample_timer, 1.0)
			if match_elapsed > 2.0:
				_fps_sample_sum += Engine.get_frames_per_second()
				_fps_sample_count += 1
	_tick_context_tips()
	_tick_adaptive_horde(delta)
	if not match_finished and (NetworkManager.is_single or NetworkManager.is_host):
		_tick_match_rules(delta)
	if NetworkManager.is_host:
		_adaptive_sync_timer -= delta
		if _adaptive_sync_timer <= 0.0:
			_adaptive_sync_timer = ADAPTIVE_SYNC_INTERVAL
			_update_adaptive_sync_rates()
		sync_timer += delta
		if sync_timer >= SYNC_INTERVAL:
			sync_timer = fmod(sync_timer, SYNC_INTERVAL)
			_broadcast_snapshot()


## Contextual lessons (owner design 2026-12-23): the game teaches by
## situation, gradually, in every mode -- online included, so this
## runs on clients too and never pauses. A tip fires the first time
## its situation is about to matter: a runner/spitter/boss winding
## up on the hero -> DASH; empty magazine -> RELOAD; first chest,
## outside the zone, low HP. One at a time, once ever (HUD/GameState
## enforce), never in the ring or the safe tutorial.
func _tick_context_tips() -> void:
	if match_finished or opening_action_active or tutorial_active:
		return
	var hud: Node = get_node_or_null("HUD")
	if hud == null or not hud.has_method("show_context_tip") \
			or bool(hud.call("context_tip_active")):
		return
	var local_id: int = 1 if NetworkManager.is_single \
			else NetworkManager.get_local_player_id()
	var player: GamePlayer = _find_player(local_id)
	if player == null or player.is_airborne or player.hp <= 0.0:
		return
	if unstable_portals_time_left > 0.0:
		if hud.call("show_context_tip", "unstable_portals",
				tr("Portals are unstable! They stay open — but exits throw you aside!"),
				Rect2(), ""):
			return
	if _supply_drop != null and is_instance_valid(_supply_drop):
		if hud.call("show_context_tip", "supply_drop",
				tr("Supply drop! Race to the crate before time runs out!"),
				Rect2(), ""):
			return
	if unstable_portals_time_left > 0.0:
		if hud.call("show_context_tip", "portal_guest",
				tr("Unstable portals! Jump through — then strike fast, surprise them!"),
				Rect2(), ""):
			return
	if wind_time_left > 0.0:
		if hud.call("show_context_tip", "wind",
				tr("Windstorm! Arrows show the gust — ride it!"),
				Rect2(), ""):
			return
	if quake_time_left > 0.0:
		if hud.call("show_context_tip", "quake",
				tr("The ground splits along the orange band — step off the line!"),
				Rect2(), ""):
			return
	if storm_time_left > 0.0:
		if hud.call("show_context_tip", "storm",
				tr("Lightning rings strike in a blink — step out, let the horde stay!"),
				Rect2(), ""):
			return
	if eclipse_time_left > 0.0:
		if hud.call("show_context_tip", "eclipse",
				tr("Eclipse! Koryagi are faster — but coins pay double!"),
				Rect2(), ""):
			return
	for node: Node in entities.get_children():
		if not node is GameZombie:
			continue
		var zombie := node as GameZombie
		if zombie.dead:
			continue
		var dist: float = zombie.global_position.distance_to(
				player.global_position)
		if zombie.is_boss and zombie.boss_action_code != 0 \
				and dist < 560.0:
			if hud.call("show_context_tip", "dash_boss",
					tr("The boss is winding up! DASH away!"),
					Rect2(), "dash"):
				return
		elif zombie.is_runner and zombie.special_action_code == 1 \
				and dist < 560.0:
			if hud.call("show_context_tip", "dash_runner",
					tr("Runner koryaga! It lunges — dash sideways!"),
					Rect2(), "dash"):
				return
		elif zombie.is_spitter and zombie.special_action_code == 3 \
				and dist < 620.0:
			if hud.call("show_context_tip", "dash_spitter",
					tr("Spitter koryaga! Dash away from the acid!"),
					Rect2(), "dash"):
				return
		elif zombie.is_exploder and zombie.special_action_code == 4 \
				and dist < 620.0:
			if hud.call("show_context_tip", "dash_exploder",
					tr("Exploder koryaga! Get out of the ring — or kill it fast!"),
					Rect2(), "dash"):
				return
		elif zombie.is_shieldbearer and zombie.shield_ratio > 0.0 \
				and dist < 620.0:
			if hud.call("show_context_tip", "shield_flank",
					tr("Shield koryaga! Flank it — dash behind the shield!"),
					Rect2(), "dash"):
				return
		elif zombie.is_charger and zombie.special_action_code == 5 \
				and dist < 720.0:
			if hud.call("show_context_tip", "charger_lane",
					tr("Charger koryaga! Sidestep the lane — let it trample its own pack!"),
					Rect2(), "dash"):
				return
		elif zombie.is_mender and zombie.special_action_code == 9 \
				and dist < 720.0:
			if hud.call("show_context_tip", "mender_focus",
					tr("Mender koryaga! Kill it before it heals the pack!"),
					Rect2(), ""):
				return
		elif zombie.is_burrower and (zombie.special_action_code == 10
				or zombie.special_action_code == 11) \
				and dist < 720.0:
			if hud.call("show_context_tip", "burrower_mound",
					tr("Burrower koryaga! Watch the mound — dash out of the ring!"),
					Rect2(), "dash"):
				return
		elif zombie.is_leaper and (zombie.special_action_code == 12
				or zombie.special_action_code == 13) \
				and dist < 720.0:
			if hud.call("show_context_tip", "leaper_ring",
					tr("Leaper koryaga! It jumps on the ring — dash out!"),
					Rect2(), "dash"):
				return
		elif zombie.is_hooker and dist < 760.0 and (
				zombie.special_action_code == 14
				or zombie.special_action_code == 15):
			if hud.call("show_context_tip", "hooker_chain",
					tr("Hooker koryaga! It drags you in — dash to snap the chain!"),
					Rect2(), "dash"):
				return
		elif zombie.is_blinker and dist < 760.0 and (
				zombie.special_action_code == 16
				or zombie.special_action_code == 17):
			if hud.call("show_context_tip", "blinker_ring",
					tr("Blinker koryaga! It appears behind you — dash out of the ring!"),
					Rect2(), "dash"):
				return
		elif zombie.is_thief and dist < 760.0:
			if hud.call("show_context_tip", "thief_chase",
					tr("Thief koryaga! It steals your coins — chase it down!"),
					Rect2(), ""):
				return
		elif zombie.is_planter and dist < 760.0 and (
				zombie.special_action_code == 19):
			if hud.call("show_context_tip", "planter_ring",
					tr("Planter koryaga! It mines your next step — dash out of the ring!"),
					Rect2(), "dash"):
				return
		elif zombie.is_freezer and dist < 760.0 and (
				zombie.special_action_code == 20):
			if hud.call("show_context_tip", "freezer_ring",
					tr("Freezer koryaga! Its ring freezes its own pack — step out and shatter them!"),
					Rect2(), "dash"):
				return
		elif zombie.is_lobber and dist < 800.0 and (
				zombie.special_action_code == 21):
			if hud.call("show_context_tip", "lobber_ring",
					tr("Lobber koryaga! Its acid pool melts its own pack — dash out of the ring!"),
					Rect2(), "dash"):
				return
		elif zombie.is_shocker and dist < 800.0 and (
				zombie.special_action_code == 22):
			if hud.call("show_context_tip", "shocker_ring",
					tr("Shocker koryaga! Its storm ring zaps its own pack — dash out of the ring!"),
					Rect2(), "dash"):
				return
		elif zombie.is_vortex and dist < 820.0 and (
				zombie.special_action_code == 23):
			if hud.call("show_context_tip", "vortex_ring",
					tr("Vortex koryaga! Its whirlpool drags its own pack in — dash out of the ring!"),
					Rect2(), "dash"):
				return
		elif zombie.is_ember and dist < 820.0 and (
				zombie.special_action_code == 24):
			if hud.call("show_context_tip", "ember_ring",
					tr("Ember koryaga! Its fire ring ignites its own pack — dash out of the ring!"),
					Rect2(), "dash"):
				return
		elif zombie.is_splitter and dist < 620.0:
			if hud.call("show_context_tip", "splitter_pop",
					tr("Splitter koryaga! Kill it from afar — it bursts into minis!"),
					Rect2(), ""):
				return
		elif zombie.is_caravan and dist < 760.0:
			if hud.call("show_context_tip", "caravan_chase",
					tr("Golden koryaga! Catch it while the gold ring lasts!"),
					Rect2(), ""):
				return
	if is_battle_royale_mode() and match_elapsed > 20.0 \
			and player.global_position.distance_to(zone_center) \
					> zone_radius:
		# Movement lesson: lit joystick + direction arrow toward the
		# circle, marker stays until the hero is really inside.
		var zone_text: String = tr(
				"Outside the zone! Push the joystick toward the circle!") \
				if SettingsManager.mobile_controls_enabled() \
				else tr("Outside the zone! Run to the circle!")
		if hud.call("show_move_tip", "zone_move", zone_text,
				tr("Run to the circle!"), null, zone_center,
				zone_radius):
			return
	var weapon_id: String = player.equipped_weapon_id()
	if not weapon_id.is_empty() \
			and int(player.magazine.get(weapon_id, 0)) <= 0:
		if hud.call("show_context_tip", "reload_empty",
				tr("Magazine empty! RELOAD!"), Rect2(), "reload"):
			return
	if player.hp < 35.0 and hud.has_method("show_medkit_lesson"):
		# Guided medkit lesson: lit inventory slot, or a guaranteed
		# medkit chest with a dashed path + edge arrow (owner spec).
		if hud.call("show_medkit_lesson"):
			return
	if is_battle_royale_mode():
		# Teach the earned third perk before it can fire, once ever.
		if hud.call("show_context_tip", "br_event_perk",
				tr("Bonus perk in Battle Royale: 15 kills — or survive until the zone shrinks!"),
				Rect2(), ""):
			return
	for node: Node in entities.get_children():
		if node is GameChest and not (node as GameChest).opened \
				and node.global_position.distance_to(
						player.global_position) < 260.0:
			# Movement lesson (owner spec): not just "walk to the
			# chest" -- lit joystick, ghost knob and arrow show which
			# way to push it; the marker stays until he arrives.
			var chest_text: String = tr(
					"A chest! Push the joystick toward the chest to walk up to it — loot inside!") \
					if SettingsManager.mobile_controls_enabled() \
					else tr("A chest! Walk to it with WASD — loot inside!")
			hud.call("show_move_tip", "chest_move", chest_text,
					tr("That's it — walk to the chest!"),
					node, node.global_position, 48.0)
			return


func _adaptive_map_key() -> String:
	return NetworkManager.map_name.to_lower()


func _load_adaptive_habits() -> void:
	adaptive_horde.from_dict(
			GameState.adaptive_habits_for(_adaptive_map_key()))


func _save_adaptive_habits() -> void:
	if NetworkManager.is_client:
		return
	GameState.save_adaptive_habits(_adaptive_map_key(),
			adaptive_horde.to_dict())


## Watch the local hero and feed the horde's memory: where he
## stands/runs (heat map), which bush he cuts through, which way he
## dashes, how close he fights, which gun he holds, how he moves.
func _tick_adaptive_horde(delta: float) -> void:
	if match_finished or opening_action_active or tutorial_active:
		return
	if not NetworkManager.is_single and not NetworkManager.is_host:
		return
	var player: GamePlayer = _find_player(1)
	if player == null or player.hp <= 0.0 or player.is_airborne:
		return
	adaptive_horde.observe_strafe(player.velocity, delta)
	var dashing: bool = player.is_dashing()
	if dashing and not _adaptive_was_dashing \
			and player.velocity.length() > 1.0:
		adaptive_horde.observe_dash(player.velocity.normalized())
	_adaptive_was_dashing = dashing
	if player.is_hidden and not _adaptive_was_hidden:
		var nearest_bush: Node2D = null
		var nearest_distance: float = INF
		for node: Node in get_tree().get_nodes_in_group("stealth_bush"):
			if node is Node2D:
				var dist: float = (node as Node2D).global_position \
						.distance_to(player.global_position)
				if dist < nearest_distance:
					nearest_distance = dist
					nearest_bush = node as Node2D
		if nearest_bush != null:
			adaptive_horde.observe_bush(nearest_bush.global_position)
	_adaptive_was_hidden = player.is_hidden
	_adaptive_observe_timer -= delta
	if _adaptive_observe_timer <= 0.0:
		_adaptive_observe_timer = ADAPTIVE_OBSERVE_INTERVAL
		adaptive_horde.observe_position(player.global_position)
		adaptive_horde.observe_velocity(player.velocity)
		adaptive_horde.observe_weapon(player.equipped_weapon_id())
		var nearest_enemy: float = INF
		for node: Node in entities.get_children():
			if node is GameZombie and not (node as GameZombie).dead \
					and not (node as GameZombie).is_caravan:
				nearest_enemy = minf(nearest_enemy,
						node.global_position.distance_to(
								player.global_position))
		adaptive_horde.observe_combat_distance(nearest_enemy)
	_adaptive_save_timer -= delta
	if _adaptive_save_timer <= 0.0:
		_adaptive_save_timer = 20.0
		_save_adaptive_habits()


## Decide whether this spawn is one of the adaptive minority, and
## arm it with what the horde has learned. Returns the zombie.
func _arm_adaptive_zombie(zombie: GameZombie) -> GameZombie:
	_adaptive_credit += AdaptiveHorde.adaptive_share(wave_number)
	if _adaptive_credit < 1.0 or not adaptive_horde.has_habits():
		return zombie
	_adaptive_credit -= 1.0
	var player: GamePlayer = _find_player(1)
	var hero_position: Vector2 = player.global_position \
			if player != null else zombie.global_position
	zombie.is_adaptive = true
	zombie.adaptive_lead = adaptive_horde.dash_lead()
	zombie.adaptive_habitual_velocity = \
			adaptive_horde.habitual_velocity()
	zombie.adaptive_keep_distance = adaptive_horde.fights_close()
	zombie.adaptive_strafe = adaptive_horde.strafe_pattern()
	var bush: Dictionary = adaptive_horde.favorite_bush()
	var ambushers: int = 0
	for node: Node in get_tree().get_nodes_in_group("enemy"):
		if node is GameZombie and (node as GameZombie).ambush_state > 0 \
				and not (node as GameZombie).dead:
			ambushers += 1
	if wave_number >= 4 and not bush.is_empty() \
			and ambushers < ADAPTIVE_MAX_BUSH_AMBUSHERS \
			and not zombie.is_spitter and not zombie.is_boss:
		# Owner example: the bush he always runs through -- this one
		# walks there and waits inside it, hidden, until he comes.
		zombie.adaptive_goal = bush["point"]
		zombie.has_adaptive_goal = true
		zombie.ambush_state = 1
	elif adaptive_horde.has_favorite_zone():
		zombie.adaptive_goal = adaptive_horde.ambush_point(hero_position)
		zombie.has_adaptive_goal = true
	if not GameState.context_tip_done("adaptive_horde"):
		GameState.mark_context_tip_done("adaptive_horde")
		match_status = "The koryagi remembered your favorite places!"
	return zombie


## Adaptive spawns come from the anchor nearest the favorite ground
## (still a fair distance from the hero), so the ambush is already
## forming where he likes to be. Falls back to the normal anchor.
func _adaptive_spawn_position() -> Vector2:
	var zone: Dictionary = adaptive_horde.favorite_zone()
	var bush: Dictionary = adaptive_horde.favorite_bush()
	var focus: Vector2 = bush["point"] if not bush.is_empty() \
			else (zone["point"] if not zone.is_empty() else Vector2.ZERO)
	if focus == Vector2.ZERO:
		return _wave_spawn_position()
	var player: GamePlayer = _find_player(1)
	var hero_position: Vector2 = player.global_position \
			if player != null else focus
	var anchors: Array[Vector2] = _wave_anchors.duplicate()
	anchors.sort_custom(func(a: Vector2, b: Vector2) -> bool:
		return a.distance_squared_to(focus) < b.distance_squared_to(focus))
	for anchor: Vector2 in anchors:
		if anchor.distance_to(hero_position) < 650.0:
			continue
		for radius: float in [0.0, 48.0, 96.0]:
			for step: int in 8:
				var candidate: Vector2 = anchor + Vector2.RIGHT.rotated(
						TAU * float(step) / 8.0) * radius
				if _is_spawn_point_clear(candidate):
					return candidate
	return _wave_spawn_position()


func _tick_match_rules(delta: float) -> void:
	if _drop_hold_active(delta):
		_state_sync_timer += delta
		if _state_sync_timer >= 0.2:
			_state_sync_timer = 0.0
			if NetworkManager.is_host:
				receive_match_state.rpc(match_time_left if is_battle_royale_mode() else match_elapsed, zone_radius, match_status, match_finished, match_winner_id, wave_number, zombies_defeated, _lives_by_player, eclipse_time_left, unstable_portals_time_left, storm_time_left, quake_time_left, wind_time_left)
		return
	match_elapsed += delta
	_tick_waves(delta)
	if is_battle_royale_mode():
		match_time_left = maxf(0.0, match_time_left - delta)
	if is_battle_royale_mode():
		var shrink_duration: float = 185.0
		var shrink_ratio: float = clampf((match_elapsed - 20.0) / shrink_duration, 0.0, 1.0)
		_zone_shrink_ratio = shrink_ratio
		zone_radius = lerpf(zone_start_radius, zone_target_radius, shrink_ratio)
		_zone_damage_timer += delta
		if _zone_damage_timer >= ZONE_DAMAGE_TICK_SECONDS:
			_zone_damage_timer = fmod(_zone_damage_timer, ZONE_DAMAGE_TICK_SECONDS)
			var tick_damage: float = zone_damage_per_second(shrink_ratio) \
				* ZONE_DAMAGE_TICK_SECONDS
			for player_node: Node in get_tree().get_nodes_in_group("player"):
				if player_node is GamePlayer and (player_node as GamePlayer).visible:
					var player := player_node as GamePlayer
					if not player.is_airborne \
							and player.global_position.distance_to(zone_center) > zone_radius:
						player.take_damage(tick_damage, zone_center, 0.0)
			# Fair zone (owner playtest 2026-12-24): zombies outside
			# the circle burn on the same tick and ramp as heroes --
			# boss and elites included. A zone kill pays no coins.
			for zombie_node: Node in get_tree().get_nodes_in_group("enemy"):
				if zombie_node is GameZombie:
					var zombie := zombie_node as GameZombie
					if not zombie.dead and zombie.hp > 0.0 \
							and zombie.global_position.distance_to(zone_center) > zone_radius:
						zombie.take_zone_damage(tick_damage, zone_center)
		if has_node("MatchOverlay"):
			$MatchOverlay.configure(zone_center, zone_radius, true)
		_tick_br_event_perks()
	# One pass over the heroes and one over the zombies per frame:
	# this used to rescan entities/group ~8 times for numbers that
	# change once in seconds (optimization sprint 2026-12-23).
	var enemies_left: int = _update_zombie_defeat_counter()
	var local_id: int = 1 if NetworkManager.is_single else NetworkManager.get_local_player_id()
	var local_player: GamePlayer = _find_player(local_id)
	var players: Array = _all_players()
	var alive: Array = []
	var lives_total: int = 0
	for player: GamePlayer in players:
		if _is_player_alive(player):
			alive.append(player)
		lives_total += lives_left(int(player.peer_id))
	if players.is_empty():
		lives_total = 1
	if players.size() > 1:
		_match_had_multiple_players = true
	var verdict: Dictionary = evaluate_match_end(
		is_battle_royale_mode(), alive.size(),
		maxi(players.size(), 2 if _match_had_multiple_players else 1),
		local_player != null and _is_player_alive(local_player),
		enemies_left, _br_waves_finished(), match_time_left,
		zombies_defeated, lives_total)
	if bool(verdict.get("finished", false)):
		var winner_id: int = -1
		if bool(verdict.get("draw", false)):
			winner_id = 0
		elif is_battle_royale_mode() and alive.size() == 1:
			winner_id = int((alive[0] as GamePlayer).peer_id)
		elif bool(verdict.get("won", false)):
			winner_id = local_id
		_finish_match(bool(verdict.get("won", false)), str(verdict.get("reason", "")), winner_id)
	_state_sync_timer += delta
	if _state_sync_timer >= 0.2:
		_state_sync_timer = 0.0
		if NetworkManager.is_host:
			receive_match_state.rpc(match_time_left if is_battle_royale_mode() else match_elapsed, zone_radius, match_status, match_finished, match_winner_id, wave_number, zombies_defeated, _lives_by_player, eclipse_time_left, unstable_portals_time_left, storm_time_left, quake_time_left, wind_time_left)


func _remaining_enemies() -> int:
	var remaining: int = 0
	for node: Node in get_tree().get_nodes_in_group("enemy"):
		# The loot caravan is an event, not wave quota: it must never
		# hold a cleared wave open while it flees.
		if node is GameZombie and not (node as GameZombie).dead \
				and not (node as GameZombie).is_caravan:
			remaining += 1
	return remaining

func _all_players() -> Array:
	# Scoped to this match's entities (like _find_player): the global
	# "player" group can hold heroes from a scene that has not freed
	# yet, and they must not vote on this match's rules or lives.
	var players: Array = []
	for node: Node in entities.get_children():
		if node is GamePlayer:
			players.append(node)
	return players


func _is_player_alive(player: GamePlayer) -> bool:
	return player != null and not player._dead and player.hp > 0.0


func _alive_players() -> Array:
	var alive: Array = []
	for player: GamePlayer in _all_players():
		if _is_player_alive(player):
			alive.append(player)
	return alive


func _br_waves_finished() -> bool:
	return _br_waves_done


## Returns how many zombies are still alive, so the match-rules tick
## does not need a second group scan for the same number.
func _update_zombie_defeat_counter() -> int:
	# Count each zombie once when it leaves the alive set (death frees it).
	var alive_ids: Dictionary = {}
	for node: Node in get_tree().get_nodes_in_group("enemy"):
		if node is GameZombie and not (node as GameZombie).dead \
				and not (node as GameZombie).is_caravan:
			alive_ids[node.get_instance_id()] = true
	for known_id: Variant in _known_alive_zombie_ids:
		if not alive_ids.has(known_id):
			zombies_defeated += 1
	_known_alive_zombie_ids = alive_ids
	return alive_ids.size()


## Pure match-end rules, unit-tested in tests/match_rules_test.gd.
## Returns {finished, won (local perspective), draw, reason}.
static func evaluate_match_end(is_br: bool, alive_players: int, total_players: int,
		local_alive: bool, zombies_left: int, waves_finished: bool,
		time_left: float, defeated: int, lives_left_total: int = 1) -> Dictionary:
	if is_br:
		if total_players > 1 and alive_players <= 1:
			if alive_players == 0:
				return {"finished": true, "won": false, "draw": true, "reason": "No survivors"}
			return {"finished": true, "won": local_alive, "draw": false, "reason": "Last survivor"}
		# Solo: waves clear by kill quota, so ambient stragglers far
		# outside the final zone must not block the win (Desert anchors
		# sit up to ~2000 px out; hunting them under zone damage turned
		# a cleared final wave into a timer draw).
		if total_players <= 1 and waves_finished and local_alive:
			return {"finished": true, "won": true, "draw": false, "reason": "Defeat all opponents"}
		if time_left <= 0.0:
			# Surviving to the timer with rivals/zombies left is not a win.
			return {"finished": true, "won": false, "draw": true, "reason": "Time up — no sole survivor"}
		return {"finished": false}
	# Classic endless: kills and the clock never end the run -- only
	# running out of lives does, once nobody is left standing either.
	if total_players >= 1 and lives_left_total <= 0 and alive_players <= 0:
		return {"finished": true, "won": false, "draw": false, "reason": "Out of lives"}
	return {"finished": false}


## Coin reward for one zombie: grows with the wave so late waves pay
## better. roll is 0..2. Pure, unit-tested in tests/coin_economy_test.gd.
static func zombie_coin_reward(wave: int, roll: int) -> int:
	return 3 + maxi(wave, 1) + clampi(roll, 0, 2)


## Split a reward into coin pickups that magnet-fly to the player:
## three chunky coins read better than one stack or a dozen specks.
static func split_coin_reward(total: int) -> Array[int]:
	var parts: Array[int] = []
	if total <= 0:
		return parts
	var count: int = mini(3, total)
	var base: int = total / count
	var extra: int = total % count
	for i: int in count:
		parts.append(base + (1 if i < extra else 0))
	return parts


## Which resource a zombie drops, if any. roll is 0..99.
## kills_since_ammo counts kills since the last ammo drop, not
## including this one: at 6 the next (7th) kill is guaranteed ammo,
## so bad RNG can never starve the hero. A medkit drop does not
## reset the ammo pity. Pure, unit-tested.
static func resource_drop_kind(kills_since_ammo: int, roll: int) -> String:
	if kills_since_ammo >= RESOURCE_AMMO_PITY_KILLS - 1:
		return "ammo"
	var clamped_roll: int = clampi(roll, 0, 99)
	if clamped_roll < RESOURCE_AMMO_CHANCE_PERCENT:
		return "ammo"
	if clamped_roll < RESOURCE_AMMO_CHANCE_PERCENT \
			+ RESOURCE_MEDKIT_CHANCE_PERCENT:
		return "medkit"
	return ""


## Default ground lifetime for an item whose caller passed none
## (chest loot, dropped inventory, death drops). Weapons/armor are
## the valuable finds and live twice as long. Pure, unit-tested.
static func ground_loot_lifetime(item_id: String, item_type: String) -> float:
	if item_id == "coin":
		return COIN_DROP_LIFETIME
	if item_type in ["weapon", "armor"] \
			or item_id in ["pistol", "smg", "shotgun", "rifle"]:
		return VALUABLE_LOOT_LIFETIME
	return GROUND_LOOT_LIFETIME


## Field-pack size for a weapon (ItemDB "field_pack"). Pure.
static func field_ammo_pack(weapon_id: String) -> int:
	return GamePlayer.field_ammo_pack(weapon_id)


## Host/single: drop the zombie's coins around its body. Zero throw
## velocity keeps them on the MultiplayerSpawner path, so clients see
## the same coins and the magnet position replicates on change.
func drop_zombie_coins(at: Vector2, bonus: int = 0) -> void:
	drop_zombie_rewards(at, bonus, false)


## Host/single zombie death rewards: coins plus a renewable resource
## (ammo field pack / medkit). Ammo is typed for the nearest living
## player's scarcest owned weapon, so the drop is always usable.
## The boss pays out three packs and a medkit on top of its coins.
func drop_zombie_rewards(at: Vector2, bonus: int = 0,
		is_boss: bool = false) -> void:
	if NetworkManager.is_client:
		return
	var total: int = eclipse_coin_total(
			zombie_coin_reward(wave_number, randi_range(0, 2)) + maxi(bonus, 0),
			eclipse_time_left > 0.0)
	var parts: Array[int] = split_coin_reward(total)
	for i: int in parts.size():
		var angle: float = TAU * float(i) / float(maxi(parts.size(), 1)) \
				+ randf_range(-0.4, 0.4)
		spawn_pickup("coin", parts[i],
				at + Vector2.RIGHT.rotated(angle) * 30.0,
				Vector2.ZERO, "", COIN_DROP_LIFETIME)
	if is_boss:
		_kills_since_ammo_drop = 0
		for i: int in 3:
			_drop_ammo_pack(at + Vector2.RIGHT.rotated(
					TAU * float(i) / 3.0 + 0.5) * 64.0,
					SUPPLY_DROP_LIFETIME)
		spawn_pickup("medkit", 1, at + Vector2(0.0, -72.0),
				Vector2.ZERO, "", SUPPLY_DROP_LIFETIME)
		return
	var kind: String = resource_drop_kind(_kills_since_ammo_drop,
			randi_range(0, 99))
	if kind == "ammo":
		_kills_since_ammo_drop = 0
		_drop_ammo_pack(at + Vector2(randf_range(-36.0, 36.0),
				randf_range(-36.0, 36.0)), RESOURCE_DROP_LIFETIME)
	else:
		_kills_since_ammo_drop += 1
		if kind == "medkit":
			spawn_pickup("medkit", 1,
					at + Vector2(randf_range(-36.0, 36.0),
							randf_range(-36.0, 36.0)),
					Vector2.ZERO, "", RESOURCE_DROP_LIFETIME)


## Nearest living player to a point (supply drops are typed for them).
func _nearest_living_player(at: Vector2) -> GamePlayer:
	var nearest: GamePlayer = null
	var nearest_distance: float = INF
	for player: GamePlayer in _all_players():
		if not _is_player_alive(player) or player.is_airborne:
			continue
		var distance: float = at.distance_squared_to(player.global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = player
	return nearest


## One ammo field pack for the scarcest weapon of the player nearest
## to `at` (or of `for_player` when given). Returns the weapon id, or
## "" when nobody owns a gun to feed.
func _drop_ammo_pack(at: Vector2, lifetime: float,
		for_player: GamePlayer = null) -> String:
	var player: GamePlayer = for_player \
			if for_player != null else _nearest_living_player(at)
	if player == null:
		return ""
	var weapon_id: String = player.scarcest_weapon_id()
	if weapon_id.is_empty():
		return ""
	spawn_pickup("ammo_%s" % weapon_id, field_ammo_pack(weapon_id), at,
			Vector2.ZERO, "", lifetime)
	return weapon_id


## --- Field shop -----------------------------------------------------
## Match coins buy survival supplies mid-run. The host/single peer is
## authoritative: it re-checks the offer, weapon ownership, caps and
## coin balance, grants the item, and only then charges. A failed
## purchase never charges. Pure price/amount helpers are unit-tested.

static func supply_offer_price(offer_id: String) -> int:
	match offer_id:
		"ammo":
			return SUPPLY_AMMO_PRICE
		"medkit":
			return SUPPLY_MEDKIT_PRICE
		"tar_bomb":
			return SUPPLY_BOMB_PRICE
		"echo_beacon":
			return SUPPLY_BEACON_PRICE
	return -1


static func supply_offer_item(offer_id: String, weapon_id: String) -> String:
	if offer_id == "ammo":
		return "ammo_%s" % weapon_id if weapon_id in GamePlayer.WEAPON_IDS else ""
	if offer_id == "echo_beacon":
		return "pulse_beacon" # ItemDB id; the shop calls it by its name
	return offer_id if offer_id in SUPPLY_OFFER_IDS else ""


static func supply_offer_amount(offer_id: String, weapon_id: String) -> int:
	if offer_id == "ammo":
		if weapon_id in GamePlayer.WEAPON_IDS:
			return field_ammo_pack(weapon_id) * SUPPLY_AMMO_PACKS_PER_BUY
		return 0
	return 1 if offer_id in SUPPLY_OFFER_IDS else 0


## HUD-ready shop state for one player: every offer with its item,
## amount, price, owned count and whether it can be bought right now
## (reason: "", "coins", "full", "no_weapon", "unavailable").
func get_supply_shop_state(player: GamePlayer) -> Array:
	var offers: Array = []
	if player == null:
		return offers
	var weapon_id: String = player.equipped_weapon_id()
	if weapon_id.is_empty():
		weapon_id = player.scarcest_weapon_id()
	for offer_id: String in SUPPLY_OFFER_IDS:
		var item_id: String = supply_offer_item(offer_id, weapon_id)
		var price: int = _supply_price_for(player, offer_id)
		var owned: int = 0
		var reason: String = ""
		if match_finished or not _is_player_alive(player) \
				or player.is_airborne:
			reason = "unavailable"
		elif offer_id == "ammo":
			if weapon_id.is_empty() \
					or not weapon_id in player.owned_weapon_ids():
				reason = "no_weapon"
			else:
				owned = player.total_ammo_for(weapon_id)
				if player.reserve_ammo_for(weapon_id) \
						>= field_ammo_pack(weapon_id) \
								* SUPPLY_RESERVE_PACK_CAP:
					reason = "full"
		else:
			owned = player.item_count(item_id)
			var max_stack: int = maxi(1, int(ItemDB.get_item(item_id) \
					.get("max_stack", 1)))
			if owned >= max_stack:
				reason = "full"
		if reason.is_empty() and player.coins < price:
			reason = "coins"
		offers.append({
			"id": offer_id,
			"item_id": item_id,
			"weapon_id": weapon_id if offer_id == "ammo" else "",
			"amount": supply_offer_amount(offer_id, weapon_id),
			"price": price,
			"owned": owned,
			"can_buy": reason.is_empty(),
			"reason": reason,
		})
	return offers


## Host/single purchase. weapon_id only matters for the ammo offer
## (the gun the buyer wants fed; must be owned). Ammo auto-reloads
## the bought weapon so a dry gun is firing again immediately.
func buy_supply_authoritative(player_id: int, offer_id: String,
		weapon_id: String = "") -> bool:
	if NetworkManager.is_client:
		return false
	var player: GamePlayer = _find_player(player_id)
	var success: bool = false
	var fed_weapon: String = ""
	if player != null and not match_finished \
			and _is_player_alive(player) and not player.is_airborne \
			and offer_id in SUPPLY_OFFER_IDS:
		if offer_id == "ammo":
			fed_weapon = weapon_id
			if fed_weapon.is_empty():
				fed_weapon = player.equipped_weapon_id()
			if fed_weapon.is_empty():
				fed_weapon = player.scarcest_weapon_id()
		var item_id: String = supply_offer_item(offer_id, fed_weapon)
		var amount: int = supply_offer_amount(offer_id, fed_weapon)
		var price: int = _supply_price_for(player, offer_id)
		var capped: bool = false
		if offer_id == "ammo":
			capped = fed_weapon.is_empty() \
					or not fed_weapon in player.owned_weapon_ids() \
					or player.reserve_ammo_for(fed_weapon) \
							>= field_ammo_pack(fed_weapon) \
									* SUPPLY_RESERVE_PACK_CAP
		elif not item_id.is_empty():
			capped = player.item_count(item_id) >= maxi(1,
					int(ItemDB.get_item(item_id).get("max_stack", 1)))
		if not item_id.is_empty() and amount > 0 and price >= 0 \
				and not capped and player.coins >= price \
				and player.inventory.add_item(item_id, amount):
			player.coins -= price
			_perk_bargain_first_buy[player_id] = false
			if offer_id == "ammo":
				player._reload_weapon(fed_weapon)
			success = true
	if NetworkManager.is_host and player != null and player_id != 1:
		confirm_supply_purchase.rpc_id(player_id, success, offer_id,
				player.inventory.make_snapshot(), player.coins,
				fed_weapon,
				int(player.magazine.get(fed_weapon, 0))
						if not fed_weapon.is_empty() else 0)
	return success


@rpc("authority", "call_remote", "reliable")
func confirm_supply_purchase(success: bool, offer_id: String,
		snapshot: Array, coin_total: int, weapon_id: String,
		loaded: int) -> void:
	var player: GamePlayer = _find_player(
			NetworkManager.get_local_player_id())
	if player != null:
		player.inventory.apply_snapshot(snapshot,
				player.current_weapon_slot)
		player.coins = coin_total
		if not weapon_id.is_empty():
			player.magazine[weapon_id] = loaded
	supply_purchase_confirmed.emit(success, offer_id)


## Bank the local player's match coins into the persistent balance once,
## whichever peer this is: host/single via _finish_match, clients via
## receive_match_state. Before this, match coins simply vanished.
func _bank_match_coins() -> void:
	if _coins_banked:
		return
	var local_id: int = 1 if NetworkManager.is_single else NetworkManager.get_local_player_id()
	var local_player: GamePlayer = _find_player(local_id)
	if local_player == null:
		return
	_coins_banked = true
	if local_player.coins > 0:
		GameState.add_coins(local_player.coins)


static func wave_size(wave: int) -> int:
	return mini(4 + wave * 2, 24)


static func wave_zombie_hp(wave: int) -> float:
	return 30.0 + float(maxi(wave - 1, 0)) * 8.0


static func wave_zombie_speed(wave: int) -> float:
	# Threat tuning 2026-12-23: 80 + 4/wave, cap 120 (hero runs 200).
	# At the old 55 the wave needed 12-24 s just to arrive and kiting
	# was free; the windup telegraph keeps the faster zombie fair.
	return 80.0 + minf(float(maxi(wave - 1, 0)) * 4.0, 40.0)


## Endless escalation: zombie HP grows without a cap (wave_zombie_hp)
## and bite damage ramps 10 -> 26, so even a perfect kiter is
## eventually overwhelmed. Pure, unit-tested.
static func wave_zombie_damage(wave: int) -> float:
	return 10.0 + minf(float(maxi(wave - 1, 0)), 16.0)


## Runner variant: from wave 2 every 6th wave zombie is a fast orange
## runner that breaks comfortable kiting. In Battle Royale the zone
## already squeezes escape routes, so runners stay at one per wave
## until the final wave. Pure, unit-tested.
static func wave_zombie_is_runner(wave: int, spawn_index: int,
		runners_this_wave: int, battle_royale: bool) -> bool:
	if wave < 2 or spawn_index % 6 != 0:
		return false
	if battle_royale and wave < 3 and runners_this_wave >= 1:
		return false
	return true


static func runner_speed(base_speed: float) -> float:
	return minf(base_speed * 1.45, 160.0)


static func runner_hp(base_hp: float) -> float:
	return base_hp * 0.65


## Spitter variant: the ranged zombie whose acid globs the hero must
## dash away from (owner playtest: dash had nothing to dodge). From
## wave 3 every 5th spawn slot, capped per wave so acid pressure
## grows slowly; Battle Royale only fields one, in the final wave,
## because the zone already denies ground. Pure, unit-tested.
static func wave_zombie_is_spitter(wave: int, spawn_index: int,
		spitters_this_wave: int, battle_royale: bool) -> bool:
	if wave < 3 or spawn_index % 5 != 0:
		return false
	var cap: int = 1 if battle_royale else mini(1 + wave / 4, 4)
	return spitters_this_wave < cap


static func spitter_hp(base_hp: float) -> float:
	return base_hp * 0.75


static func spitter_speed(base_speed: float) -> float:
	return base_speed * 0.9


## Elite exploder (roadmap layer 2, first elite): from classic wave 6
## every 8th spawn slot (offset so it never collides with runner %6 /
## spitter %5 slots), capped per wave; Battle Royale fields one in the
## final wave only. Pure, unit-tested.
static func wave_zombie_is_exploder(wave: int, spawn_index: int,
		exploders_this_wave: int, battle_royale: bool) -> bool:
	if spawn_index % 8 != 4:
		return false
	if battle_royale:
		return wave == BR_FINAL_WAVE and exploders_this_wave < 1
	if wave < 6:
		return false
	return exploders_this_wave < mini(1 + wave / 6, 3)


static func exploder_hp(base_hp: float) -> float:
	return base_hp * 1.15


static func exploder_speed(base_speed: float) -> float:
	return base_speed * 0.92


## Elite shieldbearer (roadmap layer 2): from classic wave 7
## every 7th spawn slot (offset clear of runner/spitter/exploder
## slots), capped per wave; Battle Royale fields one in wave 1.
## Pure, unit-tested.
static func wave_zombie_is_shieldbearer(wave: int, spawn_index: int,
		shieldbearers_this_wave: int, battle_royale: bool) -> bool:
	if spawn_index % 7 != 3:
		return false
	if battle_royale:
		return wave == 1 and shieldbearers_this_wave < 1
	if wave < 7:
		return false
	return shieldbearers_this_wave < mini(1 + wave / 12, 2)


static func shieldbearer_hp(base_hp: float) -> float:
	return base_hp * 1.25


static func shieldbearer_speed(base_speed: float) -> float:
	return base_speed * 0.88


## Elite splitter (roadmap layer 2): from classic wave 8 every 9th
## spawn slot (offset clear of runner/spitter/exploder/shield
## slots), capped per wave; Battle Royale fields one in wave 2 so
## the pop is learned before the final wave squeezes the zone.
## Pure, unit-tested.
static func wave_zombie_is_splitter(wave: int, spawn_index: int,
		splitters_this_wave: int, battle_royale: bool) -> bool:
	if spawn_index % 9 != 7:
		return false
	if battle_royale:
		return wave == 2 and splitters_this_wave < 1
	if wave < 8:
		return false
	return splitters_this_wave < mini(1 + wave / 14, 2)


static func splitter_hp(base_hp: float) -> float:
	return base_hp * 1.35


static func splitter_speed(base_speed: float) -> float:
	return base_speed * 0.85


## Elite charger (roadmap layer 2): from classic wave 9 every 11th
## spawn slot (offset clear of the other elite slots), capped per
## wave; Battle Royale fields one in wave 2. Pure, unit-tested.
static func wave_zombie_is_charger(wave: int, spawn_index: int,
		chargers_this_wave: int, battle_royale: bool) -> bool:
	if spawn_index % 11 != 5:
		return false
	if battle_royale:
		return wave == 2 and chargers_this_wave < 1
	if wave < 9:
		return false
	return chargers_this_wave < mini(1 + wave / 16, 2)


static func charger_hp(base_hp: float) -> float:
	return base_hp * 1.45


static func charger_speed(base_speed: float) -> float:
	return base_speed * 0.82


## Sixth secret, Matador: one charge tramples this many of its own
## pack dead. Pure, unit-tested.
const CHARGER_SECRET_TRAMPLE_KILLS: int = 5


static func charger_secret_reached(trample_kills: int) -> bool:
	return trample_kills >= CHARGER_SECRET_TRAMPLE_KILLS


## Elite mender (roadmap layer 2): from classic wave 10 every 13th
## spawn slot (offset clear of the other elite slots), capped per
## wave; Battle Royale fields one in wave 2. Pure, unit-tested.
static func wave_zombie_is_mender(wave: int, spawn_index: int,
		menders_this_wave: int, battle_royale: bool) -> bool:
	if spawn_index % 13 != 6:
		return false
	if battle_royale:
		return wave == 2 and menders_this_wave < 1
	if wave < 10:
		return false
	return menders_this_wave < mini(1 + wave / 18, 2)


static func mender_hp(base_hp: float) -> float:
	return base_hp * 1.20


static func mender_speed(base_speed: float) -> float:
	return base_speed * 0.90


## Elite burrower (roadmap layer 2): from classic wave 11 every
## 17th spawn slot (offset clear of the other elite slots),
## capped per wave; Battle Royale fields one in wave 2. Pure,
## unit-tested.
static func wave_zombie_is_burrower(wave: int, spawn_index: int,
		burrowers_this_wave: int, battle_royale: bool) -> bool:
	if spawn_index % 17 != 8:
		return false
	if battle_royale:
		return wave == 2 and burrowers_this_wave < 1
	if wave < 11:
		return false
	return burrowers_this_wave < mini(1 + wave / 20, 2)


static func burrower_hp(base_hp: float) -> float:
	return base_hp * 1.10


static func burrower_speed(base_speed: float) -> float:
	return base_speed * 0.95


## Elite leaper (roadmap layer 2): from classic wave 12 every
## 19th spawn slot (offset clear of the other elite slots),
## capped per wave; Battle Royale fields one in wave 2. Pure,
## unit-tested.
static func wave_zombie_is_leaper(wave: int, spawn_index: int,
		leapers_this_wave: int, battle_royale: bool) -> bool:
	if spawn_index % 19 != 9:
		return false
	if battle_royale:
		return wave == 2 and leapers_this_wave < 1
	if wave < 12:
		return false
	return leapers_this_wave < mini(1 + wave / 22, 2)


static func leaper_hp(base_hp: float) -> float:
	return base_hp * 1.15


static func leaper_speed(base_speed: float) -> float:
	return base_speed * 0.92


## Elite hooker (roadmap layer 2): from classic wave 13 every
## 23rd spawn slot (offset clear of the other elite slots),
## capped per wave; Battle Royale fields one in wave 2. Pure,
## unit-tested.
static func wave_zombie_is_hooker(wave: int, spawn_index: int,
		hookers_this_wave: int, battle_royale: bool) -> bool:
	if spawn_index % 23 != 11:
		return false
	if battle_royale:
		return wave == 2 and hookers_this_wave < 1
	if wave < 13:
		return false
	return hookers_this_wave < mini(1 + wave / 24, 2)


static func hooker_hp(base_hp: float) -> float:
	return base_hp * 1.20


static func hooker_speed(base_speed: float) -> float:
	return base_speed * 0.90


## Elite blinker (roadmap layer 2): from classic wave 14 every
## 29th spawn slot (offset clear of the other elite slots),
## capped per wave; Battle Royale fields one in wave 2. Pure,
## unit-tested.
static func wave_zombie_is_blinker(wave: int, spawn_index: int,
		blinkers_this_wave: int, battle_royale: bool) -> bool:
	if spawn_index % 29 != 13:
		return false
	if battle_royale:
		return wave == 2 and blinkers_this_wave < 1
	if wave < 14:
		return false
	return blinkers_this_wave < mini(1 + wave / 26, 2)


static func blinker_hp(base_hp: float) -> float:
	return base_hp * 1.15


static func blinker_speed(base_speed: float) -> float:
	return base_speed * 0.95


## Elite thief (roadmap layer 2): from classic wave 15 every
## 31st spawn slot (offset clear of the other elite slots),
## capped per wave; Battle Royale fields one in wave 2. Pure,
## unit-tested.
static func wave_zombie_is_thief(wave: int, spawn_index: int,
		thieves_this_wave: int, battle_royale: bool) -> bool:
	if spawn_index % 31 != 17:
		return false
	if battle_royale:
		return wave == 2 and thieves_this_wave < 1
	if wave < 15:
		return false
	return thieves_this_wave < mini(1 + wave / 28, 2)


static func thief_hp(base_hp: float) -> float:
	return base_hp * 1.10


static func thief_speed(base_speed: float) -> float:
	return base_speed * 1.05


## Elite planter (roadmap layer 2): from classic wave 16 every
## 37th spawn slot (offset clear of the other elite slots),
## capped per wave; Battle Royale fields one in wave 2. Pure,
## unit-tested.
static func wave_zombie_is_planter(wave: int, spawn_index: int,
		planters_this_wave: int, battle_royale: bool) -> bool:
	if spawn_index % 37 != 19:
		return false
	if battle_royale:
		return wave == 2 and planters_this_wave < 1
	if wave < 16:
		return false
	return planters_this_wave < mini(1 + wave / 30, 2)


static func planter_hp(base_hp: float) -> float:
	return base_hp * 1.20


static func planter_speed(base_speed: float) -> float:
	return base_speed * 0.92


## Elite freezer (roadmap layer 2): from classic wave 17 every
## 41st spawn slot (offset clear of the other elite slots),
## capped per wave; Battle Royale fields one in wave 2. Pure,
## unit-tested.
static func wave_zombie_is_freezer(wave: int, spawn_index: int,
		freezers_this_wave: int, battle_royale: bool) -> bool:
	if spawn_index % 41 != 23:
		return false
	if battle_royale:
		return wave == 2 and freezers_this_wave < 1
	if wave < 17:
		return false
	return freezers_this_wave < mini(1 + wave / 32, 2)


static func freezer_hp(base_hp: float) -> float:
	return base_hp * 1.15


static func freezer_speed(base_speed: float) -> float:
	return base_speed * 0.90


## Elite lobber (roadmap layer 2): from classic wave 18 every
## 43rd spawn slot (offset clear of the other elite slots),
## capped per wave; Battle Royale fields one in wave 2. Pure,
## unit-tested.
static func wave_zombie_is_lobber(wave: int, spawn_index: int,
		lobbers_this_wave: int, battle_royale: bool) -> bool:
	if spawn_index % 43 != 25:
		return false
	if battle_royale:
		return wave == 2 and lobbers_this_wave < 1
	if wave < 18:
		return false
	return lobbers_this_wave < mini(1 + wave / 34, 2)


static func lobber_hp(base_hp: float) -> float:
	return base_hp * 1.20


static func lobber_speed(base_speed: float) -> float:
	return base_speed * 0.88


## Elite shocker (roadmap layer 2): from classic wave 19 every
## 47th spawn slot (offset clear of the other elite slots),
## capped per wave; Battle Royale fields one in wave 2. Pure,
## unit-tested.
static func wave_zombie_is_shocker(wave: int, spawn_index: int,
		shockers_this_wave: int, battle_royale: bool) -> bool:
	if spawn_index % 47 != 31:
		return false
	if battle_royale:
		return wave == 2 and shockers_this_wave < 1
	if wave < 19:
		return false
	return shockers_this_wave < mini(1 + wave / 38, 2)


static func shocker_hp(base_hp: float) -> float:
	return base_hp * 1.15


static func shocker_speed(base_speed: float) -> float:
	return base_speed * 0.90


## Elite vortex (roadmap layer 2): from classic wave 20 every
## 53rd spawn slot (offset clear of the other elite slots),
## capped per wave; Battle Royale fields one in wave 2. Pure,
## unit-tested.
static func wave_zombie_is_vortex(wave: int, spawn_index: int,
		vortexes_this_wave: int, battle_royale: bool) -> bool:
	if spawn_index % 53 != 37:
		return false
	if battle_royale:
		return wave == 2 and vortexes_this_wave < 1
	if wave < 20:
		return false
	return vortexes_this_wave < mini(1 + wave / 40, 2)


static func vortex_hp(base_hp: float) -> float:
	return base_hp * 1.15


static func vortex_speed(base_speed: float) -> float:
	return base_speed * 0.90


## Elite ember (roadmap layer 2): from classic wave 21 every
## 59th spawn slot (offset clear of the other elite slots),
## capped per wave; Battle Royale fields one in wave 2. Pure,
## unit-tested.
static func wave_zombie_is_ember(wave: int, spawn_index: int,
		embers_this_wave: int, battle_royale: bool) -> bool:
	if spawn_index % 59 != 43:
		return false
	if battle_royale:
		return wave == 2 and embers_this_wave < 1
	if wave < 21:
		return false
	return embers_this_wave < mini(1 + wave / 40, 2)


static func ember_hp(base_hp: float) -> float:
	return base_hp * 1.15


static func ember_speed(base_speed: float) -> float:
	return base_speed * 0.90


## Split minis: frail and quick, bite softer than the wave zombie.
## Speed caps under the hero's 200 so the scatter stays escapable.
static func split_mini_hp(base_hp: float) -> float:
	return base_hp * 0.35


static func split_mini_speed(base_speed: float) -> float:
	return minf(base_speed * 1.3, 175.0)


## Fourth secret, Family Reunion: the splitter and all its minis
## dead within this window of the split. Pure, unit-tested.
const SPLIT_SECRET_WINDOW_MSEC: int = 6000


static func split_secret_reached(elapsed_msec: int) -> bool:
	return elapsed_msec >= 0 \
			and elapsed_msec <= SPLIT_SECRET_WINDOW_MSEC


## Zombie boss cadence: every 5th classic wave (5, 10, 15...) and
## the Battle Royale final wave. Pure, unit-tested.
static func wave_has_boss(wave: int, battle_royale: bool) -> bool:
	if battle_royale:
		return wave == BR_FINAL_WAVE
	return wave >= 5 and wave % 5 == 0


## Boss stats: a wall of HP (pistol does 20 a shot), slow feet,
## bat hits ~1.8x a normal bite, stones a little softer than the
## bat because the ring can be dodged. Pure, unit-tested.
static func boss_hp(wave: int, battle_royale: bool) -> float:
	if battle_royale:
		return 500.0
	return 480.0 + float(maxi(wave, 5)) * 14.0


static func boss_speed() -> float:
	return 62.0


static func boss_bat_damage(wave: int) -> float:
	return wave_zombie_damage(wave) * 1.8


static func boss_stone_damage(wave: int) -> float:
	return wave_zombie_damage(wave) * 1.45


func _boss_alive() -> bool:
	for node: Node in entities.get_children():
		if node is GameZombie and (node as GameZombie).is_boss \
				and not (node as GameZombie).dead:
			return true
	return false


## HUD boss bar state: visible while a boss lives in this match.
func get_boss_hud_state() -> Dictionary:
	for node: Node in entities.get_children():
		if node is GameZombie and (node as GameZombie).is_boss \
				and not (node as GameZombie).dead:
			var boss := node as GameZombie
			return {"visible": true, "ratio": boss.boss_hp_ratio(),
					"hp": int(ceil(boss.hp)), "max_hp": int(boss.max_hp),
					"enraged": boss.boss_enraged,
					"secret": boss.is_secret_boss}
	return {"visible": false}


func on_boss_defeated(secret_boss: bool = false,
		at: Vector2 = Vector2.ZERO) -> void:
	Analytics.track("boss_defeated", {"wave": wave_number,
		"map": NetworkManager.map_name.to_lower()})
	if secret_boss:
		# The secret pays out on the spot and joins the collection.
		spawn_pickup("medkit", 1, at + Vector2(-72.0, 40.0),
				Vector2.ZERO, "", SUPPLY_DROP_LIFETIME)
		spawn_pickup("tar_bomb", 1, at + Vector2(72.0, 40.0),
				Vector2.ZERO, "", SUPPLY_DROP_LIFETIME)
		var first_time: bool = GameState.mark_secret_found("chest_keeper")
		Analytics.track("match_event", {"event": "secret_boss",
			"outcome": "defeated", "wave": wave_number,
			"mode": "classic",
			"map": NetworkManager.map_name.to_lower(),
			"first_time": first_time})
		if not match_finished:
			match_status = "NEW SECRET FOUND!" \
				if first_time else \
				"Secret found! Keeper falls!"
		return
	if not match_finished:
		match_status = "Boss defeated! Grab the coins!"


## Kill quota that clears a wave. Wave 1 is the map-placed zombies:
## the quota is wave_size(1) of them (6 of Island's 9), so the match
## flows into wave 2 without a map-wide straggler hunt; a map with
## fewer placed zombies tops up with spawns to the same quota.
## Pure, unit-tested.
static func wave_kill_quota(wave: int, map_zombies: int) -> int:
	if wave <= 1:
		return clampi(wave_size(1), 1, maxi(map_zombies, wave_size(1)))
	return wave_size(wave)


## A wave is cleared once its spawns are out and either everything is
## dead or the kill quota is met. Pure, unit-tested.
static func wave_is_cleared(pending_spawns: int, remaining: int,
		kills_this_wave: int, quota: int) -> bool:
	if pending_spawns > 0:
		return false
	return remaining == 0 or (quota > 0 and kills_this_wave >= quota)


func _capture_wave_anchors() -> void:
	_wave_anchors.clear()
	for node: Node in map_root.find_children("*", "", true, false):
		if node is GameZombie:
			_wave_anchors.append((node as GameZombie).global_position)
	var map_zombies: int = _wave_anchors.size()
	if _wave_anchors.is_empty():
		# Map fill fallback: ring of spawn points around the player spawn
		# so a map without placed zombies still gets waves.
		var spawn: Node2D = get_tree().get_first_node_in_group("player_spawn") as Node2D
		var center: Vector2 = spawn.global_position if spawn != null else Vector2.ZERO
		for i: int in 8:
			_wave_anchors.append(center + Vector2.RIGHT.rotated(TAU * float(i) / 8.0) * 600.0)
	# Top up wave 1 only when the map placed fewer zombies than the
	# quota; map zombies beyond the quota are ambient, not extra wave.
	_wave_kill_quota = wave_kill_quota(wave_number, map_zombies)
	_wave_kills_baseline = zombies_defeated
	_wave_pending_spawns = maxi(0, _wave_kill_quota - map_zombies)


func _tick_waves(delta: float) -> void:
	if tutorial_active:
		return
	# Runs on host/single only (called from _tick_match_rules).
	# Battle Royale is capped at 3 waves so clearing the last one can
	# still trigger the "defeat all opponents" victory; classic waves
	# are truly endless -- they stop only when the heroes run out of
	# lives and the match finishes.
	if _wave_anchors.is_empty() or _br_waves_done:
		return
	if _wave_pending_spawns > 0:
		if _remaining_enemies() >= WAVE_MAX_ALIVE:
			return
		_wave_spawn_timer -= delta
		if _wave_spawn_timer <= 0.0:
			_wave_spawn_timer = WAVE_SPAWN_INTERVAL
			_wave_pending_spawns -= 1
			_spawn_wave_zombie()
		return
	if _wave_intermission_timer >= 0.0:
		_wave_intermission_timer -= delta
		if _wave_intermission_timer < 0.0:
			wave_number += 1
			_runners_this_wave = 0
			_spitters_this_wave = 0
			_exploders_this_wave = 0
			_shieldbearers_this_wave = 0
			_splitters_this_wave = 0
			_chargers_this_wave = 0
			_menders_this_wave = 0
			_burrowers_this_wave = 0
			_leapers_this_wave = 0
			_hookers_this_wave = 0
			_blinkers_this_wave = 0
			_thieves_this_wave = 0
			_planters_this_wave = 0
			_freezers_this_wave = 0
			_lobbers_this_wave = 0
			_shockers_this_wave = 0
			_vortexes_this_wave = 0
			_embers_this_wave = 0
			_wave_kill_quota = wave_kill_quota(wave_number, 0)
			_wave_kills_baseline = zombies_defeated
			_wave_pending_spawns = wave_size(wave_number)
			_wave_spawn_timer = 0.0
			match_status = "Wave %d!" % wave_number
			Analytics.track("wave_reached", {"wave": wave_number,
				"mode": "battle_royale" if is_battle_royale_mode() else "classic",
				"map": NetworkManager.map_name.to_lower()})
			Analytics.set_context(
				"battle_royale" if is_battle_royale_mode() else "classic",
				NetworkManager.map_name.to_lower(), wave_number, "match")
			if wave_has_boss(wave_number, is_battle_royale_mode()) \
					and _boss_spawned_wave != wave_number:
				_boss_spawned_wave = wave_number
				_spawn_boss()
				match_status = "BOSS! Wave %d — dodge the stones!" % wave_number
			if wave_has_caravan(wave_number, is_battle_royale_mode()) \
					and not opening_action_active and not tutorial_active:
				_spawn_caravan()
			if wave_has_eclipse(wave_number, is_battle_royale_mode()) \
					and not opening_action_active and not tutorial_active:
				_start_eclipse()
			if wave_has_unstable_portals(wave_number, is_battle_royale_mode()) \
					and not opening_action_active and not tutorial_active:
				_start_unstable_portals()
			if wave_has_storm(wave_number, is_battle_royale_mode()) \
					and not opening_action_active and not tutorial_active:
				_start_storm()
			if wave_has_supply_drop(wave_number, is_battle_royale_mode()) \
					and not opening_action_active and not tutorial_active:
				_start_supply_drop()
			if wave_has_quake(wave_number, is_battle_royale_mode()) \
					and not opening_action_active and not tutorial_active:
				_start_quake()
			if wave_has_wind(wave_number, is_battle_royale_mode()) \
					and not opening_action_active and not tutorial_active:
				_start_wind()
		return
	var kills_this_wave: int = zombies_defeated - _wave_kills_baseline
	var boss_alive: bool = _boss_alive()
	if boss_alive and _wave_pending_spawns <= 0 \
			and kills_this_wave >= _wave_kill_quota \
			and not match_status.begins_with("BOSS!") \
			and match_status != "Defeat the boss to clear the wave!":
		match_status = "Defeat the boss to clear the wave!"
	if not boss_alive and wave_is_cleared(_wave_pending_spawns,
			_remaining_enemies(), kills_this_wave, _wave_kill_quota):
		if is_battle_royale_mode() and wave_number >= BR_FINAL_WAVE:
			# No wave 4: the old code incremented past the cap during
			# the intermission and kept spawning, so solo BR could
			# practically never reach "waves finished".
			_br_waves_done = true
			match_status = "Final wave cleared!"
			return
		if opening_action_active and NetworkManager.is_single \
				and GameState.launch_stage() == GameState.STAGE_RING:
			# Ring broken: veteran confirmed, victory to the menu
			# on the next launch.
			_finish_match(true, "Ring cleared")
			return
		_save_adaptive_habits()
		if eclipse_time_left > 0.0:
			_end_eclipse()
		if unstable_portals_time_left > 0.0:
			_end_unstable_portals()
		if storm_time_left > 0.0:
			_end_storm()
		if quake_time_left > 0.0:
			_end_quake()
		if wind_time_left > 0.0:
			_end_wind()
		_wave_intermission_timer = WAVE_INTERMISSION
		match_status = "Wave %d cleared — next wave in %ds" % [wave_number, int(WAVE_INTERMISSION)]
		if not is_battle_royale_mode():
			_on_classic_wave_cleared()
		if Perks.is_milestone_wave(wave_number, is_battle_royale_mode()) \
				and not opening_action_active and not tutorial_active:
			_offer_perks_to_all()


## Classic endless breather reward: clearing a wave patches every
## standing hero up a little, drops supply beside them (an ammo field
## pack for their scarcest weapon, plus a medkit every fifth wave),
## and every fifth wave grants a bonus life (capped) to heroes still
## in the run. Host/single only.
func _on_classic_wave_cleared() -> void:
	var supplied: bool = false
	for player: GamePlayer in _all_players():
		if not _is_player_alive(player):
			continue
		player.heal(CLASSIC_WAVE_CLEAR_HEAL)
		var side: float = 1.0 if int(player.peer_id) % 2 == 1 else -1.0
		if _drop_ammo_pack(player.global_position
				+ Vector2(84.0 * side, 36.0),
				SUPPLY_DROP_LIFETIME, player) != "":
			supplied = true
		if wave_number % SUPPLY_MEDKIT_EVERY_WAVES == 0:
			spawn_pickup("medkit", 1, player.global_position
					+ Vector2(-84.0 * side, 36.0),
					Vector2.ZERO, "", SUPPLY_DROP_LIFETIME)
			supplied = true
	if supplied:
		match_status = "Wave %d cleared — supply dropped!" % wave_number
	if wave_number % CLASSIC_BONUS_LIFE_EVERY_WAVES != 0:
		return
	var granted: bool = false
	var granted_ids: Dictionary = {}
	for player: GamePlayer in _all_players():
		var player_id: int = int(player.peer_id)
		if granted_ids.has(player_id):
			continue
		granted_ids[player_id] = true
		if lives_left(player_id) > 0 and lives_left(player_id) < CLASSIC_MAX_LIVES:
			_lives_by_player[player_id] = lives_left(player_id) + 1
			granted = true
	if granted:
		match_status = "Wave %d cleared — bonus life!" % wave_number


## Pick a wave anchor in a fair distance band from the nearest player:
## far enough not to pop in on screen (combat view is ~570 px half-width
## on a phone), close enough to actually arrive. The old "farthest
## anchor" rule breaks on the huge City, where the farthest anchor is
## ~3000 px away and the wave would walk for a minute. Preference:
## farthest anchor inside [650, 1300], else nearest beyond 650, else
## farthest overall (small maps / player camping the anchors).
static func choose_wave_anchor(anchors: Array, player_positions: Array) -> Vector2:
	var best_in_band := Vector2.ZERO
	var best_in_band_distance := -1.0
	var nearest_beyond := Vector2.ZERO
	var nearest_beyond_distance := INF
	var farthest := Vector2.ZERO
	var farthest_distance := -1.0
	for anchor_value: Variant in anchors:
		var anchor: Vector2 = anchor_value
		var nearest := INF
		for pos_value: Variant in player_positions:
			nearest = minf(nearest, anchor.distance_to(pos_value))
		if nearest > farthest_distance:
			farthest_distance = nearest
			farthest = anchor
		if nearest >= 650.0 and nearest <= 1300.0 and nearest > best_in_band_distance:
			best_in_band_distance = nearest
			best_in_band = anchor
		if nearest > 650.0 and nearest < nearest_beyond_distance:
			nearest_beyond_distance = nearest
			nearest_beyond = anchor
	if best_in_band_distance >= 0.0:
		return best_in_band
	if nearest_beyond_distance < INF:
		return nearest_beyond
	return farthest


func _wave_spawn_position() -> Vector2:
	var player_positions: Array = []
	for node: Node in get_tree().get_nodes_in_group("player"):
		if node is GamePlayer:
			player_positions.append((node as GamePlayer).global_position)
	var best: Vector2 = choose_wave_anchor(_wave_anchors, player_positions)
	# Small ring offset keeps a wave from stacking on one point, but the
	# offset used to be blind: 48 px from a valid anchor can land inside
	# a building, a ruin wall, the sea or off the map, and the zombie
	# then spends the wave stuck. Walk the ring (then a wider ring,
	# then the anchor itself, then the other anchors) and take the
	# first point on real walkable ground.
	var start_angle: float = TAU * float(_next_wave_zombie_id % 8) / 8.0
	for radius: float in [48.0, 96.0]:
		for step: int in 8:
			var angle: float = start_angle + TAU * float(step) / 8.0
			var candidate: Vector2 = best + Vector2.RIGHT.rotated(angle) * radius
			if _is_spawn_point_clear(candidate):
				return candidate
	if _is_spawn_point_clear(best):
		return best
	for anchor: Vector2 in _wave_anchors:
		if _is_spawn_point_clear(anchor):
			return anchor
	return best


func _make_wave_zombie(zombie_id: String, at: Vector2, hp: float, speed: float,
		is_runner: bool = false, damage: float = 10.0,
		is_boss: bool = false, is_spitter: bool = false,
		is_exploder: bool = false,
		is_shieldbearer: bool = false,
		is_caravan: bool = false,
		is_secret_boss: bool = false,
		is_splitter: bool = false,
		is_split_mini: bool = false,
		split_family_id: String = "",
		is_charger: bool = false,
		is_mender: bool = false,
		is_burrower: bool = false,
		is_leaper: bool = false,
		is_hooker: bool = false,
		is_blinker: bool = false,
		is_thief: bool = false,
		is_planter: bool = false,
		is_freezer: bool = false,
		is_lobber: bool = false,
		is_shocker: bool = false,
		is_vortex: bool = false,
		is_ember: bool = false) -> GameZombie:
	var zombie: GameZombie = ZOMBIE_SCENE.instantiate() as GameZombie
	zombie.name = zombie_id
	zombie.zombie_id = zombie_id
	zombie.position = at
	# Swift Horde daily mutator (single player only by construction:
	# the challenge is armed from Contracts and cleared online).
	if NetworkManager.is_single and GameState.is_daily_mutator("swift_horde"):
		speed *= 1.18
	zombie.speed = speed
	zombie.attack_damage = damage
	zombie.is_runner = is_runner
	zombie.is_boss = is_boss
	zombie.is_spitter = is_spitter
	zombie.is_exploder = is_exploder
	zombie.is_shieldbearer = is_shieldbearer
	zombie.is_caravan = is_caravan
	zombie.is_secret_boss = is_secret_boss
	zombie.is_splitter = is_splitter
	zombie.is_split_mini = is_split_mini
	zombie.split_family_id = split_family_id
	zombie.is_charger = is_charger
	zombie.is_mender = is_mender
	zombie.is_burrower = is_burrower
	zombie.is_leaper = is_leaper
	zombie.is_hooker = is_hooker
	zombie.is_blinker = is_blinker
	zombie.is_thief = is_thief
	zombie.is_planter = is_planter
	zombie.is_freezer = is_freezer
	zombie.is_lobber = is_lobber
	zombie.is_shocker = is_shocker
	zombie.is_vortex = is_vortex
	zombie.is_ember = is_ember
	zombie.eclipse_active = eclipse_time_left > 0.0
	if is_boss:
		zombie.boss_stone_damage = boss_stone_damage(wave_number)
	zombie.hunts_always = true
	var health: Node = zombie.get_node_or_null("Health")
	if health != null:
		health.set("max_health", hp)
	return zombie


func _spawn_wave_zombie() -> void:
	var spawn_index: int = _next_wave_zombie_id
	var zombie_id: String = "wave%d_%d" % [wave_number, spawn_index]
	_next_wave_zombie_id += 1
	var at: Vector2 = _adaptive_spawn_position() \
			if AdaptiveHorde.adaptive_share(wave_number) > 0.0 \
			and adaptive_horde.has_habits() else _wave_spawn_position()
	var hp: float = wave_zombie_hp(wave_number)
	var damage: float = wave_zombie_damage(wave_number)
	# Per-zombie speed variance so a wave arrives as a ragged pack,
	# not a single-file train at one exact speed.
	var speed: float = wave_zombie_speed(wave_number) * randf_range(0.9, 1.1)
	var is_runner: bool = wave_zombie_is_runner(wave_number, spawn_index,
			_runners_this_wave, is_battle_royale_mode())
	if is_runner:
		_runners_this_wave += 1
		hp = runner_hp(hp)
		speed = minf(runner_speed(wave_zombie_speed(wave_number)) * randf_range(0.95, 1.05), 165.0)
		if not _runner_hint_shown:
			_runner_hint_shown = true
			match_status = "Runner koryaga! It lunges — dash sideways!"
	var is_spitter: bool = not is_runner and wave_zombie_is_spitter(
			wave_number, spawn_index, _spitters_this_wave,
			is_battle_royale_mode())
	if is_spitter:
		_spitters_this_wave += 1
		hp = spitter_hp(hp)
		speed = spitter_speed(wave_zombie_speed(wave_number)) \
				* randf_range(0.95, 1.05)
		if not _spitter_hint_shown:
			_spitter_hint_shown = true
			match_status = "Spitter koryaga! Dash away from the acid!"
	var is_exploder: bool = not is_runner and not is_spitter \
			and wave_zombie_is_exploder(wave_number, spawn_index,
				_exploders_this_wave, is_battle_royale_mode())
	if is_exploder:
		_exploders_this_wave += 1
		hp = exploder_hp(hp)
		speed = exploder_speed(wave_zombie_speed(wave_number)) \
				* randf_range(0.95, 1.05)
		match_status = "Exploder koryaga! Out of the ring!"
	var is_shieldbearer: bool = not is_runner and not is_spitter \
			and not is_exploder \
			and wave_zombie_is_shieldbearer(wave_number, spawn_index,
				_shieldbearers_this_wave, is_battle_royale_mode())
	if is_shieldbearer:
		_shieldbearers_this_wave += 1
		hp = shieldbearer_hp(hp)
		speed = shieldbearer_speed(wave_zombie_speed(wave_number)) \
				* randf_range(0.95, 1.05)
		match_status = "Shield koryaga! Flank it!"
	var is_splitter: bool = not is_runner and not is_spitter \
			and not is_exploder and not is_shieldbearer \
			and wave_zombie_is_splitter(wave_number, spawn_index,
					_splitters_this_wave, is_battle_royale_mode())
	if is_splitter:
		_splitters_this_wave += 1
		hp = splitter_hp(hp)
		speed = splitter_speed(wave_zombie_speed(wave_number)) \
				* randf_range(0.95, 1.05)
		match_status = "Splitter koryaga! It bursts into minis!"
	var is_charger: bool = not is_runner and not is_spitter \
			and not is_exploder and not is_shieldbearer \
			and not is_splitter \
			and wave_zombie_is_charger(wave_number, spawn_index,
					_chargers_this_wave, is_battle_royale_mode())
	if is_charger:
		_chargers_this_wave += 1
		hp = charger_hp(hp)
		speed = charger_speed(wave_zombie_speed(wave_number)) \
				* randf_range(0.95, 1.05)
		match_status = "Charger koryaga! Sidestep the lane!"
	var is_mender: bool = not is_runner and not is_spitter \
			and not is_exploder and not is_shieldbearer \
			and not is_splitter and not is_charger \
			and wave_zombie_is_mender(wave_number, spawn_index,
					_menders_this_wave, is_battle_royale_mode())
	if is_mender:
		_menders_this_wave += 1
		hp = mender_hp(hp)
		speed = mender_speed(wave_zombie_speed(wave_number)) \
				* randf_range(0.95, 1.05)
		match_status = "Mender koryaga! Kill it first!"
	var is_burrower: bool = not is_runner and not is_spitter \
			and not is_exploder and not is_shieldbearer \
			and not is_splitter and not is_charger \
			and not is_mender \
			and wave_zombie_is_burrower(wave_number, spawn_index,
					_burrowers_this_wave, is_battle_royale_mode())
	if is_burrower:
		_burrowers_this_wave += 1
		hp = burrower_hp(hp)
		speed = burrower_speed(wave_zombie_speed(wave_number)) \
				* randf_range(0.95, 1.05)
		match_status = "Burrower koryaga! Watch the mound!"
	var is_leaper: bool = not is_runner and not is_spitter \
			and not is_exploder and not is_shieldbearer \
			and not is_splitter and not is_charger \
			and not is_mender and not is_burrower \
			and wave_zombie_is_leaper(wave_number, spawn_index,
					_leapers_this_wave, is_battle_royale_mode())
	if is_leaper:
		_leapers_this_wave += 1
		hp = leaper_hp(hp)
		speed = leaper_speed(wave_zombie_speed(wave_number)) \
				* randf_range(0.95, 1.05)
		match_status = "Leaper koryaga! Watch the ring!"
	var is_hooker: bool = not is_runner and not is_spitter \
			and not is_exploder and not is_shieldbearer \
			and not is_splitter and not is_charger \
			and not is_mender and not is_burrower \
			and not is_leaper \
			and wave_zombie_is_hooker(wave_number, spawn_index,
					_hookers_this_wave, is_battle_royale_mode())
	if is_hooker:
		_hookers_this_wave += 1
		hp = hooker_hp(hp)
		speed = hooker_speed(wave_zombie_speed(wave_number)) \
				* randf_range(0.95, 1.05)
		match_status = "Hooker koryaga! Mind the hook!"
	var is_blinker: bool = not is_runner and not is_spitter \
			and not is_exploder and not is_shieldbearer \
			and not is_splitter and not is_charger \
			and not is_mender and not is_burrower \
			and not is_leaper and not is_hooker \
			and wave_zombie_is_blinker(wave_number, spawn_index,
					_blinkers_this_wave, is_battle_royale_mode())
	if is_blinker:
		_blinkers_this_wave += 1
		hp = blinker_hp(hp)
		speed = blinker_speed(wave_zombie_speed(wave_number)) \
				* randf_range(0.95, 1.05)
		match_status = "Blinker koryaga! Watch your back!"
	var is_thief: bool = not is_runner and not is_spitter \
			and not is_exploder and not is_shieldbearer \
			and not is_splitter and not is_charger \
			and not is_mender and not is_burrower \
			and not is_leaper and not is_hooker \
			and not is_blinker \
			and wave_zombie_is_thief(wave_number, spawn_index,
					_thieves_this_wave, is_battle_royale_mode())
	if is_thief:
		_thieves_this_wave += 1
		hp = thief_hp(hp)
		speed = thief_speed(wave_zombie_speed(wave_number)) \
				* randf_range(0.95, 1.05)
		match_status = "Thief koryaga! Guard your coins!"
	var is_planter: bool = not is_runner and not is_spitter \
			and not is_exploder and not is_shieldbearer \
			and not is_splitter and not is_charger \
			and not is_mender and not is_burrower \
			and not is_leaper and not is_hooker \
			and not is_blinker and not is_thief \
			and wave_zombie_is_planter(wave_number, spawn_index,
					_planters_this_wave, is_battle_royale_mode())
	if is_planter:
		_planters_this_wave += 1
		hp = planter_hp(hp)
		speed = planter_speed(wave_zombie_speed(wave_number)) \
				* randf_range(0.95, 1.05)
		match_status = "Planter koryaga! Mind the ring!"
	var is_freezer: bool = not is_runner and not is_spitter \
			and not is_exploder and not is_shieldbearer \
			and not is_splitter and not is_charger \
			and not is_mender and not is_burrower \
			and not is_leaper and not is_hooker \
			and not is_blinker and not is_thief \
			and not is_planter \
			and wave_zombie_is_freezer(wave_number, spawn_index,
					_freezers_this_wave, is_battle_royale_mode())
	if is_freezer:
		_freezers_this_wave += 1
		hp = freezer_hp(hp)
		speed = freezer_speed(wave_zombie_speed(wave_number)) \
				* randf_range(0.95, 1.05)
		match_status = "Freezer koryaga! Mind the ring!"
	var is_lobber: bool = not is_runner and not is_spitter \
			and not is_exploder and not is_shieldbearer \
			and not is_splitter and not is_charger \
			and not is_mender and not is_burrower \
			and not is_leaper and not is_hooker \
			and not is_blinker and not is_thief \
			and not is_planter and not is_freezer \
			and wave_zombie_is_lobber(wave_number, spawn_index,
					_lobbers_this_wave, is_battle_royale_mode())
	if is_lobber:
		_lobbers_this_wave += 1
		hp = lobber_hp(hp)
		speed = lobber_speed(wave_zombie_speed(wave_number)) \
				* randf_range(0.95, 1.05)
		match_status = "Lobber koryaga! Mind the ring!"
	var is_shocker: bool = not is_runner and not is_spitter \
			and not is_exploder and not is_shieldbearer \
			and not is_splitter and not is_charger \
			and not is_mender and not is_burrower \
			and not is_leaper and not is_hooker \
			and not is_blinker and not is_thief \
			and not is_planter and not is_freezer \
			and not is_lobber \
			and wave_zombie_is_shocker(wave_number, spawn_index,
					_shockers_this_wave, is_battle_royale_mode())
	if is_shocker:
		_shockers_this_wave += 1
		hp = shocker_hp(hp)
		speed = shocker_speed(wave_zombie_speed(wave_number)) \
				* randf_range(0.95, 1.05)
		match_status = "Shocker koryaga! Mind the ring!"
	var is_vortex: bool = not is_runner and not is_spitter \
			and not is_exploder and not is_shieldbearer \
			and not is_splitter and not is_charger \
			and not is_mender and not is_burrower \
			and not is_leaper and not is_hooker \
			and not is_blinker and not is_thief \
			and not is_planter and not is_freezer \
			and not is_lobber and not is_shocker \
			and wave_zombie_is_vortex(wave_number, spawn_index,
					_vortexes_this_wave, is_battle_royale_mode())
	if is_vortex:
		_vortexes_this_wave += 1
		hp = vortex_hp(hp)
		speed = vortex_speed(wave_zombie_speed(wave_number)) \
				* randf_range(0.95, 1.05)
		match_status = "Vortex koryaga! Mind the ring!"
	var is_ember: bool = not is_runner and not is_spitter \
			and not is_exploder and not is_shieldbearer \
			and not is_splitter and not is_charger \
			and not is_mender and not is_burrower \
			and not is_leaper and not is_hooker \
			and not is_blinker and not is_thief \
			and not is_planter and not is_freezer \
			and not is_lobber and not is_shocker \
			and not is_vortex \
			and wave_zombie_is_ember(wave_number, spawn_index,
					_embers_this_wave, is_battle_royale_mode())
	if is_ember:
		_embers_this_wave += 1
		hp = ember_hp(hp)
		speed = ember_speed(wave_zombie_speed(wave_number)) \
				* randf_range(0.95, 1.05)
		match_status = "Ember koryaga! Mind the ring!"
	var zombie: GameZombie = _arm_adaptive_zombie(_make_wave_zombie(
			zombie_id, at, hp, speed, is_runner, damage, false,
			is_spitter, is_exploder, is_shieldbearer, false, false,
			is_splitter, false, "", is_charger, is_mender,
			is_burrower, is_leaper, is_hooker, is_blinker, is_thief, is_planter, is_freezer, is_lobber, is_shocker, is_vortex, is_ember))
	entities.add_child(zombie, true)
	if NetworkManager.is_host:
		_configure_synchronizers_for_entity(_find_zombie(zombie_id))
		sync_wave_zombie.rpc(zombie_id, at, hp, speed, is_runner, damage,
				false, is_spitter, is_exploder, is_shieldbearer,
				false, false, is_splitter, false, "", is_charger, is_mender,
				is_burrower, is_leaper, is_hooker, is_blinker, is_thief, is_planter, is_freezer, is_lobber, is_shocker, is_vortex, is_ember)


@rpc("authority", "call_remote", "reliable")
func sync_wave_zombie(zombie_id: String, at: Vector2, hp: float, speed: float,
		is_runner: bool = false, damage: float = 10.0,
		is_boss: bool = false, is_spitter: bool = false,
		is_exploder: bool = false,
		is_shieldbearer: bool = false,
		is_caravan: bool = false,
		is_secret_boss: bool = false,
		is_splitter: bool = false,
		is_split_mini: bool = false,
		split_family_id: String = "",
		is_charger: bool = false,
		is_mender: bool = false,
		is_burrower: bool = false,
		is_leaper: bool = false,
		is_hooker: bool = false,
		is_blinker: bool = false,
		is_thief: bool = false,
		is_planter: bool = false,
		is_freezer: bool = false,
		is_lobber: bool = false,
		is_shocker: bool = false,
		is_vortex: bool = false,
		is_ember: bool = false) -> void:
	if not NetworkManager.is_client or _find_zombie(zombie_id) != null:
		return
	entities.add_child(_make_wave_zombie(zombie_id, at, hp, speed,
			is_runner, damage, is_boss, is_spitter, is_exploder,
			is_shieldbearer, is_caravan, is_secret_boss, is_splitter,
			is_split_mini, split_family_id, is_charger, is_mender,
			is_burrower, is_leaper, is_hooker, is_blinker, is_thief, is_planter, is_freezer, is_lobber, is_shocker, is_vortex, is_ember), true)


## Elite planter bomb (host/single): the damaging bomb lives
## here so it ticks on even if the planter dies; clients get a
## visual copy with the same fuse and ring via RPC.
func spawn_planter_bomb(at: Vector2, hero_damage: float) -> void:
	if NetworkManager.is_client:
		return
	var bomb := GameZombie.PlanterBomb.new()
	bomb.name = "PlanterBomb"
	bomb.global_position = at
	bomb.fuse_left = GameZombie.PLANT_FUSE
	bomb.fuse_total = GameZombie.PLANT_FUSE
	bomb.radius = GameZombie.PLANT_RADIUS
	bomb.hero_damage = hero_damage
	bomb.damaging = true
	entities.add_child(bomb)
	if NetworkManager.is_host:
		sync_planter_bomb.rpc(at, GameZombie.PLANT_FUSE,
				GameZombie.PLANT_RADIUS)


@rpc("authority", "call_remote", "reliable")
func sync_planter_bomb(at: Vector2, fuse: float,
		radius: float) -> void:
	if not NetworkManager.is_client:
		return
	var bomb := GameZombie.PlanterBomb.new()
	bomb.name = "PlanterBomb"
	bomb.global_position = at
	bomb.fuse_left = fuse
	bomb.fuse_total = fuse
	bomb.radius = radius
	bomb.damaging = false
	entities.add_child(bomb)


## Elite lobber acid mortar (host/single): the damaging glob
## and pool live here so they land and melt on even if the
## lobber dies; clients get a visual copy with the same arc,
## ring and pool clock via RPC.
func spawn_acid_mortar(from: Vector2, at: Vector2,
		hero_damage: float) -> void:
	if NetworkManager.is_client:
		return
	var mortar := GameZombie.AcidMortar.new()
	mortar.name = "AcidMortar"
	mortar.global_position = at
	mortar.from_offset = from - at
	mortar.flight_left = GameZombie.LOB_FLIGHT
	mortar.flight_total = GameZombie.LOB_FLIGHT
	mortar.pool_left = GameZombie.LOB_POOL_SECONDS
	mortar.pool_total = GameZombie.LOB_POOL_SECONDS
	mortar.radius = GameZombie.LOB_RADIUS
	mortar.hero_damage = hero_damage
	mortar.damaging = true
	entities.add_child(mortar)
	if NetworkManager.is_host:
		sync_acid_mortar.rpc(from, at)


@rpc("authority", "call_remote", "reliable")
func sync_acid_mortar(from: Vector2, at: Vector2) -> void:
	if not NetworkManager.is_client:
		return
	var mortar := GameZombie.AcidMortar.new()
	mortar.name = "AcidMortar"
	mortar.global_position = at
	mortar.from_offset = from - at
	mortar.flight_left = GameZombie.LOB_FLIGHT
	mortar.flight_total = GameZombie.LOB_FLIGHT
	mortar.pool_left = GameZombie.LOB_POOL_SECONDS
	mortar.pool_total = GameZombie.LOB_POOL_SECONDS
	mortar.radius = GameZombie.LOB_RADIUS
	mortar.damaging = false
	entities.add_child(mortar)


## Elite splitter burst (host/single): three minis pop out of the
## corpse in a ring, knocked outward so they scatter instead of
## stacking inside the hero. The wave quota grows by the mini
## count, so the wave cannot clear over live minis; their kills
## count toward the quota like any zombie. Clients receive each
## mini through sync_wave_zombie and hear the pop from _die.
func spawn_split_minis(parent: GameZombie) -> void:
	if NetworkManager.is_client or parent == null:
		return
	var family_id: String = parent.zombie_id
	_split_families[family_id] = {
		"deadline_msec": Time.get_ticks_msec()
				+ SPLIT_SECRET_WINDOW_MSEC,
		"remaining": GameZombie.SPLIT_MINI_COUNT,
	}
	if _wave_kill_quota > 0:
		_wave_kill_quota += GameZombie.SPLIT_MINI_COUNT
	Analytics.track("elite_event", {"elite": "splitter",
			"outcome": "split"})
	var base_angle: float = randf() * TAU
	for i: int in GameZombie.SPLIT_MINI_COUNT:
		var dir: Vector2 = Vector2.RIGHT.rotated(base_angle
				+ TAU * float(i) / float(GameZombie.SPLIT_MINI_COUNT))
		var at: Vector2 = parent.global_position + dir * 44.0
		var mini_id: String = "split_%s_%d" % [family_id, i]
		if _find_zombie(mini_id) != null:
			continue
		var hp: float = split_mini_hp(wave_zombie_hp(wave_number))
		var speed: float = split_mini_speed(
				wave_zombie_speed(wave_number)) \
				* randf_range(0.95, 1.05)
		var damage: float = wave_zombie_damage(wave_number) * 0.6
		var mini: GameZombie = _make_wave_zombie(mini_id, at, hp,
				speed, false, damage, false, false, false, false,
				false, false, false, true, family_id)
		mini.knockback_velocity = dir * GameZombie.SPLIT_POP_SPEED
		mini.hold_seconds = 0.35
		entities.add_child(mini, true)
		if NetworkManager.is_host:
			_configure_synchronizers_for_entity(_find_zombie(mini_id))
			sync_wave_zombie.rpc(mini_id, at, hp, speed, false,
					damage, false, false, false, false, false,
					false, false, true, family_id)


## Charger trampled its own pack (host/single): five dead in one
## charge earns the sixth secret, Matador. The bait is the play --
## stand behind the horde, sidestep, watch it do your work.
func note_charger_trample(trample_kills: int) -> void:
	if NetworkManager.is_client:
		return
	if not charger_secret_reached(trample_kills) \
			or GameState.secret_found("matador"):
		return
	var first_time: bool = GameState.mark_secret_found("matador")
	Analytics.track("match_event", {"event": "secret_matador",
			"outcome": "found", "wave": wave_number,
			"mode": "battle_royale" if is_battle_royale_mode() else "classic",
			"map": NetworkManager.map_name.to_lower(),
			"first_time": first_time})
	if first_time:
		match_status = "NEW SECRET FOUND!"
		UISoundManager.play_ui_sound("caravan_jingle.wav")


## A mini died: count the family down. Clearing the whole family
## inside the window earns the Family Reunion secret, celebrated
## on the spot like the other secrets. now_msec is injectable for
## tests; -1 reads the real clock.
func note_split_mini_killed(family_id: String, attacker_id: int,
		now_msec: int = -1) -> void:
	if NetworkManager.is_client or family_id.is_empty() \
			or not _split_families.has(family_id):
		return
	var family: Dictionary = _split_families[family_id]
	var remaining: int = int(family.get("remaining", 0)) - 1
	if remaining > 0:
		family["remaining"] = remaining
		_split_families[family_id] = family
		return
	_split_families.erase(family_id)
	var now: int = Time.get_ticks_msec() if now_msec < 0 else now_msec
	var elapsed: int = now - (int(family.get("deadline_msec", 0))
			- SPLIT_SECRET_WINDOW_MSEC)
	var in_window: bool = split_secret_reached(elapsed)
	Analytics.track("elite_event", {"elite": "splitter",
			"outcome": "family_cleared" if in_window
					else "family_scattered"})
	if not in_window or attacker_id <= 0 \
			or GameState.secret_found("family_reunion"):
		return
	var first_time: bool = GameState.mark_secret_found("family_reunion")
	Analytics.track("match_event", {"event": "secret_family_reunion",
			"outcome": "found", "wave": wave_number,
			"mode": "battle_royale" if is_battle_royale_mode()
					else "classic",
			"map": NetworkManager.map_name.to_lower(),
			"first_time": first_time})
	UISoundManager.play_ui_sound("caravan_jingle.wav")
	if not match_finished:
		match_status = "NEW SECRET FOUND!"


## Loot caravan (roadmap layer 2, first random match event): a golden
## zombie with a sack of coins runs through the match fleeing the
## heroes and dropping a coin trail. Catch it before it escapes
## (28 s) for a coin burst + medkit; ignore it and the wave still
## clears -- it is a chase moment, never a blocker. Classic waves
## 4/7/13/16... (never a boss wave), Battle Royale wave 2. Pure
## cadence/stats, unit-tested.
static func wave_has_caravan(wave: int, battle_royale: bool) -> bool:
	if battle_royale:
		return wave == 2
	return wave >= 4 and wave % 3 == 1 and wave % 5 != 0


static func caravan_hp(base_hp: float) -> float:
	return base_hp * 1.8


## Golden Catch secret: catch the caravan inside its gold-ring
## window after it appears. Pure, unit-tested.
static func caravan_secret_reached(seconds_since_spawn: float) -> bool:
	return seconds_since_spawn >= 0.0 \
			and seconds_since_spawn <= GameZombie.CARAVAN_SECRET_WINDOW_SECONDS


static func caravan_speed(wave: int) -> float:
	# Slower than the hero (200) so the chase is winnable, fast enough
	# that standing still shooting the wave lets it escape.
	return minf(148.0 + float(maxi(wave, 1)) * 2.0, 172.0)


func _spawn_caravan() -> void:
	var zombie_id: String = "caravan_wave%d" % wave_number
	if _find_zombie(zombie_id) != null:
		return
	var at: Vector2 = _wave_spawn_position()
	var hp: float = caravan_hp(wave_zombie_hp(wave_number))
	var speed: float = caravan_speed(wave_number)
	entities.add_child(_make_wave_zombie(zombie_id, at, hp, speed,
			false, 0.0, false, false, false, false, true), true)
	if NetworkManager.is_host:
		_configure_synchronizers_for_entity(_find_zombie(zombie_id))
		sync_wave_zombie.rpc(zombie_id, at, hp, speed, false, 0.0,
				false, false, false, false, true)
	match_status = "Loot caravan — catch it!"
	UISoundManager.play_ui_sound("caravan_jingle.wav")
	Analytics.track("match_event", {"event": "loot_caravan",
			"outcome": "started", "wave": wave_number,
			"mode": "battle_royale" if is_battle_royale_mode() else "classic",
			"map": NetworkManager.map_name.to_lower()})


## Host/single: one trail coin where the caravan just ran.
func drop_caravan_coin(at: Vector2) -> void:
	if NetworkManager.is_client:
		return
	spawn_pickup("coin", 2, at, Vector2.ZERO, "", 20.0)


func on_caravan_caught(at: Vector2,
		seconds_since_spawn: float = 999.0) -> void:
	if NetworkManager.is_client:
		return
	spawn_pickup("medkit", 1, at + Vector2(0.0, -64.0),
			Vector2.ZERO, "", SUPPLY_DROP_LIFETIME)
	_drop_ammo_pack(at + Vector2(64.0, 24.0), SUPPLY_DROP_LIFETIME)
	if not match_finished:
		match_status = "Caravan caught! Grab the loot!"
	UISoundManager.play_ui_sound("caravan_jingle.wav")
	Analytics.track("match_event", {"event": "loot_caravan",
			"outcome": "caught", "wave": wave_number,
			"mode": "battle_royale" if is_battle_royale_mode() else "classic",
			"map": NetworkManager.map_name.to_lower()})
	if caravan_secret_reached(seconds_since_spawn):
		_note_golden_catch()


## Fourteenth secret, Golden Catch: the caravan was the one event
## with no secret -- catch it inside the gold-ring window. The
## caravan runs in Classic and BR wave 2, so both modes count.
func _note_golden_catch() -> void:
	if GameState.secret_found("golden_catch"):
		return
	var first_time: bool = GameState.mark_secret_found("golden_catch")
	Analytics.track("match_event", {"event": "secret_golden_catch",
			"outcome": "found", "wave": wave_number,
			"mode": "battle_royale" if is_battle_royale_mode()
					else "classic",
			"map": NetworkManager.map_name.to_lower(),
			"first_time": first_time})
	UISoundManager.play_ui_sound("caravan_jingle.wav")
	if not match_finished:
		match_status = "NEW SECRET FOUND!"


func on_caravan_escaped() -> void:
	if NetworkManager.is_client:
		return
	if not match_finished:
		match_status = "The loot caravan escaped!"
	Analytics.track("match_event", {"event": "loot_caravan",
			"outcome": "escaped", "wave": wave_number,
			"mode": "battle_royale" if is_battle_royale_mode() else "classic",
			"map": NetworkManager.map_name.to_lower()})


## Eclipse (roadmap layer 2, second random match event): every
## sixth classic wave the sun goes out for ECLIPSE_SECONDS. The
## world darkens (CanvasModulate, HUD layer untouched), zombies
## glow amber and run +18% (hard cap in zombie.gd so runners stay
## escapable), and coin drops pay double -- a dark wave you farm
## hard instead of kiting safely. Never a boss wave (30/60 stay
## boss-only), never BR (the zone already squeezes those waves).
## Pure cadence/coin math, unit-tested.
static func wave_has_eclipse(wave: int, battle_royale: bool) -> bool:
	if battle_royale:
		return false
	return wave >= 6 and wave % 6 == 0 and wave % 5 != 0


static func eclipse_coin_total(total: int, eclipse_active: bool) -> int:
	return total * 2 if eclipse_active else total


## Dark Hunter secret threshold. Pure, unit-tested.
static func eclipse_secret_reached(kills_in_eclipse: int) -> bool:
	return kills_in_eclipse >= ECLIPSE_SECRET_KILLS


## Host/single kill credit during an eclipse feeds the Dark Hunter
## secret; the discovery lands in the collection the moment the
## threshold is crossed, mid-darkness, with the usual celebration.
func _note_eclipse_kill() -> void:
	if eclipse_time_left <= 0.0 or is_battle_royale_mode():
		return
	_eclipse_kills += 1
	if not eclipse_secret_reached(_eclipse_kills) \
			or GameState.secret_found("dark_hunter"):
		return
	var first_time: bool = GameState.mark_secret_found("dark_hunter")
	Analytics.track("match_event", {"event": "secret_dark_hunter",
			"outcome": "found", "wave": wave_number,
			"mode": "classic",
			"map": NetworkManager.map_name.to_lower(),
			"first_time": first_time})
	UISoundManager.play_ui_sound("caravan_jingle.wav")
	if not match_finished:
		match_status = "NEW SECRET FOUND!"


func _start_eclipse() -> void:
	if eclipse_time_left > 0.0:
		return
	_eclipse_kills = 0
	eclipse_time_left = ECLIPSE_SECONDS
	_apply_eclipse_visual()
	match_status = "Eclipse! Double coins!"
	UISoundManager.play_ui_sound("eclipse_bell.wav")
	Analytics.track("match_event", {"event": "eclipse",
			"outcome": "started", "wave": wave_number,
			"mode": "classic",
			"map": NetworkManager.map_name.to_lower()})


func _end_eclipse() -> void:
	if eclipse_time_left <= 0.0:
		return
	eclipse_time_left = 0.0
	_apply_eclipse_visual()
	if not match_finished:
		match_status = "The sun is back!"
	Analytics.track("match_event", {"event": "eclipse",
			"outcome": "ended", "wave": wave_number,
			"mode": "classic",
			"map": NetworkManager.map_name.to_lower()})


## Every peer ticks its own copy down (host state sync corrects
## clients 5x/s); only host/single announces the end, so analytics
## and the status line fire once.
func _tick_eclipse(delta: float) -> void:
	if eclipse_time_left <= 0.0:
		return
	eclipse_time_left = maxf(0.0, eclipse_time_left - delta)
	if eclipse_time_left > 0.0:
		return
	if NetworkManager.is_client:
		_apply_eclipse_visual()
	else:
		# _end_eclipse guards on > 0, so re-arm a hair before calling.
		eclipse_time_left = 0.001
		_end_eclipse()


## Darkness + amber zombies. CanvasModulate tints the world layer
## only; the HUD sits on its own CanvasLayer and stays readable.
func _apply_eclipse_visual() -> void:
	var active: bool = eclipse_time_left > 0.0
	if _eclipse_modulate == null:
		_eclipse_modulate = CanvasModulate.new()
		_eclipse_modulate.name = "EclipseModulate"
		add_child(_eclipse_modulate)
	_eclipse_modulate.color = Color(0.42, 0.46, 0.70) if active \
			else Color.WHITE
	for node: Node in get_tree().get_nodes_in_group("enemy"):
		if node is GameZombie:
			(node as GameZombie).eclipse_active = active


## Unstable portals (roadmap layer 2, third random match event):
## waves 8/17/26/44... -- never boss (5/10..), caravan (%3==1) or
## eclipse (%6==0) waves, never BR. For UNSTABLE_PORTALS_SECONDS
## every portal pair stays open (no closed phase) but exits are
## scrambled to safe ground UNSTABLE_EXIT_MIN..MAX px from the
## exit end: a free escape hatch you cannot aim. Pure cadence,
## unit-tested.
static func wave_has_unstable_portals(wave: int, battle_royale: bool) -> bool:
	if battle_royale:
		return false
	return wave >= 8 and wave % 9 == 8 and wave % 5 != 0


static func portal_secret_reached(kills_after_exits: int) -> bool:
	return kills_after_exits >= PORTAL_SECRET_KILLS


func _start_unstable_portals() -> void:
	if unstable_portals_time_left > 0.0 or _portal_pairs.is_empty():
		return
	unstable_portals_time_left = UNSTABLE_PORTALS_SECONDS
	_portal_secret_kills = 0
	_portal_exit_window_left = 0.0
	_apply_unstable_portals()
	match_status = "Unstable portals!"
	UISoundManager.play_ui_sound("portal_unstable.wav")
	Analytics.track("match_event", {"event": "unstable_portals",
			"outcome": "started", "wave": wave_number,
			"mode": "classic",
			"map": NetworkManager.map_name.to_lower()})


func _end_unstable_portals() -> void:
	if unstable_portals_time_left <= 0.0:
		return
	unstable_portals_time_left = 0.0
	_portal_exit_window_left = 0.0
	_apply_unstable_portals()
	if not match_finished:
		match_status = "Portals are stable again!"
	Analytics.track("match_event", {"event": "unstable_portals",
			"outcome": "ended", "wave": wave_number,
			"mode": "classic",
			"map": NetworkManager.map_name.to_lower()})


## Every peer ticks its own copy down (host state sync corrects
## clients 5x/s); only host/single announces the end.
func _tick_unstable_portals(delta: float) -> void:
	if _portal_exit_window_left > 0.0:
		_portal_exit_window_left = maxf(0.0,
				_portal_exit_window_left - delta)
	if unstable_portals_time_left <= 0.0:
		return
	unstable_portals_time_left = maxf(0.0, unstable_portals_time_left - delta)
	if unstable_portals_time_left > 0.0:
		return
	if NetworkManager.is_client:
		_apply_unstable_portals()
	else:
		unstable_portals_time_left = 0.001
		_end_unstable_portals()


## Flip every pair between the normal open/closed cadence and the
## always-open unstable state; host pushes the flag to clients.
func _apply_unstable_portals() -> void:
	var active: bool = unstable_portals_time_left > 0.0
	for pair: PortalPair in _portal_pairs.values():
		pair.set_unstable(active)
	if NetworkManager.is_host:
		sync_portal_states.rpc(_portal_states())


## Storm (roadmap layer 2, fourth random match event): waves
## 14/23/32/41/59... -- never boss (%5), caravan (%3==1), eclipse
## (%6==0) or unstable-portal (%9==8) waves, never BR. For
## STORM_SECONDS lightning telegraphs a ring every
## STORM_STRIKE_INTERVAL seconds near the action, then strikes:
## normal zombies inside die outright, elites and the boss take a
## chunk, heroes inside take STORM_HERO_DAMAGE (shield/dash
## i-frames still save them). Bait the ring onto the horde chasing
## you, step out, watch the sky work. Pure cadence/damage math,
## unit-tested.
static func wave_has_storm(wave: int, battle_royale: bool) -> bool:
	if battle_royale:
		return false
	return wave >= 14 and wave % 9 == 5 and wave % 5 != 0


## Lightning damage to zombies scales with the wave so a strike
## always fells a normal zombie of that wave, while elites and
## the boss only lose a chunk. Pure, unit-tested.
static func storm_zombie_damage(wave: int) -> float:
	return wave_zombie_hp(wave) * 1.05


## Thunder Lord secret threshold. Pure, unit-tested.
static func storm_secret_reached(kills_in_storm: int) -> bool:
	return kills_in_storm >= STORM_SECRET_KILLS


func _start_storm() -> void:
	if storm_time_left > 0.0:
		return
	_storm_kills = 0
	_storm_strike_timer = 1.2
	storm_time_left = STORM_SECONDS
	_apply_storm_visual()
	match_status = "Storm! Lightning — lure the horde into the rings!"
	UISoundManager.play_ui_sound("storm_start.wav")
	Analytics.track("match_event", {"event": "storm",
			"outcome": "started", "wave": wave_number,
			"mode": "classic",
			"map": NetworkManager.map_name.to_lower()})


func _end_storm() -> void:
	if storm_time_left <= 0.0:
		return
	storm_time_left = 0.0
	_apply_storm_visual()
	if not match_finished:
		match_status = "The storm passed!"
	Analytics.track("match_event", {"event": "storm",
			"outcome": "ended", "wave": wave_number,
			"mode": "classic",
			"map": NetworkManager.map_name.to_lower()})


## Every peer ticks its own copy down (host state sync corrects
## clients 5x/s); only host/single schedules strikes and announces
## the end, so damage and analytics fire once.
func _tick_storm(delta: float) -> void:
	if storm_time_left <= 0.0:
		return
	storm_time_left = maxf(0.0, storm_time_left - delta)
	if _storm_rain != null:
		var camera: Camera2D = get_viewport().get_camera_2d()
		if camera != null:
			_storm_rain.global_position = camera.global_position \
					+ Vector2(0.0, -620.0)
	if storm_time_left <= 0.0:
		if NetworkManager.is_client:
			_apply_storm_visual()
		else:
			storm_time_left = 0.001
			_end_storm()
		return
	if NetworkManager.is_client or match_finished:
		return
	_storm_strike_timer -= delta
	if _storm_strike_timer <= 0.0:
		_storm_strike_timer = STORM_STRIKE_INTERVAL
		_schedule_lightning_strike()


## Grey-blue storm light + rain streaks over the world layer; the
## HUD sits on its own CanvasLayer and stays readable.
func _apply_storm_visual() -> void:
	var active: bool = storm_time_left > 0.0
	if _storm_modulate == null:
		_storm_modulate = CanvasModulate.new()
		_storm_modulate.name = "StormModulate"
		add_child(_storm_modulate)
	_storm_modulate.color = Color(0.68, 0.74, 0.88) if active \
			else Color.WHITE
	if active and _storm_rain == null:
		_storm_rain = CPUParticles2D.new()
		_storm_rain.name = "StormRain"
		_storm_rain.z_index = 11
		_storm_rain.amount = 320
		_storm_rain.texture = preload(
				"res://sprites/effects/rain_streak.png")
		_storm_rain.lifetime = 0.75
		_storm_rain.local_coords = false
		_storm_rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		_storm_rain.emission_rect_extents = Vector2(1150.0, 30.0)
		_storm_rain.direction = Vector2(-0.22, 1.0)
		_storm_rain.spread = 4.0
		_storm_rain.initial_velocity_min = 1350.0
		_storm_rain.initial_velocity_max = 1650.0
		_storm_rain.scale_amount_min = 0.8
		_storm_rain.scale_amount_max = 1.3
		_storm_rain.color = Color(0.85, 0.92, 1.0, 0.75)
		add_child(_storm_rain)
	elif not active and _storm_rain != null:
		_storm_rain.queue_free()
		_storm_rain = null


## Pick where the next bolt lands: usually around a living hero
## (the horde chasing him is the real target), sometimes straight
## onto a zombie pack near a hero. Never dead-centre on the hero:
## the ring is a threat to dodge, not a guaranteed hit.
func _lightning_target() -> Vector2:
	var heroes: Array = _alive_players()
	if heroes.is_empty():
		return Vector2.ZERO
	var hero: GamePlayer = heroes[randi() % heroes.size()]
	if randf() < 0.45:
		var pack: Array[Vector2] = []
		for node: Node in entities.get_children():
			if node is GameZombie and not (node as GameZombie).dead \
					and not (node as GameZombie).is_caravan \
					and hero.global_position.distance_to(
							(node as GameZombie).global_position) <= 950.0:
				pack.append((node as GameZombie).global_position)
		if not pack.is_empty():
			return pack[randi() % pack.size()] \
					+ Vector2(randf_range(-60.0, 60.0),
							randf_range(-60.0, 60.0))
	var angle: float = randf() * TAU
	return hero.global_position \
			+ Vector2.RIGHT.rotated(angle) * randf_range(130.0, 430.0)


## Host/single: telegraph the ring everywhere, damage on landing.
func _schedule_lightning_strike() -> void:
	var at: Vector2 = _lightning_target()
	if at == Vector2.ZERO:
		return
	_spawn_storm_telegraph(at)
	if NetworkManager.is_host:
		show_storm_telegraph.rpc(at, STORM_TELEGRAPH_SECONDS)


func _spawn_storm_telegraph(at: Vector2) -> GameStormStrike:
	var strike := STORM_STRIKE_SCRIPT.new() as GameStormStrike
	strike.global_position = at
	strike.configure(STORM_RADIUS, STORM_TELEGRAPH_SECONDS)
	entities.add_child(strike)
	if not NetworkManager.is_client:
		strike.struck.connect(_apply_lightning_strike)
	return strike


@rpc("authority", "call_remote", "reliable")
func show_storm_telegraph(at: Vector2, telegraph_seconds: float) -> void:
	if not NetworkManager.is_client:
		return
	var strike := STORM_STRIKE_SCRIPT.new() as GameStormStrike
	strike.global_position = at
	strike.configure(STORM_RADIUS, telegraph_seconds)
	entities.add_child(strike)


## Host/single, the bolt lands: zombies inside die (the caravan
## is exempt -- lightning must not hand out free loot), heroes
## inside take STORM_HERO_DAMAGE through the normal damage path
## (armor, shield and dash i-frames all apply). Kill credit goes
## to the nearest hero: he baited the ring there.
func _apply_lightning_strike(at: Vector2) -> void:
	if NetworkManager.is_client:
		return
	var nearest: GamePlayer = null
	var nearest_dist: float = INF
	for player: GamePlayer in _alive_players():
		var dist: float = player.global_position.distance_to(at)
		if dist < nearest_dist:
			nearest_dist = dist
			nearest = player
	var damage: float = storm_zombie_damage(wave_number)
	for node: Node in entities.get_children():
		if node is GameZombie and not (node as GameZombie).dead:
			var zombie := node as GameZombie
			if zombie.is_caravan:
				continue
			if zombie.global_position.distance_to(at) > STORM_RADIUS:
				continue
			if nearest != null:
				zombie.last_attacker_id = int(nearest.peer_id)
			zombie.take_damage(damage, at, 380.0)
			if zombie.dead:
				_note_storm_kill()
	for player: GamePlayer in _alive_players():
		if player.global_position.distance_to(at) <= STORM_RADIUS:
			player.take_damage(STORM_HERO_DAMAGE, at, 300.0)


## Lightning kills feed the Thunder Lord secret; the discovery
## lands in the collection the moment the threshold is crossed,
## mid-storm, with the usual celebration.
func _note_storm_kill() -> void:
	if storm_time_left <= 0.0 or is_battle_royale_mode():
		return
	_storm_kills += 1
	if not storm_secret_reached(_storm_kills) \
			or GameState.secret_found("thunder_lord"):
		return
	var first_time: bool = GameState.mark_secret_found("thunder_lord")
	Analytics.track("match_event", {"event": "secret_thunder_lord",
			"outcome": "found", "wave": wave_number,
			"mode": "classic",
			"map": NetworkManager.map_name.to_lower(),
			"first_time": first_time})
	UISoundManager.play_ui_sound("caravan_jingle.wav")
	if not match_finished:
		match_status = "NEW SECRET FOUND!"



## Supply drop (roadmap layer 2, fifth random match event): waves
## 11/29/38/47/56... -- never boss (%5), caravan (%3==1), eclipse
## (%6==0), unstable-portal (%9==8) or storm (%9==5) waves, never
## BR. A crate parachutes down 520-820 px from a living hero: far
## enough to be a race through the horde, near enough to win it.
## Pure cadence/reward math, unit-tested.
static func wave_has_supply_drop(wave: int, battle_royale: bool) -> bool:
	if battle_royale:
		return false
	return wave >= 11 and wave % 9 == 2 and wave % 5 != 0


static func supply_drop_coins(wave: int) -> int:
	return 40 + wave * 2


## First to the Crate secret: claim within the gold window after
## landing. Pure, unit-tested.
static func supply_secret_reached(seconds_since_landing: float) -> bool:
	return seconds_since_landing >= 0.0 \
			and seconds_since_landing <= GameSupplyDrop.SECRET_WINDOW_SECONDS


func _start_supply_drop() -> void:
	if NetworkManager.is_client:
		return
	if _supply_drop != null and is_instance_valid(_supply_drop):
		return
	var heroes: Array = _alive_players()
	if heroes.is_empty():
		return
	var hero: GamePlayer = heroes[randi() % heroes.size()]
	var angle: float = randf() * TAU
	var at: Vector2 = hero.global_position \
			+ Vector2.RIGHT.rotated(angle) * randf_range(520.0, 820.0)
	_spawn_supply_drop(at)
	if NetworkManager.is_host:
		show_supply_drop.rpc(at, SUPPLY_DROP_WAIT_SECONDS)
	match_status = "Supply drop! Race to the crate!"
	UISoundManager.play_ui_sound("caravan_jingle.wav")
	Analytics.track("match_event", {"event": "supply_drop",
			"outcome": "started", "wave": wave_number,
			"mode": "classic",
			"map": NetworkManager.map_name.to_lower()})


func _spawn_supply_drop(at: Vector2) -> GameSupplyDrop:
	var crate := SUPPLY_DROP_SCRIPT.new() as GameSupplyDrop
	crate.name = "SupplyDrop"
	crate.global_position = at
	crate.configure(SUPPLY_DROP_WAIT_SECONDS)
	entities.add_child(crate)
	_supply_drop = crate
	return crate


@rpc("authority", "call_remote", "reliable")
func show_supply_drop(at: Vector2, wait_seconds: float) -> void:
	if not NetworkManager.is_client:
		return
	if _supply_drop != null and is_instance_valid(_supply_drop):
		return
	var crate := SUPPLY_DROP_SCRIPT.new() as GameSupplyDrop
	crate.name = "SupplyDrop"
	crate.global_position = at
	crate.configure(wait_seconds)
	entities.add_child(crate)
	_supply_drop = crate


@rpc("authority", "call_remote", "reliable")
func hide_supply_drop() -> void:
	if _supply_drop != null and is_instance_valid(_supply_drop):
		_supply_drop.queue_free()
	_supply_drop = null


## Host/single: claim when a living hero reaches the landed crate,
## expiry when its timer arc closes. Clients only watch.
func _tick_supply_drop(_delta: float) -> void:
	if _supply_drop == null or not is_instance_valid(_supply_drop):
		_supply_drop = null
		return
	if NetworkManager.is_client or match_finished:
		return
	if _supply_drop.landed:
		for player: GamePlayer in _alive_players():
			if player.global_position.distance_to(
					_supply_drop.global_position) <= SUPPLY_DROP_CLAIM_RADIUS:
				_claim_supply_drop(player)
				return
	if _supply_drop.time_left() <= 0.0:
		var at: Vector2 = _supply_drop.global_position
		hide_supply_drop()
		if NetworkManager.is_host:
			hide_supply_drop.rpc()
		match_status = "The supply crate is gone!"
		Analytics.track("match_event", {"event": "supply_drop",
				"outcome": "escaped", "wave": wave_number,
				"mode": "classic",
				"map": NetworkManager.map_name.to_lower()})


func _claim_supply_drop(player: GamePlayer) -> void:
	var at: Vector2 = _supply_drop.global_position
	var seconds_since_landing: float = _supply_drop.age() \
			- GameSupplyDrop.FALL_SECONDS
	hide_supply_drop()
	if NetworkManager.is_host:
		hide_supply_drop.rpc()
	var parts: Array[int] = split_coin_reward(supply_drop_coins(wave_number))
	for i: int in parts.size():
		var angle: float = TAU * float(i) / float(maxi(parts.size(), 1))
		spawn_pickup("coin", parts[i],
				at + Vector2.RIGHT.rotated(angle) * 42.0,
				Vector2.ZERO, "", COIN_DROP_LIFETIME)
	spawn_pickup("medkit", 1, at + Vector2(0.0, -64.0),
			Vector2.ZERO, "", SUPPLY_DROP_LIFETIME)
	_drop_ammo_pack(at + Vector2(0.0, 64.0), SUPPLY_DROP_LIFETIME, player)
	match_status = "Supply crate opened! Grab the loot!"
	UISoundManager.play_ui_sound("chest_open.wav")
	Analytics.track("match_event", {"event": "supply_drop",
			"outcome": "caught", "wave": wave_number,
			"mode": "classic",
			"map": NetworkManager.map_name.to_lower()})
	if supply_secret_reached(seconds_since_landing):
		_note_first_to_crate()


## Earthquake (roadmap layer 2, sixth random match event): waves
## 21/39/57/75... -- never boss (%5), caravan (%3==1), eclipse
## (%6==0), unstable-portal (%9==8), storm (%9==5) or supply-drop
## (%9==2) waves, never BR. For QUAKE_SECONDS the ground splits
## along a telegraphed band every QUAKE_CRACK_INTERVAL seconds
## near the action: normal zombies on the line die, elites and
## the boss take a chunk, heroes on the line take
## QUAKE_HERO_DAMAGE. The horde chases the hero in a stream, so
## the play is to stand beside the band and let the stream cross
## it. Pure cadence/damage/geometry math, unit-tested.
static func wave_has_quake(wave: int, battle_royale: bool) -> bool:
	if battle_royale:
		return false
	return wave >= 21 and wave % 9 == 3 and wave % 5 != 0 \
			and wave % 6 != 0


## Crack damage scales with the wave so a rupture always fells a
## normal zombie of that wave, while elites and the boss only
## lose a chunk.
static func quake_zombie_damage(wave: int) -> float:
	return wave_zombie_hp(wave) * 1.05


## Rift Child secret threshold. Pure, unit-tested.
static func quake_secret_reached(kills_in_quake: int) -> bool:
	return kills_in_quake >= QUAKE_SECRET_KILLS


## Distance from a point to the crack segment (centre + angle +
## length): the band test every rupture applies.
static func quake_band_distance(point: Vector2, centre: Vector2,
		angle: float, length: float) -> float:
	var dir := Vector2.RIGHT.rotated(angle)
	var rel: Vector2 = point - centre
	var along: float = clampf(rel.dot(dir),
			-length * 0.5, length * 0.5)
	return (rel - dir * along).length()


func _start_quake() -> void:
	if quake_time_left > 0.0:
		return
	_quake_kills = 0
	_quake_crack_timer = 1.4
	quake_time_left = QUAKE_SECONDS
	match_status = "Earthquake! Step off the crack!"
	UISoundManager.play_ui_sound("quake_start.wav")
	Analytics.track("match_event", {"event": "quake",
			"outcome": "started", "wave": wave_number,
			"mode": "classic",
			"map": NetworkManager.map_name.to_lower()})


func _end_quake() -> void:
	if quake_time_left <= 0.0:
		return
	quake_time_left = 0.0
	if not match_finished:
		match_status = "The ground is still again!"
	Analytics.track("match_event", {"event": "quake",
			"outcome": "ended", "wave": wave_number,
			"mode": "classic",
			"map": NetworkManager.map_name.to_lower()})


## Every peer ticks its own copy down (host state sync corrects
## clients 5x/s); only host/single schedules cracks and announces
## the end, so damage and analytics fire once.
func _tick_quake(delta: float) -> void:
	if quake_time_left <= 0.0:
		return
	quake_time_left = maxf(0.0, quake_time_left - delta)
	if quake_time_left <= 0.0:
		if not NetworkManager.is_client:
			quake_time_left = 0.001
			_end_quake()
		return
	if NetworkManager.is_client or match_finished:
		return
	_quake_crack_timer -= delta
	if _quake_crack_timer <= 0.0:
		_quake_crack_timer = QUAKE_CRACK_INTERVAL
		_schedule_quake_crack()


## Pick where the next crack opens: centred near a living hero
## (offset so standing still is a choice, not a guaranteed hit)
## at a random angle, so the chasing stream crosses the band.
func _quake_crack_placement() -> Array:
	var heroes: Array = _alive_players()
	if heroes.is_empty():
		return []
	var hero: GamePlayer = heroes[randi() % heroes.size()]
	var angle: float = randf() * TAU
	var side := Vector2.RIGHT.rotated(angle + PI * 0.5)
	var centre: Vector2 = hero.global_position \
			+ side * randf_range(-240.0, 240.0) \
			+ Vector2.RIGHT.rotated(angle) \
			* randf_range(-160.0, 160.0)
	return [centre, angle]


## Host/single: telegraph the band everywhere, damage on rupture.
func _schedule_quake_crack() -> void:
	var placement: Array = _quake_crack_placement()
	if placement.is_empty():
		return
	var centre: Vector2 = placement[0]
	var angle: float = placement[1]
	_spawn_quake_crack(centre, angle)
	if NetworkManager.is_host:
		show_quake_crack.rpc(centre, angle,
				QUAKE_TELEGRAPH_SECONDS)


func _spawn_quake_crack(centre: Vector2,
		angle: float) -> GameQuakeCrack:
	var crack := QUAKE_CRACK_SCRIPT.new() as GameQuakeCrack
	crack.global_position = centre
	crack.rotation = angle
	crack.configure(QUAKE_LENGTH, QUAKE_HALF_WIDTH,
			QUAKE_TELEGRAPH_SECONDS)
	entities.add_child(crack)
	if not NetworkManager.is_client:
		crack.ruptured.connect(_apply_quake_rupture)
	return crack


@rpc("authority", "call_remote", "reliable")
func show_quake_crack(centre: Vector2, angle: float,
		telegraph_seconds: float) -> void:
	if not NetworkManager.is_client:
		return
	var crack := QUAKE_CRACK_SCRIPT.new() as GameQuakeCrack
	crack.global_position = centre
	crack.rotation = angle
	crack.configure(QUAKE_LENGTH, QUAKE_HALF_WIDTH,
			telegraph_seconds)
	entities.add_child(crack)


## Host/single, the ground splits: zombies on the band die (the
## caravan is exempt -- the earth must not hand out free loot),
## heroes on the band take QUAKE_HERO_DAMAGE through the normal
## damage path (armor, shield and dash i-frames all apply). Kill
## credit goes to the nearest hero: he baited the stream there.
func _apply_quake_rupture(centre: Vector2, angle: float) -> void:
	if NetworkManager.is_client:
		return
	var nearest: GamePlayer = null
	var nearest_dist: float = INF
	for player: GamePlayer in _alive_players():
		var dist: float = player.global_position.distance_to(centre)
		if dist < nearest_dist:
			nearest_dist = dist
			nearest = player
	var damage: float = quake_zombie_damage(wave_number)
	for node: Node in entities.get_children():
		if node is GameZombie and not (node as GameZombie).dead:
			var zombie := node as GameZombie
			if zombie.is_caravan:
				continue
			if quake_band_distance(zombie.global_position,
					centre, angle, QUAKE_LENGTH) > QUAKE_HALF_WIDTH:
				continue
			if nearest != null:
				zombie.last_attacker_id = int(nearest.peer_id)
			zombie.take_damage(damage, centre, 420.0)
			if zombie.dead:
				_note_quake_kill()
	for player: GamePlayer in _alive_players():
		if quake_band_distance(player.global_position,
				centre, angle, QUAKE_LENGTH) <= QUAKE_HALF_WIDTH:
			player.take_damage(QUAKE_HERO_DAMAGE, centre, 340.0)


## Crack kills feed the Rift Child secret; the discovery lands in
## the collection the moment the threshold is crossed, mid-quake,
## with the usual celebration.
func _note_quake_kill() -> void:
	if quake_time_left <= 0.0 or is_battle_royale_mode():
		return
	_quake_kills += 1
	if not quake_secret_reached(_quake_kills) \
			or GameState.secret_found("rift_child"):
		return
	var first_time: bool = GameState.mark_secret_found("rift_child")
	Analytics.track("match_event", {"event": "secret_rift_child",
			"outcome": "found", "wave": wave_number,
			"mode": "classic",
			"map": NetworkManager.map_name.to_lower(),
			"first_time": first_time})
	UISoundManager.play_ui_sound("caravan_jingle.wav")
	if not match_finished:
		match_status = "NEW SECRET FOUND!"


## Windstorm (roadmap layer 2, seventh random match event):
## waves 27/33/51/63/69... -- the free residues left by boss
## (%5), caravan (%3==1), eclipse (%6==0), portals/storm/
## supply/quake (%9==8/5/2/3), never BR. Every gust cycle the
## arrows telegraph a direction, then the wind shoves heroes
## and zombies that way (elites less, boss least, caravan
## exempt). Ride the push across the arena and shoot the pack
## as it slides; dashing against it still works. Pure cadence/
## push math, unit-tested.
static func wave_has_wind(wave: int, battle_royale: bool) -> bool:
	if battle_royale:
		return false
	return wave >= 27 and wave % 5 != 0 \
			and (wave % 18 == 9 or wave % 18 == 15)


## Gust push speed by body: the pack slides hardest, heroes
## ride it, elites and the boss barely budge.
static func wind_push_speed(is_hero: bool, is_boss: bool,
		is_elite: bool) -> float:
	if is_hero:
		return WIND_HERO_PUSH
	if is_boss:
		return 90.0
	if is_elite:
		return 170.0
	return WIND_ZOMBIE_PUSH


## Wind Rider secret threshold. Pure, unit-tested.
static func wind_secret_reached(kills_in_gusts: int) -> bool:
	return kills_in_gusts >= WIND_SECRET_KILLS


func _start_wind() -> void:
	if wind_time_left > 0.0:
		return
	_wind_kills = 0
	_wind_phase = 0
	_wind_phase_timer = 1.2
	wind_time_left = WIND_SECONDS
	match_status = "Windstorm! Ride the gusts!"
	UISoundManager.play_ui_sound("wind_start.wav")
	Analytics.track("match_event", {"event": "wind",
			"outcome": "started", "wave": wave_number,
			"mode": "classic",
			"map": NetworkManager.map_name.to_lower()})


func _end_wind() -> void:
	if wind_time_left <= 0.0:
		return
	wind_time_left = 0.0
	_wind_phase = 0
	if not match_finished:
		match_status = "The wind died down!"
	Analytics.track("match_event", {"event": "wind",
			"outcome": "ended", "wave": wave_number,
			"mode": "classic",
			"map": NetworkManager.map_name.to_lower()})


## Every peer ticks its own timer copy down (host state sync
## corrects clients 5x/s); only host/single runs the gust
## phases, the push and the analytics, so they fire once.
func _tick_wind(delta: float) -> void:
	if wind_time_left <= 0.0:
		return
	wind_time_left = maxf(0.0, wind_time_left - delta)
	if wind_time_left <= 0.0:
		if not NetworkManager.is_client:
			wind_time_left = 0.001
			_end_wind()
		return
	if NetworkManager.is_client or match_finished:
		return
	_wind_phase_timer -= delta
	if _wind_phase == 2:
		_apply_wind_push(delta)
	if _wind_phase_timer > 0.0:
		return
	match _wind_phase:
		0:
			_begin_wind_telegraph()
		1:
			_wind_phase = 2
			_wind_phase_timer = WIND_GUST_SECONDS
			_wind_hero_push_timer = 0.0
		2:
			_wind_phase = 0
			_wind_phase_timer = WIND_GUST_INTERVAL \
					- WIND_TELEGRAPH_SECONDS - WIND_GUST_SECONDS


## Pick a gust direction, show the arrows everywhere.
func _begin_wind_telegraph() -> void:
	_wind_phase = 1
	_wind_phase_timer = WIND_TELEGRAPH_SECONDS
	_wind_dir = Vector2.RIGHT.rotated(randf() * TAU)
	var centre: Vector2 = _wind_centre()
	_spawn_wind_gust(centre, _wind_dir.angle())
	UISoundManager.play_ui_sound("wind_gust.wav")
	if NetworkManager.is_host:
		show_wind_gust.rpc(centre, _wind_dir.angle())


func _wind_centre() -> Vector2:
	var heroes: Array = _alive_players()
	if heroes.is_empty():
		return Vector2.ZERO
	return (heroes[0] as GamePlayer).global_position


func _spawn_wind_gust(centre: Vector2,
		angle: float) -> GameWindGust:
	var gust := WIND_GUST_SCRIPT.new() as GameWindGust
	gust.global_position = centre
	gust.rotation = angle
	gust.configure(WIND_TELEGRAPH_SECONDS, WIND_GUST_SECONDS)
	entities.add_child(gust)
	return gust


@rpc("authority", "call_remote", "reliable")
func show_wind_gust(centre: Vector2, angle: float) -> void:
	if not NetworkManager.is_client:
		return
	_spawn_wind_gust(centre, angle)
	UISoundManager.play_ui_sound("wind_gust.wav")


## Host/single, the gust blows: zombies slide with it every
## tick (their knockback channel), heroes get a fresh shove
## four times a second (apply_knockback reaches the owning
## peer). The caravan holds its course -- no free loot rides.
func _apply_wind_push(delta: float) -> void:
	for node: Node in entities.get_children():
		if node is GameZombie and not (node as GameZombie).dead:
			var zombie := node as GameZombie
			if zombie.is_caravan:
				continue
			var elite: bool = zombie.is_exploder \
					or zombie.is_shieldbearer \
					or zombie.is_splitter or zombie.is_charger or zombie.is_mender \
					or zombie.is_burrower or zombie.is_leaper or zombie.is_hooker or zombie.is_blinker or zombie.is_thief or zombie.is_planter or zombie.is_freezer or zombie.is_lobber or zombie.is_shocker or zombie.is_vortex or zombie.is_ember
			zombie.knockback_velocity = _wind_dir \
					* wind_push_speed(false, zombie.is_boss, elite)
	_wind_hero_push_timer -= delta
	if _wind_hero_push_timer > 0.0:
		return
	_wind_hero_push_timer = 0.25
	for player: GamePlayer in _alive_players():
		player.apply_knockback(_wind_dir \
				* wind_push_speed(true, false, false))


## Kills landed while a gust is blowing feed the Wind Rider
## secret; the discovery lands mid-storm with the usual
## celebration.
func _note_wind_kill() -> void:
	if wind_time_left <= 0.0 or _wind_phase != 2 \
			or is_battle_royale_mode():
		return
	_wind_kills += 1
	if not wind_secret_reached(_wind_kills) \
			or GameState.secret_found("wind_rider"):
		return
	var first_time: bool = GameState.mark_secret_found("wind_rider")
	Analytics.track("match_event", {"event": "secret_wind_rider",
			"outcome": "found", "wave": wave_number,
			"mode": "classic",
			"map": NetworkManager.map_name.to_lower(),
			"first_time": first_time})
	UISoundManager.play_ui_sound("caravan_jingle.wav")
	if not match_finished:
		match_status = "NEW SECRET FOUND!"


## Eighth secret, Silenced Mender: kill the mender mid-channel.
func note_mender_silenced() -> void:
	if is_battle_royale_mode() or GameState.secret_found("silenced_mender"):
		return
	var first_time: bool = GameState.mark_secret_found("silenced_mender")
	Analytics.track("match_event", {"event": "secret_silenced_mender",
			"outcome": "found", "wave": wave_number,
			"mode": "classic",
			"map": NetworkManager.map_name.to_lower(),
			"first_time": first_time})
	UISoundManager.play_ui_sound("caravan_jingle.wav")
	if not match_finished:
		match_status = "NEW SECRET FOUND!"


## Ninth secret, Mole Whacker: kill the burrower within 1.5 s
## of it erupting -- wound it before the dive, finish it on exit.
func note_burrower_whacked() -> void:
	if is_battle_royale_mode() or GameState.secret_found("mole_whacker"):
		return
	var first_time: bool = GameState.mark_secret_found("mole_whacker")
	Analytics.track("match_event", {"event": "secret_mole_whacker",
			"outcome": "found", "wave": wave_number,
			"mode": "classic",
			"map": NetworkManager.map_name.to_lower(),
			"first_time": first_time})
	UISoundManager.play_ui_sound("caravan_jingle.wav")
	if not match_finished:
		match_status = "NEW SECRET FOUND!"


## Tenth secret, First to the Crate: grab the supply crate inside
## its gold 6-second window after landing.
func _note_first_to_crate() -> void:
	if is_battle_royale_mode() or GameState.secret_found("first_to_crate"):
		return
	var first_time: bool = GameState.mark_secret_found("first_to_crate")
	Analytics.track("match_event", {"event": "secret_first_to_crate",
			"outcome": "found", "wave": wave_number,
			"mode": "classic",
			"map": NetworkManager.map_name.to_lower(),
			"first_time": first_time})
	UISoundManager.play_ui_sound("caravan_jingle.wav")
	if not match_finished:
		match_status = "NEW SECRET FOUND!"


## Eleventh secret, Anti-Air: kill the leaper mid-flight.
func note_leaper_shot_down() -> void:
	if is_battle_royale_mode() or GameState.secret_found("anti_air"):
		return
	var first_time: bool = GameState.mark_secret_found("anti_air")
	Analytics.track("match_event", {"event": "secret_anti_air",
			"outcome": "found", "wave": wave_number,
			"mode": "classic",
			"map": NetworkManager.map_name.to_lower(),
			"first_time": first_time})
	UISoundManager.play_ui_sound("caravan_jingle.wav")
	if not match_finished:
		match_status = "NEW SECRET FOUND!"


## Thirteenth secret, Cut the Line: kill the hooker mid-reel,
## while its chain is dragging the hero into the pack.
func note_hooker_cut() -> void:
	if is_battle_royale_mode() or GameState.secret_found("cut_the_line"):
		return
	var first_time: bool = GameState.mark_secret_found("cut_the_line")
	Analytics.track("match_event", {"event": "secret_cut_the_line",
			"outcome": "found", "wave": wave_number,
			"mode": "classic",
			"map": NetworkManager.map_name.to_lower(),
			"first_time": first_time})
	UISoundManager.play_ui_sound("caravan_jingle.wav")
	if not match_finished:
		match_status = "NEW SECRET FOUND!"


## Fifteenth secret, Doorstep: kill the blinker inside the short
## window right after it appears in its portal ring.
func note_blinker_doorstep() -> void:
	if is_battle_royale_mode() or GameState.secret_found("doorstep"):
		return
	var first_time: bool = GameState.mark_secret_found("doorstep")
	Analytics.track("match_event", {"event": "secret_doorstep",
			"outcome": "found", "wave": wave_number,
			"mode": "classic",
			"map": NetworkManager.map_name.to_lower(),
			"first_time": first_time})
	UISoundManager.play_ui_sound("caravan_jingle.wav")
	if not match_finished:
		match_status = "NEW SECRET FOUND!"


## Twelfth secret, Sudden Guest: kills landed inside the short
## window after a portal exit, during one unstable-portals event.
func _note_portal_kill() -> void:
	if unstable_portals_time_left <= 0.0 \
			or _portal_exit_window_left <= 0.0 \
			or is_battle_royale_mode():
		return
	_portal_secret_kills += 1
	if not portal_secret_reached(_portal_secret_kills) \
			or GameState.secret_found("sudden_guest"):
		return
	var first_time: bool = GameState.mark_secret_found("sudden_guest")
	Analytics.track("match_event", {"event": "secret_sudden_guest",
			"outcome": "found", "wave": wave_number,
			"mode": "classic",
			"map": NetworkManager.map_name.to_lower(),
			"first_time": first_time})
	UISoundManager.play_ui_sound("caravan_jingle.wav")
	if not match_finished:
		match_status = "NEW SECRET FOUND!"


## Scrambled exit: random safe ground in the ring around the exit
## end, preferring spots away from zombies; the plain exit is the
## last resort so a teleport never fails or lands in a wall.
func _scrambled_portal_arrival(exit_pos: Vector2,
		player: GamePlayer) -> Vector2:
	var best: Vector2 = exit_pos
	var best_threat: float = -1.0
	for attempt: int in range(28):
		var angle: float = randf() * TAU
		var radius: float = randf_range(UNSTABLE_EXIT_MIN, UNSTABLE_EXIT_MAX)
		var candidate: Vector2 = exit_pos + Vector2.from_angle(angle) * radius
		if not _is_spawn_area_clear(candidate):
			continue
		var threat: float = _nearest_threat_distance(candidate, player)
		if threat >= 220.0:
			return candidate
		if threat > best_threat:
			best_threat = threat
			best = candidate
	return best


## Secret boss (roadmap layer 2, first secret): open EVERY chest
## on the map by wave 6 of a classic run and the Chest Keeper --
## a golden boss guarding the loot -- wakes up and hunts you.
## The chest counter status teases it ("something stirs") so the
## chase is discoverable, not wiki-only. Pure trigger, unit-tested.
const SECRET_BOSS_LATEST_WAVE: int = 6


static func secret_boss_trigger(opened: int, total: int, wave: int,
		battle_royale: bool, opening: bool, tutorial: bool,
		already_spawned: bool) -> bool:
	if battle_royale or opening or tutorial or already_spawned:
		return false
	if total < 3 or opened < total:
		return false
	return wave <= SECRET_BOSS_LATEST_WAVE


static func secret_boss_hp(wave: int) -> float:
	# A real boss wall, scaled to an early-wave hero who just looted
	# every chest (so they hold real weapons, not the starter pistol).
	return 380.0 + float(maxi(wave, 1)) * 25.0


func _spawn_secret_boss() -> void:
	_secret_boss_spawned = true
	var zombie_id: String = "secret_boss_wave%d" % wave_number
	if _find_zombie(zombie_id) != null:
		return
	var at: Vector2 = _wave_spawn_position()
	var hp: float = secret_boss_hp(wave_number)
	var damage: float = boss_bat_damage(maxi(wave_number, 4))
	entities.add_child(_make_wave_zombie(zombie_id, at, hp,
			boss_speed(), false, damage, true, false, false,
			false, false, true), true)
	if NetworkManager.is_host:
		_configure_synchronizers_for_entity(_find_zombie(zombie_id))
		sync_wave_zombie.rpc(zombie_id, at, hp, boss_speed(), false,
				damage, true, false, false, false, false, true)
	match_status = "The Chest Keeper awakens!"
	UISoundManager.play_ui_sound("caravan_jingle.wav")
	Analytics.track("match_event", {"event": "secret_boss",
		"outcome": "started", "wave": wave_number,
		"mode": "classic",
		"map": NetworkManager.map_name.to_lower()})


## The boss joins the wave on top of the normal quota; the wave
## cannot clear while it lives (see _tick_waves).
func _spawn_boss() -> void:
	Analytics.track("boss_reached", {"wave": wave_number,
		"mode": "battle_royale" if is_battle_royale_mode() else "classic",
		"map": NetworkManager.map_name.to_lower()})
	var zombie_id: String = "boss_wave%d" % wave_number
	var at: Vector2 = _wave_spawn_position()
	var hp: float = boss_hp(wave_number, is_battle_royale_mode())
	var damage: float = boss_bat_damage(wave_number)
	var boss: GameZombie = _make_wave_zombie(zombie_id, at, hp,
			boss_speed(), false, damage, true)
	if adaptive_horde.has_habits():
		boss.is_adaptive = true
		boss.adaptive_lead = adaptive_horde.dash_lead()
		boss.adaptive_habitual_velocity = \
				adaptive_horde.habitual_velocity()
		boss.adaptive_strafe = adaptive_horde.strafe_pattern()
	entities.add_child(boss, true)
	if NetworkManager.is_host:
		_configure_synchronizers_for_entity(_find_zombie(zombie_id))
		sync_wave_zombie.rpc(zombie_id, at, hp, boss_speed(), false,
				damage, true)


func _finish_match(won: bool, reason: String, winner_id: int = -1) -> void:
	if match_finished:
		return
	match_finished = true
	_save_adaptive_habits()
	match_winner_id = winner_id
	var match_end_props: Dictionary = {
		"won": won if winner_id <= 0 else winner_id == (1 if NetworkManager.is_single else NetworkManager.get_local_player_id()),
		"reason": Analytics.slugify(reason),
		"mode": "battle_royale" if is_battle_royale_mode() else "classic",
		"map": NetworkManager.map_name.to_lower(),
		"wave": wave_number,
		"kills": zombies_defeated,
		"duration_s": int(match_elapsed),
		"opening": opening_action_active,
		"tutorial": tutorial_active,
	}
	if _fps_sample_count > 0:
		var fps_avg: float = _fps_sample_sum / _fps_sample_count
		match_end_props["fps_avg"] = int(roundf(fps_avg))
		match_end_props["fps_bucket"] = Analytics.fps_bucket(fps_avg)
	Analytics.track("match_end", match_end_props)
	Analytics.set_context(
		"battle_royale" if is_battle_royale_mode() else "classic",
		NetworkManager.map_name.to_lower(), wave_number, "match_end")
	var local_id: int = 1 if NetworkManager.is_single else NetworkManager.get_local_player_id()
	var local_won: bool = won
	if winner_id > 0:
		local_won = winner_id == local_id
	if NetworkManager.is_single:
		# Advance the onboarding chain only for the staged match:
		# the ring test or the safe tutorial.
		var stage: int = GameState.launch_stage()
		if (stage == GameState.STAGE_RING and opening_action_active) \
				or (stage == GameState.STAGE_TUTORIAL and tutorial_active):
			GameState.advance_onboarding(local_won)
		if local_won:
			var death_panel: Node = get_node_or_null("UI/DeathPanel")
			if death_panel != null and death_panel.has_method("show_victory"):
				death_panel.call("show_victory", reason)
	if NetworkManager.is_single and not _progress_saved:
		_progress_saved = true
		GameState.record_match(local_won)
		if not is_battle_royale_mode():
			_classic_new_record = GameState.record_classic_run(
				wave_number, zombies_defeated, int(match_elapsed))
		else:
			_br_new_record = GameState.record_br_run(
				zombies_defeated, int(match_elapsed))
		if not GameState.daily_active_mutator.is_empty():
			var mutator: Dictionary = GameState.daily_mutator_by_id(
					GameState.daily_active_mutator)
			GameState.record_daily_run(wave_number)
			Analytics.track("daily_run", {
				"mutator": GameState.daily_active_mutator,
				"wave": wave_number,
				"target_wave": int(mutator.get("target_wave", 0)),
				"reached": wave_number >= int(mutator.get("target_wave", 0)),
				"daily_streak": GameState.daily_streak,
				"daily_streak_best": GameState.daily_streak_best,
			})
			GameState.clear_daily_challenge()
	_bank_match_coins()
	for pair: PortalPair in _portal_pairs.values():
		pair._set_open(false)
	if winner_id == 0:
		match_status = "DRAW — " + reason
	else:
		match_status = ("VICTORY — " if local_won else "DEFEAT — ") + reason


func get_match_time_text() -> String:
	# Classic shows how long you have survived; BR counts down.
	var total_seconds: int = maxi(0, int(match_elapsed)) \
		if not is_battle_royale_mode() else maxi(0, ceili(match_time_left))
	return "%02d:%02d" % [total_seconds / 60, total_seconds % 60]


## Dynamic wave announcements carry numbers, so exact-match tr()
## misses them; translate the pattern and refill the numbers.
static func translate_match_status(status: String) -> String:
	if status.begins_with("Chests opened: ") \
			and status.ends_with(" — something stirs…"):
		var chest_parts: PackedStringArray = status.trim_prefix(
				"Chests opened: ").trim_suffix(
				" — something stirs…").split("/")
		if chest_parts.size() == 2:
			return TranslationServer.translate(
					"Chests opened: %d/%d — something stirs…") \
					% [int(chest_parts[0]), int(chest_parts[1])]
	if status.begins_with("BOSS! Wave ") \
			and status.ends_with(" — dodge the stones!"):
		return TranslationServer.translate(
				"BOSS! Wave %d — dodge the stones!") \
				% int(status.trim_prefix("BOSS! Wave ")
					.trim_suffix(" — dodge the stones!"))
	if status.begins_with("Wave ") and status.ends_with(" cleared — supply dropped!"):
		return TranslationServer.translate(
				"Wave %d cleared — supply dropped!") \
				% int(status.trim_prefix("Wave ")
						.trim_suffix(" cleared — supply dropped!"))
	if status.begins_with("Wave ") and status.ends_with(" cleared — bonus life!"):
		return TranslationServer.translate("Wave %d cleared — bonus life!") \
			% int(status.trim_prefix("Wave ").trim_suffix(" cleared — bonus life!"))
	if status.begins_with("Wave ") and status.contains(" cleared — next wave in "):
		var parts: PackedStringArray = status.trim_prefix("Wave ").split(" cleared — next wave in ")
		if parts.size() == 2:
			return TranslationServer.translate("Wave %d cleared — next wave in %ds") \
				% [int(parts[0]), int(parts[1].trim_suffix("s"))]
	if status.begins_with("Wave ") and status.ends_with("!"):
		return TranslationServer.translate("Wave %d!") \
			% int(status.trim_prefix("Wave ").trim_suffix("!"))
	return TranslationServer.translate(status)


func get_match_status_text() -> String:
	if match_status.begins_with("VICTORY — "):
		return tr("VICTORY — ") + tr(match_status.trim_prefix("VICTORY — "))
	if match_status.begins_with("DEFEAT — "):
		return tr("DEFEAT — ") + tr(match_status.trim_prefix("DEFEAT — "))
	if match_status.begins_with("DRAW — "):
		return tr("DRAW — ") + tr(match_status.trim_prefix("DRAW — "))
	return translate_match_status(match_status)


func get_zone_text() -> String:
	# One counters line under the timer: objective progress at a glance.
	if is_battle_royale_mode():
		return tr("Alive %d • Wave %d • Koryagi %d • Zone %dm") % [
			_alive_players().size(), wave_number, _remaining_enemies(), roundi(zone_radius)]
	var local_id: int = 1 if NetworkManager.is_single else NetworkManager.get_local_player_id()
	return tr("Wave %d • Koryagi %d • Kills %d • %s") % [
		wave_number, _remaining_enemies(), zombies_defeated,
		lives_hearts(lives_left(local_id))]


## Shown on the defeat panel when the last life is spent: the run's
## score and, in single player, the saved best to beat next time.
func get_classic_defeat_text() -> String:
	var text: String = tr("Out of lives! Wave %d • Kills %d • Survived %s") % [
		wave_number, zombies_defeated, get_match_time_text()]
	if _classic_new_record:
		text += "\n" + tr("New record!")
	elif NetworkManager.is_single and GameState.classic_best_wave > 0:
		text += "\n" + tr("Best: wave %d • %d kills") % [
			GameState.classic_best_wave, GameState.classic_best_kills]
	return text


## Shown on the defeat panel after a solo Battle Royale run: the
## run's score and the saved best to beat next time.
func get_br_defeat_text() -> String:
	var survived: String = "%02d:%02d" % [int(match_elapsed) / 60,
			int(match_elapsed) % 60]
	var text: String = tr("You were eliminated! Kills %d • Survived %s") % [
			zombies_defeated, survived]
	if _br_new_record:
		text += "\n" + tr("New record!")
	elif NetworkManager.is_single and (GameState.br_best_kills > 0
			or GameState.br_best_seconds > 0):
		text += "\n" + tr("Best: %d kills • survived %s") % [
				GameState.br_best_kills,
				"%02d:%02d" % [GameState.br_best_seconds / 60,
						GameState.br_best_seconds % 60]]
	return text


func get_portal_hud_state() -> Dictionary:
	if not _portals_allowed() or match_finished or _portal_pairs.is_empty():
		return {"available": false}
	var first_pair: PortalPair = _portal_pairs.values().front() as PortalPair
	if first_pair == null:
		return {"available": false}
	var unstable: bool = unstable_portals_time_left > 0.0
	return {
		"available": true,
		"open": first_pair.is_open,
		"unstable": unstable,
		"remaining": unstable_portals_time_left if unstable
			else maxf(first_pair._remaining, 0.0),
	}


@rpc("authority", "call_remote", "unreliable")
func receive_match_state(time_left: float, radius: float, status: String, finished: bool,
		winner_id: int = -1, wave: int = 1, defeated: int = 0,
		lives: Dictionary = {}, eclipse_left: float = 0.0,
		unstable_left: float = 0.0, storm_left: float = 0.0,
		quake_left: float = 0.0,
		wind_left: float = 0.0) -> void:
	# Classic sends survival time in the time slot; BR sends time left.
	if is_battle_royale_mode():
		match_time_left = time_left
	else:
		match_elapsed = time_left
	if not lives.is_empty():
		_lives_by_player = lives.duplicate()
	zone_radius = radius
	match_status = status
	match_finished = finished
	match_winner_id = winner_id
	wave_number = wave
	zombies_defeated = defeated
	if (eclipse_left > 0.0) != (eclipse_time_left > 0.0):
		eclipse_time_left = eclipse_left
		_apply_eclipse_visual()
	else:
		eclipse_time_left = eclipse_left
	if (unstable_left > 0.0) != (unstable_portals_time_left > 0.0):
		unstable_portals_time_left = unstable_left
		_apply_unstable_portals()
	else:
		unstable_portals_time_left = unstable_left
	if (storm_left > 0.0) != (storm_time_left > 0.0):
		storm_time_left = storm_left
		_apply_storm_visual()
	else:
		storm_time_left = storm_left
	quake_time_left = quake_left
	wind_time_left = wind_left
	if finished:
		_bank_match_coins()
	if finished and winner_id > 0:
		# Status arrives from the host perspective; restate it for this client.
		var reason: String = status
		for prefix: String in ["VICTORY — ", "DEFEAT — ", "DRAW — "]:
			reason = reason.trim_prefix(prefix)
		match_status = ("VICTORY — " if winner_id == NetworkManager.get_local_player_id() else "DEFEAT — ") + reason
	if has_node("MatchOverlay"):
		$MatchOverlay.configure(zone_center, zone_radius, is_battle_royale_mode())
func _broadcast_snapshot() -> void:
	var tick: int = Time.get_ticks_msec()
	var players: Array[GamePlayer] = []
	var zombies: Array[GameZombie] = []
	var players_state: Dictionary = {}
	var zombies_state: Dictionary = {}
	for node: Node in entities.get_children():
		if not node is GamePlayer:
			continue
		var player: GamePlayer = node as GamePlayer
		players.append(player)
		var player_id: int = player.get_multiplayer_authority()
		var world_position: Vector2 = player.global_position
		players_state[str(player_id)] = {
			"x": world_position.x,
			"y": world_position.y,
			"rot": player.rotation,
			"hp": player.hp,
			"max_hp": player.max_hp,
			"coins": player.coins,
			"movement_revision": player.movement_revision,
		}
	for node: Node in get_tree().get_nodes_in_group("enemy"):
		if not node is GameZombie:
			continue
		var zombie: GameZombie = node as GameZombie
		zombies.append(zombie)
		var world_position: Vector2 = zombie.global_position
		zombies_state[str(zombie.get_instance_id())] = {
			"x": world_position.x,
			"y": world_position.y,
			"hp": zombie.hp,
			"zombie_id": zombie.zombie_id,
			"ambush": zombie.ambush_state,
		}

	var portal_states: Dictionary = _portal_states()
	var max_sync_distance_squared: float = 800.0 * 800.0
	for peer_id: int in multiplayer.get_peers():
		var viewer: GamePlayer = null
		for candidate: GamePlayer in players:
			if candidate.get_multiplayer_authority() == peer_id:
				viewer = candidate
				break
		if viewer == null:
			continue
		var visible_players: Dictionary = {}
		var visible_zombies: Dictionary = {}
		for player: GamePlayer in players:
			var player_key: String = str(player.get_multiplayer_authority())
			if viewer.global_position.distance_squared_to(player.global_position) < max_sync_distance_squared:
				visible_players[player_key] = players_state[player_key]
		for zombie: GameZombie in zombies:
			var zombie_key: String = str(zombie.get_instance_id())
			# Caravan exempt from the cull: the guide arrow must
			# point at its real position from across the map.
			if zombie.is_caravan or viewer.global_position.distance_squared_to(zombie.global_position) < max_sync_distance_squared:
				visible_zombies[zombie_key] = zombies_state[zombie_key]
		_receive_snapshot.rpc_id(peer_id, {
			"tick": tick,
			"players": visible_players,
			"zombies": visible_zombies,
			"portals": portal_states,
		})

func _find_zombie(p_zombie_id: String) -> GameZombie:
	for node: Node in get_tree().get_nodes_in_group("enemy"):
		if node is GameZombie and (node as GameZombie).zombie_id == p_zombie_id:
			return node as GameZombie
	return null


@rpc("authority", "call_remote", "unreliable_ordered")
func _receive_snapshot(snapshot: Dictionary) -> void:
	NetworkManager.push_snapshot(snapshot)
	_apply_snapshot(snapshot)


func _apply_snapshot(snapshot: Dictionary) -> void:
	sync_portal_states(snapshot.get("portals", {}) as Dictionary)
	var players_state: Dictionary = snapshot.get("players", {}) as Dictionary
	for raw_id: Variant in players_state.keys():
		var player_id: int = int(raw_id)
		var player: GamePlayer = _find_player(player_id)
		if player == null:
			continue
		var player_state: Dictionary = players_state.get(raw_id, {}) as Dictionary
		var server_position: Vector2 = Vector2(float(player_state.get("x", 0.0)), float(player_state.get("y", 0.0)))
		var movement_revision: int = int(player_state.get("movement_revision", 0))
		if movement_revision < player.movement_revision:
			continue
		var movement_changed: bool = movement_revision > player.movement_revision
		var movement_applied: bool = player.apply_movement_snapshot(movement_revision, server_position)
		if movement_changed:
			player.knockback_velocity = Vector2.ZERO
			player.network_position_q = Vector2i(NetworkManager.quantize(server_position.x), NetworkManager.quantize(server_position.y))
		if not movement_applied:
			if player_id == NetworkManager.get_local_player_id():
				if player.global_position.distance_to(server_position) > 50.0:
					player.global_position = server_position
			else:
				var trajectory: Dictionary = NetworkManager.get_trajectory_for(str(raw_id), false)
				if not trajectory.is_empty():
					var trajectory_position: Vector2 = Vector2(trajectory.get("pos", Vector2.ZERO))
					var trajectory_velocity: Vector2 = Vector2(trajectory.get("vel", Vector2.ZERO))
					player.set_trajectory(trajectory_position, trajectory_velocity)
		player.max_hp = float(player_state.get("max_hp", player.max_hp))
		player.hp = float(player_state.get("hp", player.hp))
		player.coins = int(player_state.get("coins", player.coins))

	var zombies_state: Dictionary = snapshot.get("zombies", {}) as Dictionary
	for raw_id: Variant in zombies_state.keys():
		var zombie_state: Dictionary = zombies_state.get(raw_id, {}) as Dictionary
		var zombie: GameZombie = instance_from_id(int(raw_id)) as GameZombie
		var snapshot_zombie_id: String = str(zombie_state.get("zombie_id", ""))
		if zombie == null or zombie.zombie_id != snapshot_zombie_id:
			zombie = _find_zombie(snapshot_zombie_id)
		if zombie == null:
			continue
		var trajectory: Dictionary = NetworkManager.get_trajectory_for(str(raw_id), true)
		if not trajectory.is_empty():
			var trajectory_position: Vector2 = Vector2(trajectory.get("pos", Vector2.ZERO))
			var trajectory_velocity: Vector2 = Vector2(trajectory.get("vel", Vector2.ZERO))
			zombie.set_trajectory(trajectory_position, trajectory_velocity)
		zombie.hp = float(zombie_state.get("hp", zombie.hp))
		zombie.network_health = zombie.hp
		zombie.ambush_state = int(zombie_state.get("ambush", 0))


func _configure_spawners() -> void:
	player_spawner.spawn_function = _spawn_player
	bullet_spawner.spawn_function = _spawn_bullet
	pickup_spawner.spawn_function = _spawn_pickup
	chest_spawner.spawn_function = _spawn_chest


func _configure_existing_entity_synchronizers() -> void:
	if not NetworkManager.is_host:
		return
	for entity: Node in get_tree().get_nodes_in_group("player"):
		if entity is Node2D:
			_configure_synchronizers_for_entity(entity as Node2D)
	for entity: Node in get_tree().get_nodes_in_group("enemy"):
		if entity is Node2D:
			_configure_synchronizers_for_entity(entity as Node2D)


func _configure_synchronizers_for_entity(entity: Node2D) -> void:
	if not NetworkManager.is_host or not is_instance_valid(entity):
		return
	for child: Node in entity.find_children("*", "MultiplayerSynchronizer", true, false):
		var synchronizer: MultiplayerSynchronizer = child as MultiplayerSynchronizer
		if synchronizer == null:
			continue
		if not synchronizer.has_meta("distance_filter_added"):
			synchronizer.add_visibility_filter(_make_visibility_filter(entity))
			synchronizer.visibility_update_mode = MultiplayerSynchronizer.VISIBILITY_PROCESS_IDLE
			synchronizer.set_meta("distance_filter_added", true)
		synchronizer.update_visibility()


func _make_visibility_filter(entity: Node2D) -> Callable:
	return func(peer_id: int) -> bool:
		return distance_to_peer(peer_id, entity) < 800.0


func distance_to_peer(peer_id: int, entity: Node2D) -> float:
	var peer_player: GamePlayer = _find_player(peer_id)
	if peer_player == null:
		# Пока peer не появился в сцене, разрешаем первичную репликацию.
		return 0.0
	return entity.global_position.distance_to(peer_player.global_position)


func _update_adaptive_sync_rates() -> void:
	var entities_to_sync: Array[Node] = []
	entities_to_sync.append_array(get_tree().get_nodes_in_group("player"))
	entities_to_sync.append_array(get_tree().get_nodes_in_group("enemy"))
	for entity_node: Node in entities_to_sync:
		if not entity_node is Node2D:
			continue
		var entity: Node2D = entity_node as Node2D
		var nearest_distance: float = INF
		for player_node: Node in get_tree().get_nodes_in_group("player"):
			if player_node is GamePlayer:
				var tracked_player: GamePlayer = player_node as GamePlayer
				if tracked_player.visible:
					nearest_distance = minf(nearest_distance, entity.global_position.distance_to(tracked_player.global_position))
		var interval: float = 0.5
		if nearest_distance < 200.0:
			interval = 0.05
		elif nearest_distance < 600.0:
			interval = 0.1
		for child: Node in entity.find_children("*", "MultiplayerSynchronizer", true, false):
			var synchronizer: MultiplayerSynchronizer = child as MultiplayerSynchronizer
			if synchronizer == null:
				continue
			if not synchronizer.has_meta("distance_filter_added"):
				_configure_synchronizers_for_entity(entity)
			if not is_equal_approx(synchronizer.replication_interval, interval):
				synchronizer.replication_interval = interval


func _select_and_load_map() -> void:
	if NetworkManager.is_single:
		var requested_mode: String = GameState.current_mode
		if GameState.current_level == 0 and requested_mode.is_empty():
			requested_mode = NetworkManager.game_mode
		NetworkManager.game_mode = requested_mode if requested_mode in [MODE_CLASSIC, MODE_BATTLE_ROYALE] else MODE_BATTLE_ROYALE
		NetworkManager.current_map_index = clampi(GameState.current_level - 1, 0, MapManager.maps.size() - 1)
		NetworkManager.map_name = MapManager.name_for_index(NetworkManager.current_map_index)
		NetworkManager.map_path = "res://scenes/maps/%s.tscn" % NetworkManager.map_name
	var selected_map: PackedScene = null
	if ResourceLoader.exists(NetworkManager.map_path):
		selected_map = load(NetworkManager.map_path) as PackedScene
	if selected_map == null:
		selected_map = MapManager.get_map_by_index(NetworkManager.current_map_index)
	if selected_map != null:
		map_scene = selected_map
	load_map(map_scene)


func load_map(new_map: PackedScene) -> void:
	if new_map == null:
		return
	for child: Node in map_root.get_children():
		child.queue_free()
	var instance: Node = new_map.instantiate()
	if instance is Node2D:
		map_root.add_child(instance)
		# Ground layering contract: tiles -3, bomb scorch -2, resin /
		# blast warning / parachute shadow -1, characters 0. Without
		# this the opaque tilemap hides every ground effect.
		for node: Node in instance.find_children("*", "TileMapLayer", true, false):
			# Backdrop stays one step behind the playable tiles.
			(node as TileMapLayer).z_index = \
					-4 if node.name == "Backdrop" else -3
		# Black contour around every impassable object (derived from
		# the tile collision polygons), so solid vs walk-through
		# decoration reads at a glance.
		instance.add_child(SolidOutline.build_for_map(instance))
		# Isometric 3D obstacle objects (owner 2026-12-25): trees,
		# rocks, cars, crates... are iso-render sprites y-sorted
		# with the actors under Entities, not pixel tiles.
		IsoObstacles.build_for_map(instance, entities)
	else:
		instance.queue_free()


func _setup_navigation() -> void:
	var navigation_polygon := NavigationPolygon.new()
	navigation_polygon.agent_radius = 20.0
	navigation_polygon.parsed_geometry_type = 2
	navigation_polygon.parsed_collision_mask = 1
	navigation_polygon.add_outline(PackedVector2Array([
		Vector2(-5000.0, -5000.0), Vector2(5000.0, -5000.0),
		Vector2(5000.0, 5000.0), Vector2(-5000.0, 5000.0)
	]))
	navigation_region.navigation_polygon = navigation_polygon
	navigation_region.bake_navigation_polygon()


func _spawn_online_player(peer: int) -> void:
	if _find_player(peer) != null:
		return
	player_spawner.spawn({"peer_id": peer, "position": _spawn_position(peer)})


func _spawn_player(data: Variant) -> Node:
	var spawn_data: Dictionary = data as Dictionary
	var player_id: int = int(spawn_data.get("peer_id", 1))
	var player := PLAYER_SCENE.instantiate() as GamePlayer
	player.name = "Player_%d" % player_id
	player.peer_id = str(player_id)
	player.set_multiplayer_authority(player_id, true)
	var state_sync: MultiplayerSynchronizer = player.get_node_or_null("StateSynchronizer") as MultiplayerSynchronizer
	if state_sync != null:
		state_sync.set_multiplayer_authority(1)
	var initial_position: Vector2 = spawn_data.get("position", Vector2.ZERO)
	player.global_position = initial_position
	player.network_position_q = Vector2i(
		NetworkManager.quantize(initial_position.x),
		NetworkManager.quantize(initial_position.y)
	)
	player.player_died.connect(_on_player_died)
	if NetworkManager.is_single or player_id == NetworkManager.get_local_player_id():
		player.is_local = true
		call_deferred("_bind_local_player", player)
	call_deferred("_configure_synchronizers_for_entity", player)
	call_deferred("_apply_pending_portal_transfer", player)
	return player


## A spawn point must be real walkable ground: a land tile (grass/stone/
## wood surface) with no collision polygon, so nobody starts inside a
## building, a ruin wall or the sea.
func _is_spawn_point_clear(world_position: Vector2) -> bool:
	var tilemap := get_tree().get_first_node_in_group("ground_tiles") as TileMapLayer
	if tilemap == null or tilemap.tile_set == null:
		return true
	var cell: Vector2i = tilemap.local_to_map(tilemap.to_local(world_position))
	var tile_data: TileData = tilemap.get_cell_tile_data(cell)
	if tile_data == null or tile_data.get_collision_polygons_count(0) > 0:
		return false
	if tilemap.tile_set.get_custom_data_layer_by_name("surface") >= 0:
		return str(tile_data.get_custom_data("surface")) in ["grass", "stone", "wood"]
	return true


func _nearest_threat_distance(world_position: Vector2, exclude: GamePlayer = null) -> float:
	var nearest: float = INF
	for node: Node in get_tree().get_nodes_in_group("enemy"):
		if node is GameZombie and not (node as GameZombie).dead:
			nearest = minf(nearest, world_position.distance_to((node as Node2D).global_position))
	for player: GamePlayer in _all_players():
		if player != exclude and _is_player_alive(player) and not player.is_airborne:
			nearest = minf(nearest, world_position.distance_to(player.global_position))
	return nearest


## Classic heroes spawn/respawn at a random safe place on the map
## (owner 2026-12-24: not always the same point, so every run starts
## differently). Staged onboarding (ring/tutorial) keeps the fixed
## spawn clearing, and BR keeps its ring inside the starting zone.
## Online the host picks the point: initial spawn rides the
## MultiplayerSpawner data, respawn rides on_player_respawned.
const CLASSIC_SPAWN_MIN_THREAT_DISTANCE: float = 420.0
const CLASSIC_SPAWN_RELAXED_THREAT_DISTANCE: float = 260.0


func _spawn_position(_peer: int) -> Vector2:
	if is_battle_royale_mode():
		return _ring_spawn_position()
	if GameState.has_pending_onboarding() or opening_action_active \
			or tutorial_active:
		return _ring_spawn_position()
	return _random_classic_spawn_position()


## Ring spawn: BR inside the starting zone, staged onboarding around
## the spawn clearing. Candidates are validated against the tilemap
## and kept away from players/zombies when possible.
func _ring_spawn_position() -> Vector2:
	var spawn: Node2D = get_tree().get_first_node_in_group("player_spawn") as Node2D
	var base: Vector2 = spawn.global_position if spawn != null else zone_center
	var center: Vector2 = zone_center if is_battle_royale_mode() else base
	var ring_radius: float = clampf(zone_start_radius * 0.48, 300.0, 620.0) \
		if is_battle_royale_mode() else 150.0
	var slot: int = _all_players().size()
	var best: Vector2 = base
	var best_score: float = -1.0
	for attempt: int in range(24):
		var angle: float = float(slot) * 2.399963 + float(attempt) * 0.61
		var radius: float = ring_radius * (1.0 - 0.06 * float(attempt % 5))
		var candidate: Vector2 = center + Vector2.from_angle(angle) * radius
		if is_battle_royale_mode() \
				and candidate.distance_to(zone_center) > zone_start_radius - 60.0:
			continue
		if not _is_spawn_point_clear(candidate):
			continue
		var score: float = minf(_nearest_threat_distance(candidate), 600.0)
		# Prefer the first clear candidate unless a later one is much safer.
		if score > best_score + 120.0:
			best_score = score
			best = candidate
			if score >= 320.0:
				break
	return best


## World rect of the playable ground layer, so random Classic spawns
## cover the whole map (Island/City/Desert alike), not a fixed circle.
func _map_world_rect() -> Rect2:
	var tilemap := get_tree().get_first_node_in_group("ground_tiles") as TileMapLayer
	if tilemap != null and tilemap.tile_set != null:
		var rect: Rect2i = tilemap.get_used_rect()
		if rect.get_area() > 0:
			var half_tile: Vector2 = Vector2(tilemap.tile_set.tile_size) * 0.5
			var min_corner: Vector2 = tilemap.to_global(
				tilemap.map_to_local(rect.position) - half_tile)
			var max_corner: Vector2 = tilemap.to_global(
				tilemap.map_to_local(rect.position + rect.size - Vector2i.ONE)
				+ half_tile)
			return Rect2(min_corner, max_corner - min_corner)
	return Rect2(zone_center - Vector2.ONE * zone_start_radius,
		Vector2.ONE * zone_start_radius * 2.0)


## The whole hero (40x40 body) must fit: clear ground under the centre
## and the four sides, and no world collision body overlapping.
func _is_spawn_area_clear(world_position: Vector2) -> bool:
	for offset: Vector2 in [Vector2.ZERO, Vector2(30, 0), Vector2(-30, 0),
			Vector2(0, 30), Vector2(0, -30)]:
		if not _is_spawn_point_clear(world_position + offset):
			return false
	var shape := CircleShape2D.new()
	shape.radius = 26.0
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0, world_position)
	query.collision_mask = 1
	query.collide_with_areas = false
	query.collide_with_bodies = true
	return get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


## Random safe Classic spawn anywhere on the map: walkable ground, no
## obstacle/water/building overlap, and a minimum distance from live
## zombies and other heroes. The threat distance relaxes in steps so a
## crowded late wave still finds a point; the clearing ring is the
## last resort.
func _random_classic_spawn_position(exclude: GamePlayer = null) -> Vector2:
	var rect: Rect2 = _map_world_rect().grow(-90.0)
	var safe: Array[Vector2] = []
	var relaxed: Array[Vector2] = []
	var best: Vector2 = Vector2.INF
	var best_score: float = -1.0
	for attempt: int in range(160):
		var candidate := Vector2(
			randf_range(rect.position.x, rect.position.x + rect.size.x),
			randf_range(rect.position.y, rect.position.y + rect.size.y))
		if not _is_spawn_area_clear(candidate):
			continue
		var threat: float = _nearest_threat_distance(candidate, exclude)
		if threat >= CLASSIC_SPAWN_MIN_THREAT_DISTANCE:
			safe.append(candidate)
			if safe.size() >= 12:
				break
		elif threat >= CLASSIC_SPAWN_RELAXED_THREAT_DISTANCE:
			relaxed.append(candidate)
		if threat > best_score:
			best_score = threat
			best = candidate
	if not safe.is_empty():
		return safe[randi() % safe.size()]
	if not relaxed.is_empty():
		return relaxed[randi() % relaxed.size()]
	if best.is_finite():
		return best
	return _ring_spawn_position()


## Classic respawn lands at a random safe place on the map (the caller
## adds a short shield on top); BR has no respawn, but keep the old
## clearing behaviour if it is ever asked.
func get_safe_respawn_position(exclude: GamePlayer = null) -> Vector2:
	if is_battle_royale_mode():
		return _ring_spawn_position()
	return _random_classic_spawn_position(exclude)


func _bind_existing_local_player() -> void:
	var player: GamePlayer = _find_player(NetworkManager.get_local_player_id())
	if player != null:
		_bind_local_player(player)


var _br_drop_started: bool = false
var _landing_shield_granted: Dictionary = {}
var _drop_hold_seconds: float = 0.0
const DROP_HOLD_MAX_SECONDS: float = 35.0


func _bind_local_player(player: GamePlayer) -> void:
	if has_node("HUD"):
		$HUD.set("player", player)
	if NetworkManager.is_client:
		# Host copy needs our shop levels or vitality/power would be
		# clamped away by host-authoritative health and bullets.
		report_upgrades.rpc_id(1, GameState.get_upgrade_levels())
	# Battle Royale entry: plane cutscene -> jump -> parachute. Online
	# every peer flies its own drop; drop_phase/drop_height_ratio
	# replicate from the owner, the host holds timer/waves/zone until
	# all heroes landed and grants the landing shield authoritatively.
	if is_battle_royale_mode() and not _br_drop_started:
		_br_drop_started = true
		if has_node("HUD") and $HUD.has_method("set_drop_mode"):
			$HUD.set_drop_mode(true)
		var layer := CanvasLayer.new()
		layer.layer = 20
		add_child(layer)
		var drop := BrDrop.new()
		layer.add_child(drop)
		drop.landed.connect(_on_local_drop_landed)
		drop.start(player, zone_center, not NetworkManager.is_single,
				drop_radius_for(zone_start_radius))


func _on_local_drop_landed() -> void:
	if has_node("HUD") and $HUD.has_method("set_drop_mode"):
		$HUD.set_drop_mode(false)
	if NetworkManager.is_single:
		return
	if NetworkManager.is_host:
		_grant_landing_shield(NetworkManager.get_local_player_id())
	else:
		report_landed.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func report_upgrades(levels: Dictionary) -> void:
	if not NetworkManager.is_host:
		return
	var peer_id: int = multiplayer.get_remote_sender_id()
	var player: GamePlayer = _find_player(peer_id)
	if player == null:
		return
	player.apply_upgrades(levels)
	sync_upgrades.rpc(peer_id, player.upgrade_levels)
	# Late joiner also learns everyone else's levels and perks.
	for node: Node in entities.get_children():
		if node is GamePlayer and (node as GamePlayer) != player:
			var other := node as GamePlayer
			sync_upgrades.rpc_id(peer_id, other.get_multiplayer_authority(), other.upgrade_levels)
			sync_perks.rpc_id(peer_id, other.get_multiplayer_authority(), other.perk_ids())
	sync_perks.rpc(peer_id, player.perk_ids())


@rpc("authority", "call_remote", "reliable")
func sync_upgrades(peer_id: int, levels: Dictionary) -> void:
	var player: GamePlayer = _find_player(peer_id)
	if player != null and not player.is_local:
		player.apply_upgrades(levels)


@rpc("any_peer", "call_remote", "reliable")
func report_landed() -> void:
	if not NetworkManager.is_host:
		return
	_grant_landing_shield(multiplayer.get_remote_sender_id())


## Once per player per match: host copy gets the real shield, every
## client gets the same shield visual on its copy of that hero.
func _grant_landing_shield(peer_id: int) -> void:
	if _landing_shield_granted.has(peer_id):
		return
	var player: GamePlayer = _find_player(peer_id)
	if player == null:
		return
	_landing_shield_granted[peer_id] = true
	player.grant_landing_shield(BrDrop.LANDING_SHIELD_SECONDS)
	sync_landing_shield.rpc(peer_id, BrDrop.LANDING_SHIELD_SECONDS)


@rpc("authority", "call_remote", "reliable")
func sync_landing_shield(peer_id: int, seconds: float) -> void:
	var player: GamePlayer = _find_player(peer_id)
	if player != null:
		player.grant_landing_shield(seconds)


## Online BR: nobody should lose match time (or eat zone/wave damage)
## while heroes are still in the plane. Hold the rules until every
## spawned hero has landed, capped so a stuck/late drop cannot stall
## the match forever.
static func drop_hold_needed(players: Array, held_seconds: float) -> bool:
	if held_seconds >= DROP_HOLD_MAX_SECONDS:
		return false
	for player: Variant in players:
		if player is GamePlayer and (player as GamePlayer).is_airborne:
			return true
	return false


func _drop_hold_active(delta: float) -> bool:
	if NetworkManager.is_single or not is_battle_royale_mode():
		return false
	if drop_hold_needed(_all_players(), _drop_hold_seconds):
		_drop_hold_seconds += delta
		return true
	return false


func _on_peer_joined_game(peer: int, _player_name: String) -> void:
	# A late client is spawned after its Game scene reports that its spawners exist.
	if NetworkManager.is_host:
		print("[Game] Peer %d connected; waiting for Game readiness" % peer)


func _on_peer_left_game(peer: int) -> void:
	var player: GamePlayer = _find_player(peer)
	if player != null:
		player.queue_free()


func _find_player(player_id: int) -> GamePlayer:
	for node: Node in entities.get_children():
		if node is GamePlayer and int((node as GamePlayer).peer_id) == player_id:
			return node as GamePlayer
	return null


@rpc("any_peer", "call_remote", "reliable")
func client_game_ready() -> void:
	if not NetworkManager.is_host:
		return
	var client_id: int = multiplayer.get_remote_sender_id()
	_spawn_online_player(client_id)
	sync_portal_states.rpc_id(client_id, _portal_states())
	for node: Node in entities.get_children():
		if node is GamePlayer:
			var player := node as GamePlayer
			sync_player_snapshot.rpc_id(client_id, {
				"peer_id": int(player.peer_id),
				"position": player.global_position,
				"revision": player.movement_revision,
			})
		elif node is GameChest:
			var chest := node as GameChest
			sync_chest_snapshot.rpc_id(client_id, {"id": chest.chest_id, "position": chest.global_position})
		elif node is GamePickup:
			var pickup := node as GamePickup
			sync_pickup_snapshot.rpc_id(client_id, {
				"id": pickup.pickup_id,
				"item_id": pickup.item_id,
				"amount": pickup.amount,
				"position": pickup.global_position,
				"throw_velocity": Vector2.ZERO,
				# Remaining, not full: a late joiner must not
				# resurrect loot that is about to expire.
				"lifetime": pickup.remaining_seconds()
			})
		elif node is GameZombie and not (node as GameZombie).dead and ((node as GameZombie).zombie_id.begins_with("wave") or (node as GameZombie).zombie_id.begins_with("boss_") or (node as GameZombie).zombie_id.begins_with("caravan_") or (node as GameZombie).zombie_id.begins_with("secret_boss_") or (node as GameZombie).zombie_id.begins_with("split_")):
			var wave_zombie := node as GameZombie
			sync_wave_zombie.rpc_id(client_id, wave_zombie.zombie_id, wave_zombie.global_position, wave_zombie.hp, wave_zombie.speed, wave_zombie.is_runner, wave_zombie.attack_damage, wave_zombie.is_boss, wave_zombie.is_spitter, wave_zombie.is_exploder, wave_zombie.is_shieldbearer, wave_zombie.is_caravan, wave_zombie.is_secret_boss, wave_zombie.is_splitter, wave_zombie.is_split_mini, wave_zombie.split_family_id, wave_zombie.is_charger, wave_zombie.is_mender, wave_zombie.is_burrower, wave_zombie.is_leaper, wave_zombie.is_hooker, wave_zombie.is_blinker, wave_zombie.is_thief, wave_zombie.is_planter, wave_zombie.is_freezer, wave_zombie.is_lobber, wave_zombie.is_shocker, wave_zombie.is_vortex, wave_zombie.is_ember)
		elif node is NoiseLure and (node as NoiseLure).is_active():
			var lure := node as NoiseLure
			sync_noise_lure.rpc_id(client_id, lure.global_position, lure._remaining, lure.attraction_radius, str(lure.name))
		elif node is ResinPatch:
			var patch := node as ResinPatch
			sync_resin_patch.rpc_id(client_id, patch.global_position,
				patch.remaining_seconds(), patch.slow_multiplier)
		elif node is GameBombExplosion:
			var explosion := node as GameBombExplosion
			sync_bomb_explosion.rpc_id(client_id, explosion.global_position,
				explosion.blast_radius, explosion.scorch_duration,
				explosion.explosion_id, explosion.age())


@rpc("authority", "call_remote", "reliable")
func sync_player_snapshot(data: Dictionary) -> void:
	var player_id: int = int(data.get("peer_id", 1))
	if _find_player(player_id) == null:
		entities.add_child(_spawn_player(data), true)
	var player: GamePlayer = _find_player(player_id)
	if player != null and data.has("revision"):
		_apply_portal_position(player, data)


@rpc("authority", "call_remote", "reliable")
func sync_chest_snapshot(data: Dictionary) -> void:
	if _find_chest(str(data.get("id", ""))) == null:
		entities.add_child(_spawn_chest(data), true)


@rpc("authority", "call_remote", "reliable")
func sync_pickup_snapshot(data: Dictionary) -> void:
	if _find_pickup(str(data.get("id", ""))) == null:
		entities.call_deferred("add_child", _spawn_pickup(data), true)


## Client movement is client-authoritative (the owner simulates its own
## hero), but the host no longer accepts teleports: each peer has a
## movement budget that refills at CLIENT_MOVE_MAX_SPEED px/s up to a
## CLIENT_MOVE_BURST px cap, and every accepted move spends the distance
## it travelled. The cap sits above the fastest legitimate motion
## (dash 200*1.15*3.1 = 713 px/s plus a 560 px/s bomb knockback), so
## honest play -- dash, knockback, parachute steering, plane flight --
## never starves, jitter and lag spikes only rubber-band the host copy
## briefly, and a speed/teleport cheat is capped at the refill rate no
## matter how many packets it sends. Portal and respawn transfers move
## the host copy themselves, so they need no budget. The one legitimate
## teleport is the BR drop start (spawn -> plane path): the first
## airborne packet of the match may snap, but only inside the drop
## area around the zone centre.
const CLIENT_MOVE_MAX_SPEED: float = 1500.0
const CLIENT_MOVE_BURST: float = 192.0


static func refill_client_move_credit(credit: float, dt_seconds: float) -> float:
	if not is_finite(credit):
		credit = 0.0
	return clampf(
		credit + CLIENT_MOVE_MAX_SPEED * maxf(dt_seconds, 0.0),
		0.0,
		CLIENT_MOVE_BURST
	)


## Move from `from_pos` toward `to_pos` spending at most `credit` px.
static func clamp_client_move(from_pos: Vector2, to_pos: Vector2, credit: float) -> Vector2:
	if not to_pos.is_finite() or not from_pos.is_finite():
		return from_pos
	var delta: Vector2 = to_pos - from_pos
	var distance: float = delta.length()
	var allowed: float = maxf(credit, 0.0)
	if distance <= allowed:
		return to_pos
	if allowed <= 0.0:
		return from_pos
	return from_pos + delta * (allowed / distance)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func request_move(position_q: Vector2i, movement_revision: int = 0) -> void:
	if not NetworkManager.is_host:
		return
	var peer_id: int = multiplayer.get_remote_sender_id()
	var player: GamePlayer = _find_player(peer_id)
	if player == null or not player.accepts_client_movement(movement_revision):
		return
	var desired: Vector2 = Vector2(
		NetworkManager.dequantize(position_q.x),
		NetworkManager.dequantize(position_q.y)
	)
	if not desired.is_finite():
		return
	var now_msec: int = Time.get_ticks_msec()
	if player.is_airborne and is_battle_royale_mode() \
			and not _client_drop_snapped.has(peer_id) \
			and not _landing_shield_granted.has(peer_id) \
			and desired.distance_to(zone_center) \
				<= drop_radius_for(zone_start_radius) + 256.0:
		# BR drop start: the hero snaps from spawn onto the plane path.
		_client_drop_snapped[peer_id] = true
		_client_move_credit[peer_id] = CLIENT_MOVE_BURST
		_client_move_at_msec[peer_id] = now_msec
		player.global_position = desired
		player.network_position_q = position_q
		return
	var last_msec: int = int(_client_move_at_msec.get(peer_id, now_msec))
	var credit: float = refill_client_move_credit(
		float(_client_move_credit.get(peer_id, CLIENT_MOVE_BURST)),
		float(now_msec - last_msec) / 1000.0
	)
	var accepted: Vector2 = clamp_client_move(player.global_position, desired, credit)
	credit -= player.global_position.distance_to(accepted)
	_client_move_credit[peer_id] = maxf(credit, 0.0)
	_client_move_at_msec[peer_id] = now_msec
	player.global_position = accepted
	player.network_position_q = Vector2i(
		NetworkManager.quantize(accepted.x),
		NetworkManager.quantize(accepted.y)
	)


func request_shoot_for_player(owner_id: int, direction: Vector2) -> void:
	if not NetworkManager.is_single and not NetworkManager.is_host:
		return
	var shooter: GamePlayer = _find_player(owner_id)
	if shooter == null or not shooter.visible or direction.length_squared() < 0.001:
		return
	var weapon: Dictionary = shooter.get_current_weapon_data()
	if weapon.is_empty():
		return
	var weapon_id: String = str(weapon.get("id", ""))
	if owner_id != 1:
		var owns_weapon: bool = false
		for slot: Dictionary in shooter.inventory.slots:
			if str(slot.get("id", "")) == weapon_id:
				owns_weapon = true
				break
		if not owns_weapon:
			return
		var server_loaded: int = int(shooter.magazine.get(weapon_id, 0))
		if server_loaded <= 0:
			return
		shooter.magazine[weapon_id] = server_loaded - 1
	var now: int = Time.get_ticks_msec()
	var allowed_at: int = int(_server_fire_at.get(owner_id, 0))
	if now < allowed_at:
		return
	_server_fire_at[owner_id] = now + int(float(weapon.get("fire_rate", 0.25)) * 1000.0)
	_spawn_weapon_projectiles(shooter, owner_id, direction.normalized(), weapon)


@rpc("any_peer", "call_remote", "reliable")
func request_shoot(direction: Vector2) -> void:
	if NetworkManager.is_host:
		request_shoot_for_player(multiplayer.get_remote_sender_id(), direction)


func spawn_local_bullet(origin: Vector2, direction: Vector2, weapon: Dictionary) -> void:
	on_hero_gunshot(origin)
	var owner_id: int = 1 if NetworkManager.is_single else NetworkManager.get_local_player_id()
	_spawn_projectile(owner_id, origin, direction, weapon)
	if str(weapon.get("weapon_type", "")) == "shotgun":
		for angle_degrees: float in [-15.0, -10.0, -5.0, 5.0, 10.0, 15.0, 0.0]:
			_spawn_projectile(owner_id, origin, direction.rotated(deg_to_rad(angle_degrees)), weapon)


func spawn_network_bullet(direction: Vector2, owner_id: int) -> void:
	request_shoot_for_player(owner_id, direction)


func _spawn_weapon_projectiles(shooter: GamePlayer, owner_id: int, direction: Vector2, weapon: Dictionary) -> void:
	on_hero_gunshot(shooter.global_position)
	shooter.weapon_pivot.rotation = direction.angle()
	var muzzle: Vector2 = shooter.get_muzzle_position(direction)
	if str(weapon.get("weapon_type", "")) == "shotgun":
		for pellet: int in range(8):
			var spread: float = lerpf(-15.0, 15.0, float(pellet) / 7.0)
			_spawn_projectile(owner_id, muzzle, direction.rotated(deg_to_rad(spread)), weapon)
	else:
		_spawn_projectile(owner_id, muzzle, direction, weapon)


func _owner_damage_multiplier(owner_id: int, weapon: Dictionary) -> float:
	if not weapon.has("id"):
		return 1.0 # sentry turret: shop Power is the hero's, not the turret's
	var owner: GamePlayer = _find_player(owner_id)
	return owner.damage_multiplier if owner != null else 1.0


func _spawn_projectile(owner_id: int, origin: Vector2, direction: Vector2, weapon: Dictionary) -> void:
	var data: Dictionary = {
		"id": _next_bullet_id,
		"owner_id": owner_id,
		"position": origin,
		"direction": direction.normalized(),
		"speed": float(weapon.get("bullet_speed", 700.0)),
		"damage": float(weapon.get("damage", 10.0)) * _owner_damage_multiplier(owner_id, weapon)
	}
	_next_bullet_id += 1
	if NetworkManager.is_single:
		entities.add_child(_spawn_bullet(data), true)
	else:
		bullet_spawner.spawn(data)


func _spawn_bullet(data: Variant) -> Node:
	var bullet_data: Dictionary = data as Dictionary
	var bullet := BULLET_SCENE.instantiate() as GameBullet
	bullet.name = "Bullet_%d" % int(bullet_data.get("id", 0))
	bullet.owner_id = int(bullet_data.get("owner_id", 0))
	var bullet_position: Vector2 = bullet_data.get("position", Vector2.ZERO)
	bullet.global_position = bullet_position
	bullet.network_position = bullet.global_position
	var bullet_direction: Vector2 = bullet_data.get("direction", Vector2.RIGHT)
	bullet.local_direction = bullet_direction
	bullet.local_speed = float(bullet_data.get("speed", 700.0))
	bullet.local_damage = float(bullet_data.get("damage", 10.0))
	bullet.set_multiplayer_authority(1, true)
	return bullet


@rpc("any_peer", "call_remote", "reliable")
func request_melee(direction: Vector2) -> void:
	if NetworkManager.is_host:
		perform_melee(multiplayer.get_remote_sender_id(), direction, 15.0)


## Host-authoritative melee: an empty gun swings as a weapon (stats on
## the player), fists only with no gun equipped. The hit itself lands
## at the strike moment via attacker.schedule_melee_hit, and the host
## enforces the same cooldown the client sees, so a modified client
## cannot swing faster than the animation.
func perform_melee(attacker_id: int, direction: Vector2, _damage: float = 15.0) -> void:
	if not NetworkManager.is_single and not NetworkManager.is_host:
		return
	var attacker: GamePlayer = _find_player(attacker_id)
	if attacker == null or not attacker.visible or attacker.hp <= 0.0 or attacker._dead:
		return
	if attacker.is_airborne or attacker._melee_timer > 0.0:
		return
	if not attacker.current_weapon.is_empty() and attacker._current_loaded_ammo() > 0:
		return
	if direction.length_squared() <= 0.001:
		return
	var normalized: Vector2 = direction.normalized()
	attacker._melee_timer = attacker.melee_cooldown()
	var impact_position: Vector2 = attacker.global_position + normalized * 68.0
	attacker.play_melee_effect(normalized, impact_position)
	if NetworkManager.is_host:
		sync_melee_swing.rpc(attacker_id, normalized, impact_position)
	attacker.schedule_melee_hit(normalized)


@rpc("authority", "call_remote", "unreliable")
func sync_melee_swing(attacker_id: int, direction: Vector2, impact_position: Vector2) -> void:
	var attacker: GamePlayer = _find_player(attacker_id)
	if attacker == null or attacker.is_local:
		return
	attacker.play_melee_effect(direction, impact_position)



func _on_player_died(player_id: int) -> void:
	if not NetworkManager.is_single and not NetworkManager.is_host:
		return
	var player: GamePlayer = _find_player(player_id)
	if player == null:
		return
	var local_id: int = 1 if NetworkManager.is_single else NetworkManager.get_local_player_id()
	if player_id == local_id:
		Analytics.track("player_death", {"wave": wave_number,
			"mode": "battle_royale" if is_battle_royale_mode() else "classic",
			"map": NetworkManager.map_name.to_lower(),
			"lives_left": maxi(lives_left(player_id) - 1, 0)})
	if not is_battle_royale_mode() and not match_finished:
		# Endless classic: this death spends one of the hero's lives.
		_lives_by_player[player_id] = maxi(0, lives_left(player_id) - 1)
		if _total_lives_left() <= 0:
			_finish_match(false, "Out of lives", -1)
	if is_battle_royale_mode() and player_id == NetworkManager.get_local_player_id() and NetworkManager.is_single:
		_finish_match(false, "You were eliminated", 0)
	if not NetworkManager.is_single:
		on_player_died.rpc(player_id)


@rpc("authority", "call_local", "reliable")
func on_player_died(player_id: int) -> void:
	if is_battle_royale_mode() and player_id == NetworkManager.get_local_player_id() and _all_players().size() <= 1:
		_finish_match(false, "You were eliminated", 0)
	var player: GamePlayer = _find_player(player_id)
	if player != null:
		player.visible = false
		player.set_physics_process(false)
		player.get_node("CollisionShape2D").set_deferred("disabled", true)


func _spawn_chests() -> void:
	var index: int = 0
	# BR: pulled-in chests must not stack on each other or a portal end.
	var taken: Array[Vector2] = []
	if is_battle_royale_mode():
		for pair: PortalPair in _portal_pairs.values():
			taken.append(pair.to_global(pair.point_a))
			taken.append(pair.to_global(pair.point_b))
	# Markers of THIS map only: a global group lookup would also catch
	# markers of any other map instance still in the tree.
	for marker: Node in map_root.find_children("*", "Marker2D", true, false):
		if marker is Node2D and marker.is_in_group("chest_spawn"):
			var chest_position := (marker as Node2D).global_position
			if is_battle_royale_mode():
				chest_position = _br_safe_position(chest_position, taken)
			taken.append(chest_position)
			var data: Dictionary = {"id": "chest_%d" % index, "position": chest_position}
			if NetworkManager.is_single:
				entities.add_child(_spawn_chest(data), true)
			else:
				chest_spawner.spawn(data)
			index += 1
	_chests_total = index


func _spawn_chest(data: Variant) -> Node:
	var chest_data: Dictionary = data as Dictionary
	var chest := CHEST_SCENE.instantiate() as GameChest
	chest.name = str(chest_data.get("id", "Chest"))
	chest.chest_id = chest.name
	var chest_position: Vector2 = chest_data.get("position", Vector2.ZERO)
	chest.global_position = chest_position
	chest.set_multiplayer_authority(1, true)
	return chest


func notify_chest_opened(chest_id: String) -> void:
	if NetworkManager.is_client:
		return
	if NetworkManager.is_host:
		sync_chest_opened.rpc(chest_id)
	if _chests_opened_ids.has(chest_id):
		return
	_chests_opened_ids[chest_id] = true
	if is_battle_royale_mode() or opening_action_active \
			or tutorial_active or match_finished:
		return
	var opened: int = _chests_opened_ids.size()
	if secret_boss_trigger(opened, _chests_total, wave_number, false,
			false, false, _secret_boss_spawned):
		_spawn_secret_boss()
	elif opened >= _chests_total and _chests_total > 0:
		match_status = "All chests opened!"
	elif _chests_total >= 3:
		match_status = "Chests opened: %d/%d — something stirs…" \
			% [opened, _chests_total]


@rpc("authority", "call_remote", "reliable")
func sync_chest_opened(chest_id: String) -> void:
	var chest: GameChest = _find_chest(chest_id)
	if chest != null:
		chest.server_opened()


func _throw_landing_position(player: GamePlayer, direction: Vector2, throw_range: float) -> Vector2:
	var throw_direction: Vector2 = direction.normalized()
	if throw_direction.length_squared() < 0.01:
		throw_direction = Vector2.RIGHT
	var origin: Vector2 = player.global_position
	var landing: Vector2 = origin + throw_direction * throw_range
	# Only map walls block throws, not players, zombies or pickups.
	var ray := PhysicsRayQueryParameters2D.create(origin, landing, 1, [player.get_rid()])
	ray.hit_from_inside = true
	var hit: Dictionary = player.get_world_2d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty():
		var impact: Vector2 = hit["position"]
		landing = origin + throw_direction * maxf(0.0, origin.distance_to(impact) - 12.0)
	return landing


## Aim preview data for a selected throwable: the SAME landing math
## the throw itself uses, so the ring the hero aims with is the ring
## that explodes. Tar bomb ring = blast radius; noise lure ring is a
## landing marker only (its attraction radius would cover the screen).
func throw_preview_for(player: GamePlayer, item_id: String,
		direction: Vector2) -> Dictionary:
	if player == null or not direction.is_finite() \
			or not player.global_position.is_finite():
		return {}
	var item_data: Dictionary = ItemDB.get_item(item_id)
	if item_data.is_empty():
		return {}
	var landing: Vector2 = _throw_landing_position(player, direction,
			float(item_data.get("throw_range", 260.0)))
	var radius: float = float(item_data.get("blast_radius", 46.0)) \
			if item_id == "tar_bomb" else 46.0
	return {"landing": landing, "radius": radius}


func throw_noise_lure(player: GamePlayer, direction: Vector2, slot_index: int) -> void:
	if not NetworkManager.is_single and not NetworkManager.is_host:
		return
	if player == null or player._dead or player.hp <= 0.0 or match_finished:
		return
	if not direction.is_finite() or not player.global_position.is_finite():
		return
	var item: Dictionary = player.inventory.get_slot(slot_index)
	if str(item.get("id", "")) != "noise_lure" or int(item.get("amount", 0)) <= 0:
		return
	var data: Dictionary = ItemDB.get_item("noise_lure")
	var duration: float = float(data.get("duration", 7.0))
	var radius: float = float(data.get("attraction_radius", 360.0))
	var throw_range: float = float(data.get("throw_range", 260.0))
	if not is_finite(duration) or not is_finite(radius) or not is_finite(throw_range):
		return
	if duration <= 0.0 or radius <= 0.0 or throw_range <= 0.0:
		return
	var start_position: Vector2 = player.global_position
	var landing: Vector2 = _throw_landing_position(player, direction, throw_range)
	if not player.inventory.remove_item("noise_lure", 1):
		return
	var lure_id: String = "NoiseLure_%d" % _next_noise_lure_id
	_next_noise_lure_id += 1
	_spawn_thrown_item_visual("noise_lure", start_position, landing, "noise_lure", duration, radius, lure_id)
	if not NetworkManager.is_single:
		sync_thrown_item_visual.rpc("noise_lure", start_position, landing)


func _spawn_noise_lure(p_position: Vector2, duration: float, radius: float, lure_id: String) -> void:
	if entities.has_node(NodePath(lure_id)):
		return
	var lure: NoiseLure = NOISE_LURE_SCENE.instantiate() as NoiseLure
	lure.name = lure_id
	lure.position = entities.to_local(p_position)
	lure.duration = duration
	lure.attraction_radius = radius
	entities.add_child(lure, true)


@rpc("authority", "call_remote", "reliable")
func sync_noise_lure(p_position: Vector2, duration: float, radius: float, lure_id: String) -> void:
	_spawn_noise_lure(p_position, duration, radius, lure_id)


@rpc("authority", "call_remote", "reliable")
func sync_pulse_beacon_visual(world_position: Vector2, radius: float, duration: float) -> void:
	if not NetworkManager.is_client:
		return
	var effect: PulseBeacon = PULSE_BEACON_SCENE.instantiate() as PulseBeacon
	entities.add_child(effect, true)
	effect.show_visual_only(world_position, radius, duration)


func throw_resin_bomb(player: GamePlayer, direction: Vector2, slot_index: int) -> void:
	if player == null or player._dead or (not NetworkManager.is_single and not NetworkManager.is_host):
		return
	var item: Dictionary = player.inventory.get_slot(slot_index)
	if str(item.get("id", "")) != "tar_bomb":
		return
	var item_data: Dictionary = ItemDB.get_item("tar_bomb")
	if not direction.is_finite() or not player.global_position.is_finite():
		return
	var start_position: Vector2 = player.global_position
	# Same call the aim preview makes: preview ring == blast ring.
	var landing: Vector2 = throw_preview_for(player, "tar_bomb", direction)["landing"]
	if not player.inventory.remove_item("tar_bomb", 1):
		return
	UISoundManager.play_ui_sound("shoot_shotgun.wav")
	var duration: float = float(item_data.get("puddle_duration", 6.0))
	var slow: float = float(item_data.get("slow_multiplier", 0.55))
	var blast_radius: float = float(item_data.get("blast_radius", 118.0))
	_spawn_thrown_item_visual("tar_bomb", start_position, landing, "tar_bomb",
		duration, slow, str(player.get_multiplayer_authority()), blast_radius)
	if not NetworkManager.is_single:
		sync_thrown_item_visual.rpc("tar_bomb", start_position, landing, blast_radius)


func _spawn_thrown_item_visual(item_id: String, start_position: Vector2, landing: Vector2, result_kind: String, result_duration: float, result_value: float, result_id: String, blast_radius: float = 0.0) -> void:
	var visual: GameThrownItemVisual = THROWN_ITEM_VISUAL_SCENE.instantiate() as GameThrownItemVisual
	if visual == null:
		return
	entities.add_child(visual, true)
	if not visual.launch(item_id, start_position, landing, blast_radius):
		visual.queue_free()
		return
	if not result_kind.is_empty():
		visual.landed.connect(_on_thrown_item_landed.bind(result_kind, result_duration, result_value, result_id))


func _on_thrown_item_landed(world_position: Vector2, result_kind: String, result_duration: float, result_value: float, result_id: String) -> void:
	if result_kind == "tar_bomb":
		_detonate_tar_bomb(world_position, result_duration, result_value, int(result_id))
	elif result_kind == "noise_lure":
		_spawn_noise_lure(world_position, result_duration, result_value, result_id)
		if NetworkManager.is_host:
			sync_noise_lure.rpc(world_position, result_duration, result_value, result_id)


@rpc("authority", "call_remote", "reliable")
func sync_thrown_item_visual(item_id: String, start_position: Vector2, landing: Vector2,
		blast_radius: float = 0.0) -> void:
	if not NetworkManager.is_client:
		return
	_spawn_thrown_item_visual(item_id, start_position, landing, "", 0.0, 0.0, "", blast_radius)


func _spawn_resin_patch(p_position: Vector2, duration: float, slow: float,
		radius: float = 92.0) -> void:
	var patch: ResinPatch = RESIN_PATCH_SCENE.instantiate() as ResinPatch
	patch.global_position = p_position
	patch.duration = duration
	patch.slow_multiplier = slow
	patch.radius = radius
	entities.add_child(patch, true)


## Tar Trail perk patch: small, short, weaker slow than the bomb.
func spawn_tar_trail_patch(at: Vector2) -> void:
	if NetworkManager.is_client or match_finished:
		return
	_spawn_resin_patch(at, 2.5, 0.6, 48.0)
	if NetworkManager.is_host:
		sync_resin_patch.rpc(at, 2.5, 0.6, 48.0)


## Damage is strongest in the middle of the marked circle and still
## meaningful on its edge; outside the circle it is exactly zero.
static func blast_damage_for_distance(distance: float, radius: float,
		max_damage: float, min_damage: float) -> float:
	if not is_finite(distance) or not is_finite(radius) or radius <= 0.0:
		return 0.0
	if distance < 0.0 or distance > radius:
		return 0.0
	var edge_ratio: float = clampf(distance / radius, 0.0, 1.0)
	var falloff: float = pow(1.0 - edge_ratio, 1.35)
	return lerpf(min_damage, max_damage, falloff)


static func blast_knockback_for_distance(distance: float, radius: float,
		max_knockback: float) -> float:
	if not is_finite(distance) or not is_finite(radius) or radius <= 0.0:
		return 0.0
	if distance < 0.0 or distance > radius:
		return 0.0
	var edge_ratio: float = clampf(distance / radius, 0.0, 1.0)
	return lerpf(max_knockback * 0.32, max_knockback, pow(1.0 - edge_ratio, 1.2))


## Elite exploder detonation visual: same baked explosion sheet as
## the tar bomb, shared with clients through the existing sync.
func spawn_elite_explosion_visual(world_position: Vector2,
		blast_radius: float) -> void:
	if NetworkManager.is_client:
		return
	var explosion_id: String = "BombExplosion_%d" % _next_bomb_explosion_id
	_next_bomb_explosion_id += 1
	_spawn_bomb_explosion(world_position, blast_radius, 6.0,
			explosion_id, 0.0, true)
	if NetworkManager.is_host:
		sync_bomb_explosion.rpc(world_position, blast_radius, 6.0,
				explosion_id, 0.0)


func _detonate_tar_bomb(world_position: Vector2, puddle_duration: float,
		slow: float, owner_id: int) -> int:
	if NetworkManager.is_client or not world_position.is_finite():
		return 0
	var item_data: Dictionary = ItemDB.get_item("tar_bomb")
	var blast_radius: float = float(item_data.get("blast_radius", 118.0))
	var scorch_duration: float = float(item_data.get("scorch_duration", 18.0))
	var explosion_id: String = "BombExplosion_%d" % _next_bomb_explosion_id
	_next_bomb_explosion_id += 1
	_spawn_bomb_explosion(world_position, blast_radius, scorch_duration,
		explosion_id, 0.0, true)
	_spawn_resin_patch(world_position, puddle_duration, slow)
	var hits: int = _apply_bomb_blast(world_position, owner_id, item_data)
	if NetworkManager.is_host:
		sync_bomb_explosion.rpc(world_position, blast_radius, scorch_duration,
			explosion_id, 0.0)
		sync_resin_patch.rpc(world_position, puddle_duration, slow)
	return hits


func _spawn_bomb_explosion(world_position: Vector2, blast_radius: float,
		scorch_duration: float, explosion_id: String, start_age: float,
		play_effects: bool) -> GameBombExplosion:
	if not explosion_id.is_empty() and entities.has_node(NodePath(explosion_id)):
		return entities.get_node(NodePath(explosion_id)) as GameBombExplosion
	var explosion := BOMB_EXPLOSION_SCRIPT.new() as GameBombExplosion
	if explosion == null:
		return null
	explosion.name = explosion_id if not explosion_id.is_empty() else "BombExplosion"
	explosion.global_position = world_position
	explosion.configure(blast_radius, scorch_duration, explosion_id,
		start_age, play_effects)
	entities.add_child(explosion, true)
	if play_effects and start_age < GameBombExplosion.ANIMATION_SECONDS:
		_play_bomb_feedback(world_position)
	return explosion


func _play_bomb_feedback(world_position: Vector2) -> void:
	var local_player: GamePlayer = null
	for player: GamePlayer in _all_players():
		if player.is_local:
			local_player = player
			break
	if local_player == null:
		UISoundManager.play_ui_sound("bomb_explosion.wav")
		return
	var distance: float = local_player.global_position.distance_to(world_position)
	if distance <= 950.0:
		UISoundManager.play_ui_sound("bomb_explosion.wav")
	if distance <= 430.0:
		var strength: float = lerpf(7.5, 2.0, clampf(distance / 430.0, 0.0, 1.0))
		local_player.call("_trigger_camera_shake", strength)


func _apply_bomb_blast(world_position: Vector2, owner_id: int,
		item_data: Dictionary) -> int:
	var blast_radius: float = float(item_data.get("blast_radius", 118.0))
	var max_damage: float = float(item_data.get("blast_damage", 55.0))
	var min_damage: float = float(item_data.get("blast_min_damage", 18.0))
	var max_knockback: float = float(item_data.get("blast_knockback", 560.0))
	var owner: GamePlayer = _find_player(owner_id)
	var damage_multiplier: float = owner.damage_multiplier if owner != null else 1.0
	var targets: Array[Node] = []
	targets.append_array(get_tree().get_nodes_in_group("enemy"))
	targets.append_array(get_tree().get_nodes_in_group("player"))
	var hits: int = 0
	for target: Node in targets:
		if not target is Node2D or not target.has_method("take_damage"):
			continue
		var target_2d := target as Node2D
		if not target_2d.visible or not target_2d.global_position.is_finite():
			continue
		if target is GameZombie and ((target as GameZombie).dead \
				or (target as GameZombie).hp <= 0.0):
			continue
		if target is GamePlayer and ((target as GamePlayer)._dead \
				or (target as GamePlayer).hp <= 0.0 \
				or (target as GamePlayer).is_airborne):
			continue
		var distance: float = world_position.distance_to(target_2d.global_position)
		var damage: float = blast_damage_for_distance(distance, blast_radius,
			max_damage, min_damage) * damage_multiplier
		if damage <= 0.0 or not _blast_has_line_of_sight(world_position, target_2d):
			continue
		var knockback: float = blast_knockback_for_distance(distance,
			blast_radius, max_knockback)
		var source_position: Vector2 = world_position
		if distance < 1.0:
			source_position = target_2d.global_position - Vector2.RIGHT
		target.call("take_damage", damage, source_position, knockback)
		hits += 1
	return hits


func _blast_has_line_of_sight(world_position: Vector2, target: Node2D) -> bool:
	var distance: float = world_position.distance_to(target.global_position)
	if distance < 1.0:
		return true
	var query := PhysicsRayQueryParameters2D.create(world_position,
		target.global_position, 1)
	if target is CollisionObject2D:
		query.exclude = [(target as CollisionObject2D).get_rid()]
	query.collide_with_areas = false
	query.collide_with_bodies = true
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return true
	var hit_position: Vector2 = hit.get("position", target.global_position)
	return world_position.distance_to(hit_position) >= distance - 10.0


func place_inventory_item(player: GamePlayer, item_id: String, slot_index: int, aim_direction: Vector2) -> void:
	if (not NetworkManager.is_single and not NetworkManager.is_host) or player == null:
		return
	if player._dead or player.hp <= 0.0 or match_finished:
		return
	var slot: Dictionary = player.inventory.get_slot(slot_index)
	if str(slot.get("id", "")) != item_id or int(slot.get("amount", 0)) <= 0:
		return
	var item_data: Dictionary = ItemDB.get_item(item_id)
	var placed_scene_path: String = str(item_data.get("placed_scene", ""))
	if placed_scene_path.is_empty() or not ResourceLoader.exists(placed_scene_path):
		push_warning("No scene available for placeable item '%s'" % item_id)
		return
	var placed_scene: PackedScene = load(placed_scene_path) as PackedScene
	if placed_scene == null or not placed_scene.can_instantiate():
		return
	if not aim_direction.is_finite() or aim_direction.length_squared() <= 0.001:
		return
	var place_range: float = clampf(float(item_data.get("place_range", 82.0)), 32.0, 128.0)
	var placement: Vector2 = _throw_landing_position(player, aim_direction.normalized(), place_range)
	var placed_prefix: String = "SentryTower" if item_id == "sentry_tower" else item_id.capitalize()
	var tower_id: String = "%s_%d" % [placed_prefix, _next_placed_item_id]
	_next_placed_item_id += 1
	if not player.inventory.remove_item(item_id, 1):
		return
	_spawn_placed_item(item_id, tower_id, placement, player.get_multiplayer_authority())
	if NetworkManager.is_host:
		sync_placed_item.rpc(item_id, tower_id, placement, player.get_multiplayer_authority())


func _spawn_placed_item(item_id: String, placed_id: String, world_position: Vector2, owner_peer_id: int) -> void:
	if entities.has_node(NodePath(placed_id)):
		return
	var item_data: Dictionary = ItemDB.get_item(item_id)
	var scene_path: String = str(item_data.get("placed_scene", ""))
	if item_data.is_empty() or scene_path.is_empty() or not ResourceLoader.exists(scene_path):
		return
	var packed_scene: PackedScene = load(scene_path) as PackedScene
	if packed_scene == null or not packed_scene.can_instantiate():
		return
	var placed_node: Node2D = packed_scene.instantiate() as Node2D
	if placed_node == null:
		return
	placed_node.name = placed_id
	placed_node.set_multiplayer_authority(1, true)
	if placed_node is GameSentryTower:
		var tower: GameSentryTower = placed_node as GameSentryTower
		tower.owner_peer_id = owner_peer_id
		tower.attack_radius = float(item_data.get("attack_radius", tower.attack_radius))
		tower.attack_damage = float(item_data.get("attack_damage", tower.attack_damage))
		tower.fire_interval = float(item_data.get("fire_interval", tower.fire_interval))
		tower.lifetime = float(item_data.get("lifetime", tower.lifetime))
	entities.add_child(placed_node, true)
	placed_node.global_position = world_position


@rpc("authority", "call_remote", "reliable")
func sync_placed_item(item_id: String, placed_id: String, world_position: Vector2, owner_peer_id: int) -> void:
	if not NetworkManager.is_client:
		return
	_spawn_placed_item(item_id, placed_id, world_position, owner_peer_id)


@rpc("authority", "call_remote", "unreliable")
func sync_sentry_tower_aim(tower_id: String, aim_angle: float) -> void:
	if not NetworkManager.is_client or not is_finite(aim_angle):
		return
	var tower: Node2D = entities.get_node_or_null(NodePath(tower_id)) as Node2D
	if tower != null:
		tower.rotation = aim_angle


@rpc("authority", "call_remote", "reliable")
func sync_sentry_tower_removed(tower_id: String) -> void:
	if not NetworkManager.is_client:
		return
	var tower: Node = entities.get_node_or_null(NodePath(tower_id))
	if tower != null:
		tower.queue_free()


@rpc("authority", "call_remote", "reliable")
func sync_resin_patch(p_position: Vector2, duration: float, slow: float,
		radius: float = 92.0) -> void:
	_spawn_resin_patch(p_position, duration, slow, radius)


@rpc("authority", "call_remote", "reliable")
func sync_bomb_explosion(p_position: Vector2, blast_radius: float,
		scorch_duration: float, explosion_id: String, start_age: float) -> void:
	if not NetworkManager.is_client or not p_position.is_finite():
		return
	if not is_finite(blast_radius) or not is_finite(scorch_duration) \
			or not is_finite(start_age):
		return
	_spawn_bomb_explosion(p_position, blast_radius, scorch_duration,
		explosion_id, start_age, start_age < GameBombExplosion.ANIMATION_SECONDS)


func spawn_pickup(item_id: String, amount: int, p_position: Vector2, throw_velocity: Vector2 = Vector2.ZERO, p_pickup_id: String = "", lifetime: float = 0.0, pickup_delay: float = 0.0) -> GamePickup:
	if NetworkManager.is_client:
		return null
	if lifetime <= 0.0:
		# No caller lifetime = chest loot / dropped inventory /
		# death drop: it still expires, valuable loot lasts longer.
		lifetime = ground_loot_lifetime(item_id,
				str(ItemDB.get_item(item_id).get("type", "")))
	var data: Dictionary = {
		"id": p_pickup_id if not p_pickup_id.is_empty() else "Pickup_%d" % _next_pickup_id,
		"item_id": item_id,
		"amount": amount,
		"position": p_position,
		"throw_velocity": throw_velocity,
		"lifetime": lifetime,
		"pickup_delay": pickup_delay
	}
	_next_pickup_id += 1
	if NetworkManager.is_single:
		var pickup: GamePickup = _spawn_pickup(data) as GamePickup
		entities.call_deferred("add_child", pickup, true)
		# After the add, so the cap sweep counts this item too.
		_enforce_ground_loot_cap.call_deferred()
		return pickup
	# Выброшенные при смерти предметы приходят клиентам отдельным RPC,
	# поэтому не пропускаем их через MultiplayerSpawner второй раз.
	if throw_velocity.length_squared() > 0.0:
		var dropped_pickup: GamePickup = _spawn_pickup(data) as GamePickup
		entities.call_deferred("add_child", dropped_pickup, true)
		_enforce_ground_loot_cap.call_deferred()
		return dropped_pickup
	# MultiplayerSpawner may be triggered from an Area2D callback (for example,
	# when a chest opens). Defer it so physics queries have finished first.
	pickup_spawner.call_deferred("spawn", data)
	return null


func _spawn_pickup(data: Variant) -> Node:
	var pickup_data: Dictionary = data as Dictionary
	var pickup := PICKUP_SCENE.instantiate() as GamePickup
	pickup.name = str(pickup_data.get("id", "Pickup"))
	pickup.pickup_id = pickup.name
	pickup.item_id = str(pickup_data.get("item_id", "medkit"))
	pickup.amount = int(pickup_data.get("amount", 1))
	var pickup_position: Vector2 = pickup_data.get("position", Vector2.ZERO)
	var pickup_velocity: Vector2 = pickup_data.get("throw_velocity", Vector2.ZERO)
	pickup.global_position = pickup_position
	pickup.throw_velocity = pickup_velocity
	pickup.pickup_delay_seconds = maxf(0.0,
			float(pickup_data.get("pickup_delay", 0.0)))
	pickup.lifetime_seconds = maxf(0.0, float(pickup_data.get("lifetime", 0.0)))
	if pickup.lifetime_seconds <= 0.0:
		# Replicated death drops arrive through here without a
		# lifetime; they expire like everything else on the ground.
		pickup.lifetime_seconds = ground_loot_lifetime(pickup.item_id,
				str(ItemDB.get_item(pickup.item_id).get("type", "")))
	pickup.set_multiplayer_authority(1, true)
	if not NetworkManager.is_client:
		# Host/single owns the ground-loot cap; deferred so the
		# spawner has actually added the node before we count.
		_enforce_ground_loot_cap.call_deferred()
	return pickup


## Cap lying loot so a long run cannot carpet the map: over the
## limit, the oldest ordinary items go first, weapons/armor last;
## coins have their own (higher) cap. Host/single only; clients
## learn about removals via remove_pickup (spawner despawn also
## covers spawner-created nodes, the RPC covers thrown drops).
func _enforce_ground_loot_cap() -> void:
	if NetworkManager.is_client or not is_inside_tree():
		return
	var items: Array[GamePickup] = []
	var coins: Array[GamePickup] = []
	for node: Node in entities.get_children():
		if node is GamePickup and not (node as GamePickup).is_queued_for_deletion():
			var pickup := node as GamePickup
			if pickup.item_id == "coin":
				coins.append(pickup)
			else:
				items.append(pickup)
	_sweep_ground_loot(items, MAX_GROUND_PICKUPS)
	_sweep_ground_loot(coins, MAX_GROUND_COINS)


func _sweep_ground_loot(pickups: Array[GamePickup], cap: int) -> void:
	var excess: int = pickups.size() - cap
	if excess <= 0:
		return
	# Removal order: ordinary before valuable, oldest first; an
	# item that just landed (<1.5 s) is spared while older junk
	# exists, so a fresh drop never vanishes under the player.
	pickups.sort_custom(func(a: GamePickup, b: GamePickup) -> bool:
		var a_rank: int = (2 if a.is_valuable() else 0) \
				+ (1 if a.age_seconds() < 1.5 else 0)
		var b_rank: int = (2 if b.is_valuable() else 0) \
				+ (1 if b.age_seconds() < 1.5 else 0)
		if a_rank != b_rank:
			return a_rank < b_rank
		return a.age_seconds() > b.age_seconds())
	for i: int in excess:
		var pickup: GamePickup = pickups[i]
		if not NetworkManager.is_single:
			remove_pickup.rpc(pickup.pickup_id)
		pickup.expire_now()


@rpc("authority", "call_remote", "reliable")
func remove_pickup(pickup_id: String) -> void:
	var pickup: GamePickup = _find_pickup(pickup_id)
	if pickup != null:
		pickup.expire_now()


func collect_pickup_authoritative(pickup_id: String, player_id: int) -> void:
	var player: GamePlayer = _find_player(player_id)
	var pickup: GamePickup = _find_pickup(pickup_id)
	if player == null or pickup == null or player.global_position.distance_to(pickup.global_position) > 90.0:
		return
	if player.collect_item(pickup.item_id, pickup.amount):
		if not NetworkManager.is_single:
			# A full-inventory medkit swap happened on the host:
			# tell the owning client which slot now holds the
			# medkit (select it) and what was thrown out (toast).
			# The dropped item itself arrives via the drop RPC and
			# the inventory via this snapshot + replication.
			var swap: Dictionary = player.last_medkit_swap
			confirm_pickup.rpc(pickup_id, player_id,
					player.inventory.make_snapshot(), player.coins,
					int(swap.get("medkit_slot", -1)),
					str(swap.get("dropped_id", "")))
		pickup.server_collected()


@rpc("authority", "call_remote", "reliable")
func confirm_pickup(pickup_id: String, player_id: int, snapshot: Array, coin_total: int, medkit_slot: int = -1, dropped_id: String = "") -> void:
	var player: GamePlayer = _find_player(player_id)
	if player != null and player_id == NetworkManager.get_local_player_id():
		player.inventory.apply_snapshot(snapshot,
				medkit_slot if medkit_slot >= 0
				else player.current_weapon_slot)
		player.coins = coin_total
		if medkit_slot >= 0:
			player.select_inventory_slot(medkit_slot)
			var hud: Node = get_node_or_null("HUD")
			if hud != null and hud.has_method("show_medkit_swap"):
				hud.call("show_medkit_swap", dropped_id)
	var pickup: GamePickup = _find_pickup(pickup_id)
	if pickup != null:
		pickup.play_collected()


@rpc("any_peer", "call_remote", "reliable")
func request_action(action: Dictionary) -> void:
	if NetworkManager.is_host:
		handle_network_action(multiplayer.get_remote_sender_id(), action)


func handle_network_action(player_id: int, action: Dictionary) -> void:
	if not NetworkManager.is_single and not NetworkManager.is_host:
		return
	match str(action.get("type", "")):
		"pickup":
			collect_pickup_authoritative(str(action.get("entity_id", "")), player_id)
		"drop_item":
			var drop_player: GamePlayer = _find_player(player_id)
			if drop_player != null:
				drop_player.drop_inventory_slot(
						int(action.get("slot", -1)))
		"open_chest":
			var chest: GameChest = _find_chest(str(action.get("entity_id", "")))
			var player: GamePlayer = _find_player(player_id)
			if chest != null and player != null and player.global_position.distance_to(chest.global_position) <= 100.0:
				chest._open()
		"use_item":
			var item_player: GamePlayer = _find_player(player_id)
			if item_player != null:
				var requested_slot: int = int(action.get("slot", -1))
				var requested_item: Dictionary = item_player.inventory.get_slot(requested_slot)
				var requested_id: String = str(requested_item.get("id", ""))
				var item_data: Dictionary = ItemDB.get_item(requested_id)
				var raw_direction: Variant = action.get("direction", [])
				var aim_direction: Vector2 = item_player._get_aim_direction()
				var has_direction: bool = raw_direction is Array and (raw_direction as Array).size() == 2
				if has_direction:
					var direction_values: Array = raw_direction as Array
					if not (direction_values[0] is float or direction_values[0] is int) or not (direction_values[1] is float or direction_values[1] is int):
						return
					aim_direction = Vector2(float(direction_values[0]), float(direction_values[1]))
					if not aim_direction.is_finite() or aim_direction.length_squared() <= 0.001:
						return
				var directed_action: bool = str(item_data.get("use_action", "")) in ["throw", "place"] or str(item_data.get("type", "")) in ["throwable", "placeable"]
				if directed_action and not has_direction:
					return
				if requested_id == "noise_lure":
					throw_noise_lure(item_player, aim_direction.normalized(), requested_slot)
				elif requested_id == "tar_bomb":
					throw_resin_bomb(item_player, aim_direction.normalized(), requested_slot)
				else:
					item_player.use_item(requested_slot, aim_direction)
		"buy_supply":
			# Host re-validates offer, weapon, caps and coins; the
			# client claim is only which card was tapped.
			buy_supply_authoritative(player_id,
					str(action.get("offer", "")),
					str(action.get("weapon_id", "")))
		"reload":
			var reload_player: GamePlayer = _find_player(player_id)
			if reload_player != null:
				var weapon_id: String = str(action.get("weapon_id", ""))
				var loaded: int = reload_player._reload_weapon(weapon_id)
				confirm_reload.rpc_id(player_id, weapon_id, loaded, reload_player.inventory.make_snapshot())
		"melee_attack":
			var raw_direction: Variant = action.get("dir", [0.0, 0.0])
			if not raw_direction is Array or (raw_direction as Array).size() < 2:
				return
			var direction_values: Array = raw_direction as Array
			if not (direction_values[0] is float or direction_values[0] is int) \
					or not (direction_values[1] is float or direction_values[1] is int):
				return
			var direction: Vector2 = Vector2(
				float(direction_values[0]),
				float(direction_values[1])
			)
			if not direction.is_finite() or direction.length_squared() <= 0.001:
				return
			# Host re-checks weapon/ammo/cooldown and re-scans for the
			# target at the strike moment; client target claims are
			# never trusted, so walls stay opaque.
			perform_melee(player_id, direction)

@rpc("authority", "call_remote", "reliable")
func confirm_reload(weapon_id: String, loaded: int, snapshot: Array) -> void:
	var player: GamePlayer = _find_player(NetworkManager.get_local_player_id())
	if player != null:
		player.magazine[weapon_id] = loaded
		player.inventory.apply_snapshot(snapshot, player.current_weapon_slot)


func _find_pickup(pickup_id: String) -> GamePickup:
	for node: Node in entities.get_children():
		if node is GamePickup and (node as GamePickup).pickup_id == pickup_id:
			return node as GamePickup
	return null


func _find_combat_target(target_id: String) -> Node2D:
	if target_id.begins_with("player:"):
		return _find_player(int(target_id.trim_prefix("player:")))
	if target_id.begins_with("zombie:"):
		return _find_zombie(target_id.trim_prefix("zombie:"))
	if target_id.begins_with("node:"):
		var path: NodePath = NodePath(target_id.trim_prefix("node:"))
		return get_node_or_null(path) as Node2D
	return null


func _find_chest(chest_id: String) -> GameChest:
	for node: Node in entities.get_children():
		if node is GameChest and (node as GameChest).chest_id == chest_id:
			return node as GameChest
	return null


func _start_music() -> void:
	var track: AudioStreamOggVorbis = match_music.stream as AudioStreamOggVorbis
	if track != null:
		track.loop = true
	if match_music.stream != null:
		match_music.play()


func _on_exit_pressed() -> void:
	NetworkManager.leave_game()
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")


## --- In-run perks ------------------------------------------------------
## Wave-milestone 1-of-3 draft (scripts/perks.gd). Host/single drafts
## and validates; a client only sends the id it tapped. The pick is
## applied on the authoritative copy and replicated to every peer, so
## magnet/armor/dash effects agree everywhere. Single player pauses
## in the HUD while choosing; online the match keeps running.

func _supply_price_for(player: GamePlayer, offer_id: String) -> int:
	var base: int = supply_offer_price(offer_id)
	if player == null:
		return base
	return Perks.bargain_price(base, player.has_perk("field_bargain"),
			bool(_perk_bargain_first_buy.get(int(player.peer_id), false)))


func _offer_perks_to_all(reason: String = "wave") -> void:
	if NetworkManager.is_client or match_finished:
		return
	for player: GamePlayer in _all_players():
		if _is_player_alive(player):
			_offer_perk_to_player(player, reason)


## One milestone for one hero. If the previous offer is still open
## (online cards do not pause the match), the milestone queues and
## its cards open right after the current pick -- a milestone is
## never silently eaten by an unpicked offer.
func _offer_perk_to_player(player: GamePlayer, reason: String) -> void:
	if NetworkManager.is_client or match_finished or player == null:
		return
	var peer_id: int = int(player.peer_id)
	if _perk_offers.has(peer_id):
		var queued: Array = _perk_pending.get(peer_id, [])
		queued.append(reason)
		_perk_pending[peer_id] = queued
		return
	var offer: Array[String] = Perks.draft(player.perk_ids(), _perk_rng)
	_perk_offers[peer_id] = offer
	# Online the world does not pause for the cards: arm the
	# host-side deadline so an idle/AFK hero still gets a perk
	# and the next milestone is not blocked by a stale offer.
	var deadline: float = 0.0 if NetworkManager.is_single \
			else Perks.ONLINE_CHOICE_DEADLINE
	if deadline > 0.0:
		_perk_deadlines[peer_id] = deadline
	_perk_bargain_first_buy[peer_id] = true
	Analytics.track("perk_offered", {
		"wave": wave_number,
		"mode": "battle_royale" if is_battle_royale_mode() else "classic",
		"perk": offer[0] if not offer.is_empty() else "",
		"reason": reason,
	})
	if player.is_local:
		perk_offer_received.emit(offer, deadline, reason)
	elif NetworkManager.is_host:
		offer_perk_choice.rpc_id(peer_id, offer, deadline, reason)


## Battle Royale event milestone (Perks.BR_EVENT_*): the third perk
## is earned mid-match -- 15 personal kills or surviving until the
## zone has shrunk 65%, whichever first, once per hero. Checked on
## the kill (on_zombie_killed) and every tick for the zone line.
## Host/single only; a dead hero does not earn it posthumously.
func _tick_br_event_perks() -> void:
	if NetworkManager.is_client or match_finished or _br_waves_done \
			or not is_battle_royale_mode():
		return
	for player: GamePlayer in _all_players():
		_check_br_event_perk(player)


func _check_br_event_perk(player: GamePlayer) -> void:
	if player == null or not is_battle_royale_mode() \
			or not _is_player_alive(player):
		return
	var peer_id: int = int(player.peer_id)
	if bool(_br_event_perk_done.get(peer_id, false)):
		return
	var reason: String = Perks.br_event_reason(
			int(_perk_kills_by_player.get(peer_id, 0)),
			_zone_shrink_ratio)
	if reason.is_empty():
		return
	_br_event_perk_done[peer_id] = true
	_offer_perk_to_player(player, reason)


@rpc("authority", "call_remote", "reliable")
func offer_perk_choice(offer_ids: Array, deadline_seconds: float = 0.0,
		reason: String = "wave") -> void:
	if not NetworkManager.is_client:
		return
	var clean: Array = []
	for perk_id: Variant in offer_ids:
		if Perks.is_offerable(str(perk_id)):
			clean.append(str(perk_id))
	if not clean.is_empty():
		perk_offer_received.emit(clean, maxf(deadline_seconds, 0.0), reason)


## HUD entry point for the local hero's tap.
func choose_perk(perk_id: String) -> void:
	if NetworkManager.is_client:
		request_perk_choice.rpc_id(1, perk_id)
	else:
		var local_id: int = 1 if NetworkManager.is_single \
				else NetworkManager.get_local_player_id()
		_apply_perk_choice(local_id, perk_id)


@rpc("any_peer", "call_remote", "reliable")
func request_perk_choice(perk_id: String) -> void:
	if NetworkManager.is_host:
		_apply_perk_choice(multiplayer.get_remote_sender_id(), perk_id)


func _apply_perk_choice(peer_id: int, perk_id: String,
		auto_picked: bool = false) -> bool:
	if NetworkManager.is_client or match_finished:
		return false
	var offer: Array = _perk_offers.get(peer_id, [])
	if perk_id not in offer:
		return false # not offered (or already picked): ignore
	var player: GamePlayer = _find_player(peer_id)
	if player == null:
		return false
	_perk_offers.erase(peer_id)
	_perk_deadlines.erase(peer_id)
	if Perks.is_perk(perk_id):
		player.apply_perk(perk_id)
		if NetworkManager.is_host:
			sync_perks.rpc(peer_id, player.perk_ids())
	else:
		_apply_perk_filler(player, perk_id)
	Analytics.track("perk_chosen", {
		"wave": wave_number,
		"mode": "battle_royale" if is_battle_royale_mode() else "classic",
		"perk": perk_id,
		"auto": auto_picked,
	})
	if player.is_local:
		perk_choice_confirmed.emit(perk_id)
	elif NetworkManager.is_host:
		confirm_perk_choice.rpc_id(peer_id, perk_id)
	# A milestone that landed while these cards were open queues
	# behind them: its cards open now (deadline re-armed online).
	var queued: Array = _perk_pending.get(peer_id, [])
	if not queued.is_empty() and _is_player_alive(player):
		var next_reason: String = str(queued.pop_front())
		if queued.is_empty():
			_perk_pending.erase(peer_id)
		else:
			_perk_pending[peer_id] = queued
		_offer_perk_to_player(player, next_reason)
	return true


## Host-side online deadline: count every pending offer down and
## auto-pick one of its cards at zero (replicated like a tap, so
## the client's cards close with the usual confirmation). A hero
## who left mid-choice just loses the stale offer.
func _tick_perk_deadlines(delta: float) -> void:
	if _perk_deadlines.is_empty() or NetworkManager.is_client \
			or match_finished:
		return
	for peer_id_value: Variant in _perk_deadlines.keys():
		var peer_id: int = int(peer_id_value)
		var left: float = float(_perk_deadlines[peer_id]) - delta
		if left > 0.0:
			_perk_deadlines[peer_id] = left
			continue
		_perk_deadlines.erase(peer_id)
		var offer: Array = _perk_offers.get(peer_id, [])
		if offer.is_empty() or _find_player(peer_id) == null:
			_perk_offers.erase(peer_id)
			_perk_pending.erase(peer_id)
			continue
		_apply_perk_choice(peer_id, Perks.auto_pick(offer, _perk_rng), true)


func _apply_perk_filler(player: GamePlayer, filler_id: String) -> void:
	match filler_id:
		"filler_heal":
			player.heal(player.max_hp * 0.3)
		"filler_coins":
			player.coins += 75
		"filler_supply":
			player.inventory.add_item("tar_bomb", 1)
			player.inventory.add_item("pulse_beacon", 1)


@rpc("authority", "call_remote", "reliable")
func confirm_perk_choice(perk_id: String) -> void:
	if NetworkManager.is_client:
		perk_choice_confirmed.emit(perk_id)


@rpc("authority", "call_remote", "reliable")
func sync_perks(peer_id: int, perk_ids: Array) -> void:
	var player: GamePlayer = _find_player(peer_id)
	if player != null:
		player.set_perks(perk_ids)


## Kill credit for perks (host/single, called by the dying zombie).
func on_zombie_killed(attacker_id: int, at: Vector2, is_boss: bool,
		was_echo_stunned: bool) -> void:
	if NetworkManager.is_client or attacker_id <= 0:
		return
	var killer: GamePlayer = _find_player(attacker_id)
	if killer == null:
		return
	killer.on_perk_kill(is_boss)
	_note_eclipse_kill()
	_note_wind_kill()
	_note_portal_kill()
	_perk_kills_by_player[attacker_id] = \
			int(_perk_kills_by_player.get(attacker_id, 0)) + 1
	if is_battle_royale_mode():
		_check_br_event_perk(killer)
	# Resonance: a stunned zombie dying spreads +0.5 s stun to
	# stunned neighbours within 140 px (chain control, capped by
	# apply_echo_stun taking the max, never summing past the cap
	# of repeated refreshes on the same zombie in one pulse).
	if was_echo_stunned and killer.has_perk("echo_amp"):
		for node: Node in get_tree().get_nodes_in_group("enemy"):
			if node is GameZombie and not (node as GameZombie).dead:
				var zombie := node as GameZombie
				if zombie.is_echo_stunned() and not zombie.is_boss \
						and at.distance_to(zombie.global_position) <= 140.0:
					zombie.apply_echo_stun(
							zombie.echo_stun_remaining() + 0.5)
