extends Node
## Winter event driver: when WinterTheme.is_active() (December-January),
## every screen and match is dressed for the New Year without touching
## the summer scenes themselves:
##   * menu screens get snowfall, a garland and winter card art,
##   * the main menu subtitle becomes the event ribbon,
##   * maps swap to winter atlases and gain trees/snowmen/gifts/drifts,
##   * hero and zombies (boss included) wear Santa hats,
##   * light snowfall drifts over the match.
## Outside the event this autoload does nothing at all.

var _processed_maps: Dictionary = {}  # instance id -> true
var _hats: Array[Dictionary] = []  # {hat, body, owner} weak refs
var _poll_timer: float = 0.0


func _ready() -> void:
	if not WinterTheme.is_active():
		set_process(false)
		return
	get_tree().scene_changed.connect(_on_scene_changed)
	get_tree().node_added.connect(_on_node_added)
	call_deferred("_apply_current_scene")


func _process(delta: float) -> void:
	_sync_hats()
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
			(node as ColorRect).color = Color(0.035, 0.09, 0.22)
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
			ribbon.bg_color = Color(0.78, 0.10, 0.16)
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
			if _processed_maps.has(instance.get_instance_id()):
				continue
			WinterTheme.apply_to_map(instance)
			var decor := WinterMapDecor.new()
			decor.name = "WinterMapDecor"
			instance.add_child(decor)
			decor.setup(instance, instance.name)
			_processed_maps[instance.get_instance_id()] = true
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


func _on_node_added(node: Node) -> void:
	if node is GamePlayer or node is GameZombie:
		_attach_hat.call_deferred(node)
	elif node is Sprite2D:
		var sprite := node as Sprite2D
		if sprite.texture != null:
			var winter: String = WinterTheme.winter_path(
				sprite.texture.resource_path)
			if not winter.is_empty():
				sprite.texture = load(winter) as Texture2D


func _attach_hat(owner_node: Node) -> void:
	if not is_instance_valid(owner_node):
		return
	var body: Node2D = null
	var hat_scale: float = 0.8
	var hat_pos := Vector2(5, -48)
	if owner_node is GamePlayer:
		body = owner_node.get_node_or_null("Sprite2D") as Node2D
		hat_scale = 0.92
		hat_pos = Vector2(7, -50)
	elif owner_node is GameZombie:
		body = owner_node.get_node_or_null("AnimatedSprite2D") as Node2D
		hat_scale = 0.78
		hat_pos = Vector2(5, -47)
	if body == null or body.get_node_or_null("WinterSantaHat") != null:
		return
	var hat := Sprite2D.new()
	hat.name = "WinterSantaHat"
	hat.texture = WinterTheme.SANTA_HAT
	hat.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hat.position = hat_pos
	hat.rotation = -0.14
	hat.scale = Vector2.ONE * hat_scale
	hat.z_index = 5
	body.add_child(hat)
	_hats.append({
		"hat": weakref(hat), "body": weakref(body),
		"owner": weakref(owner_node), "scale": hat_scale,
	})


func _sync_hats() -> void:
	# Sprite flip_h mirrors only the body texture, not children, so the
	# hat's lean/offset mirror here. Dead zombies lose the hat.
	for i in range(_hats.size() - 1, -1, -1):
		var entry: Dictionary = _hats[i]
		var hat: Sprite2D = (entry["hat"] as WeakRef).get_ref() as Sprite2D
		var body: Node2D = (entry["body"] as WeakRef).get_ref() as Node2D
		var owner_node: Node = (entry["owner"] as WeakRef).get_ref() as Node
		if hat == null or body == null or owner_node == null:
			_hats.remove_at(i)
			continue
		var flipped: bool = bool(body.get("flip_h"))
		var s: float = float(entry["scale"])
		hat.scale = Vector2(-s if flipped else s, s)
		hat.rotation = 0.14 if flipped else -0.14
		hat.position.x = -absf(hat.position.x) if flipped \
			else absf(hat.position.x)
		if owner_node is GameZombie:
			hat.visible = not bool(owner_node.get("dead"))
