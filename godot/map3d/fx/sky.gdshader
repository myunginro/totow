// The far end of the table: parchment haze at the horizon, a pale painted sky above.
shader_type sky;

uniform vec3 horizon_col : source_color = vec3(0.93, 0.89, 0.80);
uniform vec3 zenith_col : source_color = vec3(0.82, 0.82, 0.78);
uniform sampler2D grain_tex : hint_default_white, repeat_enable, filter_linear_mipmap;

void sky() {
	float up = clamp(EYEDIR.y, 0.0, 1.0);
	vec3 col = mix(horizon_col, zenith_col, smoothstep(0.0, 0.45, up));
	vec2 uv = EYEDIR.xz / (abs(EYEDIR.y) + 0.25);
	float w = texture(grain_tex, uv * 0.13).g;
	col = mix(col, horizon_col * 1.06, smoothstep(0.52, 0.75, w) * smoothstep(0.01, 0.15, up) * 0.6);
	COLOR = col;
}
