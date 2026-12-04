shader_type spatial;
// Animated sea. The mesh is a finely subdivided plane, and the vertex shader really moves it up
// and down with four crossing sine waves, so the surface is wavy and the sun glints follow the
// swell. The fragment shader tints by wave height and adds a faint lightening on the highest crests.

uniform vec4 deep_color : source_color = vec4(0.02, 0.25, 0.5, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.1, 0.55, 0.72, 1.0);
uniform float speed = 1.0;
// Wave height in world units; the whole map is only about 0.5 tall, so keep it small.
uniform float amplitude = 0.07;

varying vec2 world_xz;

// Four waves, each with its own direction, tightness and speed. Result is about -1..1.
float swell(vec2 p, float t) {
	float h = 0.0;
	h += 0.40 * sin(dot(p, vec2(0.9, 0.4)) * 2.1 + t * 1.3);
	h += 0.30 * sin(dot(p, vec2(-0.5, 0.85)) * 3.0 + t * 1.7);
	h += 0.20 * sin(dot(p, vec2(0.3, -0.95)) * 4.3 + t * 2.3);
	h += 0.10 * sin(dot(p, vec2(-0.9, -0.3)) * 6.1 + t * 2.9);
	return h;
}

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	VERTEX.y += swell(world_xz, TIME * speed) * amplitude;
}

void fragment() {
	float t = TIME * speed;
	float h = swell(world_xz, t);
	// Slope by finite differences, turned into a normal; steeper waves catch more light.
	float e = 0.04;
	float dx = (swell(world_xz + vec2(e, 0.0), t) - h) / e;
	float dz = (swell(world_xz + vec2(0.0, e), t) - h) / e;
	vec3 bent = normalize(vec3(-dx * amplitude * 2.0, 1.0, -dz * amplitude * 2.0));
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float foam = smoothstep(0.75, 1.0, h) * 0.06;
	ALBEDO = mix(deep_color.rgb, shallow_color.rgb, 0.5 + 0.5 * h) + vec3(foam);
	ALPHA = mix(0.88, 1.0, max(fresnel, foam));
	ROUGHNESS = 0.45;
	SPECULAR = 0.25;
}
