// Scribbled trees on the map: quads that turn to the eye. VERTEX = foot or middle, UV = picture, UV2 = corner.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_always, shadows_disabled, fog_disabled;
#include "res://map3d/ink/ink_wash.gdshaderinc"
#include "res://map3d/ink/ink_cells.gdshaderinc"
// red = ink, green = where the wash goes
uniform sampler2D art : filter_linear_mipmap_anisotropic, repeat_disable;
uniform float plan = 0.0;
uniform bool marking = false;      // while planning, the trees on marked ground draw in, so that its lines show
uniform ivec2 lit_region = ivec2(-1);
varying vec4 tone;
varying float seed;
varying float stale;
varying float bare;      // 1: on land without a ruler, left pale
void vertex() {
	float s = length(MODEL_MATRIX[0].xyz);
	vec2 q = INSTANCE_CUSTOM.xy;
	vec2 fog = cell_fog(q);
	stale = 1.0 - fog.y;
	vec3 ln = line_dist(MODEL_MATRIX[3].xz);
	if (fog.x < 0.55 || (cell_ids(cell_of(q)).a & 4) != 0 || min(ln.r, min(ln.g, ln.b)) < 0.045) s = 0.0;
	s *= 1.0 - smoothstep(0.0, 0.9, plan);
	float draw_in = marking && cell_mark(cell_of(q)) > 0 ? 0.5 : (cell_ids(cell_of(q)).r == lit_region.y ? 0.75 : 1.0);
	s *= draw_in;
	seed = fract(MODEL_MATRIX[3].x * 7.13 + MODEL_MATRIX[3].z * 3.71);
	vec3 w = (MODEL_MATRIX * vec4(VERTEX * draw_in, 1.0)).xyz;
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = normalize(mix(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[1].xyz, 0.55));
	float flip = seed > 0.5 ? -1.0 : 1.0;
	w += (right * UV2.x * flip + up * UV2.y) * s;
	w += INV_VIEW_MATRIX[2].xyz * 0.035;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
	tone = COLOR;
	bare = cell_tint(cell_of(q)).a > 0.0 ? 0.0 : 1.0;
	tone.rgb = mix(tone.rgb, mix(vec3(1.0), tone.rgb, UNRULED), bare);
}
void fragment() {
	vec2 a = pow(texture(art, UV).rg, vec2(0.55));      // so that thin lines hold when the tree is small
	float n = textureLod(grain_tex, UV * 0.35 + seed, 0.0).g;
	float ink_ = smoothstep(0.25, 0.7, a.r);
	float fill = max(a.g, a.r);
	float al = smoothstep(0.3, 0.6, max(ink_, fill));
	vec3 p = ink_sat(tone.rgb);
	float low = smoothstep(0.3, 0.8, UV2.y < 0.0 ? 1.0 : 0.35);
	vec3 c = PAPER * mix(vec3(1.0), p, clamp(0.55 + (n - 0.5) * 2.2, 0.05, 1.0));
	c *= mix(vec3(1.0), vec3(0.80, 0.82, 0.88), low * 0.6 * tone.a);
	c = mix(c, vec3(dot(c, vec3(0.33))) * 0.7 + 0.24, stale * 0.6);
	c = mix(c, INK, ink_ * mix(0.9, 0.50, bare));
	if (al < 0.25) discard;
	ALBEDO = pow(c, vec3(2.2));
	ALPHA = al;
}
