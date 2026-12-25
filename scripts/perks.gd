extends RefCounted
class_name Perks

## In-run perk builds (owner roadmap 2026-12-24, backlog #1): at wave
## milestones the hero picks 1 of 3 perks that last only for this run
## and reset next match -- separate from the permanent coin tree.
## Every perk strengthens a combination of existing systems (dash,
## portals, tar, magnet, echo, armor, field shop) instead of flat
## +damage, so combinations carry the run. Perks are unique: no
## stacking, which keeps the pool readable and balanceable.
## Spec: goal hidden_files/perks/SPEC.md. Pure data + draft logic here;
## effects live in player.gd / game.gd / bullet.gd / pickup.gd.

const ALL_IDS: Array[String] = [
	"tar_trail", "kill_recharge", "portal_blast", "portal_dash",
	"ricochet", "magnet_greed", "echo_amp", "armor_nova",
	"field_bargain",
]
## When fewer than 3 perks remain unowned (long endless run), filler
## rewards fill the empty slots so a milestone is never a dead choice.
const FILLER_IDS: Array[String] = [
	"filler_heal", "filler_coins", "filler_supply",
]
const OFFER_SIZE: int = 3
## Online the match keeps running while cards are open, so an
## unpicked offer must not block the next milestone forever:
## the host auto-picks after this many seconds. Single player
## pauses instead and has no deadline.
const ONLINE_CHOICE_DEADLINE: float = 20.0
## Battle Royale event milestone (backlog #1 remainder): waves 1-2
## already grant a perk each; a third, earned one lands mid-match --
## 15 personal kills (aggression) or surviving until the zone has
## shrunk 65% of the way (patience), whichever comes first, once per
## hero. It arms the hero for the final circle instead of the match
## ending on the two wave picks alone.
const BR_EVENT_KILLS: int = 15
const BR_EVENT_ZONE_RATIO: float = 0.65

## Card data: EN name/description are translation keys (RU/SAH in
## LanguageManager), color is the card accent, tag names the synergy.
const DATA: Dictionary = {
	"tar_trail": {
		"name": "Tar Trail",
		"desc": "Your dash leaves sticky tar for 2.5 s. Koryagi in it crawl.",
		"tag": "DASH + TAR",
		"color": Color(0.62, 0.44, 0.26),
	},
	"kill_recharge": {
		"name": "Second Wind",
		"desc": "Every kill cuts your dash cooldown. A boss kill resets it fully.",
		"tag": "DASH + AGGRESSION",
		"color": Color(0.55, 0.68, 0.52),
	},
	"portal_blast": {
		"name": "Blast Exit",
		"desc": "Leaving a portal blasts koryagi away and stuns them.",
		"tag": "PORTALS + ECHO",
		"color": Color(0.72, 0.58, 0.78),
	},
	"portal_dash": {
		"name": "Portal Surge",
		"desc": "A portal resets your dash and speeds you up for 2 s.",
		"tag": "PORTALS + DASH",
		"color": Color(0.58, 0.66, 0.72),
	},
	"ricochet": {
		"name": "Ricochet",
		"desc": "Bullets bounce to a nearby koryaga. Full damage into slowed or stunned ones.",
		"tag": "SHOOTING + CONTROL",
		"color": Color(0.92, 0.66, 0.32),
	},
	"magnet_greed": {
		"name": "Greedy Magnet",
		"desc": "Bigger magnet that also pulls ammo and medkits. Coins heal you.",
		"tag": "MAGNET + ECONOMY",
		"color": Color(0.93, 0.78, 0.38),
	},
	"echo_amp": {
		"name": "Resonance",
		"desc": "Echo-stunned koryagi take +35% bullet damage; their death spreads the stun.",
		"tag": "ECHO + CONTROL",
		"color": Color(0.52, 0.72, 0.58),
	},
	"armor_nova": {
		"name": "Armor Shatter",
		"desc": "Armor protects more. A heavy hit knocks every koryaga around you back.",
		"tag": "ARMOR + TANK",
		"color": Color(0.78, 0.72, 0.62),
	},
	"field_bargain": {
		"name": "Field Bargain",
		"desc": "Field shop prices -25%. First buy after each milestone is half price again.",
		"tag": "SHOP + ECONOMY",
		"color": Color(0.62, 0.80, 0.46),
	},
	"filler_heal": {
		"name": "Second Breath",
		"desc": "Heal 30% of your max health right now.",
		"tag": "REWARD",
		"color": Color(0.90, 0.55, 0.48),
	},
	"filler_coins": {
		"name": "Coin Cache",
		"desc": "+75 coins right now.",
		"tag": "REWARD",
		"color": Color(0.93, 0.78, 0.38),
	},
	"filler_supply": {
		"name": "Supply Drop",
		"desc": "A tar bomb and an echo beacon, free.",
		"tag": "REWARD",
		"color": Color(0.62, 0.80, 0.46),
	},
}


static func is_perk(perk_id: String) -> bool:
	return perk_id in ALL_IDS


static func is_offerable(perk_id: String) -> bool:
	return DATA.has(perk_id)


static func perk_name(perk_id: String) -> String:
	return str(DATA.get(perk_id, {}).get("name", perk_id))


static func perk_desc(perk_id: String) -> String:
	return str(DATA.get(perk_id, {}).get("desc", ""))


static func perk_tag(perk_id: String) -> String:
	return str(DATA.get(perk_id, {}).get("tag", ""))


static func perk_color(perk_id: String) -> Color:
	return DATA.get(perk_id, {}).get("color", Color.WHITE)


## Big card icon (tools/generate_perk_icons.py): one silhouette per
## perk so the three cards read at a glance under the online 20 s
## deadline, before any description is read.
static func perk_icon_path(perk_id: String) -> String:
	return "res://sprites/ui/perks/" + perk_id + ".png"


## Milestone waves: classic 3/6/9/12/15 then every 5th (first pick
## before the wave-5 boss, 2-3 perks by mid-run); Battle Royale after
## waves 1 and 2 (wave 3 is the final wave, clearing it ends the match).
static func is_milestone_wave(wave: int, is_battle_royale: bool) -> bool:
	if wave <= 0:
		return false
	if is_battle_royale:
		return wave == 1 or wave == 2
	if wave <= 15:
		return wave % 3 == 0
	return wave % 5 == 0


## Which BR event milestone (if any) a hero just reached:
## "br_kills" / "br_zone" / "" -- kills win ties so the aggressive
## line is the one named on the cards. Pure, unit-tested.
static func br_event_reason(personal_kills: int,
		zone_shrink_ratio: float) -> String:
	if personal_kills >= BR_EVENT_KILLS:
		return "br_kills"
	if zone_shrink_ratio >= BR_EVENT_ZONE_RATIO:
		return "br_zone"
	return ""


## Draft 3 distinct offers for a hero: unowned perks shuffled with the
## caller's RNG (host-side online), fillers only when the pool runs dry.
static func draft(owned: Array, rng: RandomNumberGenerator) -> Array[String]:
	var pool: Array[String] = []
	for perk_id: String in ALL_IDS:
		if perk_id not in owned:
			pool.append(perk_id)
	# Fisher-Yates with the caller's RNG so tests/host seeds are stable.
	for i: int in range(pool.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var swap: String = pool[i]
		pool[i] = pool[j]
		pool[j] = swap
	var offer: Array[String] = []
	for perk_id: String in pool:
		if offer.size() >= OFFER_SIZE:
			break
		offer.append(perk_id)
	for filler_id: String in FILLER_IDS:
		if offer.size() >= OFFER_SIZE:
			break
		offer.append(filler_id)
	return offer


## Deadline auto-pick: one of the offered cards, caller's RNG
## (host-side online). Empty offer -> "" (nothing to pick).
static func auto_pick(offer: Array, rng: RandomNumberGenerator) -> String:
	if offer.is_empty():
		return ""
	return str(offer[rng.randi_range(0, offer.size() - 1)])


## Field Bargain pricing: -25% always, first buy after a milestone
## another -50%, never below 10 coins. Pure, unit-tested.
static func bargain_price(base_price: int, has_bargain: bool,
		first_after_milestone: bool) -> int:
	if base_price < 0 or not has_bargain:
		return base_price
	var price: float = float(base_price) * 0.75
	if first_after_milestone:
		price *= 0.5
	return maxi(10, int(round(price)))
