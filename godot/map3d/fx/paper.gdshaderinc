// Shared field-manual look: paper grain, watercolour wash, cloud shadows, fog of war and a soft light().
// Colours here are sRGB (what you see on screen); shaders write them straight to ALBEDO.

// r = fine grain, g = broad wash blots (a seamless noise texture from materials.gd; flat grey if unset)
uniform sampler2D grain_tex : hint_default_white, repeat_enable, filter_linear_mipmap;
uniform vec3 paper_col = vec3(0.955, 0.945, 0.915);
uniform vec3 ink_col = vec3(0.17, 0.15, 0.13);
uniform float grain_amount : hint_range(0.0, 0.3) = 0.09;
uniform float wash_amount : hint_range(0.0, 0.4) = 0.13;
uniform float cloud_amount : hint_range(0.0, 0.4) = 0.11;

// 0 = everything in sight, 1 = INSTANCE_CUSTOM.r (MultiMesh), 2 = world-space fog texture, 3 = fog_value
uniform int fog_mode = 1;
uniform float fog_value : hint_range(0.0, 1.0) = 1.0;
uniform sampler2D fog_tex : hint_default_white, filter_nearest, repeat_disable;
uniform vec2 fog_origin = vec2(0.0);       // world xz of the texture's corner
uniform vec2 fog_size = vec2(1.0);         // world size it covers

vec2 fx_grain(vec2 uv) {
	// an unset sampler reads white; treat that as neutral
	vec2 g = texture(grain_tex, uv).rg;
	return mix(g, vec2(0.5), step(vec2(0.999), g));
}

float fx_fog_tex(vec2 xz) { return texture(fog_tex, (xz - fog_origin) / fog_size).r; }

// blank paper, as used for unexplored land
vec3 fx_blank(vec2 xz) {
	float fine = fx_grain(xz * 0.55).r;
	float broad = fx_grain(xz * 0.045 + vec2(0.31, 0.67)).g;
	return paper_col * (1.0 + (fine - 0.5) * 0.12 + (broad - 0.5) * 0.09);
}

// uneven pigment and grain over a flat colour
vec3 fx_watercolour(vec3 col, vec2 xz) {
	float fine = fx_grain(xz * 0.9).r;
	float broad = fx_grain(xz * 0.11).g;
	float pool = fx_grain(xz * 0.37 + vec2(0.5, 0.2)).g;
	float w = (broad - 0.5) * 1.4 + (pool - 0.5) * 0.8;
	// where pigment thins the paper shows through, where it pools it deepens
	col = mix(col, paper_col, clamp(w, 0.0, 1.0) * wash_amount * 2.0);
	col *= 1.0 - clamp(-w, 0.0, 1.0) * wash_amount;
	return col * (1.0 + (fine - 0.5) * grain_amount * 2.0);
}

// slow soft cloud shadows; multiply the lit colour by this
float fx_cloud(vec2 xz, float t) {
	float a = fx_grain(xz * 0.028 + t * vec2(0.0045, 0.0021)).g;
	float b = fx_grain(xz * 0.064 - t * vec2(0.0032, 0.0047) + vec2(0.4)).g;
	return 1.0 - cloud_amount * smoothstep(0.50, 0.68, a * 0.65 + b * 0.35);
}

// explored but out of sight: greyed, like an old pencilled survey
vec3 fx_stale(vec3 col) {
	float g = dot(col, vec3(0.30, 0.55, 0.15));
	return mix(vec3(g), col, 0.18) * 0.66 + vec3(0.19, 0.18, 0.165);
}
