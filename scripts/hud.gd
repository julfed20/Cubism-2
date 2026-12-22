extends CanvasLayer
class_name GameHUD

@export var player: GamePlayer

@onready var health_background: Panel = $HUDRoot/HealthBackground
@onready var health_fill: Panel = $HUDRoot/HealthBackground/HealthFill
@onready var weapon_label: Label = $HUDRoot/WeaponLabel
@onready var ammo_label: Label = $HUDRoot/AmmoLabel
@onready var coins_label: Label = $HUDRoot/CoinsLabel
@onready var slot_container: HBoxContainer = $HUDRoot/SlotContainer
@onready var selected_item_label: Label = $HUDRoot/SelectedItemLabel
@onready var dash_button: Button = $HUDRoot/DashButton
@onready var dash_panel: Panel = $HUDRoot/DashPanel
@onready var dash_fill: Panel = $HUDRoot/DashPanel/DashFill
@onready var dash_label: Label = $HUDRoot/DashPanel/DashLabel
@onready var reload_button: Button = $HUDRoot/ReloadButton
@onready var action_button: Button = $HUDRoot/ActionButton
@onready var action_label: Label = $HUDRoot/ActionLabel
@onready var virtual_joystick: Control = $HUDRoot/VirtualJoystick
@onready var match_panel: Panel = $HUDRoot/MatchPanel
@onready var match_mode_label: Label = $HUDRoot/MatchPanel/MatchMode
@onready var match_time_label: Label = $HUDRoot/MatchPanel/MatchTime
@onready var match_zone_label: Label = $HUDRoot/MatchPanel/MatchZone
@onready var portal_panel: Panel = $HUDRoot/PortalPanel
@onready var portal_status: Label = $HUDRoot/PortalPanel/PortalStatus
@onready var portal_hint: Label = $HUDRoot/PortalPanel/PortalHint
@onready var debug_panel: Panel = $HUDRoot/DebugPanel
@onready var debug_info: Label = $HUDRoot/DebugPanel/DebugInfo
@onready var hud_root: Control = $HUDRoot
@onready var exit_button: Button = $HUDRoot/ExitButton

var slot_panels: Array[Panel] = []
var slot_icons: Array[TextureRect] = []
var slot_amounts: Array[Label] = []
var _normal_style: StyleBoxFlat
var _selected_style: StyleBoxFlat
var _health_bg_style: StyleBoxFlat
var _health_fill_style: StyleBoxFlat
var _dash_fill_style: StyleBoxFlat
var _bound_inventory: Inventory
var _bound_health: Node
var _warned_sprite_ids: Dictionary = {}
var _debug_update_timer: float = 0.0
var _action_icons: Dictionary = {}
var _pause_overlay: Control
var _pause_open: bool = false
var _exit_confirm_armed: bool = false
var _pause_title: Label
var _pause_resume_button: Button
var _pause_exit_button: Button
var _pause_button: Button
var _low_hp_vignette: TextureRect
var _low_hp_label: Label
var _zone_warning_label: Label
var _health_ratio: float = 1.0
var _last_coins: int = -1
var _safe_insets: Vector4 = Vector4.ZERO # left, top, right, bottom
const LOW_HP_THRESHOLD: float = 0.3


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_low_hp_warning()
	_build_zone_warning()
	_build_pause_overlay()
	_build_pause_button()
	_apply_control_mode()
	_layout_touch_controls()
	if not SettingsManager.control_mode_changed.is_connected(_on_control_mode_changed):
		SettingsManager.control_mode_changed.connect(_on_control_mode_changed)
	if not get_viewport().size_changed.is_connected(_layout_match_panel):
		get_viewport().size_changed.connect(_layout_match_panel)
	if not get_viewport().size_changed.is_connected(_apply_safe_area):
		get_viewport().size_changed.connect(_apply_safe_area)
	_layout_match_panel()
	_apply_safe_area()
	_normal_style = _make_panel_style(Color(0.035, 0.13, 0.24, 0.88), Color(0.2, 0.55, 0.75, 1.0), 3)
	_selected_style = _make_panel_style(Color(0.10, 0.28, 0.45, 0.97), Color(1.0, 0.78, 0.12, 1.0), 4)
	_health_bg_style = _make_panel_style(Color(0.02, 0.07, 0.15, 0.92), Color(0.016, 0.043, 0.098, 1.0), 3)
	_health_fill_style = _make_panel_style(Color(0.45, 0.85, 0.25, 1.0), Color(0.45, 0.85, 0.25, 1.0), 0)
	_style_hud_labels()
	health_background.add_theme_stylebox_override("panel", _health_bg_style)
	health_fill.add_theme_stylebox_override("panel", _health_fill_style)
	reload_button.pressed.connect(_on_reload_pressed)
	dash_button.pressed.connect(_on_dash_pressed)
	# Space is the dash key; a focused HUD button would eat it instead.
	for hud_button: Button in [dash_button, reload_button, action_button]:
		hud_button.focus_mode = Control.FOCUS_NONE
	_style_round_button(dash_button, Color("0e7fb5"), Color("06283d"), Color("14a3d9"), Color("ffffff"), 42)
	dash_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.02, 0.07, 0.15, 0.92), Color(0.016, 0.043, 0.098, 1.0), 3))
	_dash_fill_style = _make_panel_style(Color(0.25, 0.8, 1.0, 1.0), Color(0.25, 0.8, 1.0, 1.0), 0)
	dash_fill.add_theme_stylebox_override("panel", _dash_fill_style)
	action_button.pressed.connect(_on_action_pressed)
	_load_action_icons()
	_style_round_button(reload_button, Color("0e7fb5"), Color("06283d"), Color("14a3d9"), Color("ffffff"), 47)
	_style_round_button(action_button, Color("f29e0d"), Color("5c3802"), Color("ffb62e"), Color("ffffff"), 56)
	reload_button.icon = _get_action_icon("reload")
	reload_button.tooltip_text = tr("Reload weapon")
	reload_button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	action_button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	reload_button.add_theme_constant_override("icon_max_width", 50)
	action_button.add_theme_constant_override("icon_max_width", 60)
	match_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.04, 0.08, 0.14, 0.94), Color(0.16, 0.62, 0.82, 1.0), 2))
	portal_panel.add_theme_stylebox_override("panel", _make_panel_style(Color("211450"), Color("8e68e8"), 3))
	debug_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.025, 0.035, 0.05, 0.9), Color(0.25, 0.55, 0.68, 0.9), 1))
	portal_panel.hide()
	debug_panel.hide()
	for child: Node in slot_container.get_children():
		if child is Panel:
			var panel: Panel = child as Panel
			var slot_index: int = slot_panels.size()
			slot_panels.append(panel)
			slot_amounts.append(panel.get_node("Amount") as Label)
			var icon: TextureRect = panel.get_node("Icon") as TextureRect
			icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			slot_icons.append(icon)
			for child_control: Node in panel.get_children():
				if child_control is Control:
					(child_control as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
			panel.mouse_filter = Control.MOUSE_FILTER_STOP
			panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			panel.gui_input.connect(_on_slot_gui_input.bind(slot_index))
	_layout_touch_controls()


func _apply_control_mode() -> void:
	var mobile_controls_enabled: bool = SettingsManager.mobile_controls_enabled()
	virtual_joystick.visible = mobile_controls_enabled
	virtual_joystick.mouse_filter = Control.MOUSE_FILTER_PASS if mobile_controls_enabled else Control.MOUSE_FILTER_IGNORE
	dash_button.visible = mobile_controls_enabled
	reload_button.visible = mobile_controls_enabled
	action_button.visible = mobile_controls_enabled
	action_label.visible = mobile_controls_enabled
	if virtual_joystick.has_method("set_controls_enabled"):
		virtual_joystick.call("set_controls_enabled", mobile_controls_enabled)


func _on_control_mode_changed(_mode: String) -> void:
	_apply_control_mode()
	_layout_touch_controls()
	_layout_match_panel()


## Touch targets sized for thumbs, not for a mouse: on phones the
## action button is 120, dash/reload 96, pause 88x80 and Exit 64 tall
## (it used to be 38 tall, ~3.4 mm on a 1080p phone; sizes reviewed
## with claude-opus-5-5 via Ocean API, 2026-12-23). The inventory
## slots shrink to 64 on mobile so the slot bar never slides under
## the dash button at the narrowest viewport (1366 wide). Desktop
## keeps the original geometry.
func _layout_touch_controls() -> void:
	var mobile: bool = SettingsManager.mobile_controls_enabled()
	var margin: float = 24.0
	var gap: float = 12.0
	var action_size: float = 120.0 if mobile else 104.0
	var side_size: float = 96.0 if mobile else 84.0
	var center_y: float = -(margin + action_size * 0.5)
	action_button.offset_left = -(margin + action_size)
	action_button.offset_right = -margin
	action_button.offset_top = center_y - action_size * 0.5
	action_button.offset_bottom = center_y + action_size * 0.5
	reload_button.offset_right = action_button.offset_left - gap
	reload_button.offset_left = reload_button.offset_right - side_size
	reload_button.offset_top = center_y - side_size * 0.5
	reload_button.offset_bottom = center_y + side_size * 0.5
	dash_button.offset_right = reload_button.offset_left - gap
	dash_button.offset_left = dash_button.offset_right - side_size
	dash_button.offset_top = reload_button.offset_top
	dash_button.offset_bottom = reload_button.offset_bottom
	# Action caption centred over its button (it used to hug the right
	# screen edge, half-clipped next to the notch).
	var label_width: float = 160.0
	var action_center_x: float = -(margin + action_size * 0.5)
	action_label.offset_left = action_center_x - label_width * 0.5
	action_label.offset_right = action_center_x + label_width * 0.5
	action_label.offset_bottom = action_button.offset_top - 8.0
	action_label.offset_top = action_label.offset_bottom - 30.0
	action_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	action_label.add_theme_font_size_override("font_size", 22 if mobile else 18)
	if _pause_button != null:
		var pause_size := Vector2(88, 80) if mobile else Vector2(68, 64)
		_pause_button.offset_left = -(margin + pause_size.x)
		_pause_button.offset_right = -margin
		_pause_button.offset_top = 14.0
		_pause_button.offset_bottom = 14.0 + pause_size.y
		var exit_height: float = 64.0 if mobile else 38.0
		exit_button.offset_left = -(margin + 132.0)
		exit_button.offset_right = -margin
		exit_button.offset_top = _pause_button.offset_bottom + 8.0
		exit_button.offset_bottom = exit_button.offset_top + exit_height
	var slot_size: float = 64.0 if mobile else 72.0
	for panel: Panel in slot_panels:
		panel.custom_minimum_size = Vector2(slot_size, slot_size)
		var icon: TextureRect = panel.get_node_or_null("Icon") as TextureRect
		if icon != null:
			var icon_size: float = slot_size - 20.0
			icon.offset_left = (slot_size - icon_size) * 0.5
			icon.offset_top = (slot_size - icon_size) * 0.5
			icon.offset_right = icon.offset_left + icon_size
			icon.offset_bottom = icon.offset_top + icon_size
	var slot_count: int = maxi(slot_panels.size(), 9)
	var bar_width: float = slot_count * slot_size + (slot_count - 1) * 6.0
	slot_container.offset_left = -bar_width * 0.5
	slot_container.offset_right = bar_width * 0.5
	slot_container.offset_top = -(16.0 + slot_size)
	slot_container.offset_bottom = -16.0
	selected_item_label.offset_bottom = slot_container.offset_top - 6.0
	selected_item_label.offset_top = selected_item_label.offset_bottom - 28.0


func _layout_match_panel() -> void:
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	if viewport_size.x <= 0.0:
		return
	var compact_layout: bool = SettingsManager.mobile_controls_enabled() or viewport_size.x < 700.0
	var panel_width: float = maxf(1.0, minf(380.0, viewport_size.x - 24.0))
	var panel_top: float = 12.0
	var panel_height: float = 92.0 if compact_layout else 58.0

	match_panel.anchor_left = 0.5
	match_panel.anchor_right = 0.5
	match_panel.anchor_top = 0.0
	match_panel.anchor_bottom = 0.0
	match_panel.offset_left = -panel_width * 0.5
	match_panel.offset_top = panel_top
	match_panel.offset_right = panel_width * 0.5
	match_panel.offset_bottom = panel_top + panel_height
	match_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH

	if compact_layout:
		# Stack title and timer on phones so long localized mode names never
		# collide with the clock or clip against the panel edge.
		match_mode_label.offset_left = 10.0
		match_mode_label.offset_top = 5.0
		match_mode_label.offset_right = panel_width - 10.0
		match_mode_label.offset_bottom = 29.0
		match_mode_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		match_mode_label.add_theme_font_size_override("font_size", 15)
		match_time_label.offset_left = 10.0
		match_time_label.offset_top = 30.0
		match_time_label.offset_right = panel_width - 10.0
		match_time_label.offset_bottom = 62.0
		match_time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		match_time_label.add_theme_font_size_override("font_size", 26)
		match_zone_label.offset_left = 10.0
		match_zone_label.offset_top = 64.0
		match_zone_label.offset_right = panel_width - 10.0
		match_zone_label.offset_bottom = 88.0
		match_zone_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		match_zone_label.add_theme_font_size_override("font_size", 14)
	else:
		match_mode_label.offset_left = 12.0
		match_mode_label.offset_top = 6.0
		match_mode_label.offset_right = panel_width - 126.0
		match_mode_label.offset_bottom = 27.0
		match_mode_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		match_mode_label.add_theme_font_size_override("font_size", 14)
		match_time_label.offset_left = panel_width - 126.0
		match_time_label.offset_top = 5.0
		match_time_label.offset_right = panel_width - 12.0
		match_time_label.offset_bottom = 32.0
		match_time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		match_time_label.add_theme_font_size_override("font_size", 22)
		match_zone_label.offset_left = 12.0
		match_zone_label.offset_top = 31.0
		match_zone_label.offset_right = panel_width - 12.0
		match_zone_label.offset_bottom = 52.0
		match_zone_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		match_zone_label.add_theme_font_size_override("font_size", 12)
	match_mode_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS


## Safe-area insets (notch / punch-hole camera / rounded corners): HUD
## controls used to sit under the cutout on modern phones. The whole
## HUDRoot is inset; the low-HP vignette counter-insets so it still
## bleeds to the physical screen edge. Desktop/web report a
## full-window safe area, so insets stay zero there.
static func compute_safe_insets(safe_rect: Rect2i, window_size: Vector2i,
		viewport_size: Vector2) -> Vector4:
	return SafeArea.compute_insets(safe_rect, window_size, viewport_size)


func _apply_safe_area() -> void:
	apply_safe_area_insets(compute_safe_insets(DisplayServer.get_display_safe_area(),
		DisplayServer.window_get_size(), get_viewport().get_visible_rect().size))


func apply_safe_area_insets(insets: Vector4) -> void:
	_safe_insets = insets
	hud_root.offset_left = insets.x
	hud_root.offset_top = insets.y
	hud_root.offset_right = -insets.z
	hud_root.offset_bottom = -insets.w
	# The pause overlay is a direct CanvasLayer child (already full
	# bleed); only the vignette inside HUDRoot needs counter-insetting.
	if _low_hp_vignette != null:
		_low_hp_vignette.offset_left = -insets.x
		_low_hp_vignette.offset_top = -insets.y
		_low_hp_vignette.offset_right = insets.z
		_low_hp_vignette.offset_bottom = insets.w


func get_safe_insets() -> Vector4:
	return _safe_insets


func _process(_delta: float) -> void:
	_animate_low_hp_warning()
	var game: Node = get_tree().current_scene
	if game == null or not game.has_method("get_match_time_text"):
		# HUD is a child of the Game scene; current_scene can lag in tests.
		game = get_parent()
	_update_zone_warning(game)
	if debug_panel.visible:
		_debug_update_timer -= _delta
		if _debug_update_timer <= 0.0:
			_debug_update_timer = 0.25
			_update_debug_info()
	_update_portal_hint(game)
	if game != null and game.has_method("get_match_time_text"):
		match_time_label.text = str(game.call("get_match_time_text"))
		match_mode_label.text = str(game.call("get_match_status_text"))
		match_zone_label.text = str(game.call("get_zone_text"))
		match_zone_label.visible = not match_zone_label.text.is_empty()
		var source_status: String = str(game.get("match_status"))
		if source_status.begins_with("DEFEAT — "):
			match_panel.modulate = Color(1.0, 0.55, 0.45)
		elif source_status.begins_with("VICTORY — "):
			match_panel.modulate = Color(0.65, 1.0, 0.55)
		elif source_status.begins_with("DRAW — "):
			match_panel.modulate = Color(1.0, 0.85, 0.45)
		else:
			match_panel.modulate = Color.WHITE
	if not is_instance_valid(player):
		return
	_bind_player_if_needed()
	if is_instance_valid(player.health):
		update_low_hp(clampf(float(player.health.current_health) / maxf(float(player.health.max_health), 1.0), 0.0, 1.0))
	coins_label.text = tr("Coins: %d") % player.coins
	if player.coins > _last_coins and _last_coins >= 0:
		# A coin landed: pulse the counter so the reward registers.
		coins_label.pivot_offset = coins_label.size * 0.5
		coins_label.scale = Vector2(1.35, 1.35)
		var coin_tween: Tween = create_tween()
		coin_tween.tween_property(coins_label, "scale", Vector2.ONE, 0.25) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_last_coins = player.coins
	_update_dash_indicator()
	var weapon: Dictionary = player.current_weapon
	if weapon.is_empty():
		weapon_label.text = tr("Weapon: none")
		ammo_label.text = tr("Magazine: — / Reserve: —")
		reload_button.disabled = true
		_update_action_button()
		return
	var weapon_id: String = str(weapon.get("id", ""))
	weapon_label.text = tr(str(weapon.get("name", weapon_id)))
	var loaded: int = int(player.magazine.get(weapon_id, 0))
	var reserve: int = int(player.ammo_reserve.get(weapon_id, 0))
	ammo_label.text = tr("Magazine: %d / Reserve: %d") % [loaded, reserve]
	reload_button.disabled = loaded >= int(weapon.get("magazine_size", 0)) or reserve <= 0
	_update_action_button()


func _load_action_icons() -> void:
	var sheet: Texture2D = load("res://sprites/ui/mobile_controls_icons.png") as Texture2D
	if sheet == null:
		push_warning("Mobile control icons were not found")
		return
	var cell_width: float = float(sheet.get_width()) / 4.0
	var cell_height: float = float(sheet.get_height()) / 2.0
	var names: Array[String] = ["reload", "shoot", "melee", "heal", "throw", "place", "use", "generic"]
	for index: int in range(names.size()):
		var column: int = index % 4
		var row: int = floori(float(index) / 4.0)
		var left: int = int(floor(float(column) * cell_width)) + 3
		var top: int = int(floor(float(row) * cell_height)) + 3
		var right: int = int(floor(float(column + 1) * cell_width)) - 3
		var bottom: int = int(floor(float(row + 1) * cell_height)) - 3
		var atlas: AtlasTexture = AtlasTexture.new()
		atlas.atlas = sheet
		atlas.region = Rect2(left, top, right - left, bottom - top)
		_action_icons[names[index]] = atlas


func _get_action_icon(icon_name: String) -> Texture2D:
	var icon: Variant = _action_icons.get(icon_name, _action_icons.get("generic"))
	return icon as Texture2D


func _style_round_button(button: Button, normal_color: Color, normal_border: Color, hover_color: Color, hover_border: Color, radius: int) -> void:
	var normal: StyleBoxFlat = _make_panel_style(normal_color, normal_border, 5)
	var hover: StyleBoxFlat = _make_panel_style(hover_color, hover_border, 5)
	var pressed: StyleBoxFlat = _make_panel_style(normal_color.darkened(0.25), hover_border, 5)
	var disabled: StyleBoxFlat = _make_panel_style(Color("25282d"), Color("3c4249"), 3)
	normal.set_corner_radius_all(radius)
	hover.set_corner_radius_all(radius)
	pressed.set_corner_radius_all(radius)
	disabled.set_corner_radius_all(radius)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("disabled", disabled)
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.add_theme_constant_override("h_separation", 0)


func _update_action_button() -> void:
	if not is_instance_valid(player):
		return
	var info: Dictionary = player.get_selected_action_info()
	var icon_name: String = str(info.get("icon", "generic"))
	action_button.icon = _get_action_icon(icon_name)
	action_button.disabled = not bool(info.get("enabled", false))
	action_button.tooltip_text = str(info.get("label", tr("USE")))
	action_label.text = str(info.get("label", tr("USE")))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		toggle_pause()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey:
		var key_event: InputEventKey = event as InputEventKey
		if key_event.pressed and not key_event.echo and key_event.keycode == KEY_F3:
			debug_panel.visible = not debug_panel.visible
			if debug_panel.visible:
				_debug_update_timer = 0.25
				_update_debug_info()
			get_viewport().set_input_as_handled()


func _update_debug_info() -> void:
	var network_manager: Node = get_node_or_null("/root/NetworkManager")
	var network_label: String = tr("Single player")
	var rtt_label: String = "—"
	var peer_count: int = 0
	if network_manager != null:
		if bool(network_manager.get("is_host")):
			network_label = tr("Host")
		elif bool(network_manager.get("is_client")):
			network_label = tr("Client")
		var peers: PackedInt32Array = multiplayer.get_peers()
		peer_count = peers.size()
		var rtt_ms: int = int(network_manager.call("get_debug_ping_ms"))
		if rtt_ms >= 0:
			rtt_label = tr("%d ms") % rtt_ms
	var player_count: int = get_tree().get_nodes_in_group("player").size()
	var enemy_count: int = get_tree().get_nodes_in_group("enemy").size()
	var pickup_count: int = get_tree().get_nodes_in_group("pickup").size()
	var process_ms: float = Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var physics_ms: float = Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	var navigation_ms: float = Performance.get_monitor(Performance.TIME_NAVIGATION_PROCESS) * 1000.0
	var navigation_agents: int = roundi(Performance.get_monitor(Performance.NAVIGATION_2D_AGENT_COUNT))
	var draw_calls: int = roundi(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var node_count: int = roundi(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	debug_info.text = tr("FPS: %d  •  frame: %.1f ms\nCPU: %.1f ms  •  physics: %.1f ms\nNavigation: %.1f ms  •  agents: %d\nRendering: %d draw calls  •  nodes: %d\nRTT: %s  •  network: %s  •  peers: %d\nPlayers: %d  •  zombies: %d  •  items: %d") % [
		Engine.get_frames_per_second(), 1000.0 / maxf(float(Engine.get_frames_per_second()), 1.0),
		process_ms, physics_ms, navigation_ms, navigation_agents, draw_calls, node_count,
		rtt_label, network_label, peer_count, player_count, enemy_count, pickup_count
	]


func _update_portal_hint(game: Node) -> void:
	if game == null or not game.has_method("get_portal_hud_state"):
		portal_panel.hide()
		return
	var state: Dictionary = game.call("get_portal_hud_state") as Dictionary
	if not bool(state.get("available", false)):
		portal_panel.hide()
		return
	portal_panel.show()
	var seconds: int = maxi(0, ceili(float(state.get("remaining", 0.0))))
	if bool(state.get("open", false)):
		portal_status.text = tr("Spark Route: OPEN")
		portal_hint.text = tr("Enter the glow — %d s") % seconds
		portal_status.add_theme_color_override("font_color", Color("fff08a"))
		portal_hint.add_theme_color_override("font_color", Color("e8ddff"))
	else:
		portal_status.text = tr("Spark Route: CHARGING")
		portal_hint.text = tr("Paired portals in %d s") % seconds
		portal_status.add_theme_color_override("font_color", Color("a98cff"))
		portal_hint.add_theme_color_override("font_color", Color("d7ccf8"))

func update_ammo(ammo: int, reserve: int) -> void:
	if is_instance_valid(ammo_label):
		ammo_label.text = tr("Magazine: %d / Reserve: %d") % [ammo, reserve]


func _bind_player_if_needed() -> void:
	if _bound_inventory == player.inventory:
		return
	if is_instance_valid(_bound_inventory) and _bound_inventory.changed.is_connected(_on_inventory_changed):
		_bound_inventory.changed.disconnect(_on_inventory_changed)
	if is_instance_valid(_bound_health) and _bound_health.is_connected("health_changed", Callable(self, "_on_health_changed")):
		_bound_health.disconnect("health_changed", Callable(self, "_on_health_changed"))
	_bound_inventory = player.inventory
	_bound_health = player.health
	if not _bound_inventory.changed.is_connected(_on_inventory_changed):
		_bound_inventory.changed.connect(_on_inventory_changed)
	if not _bound_health.is_connected("health_changed", Callable(self, "_on_health_changed")):
		_bound_health.connect("health_changed", Callable(self, "_on_health_changed"))
	_on_health_changed(float(_bound_health.current_health))
	_on_inventory_changed()


func _on_inventory_changed() -> void:
	if not is_instance_valid(player):
		return
	for i: int in range(slot_panels.size()):
		var item: Dictionary = player.inventory.get_slot(i)
		var item_id: String = str(item.get("id", ""))
		var data: Dictionary = ItemDB.get_item(item_id)
		var icon: TextureRect = slot_icons[i]
		if not item.is_empty():
			var sprite_path: String = str(data.get("sprite", ""))
			if sprite_path.is_empty():
				if not _warned_sprite_ids.has(item_id):
					push_warning("Item '%s' has no sprite path" % str(data.get("name", item_id)))
					_warned_sprite_ids[item_id] = true
				icon.texture = null
				icon.visible = false
			elif ResourceLoader.exists(sprite_path):
				icon.texture = load(sprite_path) as Texture2D
				icon.visible = icon.texture != null
			else:
				if not _warned_sprite_ids.has(item_id):
					push_warning("Sprite for item '%s' was not found: %s" % [str(data.get("name", item_id)), sprite_path])
					_warned_sprite_ids[item_id] = true
				icon.texture = null
				icon.visible = false
		else:
			icon.texture = null
			icon.visible = false
		var quantity: int = int(item.get("amount", 0))
		slot_amounts[i].text = str(quantity) if quantity > 1 else ""
		slot_amounts[i].visible = quantity > 1
		slot_panels[i].add_theme_stylebox_override("panel", _selected_style if i == player.inventory.selected_slot else _normal_style)
	_update_selected_item_label()


func _on_slot_gui_input(event: InputEvent, index: int) -> void:
	var pressed: bool = false
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		pressed = mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed
	elif event is InputEventScreenTouch:
		pressed = (event as InputEventScreenTouch).pressed
	if pressed and is_instance_valid(player):
		player.select_inventory_slot(index)
		get_viewport().set_input_as_handled()


func _update_selected_item_label() -> void:
	if not is_instance_valid(player) or not is_instance_valid(selected_item_label):
		return
	var item: Dictionary = player.inventory.get_selected()
	if item.is_empty():
		selected_item_label.text = tr("Choose an item")
		return
	var data: Dictionary = ItemDB.get_item(str(item.get("id", "")))
	var item_name: String = tr(str(data.get("name", item.get("id", ""))))
	var amount: int = int(item.get("amount", 1))
	if str(item.get("id", "")) == "tar_bomb":
		var seconds: int = roundi(float(data.get("puddle_duration", 6.0)))
		var slow_percent: int = roundi((1.0 - float(data.get("slow_multiplier", 0.55))) * 100.0)
		selected_item_label.text = tr("%s ×%d • %d s slow • -%d%% speed") % [item_name, amount, seconds, slow_percent]
	elif str(item.get("id", "")) == "noise_lure":
		var lure_seconds: int = roundi(float(data.get("duration", 7.0)))
		var lure_radius: int = roundi(float(data.get("attraction_radius", 360.0)))
		selected_item_label.text = tr("%s ×%d • %d s of noise • attracts zombies (%d)") % [item_name, amount, lure_seconds, lure_radius]
	else:
		selected_item_label.text = "%s  ×%d" % [item_name, amount] if amount > 1 else item_name


func _on_health_changed(value: float) -> void:
	if not is_instance_valid(player):
		return
	var maximum: float = maxf(float(player.health.max_health), 1.0)
	var ratio: float = clampf(value / maximum, 0.0, 1.0)
	update_low_hp(ratio)
	health_fill.offset_right = 240.0 * ratio
	if _health_fill_style != null:
		var fill_color: Color = Color(0.45, 0.85, 0.25)
		if ratio <= 0.25:
			fill_color = Color(0.92, 0.25, 0.2)
		elif ratio <= 0.5:
			fill_color = Color(1.0, 0.72, 0.15)
		_health_fill_style.bg_color = fill_color
		_health_fill_style.border_color = fill_color


func _style_hud_labels() -> void:
	# White text with a navy outline stays readable over grass, city and
	# explosions alike; coins get the amber accent used across the menus.
	var ink := Color(0.016, 0.043, 0.098)
	for label: Label in [weapon_label, ammo_label, selected_item_label, action_label]:
		label.add_theme_color_override("font_color", Color.WHITE)
		label.add_theme_color_override("font_outline_color", ink)
		label.add_theme_constant_override("outline_size", 7)
	weapon_label.add_theme_font_size_override("font_size", 26)
	ammo_label.add_theme_font_size_override("font_size", 22)
	selected_item_label.add_theme_font_size_override("font_size", 20)
	coins_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.2))
	coins_label.add_theme_color_override("font_outline_color", ink)
	coins_label.add_theme_constant_override("outline_size", 7)
	coins_label.add_theme_font_size_override("font_size", 24)


func _make_panel_style(background: Color, border: Color, border_width: int) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(14)
	style.shadow_color = Color(0, 0, 0, 0.45)
	style.shadow_size = 5
	style.shadow_offset = Vector2(0, 4)
	return style


func toggle_pause() -> void:
	if _pause_open:
		resume_game()
	else:
		open_pause(false)


## Opens the pause overlay. With confirm_exit the overlay asks
## "Leave the match?" first, so a stray tap on Exit never throws the
## player out of the match (the old Exit button quit instantly).
func open_pause(confirm_exit: bool) -> void:
	_pause_open = true
	_exit_confirm_armed = confirm_exit
	_pause_overlay.visible = true
	if _pause_title != null:
		_pause_title.text = tr("Leave the match?") if confirm_exit else tr("Paused")
	if _pause_resume_button != null:
		_pause_resume_button.text = tr("Keep playing") if confirm_exit else tr("Resume")
	# Only freeze the world offline; in multiplayer the match must go on.
	if NetworkManager.is_single:
		get_tree().paused = true


func resume_game() -> void:
	_pause_open = false
	_exit_confirm_armed = false
	if _pause_overlay != null:
		_pause_overlay.visible = false
	get_tree().paused = false


func is_pause_open() -> bool:
	return _pause_open


func is_exit_confirm_open() -> bool:
	return _pause_open and _exit_confirm_armed


## On-screen pause button (top-right): pause used to be keyboard-only
## (ui_cancel), so on Android there was no way to pause at all. The Exit
## button moves below it and only opens the confirmation overlay.
func _build_pause_button() -> void:
	_pause_button = Button.new()
	_pause_button.name = "PauseButton"
	_pause_button.text = "II"
	_pause_button.tooltip_text = tr("Pause")
	_pause_button.focus_mode = Control.FOCUS_NONE
	_pause_button.anchor_left = 1.0
	_pause_button.anchor_right = 1.0
	_pause_button.add_theme_font_size_override("font_size", 30)
	_style_round_button(_pause_button, Color("1d3a52"), Color("0a1c2c"), Color("2a5578"), Color("7fd4ff"), 18)
	_pause_button.pressed.connect(func() -> void: open_pause(false))
	hud_root.add_child(_pause_button)
	# Exit drops under the pause button, out of the thumb's firing
	# corner; it no longer quits the match by itself. Exact offsets
	# come from _layout_touch_controls (bigger targets on phones).
	exit_button.focus_mode = Control.FOCUS_NONE
	exit_button.add_theme_font_size_override("font_size", 20)
	_style_round_button(exit_button, Color("5c2320"), Color("2c100e"), Color("7d322c"), Color("ffb0a0"), 14)


## Red edge vignette + flashing label at low HP: the health bar alone is
## easy to miss mid-fight on a phone. Mouse filter stays IGNORE (and it is
## not a Label) so tap-to-fire over the playfield is never blocked.
func _build_low_hp_warning() -> void:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.55, 0.82, 1.0])
	gradient.colors = PackedColorArray([
		Color(0.85, 0.08, 0.05, 0.0),
		Color(0.85, 0.08, 0.05, 0.0),
		Color(0.85, 0.08, 0.05, 0.35),
		Color(0.8, 0.05, 0.04, 0.9),
	])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 512
	texture.height = 512
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	_low_hp_vignette = TextureRect.new()
	_low_hp_vignette.name = "LowHpVignette"
	_low_hp_vignette.texture = texture
	_low_hp_vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_low_hp_vignette.stretch_mode = TextureRect.STRETCH_SCALE
	_low_hp_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_low_hp_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_low_hp_vignette.visible = false
	hud_root.add_child(_low_hp_vignette)
	hud_root.move_child(_low_hp_vignette, 0)
	_low_hp_label = Label.new()
	_low_hp_label.name = "LowHpLabel"
	_low_hp_label.text = tr("Low health!")
	_low_hp_label.position = Vector2(24, 88)
	_low_hp_label.add_theme_font_size_override("font_size", 24)
	_low_hp_label.add_theme_color_override("font_color", Color(1.0, 0.35, 0.3))
	_low_hp_label.add_theme_color_override("font_outline_color", Color(0.016, 0.043, 0.098))
	_low_hp_label.add_theme_constant_override("outline_size", 7)
	_low_hp_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_low_hp_label.visible = false
	hud_root.add_child(_low_hp_label)


func update_low_hp(ratio: float) -> void:
	_health_ratio = clampf(ratio, 0.0, 1.0)
	var active: bool = is_low_hp_warning_active()
	if _low_hp_vignette != null:
		_low_hp_vignette.visible = active
	if _low_hp_label != null:
		_low_hp_label.visible = active


func is_low_hp_warning_active() -> bool:
	return _health_ratio > 0.0 and _health_ratio <= LOW_HP_THRESHOLD


func _animate_low_hp_warning() -> void:
	if not is_low_hp_warning_active():
		return
	var severity: float = (LOW_HP_THRESHOLD - _health_ratio) / LOW_HP_THRESHOLD
	var pulse: float = 0.7 + 0.3 * sin(float(Time.get_ticks_msec()) / 1000.0 * 6.0)
	if _low_hp_vignette != null:
		_low_hp_vignette.modulate.a = lerpf(0.4, 0.95, severity) * pulse
	if _low_hp_label != null:
		_low_hp_label.modulate.a = pulse


## Outside-zone warning: zone damage used to arrive with no explanation.
## Big pulsing label under the match panel; mouse filter IGNORE so
## tap-to-fire is never blocked.
func _build_zone_warning() -> void:
	_zone_warning_label = Label.new()
	_zone_warning_label.name = "ZoneWarningLabel"
	_zone_warning_label.text = tr("Outside the zone! Run to the circle!")
	_zone_warning_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_zone_warning_label.position = Vector2(-260, 104)
	_zone_warning_label.size = Vector2(520, 44)
	_zone_warning_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_zone_warning_label.add_theme_font_size_override("font_size", 30)
	_zone_warning_label.add_theme_color_override("font_color", Color(0.75, 0.98, 1.0))
	_zone_warning_label.add_theme_color_override("font_outline_color", Color(0.016, 0.043, 0.098))
	_zone_warning_label.add_theme_constant_override("outline_size", 8)
	_zone_warning_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_zone_warning_label.visible = false
	hud_root.add_child(_zone_warning_label)


func _update_zone_warning(game: Node) -> void:
	if _zone_warning_label == null:
		return
	var active: bool = false
	if game != null and game.has_method("is_position_outside_zone") \
			and is_instance_valid(player) and not player._dead and not player.is_airborne:
		active = bool(game.call("is_position_outside_zone", player.global_position))
	_zone_warning_label.visible = active
	if active:
		var pulse: float = 0.82 + 0.18 * sin(float(Time.get_ticks_msec()) / 1000.0 * 7.0)
		_zone_warning_label.modulate.a = pulse


func is_zone_warning_active() -> bool:
	return _zone_warning_label != null and _zone_warning_label.visible


func _build_pause_overlay() -> void:
	_pause_overlay = Control.new()
	_pause_overlay.name = "PauseOverlay"
	_pause_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_pause_overlay.visible = false
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.03, 0.07, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	center.add_child(box)
	_pause_title = Label.new()
	_pause_title.name = "PauseTitle"
	_pause_title.text = tr("Paused")
	_pause_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_title.add_theme_font_size_override("font_size", 44)
	box.add_child(_pause_title)
	_pause_resume_button = Button.new()
	_pause_resume_button.name = "PauseResumeButton"
	_pause_resume_button.text = tr("Resume")
	_pause_resume_button.custom_minimum_size = Vector2(320, 72)
	_pause_resume_button.add_theme_font_size_override("font_size", 28)
	_pause_resume_button.focus_mode = Control.FOCUS_NONE
	_pause_resume_button.pressed.connect(resume_game)
	box.add_child(_pause_resume_button)
	_pause_exit_button = Button.new()
	_pause_exit_button.name = "PauseExitButton"
	_pause_exit_button.text = tr("Exit to menu")
	_pause_exit_button.custom_minimum_size = Vector2(320, 72)
	_pause_exit_button.add_theme_font_size_override("font_size", 28)
	_pause_exit_button.focus_mode = Control.FOCUS_NONE
	_pause_exit_button.pressed.connect(_on_pause_exit_pressed)
	box.add_child(_pause_exit_button)
	add_child(_pause_overlay)


## HUD Exit button: ask first, never quit the match on one stray tap.
func _on_exit_button_pressed() -> void:
	open_pause(true)


func _on_pause_exit_pressed() -> void:
	if not _exit_confirm_armed:
		# First tap inside plain pause only arms the confirmation.
		open_pause(true)
		return
	resume_game()
	get_node("/root/NetworkManager").leave_game()
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")

func _update_dash_indicator() -> void:
	if not is_instance_valid(player):
		return
	var ratio: float = player.dash_cooldown_ratio()
	dash_fill.offset_right = 240.0 * ratio
	var ready: bool = player.dash_ready()
	if _dash_fill_style != null:
		var fill_color: Color = Color(0.25, 0.8, 1.0) if ready else Color(0.35, 0.45, 0.6)
		_dash_fill_style.bg_color = fill_color
		_dash_fill_style.border_color = fill_color
	if ready:
		dash_label.text = tr("DASH READY") if SettingsManager.mobile_controls_enabled() else tr("DASH READY — Shift / Space")
	else:
		dash_label.text = tr("DASH %.1fs") % (player.dash_cooldown_remaining())
	dash_button.disabled = not ready
	dash_button.modulate = Color.WHITE if ready else Color(1.0, 1.0, 1.0, 0.55)


func _on_dash_pressed() -> void:
	if is_instance_valid(player):
		player.try_dash()


func _on_reload_pressed() -> void:
	if is_instance_valid(player):
		player.reload()


func _on_action_pressed() -> void:
	if is_instance_valid(player):
		player.perform_selected_action()
