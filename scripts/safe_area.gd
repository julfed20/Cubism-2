class_name SafeArea
extends RefCounted
## Display safe-area insets (notch / punch-hole camera / rounded corners)
## for full-screen menu scenes. The HUD already inset itself, but menu
## screens did not: in landscape the camera cutout sits on the left or
## right edge, exactly where Back buttons and edge labels live, so they
## ended up under the notch on modern phones. Desktop/web report a
## full-window safe area, so insets stay zero there.

const BLEED_CHILDREN: Array[String] = ["Background", "Shade"]


## Window-pixel safe rect -> viewport-unit insets (left, top, right,
## bottom), capped at 25% per side so a bogus safe rect can never
## crush the layout.
static func compute_insets(safe_rect: Rect2i, window_size: Vector2i,
		viewport_size: Vector2) -> Vector4:
	if window_size.x <= 0 or window_size.y <= 0 or viewport_size.x <= 0.0 \
			or viewport_size.y <= 0.0 or safe_rect.size.x <= 0 or safe_rect.size.y <= 0:
		return Vector4.ZERO
	var scale := Vector2(viewport_size.x / float(window_size.x),
		viewport_size.y / float(window_size.y))
	var left: float = clampf(float(safe_rect.position.x) * scale.x, 0.0, viewport_size.x * 0.25)
	var top: float = clampf(float(safe_rect.position.y) * scale.y, 0.0, viewport_size.y * 0.25)
	var right: float = clampf(float(window_size.x - safe_rect.end.x) * scale.x,
		0.0, viewport_size.x * 0.25)
	var bottom: float = clampf(float(window_size.y - safe_rect.end.y) * scale.y,
		0.0, viewport_size.y * 0.25)
	return Vector4(left, top, right, bottom)


static func current_insets(root: Control) -> Vector4:
	# Notches live on phones/tablets. Desktop window managers can
	# report a safe area smaller than the window (multi-monitor,
	# Xvfb: a 426-unit phantom right inset crushed LevelSelect's
	# card grid off the left edge), so never inset there.
	if not (OS.has_feature("android") or OS.has_feature("ios")):
		return Vector4.ZERO
	return compute_insets(DisplayServer.get_display_safe_area(),
		DisplayServer.window_get_size(), root.get_viewport_rect().size)


## Inset a full-rect menu root into the safe area and keep it there
## across resizes (e.g. flipping the phone swaps the notch side).
## Background/Shade children counter-inset so artwork still bleeds
## to the physical screen edge.
static func apply_to(root: Control) -> void:
	apply_insets(root, current_insets(root))
	if not root.has_meta("safe_area_bound"):
		root.set_meta("safe_area_bound", true)
		# Viewport resize (phone flip swaps the notch side), not the
		# root's own resized: applying insets resizes the root, and
		# recomputing then would fight the values just applied.
		# Capture a WeakRef, not root itself: the viewport outlives
		# every menu scene, and a by-value capture of a freed root
		# makes the engine log "Lambda capture was freed" on the
		# next resize before any is_instance_valid check can run.
		var root_ref: WeakRef = weakref(root)
		root.get_viewport().size_changed.connect(func() -> void:
			var live_root: Control = root_ref.get_ref() as Control
			if live_root != null and live_root.is_inside_tree():
				apply_insets(live_root, current_insets(live_root)))


static func apply_insets(root: Control, insets: Vector4) -> void:
	root.anchor_left = 0.0
	root.anchor_top = 0.0
	root.anchor_right = 1.0
	root.anchor_bottom = 1.0
	root.offset_left = insets.x
	root.offset_top = insets.y
	root.offset_right = -insets.z
	root.offset_bottom = -insets.w
	for child: Node in root.get_children():
		if child is Control and BLEED_CHILDREN.has(child.name):
			var bleed := child as Control
			bleed.offset_left = -insets.x
			bleed.offset_top = -insets.y
			bleed.offset_right = insets.z
			bleed.offset_bottom = insets.w
