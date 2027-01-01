// What the game knows about each mini-hex, for shaders. Written by flow_terrain.gd paint() and draw_lines().
// Points are given in "hex space": world xz pushed through the terrain's warp, so everything here bends with it.
uniform sampler2D tint_tex : filter_nearest, repeat_disable;    // rgb: owner or highlight colour, a: strength
uniform sampler2D id_tex : filter_nearest, repeat_disable;      // r: region, gb: territory, a: fog + 4 clear + 8 water
uniform sampler2D line_tex : filter_nearest, repeat_disable;    // 1 + number of the nearest piece of: r river, g road, b rail; 0 none
uniform sampler2D ridge_tex : filter_nearest, repeat_disable;
uniform sampler2D ridge_seg_tex : filter_nearest, repeat_disable;
uniform sampler2D seg_tex : filter_nearest, repeat_disable;     // those pieces: xz from, xz to
uniform sampler2D mark_tex : filter_nearest, repeat_disable, hint_default_black;      // r: what a hex is marked as while planning (flow_terrain.gd MARK), 0 nothing
uniform sampler2D over_tex : filter_nearest, repeat_disable, hint_default_black;      // V6.6, rgb: the second colour of a pattern, a: which pattern (flow_terrain.gd PATTERN), 0 none
uniform vec2 cells_lo;
uniform vec4 line_rect = vec4(0.0, 0.0, 1.0, 1.0);              // xz origin, size
uniform float cell_r = 0.19;
const float LINE_REACH = 0.15;

float seg_dist(sampler2D segs, vec2 p, float id) {
	int i = int(id + 0.5) - 1;
	if (i < 0) return LINE_REACH;
	vec4 s = texelFetch(segs, ivec2(i % 1024, i / 1024), 0);
	vec2 ab = s.zw - s.xy;
	return min(length(p - s.xy - ab * clamp(dot(p - s.xy, ab) / max(dot(ab, ab), 1e-9), 0.0, 1.0)), LINE_REACH);
}

// Distance to the nearest river, road and rail at a world xz, exact at any zoom (a picture of distances is not: it
// cannot hold the crease along the middle of a line, and narrow roads fall apart into beads).
vec3 line_dist(vec2 p) {
	ivec2 size = textureSize(line_tex, 0);
	ivec2 b = ivec2(floor((p - line_rect.xy) / line_rect.zw * vec2(size) - 0.5));
	vec3 d = vec3(LINE_REACH);
	for (int k = 0; k < 4; k++) {
		vec3 id = texelFetch(line_tex, clamp(b + ivec2(k & 1, k >> 1), ivec2(0), size - 1), 0).rgb;
		if (id.r + id.g + id.b > 0.5) d = min(d, vec3(seg_dist(seg_tex, p, id.r), seg_dist(seg_tex, p, id.g), seg_dist(seg_tex, p, id.b)));
	}
	return d;
}

vec2 seg_off(vec2 p, float id, vec2 far) {
	int i = int(id + 0.5) - 1;
	if (i < 0) return far;
	vec4 s = texelFetch(ridge_seg_tex, ivec2(i % 1024, i / 1024), 0);
	vec2 ab = s.zw - s.xy;
	vec2 o = p - s.xy - ab * clamp(dot(p - s.xy, ab) / max(dot(ab, ab), 1e-9), 0.0, 1.0);
	return dot(o, o) < dot(far, far) ? o : far;
}

// The way from the nearest crest (xy) and the nearest gully or lesser spur (zw) of the mountains.
vec4 ridge_off(vec2 p) {
	ivec2 size = textureSize(ridge_tex, 0);
	ivec2 b = ivec2(floor((p - line_rect.xy) / line_rect.zw * vec2(size) - 0.5));
	vec4 d = vec4(LINE_REACH, 0.0, LINE_REACH, 0.0);
	for (int k = 0; k < 4; k++) {
		vec3 id = texelFetch(ridge_tex, clamp(b + ivec2(k & 1, k >> 1), ivec2(0), size - 1), 0).rgb;
		if (id.r + id.g > 0.5) d = vec4(seg_off(p, id.r, d.xy), seg_off(p, id.g, d.zw));
	}
	return d;
}

ivec2 cell_of(vec2 p) {
	vec2 a = vec2(0.57735027 * p.x - p.y / 3.0, 2.0 / 3.0 * p.y) / cell_r;
	vec3 c = vec3(a.x, a.y, -a.x - a.y), r = round(c), d = abs(r - c);
	if (d.x > d.y && d.x > d.z) r.x = -r.y - r.z;
	else if (d.y > d.z) r.y = -r.x - r.z;
	int row = int(r.y);
	return ivec2(int(r.x) + (row - (row & 1)) / 2, row);
}

vec2 cell_centre(ivec2 c) {
	return vec2(1.7320508 * (float(c.x) + 0.5 * float(c.y & 1)), 1.5 * float(c.y)) * cell_r;
}

ivec2 cell_near(ivec2 c, int k) {
	int o = c.y & 1;
	if (k == 0) return c;
	if (k == 1) return c + ivec2(1, 0);
	if (k == 2) return c + ivec2(-1, 0);
	if (k == 3) return c + ivec2(o, -1);
	if (k == 4) return c + ivec2(o - 1, -1);
	if (k == 5) return c + ivec2(o, 1);
	return c + ivec2(o - 1, 1);
}

ivec4 cell_ids(ivec2 c) {
	ivec2 at = clamp(c - ivec2(cells_lo), ivec2(0), textureSize(id_tex, 0) - 1);
	return ivec4(texelFetch(id_tex, at, 0) * 255.0 + 0.5);
}

vec4 cell_tint(ivec2 c) {
	ivec2 at = clamp(c - ivec2(cells_lo), ivec2(0), textureSize(tint_tex, 0) - 1);
	return texelFetch(tint_tex, at, 0);
}

vec4 cell_over(ivec2 c) {
	ivec2 at = clamp(c - ivec2(cells_lo), ivec2(0), textureSize(over_tex, 0) - 1);
	return texelFetch(over_tex, at, 0);
}

int cell_mark(ivec2 c) {
	ivec2 at = clamp(c - ivec2(cells_lo), ivec2(0), textureSize(mark_tex, 0) - 1);
	return int(texelFetch(mark_tex, at, 0).r * 255.0 + 0.5);
}

float cell_weight(vec2 q, ivec2 c) {
	vec2 d = q - cell_centre(c);
	float w = max(0.0, 1.0 - dot(d, d) / (cell_r * cell_r * 3.0625));
	return w * w;
}

// xy: how the weight changes, z: the weight
vec3 cell_slope(vec2 q, ivec2 c) {
	vec2 d = q - cell_centre(c);
	float k = 1.0 / (cell_r * cell_r * 3.0625);
	float w = max(0.0, 1.0 - dot(d, d) * k);
	return vec3(-4.0 * k * w * d, w * w);
}

// x: how far the land is known (0 blank paper .. 1), y: how far it is in sight
vec2 cell_fog(vec2 q) {
	ivec2 c = cell_of(q);
	vec3 s = vec3(0.0);
	for (int k = 0; k < 7; k++) {
		ivec2 n = cell_near(c, k);
		float w = cell_weight(q, n);
		int f = cell_ids(n).a & 3;
		s += vec3(f > 0 ? w : 0.0, f > 1 ? w : 0.0, w);
	}
	return s.xy / s.z;
}
