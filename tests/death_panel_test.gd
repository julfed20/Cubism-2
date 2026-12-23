extends SceneTree
# godot --headless --path . --script res://tests/death_panel_test.gd
# Regression: the death/defeat screen is ONLY the title over the
# open game view — no full-screen dim, no countdown/reason, no
# Exit button — and the whole HUD hides until respawn. Leaving
# after a defeat is tap/click/key, but only after a grace period
# so the fire tap at the moment of death cannot exit by accident.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _make_fake_hud() -> Node:
	var hud := Node.new()
	hud.name = "HUD"
	var script := GDScript.new()
	script.source_code = "extends Node\nvar death_mode: bool = false\nfunc set_death_mode(active: bool) -> void:\n\tdeath_mode = active\n"
	script.reload()
	hud.set_script(script)
	return hud


func _run() -> void:
	var scene: PackedScene = load("res://scenes/ui/DeathPanel.tscn") as PackedScene
	_check(scene != null, "DeathPanel scene failed to load")
	if scene != null:
		# Mirror the Game scene layout: Game/HUD + Game/UI/DeathPanel.
		var game := Node.new()
		game.name = "Game"
		root.add_child(game)
		var hud: Node = _make_fake_hud()
		game.add_child(hud)
		var ui := CanvasLayer.new()
		ui.name = "UI"
		game.add_child(ui)
		var panel: Control = scene.instantiate() as Control
		ui.add_child(panel)
		await process_frame

		_check(panel.get_node_or_null("Background") == null,
			"Death screen still has a full-screen dim")
		_check(panel.get_node_or_null("VBox/CountdownLabel") == null
			and panel.get_node_or_null("CountdownLabel") == null,
			"Death screen still shows a countdown/reason")
		_check(panel.get_node_or_null("VBox/ExitButton") == null
			and panel.get_node_or_null("ExitButton") == null,
			"Death screen still shows an Exit button")
		var title: Label = panel.get_node_or_null("TitleLabel") as Label
		_check(title != null, "Death screen has no title label")

		# Defeat: title only, HUD hidden, exit locked during grace.
		panel.call("show_defeat", "You were eliminated")
		_check(panel.visible, "Defeat screen is not visible")
		_check(title != null and title.visible and title.text != "",
			"Defeat title is not shown")
		_check(bool(hud.get("death_mode")), "HUD not hidden on defeat")
		_check(not bool(panel.call("is_exit_ready")),
			"Exit must stay locked during the grace period")
		panel.call("_process", 1.3)
		_check(bool(panel.call("is_exit_ready")),
			"Tap/click/key exit not ready after the grace period")

		# Respawnable death: title only, HUD hidden, no exit at all,
		# HUD returns when the respawn timer fires.
		var respawned: Array[bool] = [false]
		panel.connect("respawn_requested", func() -> void: respawned[0] = true)
		panel.call("show_death", 5.0)
		_check(panel.visible, "Death screen is not visible")
		_check(bool(hud.get("death_mode")), "HUD not hidden on death")
		panel.call("_process", 10.0)
		_check(respawned[0], "Respawn was not requested after the timer")
		_check(not panel.visible, "Death screen still visible after respawn")
		_check(not bool(hud.get("death_mode")),
			"HUD not restored after respawn")

		# hide_panel (online respawn path) also restores the HUD.
		panel.call("show_death", 5.0)
		panel.call("hide_panel")
		_check(not panel.visible and not bool(hud.get("death_mode")),
			"hide_panel did not restore the HUD")
		# Victory: no inscription at all, straight smooth fade.
		panel.call("show_victory", "Ring cleared")
		_check(not panel.get_node("TitleLabel").visible,
				"Victory must not show a title")
		_check(not panel.get_node("SubtitleLabel").visible,
				"Victory must not show a subtitle")
		game.queue_free()
	print("Death panel regression failures: %d" % failures)
	quit(1 if failures > 0 else 0)
