// A pen line of even width along an edge drawn as a ribbon: both sides of the ribbon lie on the edge, and are moved
// apart here, on the screen. NORMAL = the way the edge runs, UV.x = side (-1 / +1).
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

#include "res://map3d/ink/ink_wash.gdshaderinc"

uniform float width = 0.9;        // times OUTLINE; ink_post adds a trace of its own on the same edge

void vertex() {
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 w = MODELVIEW_MATRIX * vec4(VERTEX + NORMAL * 0.01, 1.0);
	v.xyz *= 1.0 - 0.012 / max(length(v.xyz), 0.1);        // just in front of the edge it marks
	vec4 a = PROJECTION_MATRIX * v;
	vec4 b = PROJECTION_MATRIX * w;
	vec2 run = (b.xy / b.w - a.xy / a.w) * VIEWPORT_SIZE;
	vec2 side = length(run) > 1e-5 ? normalize(vec2(-run.y, run.x)) : vec2(0.0, 1.0);
	a.xy += side * UV.x * EDGEW * min(1.0, 3.4 / length(v.xyz)) * width * VIEWPORT_SIZE.y / 900.0 / VIEWPORT_SIZE * a.w;
	POSITION = a;
}

void fragment() {
	ALBEDO = ink_lin(mix(INK, PAPER, 0.12));
}
