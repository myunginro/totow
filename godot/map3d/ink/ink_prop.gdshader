// Trees, rocks, pieces: vertex colour (sRGB) as pigment. Foliage: vertex alpha 0 = trunk, else the crown's light and
// shade, which the instance colour tints.
// March convention as army_body.gdshader: UV.x bob phase, UV.y leg swing, UV2.x leg side.
shader_type spatial;
render_mode cull_back, specular_disabled, ambient_light_disabled, fog_disabled;

#include "res://map3d/ink/ink_wash.gdshaderinc"
#include "res://map3d/ink/ink_cells.gdshaderinc"

uniform float on_map = 0.0;        // 1: INSTANCE_CUSTOM.xy = hex-space position; hidden in unexplored land, on roads and cleared hexes

uniform float plan = 0.0;          // on_map: trees shrink away as the map turns into a plan
uniform float sink = 0.0;          // buildings, whose vertices are in map space, go down into the ground
uniform float march = 0.0;
uniform float foliage = 0.0;       // 1: ragged leafy outline and scribbled shade
uniform float mute : hint_range(0.0, 1.0) = 0.0;    // pull strong colours toward a watercolour range
uniform float body : hint_range(0.0, 1.0) = 0.0;    // 1: strong pigment (pieces), 0: thin wash
uniform float ragged = 0.0;        // 1: eat into the outline
uniform float lift : hint_range(0.0, 1.0) = 0.0;    // lighten dark pigment, so ink stays the darkest thing

varying float stale;
varying vec4 clip;
varying flat vec2 anchor;
varying flat float seed;
varying vec3 wpos;
varying vec3 pig;
varying vec2 hp;
varying float dpr;

void vertex() {
	if (foliage < 0.5 && UV.x >= 0.0 && march > 0.0) {
		float t = TIME * 10.0 + UV.x * 6.2831;
		VERTEX.y += abs(sin(t)) * 0.012 * march;
		VERTEX.z += UV2.x * UV.y * sin(t) * 0.018 * march;
	}
	stale = 0.0;
	if (on_map > 0.5) {
		vec2 q = INSTANCE_CUSTOM.xy;
		vec2 fog = cell_fog(q);
		stale = 1.0 - fog.y;
		vec3 ln = line_dist(MODEL_MATRIX[3].xz);
		if (fog.x < 0.55 || (cell_ids(cell_of(q)).a & 4) != 0 || min(ln.r, min(ln.g, ln.b)) < 0.045) VERTEX = vec3(0.0);
		VERTEX *= 1.0 - smoothstep(0.0, 0.9, plan);
	}
	VERTEX.y -= sink * 0.45;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec4 o = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0));
	anchor = o.xy / o.w;
	seed = fract(MODEL_MATRIX[3].x * 7.13 + MODEL_MATRIX[3].z * 3.71);
	clip = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(wpos, 1.0));
}

void fragment() {
	dpr = VIEWPORT_SIZE.y / 900.0;           // pen sizes are given for a 900-line picture
	hp = (clip.xy / clip.w - anchor) * 0.5 * VIEWPORT_SIZE / dpr + seed * 97.0;
	vec3 c = foliage > 0.5 && COLOR.a < 0.5 ? vec3(0.43, 0.35, 0.27) : COLOR.rgb;
	float g = dot(c, vec3(0.30, 0.55, 0.15));
	c = mix(c, mix(vec3(g), vec3(g) * vec3(1.05, 1.0, 0.9), 0.5), mute);
	c = mix(c, c * 0.62 + 0.30, lift);
	if (foliage > 0.5) {
		float leaf = texture(grain_tex, (wpos.xy + wpos.zy * vec2(1.0, 0.3)) * 2.6 + seed).r;
		float rim = 1.0 - abs(dot(normalize(NORMAL), VIEW));
		if (ragged > 0.5 && rim > 0.70 + (leaf - 0.35) * 0.75) discard;
		float scrib = smoothstep(0.55, 0.60, leaf);
		c = mix(c, INK, scrib * 0.22 * (1.0 - smoothstep(-0.1, 0.75, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y)));
		c *= 0.90 + 0.25 * seed;
	}
	pig = mix(c, vec3(dot(c, vec3(0.33))) * 0.7 + 0.24, stale * 0.6);
	ALBEDO = vec3(1.0);
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	float t = smoothstep(-0.55, 0.95, nl) * mix(0.42, 1.0, ATTENUATION);
	if (foliage > 0.5) t = 0.20 + 0.80 * smoothstep(-0.7, 0.75, nl);
	DIFFUSE_LIGHT += ink_lin(ink_wash(pig, t, hp * 0.0016 + seed, body));
}
