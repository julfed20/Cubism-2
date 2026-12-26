extends SceneTree
## Regression: anonymous analytics (owner request 2026-12-23, upload to
## the owner's PostHog EU project approved 2026-12-24). Only whitelisted
## game events with slug/number props may be recorded; names and free
## text are dropped, the queue is capped, opt-out stops recording and
## deletes the unsent queue, the batch payload is personless with IP/geo
## NOT suppressed (owner decision 2026-12-26: know who played),
## IP/geo, and the queue is cleared only for server-accepted events.
## No real network here: upload is pointed at an unreachable local
## endpoint and completion is simulated.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	var script: GDScript = load("res://autoloads/Analytics.gd")
	_check(script.ENDPOINT == "https://eu.i.posthog.com/batch/",
		"analytics: upload must go to the owner's PostHog EU project")
	_check(script.PROJECT_TOKEN.begins_with("phc_")
			and script.PROJECT_TOKEN.length() > 20,
		"analytics: write-only project token must ship in the client")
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
	node.endpoint = ""  # no network in tests unless a case opts in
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
	# Tech metrics + FTUE props on session_start (ANALYTICS.md).
	_check(bool(props.get("first_launch", false))
			and not bool(props.get("prev_crashed", true))
			and props.has("load_ms"),
		"analytics: first session needs first_launch/load_ms, no crash: %s"
		% str(props))
	# Early-stage attribution (owner 2026-12-25): session/source on
	# the event, device facts on session_start, source-tag and
	# browser parsing slug-only.
	_check(str(props.get("session", "")).length() == 16
			and str(props.get("source", "")) == "direct"
			and props.has("os_version") and props.has("screen_w")
			and props.has("touch") and props.has("tz_offset_min"),
		"analytics: session_start needs attribution props: %s" % str(props))
	_check(script.parse_source_tag("?src=apollo") == "apollo"
			and script.parse_source_tag("?utm=x&source=Vadim%20Games")
				== "vadim_games"
			and script.parse_source_tag("") == "direct"
			and script.parse_source_tag("?src=") == "direct"
			and script.parse_source_tag("?other=apollo") == "direct",
		"analytics: source tag parsing wrong")
	_check(script.browser_slug_from_ua(
				"Mozilla/5.0 Chrome/120.0 Safari/537.36 Edg/120.0") == "edge"
			and script.browser_slug_from_ua(
				"Mozilla/5.0 Chrome/120.0 Safari/537.36") == "chrome"
			and script.browser_slug_from_ua(
				"Mozilla/5.0 Firefox/121.0") == "firefox"
			and script.browser_slug_from_ua(
				"Mozilla/5.0 Version/17.0 Safari/605.1") == "safari"
			and script.browser_slug_from_ua("") == "",
		"analytics: browser slug parsing wrong")
	_check("heartbeat" in script.EVENTS
			and "match_start" in script.IMMEDIATE_EVENTS
			and "heartbeat" in script.IMMEDIATE_EVENTS,
		"analytics: heartbeat + immediate flush list wrong")
	node.set_context("classic", "island", 7, "match")
	node._send_heartbeat()
	events = node.queued_events()
	var hb: Dictionary = events[-1].get("props", {})
	_check(str(events[-1].get("event", "")) == "heartbeat"
			and str(hb.get("mode", "")) == "classic"
			and int(hb.get("wave", 0)) == 7
			and str(hb.get("state", "")) == "match"
			and str(hb.get("session", ""))
				== str(props.get("session", "x")),
		"analytics: heartbeat context wrong: %s" % str(hb))
	# Remove the heartbeat again: the queue-size checks below count
	# from a known state.
	var lines: Array[String] = node._queue_lines()
	lines.remove_at(lines.size() - 1)
	node._write_queue_lines(lines)
	_check(script.fps_bucket(12.0) == "lt30"
			and script.fps_bucket(30.0) == "30_44"
			and script.fps_bucket(44.9) == "30_44"
			and script.fps_bucket(45.0) == "45_58"
			and script.fps_bucket(58.9) == "45_58"
			and script.fps_bucket(59.0) == "60_plus",
		"analytics: fps_bucket bands wrong")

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

	# Batch payload: personless, IP/geo not suppressed, whitelisted props.
	var payload: Dictionary = node.build_batch_payload(node.queued_events())
	var batch: Array = payload.get("batch", [])
	_check(str(payload.get("api_key", "")) == script.PROJECT_TOKEN
			and batch.size() == 2,
		"analytics: batch must carry api_key and the queued events")
	var sent_props: Dictionary = (batch[1] as Dictionary).get("properties", {})
	_check(sent_props.get("$process_person_profile") == false
			and not sent_props.has("$geoip_disable")
			and not sent_props.has("$ip")
			and not sent_props.has("player_name"),
		"analytics: batch must be personless, IP/geo unsuppressed: %s" % str(sent_props))
	_check(str((batch[1] as Dictionary).get("distinct_id", "")).length() == 16
			and str((batch[1] as Dictionary).get("timestamp", "")).ends_with("Z"),
		"analytics: batch event needs install id + UTC timestamp")

	# Flush guards: no endpoint / uploads not allowed -> nothing starts.
	_check(not node.flush(), "analytics: flush without endpoint must not start")
	node.endpoint = "http://127.0.0.1:9/batch/"
	_check(not node.flush(),
		"analytics: flush must not start until uploads are allowed")

	# Failure keeps the queue; success clears exactly the sent events,
	# including keeping one recorded while the request was in flight.
	node.allow_upload = true
	_check(node.flush(), "analytics: flush must start a request")
	_check(not node.flush(), "analytics: second flush while in flight")
	node.track("shop_opened", {})
	node._on_flush_completed(HTTPRequest.RESULT_CANT_CONNECT, 0,
		PackedStringArray(), PackedByteArray())
	node._http.cancel_request()  # the real request never leaves the box
	_check(node.queued_events().size() == 3,
		"analytics: failed upload must keep the whole queue")
	_check(node.flush(), "analytics: flush must retry after a failure")
	node.track("wave_reached", {"wave": 8})
	# In production the completion callback means the request is
	# done; cancel the real one so the deferred tail re-flush can
	# start, exactly as it would after a real completion.
	node._http.cancel_request()
	node._on_flush_completed(HTTPRequest.RESULT_SUCCESS, 200,
		PackedStringArray(), PackedByteArray())
	await process_frame
	_check(node._flush_in_flight,
		"analytics: in-flight tail must re-flush right after success")
	node._http.cancel_request()
	events = node.queued_events()
	_check(events.size() == 1
			and str(events[0].get("event", "")) == "wave_reached",
		"analytics: success clears sent events, keeps in-flight ones")

	# Opt-out stops recording, deletes the unsent queue, blocks flush.
	node.set_opt_out(true)
	_check(node.is_opted_out() and node.queued_events().is_empty(),
		"analytics: opt-out must delete the unsent queue")
	node.track("shop_opened", {})
	_check(node.queued_events().is_empty() and not node.flush(),
		"analytics: opt-out must stop recording and uploading")
	node.set_opt_out(false)

	# FTUE funnel: ftue_step is whitelisted, first_time fires once per
	# milestone, and opting out does not burn a milestone.
	node.track("ftue_step", {"step": "move", "duration_s": 4})
	events = node.queued_events()
	_check(events.size() == 1
			and str((events[0].get("props", {}) as Dictionary)
				.get("step", "")) == "move",
		"analytics: ftue_step must be recorded: %s" % str(events))
	_check(node.first_time("match") and not node.first_time("match"),
		"analytics: first_time must fire exactly once")
	_check(node.first_time("shop"),
		"analytics: first_time milestones are independent")
	node.set_opt_out(true)
	_check(not node.first_time("upgrade"),
		"analytics: opt-out must not mark first_time")
	node.set_opt_out(false)
	_check(node.first_time("upgrade"),
		"analytics: milestone survives an opt-out period")
	_check(not node.first_time("Bad Flag!"),
		"analytics: first_time flag must be a slug")

	# Queue cap: oldest events drop, newest survive.
	for i: int in script.MAX_QUEUED_EVENTS + 5:
		node.track("wave_reached", {"wave": i})
	events = node.queued_events()
	_check(events.size() == script.MAX_QUEUED_EVENTS,
		"analytics: queue must cap at %d" % script.MAX_QUEUED_EVENTS)
	_check(int((events[-1].get("props", {}) as Dictionary).get("wave", -1))
			== script.MAX_QUEUED_EVENTS + 4,
		"analytics: newest event must survive the cap")

	# Crash proxy: a previous session that never sent session_end
	# (clean_exit left false) is reported as prev_crashed next launch,
	# and first_launch is false from the second session on.
	node.queue_free()
	await process_frame
	var state := ConfigFile.new()
	state.load(dir + "/state.cfg")
	state.set_value("analytics", "clean_exit", false)
	state.save(dir + "/state.cfg")
	DirAccess.remove_absolute(dir + "/events.jsonl")
	var node2: Node = script.new()
	node2.state_path = dir + "/state.cfg"
	node2.queue_path = dir + "/events.jsonl"
	node2.force_enabled = true
	node2.endpoint = ""
	root.add_child(node2)
	await process_frame
	events = node2.queued_events()
	props = events[0].get("props", {}) if not events.is_empty() else {}
	_check(events.size() == 1
			and int(props.get("session_number", 0)) == 2
			and not bool(props.get("first_launch", true))
			and bool(props.get("prev_crashed", false)),
		"analytics: crashed previous session must be reported: %s"
		% str(props))
	node2.queue_free()
	await process_frame
	DirAccess.remove_absolute(dir + "/state.cfg")
	DirAccess.remove_absolute(dir + "/events.jsonl")
	DirAccess.remove_absolute(dir)
	print("analytics_test failures: %d" % failures)
	quit(0 if failures == 0 else 1)
