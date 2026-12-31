// Painted water for one big sea plane or plain water meshes. With map_size set it dissolves into parchment,
// which carries on to the horizon.
shader_type spatial;
render_mode cull_back, specular_disabled;

#include "res://map3d/fx/paper.gdshaderinc"
#include "res://map3d/fx/light.gdshaderinc"
#include "res://map3d/fx/sea.gdshaderinc"
#include "res://map3d/fx/edge.gdshaderinc"

varying vec3 wpos;
varying float vfog;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vfog = fog_mode == 1 ? INSTANCE_CUSTOM.r : (fog_mode == 3 ? fog_value : 1.0);
}

void fragment() {
	vec2 p = wpos.xz;
	float fv = fog_mode == 2 ? fx_fog_tex(p) : vfog;
	float k = fx_edge(p);
	vec3 col = vec3(0.0);
	if (fv < 0.25) k = 1.0;
	if (k < 1.0) {
		col = fx_sea(p, TIME, true) * fx_cloud(p, TIME);
		if (fv < 0.75) col = fx_stale(col);
	}
	ALBEDO = col * (1.0 - k);
	EMISSION = k > 0.0 ? fx_edge_paper(p) * k : vec3(0.0);
}
