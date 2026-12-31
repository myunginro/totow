// The line round an army: its men drawn once more, swollen, wherever no man stands (see ink_men.gdshader). Men close
// together share one line, so an army reads as one body however many hexes it covers. Nothing is drawn on the ground.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
stencil_mode read, compare_not_equal, 7;

uniform vec3 pigment : source_color = vec3(0.7, 0.2, 0.2);
uniform float wide = 0.0105;      // on the map
uniform float least = 1.5;       // in pixels of a 900-line picture, for when the map is small
uniform float most = 4.0;        // and never wider than this, from close by
uniform float march = 0.0;

void vertex() {
	if (UV.x >= 0.0 && march > 0.0) {
		VERTEX.y += abs(sin(TIME * 10.0 + UV.x * 6.2831)) * 0.012 * march;
	}
	vec3 v = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	float px = -v.z * 2.0 / (PROJECTION_MATRIX[1][1] * 900.0);
	v += n * clamp(wide, least * px, most * px);
	v *= 1.0 - 0.07 / max(length(v), 0.2);       // towards the eye, so that the ground doesn't hide its lower side
	VERTEX = v;
	NORMAL = n;
}

void fragment() {
	ALBEDO = pigment;
	ALPHA = 1.0;
}
