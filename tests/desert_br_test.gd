extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (needs autoloads)
# Regression: Battle Royale is playable solo on Desert Ruins (fourth
# mode card "Desert Royale"): the zone/drop geometry derived from the
# 96x60 tile rect leaves a real landing choice inside the starting
# zone, and the final 260 px circle around the map centre (the temple
# heart) is mostly walkable ground, not walls.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _is_solid(tm: TileMapLayer, cell: Vector2i) -> bool:
	var data := tm.get_cell_tile_data(cell)
	return data != null and data.get_collision_polygons_count(0) > 0


func _run() -> void:
	# Mode cards: 2x2 grid, four equal big cards, Desert Royale wired.
	var level_select: Node = (load("res://scenes/LevelSelect.tscn") as PackedScene).instantiate()
	root.add_child(level_select)
	await process_frame
	await process_frame
	var levels := level_select.get_node("Center/Levels") as GridContainer
	_check(levels != null and levels.columns == 2, "mode cards should be a 2-column grid")
	_check(levels.get_child_count() == 4,
			"expected 4 mode cards, got %d" % levels.get_child_count())
	var first := levels.get_child(0) as Button
	for i in levels.get_child_count():
		var card := levels.get_child(i) as Button
		_check(card.size == first.size,
				"mode card %d unequal: %s vs %s" % [i, card.size, first.size])
		_check(card.size.x >= 400.0 and card.size.y >= 200.0,
				"mode card %d too small: %s" % [i, card.size])
	var desert_royale := level_select.get_node("Center/Levels/Level4") as Button
	_check(desert_royale != null and desert_royale.text.contains("Desert Royale"),
			"Desert Royale card missing")
	var wired := false
	for connection in desert_royale.pressed.get_connections():
		if connection.callable.get_method() == "_on_level_4_pressed":
			wired = true
	_check(wired, "Desert Royale card not connected to _on_level_4_pressed")
	level_select.queue_free()
	await process_frame

	# Card text is translated (RU shown to the owner).
	var previous_locale := TranslationServer.get_locale()
	TranslationServer.set_locale("ru")
	_check(tr("Desert Royale\nBattle Royale in the ruins").contains("Пустынная"),
			"Desert Royale RU translation missing")
	TranslationServer.set_locale(previous_locale)

	# BR geometry for the Desert rect (4800x3000 px, centre at origin).
	var game_script: GDScript = load("res://scripts/game.gd")
	var half_diag := Vector2(4800, 3000).length() * 0.5
	var zone: float = game_script.zone_start_radius_for(half_diag)
	var drop: float = game_script.drop_radius_for(zone)
	_check(zone > 1400.0 and zone < 1700.0, "Desert zone start wrong: %f" % zone)
	_check(drop > 1000.0 and drop < zone - 300.0,
			"Desert drop radius must sit inside the zone: %f vs %f" % [drop, zone])

	# Final circle (260 px at the centre) must be fightable ground.
	var desert: Node = (load("res://scenes/maps/Desert.tscn") as PackedScene).instantiate()
	root.add_child(desert)
	await process_frame
	var tm := desert.get_node_or_null("TileMapLayer") as TileMapLayer
	_check(tm != null, "Desert TileMapLayer missing")
	if tm != null:
		var centre_cell := tm.local_to_map(tm.to_local(Vector2.ZERO))
		_check(not _is_solid(tm, centre_cell),
				"zone centre cell %s is solid" % centre_cell)
		var inside := 0
		var walkable := 0
		for cell in tm.get_used_cells():
			var world := tm.to_global(tm.map_to_local(cell))
			if world.length() <= 260.0:
				inside += 1
				if not _is_solid(tm, cell):
					walkable += 1
		_check(inside > 50, "final circle covers too few cells: %d" % inside)
		_check(walkable * 2 >= inside,
				"final circle mostly solid: %d/%d walkable" % [walkable, inside])
	desert.queue_free()

	print("Desert BR regression failures: %d" % failures)
	quit(1 if failures > 0 else 0)
