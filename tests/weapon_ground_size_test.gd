extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (autoloads required)
# Regression: dropped weapons used to share one ground scale of 2.0,
# so the SMG (50x25 art) lay ~96 px wide on the ground — bigger than
# the ~50x63 px hero — and the rifle/shotgun were ~76 px sticks.
# Ground loot must stay shorter than the hero is tall, readable, and
# in logical size order pistol < SMG < shotgun < rifle.

var failures: int = 0

const HERO_HEIGHT: float = 63.4  # 96 px frame at 0.66 sprite scale


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	var arena := Node2D.new()
	root.add_child(arena)
	current_scene = arena

	var visible_widths: Dictionary = {}
	for item_id in ["pistol", "smg", "shotgun", "rifle"]:
		var pickup: GamePickup = load("res://scenes/objects/Pickup.tscn") \
				.instantiate() as GamePickup
		pickup.item_id = item_id
		pickup.flying = false
		arena.add_child(pickup)
		var sprite := pickup.get_node("Sprite2D") as Sprite2D
		_check(sprite.texture != null, "%s ground pickup has no texture" % item_id)
		if sprite.texture == null:
			continue
		var base_scale: float = GamePickup.weapon_ground_scale(item_id)
		_check(absf(sprite.scale.x - base_scale) < 0.001,
				"%s ground scale %f is not the tuned %f"
				% [item_id, sprite.scale.x, base_scale])
		var used: Rect2i = sprite.texture.get_image().get_used_rect()
		var visible := Vector2(used.size) * base_scale
		visible_widths[item_id] = visible.x
		_check(visible.x >= 30.0,
				"%s on the ground is only %.1f px wide, unreadable"
				% [item_id, visible.x])
		_check(visible.x <= HERO_HEIGHT,
				"%s on the ground is %.1f px wide, longer than the hero is tall (%.1f)"
				% [item_id, visible.x, HERO_HEIGHT])
		_check(visible.y <= 30.0,
				"%s on the ground is %.1f px tall, too bulky" % [item_id, visible.y])
		pickup.queue_free()

	if visible_widths.size() == 4:
		_check(visible_widths["pistol"] < visible_widths["smg"],
				"ground pistol is not smaller than the SMG")
		_check(visible_widths["smg"] < visible_widths["shotgun"],
				"ground SMG is not smaller than the shotgun")
		_check(visible_widths["shotgun"] < visible_widths["rifle"],
				"ground shotgun is not smaller than the rifle")

	print("Weapon ground size regression failures: %d" % failures)
	quit(1 if failures > 0 else 0)
