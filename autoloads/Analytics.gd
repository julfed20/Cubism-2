extends Node
## Lightweight anonymous in-game analytics (owner request 2026-12-23).
##
## Purpose: see where players get stuck, get bored and quit, where they
## die (wave/mode/map), how long sessions last, whether the first-launch
## ring and the tutorial are finished, whether the boss is reached,
## whether the shop is opened, and whether players come back the next
## day -- so the exact leaving places can be fixed and retention numbers
## can be shown to a publisher.
##
## Privacy rules, enforced here rather than by convention:
## - Game events only. Event names and property keys are whitelisted;
##   anything else is dropped, so a future call site cannot accidentally
##   log a player name, a room code or free text.
## - Property values are numbers, booleans or short enum-like slugs
##   ([a-z0-9_.-], max 32 chars). Everything else is dropped.
## - The only identifier is a random install id generated on this
##   device (needed to tell "same player returned on day 2" from "a new
##   player"); it is not derived from any account, device or network id.
## - Upload (owner decision 2026-12-24, "send the analytics to
##   yourself"): batches go to the owner's PostHog EU Cloud project,
##   operated by Muse, who reads retention/death-wave findings and
##   reports them. The project token below is write-only by design and
##   safe to ship in the client. Events carry
##   "$process_person_profile": false, "$geoip_disable": true and
##   "$ip": null, and the project discards client IPs, so no person
##   profile, location or IP is stored. The Settings screen shows the
##   player-facing privacy text with an opt-out toggle.
## - Events queue locally in user://analytics_events.jsonl (capped,
##   oldest dropped) and flush() uploads the batch asynchronously at
##   session start and match end; the queue is cleared only for events
##   the server accepted, so an offline session retries next launch and
##   gameplay never blocks on the network.
## - Disabled in the editor/headless test runs and with --no-analytics;
##   set_opt_out(true) stops recording, deletes the unsent queue and
##   cancels any upload in flight.

const ENDPOINT: String = "https://eu.i.posthog.com/batch/"
const PROJECT_TOKEN: String = "phc_t2KaMmwUW7EfWKWACcHLeWKWCR7E68FsEW59bSx27kCt"
const MAX_QUEUED_EVENTS: int = 500
## The full event dictionary (meaning, funnel, retention formulas)
## lives in ANALYTICS.md at the repo root -- keep the two in sync.
const EVENTS: Array[String] = [
	"session_start", "session_end", "match_start", "match_end",
	"wave_reached", "boss_reached", "boss_defeated", "player_death",
	"shop_opened", "upgrade_bought", "perk_offered", "perk_chosen",
	"ftue_step", "daily_run", "elite_event", "match_event",
]
const PROP_KEYS: Array[String] = [
	"mode", "map", "level", "online", "opening", "tutorial", "won",
	"reason", "wave", "kills", "duration_s", "lives_left", "upgrade",
	"days_since_install", "returned_next_day", "session_number", "perk",
	"platform", "version", "language",
	# FTUE funnel + tech metrics (owner expansion 2026-12-24).
	"step", "first_time", "first_launch", "load_ms", "fps_avg",
	"fps_bucket", "prev_crashed",
	# Daily challenge (roadmap layer 3).
	"mutator", "target_wave", "reached", "elite", "outcome", "auto",
	# Random match events (roadmap layer 2).
	"event",
]

var state_path: String = "user://analytics.cfg"
var queue_path: String = "user://analytics_events.jsonl"
## Tests set this before adding the node; real builds use _is_enabled().
var force_enabled: bool = false
## Overridable so tests can point at a mock/unreachable endpoint (or ""
## for no upload) without touching the shipped constants.
var endpoint: String = ENDPOINT
var project_token: String = PROJECT_TOKEN
## Real builds may upload; tests opt in explicitly with a mock endpoint
## so a headless run can never send real events by accident.
var allow_upload: bool = false

var _install_id: String = ""
var _session_started_msec: int = 0
var _session_end_sent: bool = false
var _opted_out: bool = false
var _http: HTTPRequest = null
var _flush_in_flight: bool = false
var _sent_lines: Array[String] = []


func _ready() -> void:
	# The opt-out choice must be readable (Settings toggle) even in the
	# editor, where recording itself stays disabled.
	var saved := ConfigFile.new()
	saved.load(state_path)
	_opted_out = bool(saved.get_value("analytics", "opt_out", false))
	if not _is_enabled():
		return
	# Exported builds upload; editor/headless runs (incl. tests that
	# force-enable recording) never do unless a test opts in with a
	# mock endpoint.
	allow_upload = not OS.has_feature("editor")
	_session_started_msec = Time.get_ticks_msec()
	var today: int = _today()
	var config := ConfigFile.new()
	config.load(state_path)
	_install_id = str(config.get_value("analytics", "install_id", ""))
	var first_launch: bool = _install_id.is_empty()
	if first_launch:
		_install_id = Crypto.new().generate_random_bytes(8).hex_encode()
		config.set_value("analytics", "install_id", _install_id)
		config.set_value("analytics", "first_day", today)
	var first_day: int = int(config.get_value("analytics", "first_day", today))
	var last_day: int = int(config.get_value("analytics", "last_day", today))
	var sessions: int = int(config.get_value("analytics", "sessions", 0)) + 1
	# Crash/error proxy (tech metrics): a session that ends cleanly
	# sets clean_exit; if the previous one never did, it was killed or
	# crashed. Reported on the NEXT launch, the only place it can be.
	var prev_crashed: bool = sessions > 1 \
		and not bool(config.get_value("analytics", "clean_exit", true))
	config.set_value("analytics", "last_day", today)
	config.set_value("analytics", "sessions", sessions)
	config.set_value("analytics", "clean_exit", false)
	config.save(state_path)
	track("session_start", {
		"days_since_install": maxi(today - first_day, 0),
		"returned_next_day": today == last_day + 1 and sessions > 1,
		"session_number": sessions,
		"platform": OS.get_name().to_lower(),
		"version": str(ProjectSettings.get_setting(
			"application/config/version", "")),
		"language": TranslationServer.get_locale().substr(0, 2),
		"first_launch": first_launch,
		"prev_crashed": prev_crashed,
		# Engine start -> autoloads ready: the boot load the player
		# actually waited through before the first scene.
		"load_ms": Time.get_ticks_msec(),
	})
	# Send whatever a previous (possibly offline) session queued, plus
	# this session_start. Async; failure just retries next launch.
	flush()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_send_session_end()


func _exit_tree() -> void:
	_send_session_end()


func _send_session_end() -> void:
	if _session_end_sent or _session_started_msec == 0 or not _is_enabled():
		return
	_session_end_sent = true
	var config := ConfigFile.new()
	config.load(state_path)
	config.set_value("analytics", "clean_exit", true)
	config.save(state_path)
	track("session_end", {
		"duration_s": int((Time.get_ticks_msec() - _session_started_msec) / 1000),
	})


func _is_enabled() -> bool:
	if force_enabled:
		return true
	if OS.has_feature("editor"):
		return false
	return not OS.get_cmdline_user_args().has("--no-analytics") \
		and not OS.get_cmdline_args().has("--no-analytics")


func is_opted_out() -> bool:
	return _opted_out


func set_opt_out(value: bool) -> void:
	_opted_out = value
	var config := ConfigFile.new()
	config.load(state_path)
	config.set_value("analytics", "opt_out", value)
	config.save(state_path)
	if value:
		# Opting out also deletes everything not yet sent and stops an
		# upload already in flight -- nothing leaves after the tap.
		if _http != null:
			_http.cancel_request()
		_flush_in_flight = false
		_sent_lines.clear()
		if FileAccess.file_exists(queue_path):
			DirAccess.remove_absolute(queue_path)


## Record one whitelisted event. Unknown events/keys and non-slug string
## values are dropped silently -- analytics must never break the game.
func track(event: String, props: Dictionary = {}) -> void:
	if not _is_enabled() or _opted_out or event not in EVENTS:
		return
	var clean: Dictionary = {}
	for key: String in props:
		if key not in PROP_KEYS:
			continue
		var value: Variant = props[key]
		if value is bool or value is int:
			clean[key] = value
		elif value is float:
			clean[key] = snappedf(value, 0.01)
		elif value is String and is_slug(value):
			clean[key] = value
	if _install_id.is_empty():
		_install_id = Crypto.new().generate_random_bytes(8).hex_encode()
	var record: Dictionary = {
		"event": event,
		"install": _install_id,
		"ts": int(Time.get_unix_time_from_system()),
		"props": clean,
	}
	_append_record(record)
	if event == "match_end" or event == "session_end":
		# Natural batch points. On session_end the request may not
		# finish before the app closes; the queue then simply goes out
		# at the next launch instead.
		flush()


## Enum-like values only: "classic", "battle_royale", "out_of_lives",
## "1.0.35". Anything with spaces, capitals or punctuation that could be
## a name or free text is rejected.
static func is_slug(value: String) -> bool:
	if value.is_empty() or value.length() > 32:
		return false
	for i: int in value.length():
		var c: String = value[i]
		if not (c >= "a" and c <= "z" or c >= "0" and c <= "9"
				or c in "_-."):
			return false
	return true


static func slugify(text: String) -> String:
	var out: String = ""
	for i: int in text.length():
		var c: String = text[i].to_lower()
		if c >= "a" and c <= "z" or c >= "0" and c <= "9":
			out += c
		elif not out.is_empty() and not out.ends_with("_"):
			out += "_"
	return out.trim_suffix("_").substr(0, 32)


## FTUE funnel marker: true exactly once per install for a named
## milestone ("match", "shop", "upgrade"), so first-match / first-shop
## / first-upgrade conversion is a plain event filter, not a join.
## While disabled or opted out nothing is marked -- the milestone
## stays available if the player opts back in.
func first_time(flag: String) -> bool:
	if not _is_enabled() or _opted_out or not is_slug(flag):
		return false
	var config := ConfigFile.new()
	config.load(state_path)
	var key: String = "first_" + flag
	if bool(config.get_value("analytics", key, false)):
		return false
	config.set_value("analytics", key, true)
	config.save(state_path)
	return true


## FPS bucket for match_end (tech metrics): one agreed set of bands
## so "is it lag or is it balance" is answerable without raw series.
## 59+ counts as the 60 FPS target (vsync jitter), under 30 is the
## unplayable band.
static func fps_bucket(avg_fps: float) -> String:
	if avg_fps < 30.0:
		return "lt30"
	if avg_fps < 45.0:
		return "30_44"
	if avg_fps < 59.0:
		return "45_58"
	return "60_plus"


func queued_events() -> Array:
	var events: Array = []
	if not FileAccess.file_exists(queue_path):
		return events
	var file := FileAccess.open(queue_path, FileAccess.READ)
	if file == null:
		return events
	while not file.eof_reached():
		var line: String = file.get_line().strip_edges()
		if line.is_empty():
			continue
		var parsed: Variant = JSON.parse_string(line)
		if parsed is Dictionary:
			events.append(parsed)
	return events


## The PostHog batch payload for the given queued records. Kept pure
## so the exact wire shape (personless, no IP, no geo) is testable
## without any network.
func build_batch_payload(records: Array) -> Dictionary:
	var batch: Array = []
	for record: Variant in records:
		if not (record is Dictionary):
			continue
		var props: Dictionary = (record.get("props", {}) as Dictionary).duplicate()
		props["$process_person_profile"] = false
		props["$geoip_disable"] = true
		props["$ip"] = null
		batch.append({
			"event": str(record.get("event", "")),
			"distinct_id": str(record.get("install", _install_id)),
			"timestamp": Time.get_datetime_string_from_unix_time(
				int(record.get("ts", 0)), true) + "Z",
			"properties": props,
		})
	return {"api_key": project_token, "batch": batch}


## Upload the queued batch asynchronously. Returns true only when a
## request actually started; the queue keeps every event until the
## server accepts it, so offline play loses nothing and gameplay
## never waits on the network.
func flush() -> bool:
	if not allow_upload or _opted_out or _flush_in_flight \
			or endpoint.is_empty() or project_token.is_empty() \
			or not is_inside_tree() \
			or (_http != null and not _http.is_inside_tree()):
		# Last guard: session_end during _exit_tree -- the queue goes
		# out at the next launch instead of erroring on a dead node.
		return false
	_sent_lines = _queue_lines()
	if _sent_lines.is_empty():
		return false
	if _http == null:
		_http = HTTPRequest.new()
		_http.timeout = 10.0
		_http.request_completed.connect(_on_flush_completed)
		add_child(_http)
	var body: String = JSON.stringify(
		build_batch_payload(queued_events()))
	var err: Error = _http.request(endpoint,
		PackedStringArray(["Content-Type: application/json"]),
		HTTPClient.METHOD_POST, body)
	if err != OK:
		_sent_lines.clear()
		return false
	_flush_in_flight = true
	return true


func _on_flush_completed(result: int, response_code: int,
		_headers: PackedStringArray, _body: PackedByteArray) -> void:
	_flush_in_flight = false
	if result != HTTPRequest.RESULT_SUCCESS \
			or response_code < 200 or response_code >= 300:
		# Offline / server error: keep the whole queue for next launch.
		_sent_lines.clear()
		return
	# Remove exactly the lines that were sent (matched by content, so
	# events recorded while the request was in flight survive).
	var lines: Array[String] = _queue_lines()
	for sent: String in _sent_lines:
		lines.erase(sent)
	_sent_lines.clear()
	_write_queue_lines(lines)


func _queue_lines() -> Array[String]:
	var lines: Array[String] = []
	if not FileAccess.file_exists(queue_path):
		return lines
	var file := FileAccess.open(queue_path, FileAccess.READ)
	if file == null:
		return lines
	while not file.eof_reached():
		var line: String = file.get_line().strip_edges()
		if not line.is_empty():
			lines.append(line)
	return lines


func _write_queue_lines(lines: Array[String]) -> void:
	var file := FileAccess.open(queue_path, FileAccess.WRITE)
	if file == null:
		return
	for line: String in lines:
		file.store_line(line)


func _append_record(record: Dictionary) -> void:
	var lines: Array[String] = []
	if FileAccess.file_exists(queue_path):
		var existing := FileAccess.open(queue_path, FileAccess.READ)
		if existing != null:
			while not existing.eof_reached():
				var line: String = existing.get_line().strip_edges()
				if not line.is_empty():
					lines.append(line)
	lines.append(JSON.stringify(record))
	while lines.size() > MAX_QUEUED_EVENTS:
		lines.remove_at(0)
	var file := FileAccess.open(queue_path, FileAccess.WRITE)
	if file == null:
		return
	for line: String in lines:
		file.store_line(line)


static func _today() -> int:
	return int(Time.get_unix_time_from_system() / 86400.0)
