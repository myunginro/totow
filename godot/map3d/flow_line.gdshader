// Goods on the move, seen from further off: arrowheads that run along a way, as wide on the screen at any distance.
// VERTEX is a point of the way, NORMAL.xz the direction to its right; UV.x how far along (map units), UV.y -1 or 1, the side;
// COLOR.a 0 over unexplored ground.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 good1 : source_color = vec3(0.8, 0.6, 0.2);
uniform vec3 good2 : source_color = vec3(0.8, 0.6, 0.2);
uniform vec3 good3 : source_color = vec3(0.8, 0.6, 0.2);
uniform int goods = 1;
uniform float wide = 9.0;       // pixels of a 900-line picture
uniform float beat = 0.3;       // map units from one arrowhead to the next
uniform float show = 0.0;
uniform float hot = 0.0;        // 1: under the pointer
uniform float still = 0.0;

varying float side;

void vertex() {
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	float px = -v.z * 2.0 / (PROJECTION_MATRIX[1][1] * 900.0);
	float w = px * (wide + hot * 4.0);
	vec3 right = (MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	v.xyz += right * w * (UV.y * 0.5 + 0.62);      // keep to the right, so that both directions show
	v.xyz *= 0.985;                                 // clear of bumps in the ground, but behind what stands on it
	POSITION = PROJECTION_MATRIX * v;
	side = UV.y;
}

void fragment() {
	float run = UV.x / beat - TIME * 0.8 * (1.0 - still);
	float at = run + abs(side) * 0.42;                      // swept back at the sides: an arrowhead
	float nose = fract(at);
	int which = int(mod(floor(at), float(goods)));
	vec3 c = which == 0 ? good1 : which == 1 ? good2 : good3;
	float soft = fwidth(run) + 1e-4;
	float rim = fwidth(side) + 1e-4;
	float in_x = smoothstep(0.36, 0.36 + soft, nose) * (1.0 - smoothstep(0.88 - soft, 0.88, nose));
	float fill = in_x * (1.0 - smoothstep(0.70 - rim, 0.70, abs(side)));
	float out_x = smoothstep(0.24, 0.24 + soft, nose) * (1.0 - smoothstep(1.0 - soft, 1.0, nose));
	float edge = out_x * (1.0 - smoothstep(1.0 - rim, 1.0, abs(side)));
	float glow = hot * 0.75 * (1.0 - smoothstep(1.0 - rim, 1.0, abs(side)));      // the whole way whitens under the pointer
	vec3 ink = vec3(0.022, 0.016, 0.013);
	ALBEDO = mix(mix(vec3(1.0), ink, edge), c, fill);
	ALPHA = max(max(fill, edge), glow) * show * COLOR.a;
}
