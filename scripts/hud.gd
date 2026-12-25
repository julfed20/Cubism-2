extends CanvasLayer
class_name GameHUD

const CandyFace := preload("res://scripts/candy_face.gd")
const GlowButton := preload("res://scripts/glow_button.gd")

@export var player: GamePlayer

@onready var health_background: Panel = $HUDRoot/HealthBackground
@onready var health_fill: Panel = $HUDRoot/HealthBackground/HealthFill
@onready var health_label: Label = $HUDRoot/HealthBackground/HealthLabel
@onready var weapon_label: Label = $HUDRoot/WeaponLabel
@onready var coins_panel: Panel = $HUDRoot/CoinsPanel
@onready var coins_label: Label = $HUDRoot/CoinsPanel/CoinsLabel
@onready var slot_container: HBoxContainer = $HUDRoot/SlotContainer
@onready var selected_item_label: Label = $HUDRoot/SelectedItemLabel
@onready var dash_button: Button = $HUDRoot/DashButton
@onready var reload_button: Button = $HUDRoot/ReloadButton
@onready var action_button: Button = $HUDRoot/ActionButton
@onready var virtual_joystick: Control = $HUDRoot/VirtualJoystick
@onready var match_panel: Panel = $HUDRoot/MatchPanel
@onready var match_time_label: Label = $HUDRoot/MatchPanel/MatchTime
@onready var match_zone_label: Label = $HUDRoot/MatchPanel/MatchZone
@onready var portal_toast: Panel = $HUDRoot/PortalToast
@onready var portal_label: Label = $HUDRoot/PortalToast/PortalLabel
@onready var debug_panel: Panel = $HUDRoot/DebugPanel
@onready var debug_info: Label = $HUDRoot/DebugPanel/DebugInfo
@onready var hud_root: Control = $HUDRoot

var slot_panels: Array[Panel] = []
var slot_icons: Array[TextureRect] = []
var slot_amounts: Array[Label] = []
var slot_badges: Array[Label] = []
var armor_panel: Panel
var armor_label: Label
var boss_panel: Panel
var boss_label: Label
var boss_bar_background: Panel
var boss_bar_fill: Panel
var boss_hp_label: Label
var _last_armor_reduction: float = -1.0
var _normal_style: StyleBoxFlat
var _selected_style: StyleBoxFlat
var _health_bg_style: StyleBoxFlat
var _health_fill_style: StyleBoxFlat
var _bound_inventory: Inventory
var _bound_health: Node
var _warned_sprite_ids: Dictionary = {}
var _debug_update_timer: float = 0.0
# Match timer/counters refresh at 10 Hz (they used to rebuild strings
# and rescan the enemy group every frame); a status change refreshes
# immediately so wave/victory announcements never lag.
var _match_text_timer: float = 0.0
var _last_match_status: String = "\u0001"
# The action button used to rebuild its info Dictionary (item lookup,
# translations, inventory scans) every rendered frame. 20 Hz is
# invisible for a button state, inventory/health changes refresh it
# immediately, and the press handler re-checks freshness in the
# player, so nothing can fire on stale state.
const ACTION_BUTTON_INTERVAL: float = 0.05
var _action_button_timer: float = 0.0
var _last_action_icon: String = "\u0001"
var _last_action_label: String = "\u0001"
var _last_action_enabled: bool = false
var _action_icons: Dictionary = {}
var _pause_overlay: Control
var _pause_open: bool = false
var _exit_confirm_armed: bool = false
var _pause_title: Label
var _pause_resume_button: Button
var _pause_exit_button: Button
var _pause_button: Button
var _opening_panel: Panel
var _opening_objective_label: Label
var _opening_controls_label: Label
var _opening_menu_button: Button
var _fight_label: VBoxContainer
var _ring_minimal: bool = false
var _ring_elapsed: float = 0.0
## Gradual, as-needed teaching (owner spec 2026-12-24): the safe
## tutorial only teaches walking, exploring the map, then shooting.
## Dash and reload are NOT dumped here -- they are taught later, in
## context, when a runner/special zombie or an empty magazine makes
## them matter (context tips, once ever). Perks are explained at the
## first perk offer, when their time comes.
const TUTORIAL_STEPS: Array[String] = ["move", "explore", "aim"]
const TUTORIAL_EXPLORE_DISTANCE: float = 700.0
const TUTORIAL_EXPLORE_TIMEOUT_MSEC: int = 14000
## Dash-dodge lessons share one learning: dashing during any of
## them means the player knows dash, so the others never repeat
## (owner 2026-12-24: never repeated once learned).
const DASH_LESSON_TIPS: Array[String] = [
	"dash_runner", "dash_spitter", "dash_boss", "dash_exploder"]
var _tutorial_overlay: TutorialOverlay
var _tutorial_title: Label
var _tutorial_skip_button: Button
var _tutorial_step: int = -1
var _tutorial_started: bool = false
var _tutorial_safe_tasks: bool = false
## FTUE funnel timing (ftue_step events, see ANALYTICS.md).
var _tutorial_started_msec: int = 0
var _tutorial_step_started_msec: int = 0
var _tutorial_explore_from: Vector2 = Vector2.ZERO
var _tutorial_explore_armed: bool = false
## Gradual HUD reveal (owner 2026-12-24): during the tutorial the
## interface itself appears piece by piece, smoothly animated, only
## as each part becomes necessary -- armor, shop, the top time
## panel, inventory, weapon/ammo and the buttons are NOT all on
## screen from the start. Move/explore shows the joystick alone;
## health/inventory/weapon pop in when the enemy (aim step) makes
## them matter, armor when a piece is worn, coins when first earned,
## and time/shop/dash/pause cascade in as Classic begins. A pickup
## or damage mid-tutorial reveals its plate at that moment instead.
## Outside the tutorial the gate is off and the full HUD is as before.
const HUD_REVEAL_GROUPS: Array[String] = [
	"health", "inventory", "weapon", "armor", "time", "coins",
	"shop", "dash", "pause"]
var _hud_reveal_active: bool = false
var _hud_revealed: Dictionary = {}
var _hud_animating: Dictionary = {}
var _hud_tweens: Array[Tween] = []
var _tutorial_coins_at_start: int = -1
var _tutorial_armor_at_start: float = 0.0
var _tutorial_health_at_start: float = 1.0
var _tutorial_item_counts: Dictionary = {}
var _tutorial_auto_reload_label: Label
var _tutorial_auto_reloads: int = 0
var _tip_id: String = ""
var _tip_action: String = ""
var _tip_started_msec: int = 0
var _tip_deadline_msec: int = 0
var _tip_cooldown_until_msec: int = 0
# Movement lesson state (chest / zone): the target the player must
# actually walk to, whether they have started moving toward it, and
# how close counts as arrived. The tip ends on arrival, not on a
# timer guess (owner spec 2026-12-23).
var _tip_target_node: Node2D
var _tip_target_world: Vector2 = Vector2.ZERO
var _tip_reach_radius: float = 0.0
var _tip_moving: bool = false
var _tip_move_text: String = ""
## Guided medkit lesson (owner 2026-12-24): low HP teaches healing
## by doing -- lit medkit slot, or a guaranteed-medkit chest with a
## dashed path + edge arrow under a dimmed spotlight, until used.
var _medkit_lesson_active: bool = false
var _medkit_phase: String = ""
var _medkit_target: Node2D
var _medkit_start_hp: float = 0.0
var _caravan_guide_active: bool = false
## Drag a slot out of the bar to drop the item (owner 2026-12-24:
## drag only, no drop button). Press still just selects; the drag
## starts after a real move so taps keep working as before.
var _drag_slot: int = -1
var _drag_start: Vector2 = Vector2.ZERO
var _drag_active: bool = false
var _drag_ghost: TextureRect
const SLOT_DRAG_THRESHOLD: float = 28.0
var _shop_button: Button
var _shop_overlay: Control
var _shop_panel: PanelContainer
var _shop_open: bool = false
var _shop_cards: Dictionary = {}
var _shop_offer_weapons: Dictionary = {}
var _shop_coins_label: Label
var _shop_title_label: Label
var _shop_subtitle_label: Label
var _shop_feedback_label: Label
var _shop_close_button: Button
var _shop_pending_offer: String = ""
var _shop_refresh_timer: float = 0.0
var _shop_signal_game: Node
var _perk_overlay: Control
var _perk_panel: PanelContainer
var _perk_open: bool = false
var _perk_cards_box: HBoxContainer
var _perk_title_label: Label
var _perk_subtitle_label: Label
var _perk_owned_label: Label
var _perk_timer_label: Label
var _perk_time_left: float = 0.0
var _perk_last_second: int = -1
var _perk_signal_game: Node
var _medkit_swap_panel: Panel
var _medkit_swap_label: Label
var _medkit_swap_tween: Tween
var _low_hp_vignette: TextureRect
var _low_hp_label: Label
var _zone_warning_label: Label
var _health_ratio: float = 1.0
var _prev_health_ratio: float = 1.0
var _last_coins: int = -1
var _safe_insets: Vector4 = Vector4.ZERO # left, top, right, bottom
var _drop_mode: bool = false
var _death_mode: bool = false
const LOW_HP_THRESHOLD: float = 0.3


func _ready() -> void:
	add_to_group("hud")
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_low_hp_warning()
	_build_armor_panel()
	_build_boss_panel()
	_build_medkit_swap_toast()
	_build_zone_warning()
	_build_pause_overlay()
	_build_pause_button()
	_build_opening_action()
	_build_tutorial()
	_build_shop_button()
	_build_shop_overlay()
	_build_perk_overlay()
	_apply_control_mode()
	_layout_hud()
	if not SettingsManager.control_mode_changed.is_connected(_on_control_mode_changed):
		SettingsManager.control_mode_changed.connect(_on_control_mode_changed)
	if not get_viewport().size_changed.is_connected(_layout_hud):
		get_viewport().size_changed.connect(_layout_hud)
	if not get_viewport().size_changed.is_connected(_apply_safe_area):
		get_viewport().size_changed.connect(_apply_safe_area)
	_layout_hud()
	_apply_safe_area()
	_normal_style = _make_panel_style(Color(0.23, 0.16, 0.11, 0.90), Color(0.85, 0.62, 0.32, 1.0), 3)
	_selected_style = _make_panel_style(Color(0.42, 0.28, 0.16, 0.98), Color(0.863, 0.702, 0.259, 1.0), 5)
	_health_bg_style = _make_panel_style(Color(0.16, 0.11, 0.07, 0.92), Color(0.35, 0.24, 0.15, 1.0), 4)
	_health_fill_style = _make_panel_style(Color(0.455, 0.714, 0.396, 1.0), Color(0.455, 0.714, 0.396, 1.0), 0)
	_style_hud_labels()
	health_background.add_theme_stylebox_override("panel", _health_bg_style)
	health_fill.add_theme_stylebox_override("panel", _health_fill_style)
	reload_button.pressed.connect(_on_reload_pressed)
	dash_button.pressed.connect(_on_dash_pressed)
	dash_button.pressed.connect(func() -> void:
			_tutorial_action_done("dash"))
	reload_button.pressed.connect(func() -> void:
			_tutorial_action_done("reload"))
	# Space is the dash key; a focused HUD button would eat it instead.
	for hud_button: Button in [dash_button, reload_button, action_button]:
		hud_button.focus_mode = Control.FOCUS_NONE
	_style_round_button(dash_button, Color("8a5f36"), Color("3a2a1c"), Color("c79a5b"), Color("ffffff"), 48)
	action_button.pressed.connect(_on_action_pressed)
	_load_action_icons()
	_style_round_button(reload_button, Color("8a5f36"), Color("3a2a1c"), Color("c79a5b"), Color("ffffff"), 48)
	_style_round_button(action_button, Color("d59445"), Color("68471d"), Color("e2b773"), Color("ffffff"), 56)
	reload_button.icon = _get_action_icon("reload")
	reload_button.tooltip_text = tr("Reload weapon")
	reload_button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	action_button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	reload_button.add_theme_constant_override("icon_max_width", 50)
	action_button.add_theme_constant_override("icon_max_width", 60)
	match_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.20, 0.14, 0.09, 0.94), Color(0.85, 0.62, 0.32, 1.0), 3))
	coins_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.20, 0.14, 0.09, 0.94), Color(0.867, 0.655, 0.282, 1.0), 3))
	portal_toast.add_theme_stylebox_override("panel", _make_panel_style(Color("3a2a1c"), Color("c9a86a"), 3))
	debug_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.024, 0.039, 0.051, 0.9), Color(0.267, 0.604, 0.663, 0.9), 1))
	# Below the shop button / armor plate instead of covering them.
	debug_panel.offset_top = 340.0
	debug_panel.offset_bottom = 488.0
	portal_toast.hide()
	debug_panel.hide()
	# Candy gloss shine on the plates (design v2); labels move back on top.
	_add_gloss(health_background, 16.0)
	health_background.move_child(health_label, -1)
	_add_gloss(coins_panel, 16.0)
	coins_panel.move_child(coins_label, -1)
	_add_gloss(match_panel, 16.0)
	match_panel.move_child(match_time_label, -1)
	match_panel.move_child(match_zone_label, -1)
	_add_gloss(portal_toast, 16.0)
	portal_toast.move_child(portal_label, -1)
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
			_add_gloss(panel, 16.0)
			var badge := Label.new()
			badge.name = "EquippedBadge"
			badge.text = "★"
			badge.position = Vector2(4, 0)
			badge.size = Vector2(40, 40)
			badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			badge.add_theme_font_size_override("font_size", 30)
			badge.add_theme_color_override("font_color", Color(0.875, 0.745, 0.325))
			badge.add_theme_color_override("font_outline_color",
					Color(0.02, 0.055, 0.094))
			badge.add_theme_constant_override("outline_size", 7)
			badge.visible = false
			panel.add_child(badge)
			slot_badges.append(badge)
			panel.mouse_filter = Control.MOUSE_FILTER_STOP
			panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			panel.gui_input.connect(_on_slot_gui_input.bind(slot_index))
	_layout_hud()


func _exit_tree() -> void:
	# Reveal/auto-reload tweens must not outlive the HUD (scene
	# change mid-cascade left callbacks on freed controls).
	for tween: Tween in _hud_tweens:
		if tween != null and tween.is_valid():
			tween.kill()
	_hud_tweens.clear()


## Armor plate under the coins: total worn defense, only while the
## hero actually wears a piece. Big text, same candy plate style.
func _build_armor_panel() -> void:
	armor_panel = Panel.new()
	armor_panel.name = "ArmorPanel"
	armor_panel.position = Vector2(24, 232)
	armor_panel.size = Vector2(340, 52)
	armor_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	armor_panel.add_theme_stylebox_override("panel",
			_make_panel_style(Color(0.20, 0.14, 0.09, 0.94),
					Color(0.42, 0.843, 0.878, 1.0), 3))
	armor_label = Label.new()
	armor_label.name = "ArmorLabel"
	armor_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	armor_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	armor_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	armor_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	armor_label.add_theme_font_size_override("font_size", 28)
	armor_label.add_theme_color_override("font_color", Color(0.62, 0.929, 0.925))
	armor_label.add_theme_color_override("font_outline_color",
			Color(0.02, 0.055, 0.094))
	armor_label.add_theme_constant_override("outline_size", 7)
	armor_panel.add_child(armor_label)
	armor_panel.visible = false
	hud_root.add_child(armor_panel)


## Boss health plate under the match panel: name, big red bar and
## exact HP, only while a zombie boss is alive in the match.
func _build_boss_panel() -> void:
	boss_panel = Panel.new()
	boss_panel.name = "BossPanel"
	boss_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_panel.add_theme_stylebox_override("panel",
			_make_panel_style(Color(0.157, 0.055, 0.071, 0.94),
					Color(0.878, 0.475, 0.341, 1.0), 3))
	boss_label = Label.new()
	boss_label.name = "BossLabel"
	boss_label.text = "🧟 " + tr("KORYAGA BOSS")
	boss_label.position = Vector2(16, 2)
	boss_label.size = Vector2(420, 34)
	boss_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_label.add_theme_font_size_override("font_size", 28)
	boss_label.add_theme_color_override("font_color", Color(0.906, 0.631, 0.494))
	boss_label.add_theme_color_override("font_outline_color",
			Color(0.075, 0.024, 0.031))
	boss_label.add_theme_constant_override("outline_size", 7)
	boss_panel.add_child(boss_label)
	boss_hp_label = Label.new()
	boss_hp_label.name = "BossHpLabel"
	boss_hp_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	boss_hp_label.offset_left = -220.0
	boss_hp_label.offset_right = -16.0
	boss_hp_label.offset_top = 2.0
	boss_hp_label.offset_bottom = 36.0
	boss_hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	boss_hp_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_hp_label.add_theme_font_size_override("font_size", 28)
	boss_hp_label.add_theme_color_override("font_color", Color.WHITE)
	boss_hp_label.add_theme_color_override("font_outline_color",
			Color(0.075, 0.024, 0.031))
	boss_hp_label.add_theme_constant_override("outline_size", 7)
	boss_panel.add_child(boss_hp_label)
	boss_bar_background = Panel.new()
	boss_bar_background.name = "BossBarBackground"
	boss_bar_background.position = Vector2(16, 38)
	boss_bar_background.size = Vector2(688, 18)
	boss_bar_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_bar_background.add_theme_stylebox_override("panel",
			_make_panel_style(Color(0.075, 0.024, 0.031, 0.95),
					Color(0.435, 0.149, 0.118, 1.0), 2))
	boss_panel.add_child(boss_bar_background)
	boss_bar_fill = Panel.new()
	boss_bar_fill.name = "BossBarFill"
	boss_bar_fill.position = Vector2(2, 2)
	boss_bar_fill.size = Vector2(684, 14)
	boss_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_bar_fill.add_theme_stylebox_override("panel",
			_make_panel_style(Color(0.839, 0.325, 0.243, 1.0),
					Color(0.839, 0.325, 0.243, 1.0), 0))
	boss_bar_background.add_child(boss_bar_fill)
	boss_panel.visible = false
	hud_root.add_child(boss_panel)


func _update_boss_panel(game: Node) -> void:
	if boss_panel == null:
		return
	if game == null or not game.has_method("get_boss_hud_state"):
		boss_panel.visible = false
		return
	var state: Dictionary = game.call("get_boss_hud_state") as Dictionary
	var show: bool = bool(state.get("visible", false)) and not _drop_mode
	boss_panel.visible = show
	# The portal toast stacks under the boss plate (same edges, see
	# _layout_hud); without a boss it sits right under the match plate.
	portal_toast.offset_top = 188.0 if show else 116.0
	portal_toast.offset_bottom = portal_toast.offset_top + 56.0
	if not show:
		return
	var ratio: float = clampf(float(state.get("ratio", 1.0)), 0.0, 1.0)
	var inner_width: float = maxf(boss_bar_background.size.x - 4.0, 1.0)
	boss_bar_fill.size.x = inner_width * ratio
	_set_text(boss_hp_label, "%d / %d" % [int(state.get("hp", 0)),
			int(state.get("max_hp", 0))])
	var enraged: bool = bool(state.get("enraged", false))
	_set_text(boss_label, "🧟 " + (tr("CHEST KEEPER")
			if bool(state.get("secret", false))
			else tr("KORYAGA BOSS")) + (" 🔥" if enraged else ""))
	boss_panel.modulate = Color(1.25, 0.85, 0.8) if enraged else Color.WHITE


## "Medkit first! X is on the ground nearby" -- the full-inventory
## swap must read as the game helping, not as an item vanishing:
## big green candy plate above the slots, pop-in, a few seconds,
## and the freshly selected medkit slot pulses with it.
func _build_medkit_swap_toast() -> void:
	_medkit_swap_panel = Panel.new()
	_medkit_swap_panel.name = "MedkitSwapToast"
	_medkit_swap_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_medkit_swap_panel.add_theme_stylebox_override("panel",
			_make_panel_style(Color(0.055, 0.20, 0.10, 0.95),
					Color(0.439, 0.827, 0.322, 1.0), 4))
	_medkit_swap_label = Label.new()
	_medkit_swap_label.name = "MedkitSwapLabel"
	_medkit_swap_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_medkit_swap_label.offset_left = 20.0
	_medkit_swap_label.offset_right = -20.0
	_medkit_swap_label.horizontal_alignment = \
			HORIZONTAL_ALIGNMENT_CENTER
	_medkit_swap_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_medkit_swap_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_medkit_swap_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_medkit_swap_label.add_theme_font_size_override("font_size", 32)
	_medkit_swap_label.add_theme_color_override("font_color",
			Color(0.85, 1.0, 0.80))
	_medkit_swap_label.add_theme_color_override(
			"font_outline_color", Color(0.02, 0.08, 0.03))
	_medkit_swap_label.add_theme_constant_override("outline_size", 8)
	_medkit_swap_panel.add_child(_medkit_swap_label)
	_add_gloss(_medkit_swap_panel, 16.0)
	_medkit_swap_panel.move_child(_medkit_swap_label, -1)
	_medkit_swap_panel.visible = false
	hud_root.add_child(_medkit_swap_panel)


func show_medkit_swap(dropped_id: String) -> void:
	if _medkit_swap_panel == null or dropped_id.is_empty():
		return
	var dropped_name: String = tr(str(
			ItemDB.get_item(dropped_id).get("name", dropped_id)))
	_medkit_swap_label.text = tr(
			"Medkit first! On the ground nearby: %s") % dropped_name
	_layout_hud()
	# Above the lesson dim: the toast is the explanation, it must
	# not be muted by the spotlight overlay.
	hud_root.move_child(_medkit_swap_panel, -1)
	_medkit_swap_panel.visible = true
	_medkit_swap_panel.modulate = Color.WHITE
	_medkit_swap_panel.scale = Vector2.ONE * 0.82
	UISoundManager.play_ui_sound("click.wav")
	if _medkit_swap_tween != null and _medkit_swap_tween.is_valid():
		_medkit_swap_tween.kill()
	_medkit_swap_tween = create_tween().bind_node(_medkit_swap_panel)
	_hud_tweens.append(_medkit_swap_tween)
	_medkit_swap_tween.tween_property(_medkit_swap_panel, "scale",
			Vector2.ONE, 0.30).set_trans(Tween.TRANS_BACK) \
			.set_ease(Tween.EASE_OUT)
	_medkit_swap_tween.tween_interval(2.6)
	_medkit_swap_tween.tween_property(_medkit_swap_panel,
			"modulate:a", 0.0, 0.4)
	_medkit_swap_tween.tween_callback(
			Callable(self, "_hide_medkit_swap_toast"))
	# The medkit slot itself pops so the eye lands on the heal
	# button's new item, not only on the toast.
	if is_instance_valid(player) and player.inventory != null:
		var slot_index: int = player.inventory.selected_slot
		if slot_index >= 0 and slot_index < slot_panels.size() \
				and str(player.inventory.get_slot(slot_index)
						.get("id", "")) == "medkit":
			var panel: Panel = slot_panels[slot_index]
			panel.pivot_offset = panel.size * 0.5
			panel.scale = Vector2.ONE * 1.34
			panel.modulate = Color(1.35, 1.5, 1.2)
			var slot_tween: Tween = create_tween().bind_node(panel)
			_hud_tweens.append(slot_tween)
			slot_tween.set_parallel(true)
			slot_tween.tween_property(panel, "scale",
					Vector2.ONE * 1.08, 0.45) \
					.set_trans(Tween.TRANS_BACK) \
					.set_ease(Tween.EASE_OUT)
			slot_tween.tween_property(panel, "modulate",
					Color.WHITE, 0.45)


func _hide_medkit_swap_toast() -> void:
	if _medkit_swap_panel != null:
		_medkit_swap_panel.visible = false
		_medkit_swap_panel.modulate = Color.WHITE


func _update_armor_panel() -> void:
	if armor_panel == null or not is_instance_valid(player):
		return
	var reduction: float = player.get_armor_reduction()
	if is_equal_approx(reduction, _last_armor_reduction):
		return
	_last_armor_reduction = reduction
	armor_panel.visible = reduction > 0.001
	if armor_panel.visible:
		armor_label.text = tr("Armor -%d%%") % roundi(reduction * 100.0)
	# The low-HP label sits where the plate is; step it down.
	if _low_hp_label != null:
		_low_hp_label.position.y = 292.0 if armor_panel.visible else 232.0


## BR drop (plane cutscene / flight / parachute): the whole HUD
## hides — health, coins, timer, counters, action/dash/reload
## buttons, joystick, pause and weapon slots — so only the big
## JUMP button (owned by BrDrop) is on screen. Landing restores it.
func set_drop_mode(active: bool) -> void:
	_drop_mode = active
	_apply_hud_visibility()
	if active:
		_pause_open = false
		_exit_confirm_armed = false
		_shop_open = false
		_shop_pending_offer = ""
		if _shop_overlay != null:
			_shop_overlay.visible = false
		if _pause_overlay != null:
			_pause_overlay.visible = false
		if debug_panel != null:
			debug_panel.visible = false


func is_drop_mode() -> bool:
	return _drop_mode


## Death / defeat screen: the whole HUD hides so only the death
## title stands over the open game view. Respawn restores it.
func set_death_mode(active: bool) -> void:
	_death_mode = active
	_apply_hud_visibility()
	if active:
		_pause_open = false
		_exit_confirm_armed = false
		_shop_open = false
		_shop_pending_offer = ""
		if _shop_overlay != null:
			_shop_overlay.visible = false
		if _pause_overlay != null:
			_pause_overlay.visible = false
		if debug_panel != null:
			debug_panel.visible = false


func is_death_mode() -> bool:
	return _death_mode


func _apply_hud_visibility() -> void:
	if hud_root != null:
		hud_root.visible = not _drop_mode and not _death_mode


func _apply_control_mode() -> void:
	var mobile_controls_enabled: bool = SettingsManager.mobile_controls_enabled()
	virtual_joystick.visible = mobile_controls_enabled
	virtual_joystick.mouse_filter = Control.MOUSE_FILTER_PASS if mobile_controls_enabled else Control.MOUSE_FILTER_IGNORE
	# Dash stays visible on desktop too: its cooldown is shown on the
	# button itself now that the separate dash panel is gone.
	dash_button.visible = true
	reload_button.visible = mobile_controls_enabled
	action_button.visible = mobile_controls_enabled
	if virtual_joystick.has_method("set_controls_enabled"):
		virtual_joystick.call("set_controls_enabled", mobile_controls_enabled)
	# Control-mode switches must not resurrect tutorial plates that
	# have not been revealed yet.
	_apply_tutorial_hud_visibility()


func _on_control_mode_changed(_mode: String) -> void:
	_apply_control_mode()
	_layout_hud()


## Unified HUD layout (merge of mobile layout 44b81e5 and the
## big-readable redesign): the match plate is just a huge timer plus
## one counters line (no permanent mode name), touch targets are
## thumb-sized on phones (action 120, dash/reload 96; desktop
## 104/84), pause is 88x88, there is no Exit button or action
## caption in the HUD (exit lives in pause behind confirmation),
## and the 80x80 slot row slides left only as far as needed to
## clear the action-button cluster instead of shrinking.
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_layout_hud()


func _layout_hud() -> void:
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	if viewport_size.x <= 0.0:
		return
	var panel_width: float = clampf(viewport_size.x - 24.0, 320.0, 560.0)
	# Keep the plate clear of the health bar (ends at x=364) and of the
	# pause button (starts 112 px from the right edge) on narrow screens.
	var panel_left: float = clampf((viewport_size.x - panel_width) * 0.5,
		376.0, maxf(376.0, viewport_size.x - 124.0 - panel_width))
	if viewport_size.x < 900.0:
		panel_left = (viewport_size.x - panel_width) * 0.5
	match_panel.anchor_left = 0.0
	match_panel.anchor_right = 0.0
	match_panel.anchor_top = 0.0
	match_panel.anchor_bottom = 0.0
	match_panel.offset_left = panel_left
	match_panel.offset_top = 12.0
	match_panel.offset_right = panel_left + panel_width
	match_panel.offset_bottom = 108.0
	match_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	match_time_label.offset_left = 12.0
	match_time_label.offset_top = 4.0
	match_time_label.offset_right = panel_width - 12.0
	match_time_label.offset_bottom = 54.0
	match_zone_label.offset_left = 12.0
	match_zone_label.offset_top = 56.0
	match_zone_label.offset_right = panel_width - 12.0
	match_zone_label.offset_bottom = 92.0
	match_zone_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	# Owner playtest 2026-12-23 (0:23): the stacked top-centre plates
	# each had their own width/centre (match 560 clamped left, portal
	# toast a fixed 600 centred, boss up to 720 centred), so together
	# they zigzagged instead of forming one visual rectangle. Every
	# plate in the stack now shares the match plate's exact left and
	# right edges, stacked with one uniform 8 px gap.
	if boss_panel != null:
		boss_panel.anchor_left = 0.0
		boss_panel.anchor_right = 0.0
		boss_panel.offset_left = panel_left
		boss_panel.offset_right = panel_left + panel_width
		boss_panel.offset_top = 116.0
		boss_panel.offset_bottom = 180.0
		boss_bar_background.offset_right = panel_width - 16.0
		boss_bar_fill.size.x = minf(boss_bar_fill.size.x,
				panel_width - 36.0)
	portal_toast.anchor_left = 0.0
	portal_toast.anchor_right = 0.0
	portal_toast.offset_left = panel_left
	portal_toast.offset_right = panel_left + panel_width
	var boss_shown: bool = boss_panel != null and boss_panel.visible
	portal_toast.offset_top = 188.0 if boss_shown else 116.0
	portal_toast.offset_bottom = portal_toast.offset_top + 56.0
	# Same rectangle rule for the left column: health, coins, shop
	# and armor used to be 340/200/240/216 wide. One shared width,
	# one left edge, uniform 8 px gaps.
	const COLUMN_LEFT := 24.0
	const COLUMN_WIDTH := 340.0
	health_background.offset_left = COLUMN_LEFT
	health_background.offset_right = COLUMN_LEFT + COLUMN_WIDTH
	health_background.offset_top = 24.0
	health_background.offset_bottom = 68.0
	coins_panel.offset_left = COLUMN_LEFT
	coins_panel.offset_right = COLUMN_LEFT + COLUMN_WIDTH
	coins_panel.offset_top = 76.0
	coins_panel.offset_bottom = 128.0
	coins_label.offset_right = COLUMN_WIDTH - 12.0
	if _shop_button != null:
		_shop_button.position = Vector2(COLUMN_LEFT, 136.0)
		_shop_button.size = Vector2(COLUMN_WIDTH, 88.0)
		_shop_button.custom_minimum_size = Vector2(COLUMN_WIDTH, 88.0)
		_shop_button.pivot_offset = _shop_button.size * 0.5
	if armor_panel != null:
		armor_panel.position = Vector2(COLUMN_LEFT, 232.0)
		armor_panel.size = Vector2(COLUMN_WIDTH, 52.0)

	var mobile: bool = SettingsManager.mobile_controls_enabled()
	var margin: float = 24.0
	var gap: float = 12.0
	var action_size: float = 120.0 if mobile else 104.0
	var side_size: float = 96.0 if mobile else 84.0
	# A long translated label (SAH dash) widens its button past the
	# square side_size; measure the real minimums so the cluster
	# layout -- and the slot row sliding clear of it -- uses the
	# widths the player actually sees, not the assumed squares.
	var dash_font: Font = dash_button.get_theme_font("font")
	var dash_font_size: int = dash_button.get_theme_font_size("font_size")
	var dash_text_width: float = dash_font.get_string_size(
			tr("DASH"), HORIZONTAL_ALIGNMENT_LEFT, -1,
			dash_font_size).x + 36.0
	var action_width: float = maxf(action_size,
			action_button.get_combined_minimum_size().x)
	var reload_width: float = maxf(side_size,
			reload_button.get_combined_minimum_size().x)
	var dash_width: float = maxf(maxf(side_size, dash_text_width),
			dash_button.get_combined_minimum_size().x)
	var center_y: float = -(margin + action_size * 0.5)
	action_button.offset_left = -(margin + action_width)
	action_button.offset_right = -margin
	action_button.offset_top = center_y - action_size * 0.5
	action_button.offset_bottom = center_y + action_size * 0.5
	reload_button.offset_right = action_button.offset_left - gap
	reload_button.offset_left = reload_button.offset_right - reload_width
	reload_button.offset_top = center_y - side_size * 0.5
	reload_button.offset_bottom = center_y + side_size * 0.5
	dash_button.offset_right = reload_button.offset_left - gap
	dash_button.offset_left = dash_button.offset_right - dash_width
	dash_button.offset_top = reload_button.offset_top
	dash_button.offset_bottom = reload_button.offset_bottom
	if _pause_button != null:
		_pause_button.offset_left = -(margin + 88.0)
		_pause_button.offset_right = -margin
		_pause_button.offset_top = 16.0
		_pause_button.offset_bottom = 104.0
	if _opening_menu_button != null:
		_opening_menu_button.offset_left = -(margin + 88.0 + gap + 150.0)
		_opening_menu_button.offset_right = -(margin + 88.0 + gap)
		_opening_menu_button.offset_top = 16.0
		_opening_menu_button.offset_bottom = 104.0
	if _opening_panel != null:
		var opening_width: float = clampf(viewport_size.x - 32.0, 320.0, 900.0)
		var opening_left: float = (viewport_size.x - opening_width) * 0.5
		_opening_panel.offset_left = opening_left
		_opening_panel.offset_right = opening_left + opening_width
		_opening_panel.offset_top = 118.0
		_opening_panel.offset_bottom = 202.0
		_opening_objective_label.offset_right = opening_width - 16.0
		_opening_controls_label.offset_right = opening_width - 16.0

	var slots_width: float = 9.0 * 80.0 + 8.0 * 6.0
	var slots_left: float = (viewport_size.x - slots_width) * 0.5
	# Never slide under the action cluster (margin + action + gaps +
	# dash/reload); slide the whole 80x80 row left instead.
	var cluster_width: float = margin + action_width + gap * 2.0 + reload_width + dash_width
	slots_left = minf(slots_left, viewport_size.x - cluster_width - 12.0 - slots_width)
	slots_left = maxf(slots_left, 12.0)
	slot_container.anchor_left = 0.0
	slot_container.anchor_right = 0.0
	slot_container.offset_left = slots_left
	slot_container.offset_right = slots_left + slots_width
	var slots_center: float = slots_left + slots_width * 0.5
	selected_item_label.anchor_left = 0.0
	selected_item_label.anchor_right = 0.0
	selected_item_label.offset_left = slots_center - 320.0
	selected_item_label.offset_right = slots_center + 320.0
	if _medkit_swap_panel != null:
		# Above the slot row and its caption, clear of the
		# joystick (left) and the action cluster (right).
		var toast_width: float = minf(920.0,
				maxf(320.0, viewport_size.x - 32.0))
		_medkit_swap_panel.anchor_left = 0.0
		_medkit_swap_panel.anchor_right = 0.0
		_medkit_swap_panel.anchor_top = 1.0
		_medkit_swap_panel.anchor_bottom = 1.0
		_medkit_swap_panel.offset_left = slots_center \
				- toast_width * 0.5
		_medkit_swap_panel.offset_right = slots_center \
				+ toast_width * 0.5
		_medkit_swap_panel.offset_top = -248.0
		_medkit_swap_panel.offset_bottom = -164.0
		_medkit_swap_panel.pivot_offset = Vector2(
				toast_width * 0.5, 42.0)


## Safe-area insets (notch / punch-hole camera / rounded corners): HUD
## controls used to sit under the cutout on modern phones. The whole
## HUDRoot is inset; the low-HP vignette counter-insets so it still
## bleeds to the physical screen edge. Desktop/web report a
## full-window safe area, so insets stay zero there.
static func compute_safe_insets(safe_rect: Rect2i, window_size: Vector2i,
		viewport_size: Vector2) -> Vector4:
	return SafeArea.compute_insets(safe_rect, window_size, viewport_size)


func _apply_safe_area() -> void:
	apply_safe_area_insets(SafeArea.current_insets(hud_root))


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


static func _set_text(label: Label, value: String) -> void:
	# Assigning Label.text re-shapes and re-layouts even when the
	# string is identical; HUD labels change at most once a second.
	if label.text != value:
		label.text = value


func _process(_delta: float) -> void:
	_tick_perk_timer(_delta)
	_action_button_timer = maxf(0.0, _action_button_timer - _delta)
	# Self-sync with the hero's airborne state so the HUD hides for
	# the whole drop (single + online) and returns on landing even
	# if a caller forgets set_drop_mode().
	if is_instance_valid(player) and player.is_airborne != _drop_mode:
		set_drop_mode(player.is_airborne)
	_animate_low_hp_warning()
	var game: Node = get_tree().current_scene
	if game == null or not game.has_method("get_match_time_text"):
		# HUD is a child of the Game scene; current_scene can lag in tests.
		game = get_parent()
	_update_zone_warning(game)
	_update_opening_action(game)
	_update_tutorial()
	_update_medkit_lesson()
	_update_caravan_guide(game)
	if debug_panel.visible:
		_debug_update_timer -= _delta
		if _debug_update_timer <= 0.0:
			_debug_update_timer = 0.25
			_update_debug_info()
	_update_portal_hint(game)
	_update_boss_panel(game)
	_update_shop_button()
	_connect_perk_signals(game)
	if _shop_open:
		_shop_refresh_timer -= _delta
		if _shop_refresh_timer <= 0.0:
			_shop_refresh_timer = 0.25
			_refresh_shop()
	_match_text_timer -= _delta
	if game != null and game.has_method("get_match_time_text") \
			and (_match_text_timer <= 0.0
				or str(game.get("match_status")) != _last_match_status):
		_match_text_timer = 0.1
		_set_text(match_time_label, str(game.call("get_match_time_text")))
		var source_status: String = str(game.get("match_status"))
		_last_match_status = source_status
		# The mode name is not shown permanently (the player just picked
		# it); the counters line only gives way to real match events
		# (wave cleared, victory, defeat).
		if source_status in ["Classic battle", "Battle Royale", "Match starting"]:
			_set_text(match_zone_label, str(game.call("get_zone_text")))
		else:
			_set_text(match_zone_label, str(game.call("get_match_status_text")))
		match_zone_label.visible = not match_zone_label.text.is_empty()
		var tint := Color.WHITE
		if source_status.begins_with("DEFEAT — "):
			tint = Color(0.914, 0.608, 0.537)
		elif source_status.begins_with("VICTORY — "):
			tint = Color(0.71, 0.929, 0.62)
		elif source_status.begins_with("DRAW — "):
			tint = Color(0.914, 0.804, 0.537)
		if not _is_hud_animating(match_panel) \
				and match_panel.modulate != tint:
			match_panel.modulate = tint
	if not is_instance_valid(player):
		_apply_hud_gates()
		return
	_bind_player_if_needed()
	if is_instance_valid(player.health):
		update_low_hp(clampf(float(player.health.current_health) / maxf(float(player.health.max_health), 1.0), 0.0, 1.0))
	_set_text(coins_label, str(player.coins))
	_update_armor_panel()
	_check_tutorial_hud_triggers()
	if player.coins > _last_coins and _last_coins >= 0 \
			and not _is_hud_animating(coins_panel):
		# A coin landed: pulse the plate so the reward registers.
		coins_panel.pivot_offset = coins_panel.size * 0.5
		coins_panel.scale = Vector2(1.18, 1.18)
		coins_panel.modulate = Color(1.5, 1.25, 0.7)
		var coin_tween: Tween = create_tween()
		coin_tween.tween_property(coins_panel, "scale", Vector2.ONE, 0.25) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		coin_tween.parallel().tween_property(coins_panel, "modulate", Color.WHITE, 0.3)
	_last_coins = player.coins
	if player.is_airborne:
		selected_item_label.visible = false
	elif not selected_item_label.visible and not player.inventory.get_selected().is_empty():
		_update_selected_item_label()
	_update_dash_indicator()
	var weapon: Dictionary = player.current_weapon
	if weapon.is_empty() or player.is_airborne:
		# Also hidden during the plane drop: the JUMP button owns the
		# bottom of the screen until landing.
		weapon_label.visible = false
		reload_button.disabled = true
		_update_action_button()
		_apply_hud_gates()
		return
	var weapon_id: String = str(weapon.get("id", ""))
	var loaded: int = int(player.magazine.get(weapon_id, 0))
	var reserve: int = int(player.ammo_reserve.get(weapon_id, 0))
	weapon_label.visible = true
	_set_text(weapon_label, "%s   %d / %d" % [tr(str(weapon.get("name", weapon_id))), loaded, reserve])
	reload_button.disabled = loaded >= int(weapon.get("magazine_size", 0)) or reserve <= 0
	_update_action_button()
	_apply_hud_gates()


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
	var disabled: StyleBoxFlat = _make_panel_style(Color("25292d"), Color("3d4448"), 3)
	normal.corner_detail = 6
	hover.corner_detail = 6
	pressed.corner_detail = 6
	disabled.corner_detail = 6
	normal.set_corner_radius_all(radius)
	hover.set_corner_radius_all(radius)
	pressed.set_corner_radius_all(radius)
	disabled.set_corner_radius_all(radius)
	normal.shadow_color = Color(normal_color, 0.55)
	normal.shadow_size = 4
	hover.shadow_color = Color(hover_color, 0.65)
	hover.shadow_size = 5
	pressed.shadow_color = Color(normal_color, 0.4)
	pressed.shadow_size = 2
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("disabled", disabled)
	_add_gloss(button, float(radius))
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.add_theme_constant_override("h_separation", 0)


## Throttled entry point for the per-frame HUD tick; pass force=true
## from inventory/health change handlers for an immediate refresh.
func _update_action_button(force: bool = false) -> void:
	if not force and _action_button_timer > 0.0:
		return
	_action_button_timer = ACTION_BUTTON_INTERVAL
	if not is_instance_valid(player):
		return
	var info: Dictionary = player.get_selected_action_info()
	var icon_name: String = str(info.get("icon", "generic"))
	if icon_name != _last_action_icon:
		_last_action_icon = icon_name
		action_button.icon = _get_action_icon(icon_name)
	var enabled: bool = bool(info.get("enabled", false))
	if enabled != _last_action_enabled:
		_last_action_enabled = enabled
		action_button.disabled = not enabled
	var label: String = str(info.get("label", tr("USE")))
	if label != _last_action_label:
		_last_action_label = label
		action_button.tooltip_text = label


func _input(event: InputEvent) -> void:
	if _track_slot_drag(event):
		get_viewport().set_input_as_handled()
		return
	if _tutorial_step < 0:
		return
	# Safe-task aim is earned by shooting the enemy, not tapping it.
	if _tutorial_safe_tasks and TUTORIAL_STEPS[_tutorial_step] == "aim" \
			and (event is InputEventScreenTouch
					or event is InputEventMouseButton):
		return
	var step: String = TUTORIAL_STEPS[_tutorial_step]
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and step == "aim" and _tutorial_overlay != null \
				and (touch.position - _tutorial_overlay.global_position) \
						.distance_to(_tutorial_overlay.hole_center) <= 130.0:
			_tutorial_action_done("aim")
	elif event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT \
				and step == "aim" and _tutorial_overlay != null \
				and (mouse.position - _tutorial_overlay.global_position) \
						.distance_to(_tutorial_overlay.hole_center) <= 130.0:
			_tutorial_action_done("aim")
	elif event is InputEventKey:
		var key := event as InputEventKey
		if not key.pressed or key.echo:
			return
		if step == "move" and key.keycode in [KEY_W, KEY_A, KEY_S, KEY_D]:
			_tutorial_action_done("move")
		elif step == "dash" and (key.keycode in [KEY_SHIFT, KEY_SPACE]
				or key.physical_keycode in [KEY_SHIFT, KEY_SPACE]):
			_tutorial_action_done("dash")
		elif step == "reload" and key.keycode == KEY_R:
			_tutorial_action_done("reload")


func _unhandled_input(event: InputEvent) -> void:
	if _drop_mode or _tutorial_step >= 0:
		return
	if event is InputEventKey:
		var shop_key: InputEventKey = event as InputEventKey
		if shop_key.pressed and not shop_key.echo \
				and shop_key.keycode == KEY_B and not _pause_open:
			toggle_shop()
			get_viewport().set_input_as_handled()
			return
	if _shop_open and event.is_action_pressed("ui_cancel"):
		close_shop()
		get_viewport().set_input_as_handled()
		return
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
	debug_info.text = tr("FPS: %d  •  frame: %.1f ms\nCPU: %.1f ms  •  physics: %.1f ms\nNavigation: %.1f ms  •  agents: %d\nRendering: %d draw calls  •  nodes: %d\nRTT: %s  •  network: %s  •  peers: %d\nPlayers: %d  •  koryagi: %d  •  items: %d") % [
		Engine.get_frames_per_second(), 1000.0 / maxf(float(Engine.get_frames_per_second()), 1.0),
		process_ms, physics_ms, navigation_ms, navigation_agents, draw_calls, node_count,
		rtt_label, network_label, peer_count, player_count, enemy_count, pickup_count
	]


func _update_portal_hint(game: Node) -> void:
	if game == null or not game.has_method("get_portal_hud_state"):
		portal_toast.hide()
		return
	var state: Dictionary = game.call("get_portal_hud_state") as Dictionary
	if not bool(state.get("available", false)):
		portal_toast.hide()
		return
	var seconds: int = maxi(0, ceili(float(state.get("remaining", 0.0))))
	var is_open: bool = bool(state.get("open", false))
	# Event toast only: while the portals charge quietly nothing is
	# shown; the toast appears for the last seconds and while open.
	if not is_open and seconds > 5:
		portal_toast.hide()
		return
	portal_toast.show()
	if bool(state.get("unstable", false)):
		portal_label.text = tr("UNSTABLE PORTALS") + "  •  %d s" % seconds
		portal_label.add_theme_color_override("font_color", Color("ff9df5"))
	elif is_open:
		portal_label.text = tr("Spark Route: OPEN") + "  •  %d s" % seconds
		portal_label.add_theme_color_override("font_color", Color("ecd7a4"))
	else:
		portal_label.text = tr("Paired portals in %d s") % seconds
		portal_label.add_theme_color_override("font_color", Color("d3d7eb"))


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
		var is_selected: bool = i == player.inventory.selected_slot
		slot_panels[i].add_theme_stylebox_override("panel", _selected_style if is_selected else _normal_style)
		slot_panels[i].modulate = Color.WHITE if is_selected or not item.is_empty() else Color(1, 1, 1, 0.55)
		if i < slot_badges.size():
			slot_badges[i].visible = not item_id.is_empty() \
					and player.is_armor_equipped(item_id)
		slot_panels[i].pivot_offset = slot_panels[i].size * 0.5
		slot_panels[i].scale = Vector2.ONE * (1.08 if is_selected else 1.0)
		slot_panels[i].z_index = 2 if is_selected else 0
	_update_selected_item_label()
	_update_action_button(true)
	_last_armor_reduction = -1.0
	_update_armor_panel()
	if _hud_reveal_active and _tutorial_step >= 0:
		# Loot collected mid-lesson makes the item panel necessary
		# right then; armor worn makes its plate necessary.
		var counts: Dictionary = _inventory_item_counts()
		for item_id: String in counts:
			if int(counts[item_id]) \
					> int(_tutorial_item_counts.get(item_id, 0)):
				_reveal_hud_group("inventory")
				break
		_tutorial_item_counts = counts
		_check_tutorial_hud_triggers()
	if _shop_open:
		_refresh_shop()


func _on_slot_gui_input(event: InputEvent, index: int) -> void:
	var pressed: bool = false
	var press_position: Vector2 = Vector2.ZERO
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		pressed = mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed
		press_position = mouse_event.position
	elif event is InputEventScreenTouch:
		var touch_event := event as InputEventScreenTouch
		pressed = touch_event.pressed
		press_position = touch_event.position
	if pressed and is_instance_valid(player):
		player.select_inventory_slot(index)
		# Arm a possible drag-out; an empty slot has nothing to throw.
		if not player.inventory.get_slot(index).is_empty():
			_drag_slot = index
			_drag_start = press_position
			_drag_active = false
		get_viewport().set_input_as_handled()


## Track the armed slot drag globally: once the pointer leaves the
## slot bar with the item ghost, releasing throws the stack onto
## the ground; releasing back over the bar cancels (tap = select).
func _track_slot_drag(event: InputEvent) -> bool:
	if _drag_slot < 0:
		return false
	var pointer: Vector2 = Vector2.ZERO
	var moving: bool = false
	var released: bool = false
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		moving = (motion.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0
		pointer = motion.position
	elif event is InputEventScreenDrag:
		moving = true
		pointer = (event as InputEventScreenDrag).position
	elif event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		released = button.button_index == MOUSE_BUTTON_LEFT \
				and not button.pressed
		pointer = button.position
	elif event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		released = not touch.pressed
		pointer = touch.position
	if moving:
		if not _drag_active \
				and pointer.distance_to(_drag_start) >= SLOT_DRAG_THRESHOLD:
			_drag_active = true
			_show_drag_ghost(pointer)
		elif _drag_active:
			_move_drag_ghost(pointer)
		return _drag_active
	if released:
		var was_active: bool = _drag_active
		var slot_index: int = _drag_slot
		_cancel_slot_drag()
		if was_active and is_instance_valid(player) \
				and not slot_container.get_global_rect() \
						.grow(24.0).has_point(pointer):
			player.drop_inventory_slot(slot_index)
		return was_active
	return false


func _show_drag_ghost(pointer: Vector2) -> void:
	if _drag_ghost == null:
		_drag_ghost = TextureRect.new()
		_drag_ghost.name = "SlotDragGhost"
		_drag_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_drag_ghost.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_drag_ghost.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_drag_ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_drag_ghost.size = Vector2(96, 96)
		_drag_ghost.z_index = 50
		hud_root.add_child(_drag_ghost)
	if _drag_slot >= 0 and _drag_slot < slot_icons.size():
		_drag_ghost.texture = slot_icons[_drag_slot].texture
	_drag_ghost.modulate = Color(1, 1, 1, 0.9)
	_drag_ghost.visible = true
	_move_drag_ghost(pointer)


func _move_drag_ghost(pointer: Vector2) -> void:
	if _drag_ghost != null:
		# Ghost is a HUDRoot child; pointer is in viewport coords.
		_drag_ghost.position = pointer - hud_root.global_position \
				- _drag_ghost.size * 0.5


func _cancel_slot_drag() -> void:
	_drag_slot = -1
	_drag_active = false
	if _drag_ghost != null:
		_drag_ghost.visible = false


func _update_selected_item_label() -> void:
	if not is_instance_valid(player) or not is_instance_valid(selected_item_label):
		return
	var item: Dictionary = player.inventory.get_selected()
	if item.is_empty():
		selected_item_label.visible = false
		return
	selected_item_label.visible = not player.is_airborne
	var data: Dictionary = ItemDB.get_item(str(item.get("id", "")))
	var item_name: String = tr(str(data.get("name", item.get("id", ""))))
	var amount: int = int(item.get("amount", 1))
	if str(item.get("id", "")) == "tar_bomb":
		var seconds: int = roundi(float(data.get("puddle_duration", 6.0)))
		var blast_damage: int = roundi(float(data.get("blast_damage", 55.0)))
		selected_item_label.text = tr("%s ×%d • blast %d • %d s slow") % [item_name, amount, blast_damage, seconds]
	elif str(data.get("type", "")) == "armor":
		var defense_percent: int = roundi(
				float(data.get("defense", 0.0)) * 100.0)
		var worn_text: String = tr("Equipped") \
				if player.is_armor_equipped(str(item.get("id", ""))) \
				else tr("Not equipped")
		selected_item_label.text = tr("%s • -%d%% damage • %s") % [
				item_name, defense_percent, worn_text]
	elif str(item.get("id", "")) == "noise_lure":
		var lure_seconds: int = roundi(float(data.get("duration", 7.0)))
		var lure_radius: int = roundi(float(data.get("attraction_radius", 360.0)))
		selected_item_label.text = tr("%s ×%d • %d s of noise • attracts koryagi (%d)") % [item_name, amount, lure_seconds, lure_radius]
	else:
		selected_item_label.text = "%s  ×%d" % [item_name, amount] if amount > 1 else item_name


func _on_health_changed(value: float) -> void:
	if not is_instance_valid(player):
		return
	var maximum: float = maxf(float(player.health.max_health), 1.0)
	var ratio: float = clampf(value / maximum, 0.0, 1.0)
	if ratio < _prev_health_ratio - 0.001 and is_inside_tree() \
			and not _is_hud_animating(health_background):
		health_background.modulate = Color(1.6, 0.65, 0.6)
		create_tween().tween_property(health_background, "modulate", Color.WHITE, 0.32)
	_prev_health_ratio = ratio
	update_low_hp(ratio)
	# Medkit/death change what the action button offers.
	_update_action_button(true)
	health_fill.offset_right = 340.0 * ratio
	if is_instance_valid(health_label):
		health_label.text = str(maxi(0, int(ceil(value))))
	if _health_fill_style != null:
		var fill_color: Color = Color(0.455, 0.714, 0.396)
		if ratio <= 0.25:
			fill_color = Color(0.847, 0.341, 0.275)
		elif ratio <= 0.5:
			fill_color = Color(0.867, 0.655, 0.282)
		_health_fill_style.bg_color = fill_color
		_health_fill_style.border_color = fill_color


func _style_hud_labels() -> void:
	# White text with a navy outline stays readable over grass, city and
	# explosions alike; coins get the amber accent used across the menus.
	# Font sizes are set in HUD.tscn (all >= 26, see ui_readability_test).
	var ink := Color(0.02, 0.055, 0.094)
	for label: Label in [weapon_label, selected_item_label]:
		label.add_theme_color_override("font_color", Color.WHITE)
		label.add_theme_color_override("font_outline_color", ink)
		label.add_theme_constant_override("outline_size", 7)
	coins_label.add_theme_color_override("font_color", Color(0.875, 0.745, 0.325))
	coins_label.add_theme_color_override("font_outline_color", ink)
	coins_label.add_theme_constant_override("outline_size", 7)


func _make_panel_style(background: Color, border: Color, border_width: int) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(border_width)
	if border_width > 0:
		style.border_width_bottom = border_width + 3
	style.set_corner_radius_all(16)
	style.shadow_color = Color(0, 0, 0, 0.5)
	style.shadow_size = 3
	style.corner_detail = 4
	style.anti_aliasing = false
	style.shadow_offset = Vector2(0, 5)
	return style


## Shine overlay for a plate/button; never blocks input.
func _add_gloss(control: Control, radius: float) -> void:
	if control.has_node("CandyGloss"):
		return
	var gloss: Control = CandyFace.new()
	gloss.name = "CandyGloss"
	gloss.set("gloss_only", true)
	gloss.set("corner_radius", radius)
	control.add_child(gloss)
	gloss.set_anchors_preset(Control.PRESET_FULL_RECT)
	gloss.offset_left = 0.0
	gloss.offset_top = 0.0
	gloss.offset_right = 0.0
	gloss.offset_bottom = 0.0


func toggle_pause() -> void:
	if _pause_open:
		resume_game()
	else:
		open_pause(false)


## Opens the pause overlay. With confirm_exit the overlay asks
## "Leave the match?" first, so a stray tap on Exit never throws the
## player out of the match (the old Exit button quit instantly).
func open_pause(confirm_exit: bool) -> void:
	if _drop_mode or _tutorial_step >= 0:
		return
	if _shop_open:
		close_shop()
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


## Opening action scene (owner request 2026-12-23): the game opens
## mid-fight, so the first seconds teach the controls inside the
## fight instead of in a menu. The banner never blocks tap-to-fire
## (mouse filter IGNORE); the MENU button is the returning player's
## one-tap way to modes/shop/online, and both vanish after the
## opening seconds (pause -> exit stays available after that).
func _build_opening_action() -> void:
	_opening_panel = Panel.new()
	_opening_panel.name = "OpeningActionPanel"
	_opening_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_opening_panel.add_theme_stylebox_override("panel",
			_make_panel_style(Color(0.20, 0.14, 0.09, 0.92),
					Color(1.0, 0.72, 0.15, 1.0), 3))
	_opening_panel.visible = false
	hud_root.add_child(_opening_panel)
	_opening_objective_label = Label.new()
	_opening_objective_label.name = "OpeningObjectiveLabel"
	_opening_objective_label.position = Vector2(16, 6)
	_opening_objective_label.size = Vector2(868, 38)
	_opening_objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_opening_objective_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_opening_objective_label.add_theme_font_size_override("font_size", 32)
	_opening_objective_label.add_theme_color_override("font_color",
			Color(1.0, 0.85, 0.35))
	_opening_objective_label.add_theme_color_override("font_outline_color",
			Color(0.016, 0.043, 0.098))
	_opening_objective_label.add_theme_constant_override("outline_size", 7)
	_opening_panel.add_child(_opening_objective_label)
	_opening_controls_label = Label.new()
	_opening_controls_label.name = "OpeningControlsLabel"
	_opening_controls_label.position = Vector2(16, 44)
	_opening_controls_label.size = Vector2(868, 36)
	_opening_controls_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_opening_controls_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_opening_controls_label.add_theme_font_size_override("font_size", 28)
	_opening_controls_label.add_theme_color_override("font_color", Color.WHITE)
	_opening_controls_label.add_theme_color_override("font_outline_color",
			Color(0.016, 0.043, 0.098))
	_opening_controls_label.add_theme_constant_override("outline_size", 7)
	_opening_panel.add_child(_opening_controls_label)
	_opening_menu_button = Button.new()
	_opening_menu_button.name = "OpeningMenuButton"
	_opening_menu_button.text = tr("MENU")
	_opening_menu_button.tooltip_text = tr("Exit to menu")
	_opening_menu_button.focus_mode = Control.FOCUS_NONE
	_opening_menu_button.anchor_left = 1.0
	_opening_menu_button.anchor_right = 1.0
	_opening_menu_button.offset_left = -274.0
	_opening_menu_button.offset_top = 16.0
	_opening_menu_button.offset_right = -124.0
	_opening_menu_button.offset_bottom = 104.0
	_opening_menu_button.add_theme_font_size_override("font_size", 30)
	_style_round_button(_opening_menu_button, Color("3a2a1c"),
			Color("2e2118"), Color("6b4a2c"), Color("e0aa54"), 22)
	_opening_menu_button.visible = false
	_opening_menu_button.pressed.connect(_on_opening_menu_pressed)
	hud_root.add_child(_opening_menu_button)
	# The one loud thing in the ring (owner request 2026-12-23):
	# huge bold FIGHT across the screen, then it fades and only the
	# timer and the controls remain.
	# Two lines sized so both span the same width: one straight
	# block, not a ragged staircase (owner: "криво").
	_fight_label = VBoxContainer.new()
	_fight_label.name = "FightLabel"
	_fight_label.alignment = BoxContainer.ALIGNMENT_CENTER
	_fight_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fight_label.set_anchors_preset(Control.PRESET_FULL_RECT, false)
	# Inset vertically: the slam pop overshoots past scale 1, and a
	# full-height container scaled about its centre poked ~10 px
	# above the viewport (QA bot ring:hud_bounds). The glyphs sit
	# mid-screen either way; the inset keeps the rect on screen.
	_fight_label.offset_top = 32.0
	_fight_label.offset_bottom = -32.0
	_fight_label.add_theme_constant_override("separation", -36)
	for line: Array in [["COME ON!", 255], ["FIGHT!", 170]]:
		var font_size: int = int(line[1])
		var holder := Control.new()
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.custom_minimum_size = Vector2(0, font_size * 1.08)
		# Juicy black-and-white text in the game's own style (owner
		# 2026-12-23): stacked monochrome layers give it depth --
		# black base, graphite body, white top, gloss shifted up.
		var layers: Array = [
			[18.0, Color(0.02, 0.02, 0.03), Color(0.02, 0.02, 0.03), 30],
			[10.0, Color(0.23, 0.24, 0.27), Color(0.23, 0.24, 0.27), 30],
			[0.0, Color(0.97, 0.98, 1.0), Color(0.05, 0.05, 0.07), 24],
			[-5.0, Color(1.0, 1.0, 1.0, 0.9), Color(0, 0, 0, 0), 0],
		]
		for layer: Array in layers:
			var label := Label.new()
			label.text = tr(str(line[0]))
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			label.set_anchors_preset(Control.PRESET_FULL_RECT, false)
			label.offset_top = float(layer[0])
			label.offset_bottom = float(layer[0])
			label.add_theme_font_size_override("font_size", font_size)
			label.add_theme_color_override("font_color", layer[1])
			label.add_theme_color_override("font_outline_color", layer[2])
			label.add_theme_constant_override("outline_size", int(layer[3]))
			holder.add_child(label)
		_fight_label.add_child(holder)
	_fight_label.visible = false
	hud_root.add_child(_fight_label)


func _update_opening_action(game: Node) -> void:
	if _opening_panel == null:
		return
	# Veteran test: the ring fight gives NO help and almost no
	# interface (owner request 2026-12-23) -- only the time at the
	# top, the controls, and one huge FIGHT across the screen at
	# the start. No health/coins/shop/slots/ammo/pause plates.
	_opening_panel.visible = false
	_opening_menu_button.visible = false
	_ring_minimal = game != null \
			and game.get("opening_action_active") == true \
			and game.get("match_finished") != true \
			and _tutorial_step < 0
	_ring_elapsed = float(game.get("match_elapsed")) \
			if game != null and game.get("match_elapsed") != null else 0.0


## Re-applied at the end of _process: the regular HUD updaters keep
## re-showing their plates, and in the ring they must stay gone.
func _apply_ring_minimal() -> void:
	if not _ring_minimal:
		if _fight_label != null:
			_fight_label.visible = false
		return
	for node: CanvasItem in [health_background, coins_panel,
			slot_container, selected_item_label, weapon_label,
			match_panel, _pause_button, _shop_button,
			armor_panel, boss_panel, portal_toast, _low_hp_label]:
		if node != null:
			node.visible = false
	# No interface at all (owner: timer too). Controls fade in only
	# as the FIGHT text leaves, when the fight itself starts.
	var controls_alpha: float = clampf(
			(_ring_elapsed - 2.7) / 0.5, 0.0, 1.0)
	for node: CanvasItem in [virtual_joystick, dash_button,
			reload_button, action_button]:
		if node != null:
			node.visible = controls_alpha > 0.0
			node.modulate = Color(1, 1, 1, controls_alpha)
	if _fight_label != null:
		# Sequence (owner 2026-12-23): first the player just SEES the
		# ring, no text; then FIGHT slams in with a pop animation;
		# then it fades and the fight is clean.
		var t: float = _ring_elapsed
		# Centre on the visible viewport: wide screens expand past
		# the HUD's logical width, which pushed the block left.
		# Minus the safe-area inset: on notch phones HUDRoot itself
		# starts right of the screen edge, which pushed the block
		# off-centre (owner playtest).
		var shift: float = (get_viewport().get_visible_rect().size.x
				- hud_root.size.x) * 0.5 - hud_root.global_position.x
		_fight_label.offset_left = shift
		_fight_label.offset_right = shift
		_fight_label.visible = t >= 0.8 and t < 3.2
		if _fight_label.visible:
			var alpha: float = 1.0
			var pop: float = 1.0
			if t < 1.15:
				var k: float = (t - 0.8) / 0.35
				alpha = k
				# Ease-out back: overshoot, then settle.
				var c1: float = 1.70158
				var eased: float = 1.0 + (c1 + 1.0) \
						* pow(k - 1.0, 3.0) + c1 * pow(k - 1.0, 2.0)
				pop = lerpf(0.55, 1.0, eased)
			elif t > 2.7:
				alpha = clampf((3.2 - t) / 0.5, 0.0, 1.0)
			_fight_label.modulate = Color(1, 1, 1, alpha)
			_fight_label.pivot_offset = _fight_label.size * 0.5
			_fight_label.scale = Vector2(pop, pop)


func is_ring_minimal() -> bool:
	return _ring_minimal


## --- Gradual tutorial HUD reveal (owner 2026-12-24) ----------------
## One gate for both staged interfaces: the ring (no interface at
## all) and the tutorial (interface arrives piece by piece).
func _apply_hud_gates() -> void:
	_apply_ring_minimal()
	_apply_tutorial_hud_visibility()


func _hud_group_controls(group: String) -> Array[Control]:
	match group:
		"health":
			return [health_background]
		"inventory":
			return [slot_container, selected_item_label]
		"weapon":
			return [weapon_label, action_button, reload_button]
		"armor":
			return [armor_panel] if armor_panel != null else []
		"time":
			return [match_panel]
		"coins":
			return [coins_panel]
		"shop":
			return [_shop_button] if _shop_button != null else []
		"dash":
			return [dash_button]
		"pause":
			return [_pause_button] if _pause_button != null else []
	return []


## A revealed group still obeys its own rule: the armor plate only
## while a piece is worn, the weapon label only with a gun in hand,
## touch buttons only in mobile control mode, and so on.
func _hud_control_should_show(control: Control) -> bool:
	if control == null:
		return false
	if control == armor_panel:
		return is_instance_valid(player) \
				and player.get_armor_reduction() > 0.001
	if control == weapon_label:
		return is_instance_valid(player) \
				and not player.current_weapon.is_empty() \
				and not player.is_airborne
	if control == selected_item_label:
		return is_instance_valid(player) \
				and not player.inventory.get_selected().is_empty() \
				and not player.is_airborne
	if control == action_button or control == reload_button:
		return SettingsManager.mobile_controls_enabled()
	if control == _shop_button:
		return not _drop_mode
	return true


func _is_hud_animating(control: Control) -> bool:
	return control != null \
			and _hud_animating.has(control.get_instance_id())


func is_hud_group_revealed(group: String) -> bool:
	return not _hud_reveal_active \
			or bool(_hud_revealed.get(group, false))


func is_hud_group_animating(group: String) -> bool:
	for control: Control in _hud_group_controls(group):
		if _is_hud_animating(control):
			return true
	return false


func _inventory_item_counts() -> Dictionary:
	var counts: Dictionary = {}
	if is_instance_valid(player):
		for i: int in range(player.inventory.max_slots):
			var item: Dictionary = player.inventory.get_slot(i)
			var item_id: String = str(item.get("id", ""))
			if not item_id.is_empty():
				counts[item_id] = int(counts.get(item_id, 0)) \
						+ maxi(1, int(item.get("amount", 1)))
	return counts


## Tutorial starts clean: joystick (and the task words / Skip) only.
## Baselines remember what the hero already had from the ring, so
## only NEW necessity during the tutorial reveals a plate early.
func _begin_tutorial_hud_reveal() -> void:
	_hud_reveal_active = true
	_hud_revealed.clear()
	_hud_animating.clear()
	_tutorial_coins_at_start = player.coins \
			if is_instance_valid(player) else -1
	_tutorial_armor_at_start = player.get_armor_reduction() \
			if is_instance_valid(player) else 0.0
	_tutorial_health_at_start = _health_ratio
	_tutorial_item_counts = _inventory_item_counts()
	_apply_tutorial_hud_visibility()


## Smooth juicy arrival: fade in while popping from 72% with a
## back-ease overshoot, controls of one group staggered a beat
## apart. Scale/fade only -- layout positions never fight the tween.
func _reveal_hud_group(group: String, delay: float = 0.0) -> void:
	if not _hud_reveal_active or bool(_hud_revealed.get(group, false)):
		return
	_hud_revealed[group] = true
	var stagger: int = 0
	for control: Control in _hud_group_controls(group):
		if not _hud_control_should_show(control):
			continue
		_animate_hud_reveal(control, delay + float(stagger) * 0.07)
		stagger += 1


func _animate_hud_reveal(control: Control, delay: float) -> void:
	_hud_animating[control.get_instance_id()] = true
	control.visible = false
	# Bound to the control itself: freeing the scene mid-cascade
	# kills the tween instead of leaving callbacks on freed nodes.
	var tween: Tween = create_tween().bind_node(control)
	_hud_tweens.append(tween)
	if delay > 0.0:
		tween.tween_interval(delay)
	# WeakRef: a scene freed mid-cascade (tests, scene change) must
	# not leave tween callbacks holding freed controls.
	tween.tween_callback(Callable(self, "_hud_reveal_show")
			.bind(weakref(control)))
	tween.tween_property(control, "modulate:a", 1.0, 0.42) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(control, "scale", Vector2.ONE, 0.48) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_callback(Callable(self, "_hud_reveal_finish")
			.bind(weakref(control), control.get_instance_id()))


func _hud_reveal_show(control_ref: WeakRef) -> void:
	var control: Control = control_ref.get_ref() as Control
	if control == null:
		return
	control.pivot_offset = control.size * 0.5
	control.scale = Vector2.ONE * 0.72
	control.modulate = Color(1, 1, 1, 0)
	control.visible = _hud_control_should_show(control)


func _hud_reveal_finish(control_ref: WeakRef, control_id: int) -> void:
	_hud_animating.erase(control_id)
	var control: Control = control_ref.get_ref() as Control
	if control != null:
		control.scale = Vector2.ONE
		control.modulate = Color.WHITE


## Re-applied at the end of _process: the regular HUD updaters keep
## re-showing their plates, and unrevealed groups must stay gone.
func _apply_tutorial_hud_visibility() -> void:
	if not _hud_reveal_active:
		return
	for group: String in HUD_REVEAL_GROUPS:
		var revealed: bool = bool(_hud_revealed.get(group, false))
		for control: Control in _hud_group_controls(group):
			if control == null:
				continue
			if not revealed:
				control.visible = false
			elif not _is_hud_animating(control):
				control.visible = _hud_control_should_show(control)
	# Nothing else staged leaks into the lesson either.
	for node: CanvasItem in [boss_panel, portal_toast,
			_zone_warning_label]:
		if node != null and _tutorial_step >= 0:
			node.visible = false


## Necessity that arrives by gameplay, not by the script: first
## coins earned, armor picked up, damage taken, loot collected.
func _check_tutorial_hud_triggers() -> void:
	if not _hud_reveal_active or _tutorial_step < 0 \
			or not is_instance_valid(player):
		return
	if _tutorial_coins_at_start >= 0 \
			and player.coins > _tutorial_coins_at_start:
		_reveal_hud_group("coins")
	if player.get_armor_reduction() \
			> _tutorial_armor_at_start + 0.001:
		_reveal_hud_group("inventory")
		_reveal_hud_group("armor", 0.10)
	if _health_ratio < _tutorial_health_at_start - 0.001:
		_reveal_hud_group("health")
		if _medkit_slot_index() >= 0:
			_reveal_hud_group("inventory", 0.10)


## Aim step: the enemy makes health, the item panel and the
## weapon/ammo interface (plus its buttons) necessary -- they pop
## in one after another instead of having sat there all along.
func _reveal_aim_hud() -> void:
	_reveal_hud_group("health", 0.0)
	_reveal_hud_group("inventory", 0.10)
	_reveal_hud_group("weapon", 0.20)
	if is_instance_valid(player) \
			and player.get_armor_reduction() > 0.001:
		_reveal_hud_group("armor", 0.30)


## Graduation (or Skip): Classic begins in this same scene, so the
## rest of the interface cascades in -- time panel, coins, shop,
## dash and pause, plus anything the player skipped past. The gate
## then switches off and the full HUD behaves exactly as before.
func _reveal_all_hud() -> void:
	if not _hud_reveal_active:
		return
	_reveal_hud_group("health", 0.0)
	_reveal_hud_group("inventory", 0.08)
	_reveal_hud_group("weapon", 0.16)
	if is_instance_valid(player) \
			and player.get_armor_reduction() > 0.001:
		_reveal_hud_group("armor", 0.24)
	_reveal_hud_group("time", 0.32)
	_reveal_hud_group("coins", 0.40)
	_reveal_hud_group("shop", 0.48)
	_reveal_hud_group("dash", 0.56)
	_reveal_hud_group("pause", 0.64)
	var done: Tween = create_tween()
	_hud_tweens.append(done)
	done.tween_interval(1.35)
	done.tween_callback(_end_tutorial_hud_reveal)


func _end_tutorial_hud_reveal() -> void:
	_hud_reveal_active = false
	_hud_revealed.clear()
	_hud_animating.clear()
	for group: String in HUD_REVEAL_GROUPS:
		for control: Control in _hud_group_controls(group):
			if control != null:
				control.scale = Vector2.ONE
				control.modulate = Color.WHITE
	_apply_control_mode()
	_update_shop_button()
	_last_armor_reduction = -1.0
	_update_armor_panel()


func is_fight_label_visible() -> bool:
	return _fight_label != null and _fight_label.visible


func is_opening_action_visible() -> bool:
	return _opening_panel != null and _opening_panel.visible


func _on_opening_menu_pressed() -> void:
	get_node("/root/NetworkManager").leave_game()
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")


## Spotlight tutorial (owner request 2026-12-23): inside the opening
## action scene the game pauses, the screen darkens except the one
## control to learn, an arrow points at it and a big title says what
## to do -- joystick, then aim at the crosshair and tap to shoot,
## then dash, then reload. Each step advances only when the player
## really does the action. Shown once (GameState.tutorial_done),
## skippable, then the ring fight resumes.
func _build_tutorial() -> void:
	_tutorial_overlay = TutorialOverlay.new()
	_tutorial_overlay.name = "TutorialOverlay"
	_tutorial_overlay.visible = false
	hud_root.add_child(_tutorial_overlay)
	_tutorial_title = Label.new()
	_tutorial_title.name = "TutorialTitle"
	_tutorial_title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_tutorial_title.offset_left = -560.0
	_tutorial_title.offset_right = 560.0
	_tutorial_title.offset_top = 150.0
	_tutorial_title.offset_bottom = 300.0
	_tutorial_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tutorial_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_tutorial_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tutorial_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tutorial_title.add_theme_font_size_override("font_size", 46)
	_tutorial_title.add_theme_color_override("font_color", Color.WHITE)
	_tutorial_title.add_theme_color_override("font_outline_color",
			Color(0.016, 0.043, 0.098))
	_tutorial_title.add_theme_constant_override("outline_size", 10)
	_tutorial_overlay.add_child(_tutorial_title)
	_tutorial_skip_button = Button.new()
	_tutorial_skip_button.name = "TutorialSkipButton"
	_tutorial_skip_button.text = tr("Skip")
	_tutorial_skip_button.focus_mode = Control.FOCUS_NONE
	_tutorial_skip_button.anchor_left = 1.0
	_tutorial_skip_button.anchor_right = 1.0
	_tutorial_skip_button.offset_left = -224.0
	_tutorial_skip_button.offset_right = -24.0
	_tutorial_skip_button.offset_top = 16.0
	_tutorial_skip_button.offset_bottom = 96.0
	_tutorial_skip_button.add_theme_font_size_override("font_size", 30)
	_style_round_button(_tutorial_skip_button, Color("3a2a1c"),
			Color("2e2118"), Color("6b4a2c"), Color("e0aa54"), 22)
	_tutorial_skip_button.pressed.connect(finish_tutorial.bind(true))
	_tutorial_overlay.add_child(_tutorial_skip_button)
	# "The game reloads for you" feedback (owner 2026-12-24): big
	# gold RELOAD... over the weapon plate while the auto-reload
	# happens, so the empty magazine never reads as a broken gun.
	_tutorial_auto_reload_label = Label.new()
	_tutorial_auto_reload_label.name = "TutorialAutoReloadLabel"
	_tutorial_auto_reload_label.text = tr("RELOAD") + "…"
	_tutorial_auto_reload_label.anchor_left = 1.0
	_tutorial_auto_reload_label.anchor_top = 1.0
	_tutorial_auto_reload_label.anchor_right = 1.0
	_tutorial_auto_reload_label.anchor_bottom = 1.0
	_tutorial_auto_reload_label.offset_left = -456.0
	_tutorial_auto_reload_label.offset_top = -276.0
	_tutorial_auto_reload_label.offset_right = -24.0
	_tutorial_auto_reload_label.offset_bottom = -216.0
	_tutorial_auto_reload_label.horizontal_alignment = \
			HORIZONTAL_ALIGNMENT_CENTER
	_tutorial_auto_reload_label.mouse_filter = \
			Control.MOUSE_FILTER_IGNORE
	_tutorial_auto_reload_label.add_theme_font_size_override(
			"font_size", 38)
	_tutorial_auto_reload_label.add_theme_color_override(
			"font_color", Color(1.0, 0.85, 0.35))
	_tutorial_auto_reload_label.add_theme_color_override(
			"font_outline_color", Color(0.016, 0.043, 0.098))
	_tutorial_auto_reload_label.add_theme_constant_override(
			"outline_size", 9)
	_tutorial_auto_reload_label.visible = false
	_tutorial_overlay.add_child(_tutorial_auto_reload_label)


## safe_tasks: the live task tutorial in the safe place (no pause,
## enemy to shoot, bullet to dash from). Without it, the paused
## spotlight form (unit tests / harness).
func start_tutorial(_after_death: bool = false,
		safe_tasks: bool = false) -> void:
	# Learned once, never taught again on later launches.
	if _tutorial_step >= 0 or GameState.tutorial_done:
		return
	_tutorial_started = true
	_tutorial_safe_tasks = safe_tasks
	_tutorial_step = 0
	_tutorial_started_msec = Time.get_ticks_msec()
	_tutorial_step_started_msec = _tutorial_started_msec
	_tutorial_overlay.visible = true
	_tutorial_overlay.dim_alpha = 0.74
	_tutorial_overlay.move_guide_active = false
	_tutorial_overlay.target_marker_active = false
	_tutorial_overlay.hole2_rect = Rect2()
	_tutorial_overlay.arrow_from = Vector2.ZERO
	_tutorial_skip_button.visible = true
	# Above every other HUD plate/button: the dim must cover them all
	# except the spotlight hole.
	hud_root.move_child(_tutorial_overlay, -1)
	# The interface itself is taught gradually too (owner
	# 2026-12-24): start from the joystick alone, plates and
	# buttons pop in as they become necessary.
	_apply_control_mode()
	_begin_tutorial_hud_reveal()
	if NetworkManager.is_single and not _tutorial_safe_tasks:
		get_tree().paused = true
	_begin_tutorial_task()
	_refresh_tutorial_step()


func finish_tutorial(skipped: bool = false) -> void:
	if _tutorial_step < 0:
		return
	# FTUE funnel: "done" vs "skipped" is where teaching quality shows.
	Analytics.track("ftue_step", {
		"step": "skipped" if skipped else "done",
		"duration_s": int((Time.get_ticks_msec()
			- _tutorial_started_msec) / 1000),
	})
	_tutorial_step = -1
	_tutorial_overlay.visible = false
	_tutorial_overlay.move_guide_active = false
	_tutorial_overlay.target_marker_active = false
	_tutorial_overlay.path_active = false
	_tutorial_overlay.hole2_rect = Rect2()
	if not _is_hud_animating(dash_button):
		dash_button.modulate = Color.WHITE
	if not _is_hud_animating(reload_button):
		reload_button.modulate = Color.WHITE
	GameState.mark_tutorial_done()
	# Classic begins here: the remaining interface cascades in
	# smoothly instead of snapping on all at once.
	_reveal_all_hud()
	_apply_tutorial_hud_visibility()
	get_tree().paused = false
	if _tutorial_safe_tasks:
		_tutorial_safe_tasks = false
		var game: Node = _game_node()
		if game != null and game.has_method("complete_tutorial"):
			game.call("complete_tutorial")


func is_tutorial_active() -> bool:
	return _tutorial_step >= 0


## Contextual lesson (owner design 2026-12-23): one situation, one
## tip, never a dump. No pause -- it must work online too -- lighter
## dim, spotlight on the control (or the thing itself), gone on the
## real action or after a few seconds. Once ever per tip id.
func show_context_tip(tip_id: String, text: String,
		hole_global: Rect2, action: String) -> bool:
	if not _begin_context_tip(tip_id, action, 7000):
		return false
	_set_text(_tutorial_title, text)
	var hole: Rect2 = hole_global
	if hole.size == Vector2.ZERO:
		hole = _tutorial_hole(action)
	hole.position -= _tutorial_overlay.global_position
	_tutorial_overlay.set_hole(hole, false)
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	_tutorial_overlay.arrow_from = Vector2(viewport_size.x * 0.5, 300.0) \
			- _tutorial_overlay.global_position
	return true


## Movement lesson (owner spec 2026-12-23): "walk to the chest" is
## not enough -- the player must see HOW. The joystick is lit, a
## ghost knob slides in the real hero->target direction and an
## arrow points that way, with text saying to push the joystick
## toward the target. Once the player actually starts moving, the
## joystick guide disappears but a marker stays on the target. The
## lesson completes only when the hero really arrives (or the chest
## opens); if the player ignores it for 30 s it fades WITHOUT being
## marked learned, so it can teach again at the next chest.
func show_move_tip(tip_id: String, text: String, moving_text: String,
		target_node: Node2D, target_world: Vector2,
		reach_radius: float) -> bool:
	if not _begin_context_tip(tip_id, "move_to_target", 30000):
		return false
	_tip_target_node = target_node
	_tip_target_world = target_world
	_tip_reach_radius = reach_radius
	_tip_moving = false
	_tip_move_text = moving_text
	_set_text(_tutorial_title, text)
	_tutorial_overlay.arrow_from = Vector2.ZERO
	_tutorial_overlay.target_marker_active = true
	_update_move_tip()
	return true


## --- Guided medkit lesson + caravan guide (owner 2026-12-24) ---

func _medkit_slot_index() -> int:
	if not is_instance_valid(player):
		return -1
	for i: int in range(player.inventory.max_slots):
		if str(player.inventory.get_slot(i).get("id", "")) == "medkit":
			return i
	return -1


## True only while the lesson is explicitly sending the hero for a
## medkit (to the chest, or "Take the medkit!"). This is the ONLY
## state where the game may throw an item out of a full inventory
## to make room for the medkit (owner correction 2026-12-24: in
## every other case the player's inventory is never touched).
func medkit_pickup_lesson_active() -> bool:
	return _medkit_lesson_active \
			and _medkit_phase in ["chest", "pickup"]


func show_medkit_lesson() -> bool:
	if _medkit_lesson_active or _tutorial_step >= 0 or _tip_id != "" \
			or GameState.context_tip_done("medkit_lesson") \
			or not is_instance_valid(player):
		return false
	_medkit_lesson_active = true
	_medkit_start_hp = player.hp
	_medkit_target = null
	if _medkit_slot_index() >= 0:
		_medkit_phase = "use"
	else:
		_medkit_phase = "chest"
		var game: Node = _game_node()
		var best: GameChest = null
		var best_dist: float = INF
		if game != null:
			for node: Node in game.get_node("MapContainer/Entities").get_children():
				if node is GameChest and not (node as GameChest).opened:
					var dist: float = player.global_position.distance_to(
							(node as GameChest).global_position)
					if dist < best_dist:
						best_dist = dist
						best = node as GameChest
		if best != null:
			best.forced_loot_id = "medkit"
			_medkit_target = best
		elif game != null and game.has_method("spawn_medkit_lesson_chest"):
			_medkit_target = game.call("spawn_medkit_lesson_chest", player)
		if _medkit_target == null:
			_medkit_lesson_active = false
			return false
	_tutorial_overlay.visible = true
	_tutorial_overlay.dim_alpha = 0.55
	_tutorial_skip_button.visible = false
	_tutorial_title.visible = true
	hud_root.move_child(_tutorial_overlay, -1)
	_update_medkit_lesson()
	return true


func _finish_medkit_lesson() -> void:
	_medkit_lesson_active = false
	_medkit_phase = ""
	_medkit_target = null
	GameState.mark_context_tip_done("medkit_lesson")
	GameState.mark_context_tip_done("low_hp")
	Analytics.track("ftue_step", {"step": "medkit"})
	_tutorial_overlay.visible = false
	_tutorial_overlay.path_active = false
	_tutorial_overlay.target_marker_active = false
	_tutorial_overlay.hole2_rect = Rect2()
	_on_inventory_changed()


func _update_medkit_lesson() -> void:
	if not _medkit_lesson_active or not is_instance_valid(player):
		return
	if player.hp > _medkit_start_hp + 1.0:
		_finish_medkit_lesson()
		return
	var canvas := get_viewport().get_canvas_transform()
	var hero_screen: Vector2 = canvas * player.global_position
	var origin: Vector2 = _tutorial_overlay.global_position
	if _medkit_phase in ["chest", "pickup"]:
		# Hero stays lit under the dim while running for the
		# medkit (round soft spotlight; it used to be a sharp
		# bright square -- owner 2026-12-24). The dashed path is
		# the guide here, no arrow.
		var hero_hole := Rect2(hero_screen - Vector2(120, 120),
				Vector2(240, 240))
		hero_hole.position -= origin
		_tutorial_overlay.hole2_rect = hero_hole
		_tutorial_overlay.arrow_from = Vector2.ZERO
	if _medkit_phase == "chest":
		_set_text(_tutorial_title,
				tr("Low health! Follow the path — a medkit is in that chest!"))
		if not is_instance_valid(_medkit_target) \
				or (_medkit_target is GameChest \
				and (_medkit_target as GameChest).opened):
			_medkit_phase = "pickup"
			_medkit_target = null
			return
		var target_screen: Vector2 = canvas * _medkit_target.global_position
		var hole := Rect2(target_screen - Vector2(110, 110),
				Vector2(220, 220))
		hole.position -= origin
		_tutorial_overlay.set_hole(hole, false)
		_tutorial_overlay.target_marker_active = true
		_tutorial_overlay.target_center = target_screen - origin
		_tutorial_overlay.path_active = true
		_tutorial_overlay.path_from = hero_screen - origin
		_tutorial_overlay.path_to = target_screen - origin
		_tutorial_overlay.path_color = Color(0.45, 0.95, 0.45)
		_tutorial_overlay.path_badge = "✚"
		return
	if _medkit_phase == "pickup":
		if _medkit_slot_index() >= 0:
			_medkit_phase = "use"
			return
		_set_text(_tutorial_title, tr("Take the medkit!"))
		if not is_instance_valid(_medkit_target):
			var game: Node = _game_node()
			if game != null:
				for node: Node in game.get_node("MapContainer/Entities").get_children():
					if node is GamePickup \
							and (node as GamePickup).item_id == "medkit":
						_medkit_target = node as GamePickup
						break
		if is_instance_valid(_medkit_target):
			var pickup_screen: Vector2 = canvas * _medkit_target.global_position
			var pickup_hole := Rect2(pickup_screen - Vector2(100, 100),
					Vector2(200, 200))
			pickup_hole.position -= origin
			_tutorial_overlay.set_hole(pickup_hole, false)
			_tutorial_overlay.target_marker_active = true
			_tutorial_overlay.target_center = pickup_screen - origin
			_tutorial_overlay.path_active = true
			_tutorial_overlay.path_from = hero_screen - origin
			_tutorial_overlay.path_to = pickup_screen - origin
			_tutorial_overlay.path_color = Color(0.45, 0.95, 0.45)
			_tutorial_overlay.path_badge = "✚"
		return
	# Use phase: the medkit slot itself lights up and pulses.
	var slot: int = _medkit_slot_index()
	if slot < 0:
		# Dropped it / lost it: back to finding one.
		_medkit_phase = "pickup"
		_medkit_target = null
		return
	_set_text(_tutorial_title,
			tr("Tap the medkit, then the heal button!"))
	_tutorial_overlay.path_active = false
	_tutorial_overlay.target_marker_active = false
	# The targets now are the medkit slot and the heal button, not
	# the hero: both stay lit, an arrow shows the order (slot ->
	# heal). No bright window around the hero on this phase.
	if slot < slot_panels.size():
		var panel: Panel = slot_panels[slot]
		var pulse: float = 0.5 + 0.5 * sin(
				float(Time.get_ticks_msec()) / 1000.0 * 6.0)
		panel.modulate = Color(1.0 + pulse * 0.7, 1.0 + pulse * 0.7,
				1.0)
		panel.scale = Vector2.ONE * (1.12 + pulse * 0.10)
		var slot_hole: Rect2 = panel.get_global_rect().grow(18.0)
		slot_hole.position -= origin
		if action_button.visible:
			var heal_hole: Rect2 = \
					action_button.get_global_rect().grow(18.0)
			heal_hole.position -= origin
			_tutorial_overlay.hole2_rect = slot_hole
			_tutorial_overlay.arrow_from = slot_hole.get_center()
			_tutorial_overlay.set_hole(heal_hole, false)
		else:
			# Desktop: no heal button, the slot alone is the target.
			_tutorial_overlay.hole2_rect = Rect2()
			_tutorial_overlay.arrow_from = Vector2.ZERO
			_tutorial_overlay.set_hole(slot_hole, false)
	action_button.modulate = Color(1.35, 1.35, 1.35)


## Golden caravan guide: dashed gold path + edge arrow with a coin
## badge, no dim -- the player always knows where it runs.
func _update_caravan_guide(game: Node) -> void:
	var caravan: Node2D = null
	if game != null and game.has_method("caravan_node") \
			and _tutorial_step < 0 and _tip_id == "" \
			and not _medkit_lesson_active \
			and is_instance_valid(player) and not player.is_airborne:
		caravan = game.call("caravan_node")
	if caravan == null:
		if _caravan_guide_active:
			_caravan_guide_active = false
			_tutorial_overlay.path_active = false
			_tutorial_overlay.visible = false
			_tutorial_title.visible = true
		return
	_caravan_guide_active = true
	_tutorial_overlay.visible = true
	_tutorial_overlay.dim_alpha = 0.0
	_tutorial_overlay.hole_rect = Rect2()
	_tutorial_overlay.hole2_rect = Rect2()
	_tutorial_overlay.target_marker_active = false
	_tutorial_title.visible = false
	_tutorial_skip_button.visible = false
	hud_root.move_child(_tutorial_overlay, -1)
	var canvas := get_viewport().get_canvas_transform()
	var origin: Vector2 = _tutorial_overlay.global_position
	_tutorial_overlay.path_active = true
	_tutorial_overlay.path_from = canvas * player.global_position - origin
	_tutorial_overlay.path_to = canvas * caravan.global_position - origin
	_tutorial_overlay.path_color = Color(1.0, 0.82, 0.25)
	_tutorial_overlay.path_badge = "●"


func _begin_context_tip(tip_id: String, action: String,
		lifetime_msec: int) -> bool:
	if _tutorial_step >= 0 or _tip_id != "" \
			or Time.get_ticks_msec() < _tip_cooldown_until_msec \
			or GameState.context_tip_done(tip_id):
		return false
	_tip_id = tip_id
	_tip_action = action
	_tip_started_msec = Time.get_ticks_msec()
	_tip_deadline_msec = _tip_started_msec + lifetime_msec
	_tip_target_node = null
	_tip_reach_radius = 0.0
	_tip_moving = false
	_tutorial_overlay.visible = true
	_tutorial_overlay.dim_alpha = 0.45
	_tutorial_overlay.move_guide_active = false
	_tutorial_overlay.target_marker_active = false
	_tutorial_overlay.hole2_rect = Rect2()
	_tutorial_skip_button.visible = false
	hud_root.move_child(_tutorial_overlay, -1)
	if action == "reload":
		reload_button.visible = true
	dash_button.modulate = Color(1.35, 1.35, 1.35) if action == "dash" \
			else Color.WHITE
	reload_button.modulate = Color(1.45, 1.45, 1.45) \
			if action == "reload" else Color.WHITE
	return true


func context_tip_active() -> bool:
	return _tip_id != ""


## Per-frame movement-lesson tracking: direction from the hero's
## real position to the target's real position (camera-relative on
## screen), arrival detection, and the guide -> marker handover.
func _update_move_tip() -> void:
	if _tip_action != "move_to_target" or not is_instance_valid(player):
		return
	if player.hp <= 0.0:
		_finish_context_tip(false)
		return
	var target_world: Vector2 = _tip_target_world
	if _tip_target_node != null:
		if not is_instance_valid(_tip_target_node):
			_finish_context_tip(true)
			return
		if _tip_target_node.get("opened") == true:
			_finish_context_tip(true)
			return
		target_world = _tip_target_node.global_position
	var to_target: Vector2 = target_world - player.global_position
	if to_target.length() <= _tip_reach_radius:
		_finish_context_tip(true)
		return
	var canvas := get_viewport().get_canvas_transform()
	var target_screen: Vector2 = canvas * target_world
	var player_screen: Vector2 = canvas * player.global_position
	var overlay_origin: Vector2 = _tutorial_overlay.global_position
	# Spotlight hole follows the target; the marker sits on it too.
	var hole := Rect2(target_screen - Vector2(110, 110),
			Vector2(220, 220))
	hole.position -= overlay_origin
	_tutorial_overlay.set_hole(hole, false)
	_tutorial_overlay.target_center = target_screen - overlay_origin
	# Started moving? Real joystick drag (or WASD) roughly toward
	# the target. Then the how-to guide goes away, marker stays.
	if not _tip_moving:
		var input_dir: Vector2 = Vector2.ZERO
		if SettingsManager.mobile_controls_enabled() \
				and virtual_joystick.get("value") is Vector2:
			input_dir = virtual_joystick.get("value")
		else:
			input_dir = Input.get_vector("ui_left", "ui_right",
					"ui_up", "ui_down")
		if input_dir.length() > 0.35 and input_dir.normalized().dot(
				to_target.normalized()) > 0.35:
			_tip_moving = true
			_tutorial_overlay.move_guide_active = false
			_tutorial_overlay.dim_alpha = 0.0
			_set_text(_tutorial_title, _tip_move_text)
	if _tip_moving:
		return
	# Guide origin: the joystick ghost on mobile, the hero on desktop.
	var guide_screen: Vector2 = player_screen
	var guide_radius: float = 70.0
	if SettingsManager.mobile_controls_enabled():
		guide_screen = virtual_joystick.call("ghost_center_global")
		guide_radius = float(virtual_joystick.get("radius"))
	_tutorial_overlay.guide_center = guide_screen - overlay_origin
	_tutorial_overlay.guide_radius = guide_radius
	_tutorial_overlay.guide_direction = \
			(target_screen - player_screen).normalized()
	_tutorial_overlay.move_guide_active = true


func _finish_context_tip(mark_done: bool = true) -> void:
	if _tip_id == "":
		return
	if mark_done:
		GameState.mark_context_tip_done(_tip_id)
		if _tip_id in DASH_LESSON_TIPS:
			# Dash learned once, in whichever situation taught
			# it: the other dash lessons never repeat.
			for lesson_id: String in DASH_LESSON_TIPS:
				GameState.mark_context_tip_done(lesson_id)
			Analytics.track("ftue_step", {"step": "dash",
					"duration_s": int((Time.get_ticks_msec()
							- _tip_started_msec) / 1000)})
		elif _tip_id == "reload_empty":
			Analytics.track("ftue_step", {"step": "reload",
					"duration_s": int((Time.get_ticks_msec()
							- _tip_started_msec) / 1000)})
	_tip_id = ""
	_tip_action = ""
	_tip_target_node = null
	_tip_reach_radius = 0.0
	_tip_moving = false
	_tip_cooldown_until_msec = Time.get_ticks_msec() + 20000
	_tutorial_overlay.visible = false
	_tutorial_overlay.move_guide_active = false
	_tutorial_overlay.target_marker_active = false
	_tutorial_overlay.path_active = false
	_tutorial_overlay.hole2_rect = Rect2()
	dash_button.modulate = Color.WHITE
	reload_button.modulate = Color.WHITE
	_apply_control_mode()


func tutorial_step_name() -> String:
	return TUTORIAL_STEPS[_tutorial_step] if _tutorial_step >= 0 else ""


func _tutorial_action_done(action: String) -> void:
	if _tip_id != "" and _tip_action == action:
		_finish_context_tip()
	if _tutorial_step < 0 or TUTORIAL_STEPS[_tutorial_step] != action:
		return
	Analytics.track("ftue_step", {
		"step": action,
		"duration_s": int((Time.get_ticks_msec()
			- _tutorial_step_started_msec) / 1000),
	})
	_tutorial_step_started_msec = Time.get_ticks_msec()
	_tutorial_explore_armed = false
	_tutorial_step += 1
	if _tutorial_step >= TUTORIAL_STEPS.size():
		finish_tutorial()
	else:
		_begin_tutorial_task()
		_refresh_tutorial_step()


func _begin_tutorial_task() -> void:
	if _tutorial_step >= 0 \
			and TUTORIAL_STEPS[_tutorial_step] == "aim":
		_reveal_aim_hud()
	if not _tutorial_safe_tasks or _tutorial_step < 0:
		return
	var game: Node = _game_node()
	if game != null and game.has_method("begin_tutorial_task"):
		game.call("begin_tutorial_task", TUTORIAL_STEPS[_tutorial_step])


func _update_tutorial() -> void:
	if _tip_id != "":
		_update_move_tip()
	if _tip_id != "" and Time.get_ticks_msec() >= _tip_deadline_msec:
		# A lesson that timed out was not learned: movement, dash
		# and reload teach again at the next real situation
		# instead of being marked done. Informational tips end.
		_finish_context_tip(_tip_action not in [
				"move_to_target", "dash", "reload"])
	if _tutorial_step < 0:
		return
	# Joystick step completes on a real drag, not a bare touch.
	if TUTORIAL_STEPS[_tutorial_step] == "move" \
			and SettingsManager.mobile_controls_enabled() \
			and virtual_joystick.get("value") is Vector2 \
			and (virtual_joystick.get("value") as Vector2).length() > 0.35:
		_tutorial_action_done("move")
		return
	# Explore step: free play, no enemies, no dim. It completes
	# after the hero has really walked around the map (or a gentle
	# timeout so nobody is stuck), only then shooting is taught.
	if TUTORIAL_STEPS[_tutorial_step] == "explore":
		if is_instance_valid(player):
			if not _tutorial_explore_armed:
				_tutorial_explore_armed = true
				_tutorial_explore_from = player.global_position
			elif player.global_position.distance_to(
					_tutorial_explore_from) >= TUTORIAL_EXPLORE_DISTANCE:
				_tutorial_action_done("explore")
				return
		if Time.get_ticks_msec() - _tutorial_step_started_msec \
				>= TUTORIAL_EXPLORE_TIMEOUT_MSEC:
			_tutorial_action_done("explore")
			return
		_refresh_tutorial_step()
		return
	# Aim task completes when the spawned enemy is really shot dead.
	if _tutorial_safe_tasks and TUTORIAL_STEPS[_tutorial_step] == "aim":
		_tutorial_auto_reload_if_needed()
		var game: Node = _game_node()
		if game != null and game.has_method("tutorial_enemy_alive") \
				and not bool(game.call("tutorial_enemy_alive")):
			_tutorial_action_done("aim")
			return
	_refresh_tutorial_step()


## Firearm slot for the aim lesson: if the hero selected a medkit
## or bomb instead of a gun, the gun slot lights up (owner spec,
## same treatment as the medkit) so he sees what to tap.
func _firearm_slot_index() -> int:
	if not is_instance_valid(player):
		return -1
	for wanted: String in ["rifle", "smg", "shotgun", "pistol"]:
		for i: int in range(player.inventory.max_slots):
			if str(player.inventory.get_slot(i).get("id", "")) == wanted:
				return i
	return -1


func _selected_is_firearm() -> bool:
	if not is_instance_valid(player):
		return false
	var selected: Dictionary = player.inventory.get_selected()
	return str(selected.get("id", "")) \
			in ["pistol", "smg", "shotgun", "rifle"]


## Empty magazine on the shooting step: reload automatically FOR
## the player (owner correction 2026-12-24 -- not merely in
## advance). Runs every frame of the aim step, so emptying the
## magazine mid-lesson also reloads itself; the player just keeps
## shooting. Only while a firearm is in hand -- a selected medkit
## still gets the lit gun slot instead.
func _tutorial_auto_reload_if_needed() -> void:
	if not is_instance_valid(player) or not _selected_is_firearm():
		return
	if player._current_loaded_ammo() > 0:
		return
	if player.tutorial_auto_reload():
		_tutorial_auto_reloads += 1
		_show_tutorial_auto_reload_feedback()


func _show_tutorial_auto_reload_feedback() -> void:
	UISoundManager.play_ui_sound("click.wav")
	if _tutorial_auto_reload_label != null:
		_tutorial_auto_reload_label.text = tr("RELOAD") + "…"
		_tutorial_auto_reload_label.visible = true
		_tutorial_auto_reload_label.pivot_offset = \
				_tutorial_auto_reload_label.size * 0.5
		_tutorial_auto_reload_label.scale = Vector2.ONE * 0.8
		_tutorial_auto_reload_label.modulate = Color.WHITE
		var label_tween: Tween = create_tween() \
				.bind_node(_tutorial_auto_reload_label)
		_hud_tweens.append(label_tween)
		label_tween.tween_property(_tutorial_auto_reload_label,
				"scale", Vector2.ONE, 0.28) \
				.set_trans(Tween.TRANS_BACK) \
				.set_ease(Tween.EASE_OUT)
		label_tween.tween_interval(0.75)
		label_tween.tween_property(_tutorial_auto_reload_label,
				"modulate:a", 0.0, 0.35)
		label_tween.tween_callback(
				Callable(self, "_hide_tutorial_auto_reload_label"))
	# The reload button itself pulses: this is the button the game
	# just pressed for the player.
	if reload_button.visible and not _is_hud_animating(reload_button):
		_hud_animating[reload_button.get_instance_id()] = true
		reload_button.pivot_offset = reload_button.size * 0.5
		reload_button.scale = Vector2.ONE * 1.28
		reload_button.modulate = Color(1.5, 1.4, 0.9)
		var button_tween: Tween = create_tween().bind_node(reload_button)
		_hud_tweens.append(button_tween)
		button_tween.set_parallel(true)
		button_tween.tween_property(reload_button, "scale",
				Vector2.ONE, 0.45) \
				.set_trans(Tween.TRANS_BACK) \
				.set_ease(Tween.EASE_OUT)
		button_tween.tween_property(reload_button, "modulate",
				Color.WHITE, 0.45)
		button_tween.chain().tween_callback(
				Callable(self, "_finish_auto_reload_button_pulse"))


func _hide_tutorial_auto_reload_label() -> void:
	if _tutorial_auto_reload_label != null:
		_tutorial_auto_reload_label.visible = false
		_tutorial_auto_reload_label.modulate = Color.WHITE


func _finish_auto_reload_button_pulse() -> void:
	_hud_animating.erase(reload_button.get_instance_id())
	reload_button.scale = Vector2.ONE
	reload_button.modulate = Color.WHITE


func tutorial_auto_reload_count() -> int:
	return _tutorial_auto_reloads


func _tutorial_step_text(step: String) -> String:
	var mobile: bool = SettingsManager.mobile_controls_enabled()
	match step:
		"move":
			return tr("This is the joystick — drag to move!") if mobile \
					else tr("Move with WASD!")
		"explore":
			return tr("Walk around and explore the map!")
		"aim":
			if _tutorial_safe_tasks and not _selected_is_firearm() \
					and _firearm_slot_index() >= 0:
				return tr("Tap the gun in your panel!")
			return tr("An enemy! Aim and shoot it!") if _tutorial_safe_tasks \
					else tr("Aim! Tap the target to shoot!")
		"dash":
			if _tutorial_safe_tasks:
				return tr("A bullet is coming! Dodge with DASH!")
			return tr("This is DASH — tap it to dodge!") if mobile \
					else tr("Dash with Shift / Space — or tap this button!")
		"reload":
			return tr("This is RELOAD — tap it when ammo runs low!") \
					if mobile else tr("Reload with R — or tap this button!")
	return ""


func _tutorial_hole(step: String) -> Rect2:
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	var mobile: bool = SettingsManager.mobile_controls_enabled()
	match step:
		"move":
			if mobile:
				# Exactly over the joystick ghost base, wherever the
				# safe-area inset put it (owner playtest: the hole
				# landed beside the joystick).
				var center: Vector2 = virtual_joystick.call(
						"ghost_center_global")
				var hole_radius: float = float(
						virtual_joystick.get("radius")) + 34.0
				return Rect2(center - Vector2(hole_radius, hole_radius),
						Vector2(hole_radius, hole_radius) * 2.0)
			var hero := Vector2(viewport_size.x * 0.5,
					viewport_size.y * 0.55)
			return Rect2(hero - Vector2(115, 115), Vector2(230, 230))
		"aim":
			if _tutorial_safe_tasks and not _selected_is_firearm():
				var gun_slot: int = _firearm_slot_index()
				if gun_slot >= 0 and gun_slot < slot_panels.size():
					return slot_panels[gun_slot].get_global_rect().grow(18.0)
			var target := Vector2(viewport_size.x * 0.70,
					viewport_size.y * 0.42)
			if _tutorial_safe_tasks:
				var game: Node = _game_node()
				if game != null and game.has_method(
						"tutorial_enemy_screen_position"):
					var enemy_at: Vector2 = game.call(
							"tutorial_enemy_screen_position")
					if enemy_at != Vector2.ZERO:
						target = enemy_at
			return Rect2(target - Vector2(115, 115), Vector2(230, 230))
		"dash":
			return dash_button.get_global_rect().grow(16.0)
		"reload":
			return reload_button.get_global_rect().grow(16.0)
	return Rect2()


func _refresh_tutorial_step() -> void:
	if _tutorial_step < 0 or _tutorial_overlay == null:
		return
	var step: String = TUTORIAL_STEPS[_tutorial_step]
	# Exploring is free play: no dim, no spotlight, just the words.
	_tutorial_overlay.dim_alpha = 0.0 if step == "explore" else 0.74
	# Brighten the spotlighted button itself (reload's icon is dark).
	if not _is_hud_animating(dash_button):
		dash_button.modulate = Color(1.35, 1.35, 1.35) \
				if step == "dash" else Color.WHITE
	if not _is_hud_animating(reload_button):
		reload_button.modulate = Color(1.45, 1.45, 1.45) \
				if step == "reload" else Color.WHITE
	if step == "aim" and _tutorial_safe_tasks \
			and not _selected_is_firearm():
		var gun_slot: int = _firearm_slot_index()
		if gun_slot >= 0 and gun_slot < slot_panels.size():
			var pulse: float = 0.5 + 0.5 * sin(
					float(Time.get_ticks_msec()) / 1000.0 * 6.0)
			slot_panels[gun_slot].modulate = Color(
					1.0 + pulse * 0.7, 1.0 + pulse * 0.7, 1.0)
			slot_panels[gun_slot].pivot_offset = \
					slot_panels[gun_slot].size * 0.5
			slot_panels[gun_slot].scale = Vector2.ONE \
					* (1.08 + pulse * 0.06)
	_set_text(_tutorial_title, "%d/%d  %s" % [_tutorial_step + 1,
			TUTORIAL_STEPS.size(), _tutorial_step_text(step)])
	# Hole/arrow are computed in viewport coords; the overlay lives
	# inside the safe-area-inset HUDRoot, so convert to its local space.
	var hole: Rect2 = _tutorial_hole(step)
	hole.position -= _tutorial_overlay.global_position
	_tutorial_overlay.set_hole(hole, step == "aim")
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	_tutorial_overlay.arrow_from = Vector2(viewport_size.x * 0.5, 300.0) \
			- _tutorial_overlay.global_position


## On-screen pause button (top-right, 88x88 thumb target): pause used
## to be keyboard-only (ui_cancel), so on Android there was no way to
## pause at all. There is no separate Exit button in the HUD anymore —
## leaving the match lives in the pause overlay, behind confirmation.
func _build_pause_button() -> void:
	_pause_button = Button.new()
	_pause_button.name = "PauseButton"
	_pause_button.text = "II"
	_pause_button.tooltip_text = tr("Pause")
	_pause_button.focus_mode = Control.FOCUS_NONE
	_pause_button.anchor_left = 1.0
	_pause_button.anchor_right = 1.0
	_pause_button.offset_left = -112.0
	_pause_button.offset_top = 16.0
	_pause_button.offset_right = -24.0
	_pause_button.offset_bottom = 104.0
	_pause_button.add_theme_font_size_override("font_size", 34)
	_style_round_button(_pause_button, Color("5f3f22"), Color("3a2a1c"), Color("8a5f36"), Color("e8c98a"), 22)
	_pause_button.pressed.connect(func() -> void: open_pause(false))
	hud_root.add_child(_pause_button)


## Red edge vignette + flashing label at low HP: the health bar alone is
## easy to miss mid-fight on a phone. Mouse filter stays IGNORE (and it is
## not a Label) so tap-to-fire over the playfield is never blocked.
func _build_low_hp_warning() -> void:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.55, 0.82, 1.0])
	gradient.colors = PackedColorArray([
		Color(0.749, 0.208, 0.153, 0.0),
		Color(0.749, 0.208, 0.153, 0.0),
		Color(0.749, 0.208, 0.153, 0.35),
		Color(0.698, 0.184, 0.141, 0.9),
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
	_low_hp_label.position = Vector2(24, 232)
	_low_hp_label.add_theme_font_size_override("font_size", 28)
	_low_hp_label.add_theme_color_override("font_color", Color(0.89, 0.467, 0.408))
	_low_hp_label.add_theme_color_override("font_outline_color", Color(0.02, 0.055, 0.094))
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
		if active:
			# Owner rule (2026-12-23): the once-per-match Last Stand
			# mercy stays, but the game must never say so -- no "last
			# chance ready" hint. If we announce it, players feel the
			# game saved them instead of feeling clutch themselves.
			_low_hp_label.text = tr("Low health!")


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
	_zone_warning_label.position = Vector2(-260, 188)
	_zone_warning_label.size = Vector2(520, 44)
	_zone_warning_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_zone_warning_label.add_theme_font_size_override("font_size", 32)
	_zone_warning_label.add_theme_color_override("font_color", Color(0.788, 0.961, 0.953))
	_zone_warning_label.add_theme_color_override("font_outline_color", Color(0.02, 0.055, 0.094))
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
	dim.color = Color(0.016, 0.039, 0.067, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 20)
	center.add_child(box)
	_pause_title = Label.new()
	_pause_title.name = "PauseTitle"
	_pause_title.text = tr("Paused")
	_pause_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_title.add_theme_font_size_override("font_size", 52)
	_pause_title.add_theme_color_override("font_color", Color.WHITE)
	_pause_title.add_theme_color_override("font_outline_color", Color(0.098, 0.165, 0.235))
	_pause_title.add_theme_constant_override("outline_size", 8)
	box.add_child(_pause_title)
	_pause_resume_button = Button.new()
	_pause_resume_button.name = "PauseResumeButton"
	_pause_resume_button.text = tr("Resume")
	_pause_resume_button.custom_minimum_size = Vector2(400, 88)
	_pause_resume_button.add_theme_font_size_override("font_size", 34)
	_pause_resume_button.focus_mode = Control.FOCUS_NONE
	_pause_resume_button.pressed.connect(resume_game)
	box.add_child(_pause_resume_button)
	GlowButton.decorate(_pause_resume_button, Color("80bf69"), Color("5ea450"),
		Color("427738"), Color(0.561, 0.886, 0.463), "play", true, 0.0)
	_pause_exit_button = Button.new()
	_pause_exit_button.name = "PauseExitButton"
	_pause_exit_button.text = tr("Exit to menu")
	_pause_exit_button.custom_minimum_size = Vector2(400, 88)
	_pause_exit_button.add_theme_font_size_override("font_size", 34)
	_pause_exit_button.focus_mode = Control.FOCUS_NONE
	_pause_exit_button.pressed.connect(_on_pause_exit_pressed)
	box.add_child(_pause_exit_button)
	GlowButton.decorate(_pause_exit_button, Color("a08a6d"), Color("7d6750"),
		Color("574636"), Color(0.518, 0.706, 0.886), "", false, 0.05)
	add_child(_pause_overlay)


func _on_pause_exit_pressed() -> void:
	if not _exit_confirm_armed:
		# First tap inside plain pause only arms the confirmation.
		open_pause(true)
		return
	resume_game()
	get_node("/root/NetworkManager").leave_game()
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")


## Dash cooldown lives on the dash button itself (no separate panel):
## "DASH" bright when ready, counting seconds dimmed while recharging.
func _update_dash_indicator() -> void:
	if not is_instance_valid(player):
		return
	var ready: bool = player.dash_ready()
	dash_button.disabled = not ready
	if ready:
		dash_button.text = tr("DASH")
		if not _is_hud_animating(dash_button):
			dash_button.modulate = Color.WHITE
	else:
		dash_button.text = "%.1f" % player.dash_cooldown_remaining()
		if not _is_hud_animating(dash_button):
			dash_button.modulate = Color(1, 1, 1,
					0.55 + 0.45 * player.dash_cooldown_ratio())


## --- Field shop -----------------------------------------------------
## Match coins buy ammo/medkit/bomb/beacon mid-run (owner playtest:
## ammo ended by wave 9 and coins could not be spent in the match).
## Big candy cards, big text, thumb-sized buy buttons. Single player
## pauses while shopping; online the match goes on and the host
## validates the purchase (game.buy_supply_authoritative).

const SHOP_OFFER_ORDER: Array[String] = [
	"ammo", "medkit", "tar_bomb", "echo_beacon"]
const SHOP_ACCENTS: Dictionary = {
	"ammo": Color(0.867, 0.584, 0.282),
	"medkit": Color(0.439, 0.827, 0.322),
	"tar_bomb": Color(0.541, 0.537, 0.914),
	"echo_beacon": Color(0.282, 0.788, 0.867),
}


func _shop_label(text: String, font_size: int,
		color: Color = Color.WHITE, wrap: bool = true) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# Header/owned/feedback labels must not wrap: an autowrap label in
	# an HBox reports a tiny minimum width and stacks letter by letter.
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap \
			else TextServer.AUTOWRAP_OFF
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color",
			Color(0.02, 0.055, 0.094))
	label.add_theme_constant_override("outline_size", 7)
	return label


## Big SHOP button under the coin plate; pulses with a "!" when the
## gun in hand is nearly empty and the hero can afford ammo.
func _build_shop_button() -> void:
	_shop_button = Button.new()
	_shop_button.name = "ShopButton"
	_shop_button.text = tr("Shop").to_upper()
	_shop_button.tooltip_text = tr("Field Shop")
	_shop_button.focus_mode = Control.FOCUS_NONE
	_shop_button.position = Vector2(24, 136)
	_shop_button.size = Vector2(340, 88)
	_shop_button.custom_minimum_size = Vector2(340, 88)
	_shop_button.add_theme_font_size_override("font_size", 30)
	_shop_button.pressed.connect(toggle_shop)
	hud_root.add_child(_shop_button)
	GlowButton.decorate(_shop_button, Color("e59e87"), Color("d47057"),
			Color("9f4e3c"), Color(0.922, 0.58, 0.69), "chest", false, 0.0)
	_shop_button.pivot_offset = _shop_button.size * 0.5


func _update_shop_button() -> void:
	if _shop_button == null:
		return
	_shop_button.visible = not _drop_mode and (not _hud_reveal_active \
			or bool(_hud_revealed.get("shop", false)))
	if GameState.is_daily_mutator("no_shop"):
		# No Shop daily mutator: the button stays as the explanation,
		# disabled, instead of leaving a hole in the left column.
		_shop_button.disabled = true
		_shop_button.scale = Vector2.ONE
		_shop_button.modulate = Color.WHITE
		var closed_text: String = tr("Shop closed").to_upper()
		if _shop_button.text != closed_text:
			_shop_button.text = closed_text
		return
	_shop_button.disabled = false
	if _drop_mode or not is_instance_valid(player):
		return
	var weapon_id: String = player.equipped_weapon_id()
	var low_ammo: bool = not weapon_id.is_empty() \
			and player.total_ammo_for(weapon_id) \
					<= GamePlayer.field_ammo_pack(weapon_id)
	var urgent: bool = low_ammo and player.coins >= 45
	var shop_text: String = tr("Shop").to_upper() + (" !" if urgent else "")
	if _shop_button.text != shop_text:
		_shop_button.text = shop_text
	if _is_hud_animating(_shop_button):
		pass
	elif urgent:
		var pulse: float = 1.0 + 0.045 * sin(
				float(Time.get_ticks_msec()) / 1000.0 * 7.0)
		_shop_button.scale = Vector2.ONE * pulse
		_shop_button.modulate = Color(1.25, 1.1, 0.75)
	elif _shop_button.scale != Vector2.ONE:
		_shop_button.scale = Vector2.ONE
		_shop_button.modulate = Color.WHITE


func _build_shop_overlay() -> void:
	_shop_overlay = Control.new()
	_shop_overlay.name = "ShopOverlay"
	_shop_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shop_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	# Above the selected inventory slot (z_index 2), like a real modal.
	_shop_overlay.z_index = 20
	_shop_overlay.visible = false
	var dim := ColorRect.new()
	dim.color = Color(0.016, 0.039, 0.067, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shop_overlay.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shop_overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.name = "ShopPanel"
	_shop_panel = panel
	# Width/height are fitted to the viewport in _fit_shop_panel():
	# a fixed 1060x620 panel overflowed wide phones (logical height
	# stays 768 while width expands), clipping the close button.
	panel.custom_minimum_size = Vector2(1060, 620)
	panel.add_theme_stylebox_override("panel",
			_make_panel_style(Color(0.23, 0.15, 0.09, 0.98),
					Color(0.867, 0.655, 0.282), 5))
	center.add_child(panel)
	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	margin.add_child(box)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 16)
	box.add_child(header)
	_shop_title_label = _shop_label(tr("Field Shop").to_upper(), 42,
			Color(0.875, 0.745, 0.325), false)
	_shop_title_label.custom_minimum_size.y = 48
	_shop_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_shop_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_shop_title_label)
	_shop_coins_label = _shop_label("", 36, Color(0.875, 0.745, 0.325), false)
	_shop_coins_label.custom_minimum_size = Vector2(300, 48)
	_shop_coins_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	header.add_child(_shop_coins_label)
	_shop_subtitle_label = _shop_label(
			tr("Spend match coins now — or save them for permanent upgrades"),
			26, Color(0.875, 0.941, 0.976))
	box.add_child(_shop_subtitle_label)
	var cards := HBoxContainer.new()
	cards.name = "ShopCards"
	cards.add_theme_constant_override("separation", 14)
	cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(cards)
	for offer_id: String in SHOP_OFFER_ORDER:
		cards.add_child(_build_shop_card(offer_id))
	_shop_feedback_label = _shop_label("", 26, Color(0.71, 0.929, 0.62), false)
	_shop_feedback_label.custom_minimum_size.y = 32
	box.add_child(_shop_feedback_label)
	var close_center := CenterContainer.new()
	box.add_child(close_center)
	_shop_close_button = Button.new()
	_shop_close_button.name = "ShopCloseButton"
	_shop_close_button.text = tr("Back to battle!")
	_shop_close_button.custom_minimum_size = Vector2(460, 88)
	_shop_close_button.add_theme_font_size_override("font_size", 32)
	_shop_close_button.focus_mode = Control.FOCUS_NONE
	_shop_close_button.pressed.connect(close_shop)
	close_center.add_child(_shop_close_button)
	GlowButton.decorate(_shop_close_button, Color("80bf69"),
			Color("5ea450"), Color("427738"), Color(0.561, 0.886, 0.463),
			"play", false, 0.0)
	add_child(_shop_overlay)
	_fit_shop_panel()
	if not get_viewport().size_changed.is_connected(_fit_shop_panel):
		get_viewport().size_changed.connect(_fit_shop_panel)


## Size the field-shop panel to the actual viewport: use the wide
## phone's extra width (cards wrap into fewer lines, so the panel
## gets shorter) and never ask for more height than the screen has,
## keeping a visible margin above and below.
func _fit_shop_panel() -> void:
	if _shop_panel == null:
		return
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	var available_width: float = viewport_size.x \
			- _safe_insets.x - _safe_insets.z - 40.0
	var available_height: float = viewport_size.y \
			- _safe_insets.y - _safe_insets.w - 32.0
	_shop_panel.custom_minimum_size = Vector2(
			clampf(available_width, 320.0, 1480.0),
			minf(620.0, available_height))


func _build_shop_card(offer_id: String) -> PanelContainer:
	var accent: Color = SHOP_ACCENTS.get(offer_id, Color.WHITE)
	var panel := PanelContainer.new()
	panel.name = "ShopCard_" + offer_id
	panel.custom_minimum_size = Vector2(232, 300)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel",
			_make_panel_style(accent.darkened(0.58), accent, 4))
	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	panel.add_child(margin)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 6)
	margin.add_child(content)
	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.custom_minimum_size = Vector2(0, 48)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(icon)
	var name_label := _shop_label("", 28)
	name_label.custom_minimum_size.y = 60
	content.add_child(name_label)
	var detail_label := _shop_label("", 26, Color(0.898, 0.957, 0.98))
	detail_label.custom_minimum_size.y = 58
	detail_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(detail_label)
	var owned_label := _shop_label("", 26, Color(0.875, 0.745, 0.325), false)
	content.add_child(owned_label)
	var buy := Button.new()
	buy.name = "BuyButton"
	buy.custom_minimum_size.y = 88
	buy.add_theme_font_size_override("font_size", 28)
	buy.focus_mode = Control.FOCUS_NONE
	buy.pressed.connect(_on_shop_buy_pressed.bind(offer_id))
	content.add_child(buy)
	GlowButton.decorate(buy, accent.lightened(0.18), accent.darkened(0.08),
			accent.darkened(0.45), Color(accent, 0.8), "", false, 0.0)
	_shop_cards[offer_id] = {
		"panel": panel, "icon": icon, "name": name_label,
		"detail": detail_label, "owned": owned_label, "buy": buy,
	}
	return panel


func _game_node() -> Node:
	var game: Node = get_tree().current_scene
	if game != null and game.has_method("get_supply_shop_state"):
		return game
	var parent: Node = get_parent()
	if parent != null and parent.has_method("get_supply_shop_state"):
		return parent
	return null


func toggle_shop() -> void:
	if _shop_open:
		close_shop()
	else:
		open_shop()


func open_shop() -> void:
	if GameState.is_daily_mutator("no_shop"):
		return
	if _drop_mode or _pause_open or _perk_open or _tutorial_step >= 0 \
			or not is_instance_valid(player) \
			or player._dead or player.hp <= 0.0 or player.is_airborne:
		return
	var game: Node = _game_node()
	if game != null and bool(game.get("match_finished")):
		return
	_shop_open = true
	_fit_shop_panel()
	_shop_overlay.visible = true
	_shop_refresh_timer = 0.25
	_connect_shop_signal()
	_refresh_shop()
	if _shop_feedback_label.text.is_empty():
		_shop_feedback_label.text = tr(
				"Koryagi drop ammo and coins — the boss drops a whole supply!")
	UISoundManager.play_ui_sound("menu_open.wav")
	# Only freeze the world offline; in multiplayer the match goes on.
	if NetworkManager.is_single:
		get_tree().paused = true


func close_shop() -> void:
	_shop_open = false
	_shop_pending_offer = ""
	if _shop_overlay != null:
		_shop_overlay.visible = false
	if NetworkManager.is_single and not _pause_open:
		get_tree().paused = false


func is_shop_open() -> bool:
	return _shop_open


func _connect_shop_signal() -> void:
	var game: Node = _game_node()
	if game == null or game == _shop_signal_game:
		return
	if game.has_signal("supply_purchase_confirmed") \
			and not game.supply_purchase_confirmed.is_connected(
					_on_supply_purchase_confirmed):
		game.supply_purchase_confirmed.connect(
				_on_supply_purchase_confirmed)
	_shop_signal_game = game


func _refresh_shop() -> void:
	if not _shop_open or not is_instance_valid(player):
		return
	_connect_shop_signal()
	_shop_title_label.text = tr("Field Shop").to_upper()
	_shop_subtitle_label.text = tr(
			"Spend match coins now — or save them for permanent upgrades")
	_shop_close_button.text = tr("Back to battle!")
	_shop_coins_label.text = tr("COINS: %d") % player.coins
	var game: Node = _game_node()
	if game == null:
		return
	var offers: Array = game.call("get_supply_shop_state", player)
	for offer_value: Variant in offers:
		var offer: Dictionary = offer_value
		var offer_id: String = str(offer.get("id", ""))
		if not _shop_cards.has(offer_id):
			continue
		var card: Dictionary = _shop_cards[offer_id]
		var item_id: String = str(offer.get("item_id", ""))
		var amount: int = int(offer.get("amount", 1))
		var price: int = int(offer.get("price", 0))
		var owned: int = int(offer.get("owned", 0))
		var reason: String = str(offer.get("reason", ""))
		_shop_offer_weapons[offer_id] = str(offer.get("weapon_id", ""))
		var item_data: Dictionary = ItemDB.get_item(item_id)
		var sprite_path: String = str(item_data.get("sprite", ""))
		var icon: TextureRect = card["icon"]
		icon.texture = load(sprite_path) as Texture2D \
				if not sprite_path.is_empty() \
						and ResourceLoader.exists(sprite_path) else null
		var item_name: String = tr(str(item_data.get("name", item_id)))
		var name_label: Label = card["name"]
		var detail_label: Label = card["detail"]
		var owned_label: Label = card["owned"]
		match offer_id:
			"ammo":
				name_label.text = "%s ×%d" % [item_name, amount]
				var weapon_name: String = tr(str(ItemDB.get_item(
						str(offer.get("weapon_id", ""))).get(
								"name", "")))
				detail_label.text = tr("For: %s\nReloads right away") \
						% weapon_name
				owned_label.text = tr("Ammo: %d") % owned
			"medkit":
				name_label.text = item_name
				detail_label.text = tr("Heals +%d HP") \
						% int(item_data.get("heal", 50))
				owned_label.text = tr("Owned: %d") % owned
			"tar_bomb":
				name_label.text = item_name
				detail_label.text = tr("Blast zone + slowing resin")
				owned_label.text = tr("Owned: %d") % owned
			"echo_beacon":
				name_label.text = item_name
				detail_label.text = tr("Stuns koryagi around you")
				owned_label.text = tr("Owned: %d") % owned
		if reason == "coins":
			detail_label.text += "\n" + tr("Not enough coins")
		var buy: Button = card["buy"]
		buy.disabled = not bool(offer.get("can_buy", false)) \
				or not _shop_pending_offer.is_empty()
		match reason:
			"full":
				buy.text = tr("FULL")
			"no_weapon":
				buy.text = tr("NO WEAPON")
			"unavailable":
				buy.text = tr("Not available")
			_:
				buy.text = tr("BUY • %d") % price


func _on_shop_buy_pressed(offer_id: String) -> void:
	if not _shop_open or not _shop_pending_offer.is_empty() \
			or not is_instance_valid(player):
		return
	var game: Node = _game_node()
	if game == null:
		return
	var weapon_id: String = str(_shop_offer_weapons.get(offer_id, ""))
	if NetworkManager.is_client:
		_shop_pending_offer = offer_id
		_shop_feedback_label.text = tr("Buying…")
		NetworkManager.send_action({"type": "buy_supply",
				"offer": offer_id, "weapon_id": weapon_id})
		_refresh_shop()
		return
	var player_id: int = 1 if NetworkManager.is_single \
			else NetworkManager.get_local_player_id()
	var success: bool = bool(game.call("buy_supply_authoritative",
			player_id, offer_id, weapon_id))
	_show_shop_result(success, offer_id)
	_refresh_shop()


func _on_supply_purchase_confirmed(success: bool, offer_id: String) -> void:
	_shop_pending_offer = ""
	_show_shop_result(success, offer_id)
	if _shop_open:
		_refresh_shop()


func _show_shop_result(success: bool, offer_id: String) -> void:
	if success:
		UISoundManager.play_ui_sound("pickup.wav")
		var game: Node = _game_node()
		var bought: String = ""
		if game != null and is_instance_valid(player):
			for offer_value: Variant in game.call(
					"get_supply_shop_state", player):
				var offer: Dictionary = offer_value
				if str(offer.get("id", "")) == offer_id:
					var item_data: Dictionary = ItemDB.get_item(
							str(offer.get("item_id", "")))
					bought = "+%d • %s" % [int(offer.get("amount", 1)),
							tr(str(item_data.get("name", offer_id)))]
		_shop_feedback_label.text = bought if not bought.is_empty() \
				else tr("Bought!")
		_shop_feedback_label.add_theme_color_override("font_color",
				Color(0.71, 0.929, 0.62))
	else:
		_shop_feedback_label.text = tr(
				"Could not buy — check coins and free space")
		_shop_feedback_label.add_theme_color_override("font_color",
				Color(0.922, 0.659, 0.58))


func _on_dash_pressed() -> void:
	if is_instance_valid(player):
		player.try_dash()


func _on_reload_pressed() -> void:
	if is_instance_valid(player):
		player.reload()


func _on_action_pressed() -> void:
	if is_instance_valid(player):
		player.perform_selected_action()


## --- In-run perk choice -----------------------------------------------
## Big candy cards, whole card is the touch target. Single player the
## world pauses while choosing (no timer, mobile-safe); online the
## match continues and the host validates the tap.

func _build_perk_overlay() -> void:
	_perk_overlay = Control.new()
	_perk_overlay.name = "PerkOverlay"
	_perk_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_perk_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_perk_overlay.z_index = 30
	_perk_overlay.visible = false
	var dim := ColorRect.new()
	dim.color = Color(0.10, 0.07, 0.04, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_perk_overlay.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_perk_overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.name = "PerkPanel"
	_perk_panel = panel
	panel.custom_minimum_size = Vector2(1240, 650)
	panel.add_theme_stylebox_override("panel",
			_make_panel_style(Color(0.23, 0.15, 0.09, 0.98),
					Color(0.867, 0.655, 0.282), 5))
	center.add_child(panel)
	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	margin.add_child(box)
	_perk_title_label = _shop_label("", 48, Color(0.875, 0.745, 0.325), false)
	_perk_title_label.custom_minimum_size.y = 56
	box.add_child(_perk_title_label)
	_perk_subtitle_label = _shop_label("", 28, Color(0.875, 0.941, 0.976))
	box.add_child(_perk_subtitle_label)
	_perk_timer_label = _shop_label("", 32, Color(1.0, 0.85, 0.40), false)
	_perk_timer_label.visible = false
	box.add_child(_perk_timer_label)
	_perk_cards_box = HBoxContainer.new()
	_perk_cards_box.name = "PerkCards"
	_perk_cards_box.add_theme_constant_override("separation", 20)
	_perk_cards_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_perk_cards_box)
	_perk_owned_label = _shop_label("", 24, Color(0.71, 0.85, 0.95))
	box.add_child(_perk_owned_label)
	add_child(_perk_overlay)
	_fit_perk_panel()
	if not get_viewport().size_changed.is_connected(_fit_perk_panel):
		get_viewport().size_changed.connect(_fit_perk_panel)


## Same viewport fit as the field shop, so the perk choice can never
## clip on a wide phone either.
func _fit_perk_panel() -> void:
	if _perk_panel == null:
		return
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	var available_width: float = viewport_size.x \
			- _safe_insets.x - _safe_insets.z - 40.0
	var available_height: float = viewport_size.y \
			- _safe_insets.y - _safe_insets.w - 32.0
	_perk_panel.custom_minimum_size = Vector2(
			clampf(available_width, 320.0, 1400.0),
			minf(650.0, available_height))


func _connect_perk_signals(game: Node) -> void:
	if game == null or game == _perk_signal_game:
		return
	if game.has_signal("perk_offer_received") \
			and not game.perk_offer_received.is_connected(_on_perk_offer):
		game.perk_offer_received.connect(_on_perk_offer)
	if game.has_signal("perk_choice_confirmed") \
			and not game.perk_choice_confirmed.is_connected(
					_on_perk_confirmed):
		game.perk_choice_confirmed.connect(_on_perk_confirmed)
	_perk_signal_game = game


func _on_perk_offer(offer_ids: Array, deadline_seconds: float = 0.0,
		reason: String = "wave") -> void:
	if offer_ids.is_empty() or _death_mode:
		return
	_perk_open = true
	_fit_perk_panel()
	_perk_overlay.visible = true
	_perk_title_label.text = tr("CHOOSE A PERK")
	# Name what earned the milestone, so the BR event perk reads as
	# a reward for aggression/survival, not a random popup.
	# First perk ever: teach choosing now, when its time has come
	# (after walking, shooting and dodging) -- once, never again.
	var first_perk: bool = not GameState.context_tip_done("perk_first")
	_perk_subtitle_label.text = tr(
			"Choose 1 of 3 perks — it stays for this run!") \
			if first_perk else tr(
			"15 kills! Bonus perk — combinations win!") \
			if reason == "br_kills" else tr(
			"You outlived the zone! Bonus perk — combinations win!") \
			if reason == "br_zone" else tr(
			"One perk for this run — combinations win!")
	_perk_time_left = maxf(deadline_seconds, 0.0)
	_perk_last_second = -1
	_update_perk_timer_label()
	for child: Node in _perk_cards_box.get_children():
		child.queue_free()
	for perk_id_value: Variant in offer_ids:
		_perk_cards_box.add_child(_build_perk_card(str(perk_id_value)))
	var owned_names: Array[String] = []
	if is_instance_valid(player):
		for perk_id: Variant in player.perk_ids():
			owned_names.append(tr(Perks.perk_name(str(perk_id))))
	_perk_owned_label.text = tr("Your perks: %s") % (
			", ".join(owned_names) if not owned_names.is_empty()
			else tr("none yet"))
	UISoundManager.play_ui_sound("menu_open.wav")
	if NetworkManager.is_single:
		get_tree().paused = true


func _build_perk_card(perk_id: String) -> Button:
	var accent: Color = Perks.perk_color(perk_id)
	var card := Button.new()
	card.name = "PerkCard_" + perk_id
	card.custom_minimum_size = Vector2(372, 380)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.focus_mode = Control.FOCUS_NONE
	card.pressed.connect(_on_perk_card_pressed.bind(perk_id))
	GlowButton.decorate(card, accent.lightened(0.15), accent.darkened(0.25),
			accent.darkened(0.55), Color(accent, 0.85), "", false, 0.0)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(margin)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 6)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(content)
	# Icon left, tag + name right: the card reads by silhouette first
	# (online deadline), and the header costs no extra vertical room
	# the longest description needs.
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(header)
	var icon := TextureRect.new()
	icon.name = "PerkIcon"
	icon.texture = load(Perks.perk_icon_path(perk_id)) as Texture2D
	icon.custom_minimum_size = Vector2(88, 88)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(icon)
	var header_text := VBoxContainer.new()
	header_text.add_theme_constant_override("separation", 2)
	header_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(header_text)
	var tag := _shop_label(tr(Perks.perk_tag(perk_id)), 24,
			Color(1.0, 0.95, 0.75), false)
	header_text.add_child(tag)
	# Wrap: the icon narrows the header, long names ("Портальный
	# импульс") must fold to two lines instead of leaving the card.
	var name_label := _shop_label(tr(Perks.perk_name(perk_id)), 36,
			Color.WHITE)
	name_label.custom_minimum_size.y = 50
	header_text.add_child(name_label)
	var desc := _shop_label(tr(Perks.perk_desc(perk_id)), 24,
			Color(0.95, 0.98, 1.0))
	desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(desc)
	var pick := _shop_label(tr("TAP TO TAKE"), 26,
			Color(1.0, 0.92, 0.60), false)
	content.add_child(pick)
	for label: Label in [tag, name_label, desc, pick]:
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return card


func _on_perk_card_pressed(perk_id: String) -> void:
	GameState.mark_context_tip_done("perk_first")
	var game: Node = _game_node()
	if game != null and game.has_method("choose_perk"):
		UISoundManager.play_ui_sound("click.wav")
		game.call("choose_perk", perk_id)


## Online countdown (visual only -- the host owns the deadline and
## auto-picks at zero, which closes these cards via confirmation).
func _tick_perk_timer(delta: float) -> void:
	if not _perk_open or _perk_time_left <= 0.0:
		return
	_perk_time_left = maxf(_perk_time_left - delta, 0.0)
	_update_perk_timer_label()


func _update_perk_timer_label() -> void:
	if _perk_timer_label == null:
		return
	_perk_timer_label.visible = _perk_open and _perk_time_left > 0.0
	if not _perk_timer_label.visible:
		return
	var seconds: int = int(ceil(_perk_time_left))
	_perk_timer_label.add_theme_color_override("font_color",
			Color(1.0, 0.45, 0.35) if seconds <= 5
			else Color(1.0, 0.85, 0.40))
	_set_text(_perk_timer_label, tr("Pick in %d s — or a random perk is taken!")
			% seconds)
	if seconds != _perk_last_second:
		_perk_last_second = seconds
		if seconds <= 5:
			UISoundManager.play_ui_sound("click.wav")


func _on_perk_confirmed(perk_id: String) -> void:
	_perk_open = false
	_perk_time_left = 0.0
	_update_perk_timer_label()
	_perk_overlay.visible = false
	if NetworkManager.is_single and not _pause_open and not _shop_open:
		get_tree().paused = false
	UISoundManager.play_ui_sound("menu_open.wav")


func is_perk_open() -> bool:
	return _perk_open
