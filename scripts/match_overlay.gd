extends Node2D
class_name MatchOverlay

var zone_center: Vector2 = Vector2.ZERO
var zone_radius: float = 1200.0
var zone_enabled: bool = false
var danger_alpha: float = 0.0


func configure(center: Vector2, radius: float, enabled: bool) -> void:
	# Called every frame while the zone shrinks; the ring moves
	# ~7 px/s, so redraw only on a visible (>=1 px) change instead
	# of rebuilding two 96-segment arcs 60 times a second.
	var new_radius := maxf(radius, 64.0)
	if enabled == zone_enabled and center.is_equal_approx(zone_center) \
			and absf(new_radius - zone_radius) < 1.0:
		return
	zone_center = center
	zone_radius = new_radius
	zone_enabled = enabled
	queue_redraw()


func _draw() -> void:
	if not zone_enabled:
		return
	# The ring stays readable above the tilemap without hiding the arena.
	draw_arc(zone_center, zone_radius, 0.0, TAU, 96, Color(0.341, 0.859, 0.878, 0.9), 8.0)
	draw_arc(zone_center, zone_radius + 7.0, 0.0, TAU, 96, Color(0.078, 0.267, 0.353, 0.45), 3.0)
	if danger_alpha > 0.01:
		draw_circle(zone_center, zone_radius, Color(0.173, 0.573, 0.698, danger_alpha))
