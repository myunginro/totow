// Props and structures: matte painted wood and card, same grain, light and fog as the ground.
shader_type spatial;
render_mode cull_back, specular_disabled;

#include "res://map3d/fx/paper.gdshaderinc"
#include "res://map3d/fx/light.gdshaderinc"
#include "res://map3d/fx/edge.gdshaderinc"

uniform vec4 albedo = vec4(1.0);           // multiplied with vertex / instance colour
uniform sampler2D albedo_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 wash_tint = vec3(0.0);        // owner tint for banners and roofs
uniform float wash_strength : hint_range(0.0, 1.0) = 0.0;
uniform float base_shade : hint_range(0.0, 1.0) = 0.22;   // darkening near the foot, to ground the piece
uniform float base_height = 0.08;

varying vec3 wpos;
varying float vfog;
varying float vfoot;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vfog = fog_mode == 1 ? INSTANCE_CUSTOM.r : (fog_mode == 3 ? fog_value : 1.0);
	vfoot = VERTEX.y;
}

void fragment() {
	float fv = fog_mode == 2 ? fx_fog_tex(wpos.xz) : vfog;
	if (fv < 0.25) discard;                // never give away what is out there
	if (fx_edge(wpos.xz) > 0.4) discard;
	vec4 base = albedo * COLOR * texture(albedo_tex, UV);
	vec3 col = mix(base.rgb, wash_tint, wash_strength);
	vec3 paint = fx_watercolour(col, wpos.xz + wpos.yy * 0.7);
	col = mix(col, paint, 0.7);
	col *= 1.0 - base_shade * (1.0 - smoothstep(0.0, base_height, vfoot));
	col *= fx_cloud(wpos.xz, TIME);
	if (fv < 0.75) col = fx_stale(col);
	ALBEDO = col;
}
