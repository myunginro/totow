// The edge of the drawn sheet: land and sea dissolve raggedly into parchment inside the map rect.
// Include after paper.gdshaderinc. With map_size zero (the default) nothing happens.
uniform vec2 map_origin = vec2(0.0);       // om.origin
uniform vec2 map_size = vec2(0.0);         // Vector2(om.nx, om.nz) * om.step
uniform float edge_width = 2.2;            // world units over which the drawing fades out
uniform float edge_ragged = 2.4;           // how far the ragged front wanders
uniform float sketch_amount : hint_range(0.0, 1.0) = 0.45;

// distance inside the sheet's drawn area (rounded corners), before the ragged noise
float fx_rect_dist(vec2 xz) {
	float r = 3.0;
	vec2 q = abs(xz - map_origin - map_size * 0.5) - (map_size * 0.5 - vec2(r));
	return r - length(max(q, vec2(0.0))) - min(max(q.x, q.y), 0.0);
}

// the same, ragged; <= 0 is bare paper
float fx_edge_dist(vec2 xz) {
	float a = textureLod(grain_tex, xz * 0.047, 0.0).g - 0.5;
	float b = textureLod(grain_tex, xz * 0.19 + vec2(0.3, 0.7), 0.0).g - 0.5;
	return fx_rect_dist(xz) - edge_ragged * (0.45 + a * 1.3 + b * 0.55);
}

// 0 = fully drawn, 1 = bare paper
float fx_edge(vec2 xz) {
	if (map_size.x <= 0.0) return 0.0;
	if (fx_rect_dist(xz) > edge_width + edge_ragged * 1.4) return 0.0;    // most of the map: no noise to read
	return 1.0 - smoothstep(0.0, edge_width, fx_edge_dist(xz));
}

float fx_stroke(float d, float w) {
	float px = max(fwidth(d), 1e-5);
	return (1.0 - smoothstep(w - px, w + px, abs(d))) * clamp(2.0 * w / px, 0.0, 1.0);
}

// Paper for this point, with the dried ink-wash tide line and a few broken pencil echoes. Fragment only.
vec3 fx_edge_paper(vec2 xz) {
	vec3 col = fx_blank(xz);
	if (map_size.x <= 0.0) return col;
	float d = fx_edge_dist(xz);
	float wob = (fx_grain(xz * 0.31).g - 0.5) * 0.35;
	// the wash pooled and dried just short of the paper
	float t = (d + wob - 0.35) / 0.28;
	col = mix(col, vec3(0.60, 0.51, 0.38), exp(-t * t) * 0.25);
	float lines = 0.0;
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		float at = 0.25 - 0.55 * fi - 0.12 * fi * fi;
		float gap = fx_grain(xz * 0.085 + vec2(0.17 * fi, 0.41 * fi)).g;
		lines += fx_stroke(d + wob * (1.0 + fi * 0.5) - at, 0.014 - 0.003 * fi) * smoothstep(0.42, 0.56, gap) * (1.0 - 0.27 * fi);
	}
	return mix(col, ink_col, clamp(lines, 0.0, 1.0) * sketch_amount);
}
