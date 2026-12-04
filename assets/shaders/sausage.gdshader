shader_type spatial;
// A sausage half shows BOTH cooked sides at once: the side facing up gets top_color and the side
// facing down gets bottom_color, blended on the flanks. From the game camera you see the top
// plus the lower flank, so a half cooked underneath shows a brown band before you roll it over.

uniform vec4 top_color : source_color = vec4(0.95, 0.6, 0.6, 1.0);
uniform vec4 bottom_color : source_color = vec4(0.95, 0.6, 0.6, 1.0);

void fragment() {
	vec3 world_normal = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float up = smoothstep(0.7, 0.8, world_normal.y);
	ALBEDO = mix(bottom_color.rgb, top_color.rgb, up);
	ROUGHNESS = 0.35;
	CLEARCOAT = 0.6;
	CLEARCOAT_ROUGHNESS = 0.15;
}
