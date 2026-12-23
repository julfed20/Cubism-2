extends SceneTree
## Regression: anonymous analytics (owner request 2026-12-23). Only
## whitelisted game events with slug/number props may be recorded; names
## and free text are dropped, the queue is capped, opt-out stops
## recording, and nothing is uploaded while ENDPOINT is empty.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	var script: GDScript = load("res://autoloads/Analytics.gd")
	_check(script.ENDPOINT.is_empty(),
		"analytics: no upload endpoint may ship before owner approval")
	_check(script.is_slug("battle_royale") and script.is_slug("1.0.35"),
		"analytics: enum slugs must pass")
	_check(not script.is_slug("Player Name") and not script.is_slug("")
			and not script.is_slug("a".repeat(33)),
		"analytics: names/free text must be rejected")
	_check(script.slugify("Out of lives") == "out_of_lives",
		"analytics: reason slugify wrong")
	_check(script.slugify("Ring cleared") == "ring_cleared",
		"analytics: ring reason slugify wrong")

	var dir: String = "user://analytics_test"
	DirAccess.make_dir_recursive_absolute(dir)
	var node: Node = script.new()
	node.state_path = dir + "/state.cfg"
	node.queue_path = dir + "/events.jsonl"
	node.force_enabled = true
	root.add_child(node)
	await process_frame

	var events: Array = node.queued_events()
	_check(events.size() == 1
			and str(events[0].get("event", "")) == "session_start",
		"analytics: session_start must be recorded once")
	var props: Dictionary = events[0].get("props", {})
	_check(int(props.get("session_number", 0)) == 1
			and int(props.get("days_since_install", -1)) == 0
			and not bool(props.get("returned_next_day", true)),
		"analytics: first session props wrong: %s" % str(props))
	_check(str(events[0].get("install", "")).length() == 16,
		"analytics: install id must be a random 16-hex token")

	# Whitelist: unknown event dropped, unknown key and free text dropped,
	# legitimate funnel props kept.
	node.track("player_name_leak", {"mode": "classic"})
	node.track("match_end", {"won": false, "reason": "out_of_lives",
		"wave": 7, "map": "island", "player_name": "secret",
		"mode": "Classic Mode With Spaces"})
	events = node.queued_events()
	_check(events.size() == 2, "analytics: unknown event must be dropped")
	props = events[1].get("props", {})
	_check(int(props.get("wave", 0)) == 7
			and str(props.get("reason", "")) == "out_of_lives"
			and not props.has("player_name") and not props.has("mode"),
		"analytics: props must be whitelisted/slugged: %s" % str(props))

	# Opt-out stops recording; payload is local-only, flush is a no-op.
	node.set_opt_out(true)
	node.track("shop_opened", {})
	_check(node.queued_events().size() == 2,
		"analytics: opt-out must stop recording")
	node.set_opt_out(false)
	_check(not node.flush(), "analytics: flush must not claim an upload")
	var payload: Dictionary = node.build_payload()
	_check((payload.get("events", []) as Array).size() == 2,
		"analytics: payload must carry the queued events")

	# Queue cap: oldest events drop, newest survive.
	for i: int in script.MAX_QUEUED_EVENTS + 5:
		node.track("wave_reached", {"wave": i})
	events = node.queued_events()
	_check(events.size() == script.MAX_QUEUED_EVENTS,
		"analytics: queue must cap at %d" % script.MAX_QUEUED_EVENTS)
	_check(int((events[-1].get("props", {}) as Dictionary).get("wave", -1))
			== script.MAX_QUEUED_EVENTS + 4,
		"analytics: newest event must survive the cap")

	node.queue_free()
	await process_frame
	DirAccess.remove_absolute(dir + "/state.cfg")
	DirAccess.remove_absolute(dir + "/events.jsonl")
	DirAccess.remove_absolute(dir)
	print("analytics_test failures: %d" % failures)
	quit(0 if failures == 0 else 1)
