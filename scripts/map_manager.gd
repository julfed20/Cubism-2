extends Node

const MAP_NAMES: Array[String] = ["Island", "City", "Desert"]

var maps: Array[PackedScene] = [
	preload("res://scenes/maps/Island.tscn"),
	preload("res://scenes/maps/City.tscn"),
	preload("res://scenes/maps/Desert.tscn"),
]


func name_for_index(i: int) -> String:
	return MAP_NAMES[clampi(i, 0, MAP_NAMES.size() - 1)]


func index_for_name(map_name: String) -> int:
	return maxi(MAP_NAMES.find(map_name), 0)


func normalize_name(map_name: String) -> String:
	return map_name if map_name in MAP_NAMES else MAP_NAMES[0]

func get_map_by_index(i: int) -> PackedScene:
	if i < 0 or i >= maps.size():
		return null
	return maps[i]

func get_random_map() -> PackedScene:
	if maps.is_empty():
		return null
	return maps[randi_range(0, maps.size() - 1)]
