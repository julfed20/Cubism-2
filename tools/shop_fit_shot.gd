extends Node
## Play-test harness: field shop with 26 coins (nothing affordable, the
## owner's clipped screenshot case) and the perk choice overlay.
## Usage: godot --resolution 2048x921 res://tools/shop_fit_shot.tscn -- out=/abs/prefix

func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	print("SHOT saved ", path, " err=", img.save_png(path),
			" size=", img.get_size())


func _report_rect(label: String, node: Node) -> void:
	var control := node as Control
	if control == null:
		print("RECT ", label, " missing")
		return
	print("RECT ", label, " pos=", control.global_position,
			" size=", control.size,
			" viewport=", get_viewport().get_visible_rect().size)


func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var parts := a.split("=", true, 1)
		if parts.size() == 2:
			args[parts[0]] = parts[1]
	SettingsManager.control_mode = "mobile"
	GameState.current_mode = "classic"
	GameState.current_level = 1
	TranslationServer.set_locale("ru")
	var game: Node = load("res://scenes/Game.tscn").instantiate()
	add_child(game)
	get_tree().current_scene = game
	await get_tree().create_timer(2.0).timeout
	var player: GamePlayer = get_tree().get_first_node_in_group("player") \
			as GamePlayer
	if player == null:
		print("SHOT ERROR: player not found")
		get_tree().quit(1)
		return
	player.coins = 26
	var prefix := str(args.get("out", "/tmp/shop-fit"))
	var hud: Node = game.get_node_or_null("HUD")
	if hud != null:
		hud.call("open_shop")
	await get_tree().create_timer(0.5).timeout
	_report_rect("shop_panel", hud.find_child("ShopPanel", true, false)
			if hud != null else null)
	_report_rect("shop_close", hud.find_child("ShopCloseButton", true, false)
			if hud != null else null)
	await _shot(prefix + "-field-shop.png")
	if hud != null:
		hud.call("close_shop")
		hud.call("_on_perk_offer", ["ricochet", "echo_amp", "portal_blast"])
	await get_tree().create_timer(0.5).timeout
	_report_rect("perk_panel", hud.find_child("PerkPanel", true, false)
			if hud != null else null)
	await _shot(prefix + "-perk.png")
	get_tree().paused = false
	get_tree().quit()
