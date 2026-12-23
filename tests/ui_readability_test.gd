extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (included in run_all)
# Guard for the big-readable UI redesign: no player-visible text below
# 24 px anywhere in the interface scenes/scripts (the hidden F3 debug
# panel is the only exception), menu buttons keep their minimum sizes,
# and the HUD stays decluttered (no Exit button, no dash panel, no
# permanent mode name / action caption / separate ammo label).

var failures: int = 0

const MIN_FONT_SIZE: int = 24
const INTERFACE_SCENES: Array[String] = [
	"res://scenes/MainMenu.tscn",
	"res://scenes/Shop.tscn",
	"res://scenes/Contracts.tscn",
	"res://scenes/Settings.tscn",
	"res://scenes/CreateRoom.tscn",
	"res://scenes/JoinRoom.tscn",
	"res://scenes/Lobby.tscn",
	"res://scenes/LevelSelect.tscn",
	"res://scenes/ui/HUD.tscn",
	"res://scenes/ui/DeathPanel.tscn",
	"res://scenes/MenuTheme.tres",
]
const INTERFACE_SCRIPTS: Array[String] = [
	"res://scripts/hud.gd",
	"res://scripts/shop.gd",
	"res://scripts/contracts.gd",
	"res://scripts/menu.gd",
	"res://scripts/settings.gd",
	"res://scripts/create_room.gd",
	"res://scripts/join_room.gd",
	"res://scripts/lobby.gd",
	"res://scripts/level_select.gd",
	"res://scripts/death_panel.gd",
	"res://scripts/br_drop.gd",
	"res://scripts/glow_button.gd",
	"res://scripts/candy_face.gd",
	"res://scripts/menu_background.gd",
]


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	get_root().size = Vector2i(1366, 768)
	_scan_sources()
	for scene_path in INTERFACE_SCENES:
		if scene_path.ends_with(".tres"):
			continue
		await _check_scene(scene_path)
	print("UI readability failures: %d" % failures)
	quit(0 if failures == 0 else 1)


## Static scan: a font_size literal below the minimum must never come
## back, even in a branch the runtime walk does not instantiate.
func _scan_sources() -> void:
	var scene_font := RegEx.new()
	scene_font.compile("font_size = (\\d+)")
	var override_font := RegEx.new()
	override_font.compile("add_theme_font_size_override\\(\"font_size\", (\\d+)\\)")
	var make_label_font := RegEx.new()
	make_label_font.compile("_make_label\\((\\d+)")
	for path in INTERFACE_SCENES:
		var current_node: String = ""
		for line in FileAccess.get_file_as_string(path).split("\n"):
			if line.begins_with("[node name=\""):
				current_node = line.split("\"")[1]
			if current_node in ["DebugPanel", "DebugInfo"]:
				continue
			var found: RegExMatch = scene_font.search(line)
			if found != null:
				_check(int(found.get_string(1)) >= MIN_FONT_SIZE,
					"%s node %s has font_size %s < %d" % [path, current_node, found.get_string(1), MIN_FONT_SIZE])
	for path in INTERFACE_SCRIPTS:
		for line in FileAccess.get_file_as_string(path).split("\n"):
			for regex in [override_font, make_label_font]:
				var found: RegExMatch = regex.search(line)
				if found != null:
					_check(int(found.get_string(1)) >= MIN_FONT_SIZE,
						"%s has font_size %s < %d: %s" % [path, found.get_string(1), MIN_FONT_SIZE, line.strip_edges()])


func _check_scene(scene_path: String) -> void:
	var scene: PackedScene = load(scene_path) as PackedScene
	_check(scene != null, scene_path + " failed to load")
	if scene == null:
		return
	var instance: Node = scene.instantiate()
	get_root().add_child(instance)
	await process_frame
	await process_frame
	_walk(instance, scene_path)
	if scene_path.ends_with("MainMenu.tscn"):
		_check_main_menu(instance)
	if scene_path.ends_with("HUD.tscn"):
		_check_hud(instance)
	instance.queue_free()
	await process_frame


func _walk(node: Node, scene_path: String) -> void:
	if node.name == "DebugPanel":
		return
	if node is Control:
		var control: Control = node as Control
		var has_text: bool = node is Label or node is LineEdit or node is ItemList \
			or (node is Button and not (node as Button).text.is_empty())
		if has_text:
			var font_size: int = control.get_theme_font_size("font_size")
			_check(font_size >= MIN_FONT_SIZE,
				"%s: %s font_size %d < %d" % [scene_path, node.name, font_size, MIN_FONT_SIZE])
		if node is Button and not scene_path.ends_with("HUD.tscn") and node.name != "MapOption":
			var button: Button = node as Button
			var height: float = maxf(button.size.y, button.custom_minimum_size.y)
			_check(height >= 76.0,
				"%s: button %s height %.0f < 76" % [scene_path, node.name, height])
	for child in node.get_children():
		_walk(child, scene_path)


func _check_main_menu(menu: Node) -> void:
	# Design v2 minimums: even bigger candy buttons with icons, living
	# background, extruded title. These only ever go up, never down.
	var background: Control = menu.get_node_or_null("Background") as Control
	_check(background != null and background.get_script() != null,
		"living menu background missing")
	var title: Label = menu.find_child("Title", true, false) as Label
	_check(title != null and title.get_theme_font_size("font_size") >= 92,
		"title below 92")
	var play: Button = menu.find_child("Compaign", true, false) as Button
	_check(play != null, "Play button missing")
	if play != null:
		_check(play.size.x >= 700.0 and play.size.y >= 128.0,
			"Play button too small: %s" % play.size)
		_check(play.get_theme_font_size("font_size") >= 52, "Play font below 52")
		_check(bool(play.get("breathing")), "Play must breathe (design v2)")
	for button_name in ["JoinRoom", "CreateRoom", "Contracts", "Shop"]:
		var button: Button = menu.find_child(button_name, true, false) as Button
		_check(button != null, button_name + " button missing")
		if button != null:
			_check(button.size.x >= 342.0 and button.size.y >= 100.0,
				"%s button too small: %s" % [button_name, button.size])
			_check(button.get_theme_font_size("font_size") >= 36,
				button_name + " font below 36")
	for button_name in ["Compaign", "JoinRoom", "CreateRoom", "Contracts", "Shop", "Settings"]:
		var button: Button = menu.find_child(button_name, true, false) as Button
		if button != null:
			_check(button.has_node("CandyFace"),
				button_name + " lost its candy face")
			_check(not str(button.get("icon_kind")).is_empty(),
				button_name + " lost its icon")
	var settings: Button = menu.find_child("Settings", true, false) as Button
	_check(settings != null and settings.size.x >= 320.0 and settings.size.y >= 84.0,
		"Settings button too small")
	if settings != null:
		_check(settings.get_theme_font_size("font_size") >= 32,
			"Settings font below 32")
	var version: Label = menu.find_child("Version", true, false) as Label
	_check(version != null and version.get_theme_font_size("font_size") >= 24,
		"Version label below 24")


func _check_hud(hud: Node) -> void:
	for removed in ["ExitButton", "DashPanel", "ActionLabel", "AmmoLabel"]:
		_check(hud.find_child(removed, true, false) == null,
			removed + " must stay out of the decluttered HUD")
	_check(hud.get_node_or_null("HUDRoot/MatchPanel/MatchMode") == null,
		"permanent mode name must stay out of the match plate")
	var pause_button: Button = hud.get_node_or_null("HUDRoot/PauseButton") as Button
	_check(pause_button != null and pause_button.size.x >= 88.0 and pause_button.size.y >= 88.0,
		"PauseButton below 88x88")
	for button_name in ["DashButton", "ReloadButton", "ActionButton"]:
		var button: Button = hud.get_node_or_null("HUDRoot/" + button_name) as Button
		_check(button != null and button.size.x >= 88.0 and button.size.y >= 88.0,
			button_name + " below 88x88 touch target")
	var health: Control = hud.get_node_or_null("HUDRoot/HealthBackground") as Control
	_check(health != null and health.size.x >= 340.0 and health.size.y >= 44.0,
		"health bar below 340x44")
	var health_label: Label = hud.get_node_or_null("HUDRoot/HealthBackground/HealthLabel") as Label
	_check(health_label != null and health_label.get_theme_font_size("font_size") >= 32,
		"HP number below 32")
	var coins_label: Label = hud.get_node_or_null("HUDRoot/CoinsPanel/CoinsLabel") as Label
	_check(coins_label != null and coins_label.get_theme_font_size("font_size") >= 32,
		"coins number below 32")
	var match_time: Label = hud.get_node_or_null("HUDRoot/MatchPanel/MatchTime") as Label
	_check(match_time != null and match_time.get_theme_font_size("font_size") >= 40,
		"match timer below 40")
	var match_zone: Label = hud.get_node_or_null("HUDRoot/MatchPanel/MatchZone") as Label
	_check(match_zone != null and match_zone.get_theme_font_size("font_size") >= 26,
		"match counters below 26")
	var slot_container: Control = hud.get_node_or_null("HUDRoot/SlotContainer") as Control
	_check(slot_container != null and slot_container.get_child_count() == 9,
		"HUD must keep 9 inventory slots")
	if slot_container != null:
		for slot in slot_container.get_children():
			var panel: Control = slot as Control
			_check(panel.size.x >= 80.0 and panel.size.y >= 80.0,
				"slot %s below 80x80: %s" % [panel.name, panel.size])
			var amount: Label = panel.get_node_or_null("Amount") as Label
			_check(amount != null and amount.get_theme_font_size("font_size") >= 26,
				"slot amount below 26")
