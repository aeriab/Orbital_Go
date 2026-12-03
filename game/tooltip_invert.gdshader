shader_type canvas_item;

uniform bool invert = false;

void fragment() {
	// COLOR already holds the texture color multiplied by the vertex color
	if (invert) {
		COLOR.rgb = vec3(1.0) - COLOR.rgb;
	}
}