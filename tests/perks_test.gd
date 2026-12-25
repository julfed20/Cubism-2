extends SceneTree
## Regression: in-run perk builds (backlog #1). Milestone waves, the
## 1-of-3 draft (distinct, unowned, fillers when the pool runs dry),
## unique application, host validation of picks, and the pure effect
## math (magnet radius, armor cap, bargain pricing, kill recharge).

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	# Milestones: classic 3/6/9/12/15 then every 5th; BR waves 1-2.
	for wave: int in [3, 6, 9, 12, 15, 20, 25, 40]:
		_check(Perks.is_milestone_wave(wave, false),
				"perks: classic wave %d must be a milestone" % wave)
	for wave: int in [1, 2, 4, 5, 7, 10, 16, 18, 21]:
		_check(not Perks.is_milestone_wave(wave, false),
				"perks: classic wave %d must not be a milestone" % wave)
	_check(Perks.is_milestone_wave(1, true)
			and Perks.is_milestone_wave(2, true)
			and not Perks.is_milestone_wave(3, true),
			"perks: BR milestones are waves 1 and 2 only")

	# BR event milestone: 15 personal kills or zone shrunk 65%,
	# whichever first; kills named on a tie.
	_check(Perks.br_event_reason(14, 0.64) == "",
			"perks: BR event must not fire early")
	_check(Perks.br_event_reason(15, 0.0) == "br_kills",
			"perks: 15 kills must earn the BR event perk")
	_check(Perks.br_event_reason(0, 0.65) == "br_zone",
			"perks: surviving the shrink must earn the BR event perk")
	_check(Perks.br_event_reason(20, 0.9) == "br_kills",
			"perks: kills win the tie")

	# Draft: 3 distinct unowned perks; fillers only when pool is dry.
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var offer: Array[String] = Perks.draft([], rng)
	_check(offer.size() == 3, "perks: offer must have 3 cards")
	var seen: Dictionary = {}
	for perk_id: String in offer:
		_check(Perks.is_perk(perk_id), "perks: fresh offer is real perks")
		_check(not seen.has(perk_id), "perks: offer cards are distinct")
		seen[perk_id] = true
	var almost_all: Array = Perks.ALL_IDS.duplicate()
	almost_all.erase("ricochet")
	var late_offer: Array[String] = Perks.draft(almost_all, rng)
	_check(late_offer.size() == 3 and "ricochet" in late_offer,
			"perks: last unowned perk must be offered: %s" % str(late_offer))
	var filler_count: int = 0
	for perk_id: String in late_offer:
		if perk_id in Perks.FILLER_IDS:
			filler_count += 1
	_check(filler_count == 2, "perks: dry pool fills with 2 rewards")
	var full_offer: Array[String] = Perks.draft(
			Perks.ALL_IDS.duplicate(), rng)
	_check(full_offer.size() == 3
			and full_offer[0] in Perks.FILLER_IDS,
			"perks: exhausted pool offers only rewards")

	# Every perk/filler has card data (name/desc/tag) for the HUD.
	for perk_id: String in Perks.ALL_IDS + Perks.FILLER_IDS:
		_check(not Perks.perk_name(perk_id).is_empty()
				and not Perks.perk_desc(perk_id).is_empty()
				and not Perks.perk_tag(perk_id).is_empty(),
				"perks: card data missing for %s" % perk_id)

	# Online deadline auto-pick: always one of the offered cards.
	# Every perk and filler reward has a big card icon that loads:
	# the cards must read at a glance under the online deadline.
	for perk_id: String in Perks.ALL_IDS + Perks.FILLER_IDS:
		var icon: Texture2D = load(Perks.perk_icon_path(perk_id))
		_check(icon != null and icon.get_width() >= 96
				and icon.get_height() >= 96,
				"perks: card icon must load big for " + perk_id)
	_check(Perks.ONLINE_CHOICE_DEADLINE >= 10.0,
			"perks: online deadline must leave time to read cards")
	for i: int in range(30):
		_check(Perks.auto_pick(["ricochet", "echo_amp"], rng)
				in ["ricochet", "echo_amp"],
				"perks: auto-pick must stay inside the offer")
	_check(Perks.auto_pick([], rng) == "",
			"perks: auto-pick of an empty offer is empty")

	# Bargain pricing: -25%, first-after-milestone another -50%, floor 10.
	_check(Perks.bargain_price(100, false, true) == 100,
			"perks: no bargain perk, no discount")
	_check(Perks.bargain_price(100, true, false) == 75,
			"perks: bargain -25% wrong")
	_check(Perks.bargain_price(100, true, true) == 38,
			"perks: bargain first-buy stacking wrong")
	_check(Perks.bargain_price(12, true, true) == 10,
			"perks: bargain price floor is 10")

	# Player-side application and effect math on a real hero node.
	var player_scene: PackedScene = load("res://scenes/objects/Player.tscn")
	var player: GamePlayer = player_scene.instantiate()
	root.add_child(player)
	await process_frame
	_check(player.perk_ids().is_empty(), "perks: hero starts perkless")
	_check(player.apply_perk("magnet_greed"), "perks: apply works")
	_check(not player.apply_perk("magnet_greed"),
			"perks: perks are unique, no stacking")
	_check(not player.apply_perk("filler_coins"),
			"perks: fillers are not perks")
	_check(is_equal_approx(player.coin_magnet_radius(), 175.0 * 1.6),
			"perks: greedy magnet radius +60%% wrong: %f"
			% player.coin_magnet_radius())

	# Armor Shatter: +10% but the 45% cap holds.
	player.apply_perk("armor_nova")
	_check(player.get_armor_reduction() == 0.0,
			"perks: armor bonus needs worn armor")
	player.equipped_armor = {"head": "combat_helmet",
			"chest": "steel_chestplate"}
	_check(player.get_armor_reduction() <= 0.45 + 0.0001,
			"perks: armor cap 45%% must hold, got %f"
			% player.get_armor_reduction())

	# Second Wind: kill cuts 0.5 s, floor 0.6, boss resets fully.
	player.apply_perk("kill_recharge")
	player._dash_cooldown_timer = 2.0
	player.on_perk_kill(false)
	_check(is_equal_approx(player._dash_cooldown_timer, 1.5),
			"perks: kill must cut dash cooldown by 0.5")
	player.on_perk_kill(false)
	_check(is_equal_approx(player._dash_cooldown_timer, 1.5),
			"perks: kill cut is rate-limited")
	player._perk_kill_cut_cooldown = 0.0
	player._dash_cooldown_timer = 0.7
	player.on_perk_kill(false)
	_check(is_equal_approx(player._dash_cooldown_timer, 0.6),
			"perks: kill cut floor is 0.6 s")
	player._dash_cooldown_timer = 2.0
	player.on_perk_kill(true)
	_check(player._dash_cooldown_timer == 0.0,
			"perks: boss kill resets dash fully")

	# Portal Surge: reset + speed burst, reset rate-limited.
	player.apply_perk("portal_dash")
	player._dash_cooldown_timer = 2.0
	player.on_portal_exit_perks()
	_check(player._dash_cooldown_timer == 0.0
			and is_equal_approx(player.perk_speed_multiplier(), 1.25),
			"perks: portal surge resets dash and speeds up")
	player._dash_cooldown_timer = 2.0
	player.on_portal_exit_perks()
	_check(player._dash_cooldown_timer == 2.0,
			"perks: portal dash reset is rate-limited")

	# Greedy Magnet coin heal: 25 coins -> +2 HP.
	player.hp = 50.0
	player.health.set("current_health", 50.0)
	player.collect_item("coin", 25)
	_check(float(player.health.get("current_health")) >= 52.0,
			"perks: 25 coins must heal 2 HP")
	player.queue_free()
	await process_frame

	# Host validation: only offered ids apply, exactly once.
	var game_scene: PackedScene = load("res://scenes/Game.tscn")
	if game_scene != null:
		var game: Node = game_scene.instantiate()
		root.add_child(game)
		await process_frame
		await process_frame
		var heroes: Array = game.call("_all_players")
		if not heroes.is_empty():
			var hero: GamePlayer = heroes[0]
			var peer_id: int = int(hero.peer_id)
			game.set("_perk_offers", {peer_id: ["ricochet", "tar_trail",
					"echo_amp"]})
			_check(not bool(game.call("_apply_perk_choice", peer_id,
					"armor_nova")),
					"perks: unoffered pick must be rejected")
			_check(bool(game.call("_apply_perk_choice", peer_id,
					"ricochet")), "perks: offered pick must apply")
			_check(hero.has_perk("ricochet"),
					"perks: applied perk must land on the hero")
			_check(not bool(game.call("_apply_perk_choice", peer_id,
					"tar_trail")),
					"perks: one pick per milestone only")
			# Online deadline: not yet -> offer stands; expired -> host
			# auto-picks from the offer and clears offer + deadline.
			game.set("_perk_offers", {peer_id: ["tar_trail", "echo_amp",
					"portal_blast"]})
			game.set("_perk_deadlines", {peer_id: 5.0})
			game.call("_tick_perk_deadlines", 1.0)
			_check((game.get("_perk_offers") as Dictionary).has(peer_id),
					"perks: offer must stand before the deadline")
			game.call("_tick_perk_deadlines", 10.0)
			_check(not (game.get("_perk_offers") as Dictionary).has(peer_id)
					and (game.get("_perk_deadlines") as Dictionary).is_empty(),
					"perks: deadline must clear offer and timer")
			var auto_got: int = 0
			for perk_id: String in ["tar_trail", "echo_amp", "portal_blast"]:
				if hero.has_perk(perk_id):
					auto_got += 1
			_check(auto_got == 1,
				"perks: deadline must auto-apply exactly one offered perk")
			# A hero who left mid-choice: stale offer dropped, no crash.
			game.set("_perk_offers", {999999: ["ricochet"]})
			game.set("_perk_deadlines", {999999: 0.1})
			game.call("_tick_perk_deadlines", 1.0)
			_check((game.get("_perk_offers") as Dictionary).is_empty(),
					"perks: departed hero's stale offer must be dropped")
			# Milestone queue: a milestone landing while cards are
			# open is not eaten -- it opens after the current pick.
			game.set("_perk_offers", {peer_id: ["ricochet", "echo_amp",
					"portal_blast"]})
			game.call("_offer_perk_to_player", hero, "br_kills")
			_check((game.get("_perk_pending") as Dictionary)
					.get(peer_id, []) == ["br_kills"],
					"perks: milestone during open cards must queue")
			_check(bool(game.call("_apply_perk_choice", peer_id,
					"ricochet")),
					"perks: pick with queued milestone must apply")
			_check((game.get("_perk_offers") as Dictionary).has(peer_id)
					and (game.get("_perk_pending") as Dictionary)
						.is_empty(),
					"perks: queued milestone must open after the pick")
			game.set("_perk_offers", {})
			game.set("_perk_deadlines", {})
			# BR event perk: fires once per hero, by kills or zone.
			var saved_mode: String = NetworkManager.game_mode
			NetworkManager.game_mode = "battle_royale"
			game.set("_perk_kills_by_player", {peer_id: 14})
			game.set("_zone_shrink_ratio", 0.0)
			game.call("_check_br_event_perk", hero)
			_check((game.get("_perk_offers") as Dictionary).is_empty(),
					"perks: BR event must wait for the 15th kill")
			game.set("_perk_kills_by_player", {peer_id: 15})
			game.call("_check_br_event_perk", hero)
			_check((game.get("_perk_offers") as Dictionary).has(peer_id),
					"perks: 15th kill must open the bonus draft")
			game.set("_perk_offers", {})
			game.set("_perk_deadlines", {})
			game.set("_zone_shrink_ratio", 0.9)
			game.call("_check_br_event_perk", hero)
			_check((game.get("_perk_offers") as Dictionary).is_empty(),
					"perks: BR event perk is once per hero")
			NetworkManager.game_mode = saved_mode
			# HUD countdown: visible with a deadline, hidden without.
			var hud: Node = game.get_node_or_null("HUD")
			if hud != null:
				# Perks teach themselves when their time comes
				# (owner 2026-12-24): first offer ever explains,
				# after a card is taken the lesson never repeats.
				var saved_tips: Dictionary = \
						GameState.context_tips_done.duplicate()
				GameState.context_tips_done.erase("perk_first")
				hud.call("_on_perk_offer", ["ricochet", "echo_amp",
						"portal_dash"], 14.0)
				var subtitle: Label = hud.get("_perk_subtitle_label")
				# Compare against the translated lesson, not the
				# English literal: the saved language may be RU/SAH.
				var lesson: String = TranslationServer.translate(
						"Choose 1 of 3 perks \u2014 it stays for this run!")
				_check(subtitle != null and subtitle.text == lesson,
						"perks: first offer must explain perks, got %s"
						% (subtitle.text if subtitle != null else "none"))
				GameState.mark_context_tip_done("perk_first")
				hud.call("_on_perk_offer", ["ricochet", "echo_amp",
						"portal_dash"], 14.0)
				_check(subtitle.text != lesson,
						"perks: perk lesson must not repeat")
				GameState.context_tips_done = saved_tips
				GameState._save_progress()
				var timer_label: Label = hud.get("_perk_timer_label")
				_check(timer_label != null and timer_label.visible
						and "14" in timer_label.text,
						"perks: HUD must show the online countdown")
				var card_icon: TextureRect = hud.get_node_or_null(
						"PerkOverlay") 						.find_child("PerkIcon", true, false) 						as TextureRect
				_check(card_icon != null and card_icon.texture != null
						and card_icon.custom_minimum_size.y >= 80.0,
						"perks: HUD card must show a big perk icon")
				hud.call("_tick_perk_timer", 10.0)
				_check("4" in timer_label.text,
						"perks: HUD countdown must tick down")
				hud.call("_on_perk_confirmed", "ricochet")
				_check(not timer_label.visible,
						"perks: countdown hides once a perk is confirmed")
				hud.get_tree().paused = false
		game.queue_free()
		await process_frame

	print("perks_test failures: %d" % failures)
	quit(0 if failures == 0 else 1)
