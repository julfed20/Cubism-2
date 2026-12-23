extends Node
## Play-test harness: chest movement lesson + HUD panel stack +
## texture outlines, in the real Game scene on the Island.
## Usage: godot --resolution 2400x1080 res://tools/move_tip_shot.tscn -- out_dir=/abs/dir

var _out_dir: String = "/tmp/move_tip_frames"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var parts := a.split("=", true, 1)
		if parts.size() == 2 and parts[0] == "out_dir":
			_out_dir = parts[1]
	DirAccess.make_dir_recursive_absolute(_out_dir)
	SettingsManager.control_mode = "mobile"
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	GameState.current_mode = "classic"
	GameState.current_level = 1
	GameState.onboarding_stage = GameState.STAGE_DONE
	GameState.tutorial_done = true
	GameState.context_tips_done = {}
	TranslationServer.set_locale("ru")
	var game: Node = load("res://scenes/Game.tscn").instantiate()
	add_child(game)
	await get_tree().create_timer(1.4).timeout
	var player: GamePlayer = null
	for node in get_tree().get_nodes_in_group("player"):
		if node is GamePlayer and (node as GamePlayer).is_local:
			player = node as GamePlayer
	var hud: Node = game.get_node_or_null("HUD")
	if player == null or hud == null:
		push_error("move_tip_shot: player/hud not found")
		get_tree().quit(1)
		return
	player.global_position = Vector2(-520, -180)
	player.hp = 100000.0
	# Nearest chest, parked up-right of the hero for the lesson.
	var chest: Node2D = null
	for node in game.get_node("MapContainer/Entities").get_children():
		if node is GameChest and not (node as GameChest).opened:
			chest = node as Node2D
			break
	if chest == null:
		push_error("move_tip_shot: no chest")
		get_tree().quit(1)
		return
	chest.global_position = player.global_position + Vector2(240, -70)
	# Panel stack rectangle: finish the auto-fired chest lesson,
	# freeze HUD updates, and force boss + portal plates up.
	hud.call("_finish_context_tip", false)
	GameState.context_tips_done = {}
	hud.set_process(false)
	var boss: Panel = hud.get_node("HUDRoot/BossPanel")
	boss.show()
	var toast: Panel = hud.get_node("HUDRoot/PortalToast")
	toast.show()
	(hud.get_node("HUDRoot/PortalToast/PortalLabel") as Label).text = \
			"Парные порталы через 5 с"
	hud.call("_layout_hud")
	await get_tree().create_timer(0.3).timeout
	await _shot("panels-outline.png")
	boss.hide()
	toast.hide()
	hud.set_process(true)
	hud.set("_tip_cooldown_until_msec", 0)
	var shown: bool = hud.call("show_move_tip", "chest_move",
			tr("A chest! Push the joystick toward the chest to walk up to it — loot inside!"),
			tr("That's it — walk to the chest!"),
			chest, chest.global_position, 48.0)
	print("move_tip_shot tip shown=", shown)
	await get_tree().create_timer(0.55).timeout
	await _shot("chest-guide.png")
	# Start moving toward the chest: guide off, marker stays.
	var joystick: Control = hud.get_node("HUDRoot/VirtualJoystick")
	joystick.set("value", Vector2(0.96, -0.28))
	await get_tree().create_timer(0.4).timeout
	await _shot("chest-marker.png")
	joystick.set("value", Vector2.ZERO)
	# Pine forest: texture outlines where hitbox squares used to float.
	hud.call("_finish_context_tip", false)
	player.global_position = Vector2(-850, -950)
	await get_tree().create_timer(0.5).timeout
	await _shot("forest-outline.png")
	print("move_tip_shot done")
	get_tree().quit()


func _shot(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := _out_dir.path_join(file_name)
	img.save_png(path)
	print("move_tip_shot saved ", path, " size=", img.get_size())
