shader_type canvas_item;
// Tutorial spotlight dim (owner 2026-12-24: the bright cut-out
// around the hero was a sharp square window, not a spotlight).
// One fullscreen quad: alpha is the full dim everywhere except
// inside two elliptical holes, feathering from bright at the hole
// edge to full dim FEATHER px outside it. Taking the minimum of
// the two holes means overlapping spotlights never bite a dim
// patch out of each other, and a hole half off-screen just clips
// naturally. A handful of ALU ops per pixel, only while a lesson
// is on screen -- the menu never pays for it.

uniform vec4 dim_color : source_color = vec4(0.01, 0.02, 0.05, 0.74);
uniform vec2 hole1_center = vec2(0.0);
uniform vec2 hole1_radii = vec2(0.0);
uniform vec2 hole2_center = vec2(0.0);
uniform vec2 hole2_radii = vec2(0.0);
uniform float feather = 30.0;

varying vec2 local_pos;

void vertex() {
	local_pos = VERTEX;
}

float hole_alpha(vec2 pos, vec2 center, vec2 radii) {
	if (radii.x <= 0.5 || radii.y <= 0.5) {
		return dim_color.a;
	}
	vec2 q = (pos - center) / radii;
	// Approximate signed distance outside the ellipse, in px.
	float px = (length(q) - 1.0) * min(radii.x, radii.y);
	return dim_color.a * smoothstep(0.0, feather, px);
}

void fragment() {
	float alpha = dim_color.a;
	alpha = min(alpha, hole_alpha(local_pos, hole1_center, hole1_radii));
	alpha = min(alpha, hole_alpha(local_pos, hole2_center, hole2_radii));
	COLOR = vec4(dim_color.rgb, alpha);
}
