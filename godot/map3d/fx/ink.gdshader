// Flat vertex-coloured line work (territory borders, roads) that fades out with the edge of the sheet.
shader_type spatial;
render_mode unshaded, cull_back, blend_mix, depth_draw_never;

#include "res://map3d/fx/paper.gdshaderinc"
#include "res://map3d/fx/edge.gdshaderinc"

varying vec3 wpos;

void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a * (1.0 - smoothstep(0.0, 0.5, fx_edge(wpos.xz)));
}
