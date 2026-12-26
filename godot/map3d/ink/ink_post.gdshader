// Pen outlines over the finished picture, from depth: 1/z is linear across any flat face, so its second difference
// is zero on planes and jumps at silhouettes and creases. Also wobbles the pen, misregisters the wash and adds paper.
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

#include "res://map3d/ink/ink_wash.gdshaderinc"

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform float strength : hint_range(0.0, 1.0) = 0.82;
uniform float far_strength = 0.62;  // how dark the lines still are in the distance; they keep their width
uniform float paper_amount : hint_range(0.0, 1.0) = 0.5;

void vertex() {
	POSITION = vec4(VERTEX.xy, 0.0, 1.0);
}

float inv_z(vec2 uv, mat4 ip) {
	float d = textureLod(depth_tex, uv, 0.0).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 v = ip * vec4(vec3(uv, d) * 2.0 - 1.0, 1.0);
#else
	vec4 v = ip * vec4(uv * 2.0 - 1.0, d, 1.0);
#endif
	return -v.w / v.z;
}

// how much of a line passes through this point: r = reach of the pen
float line_at(vec2 uv, vec2 r, mat4 ip) {
	float c = inv_z(uv, ip);
	float e = 0.0;
	for (int i = 0; i < 4; i++) {
		vec2 o = i == 0 ? vec2(1.0, 0.0) : (i == 1 ? vec2(0.0, 1.0) : (i == 2 ? vec2(0.7, 0.7) : vec2(0.7, -0.7)));
		float a = inv_z(uv + o * r, ip);
		float b = inv_z(uv - o * r, ip);
		float d = 2.0 * c - a - b;
		e = max(e, max(-d / max(max(a, b), 1e-4), d / max(c, 1e-4) * 0.8));    // the farther side of a break takes most of the line
	}
	return smoothstep(CREASE, CREASE * 3.0, e);
}

void fragment() {
	float dpr = VIEWPORT_SIZE.y / 900.0;
	vec2 px = dpr / VIEWPORT_SIZE;
	vec2 at = SCREEN_UV * VIEWPORT_SIZE / dpr;
	// the hand wavers slowly: only broad noise, or neighbouring pixels jump apart and the line turns to crumbs
	vec2 wob = vec2(textureLod(grain_tex, at / 700.0, 0.0).g, textureLod(grain_tex, at / 700.0 + 0.5, 0.0).g) - 0.5;
	vec2 uv = SCREEN_UV + wob * 3.0 * px;
	float vary = textureLod(grain_tex, at / 330.0 + 0.2, 0.0).g;
	vec2 r = px * OUTLINE * 0.5 * mix(0.55, 1.7, smoothstep(0.35, 0.65, vary));                 // drawn on both sides of a break
	// four samples inside the pixel smooth the line's edge
	vec2 q = 0.5 / VIEWPORT_SIZE;
	float k = 0.25 * (line_at(uv + q * vec2(0.5, 1.0), r, INV_PROJECTION_MATRIX) + line_at(uv + q * vec2(-1.0, 0.5), r, INV_PROJECTION_MATRIX)
		+ line_at(uv + q * vec2(-0.5, -1.0), r, INV_PROJECTION_MATRIX) + line_at(uv + q * vec2(1.0, -0.5), r, INV_PROJECTION_MATRIX));
	float z = 1.0 / max(inv_z(uv, INV_PROJECTION_MATRIX), 1e-3);
	k *= mix(1.0, smoothstep(0.34, 0.46, textureLod(grain_tex, at / 210.0 + 0.6, 0.0).r + (vary - 0.5) * 0.5), GAPS);
	k *= strength;
	k *= mix(1.0, far_strength, smoothstep(2.2, 9.0, z));       // far off, small things must not clot into black
	vec3 col = textureLod(screen_tex, SCREEN_UV + (wob * 2.6 + vec2(0.5, 0.35)) * px, 0.0).rgb;
	col = pow(col, vec3(1.0 / 2.2));
	col = mix(col, INK, k);
	float tooth = textureLod(grain_tex, at / 150.0, 0.0).r - 0.5;
	float stain = textureLod(grain_tex, at / 1500.0, 0.0).g - 0.5;
	col *= 1.0 + (tooth * 0.15 + stain * 0.09) * paper_amount;
	ALBEDO = pow(col, vec3(2.2));
}
