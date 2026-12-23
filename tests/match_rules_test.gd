extends SceneTree
# Regression: honest match-end rules (backlog task 2). BR victory depends
# on players; classic is endless and ends only when lives run out.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	var game_script: GDScript = load("res://scripts/game.gd")
	# BR multiplayer: clearing zombies while a rival lives is NOT a win.
	var v: Dictionary = game_script.evaluate_match_end(true, 2, 2, true, 0, true, 60.0, 20)
	_check(not bool(v.get("finished", true)), "BR: rival alive + no zombies must not finish")
	# Last survivor wins; the eliminated local player loses.
	v = game_script.evaluate_match_end(true, 1, 3, true, 5, false, 60.0, 0)
	_check(bool(v.get("finished", false)) and bool(v.get("won", false)), "BR: sole survivor wins")
	v = game_script.evaluate_match_end(true, 1, 3, false, 5, false, 60.0, 0)
	_check(bool(v.get("finished", false)) and not bool(v.get("won", true)), "BR: eliminated player loses")
	# Everybody dead = draw; timer with rivals left = draw, never victory.
	v = game_script.evaluate_match_end(true, 0, 2, false, 5, false, 60.0, 0)
	_check(bool(v.get("draw", false)), "BR: no survivors is a draw")
	v = game_script.evaluate_match_end(true, 2, 2, true, 3, false, 0.0, 0)
	_check(bool(v.get("finished", false)) and bool(v.get("draw", false)) and not bool(v.get("won", true)),
		"BR: timer expiry with rivals left is a draw")
	# Single-player BR: only clearing the final wave wins.
	v = game_script.evaluate_match_end(true, 1, 1, true, 0, false, 60.0, 9)
	_check(not bool(v.get("finished", true)), "BR solo: waves remain, no early win")
	v = game_script.evaluate_match_end(true, 1, 1, true, 0, true, 60.0, 9)
	_check(bool(v.get("won", false)), "BR solo: final wave cleared wins")
	v = game_script.evaluate_match_end(true, 1, 1, true, 4, true, 30.0, 24)
	_check(bool(v.get("won", false)),
			"BR solo: final wave quota met wins despite ambient stragglers")
	v = game_script.evaluate_match_end(true, 1, 1, true, 4, false, 0.0, 9)
	_check(bool(v.get("draw", false)) and not bool(v.get("won", true)), "BR solo: timer alone is not a win")
	# Classic endless: kills and the clock never end the run; only
	# running out of lives does.
	v = game_script.evaluate_match_end(false, 1, 1, true, 3, false, 0.0, 500, 2)
	_check(not bool(v.get("finished", true)), "Classic: 500 kills, no time left, lives remain -> still playing")
	v = game_script.evaluate_match_end(false, 0, 1, false, 3, false, 0.0, 500, 0)
	_check(bool(v.get("finished", false)) and not bool(v.get("won", true))
		and str(v.get("reason", "")) == "Out of lives", "Classic: out of lives loses")
	v = game_script.evaluate_match_end(false, 0, 1, false, 3, false, 40.0, 3, 1)
	_check(not bool(v.get("finished", true)), "Classic: dead but a life remains -> respawn, not defeat")
	v = game_script.evaluate_match_end(false, 0, 0, false, 3, false, 40.0, 3, 0)
	_check(not bool(v.get("finished", true)), "Classic: empty arena never ends the match")
	print("match_rules_test failures: %d" % failures)
	quit(0 if failures == 0 else 1)
