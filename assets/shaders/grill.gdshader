shader_type spatial;
// Hot grill: dark bars with glowing embers between them that flicker.

uniform vec4 bar_color : source_color = vec4(0.1, 0.09, 0.09, 1.0);
uniform vec4 ember_color : source_color = vec4(1.0, 0.3, 0.05, 1.0);

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// 1 in the gaps between bars, 0 on the metal.
	float gap = step(0.6, fract(world_pos.x * 4.0));
	float flicker = 0.75 + 0.25 * sin(TIME * 4.0 + world_pos.x * 9.0 + world_pos.z * 7.0);
	ALBEDO = mix(bar_color.rgb, ember_color.rgb * 0.3, gap);
	ROUGHNESS = mix(0.4, 1.0, gap);
	EMISSION = ember_color.rgb * (gap * 2.0 * flicker + 0.12);
}
