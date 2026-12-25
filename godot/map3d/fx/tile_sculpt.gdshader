// Sculpted hex pieces (map3d/tiles/hex_piece.gd). Same instance conventions as tile.gdshader:
// vertex COLOR = albedo (sRGB), INSTANCE_CUSTOM = (fog / 2, owner r, g, b); MultiMesh.use_colors ON, all white.
// Unlike tile.gdshader it keeps the painted colours on every face: no earth walls, hatching or contour lines.
shader_type spatial;
render_mode cull_back, specular_disabled;

#include "res://map3d/fx/paper.gdshaderinc"
#include "res://map3d/fx/light.gdshaderinc"
#include "res://map3d/fx/edge.gdshaderinc"

uniform float owner_strength : hint_range(0.0, 1.0) = 0.5;
uniform bool flatten_unexplored = true;
uniform float flat_y = 0.02;
uniform float exposure = 1.04;           // Lighting.apply leaves lit ground a little under its painted colour
uniform float brush_amount = 0.25;       // dabs of lighter and darker pigment, fixed to the world

varying vec3 wpos;
varying flat float vfog;
varying flat vec3 vtint;
varying float vcloud;

void vertex() {
	vtint = INSTANCE_CUSTOM.gba;
	if (fog_mode == 1) {
		vfog = INSTANCE_CUSTOM.r;
	} else if (fog_mode == 2) {
		vfog = textureLod(fog_tex, (MODEL_MATRIX[3].xz - fog_origin) / fog_size, 0.0).r;
	} else {
		vfog = fog_mode == 3 ? fog_value : 1.0;
	}
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float sink = vfog < 0.25 && flatten_unexplored ? 1.0 : smoothstep(0.05, 0.75, fx_edge(w.xz));
	if (sink > 0.0 && w.y > flat_y) {
		VERTEX.y -= (w.y - flat_y) * sink / max(length(MODEL_MATRIX[1].xyz), 0.001);
		w.y = mix(w.y, flat_y, sink);
	}
	wpos = w;
	float a = textureLod(grain_tex, w.xz * 0.028 + TIME * vec2(0.0045, 0.0021), 0.0).g;
	float b = textureLod(grain_tex, w.xz * 0.064 - TIME * vec2(0.0032, 0.0047) + vec2(0.4), 0.0).g;
	vcloud = 1.0 - cloud_amount * smoothstep(0.50, 0.68, a * 0.65 + b * 0.35);
}

void fragment() {
	float k = vfog < 0.25 ? 1.0 : fx_edge(wpos.xz);
	vec3 lit = vec3(0.0);
	if (k < 1.0) {
		// height is folded into the lookup so upright faces are dabbed too, not streaked
		vec2 at = wpos.xz + vec2(wpos.y * 0.7, -wpos.y * 1.3);
		float dab = fx_grain(at * 2.3).g - 0.5;
		float fleck = fx_grain(at * 5.5 + vec2(0.37, 0.11)).g - 0.5;
		float fine = fx_grain(at * 2.6).r - 0.5;
		float broad = fx_grain(wpos.xz * 0.23).g - 0.5;
		vec3 col = COLOR.rgb;
		col *= 1.0 + (dab * 0.55 + fleck * 0.75) * brush_amount + fine * grain_amount * 1.6 + broad * 0.20;
		// pigment runs warm where it is thin and cool where it pools
		col *= vec3(1.0) + vec3(0.10, 0.02, -0.10) * clamp(dab - fleck * 0.6, -0.5, 0.5);
		col = mix(col, paper_col, clamp(broad * 1.5 + dab, 0.0, 1.0) * wash_amount * 0.7);
		if (dot(vtint, vec3(1.0)) > 0.01) {
			vec3 glaze = vtint * (0.55 + 0.75 * dot(col, vec3(0.30, 0.55, 0.15)));
			col = mix(col, glaze, owner_strength * 0.8);
		}
		col *= exposure * vcloud;
		if (vfog < 0.75) col = fx_stale(col);
		lit = col;
	}
	ALBEDO = lit * (1.0 - k);
	EMISSION = k > 0.0 ? fx_edge_paper(wpos.xz) * k : vec3(0.0);
}
