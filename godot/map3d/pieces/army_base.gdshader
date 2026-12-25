// The base under an army. UV.x = 0 at the rim .. 1 where the band in the nation's colour ends, 1 inside.
// UV.y = how far below the rim, on the side: under the painted edge it is bare earth.
// Far off, where the men are too small to see, the whole base takes the nation's colour.
shader_type spatial;
render_mode cull_back, specular_disabled, ambient_light_disabled, fog_disabled;

#include "res://map3d/ink/ink_wash.gdshaderinc"

uniform vec3 nation = vec3(0.6, 0.2, 0.2);
uniform float far = 0.0;

varying vec3 wpos;
varying vec3 pig;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float n = textureLod(grain_tex, wpos.xz * 1.1, 0.0).g;
	float f = textureLod(grain_tex, wpos.xz * 5.0, 0.0).r;
	vec3 turf = mix(vec3(0.80, 0.76, 0.56), vec3(0.67, 0.68, 0.43), smoothstep(0.35, 0.65, n));
	turf = mix(turf, vec3(0.68, 0.55, 0.40), smoothstep(0.58, 0.72, f) * 0.6);
	float aa = max(fwidth(UV.x), 1e-4);
	float band = 1.0 - smoothstep(0.94 - aa, 0.94 + aa, UV.x);
	vec3 c = mix(turf, mix(nation, vec3(1.0), 0.08), max(band, far * 0.85));
	// a finer pen line where the band ends; it fades before it would clot
	float line = 1.0 - smoothstep(0.0, aa * 1.2, abs(UV.x - 0.94));
	c = mix(c, INK, line * 0.7 * (1.0 - smoothstep(0.25, 0.6, aa)));
	ALBEDO = vec3(1.0);
	c = mix(c, vec3(0.62, 0.54, 0.43), smoothstep(0.018, 0.022, UV.y));
	pig = c;
}

void light() {
	float t = smoothstep(-0.55, 0.95, dot(NORMAL, LIGHT)) * mix(0.42, 1.0, ATTENUATION);
	DIFFUSE_LIGHT += ink_lin(ink_wash(pig, t, wpos.xz * 0.21, 0.85));
}
