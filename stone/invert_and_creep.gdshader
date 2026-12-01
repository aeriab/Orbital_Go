shader_type canvas_item;

uniform float converted : hint_range(0.0, 1.0) = 0.0;
uniform float gradient_width : hint_range(0.01, 1.0) = 0.6;
uniform float circle_radius : hint_range(0.05, 0.5) = 0.5;

uniform float col_strength : hint_range(0.0, 1.0) = 0.5;
uniform float rad_strength : hint_range(0.0, 1.0) = 0.5;

// Set by the script: true for black (P1) stones, false for white (P2) stones
uniform bool invert = false;

void fragment() {
	// 0 at center, 1 at the circle's edge
	float r = distance(UV, vec2(0.5)) / circle_radius;

	// Front moves from the edge to past the center as converted goes 0 -> 1
	float front = 1.0 - (converted * (1.0 + gradient_width)) * rad_strength;

	// 0 at the front (lightest), ramping to 1 toward the outside (darkest)
	float amount = smoothstep(front, front + gradient_width, r) * col_strength;

	// Darken the white circle from the outside in
	vec3 col = mix(COLOR.rgb, vec3(0.0), amount);

	// Only invert for black stones
	if (invert) {
		col = vec3(1.0) - col;
	}

	COLOR = vec4(col, COLOR.a);
}