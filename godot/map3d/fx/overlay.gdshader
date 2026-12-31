// Screen-space finish: paper fibre and a soft vignette, multiplied over the 3D view.
shader_type canvas_item;
render_mode blend_mul, unshaded;

uniform sampler2D grain_tex : hint_default_white, repeat_enable, filter_linear;
uniform float fibre : hint_range(0.0, 0.2) = 0.055;
uniform float vignette : hint_range(0.0, 0.6) = 0.22;

void fragment() {
	vec2 px = FRAGCOORD.xy;
	float g = texture(grain_tex, px / 340.0).r;
	float g2 = texture(grain_tex, px / vec2(1400.0, 260.0)).r;
	float k = 1.0 - fibre * (clamp(0.65 - g, 0.0, 0.4) * 2.0 + clamp(0.6 - g2, 0.0, 0.4));
	vec2 c = UV - 0.5;
	float v = smoothstep(0.38, 0.78, length(c * vec2(1.0, 0.85)));
	COLOR = vec4(mix(vec3(k), vec3(0.62, 0.53, 0.40), v * vignette), 1.0);
}
