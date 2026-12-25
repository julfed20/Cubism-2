extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (included in run_all)
# Regression (owner request 2026-12-23): the New Year / winter event.
# December-January the whole game is winter -- menu snowfall/garland and
# event ribbon, winter map atlases + decor, Santa hats painted into
# the winter sprite sheets of the hero and every zombie variant (no
# loose hat sprite glued on at runtime), winter menu music -- and the
# rest of the year it is summer again.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	_check_season_logic()
	_check_winter_art_exists()
	await _check_character_hats_in_sprites()
	await _check_menu_dressed()
	await _check_map_dressed()
	await _check_br_drop_map_winter_during_pause()
	_check_winter_music()
	print("Winter event regression failures: %d" % failures)
	quit(1 if failures > 0 else 0)


func _check_season_logic() -> void:
	_check(WinterTheme.is_active_on(12), "December must be winter")
	_check(WinterTheme.is_active_on(1), "January must be winter")
	_check(not WinterTheme.is_active_on(6), "June must be summer")
	_check(not WinterTheme.is_active_on(11), "November must be summer")
	_check(not WinterTheme.is_active_on(2), "February must be summer")
	WinterTheme.force_override = 1
	_check(WinterTheme.is_active(), "force_override=1 must enable winter")
	WinterTheme.force_override = 0
	_check(not WinterTheme.is_active(), "force_override=0 must disable winter")
	WinterTheme.force_override = -1


func _check_winter_art_exists() -> void:
	for summer_path: String in WinterTheme.TEXTURE_SWAPS:
		var winter_path: String = WinterTheme.winter_path(summer_path)
		_check(ResourceLoader.exists(winter_path),
			"Winter twin missing: " + winter_path)
		var summer: Texture2D = load(summer_path) as Texture2D
		var winter: Texture2D = load(winter_path) as Texture2D
		_check(summer != null and winter != null,
			"Texture does not load: " + winter_path)
		if summer != null and winter != null \
				and not summer_path.ends_with("lobby_bg.jpg"):
			# Atlas layout must be identical or tile UVs/collision shift.
			_check(winter.get_size() == summer.get_size(),
				"Winter atlas size differs: %s %s vs %s" % [
					winter_path, winter.get_size(), summer.get_size()])
	for sprite: Texture2D in [WinterTheme.CHRISTMAS_TREE,
			WinterTheme.SNOWMAN, WinterTheme.GIFT]:
		_check(sprite != null and sprite.get_width() > 0,
			"Winter sprite missing")
	_check_no_summer_meadow_in_winter_atlases()
	_check_no_square_ground_patches()
	_check_no_water_tile_grid()
	_check_water_tile_variants()
	_check_decor_is_textured()
	_check_hero_skin_is_warm()


func _check_decor_is_textured() -> void:
	# Regression 2026-12-25: the Christmas tree / snowman decor was flat
	# vector art (11 and 7 distinct colours) next to the generated
	# ROOTRING koryagi and gift.  The repainted sprites are layered and
	# volume-shaded; a flat redraw must fail here.  Sizes are pinned
	# because winter_map_decor/br_drop placement assumes them.
	for entry: Array in [[WinterTheme.CHRISTMAS_TREE, Vector2i(110, 140), 400],
			[WinterTheme.SNOWMAN, Vector2i(72, 92), 250]]:
		var tex: Texture2D = entry[0]
		_check(tex.get_size() == Vector2(entry[1]),
			"Winter decor size changed: %s" % tex.get_size())
		var img: Image = tex.get_image()
		var colours: Dictionary = {}
		for y: int in img.get_height():
			for x: int in img.get_width():
				var c: Color = img.get_pixel(x, y)
				if c.a > 0.15:
					colours[c] = true
		_check(colours.size() > int(entry[2]),
			"Winter decor went flat again: %d colours" % colours.size())


func _check_hero_skin_is_warm() -> void:
	# Observed 2026-12-25: the hero's face looked greenish in a winter
	# screenshot.  That was the cyan shield tint over the sprite, not
	# the sheet -- pin the sheet itself: skin pixels stay warm
	# (red clearly above green) so a real green-face regression fails.
	var tex: Texture2D = load(WinterTheme.WINTER_HERO_SHEET) as Texture2D
	_check(tex != null, "Winter hero sheet does not load")
	if tex == null:
		return
	var img: Image = tex.get_image()
	var skin: int = 0
	var warm: int = 0
	for y: int in img.get_height():
		for x: int in img.get_width():
			var c: Color = img.get_pixel(x, y)
			if c.a > 0.8 and c.r > 0.66 and c.r > c.g + 0.06 \
					and c.g > c.b + 0.04:
				skin += 1
				if c.r > c.g + 0.12:
					warm += 1
	_check(skin > 500 and float(warm) / float(maxi(skin, 1)) > 0.7,
		"Winter hero skin is not warm: %d/%d" % [warm, skin])


func _check_no_summer_meadow_in_winter_atlases() -> void:
	# Regression 2026-12-25: the ROOTRING warm floor (about
	# 125,160,87) slipped past the winter generator's old acid-green
	# thresholds, so winter maps showed green checker floor and
	# green-backed mountain tiles on the snow. The winter atlases
	# must contain almost no warm-meadow pixels (spruce canopy is
	# darker/more saturated and does not match this rule).
	for winter_path: String in [
			"res://sprites/winter/island_tiles.png",
			"res://sprites/winter/tileset.png",
			"res://sprites/winter/city_tiles.png",
			"res://sprites/winter/grass_tiles.png",
			"res://sprites/winter/desert_tiles.png"]:
		var tex: Texture2D = load(winter_path) as Texture2D
		_check(tex != null, "Winter atlas does not load: " + winter_path)
		if tex == null:
			continue
		var img: Image = tex.get_image()
		var opaque: int = 0
		var meadow: int = 0
		var olive: int = 0
		for y: int in range(0, img.get_height(), 2):
			for x: int in range(0, img.get_width(), 2):
				var c: Color = img.get_pixel(x, y)
				if c.a <= 0.04:
					continue
				opaque += 1
				var r: float = c.r * 255.0
				var g: float = c.g * 255.0
				var b: float = c.b * 255.0
				if g >= 118.0 and g - r >= 18.0 and g - b >= 45.0 \
						and r >= 70.0 and (g - b) / maxf(g, 1.0) <= 0.58:
					meadow += 1
				# Regression 2026-12-25 (later the same day):
				# obstacle tiles are painted on dark olive ground
				# (red nearly equals green, about 80-112/80-112/
				# 32-48), which slipped past the foliage rules and
				# showed as square green obstacle tiles on snow.
				if absf(g - r) <= 14.0 and g > b + 28.0 \
						and r > b + 28.0 and b >= 28.0 \
						and g >= 75.0 and g < 150.0 and r < 155.0:
					olive += 1
		_check(opaque > 0 and float(meadow) / float(opaque) < 0.005,
			"Winter atlas still has summer meadow floor: %s %d/%d"
			% [winter_path, meadow, opaque])
		_check(opaque > 0 and float(olive) / float(opaque) < 0.005,
			"Winter atlas still has olive obstacle ground: %s %d/%d"
			% [winter_path, olive, opaque])



func _check_no_square_ground_patches() -> void:
	# Regression 2026-12-25 (QA-bot frames): dirt/obstacle tiles are
	# painted on their own ground tones (olive shadow, pale dirt),
	# and the winter generator blended those only part-way to white,
	# so every such tile showed as a flat grey/cream square with
	# hard edges on the blue-white snow floor.  The ground corners
	# of those island tiles must now sit inside the floor palette
	# -- since visual debts v11 (2026-12-26) that palette is
	# shadowed blue-grey snow (about 164,181,202), not the flat
	# near-white void -- median of the 5x5 corner, so a mud
	# streak crossing the corner does not count as background.
	var tex: Texture2D = load(
		"res://sprites/winter/island_tiles.png") as Texture2D
	_check(tex != null, "Winter island atlas does not load")
	if tex == null:
		return
	var img: Image = tex.get_image()
	var floor_col := Vector3(164.0, 181.0, 202.0)
	for tile: Vector2i in [Vector2i(4, 2), Vector2i(6, 2),
			Vector2i(7, 2), Vector2i(1, 3), Vector2i(6, 3),
			Vector2i(8, 3), Vector2i(0, 5), Vector2i(1, 5),
			Vector2i(2, 5), Vector2i(1, 6),
			Vector2i(5, 6), Vector2i(6, 6)]:
		var channels: Array = [[], [], []]
		for dy: int in 5:
			for dx: int in 5:
				var c: Color = img.get_pixel(
					tile.x * 50 + dx, tile.y * 50 + dy)
				channels[0].append(c.r * 255.0)
				channels[1].append(c.g * 255.0)
				channels[2].append(c.b * 255.0)
		var worst: float = 0.0
		for i: int in 3:
			var values: Array = channels[i]
			values.sort()
			worst = maxf(worst,
				absf(float(values[values.size() / 2]) - floor_col[i]))
		_check(worst <= 24.0,
			"Winter ground tile %s is a square patch again: off by %d"
			% [tile, int(worst)])


func _check_no_water_tile_grid() -> void:
	# Regression 2026-12-25 (QA frames): winter water at map edges
	# read as a square grid.  Three causes in the generator: ice
	# floes on a regular 9x6 block hash, snow caps treating the
	# atlas top as an object edge (whitening the top rows of the
	# top-row water tiles to near-white), and the tiles' painted
	# 2 px light border amplified by winterizing.  The border lines
	# of the island water tiles must now sit close to the tile
	# interior brightness (was ~130/255 above it on the top row).
	var tex: Texture2D = load(
		"res://sprites/winter/island_tiles.png") as Texture2D
	_check(tex != null, "Winter island atlas does not load")
	if tex == null:
		return
	var img: Image = tex.get_image()
	# Deep/sparkle plus the row-8 water variants (glint/ripple/pads/
	# flower): a variant tile repeated across the sea must not grow
	# a bright border grid either.
	for tile: Vector2i in [Vector2i(3, 0), Vector2i(4, 0),
			Vector2i(4, 8), Vector2i(5, 8), Vector2i(6, 8),
			Vector2i(7, 8)]:
		var sums: Array = [0.0, 0.0, 0.0, 0.0]
		for i: int in 50:
			sums[0] += img.get_pixel(
				tile.x * 50 + i, tile.y * 50).get_luminance()
			sums[1] += img.get_pixel(
				tile.x * 50 + i, tile.y * 50 + 5).get_luminance()
			sums[2] += img.get_pixel(
				tile.x * 50, tile.y * 50 + i).get_luminance()
			sums[3] += img.get_pixel(
				tile.x * 50 + 5, tile.y * 50 + i).get_luminance()
		var top_gap: float = (sums[0] - sums[1]) / 50.0 * 255.0
		var left_gap: float = (sums[2] - sums[3]) / 50.0 * 255.0
		_check(top_gap < 45.0,
			"Winter water tile %s top seam is back: +%d"
			% [tile, int(top_gap)])
		_check(left_gap < 55.0,
			"Winter water tile %s left seam is back: +%d"
			% [tile, int(left_gap)])


func _check_water_tile_variants() -> void:
	# Regression 2026-12-25: the ROOTRING retexture left a big white
	# lily flower on the sparkle tile, repeating on every sparkle
	# cell of the sea, and deep was one texture across the whole
	# ocean.  Sparkle is repainted clean and row 8 of the island
	# atlas holds glint/ripple/pads/flower variants
	# (tools/generate_water_variants.py), placed by hash with a
	# neighbour anti-repeat (tools/build_island_map.gd); lilies
	# paint only inside the lake.  Pin: variants are distinct,
	# textured art in both atlases, solid water in the TileSet, and
	# actually mixed across the Island map + backdrop without
	# same-variant neighbours dominating.
	var variants: Array[Vector2i] = [Vector2i(4, 8), Vector2i(5, 8),
			Vector2i(6, 8), Vector2i(7, 8)]
	for entry: Array in [["res://sprites/island_tiles.png", 8.0],
			["res://sprites/winter/island_tiles.png", 2.5]]:
		var tex: Texture2D = load(entry[0]) as Texture2D
		_check(tex != null, "Island atlas does not load: " + entry[0])
		if tex == null:
			continue
		var img: Image = tex.get_image()
		for tile: Vector2i in variants:
			var colours: Dictionary = {}
			for y: int in 50:
				for x: int in 50:
					colours[img.get_pixel(
						tile.x * 50 + x, tile.y * 50 + y)] = true
			_check(colours.size() > 50,
				"Water variant %s went flat in %s: %d colours"
				% [tile, entry[0], colours.size()])
		for i: int in variants.size():
			for j: int in range(i + 1, variants.size()):
				var a: Vector2i = variants[i]
				var b: Vector2i = variants[j]
				var diff: float = 0.0
				for y: int in 50:
					for x: int in 50:
						var ca: Color = img.get_pixel(
							a.x * 50 + x, a.y * 50 + y)
						var cb: Color = img.get_pixel(
							b.x * 50 + x, b.y * 50 + y)
						diff += (absf(ca.r - cb.r)
							+ absf(ca.g - cb.g)
							+ absf(ca.b - cb.b)) / 3.0
				diff = diff / 2500.0 * 255.0
				_check(diff > float(entry[1]),
					"Water variants %s/%s too alike in %s: %.1f"
					% [a, b, entry[0], diff])
	# TileSet: full collision + surface=water, like deep/sparkle,
	# or the shore sealing and border checks see walkable water.
	var tile_set: TileSet = load(
		"res://tilemaps/tileset.tres") as TileSet
	_check(tile_set != null, "TileSet does not load")
	if tile_set != null:
		var source := tile_set.get_source(3) as TileSetAtlasSource
		_check(source != null, "Nature TileSet source missing")
		if source != null:
			for tile: Vector2i in variants:
				var data: TileData = source.get_tile_data(tile, 0)
				_check(data != null
					and data.get_collision_polygons_count(0) > 0,
					"Water variant %s lost collision" % tile)
				_check(data != null and str(
					data.get_custom_data("surface")) == "water",
					"Water variant %s surface is not water" % tile)
	# Placement: Island + Backdrop mix.
	var packed: PackedScene = load(
		"res://scenes/maps/Island.tscn") as PackedScene
	_check(packed != null, "Island scene does not load")
	if packed == null:
		return
	var island: Node = packed.instantiate()
	var deep_group: Array[Vector2i] = [Vector2i(3, 0), Vector2i(4, 8),
			Vector2i(5, 8), Vector2i(4, 0)]
	var counts: Dictionary = {}
	var pairs: int = 0
	var same_pairs: int = 0
	for layer_name: String in ["TileMapLayer", "Backdrop"]:
		var layer := island.get_node_or_null(layer_name) \
				as TileMapLayer
		_check(layer != null, "Island %s missing" % layer_name)
		if layer == null:
			continue
		for cell: Vector2i in layer.get_used_cells():
			var atlas: Vector2i = layer.get_cell_atlas_coords(cell)
			counts[atlas] = int(counts.get(atlas, 0)) + 1
			if atlas in deep_group:
				for step: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
					var near: Vector2i = layer.get_cell_atlas_coords(
						cell + step)
					if near in deep_group:
						pairs += 1
						if near == atlas:
							same_pairs += 1
	island.free()
	var deep_total: int = 0
	for tile: Vector2i in deep_group:
		deep_total += int(counts.get(tile, 0))
	for tile: Vector2i in deep_group:
		_check(int(counts.get(tile, 0)) >= 20,
			"Deep variant %s barely painted: %d"
			% [tile, int(counts.get(tile, 0))])
		_check(deep_total == 0 or float(counts.get(tile, 0))
			<= 0.6 * float(deep_total),
			"Deep variant %s dominates the sea" % tile)
	_check(int(counts.get(Vector2i(7, 8), 0))
		< int(counts.get(Vector2i(6, 8), 0)),
		"Lily flower must be rarer than lily pads")
	_check(int(counts.get(Vector2i(6, 8), 0))
		< int(counts.get(Vector2i(4, 8), 0)),
		"Lily pads must be rarer than deep glint")
	_check(pairs > 0 and float(same_pairs) / float(pairs) < 0.4,
		"Same-variant water neighbours dominate: %d/%d"
		% [same_pairs, pairs])


func _check_character_hats_in_sprites() -> void:
	# No loose sticker hat may come back.
	_check(not FileAccess.file_exists(
			"res://sprites/winter/santa_hat.png"),
			"Loose santa_hat.png sticker still exists")
	# Every winter character sheet exists at the summer sheet's size.
	var pairs: Array = []
	for anim: String in ["idle", "walk", "attack", "death"]:
		for prefix: String in ["zombie", "runner", "spitter"]:
			pairs.append(["res://sprites/zombie/zombie_%s.png" % anim,
					"res://sprites/winter/characters/%s_%s.png"
					% [prefix, anim]])
	for anim: String in ["idle", "walk", "bat", "throw", "death"]:
		pairs.append(["res://sprites/zombie/boss_%s.png" % anim,
				"res://sprites/winter/characters/boss_%s.png" % anim])
	for pair: Array in pairs:
		var summer: Texture2D = load(pair[0]) as Texture2D
		var winter: Texture2D = load(pair[1]) as Texture2D
		_check(winter != null, "Winter character sheet missing: " + pair[1])
		if summer != null and winter != null:
			_check(winter.get_size() == summer.get_size(),
					"Winter character sheet size differs: " + pair[1])
	# Live characters wear the winter sheets, with no hat child node.
	WinterTheme.force_override = 1
	var player: Node = load("res://scenes/objects/Player.tscn").instantiate()
	root.add_child(player)
	await process_frame
	var body: Sprite2D = player.get_node_or_null("Sprite2D") as Sprite2D
	_check(body != null and body.texture != null
			and body.texture.resource_path
			== WinterTheme.WINTER_HERO_SHEET,
			"Hero does not use the winter hero sheet")
	_check(player.find_child("WinterSantaHat", true, false) == null,
			"Hero still has a glued-on hat node")
	player.queue_free()
	for variant: String in ["normal", "runner", "spitter", "boss"]:
		var zombie: GameZombie = load(
				"res://scenes/objects/Zombie.tscn").instantiate() as GameZombie
		zombie.is_runner = variant == "runner"
		zombie.is_spitter = variant == "spitter"
		zombie.is_boss = variant == "boss"
		root.add_child(zombie)
		await process_frame
		var sprite: AnimatedSprite2D = zombie.get_node_or_null(
				"AnimatedSprite2D") as AnimatedSprite2D
		var atlas_ok: bool = false
		if sprite != null and sprite.sprite_frames != null:
			for anim: StringName in sprite.sprite_frames.get_animation_names():
				for i: int in sprite.sprite_frames.get_frame_count(anim):
					var tex: Texture2D = sprite.sprite_frames.get_frame_texture(anim, i)
					if tex is AtlasTexture:
						var path: String = (tex as AtlasTexture).atlas.resource_path
						atlas_ok = path.begins_with(
								"res://sprites/winter/characters/")
						if not atlas_ok:
							break
		_check(atlas_ok, "Winter %s does not use winter sheets" % variant)
		_check(zombie.find_child("WinterSantaHat", true, false) == null,
				"Winter %s still has a glued-on hat node" % variant)
		zombie.queue_free()
		await process_frame
	WinterTheme.force_override = -1

func _check_menu_dressed() -> void:
	WinterTheme.force_override = 1
	var scene: PackedScene = load("res://scenes/MainMenu.tscn") as PackedScene
	_check(scene != null, "MainMenu scene failed to load")
	if scene == null:
		WinterTheme.force_override = -1
		return
	var menu: Control = scene.instantiate() as Control
	root.add_child(menu)
	# WinterEvent polls root children; give it a few frames.
	for i in range(30):
		await process_frame
		if menu.get_node_or_null("WinterSnowfall") != null:
			break
	_check(menu.get_node_or_null("WinterSnowfall") != null,
		"Winter menu has no snowfall/garland overlay")
	var subtitle: Label = menu.get_node_or_null(
		"Center/Buttons/Subtitle") as Label
	_check(subtitle != null
		and subtitle.text == "NEW YEAR • KORYAGI IN SNOW",
		"Winter menu subtitle is not the event ribbon")
	var background: Control = menu.get_node_or_null("Background") as Control
	_check(background != null and bool(background.get("_winter")),
		"Menu background is not in winter mode")
	menu.queue_free()
	await process_frame
	WinterTheme.force_override = -1


func _check_map_dressed() -> void:
	WinterTheme.force_override = 1
	for map_path: String in ["res://scenes/maps/Island.tscn",
			"res://scenes/maps/City.tscn"]:
		var packed: PackedScene = load(map_path) as PackedScene
		_check(packed != null, "Map failed to load: " + map_path)
		if packed == null:
			continue
		var map: Node = packed.instantiate()
		root.add_child(map)
		await process_frame
		var swapped: int = WinterTheme.apply_to_map(map)
		_check(swapped >= 2,
			"%s winter atlas swap too small: %d" % [map_path, swapped])
		# Shared summer TileSet must be untouched by the swap.
		var shared: TileSet = load("res://tilemaps/tileset.tres") as TileSet
		var shared_paths: Array[String] = []
		for source_index: int in shared.get_source_count():
			var source_id: int = shared.get_source_id(source_index)
			var source := shared.get_source(source_id) as TileSetAtlasSource
			if source != null and source.texture != null:
				shared_paths.append(source.texture.resource_path)
		_check("res://sprites/island_tiles.png" in shared_paths,
			"Shared TileSet was mutated to winter")
		var decor := WinterMapDecor.new()
		map.add_child(decor)
		var items: int = decor.setup(map, map.name)
		_check(items >= 8,
			"%s winter decor too sparse: %d" % [map_path, items])
		map.queue_free()
		await process_frame
	WinterTheme.force_override = -1


## Regression (owner playtest 2026-12-23): in Battle Royale the city
## looked summer from the plane and only turned winter after landing.
## The offline drop pauses the whole tree, and WinterEvent dressed the
## map from a 0.3 s _process poll -- frozen by that pause, so the swap
## landed together with the hero. The map must already be winter
## while the drop pause is still on.
func _check_br_drop_map_winter_during_pause() -> void:
	WinterTheme.force_override = 1
	var winter_event: Node = root.get_node_or_null("WinterEvent")
	_check(winter_event != null, "WinterEvent autoload missing")
	if winter_event == null:
		WinterTheme.force_override = -1
		return
	# Season-proof: arm the driver even if the test runs in summer.
	if winter_event.has_method("arm"):
		winter_event.arm()
	var previous_mode: String = GameState.current_mode
	var previous_level: int = GameState.current_level
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	GameState.current_mode = "battle_royale"
	GameState.current_level = 2  # City
	var tree: SceneTree = root.get_tree()
	var game: Node2D = load("res://scenes/Game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	await process_frame
	_check(tree.paused, "BR drop must pause the tree (test premise)")
	var map_root: Node = game.get_node_or_null(
		"MapContainer/NavigationRegion2D/MapRoot")
	_check(map_root != null and map_root.get_child_count() > 0,
		"BR City map instance missing")
	if map_root != null and map_root.get_child_count() > 0:
		var instance: Node = map_root.get_child(0)
		var atlas_paths: Array[String] = []
		for node: Node in instance.find_children(
				"*", "TileMapLayer", true, false):
			var layer := node as TileMapLayer
			if layer == null or layer.tile_set == null:
				continue
			for source_index: int in layer.tile_set.get_source_count():
				var source := layer.tile_set.get_source(
					layer.tile_set.get_source_id(source_index)) \
					as TileSetAtlasSource
				if source != null and source.texture != null:
					atlas_paths.append(source.texture.resource_path)
		_check("res://sprites/winter/city_tiles.png" in atlas_paths,
			"City must be winter during the drop, atlases: %s"
			% str(atlas_paths))
		_check("res://sprites/city_tiles.png" not in atlas_paths,
			"Summer city atlas visible during the drop: %s"
			% str(atlas_paths))
		_check(instance.get_node_or_null("WinterMapDecor") != null,
			"Winter decor must exist before landing")
	tree.paused = false
	game.queue_free()
	await process_frame
	GameState.current_mode = previous_mode
	GameState.current_level = previous_level
	WinterTheme.force_override = -1


func _check_winter_music() -> void:
	var music_script: GDScript = load("res://autoloads/MusicManager.gd")
	WinterTheme.force_override = 1
	var winter_menu: Array = music_script.playlist_for("menu")
	_check(not winter_menu.is_empty()
		and String(winter_menu[0]["path"]).ends_with("menu_winter_bells.ogg"),
		"Winter menu playlist must lead with Winter Bells")
	_check(ResourceLoader.exists(
		"res://sounds/music/menu_winter_bells.ogg"),
		"Winter Bells track missing")
	WinterTheme.force_override = 0
	var summer_menu: Array = music_script.playlist_for("menu")
	for entry: Dictionary in summer_menu:
		_check(not String(entry["path"]).ends_with("menu_winter_bells.ogg"),
			"Summer menu playlist must not contain Winter Bells")
	WinterTheme.force_override = -1
