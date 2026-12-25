extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (autoloads required)
# Regression: every player-facing string must exist in BOTH the RU and
# SAH dictionaries. A missing key silently falls back to English --
# that is how the SAH dash/jump buttons and the RU settings
# "Now playing:" label shipped untranslated. Scans the literal
# sources of player text: tr()/translate_message()/
# TranslationServer.translate() calls, match_status assignments
# (translated at display time), scene text properties (auto-translate
# is always on), and the name/description/title/hint data tables that
# are passed through tr() dynamically.

var failures: int = 0

# Brand name, the runtime-replaced HUD placeholder, and the version
# label are not translated on purpose.
const ALLOWLIST: Array[String] = ["ROOTRING", "Pistol  12 / 48"]


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _collect_files(dir_path: String, extension: String,
		out: Array[String]) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var entry: String = dir.get_next()
	while entry != "":
		var path: String = dir_path.path_join(entry)
		if dir.current_is_dir():
			if not entry.begins_with("."):
				_collect_files(path, extension, out)
		elif entry.ends_with(extension):
			out.append(path)
		entry = dir.get_next()
	dir.list_dir_end()


func _scan(pattern: String, files: Array[String],
		keys: Dictionary) -> void:
	var regex := RegEx.new()
	_check(regex.compile(pattern) == OK, "bad scan pattern: " + pattern)
	for path: String in files:
		var source: String = FileAccess.get_file_as_string(path)
		for found: RegExMatch in regex.search_all(source):
			var key: String = found.get_string(1).c_unescape()
			if not keys.has(key):
				keys[key] = path


func _run() -> void:
	var keys: Dictionary = {}
	var scripts: Array[String] = []
	_collect_files("res://scripts", ".gd", scripts)
	_collect_files("res://autoloads", ".gd", scripts)
	_scan('(?:\\btr|translate_message|TranslationServer\\.translate)'
			+ '\\("((?:[^"\\\\]|\\\\.)*)"\\)', scripts, keys)
	_scan('match_status = "((?:[^"\\\\]|\\\\.)*)"', scripts, keys)
	var scenes: Array[String] = []
	_collect_files("res://scenes", ".tscn", scenes)
	_scan('(?m)^text = "((?:[^"\\\\]|\\\\.)*)"', scenes, keys)
	var data_files: Array[String] = [
		"res://scripts/item_database.gd",
		"res://scripts/perks.gd",
		"res://scripts/contracts.gd",
	]
	_scan('"(?:name|description|desc|title|hint)": '
			+ '"((?:[^"\\\\]|\\\\.)*)"', data_files, keys)

	_check(keys.size() > 300,
			"localization scan found suspiciously few keys: %d"
			% keys.size())
	var letters := RegEx.new()
	letters.compile("[A-Za-z]{2,}")
	for language_code: String in ["ru", "sah"]:
		var entries: Dictionary = LanguageManager.TRANSLATIONS[
				language_code]
		for key: String in keys:
			if ALLOWLIST.has(key) or key.begins_with("ROOTRING "):
				continue
			if letters.search(key) == null:
				continue
			_check(entries.has(key),
					"missing %s translation for %s (from %s)"
					% [language_code, key, keys[key]])
			if entries.has(key):
				_check(str(entries[key]).strip_edges() != "",
						"empty %s translation for %s"
						% [language_code, key])
	print("localization_completeness_test failures: %d (%d keys)"
			% [failures, keys.size()])
	_finish(0 if failures == 0 else 1)

