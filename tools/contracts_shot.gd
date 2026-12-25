extends Node
## Play-test harness: Contracts screen with the daily challenge card.
## Usage: godot --resolution 2400x1080 res://tools/contracts_shot.tscn -- out=/abs/shot.png

func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var parts := a.split("=", true, 1)
		if parts.size() == 2:
			args[parts[0]] = parts[1]
	TranslationServer.set_locale(str(args.get("locale", "ru")))
	# In-memory only, so the record line is visible in the shot.
	GameState.daily_best_wave_today = 4
	GameState.daily_best_wave_ever = 9
	var now: int = int(Time.get_unix_time_from_system())
	GameState.daily_streak = 5
	GameState.daily_streak_best = 5
	GameState.daily_streak_last_date = now - now % GameState.CONTRACT_PERIOD_SECONDS
	var contracts: Node = load("res://scenes/Contracts.tscn").instantiate()
	add_child(contracts)
	await get_tree().create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var out := str(args.get("out", "/tmp/contracts.png"))
	print("SHOT saved ", out, " err=", img.save_png(out), " size=", img.get_size())
	get_tree().quit()
