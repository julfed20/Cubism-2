class_name WinterTheme
extends RefCounted
## New Year / winter event theme (owner request 2026-12-23: "подготовим
## игру к Новому Году, всё сделаем зимним, меню всё зимнее будет", for a
## winter sale / festival slot).
##
## The event is date-driven: December and January are winter, the rest of
## the year the game is its usual summer self, so a festival build never
## looks out of season later. `--winter-event` / `--no-winter-event`
## user args (and force_override in tests) pin it either way.
##
## Winter art lives in sprites/winter/ and is generated from the summer
## art by tools/generate_winter_tiles.py with identical layout, so maps
## keep their collision/navigation: only atlas textures swap at runtime.
## Character hats are painted into winter sprite sheets by
## tools/generate_winter_character_sprites.py (hero, every zombie
## variant and the boss, all animation frames) -- no hat sprite is
## attached to a character at runtime.

## -1 = by date, 0 = forced off, 1 = forced on (tests/screenshots).
static var force_override: int = -1

const TEXTURE_SWAPS: Dictionary = {
	"res://sprites/island_tiles.png": "res://sprites/winter/island_tiles.png",
	"res://sprites/city_tiles.png": "res://sprites/winter/city_tiles.png",
	"res://sprites/grass_tiles.png": "res://sprites/winter/grass_tiles.png",
	"res://sprites/desert_tiles.png":
		"res://sprites/winter/desert_tiles.png",
	"res://sprites/tileset.png": "res://sprites/winter/tileset.png",
	"res://sprites/maps/island_preview.png":
		"res://sprites/winter/island_preview.png",
	"res://sprites/maps/city_preview.png":
		"res://sprites/winter/city_preview.png",
	"res://sprites/maps/desert_preview.png":
		"res://sprites/winter/desert_preview.png",
	"res://sprites/modes/classic.png": "res://sprites/winter/classic.png",
	"res://sprites/modes/battle_royale.png":
		"res://sprites/winter/battle_royale.png",
	"res://sprites/lobby_bg.jpg": "res://sprites/winter/lobby_bg.jpg",
	"res://sprites/bush.png": "res://sprites/winter/bush.png",
	"res://sprites/plane_side.png": "res://sprites/winter/plane_side.png",
	"res://sprites/plane_top.png": "res://sprites/winter/plane_top.png",
	"res://sprites/hero_sheet.png":
		"res://sprites/winter/characters/hero_sheet.png",
	"res://sprites/player.png":
		"res://sprites/winter/characters/player.png",
	"res://sprites/entities/zombie/zombie.png":
		"res://sprites/winter/characters/menu_zombie.png",
}

const WINTER_HERO_SHEET: String = \
	"res://sprites/winter/characters/hero_sheet.png"
const WINTER_MENU_HERO: String = "res://sprites/winter/characters/player.png"
const WINTER_MENU_ZOMBIE: String = \
	"res://sprites/winter/characters/menu_zombie.png"
const CHRISTMAS_TREE: Texture2D = preload(
	"res://sprites/winter/christmas_tree.png")
const SNOWMAN: Texture2D = preload("res://sprites/winter/snowman.png")
const GIFT: Texture2D = preload("res://sprites/winter/gift.png")


static func is_active_on(month: int) -> bool:
	return month == 12 or month == 1


static func is_active() -> bool:
	if force_override >= 0:
		return force_override == 1
	var env_override: String = OS.get_environment("CUBISM_WINTER_EVENT")
	if env_override == "1":
		return true
	if env_override == "0":
		return false
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if "--winter-event" in args:
		return true
	if "--no-winter-event" in args:
		return false
	var today: Dictionary = Time.get_date_dict_from_system()
	return is_active_on(int(today.get("month", 0)))


static func winter_path(path: String) -> String:
	return str(TEXTURE_SWAPS.get(path, ""))


## Swap every TileMapLayer atlas under map_root to its winter twin.
## The TileSet is deep-duplicated first: the shared .tres must stay
## summer for the next scene / a non-winter session. Returns how many
## atlas sources were swapped.
static func apply_to_map(map_root: Node) -> int:
	var swapped: int = 0
	for node: Node in map_root.find_children("*", "TileMapLayer", true, false):
		var layer := node as TileMapLayer
		if layer == null or layer.tile_set == null:
			continue
		if layer.has_meta("winter_applied"):
			continue
		var winter_set: TileSet = layer.tile_set.duplicate(true) as TileSet
		var layer_swapped: int = 0
		for source_index: int in winter_set.get_source_count():
			var source_id: int = winter_set.get_source_id(source_index)
			var source := winter_set.get_source(source_id) \
				as TileSetAtlasSource
			if source == null or source.texture == null:
				continue
			var replacement: String = winter_path(
				source.texture.resource_path)
			if replacement.is_empty():
				continue
			var texture := load(replacement) as Texture2D
			if texture != null:
				source.texture = texture
				layer_swapped += 1
		if layer_swapped > 0:
			layer.tile_set = winter_set
			layer.set_meta("winter_applied", true)
			swapped += layer_swapped
	return swapped
