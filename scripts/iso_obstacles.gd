class_name IsoObstacles
extends RefCounted

## Isometric 3D obstacle objects (owner 2026-12-25).
##
## The extruded pixel tiles (7b69f91) were rejected: the owner
## asked for isometric 3D, not 2D pixel pictures with height.
## Obstacle objects (trees, rocks, fences, cars, crates, cacti,
## planters, machinery...) are now generated isometric 3D-render
## sprites (tools/rootring_iso_obstacles.py slices the sheets in
## tools/iso_sources/ into sprites/iso/*.png, 128 px frames with
## the object base anchored at the frame bottom).  The atlas
## object tiles are plain floor now; collision polygons in the
## TileSet never changed, so gameplay and navigation are intact.
##
## Each object cell gets one Sprite2D under Entities, origin at
## the object's base, and Entities y-sorts: the hero walks behind
## a tree canopy and in front of its trunk base honestly, by
## base depth, like every other actor.  Winter swaps to the
## snow-capped iso atlas, same frames.

const FRAME := 128
const COLS := 6
## Frame base sits at y=122 of 128; sprite offset lifts the frame
## so the node origin (the y-sort key) is the object's base.
const SPRITE_OFFSET := Vector2(0, -58)
## Base sits a little south of the tile centre: the collision
## footprint's front edge, where the object meets the ground.
const BASE_DROP := 16.0

const TEXTURES := {
	2: "res://sprites/iso/city.png",
	3: "res://sprites/iso/island.png",
	4: "res://sprites/iso/desert.png",
}
const TEXTURES_WINTER := {
	2: "res://sprites/winter/iso/city.png",
	3: "res://sprites/winter/iso/island.png",
	4: "res://sprites/winter/iso/desert.png",
}

## TileSet source id -> atlas coords -> iso atlas frame index.
## Frame order is the generated sheet order (see the tool).
const FRAMES := {
	# City (source 2).
	2: {
		Vector2i(0, 5): 0, Vector2i(1, 5): 1, Vector2i(2, 5): 2,
		Vector2i(3, 5): 3, Vector2i(4, 5): 4, Vector2i(5, 5): 5,
		Vector2i(6, 5): 6, Vector2i(7, 5): 7, Vector2i(8, 5): 8,
		Vector2i(4, 8): 9, Vector2i(7, 8): 10,
		Vector2i(0, 10): 11, Vector2i(1, 10): 12, Vector2i(2, 10): 13,
		Vector2i(3, 10): 14, Vector2i(4, 10): 15, Vector2i(5, 10): 16,
		Vector2i(6, 10): 17, Vector2i(7, 10): 18, Vector2i(8, 10): 19,
		Vector2i(0, 11): 20, Vector2i(1, 11): 21, Vector2i(2, 11): 22,
		Vector2i(3, 11): 23, Vector2i(4, 11): 24, Vector2i(5, 11): 25,
		Vector2i(6, 11): 26, Vector2i(7, 11): 27, Vector2i(8, 11): 28,
		Vector2i(0, 12): 29, Vector2i(1, 12): 30, Vector2i(2, 12): 8,
		Vector2i(3, 12): 31, Vector2i(4, 12): 32, Vector2i(5, 12): 33,
		Vector2i(7, 12): 34, Vector2i(8, 12): 35,
	},
	# Island (source 3).
	3: {
		Vector2i(0, 2): 0, Vector2i(1, 2): 1, Vector2i(2, 2): 2,
		Vector2i(3, 2): 3, Vector2i(4, 2): 4, Vector2i(5, 2): 5,
		Vector2i(6, 2): 6, Vector2i(7, 2): 7, Vector2i(8, 2): 8,
		Vector2i(7, 3): 9, Vector2i(8, 3): 10, Vector2i(8, 4): 11,
		Vector2i(0, 5): 12, Vector2i(1, 5): 13, Vector2i(2, 5): 14,
		Vector2i(3, 5): 15, Vector2i(5, 5): 16, Vector2i(6, 5): 17,
		# Dense pines (4,5) were missed by the first iso pass and
		# read as a plain grass platform rectangle; a pine per
		# cell makes the forest mass, hash-varied below.
		Vector2i(4, 5): 0,
		Vector2i(7, 5): 18, Vector2i(8, 5): 19,
		Vector2i(5, 6): 20, Vector2i(6, 6): 21, Vector2i(8, 6): 22,
	},
	# Desert (source 4).
	4: {
		Vector2i(3, 1): 0, Vector2i(4, 1): 1, Vector2i(5, 1): 2,
		Vector2i(6, 1): 3, Vector2i(7, 1): 4, Vector2i(8, 1): 5,
		Vector2i(1, 2): 6, Vector2i(3, 2): 7, Vector2i(4, 2): 8,
		Vector2i(5, 2): 9, Vector2i(6, 2): 10, Vector2i(8, 3): 11,
	},
}


static func frame_for(source_id: int, atlas_coords: Vector2i) -> int:
	return int((FRAMES.get(source_id, {}) as Dictionary).get(
		atlas_coords, -1))


## Spawn one iso sprite per obstacle-object cell of the loaded
## map under `entities` (y-sorted with the actors).  Returns how
## many objects were placed.  Previous map's objects are freed.
static func build_for_map(map_instance: Node,
		entities: Node2D) -> int:
	for old: Node in entities.get_tree().get_nodes_in_group(
			"iso_obstacles"):
		old.queue_free()
	entities.y_sort_enabled = true
	var winter := WinterTheme.is_active()
	var textures: Dictionary = {}
	var placed := 0
	for node: Node in map_instance.find_children(
			"*", "TileMapLayer", true, false):
		var layer := node as TileMapLayer
		if layer == null or not layer.is_in_group("ground_tiles"):
			continue
		for cell: Vector2i in layer.get_used_cells():
			var source_id := layer.get_cell_source_id(cell)
			var frame := frame_for(
				source_id, layer.get_cell_atlas_coords(cell))
			if frame < 0:
				continue
			if not textures.has(source_id):
				var path: String = (TEXTURES_WINTER if winter
					else TEXTURES)[source_id]
				textures[source_id] = load(path) as Texture2D
			var sprite := Sprite2D.new()
			sprite.name = "IsoObstacle"
			sprite.add_to_group("iso_obstacles")
			sprite.texture = textures[source_id]
			sprite.region_enabled = true
			sprite.region_rect = Rect2(
				(frame % COLS) * FRAME, (frame / COLS) * FRAME,
				FRAME, FRAME)
			sprite.offset = SPRITE_OFFSET
			var alternative := layer.get_cell_alternative_tile(cell)
			sprite.flip_h = bool(alternative
				& TileSetAtlasSource.TRANSFORM_FLIP_H)
			if source_id == 3 \
					and layer.get_cell_atlas_coords(cell) \
					== Vector2i(4, 5):
				# Forest mass, not a row of identical pines:
				# deterministic flip + slight scale per cell.
				var hash_value := absi(cell.x * 73856093
						^ cell.y * 19349663)
				if hash_value % 2 == 0:
					sprite.flip_h = not sprite.flip_h
				var pine_scale := 0.92 + float(hash_value % 17) / 100.0
				sprite.scale = Vector2(pine_scale, pine_scale)
			var base_global := layer.to_global(
				layer.map_to_local(cell)) + Vector2(0, BASE_DROP)
			sprite.position = entities.to_local(base_global)
			entities.add_child(sprite)
			placed += 1
	return placed
