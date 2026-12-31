// WW1 miniature squad and base: vertex-coloured (sRGB), soft wrapped light. Same march convention as army_body:
// UV.x = bob phase (< 0: does not move), UV.y = leg swing weight (1 at the foot), UV2.x = which leg (-1 / +1).
// UV2.y = metalness (0 cloth .. 1 steel / brass): adds a cheap painted-metal highlight.
shader_type spatial;
render_mode specular_schlick_ggx;

uniform float march = 0.0;

varying float metal;

void vertex() {
	metal = UV2.y;
	if (UV.x >= 0.0) {
		float t = TIME * 10.0 + UV.x * 6.2831;
		VERTEX.y += abs(sin(t)) * 0.012 * march;
		VERTEX.z += UV2.x * UV.y * sin(t) * 0.018 * march;
	}
}

void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	ALBEDO = c;
	ROUGHNESS = 1.0;
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	// rim: a thin cool edge on upper surfaces, to lift the figure off the map
	vec3 up = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	float rim = pow(1.0 - facing, 3.0) * clamp(dot(NORMAL, up) * 0.7 + 0.5, 0.0, 1.0);
	// painted highlight on metal, fixed to the viewer so it reads from any side
	float glint = pow(max(dot(NORMAL, normalize(vec3(-0.35, 0.55, 0.75))), 0.0), 14.0) * metal;
	EMISSION = c * 0.24 + (c * 0.5 + vec3(0.025, 0.028, 0.032)) * rim * 0.7 + (c * 1.6 + vec3(0.06)) * glint;
}

void light() {
	float w = 0.45;
	float d = clamp((dot(NORMAL, LIGHT) + w) / (1.0 + w), 0.0, 1.0);
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI;
}
