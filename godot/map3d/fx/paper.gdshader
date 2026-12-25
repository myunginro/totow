// The bare sheet under and around the map, out to the horizon.
shader_type spatial;
render_mode unshaded, cull_back;

#include "res://map3d/fx/paper.gdshaderinc"
#include "res://map3d/fx/edge.gdshaderinc"

varying vec3 wpos;

void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() { ALBEDO = fx_edge_paper(wpos.xz); }
