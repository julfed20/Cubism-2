extends Node
## Winter event driver: when WinterTheme.is_active() (December-January),
## every screen and match is dressed for the New Year without touching
## the summer scenes themselves:
##   * menu screens get snowfall, a garland and winter card art,
##   * the main menu subtitle becomes the event ribbon,
##   * maps swap to winter atlases and gain trees/snowmen/gifts/drifts,
##   * hero and zombies (boss included) wear Santa hats painted into
##     their winter sprite sheets (see WinterTheme),
##   * light snowfall drifts over the match.
## Outside the event this autoload does nothing at all.

var _processed_maps: Dictionary = {}  # instance id -> true
var _poll_timer: float = 0.0


func _ready() -> void:
	# The offline Battle Royale drop pauses the whole tree until the
	# hero lands. Dressing must not freeze with it, or the map stays
	# summer from the plane and only turns winter on landing (owner
	# playtest 2026-12-23).
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not WinterTheme.is_active():
		set_process(false)
		return
	arm()


## Start dressing scenes/maps. Split from _ready so tests can arm the
## driver out of season; safe to call again.
func arm() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(true)
	if not get_tree().scene_changed.is_connected(_on_scene_changed):
		get_tree().scene_changed.connect(_on_scene_changed)
	if not get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.connect(_on_node_added)
	call_deferred("_apply_current_scene")


func _process(delta: float) -> void:
	_poll_timer -= delta
	if _poll_timer <= 0.0:
		_poll_timer = 0.3
		_apply_current_scene()


func _on_scene_changed(scene: Node = null) -> void:
	_apply_to_scene(scene)


func _apply_current_scene() -> void:
	var scene: Node = get_tree().current_scene
	if scene != null:
		_apply_to_scene(scene)
	# Also dress scene roots added manually (screenshot tools, tests):
	# they never become current_scene, so scene_changed misses them.
	for child: Node in get_tree().root.get_children():
		if child != scene and child.scene_file_path.begins_with(
				"res://scenes/"):
			_apply_to_scene(child)


func _apply_to_scene(scene: Node) -> void:
	if scene is Control:
		_apply_to_menu(scene as Control)
	elif scene is Node2D:
		_apply_to_game(scene)


func _apply_to_menu(root: Control) -> void:
	if root.has_meta("winter_applied"):
		return
	root.set_meta("winter_applied", true)
	# Winter backdrop + card art swaps anywhere in the screen.
	for node: Node in root.find_children("*", "", true, false):
		if node is ColorRect and node.name == "Background":
			(node as ColorRect).color = Color(0.047, 0.122, 0.208)
		elif node is TextureRect:
			var rect := node as TextureRect
			if rect.texture != null:
				var winter: String = WinterTheme.winter_path(
					rect.texture.resource_path)
				if not winter.is_empty():
					rect.texture = load(winter) as Texture2D
		elif node is TextureButton:
			var button := node as TextureButton
			if button.texture_normal != null:
				var winter: String = WinterTheme.winter_path(
					button.texture_normal.resource_path)
				if not winter.is_empty():
					button.texture_normal = load(winter) as Texture2D
	# Main menu: event ribbon instead of the summer subtitle.
	var subtitle := root.get_node_or_null("Center/Buttons/Subtitle") as Label
	if subtitle != null:
		subtitle.text = "NEW YEAR • ZOMBIES IN SANTA HATS"
		subtitle.custom_minimum_size = Vector2(640, 52)
		subtitle.add_theme_font_size_override("font_size", 25)
		var ribbon := subtitle.get_theme_stylebox("normal").duplicate() \
			as StyleBoxFlat
		if ribbon != null:
			ribbon.bg_color = Color(0.722, 0.161, 0.161)
			subtitle.add_theme_stylebox_override("normal", ribbon)
	var snowfall := WinterSnowfall.new()
	snowfall.name = "WinterSnowfall"
	snowfall.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(snowfall)


func _apply_to_game(root: Node) -> void:
	var map_root: Node = root.get_node_or_null(
		"MapContainer/NavigationRegion2D/MapRoot")
	if map_root != null:
		for instance: Node in map_root.get_children():
			_dress_map(instance)
	var ui: Node = root.get_node_or_null("UI")
	if ui != null and ui.get_node_or_null("WinterSnowfall") == null:
		var snowfall := WinterSnowfall.new()
		snowfall.name = "WinterSnowfall"
		snowfall.show_garland = false
		snowfall.flake_count = 70
		snowfall.flake_alpha = 0.75
		snowfall.set_anchors_preset(Control.PRESET_FULL_RECT)
		ui.add_child(snowfall)
		ui.move_child(snowfall, 0)


## Swap a loaded map instance to its winter atlases and add decor,
## exactly once per instance.
func _dress_map(instance: Node) -> void:
	if _processed_maps.has(instance.get_instance_id()):
		return
	_processed_maps[instance.get_instance_id()] = true
	WinterTheme.apply_to_map(instance)
	var decor := WinterMapDecor.new()
	decor.name = "WinterMapDecor"
	instance.add_child(decor)
	decor.setup(instance, instance.name)


func _on_node_added(node: Node) -> void:
	# A map instance just loaded under MapRoot (game.load_map): dress
	# it this same frame, before the drop pause can freeze the poll
	# and before the first flight frame renders it summer. Deferred
	# so the map's spawn/chest groups are registered for decor
	# placement; the deferred call still runs while the tree is
	# paused for the drop.
	if node is Node2D and node.get_parent() != null \
			and node.get_parent().name == "MapRoot":
		_dress_map.call_deferred(node)
	if node is Sprite2D:
		var sprite := node as Sprite2D
		if sprite.texture != null:
			var winter: String = WinterTheme.winter_path(
				sprite.texture.resource_path)
			if not winter.is_empty():
				sprite.texture = load(winter) as Texture2D
