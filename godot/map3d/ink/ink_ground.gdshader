// Ground from flow_terrain.gd. COLOR.rgb pigment, COLOR.a farmland, UV = (woodland, rock), UV2.x = height before the
// sea was levelled (so it says how far out from the shore a point is), UV2.y = marsh.
// CUSTOM0.xy = the point in hex space (see ink_cells). All pattern is in world space: nothing repeats per hex.
shader_type spatial;
render_mode cull_back, specular_disabled, ambient_light_disabled, fog_disabled;

#include "res://map3d/ink/ink_wash.gdshaderinc"
#include "res://map3d/ink/ink_cells.gdshaderinc"

uniform float sea_y = -0.02;
uniform bool campaign_map = false;
uniform bool staged = false;             // V6.6: the wash says how firmly land is held, or what the lens in use says
uniform float lens = 0.0;                // 1: a lens colours the regions, flat and even
uniform float plan : hint_range(0.0, 1.0) = 0.0;       // 1: a political map: paper, hatched mountains, flat washes, bold borders
uniform float hex_lines : hint_range(0.0, 1.0) = 0.0;
uniform vec4 bounds = vec4(-1000.0, -1000.0, 1000.0, 1000.0);   // xz min, xz max: the drawing fades to paper there

uniform ivec2 lit = ivec2(-1);           // territories lit up: under the pointer, and the chosen one
uniform ivec2 lit_region = ivec2(-1);    // the same for whole regions
uniform vec3 mark_own = vec3(0.2);     // the colour of the hexes a waiting order will hold
uniform bool marking = false;            // any hex marked (mark_tex)
uniform float hex_grid = 0.0;            // all hexes ruled, on request

varying vec3 wpos;
varying vec2 hexp;
varying float known;
varying vec3 pig;
varying float inkk;       // marks drawn on the ground
varying float fade;
varying float fine_k;     // 1 near, 0 far: small pen marks drop out
varying float wet;
varying float grid;
varying float dpr;
varying float strata;     // pen strokes that follow the lie of the land, shown where it is in shade
varying float snow;
varying float bluff;
varying float gpx;
varying float under;      // shade at the foot of the next tier
varying vec4 over;        // planning marks and the lines round what is chosen: colour, strength

const vec3 MARK_BLUE = vec3(0.184, 0.310, 0.498);
const vec3 MARK_RED = vec3(0.640, 0.157, 0.110);
const vec3 MARK_PALE = vec3(0.97, 0.95, 0.89);

// How brightly a whole territory is lit: 1 on offer, 2 under the pointer, 3 chosen. Kinds of mark: flow_terrain.gd MARK.
float lifted(int t, int mk) {
	if (mk == 11 || t == lit.y) return 3.0;
	if (mk == 10 || mk == 7 || t == lit.x) return 2.0;
	return mk == 9 || mk == 3 ? 1.0 : 0.0;
}

// Lay a colour over the marks so far.
void lay(inout vec4 marks, vec3 col, float a) {
	float all = marks.a + a * (1.0 - marks.a);
	marks = vec4(mix(marks.rgb, col, a / max(all, 1e-4)), all);
}

// A line of pen on a pale edge, d pixels from its middle.
void rule(inout vec4 marks, float d, float w, vec3 col, float a) {
	lay(marks, MARK_PALE, (1.0 - smoothstep(w * 0.5 + 1.0, w * 0.5 + 2.0, d)) * 0.80 * a);
	lay(marks, col, (1.0 - smoothstep(w * 0.5 - 0.35, w * 0.5 + 0.55, d)) * a);
}

float gn(vec2 p) { return textureLod(grain_tex, p, 0.0).g; }
float gf(vec2 p) { return textureLod(grain_tex, p, 0.0).r; }
float crag(vec2 p) { return gn(p * 0.8) * 0.055 + gn(p * 2.1 + 0.4) * 0.016; }

float pen(float d, float w, float px) {       // d, px in world units; w in pen pixels
	float aa = px / dpr;                      // the width is in 900-line pixels, the soft edge in real ones
	return 1.0 - smoothstep(w * px * 0.5 - aa * 0.4, w * px * 0.5 + aa * 0.7, d);
}

// World size of a pen pixel across a line, from how its distance changes on the screen: keeps lines on slopes and
// far, flattened ground as wide as the rest.
// Slanting strokes as wide at any distance: 1 on a stroke. dir: across them; every: pixels from one to the next.
float stripes(vec2 p, vec2 dir, float every, float share, float px, float shake) {
	float gap = exp2(ceil(log2(px * every / 0.01))) * 0.01;
	float u = dot(p, dir) / gap + shake;
	float off = abs(fract(u) - 0.5) * 2.0;
	float aa = 2.0 * px / dpr / gap * 1.2;
	return 1.0 - smoothstep(share - aa, share + aa, off);
}

float across_px(float d, float px) {
	return clamp(length(vec2(dFdx(d), dFdy(d))) * dpr, px * 0.25, px * 4.0);
}

void vertex() {
	hexp = CUSTOM0.xy;
	known = cell_fog(hexp).x;
	// the relief settles into the sheet where the drawing runs out
	vec2 lo = VERTEX.xz - bounds.xy, hi = bounds.zw - VERTEX.xz;
	VERTEX.y = mix(sea_y, VERTEX.y, smoothstep(0.0, 0.5, min(min(lo.x, lo.y), min(hi.x, hi.y))) * smoothstep(0.2, 0.6, known));
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz;
	vec2 dpx = fwidth(p);
	dpr = VIEWPORT_SIZE.y / 900.0;
	float px = max(length(-VERTEX) / (900.0 * abs(PROJECTION_MATRIX[1][1]) * 0.5), 1e-5);   // size of a pixel of a 900-line picture
	fine_k = 1.0 - smoothstep(0.0030, 0.0075, px);
	vec3 c = COLOR.rgb;
	float k = 0.0;
	float wob = gn(p * 0.9) - 0.5;
	float depth = sea_y - UV2.x + (gf(p * 0.8) - 0.5) * 0.004;
	wet = smoothstep(-px * 0.05, px * 0.05, sea_y - UV2.x);

	if (UV2.x < sea_y) {
		// sea: pale wash, deeper offshore, with the engraver's water-lines following the coast
		float off = smoothstep(0.0, 0.045, depth);
		c = mix(vec3(0.68, 0.78, 0.81), vec3(0.38, 0.53, 0.62), off);
		c = mix(c, vec3(0.31, 0.45, 0.55), smoothstep(0.45, 0.75, gn(p * 0.21)) * 0.55 * off);
		float slope = max(fwidth(UV2.x), 1e-5);
		for (int i = 0; i < 3; i++) {
			float at = 0.008 + 0.011 * float(i) + 0.0025 * float(i * i);
			float l = 1.0 - smoothstep(0.2, 1.1, abs(depth - at) / slope);
			k = max(k, l * (0.60 - 0.17 * float(i)) * smoothstep(0.36, 0.5, gf(p * 0.35 + float(i) * 0.37)));
		}
		// loose ripples
		vec2 rp = vec2(p.x + wob * 0.05, p.y) / 0.085;
		float row = floor(rp.y);
		float rx = rp.x * 0.45 + ink_hash(vec2(row, 1.3)) * 9.0;
		float on = step(0.80, ink_hash(vec2(floor(rx), row)));
		float along = abs(fract(rx) - 0.5) * 2.0;
		float ry = abs(fract(rp.y) - 0.5 - 0.10 * sin(rx * 25.0)) * 0.085;
		k = max(k, on * pen(ry, 1.0 * (1.0 - along), px) * 0.5 * fine_k * off);
	} else {
		float farm = COLOR.a;
		// farmland: an irregular patchwork of strips that ignores the hexes
		if (farm > 0.35) {
			vec2 fp = (p + vec2(gn(p * 0.33), gn(p * 0.33 + 0.5)) * 0.16) / vec2(0.21, 0.165);
			vec2 b = floor(fp), f = fract(fp);
			float d1 = 9.0, d2 = 9.0;
			vec2 id = vec2(0.0), c1 = vec2(0.0), c2 = vec2(0.0);
			for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
				vec2 g = vec2(float(x), float(y));
				vec2 o = g + 0.5 + (vec2(ink_hash(b + g), ink_hash(b + g + 17.3)) - 0.5) * 0.72;
				float d = dot(o - f, o - f);
				if (d < d1) { d2 = d1; c2 = c1; d1 = d; c1 = o; id = b + g; }
				else if (d < d2) { d2 = d; c2 = o; }
			}
			float h = ink_hash(id + 5.1);
			float have = step(0.30, h) * smoothstep(0.55, 0.62, farm);
			float edge = dot((c1 + c2) * 0.5 - f, normalize(c2 - c1)) * 0.18;     // distance to the parcel's edge
			vec3 crop = h < 0.48 ? vec3(0.86, 0.74, 0.44) : (h < 0.64 ? vec3(0.72, 0.72, 0.44) : (h < 0.80 ? vec3(0.70, 0.57, 0.42) : vec3(0.88, 0.81, 0.58)));
			float in_ = have * smoothstep(0.003, 0.007, edge);
			c = mix(c, crop, in_ * 0.85);
			float ang = ink_hash(id + 9.7) * 3.14159;
			vec2 r = vec2(cos(ang), sin(ang));
			float u = dot(p, r) + wob * 0.012;
			float sp = 0.017;
			float v = dot(p, vec2(-r.y, r.x));
			float row = floor(u / sp);
			float brk = smoothstep(0.38, 0.52, gf(vec2(v * 0.35 + row * 0.37, row * 0.173)));
			k = max(k, pen(abs(fract(u / sp) - 0.5) * sp, 0.9, px) * brk * in_ * 0.50 * fine_k);
			k = max(k, pen(abs(edge), DETAIL, px) * have * smoothstep(0.30, 0.48, gf(p * 0.5)) * 0.8 * mix(0.45, 1.0, fine_k));
			farm *= have;
		}
		// open ground: scattered grass ticks
		vec2 tp = p / 0.040;
		vec2 ti = floor(tp);
		float th = ink_hash(ti + 2.2);
		float open = (1.0 - UV.y) * (1.0 - smoothstep(0.2, 0.5, farm));
		if (th > 0.60 && open > 0.3 && fine_k > 0.0) {
			vec2 q = (fract(tp) - vec2(0.3 + 0.4 * ink_hash(ti + 8.1), 0.62)) * 0.040;
			float len = 0.011 + 0.008 * ink_hash(ti + 4.4);
			for (int i = -1; i <= 1; i++) {
				float lean = float(i) * 0.45 + 0.15;
				float yy = clamp(-q.y / len, 0.0, 1.0);
				float dx = length(vec2(q.x - float(i) * 0.0025 - lean * yy * yy * len, q.y + yy * len));
				k = max(k, pen(dx, 1.3 * (1.0 - yy * 0.7), px) * 0.6 * fine_k * open);
			}
		}
		// marsh: broken level strokes
		if (UV2.y > 0.3) {
			float rr = p.y / 0.026;
			float on = smoothstep(0.50, 0.56, gf(vec2(p.x * 0.4 + floor(rr) * 0.31, floor(rr) * 0.217)));
			k = max(k, pen(abs(fract(rr) - 0.5) * 0.026, 1.1, px) * on * 0.6 * UV2.y * mix(0.3, 1.0, fine_k));
			c = mix(c, vec3(0.62, 0.71, 0.70), smoothstep(0.57, 0.62, gn(p * 0.9)) * UV2.y * 0.6);
		}
	}
	// ---- bare ground: mountain rock and snow, cliffs, beaches
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float steep = 1.0 - wn.y;
	float n1 = gn(p * 0.23 + 0.3), n2 = gn(p * 0.9 + 0.1);
	float rocky = 0.0, cliff = 0.0;
	// how far above the snow line, which runs lower in hollows and higher on steep faces
	float lying = UV2.x - 0.465 + (n2 - 0.5) * 0.13 + (gn(p * 2.4) - 0.5) * 0.03 - max(steep - 0.15, 0.0) * 0.22;
	float snow_px = abs(lying) / max(length(vec2(dFdx(lying), dFdy(lying))), 1e-6);      // real pixels from its edge
	snow = 0.0;
	bluff = 0.0;
	if (UV2.x > sea_y) {
		rocky = smoothstep(0.38, 0.62, UV.y + (n2 - 0.5) * 0.35 * smoothstep(0.25, 0.45, UV.y));
		cliff = smoothstep(0.25, 0.36, steep + (n2 - 0.5) * 0.08) * (1.0 - rocky);
		bluff = max(cliff, rocky * 0.8);
		float bed = sin(UV2.x * 60.0 + (n2 - 0.5) * 9.0 + (n1 - 0.5) * 6.0);          // tilted beds of rock
		float tone = smoothstep(0.32, 0.68, n2 * 0.55 + n1 * 0.45 + bed * 0.07 - steep * 0.30 + 0.07);
		vec3 grey = mix(vec3(0.27, 0.275, 0.29), vec3(0.58, 0.575, 0.565), tone);
		vec3 sandstone = mix(vec3(0.67, 0.53, 0.39), vec3(0.89, 0.78, 0.58), tone);
		snow = smoothstep(-0.006, 0.006, lying) * rocky;
		float beach = (1.0 - smoothstep(0.018, 0.036, UV2.x + (n2 - 0.5) * 0.034)) * (1.0 - cliff) * (1.0 - rocky) * (1.0 - UV2.y);
		float sandy = smoothstep(0.44, 0.54, gn(p * 0.10 + 0.7));                      // one stretch of coast is sand, the next stone
		vec3 shingle = mix(vec3(0.66, 0.65, 0.63), vec3(0.79, 0.77, 0.72), smoothstep(0.42, 0.58, gf(p * 2.2)));
		k *= 1.0 - max(max(beach, cliff), rocky * 0.85);
		c = mix(c, mix(grey, mix(grey, vec3(0.60, 0.55, 0.46), 0.45), 1.0 - smoothstep(0.18, 0.34, UV2.x)), rocky);
		c = mix(c, mix(grey, sandstone, max(sandy, 1.0 - smoothstep(0.02, 0.10, UV2.x + 0.04))), cliff);
		c = mix(c, mix(shingle, vec3(0.95, 0.87, 0.67), sandy), beach);
		c = mix(c, vec3(0.975, 0.98, 0.99), snow);
		// a few dots of sand or pebbles
		vec2 dp = p / 0.017;
		float dh = ink_hash(floor(dp) + 3.3);
		float dd = length(fract(dp) - 0.3 - 0.4 * vec2(ink_hash(floor(dp) + 1.7), dh)) * 0.017;
		k = max(k, step(0.72, dh) * pen(dd, mix(2.6, 1.6, sandy), px) * beach * 0.55 * fine_k);
		// crags too small for the mesh
		float rough = max(rocky, cliff * 0.7) * (1.0 - snow * 0.45);
		if (rough * (1.0 - plan) > 0.01) {
			const float e = 0.011;
			vec2 g = vec2(crag(p + vec2(e, 0.0)) - crag(p - vec2(e, 0.0)), crag(p + vec2(0.0, e)) - crag(p - vec2(0.0, e))) / (2.0 * e);
			wn = normalize(wn - vec3(g.x, 0.0, g.y) * rough * (1.0 - plan));
			NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
		}
	}
	k *= 1.0 - plan * 0.92;
	c = mix(c, UV2.x < sea_y ? vec3(0.76, 0.82, 0.84) : mix(vec3(0.955, 0.935, 0.885), c, mix(0.10, 0.22, rocky)), plan * 0.95);
	// strokes along the level of the ground: they bend round every spur, and crowd no closer than a pen would
	{
		float lie = UV2.x + (n2 - 0.5) * 0.030 + (gn(p * 0.4) - 0.5) * 0.05;
		float per = max(fwidth(lie), 1e-6);                       // rise per real pixel
		float want = log2(8.0 * dpr * per / 0.01);
		float gap = exp2(ceil(want)) * 0.01;
		float row = floor(lie / gap);
		float ink_ = smoothstep(0.44, 0.56, gn(p * 0.7 + vec2(row * 0.37, row * 0.173)));
		float off = abs(fract(lie / gap) - 0.5) * gap / per;       // real pixels from the stroke's middle
		float wide = 0.5 * dpr * DETAIL * (0.5 + 1.0 * ink_);
		strata = (1.0 - smoothstep(wide - 0.4, wide + 0.8, off)) * ink_ * mix(0.55, 1.0, max(rocky, cliff)) * (1.0 - snow * 0.55);
		strata *= smoothstep(0.02, 0.07, steep) * step(sea_y, UV2.x);     // level ground has no lie to follow
	}

	if (plan > 0.0 && UV2.x > sea_y) {      // on the plan, slanting strokes down the shaded side of every height
		float side = dot(wn.xz, vec2(0.86, 0.50));
		float shaded = smoothstep(0.10, 0.34, side + (n2 - 0.5) * 0.16);
		float gap = exp2(ceil(log2(px * 3.2 / 0.01))) * 0.01;
		vec2 along = normalize(vec2(-0.42, 1.0));
		float u = dot(p, vec2(along.y, -along.x)) + wob * 0.05;
		float row = floor(u / gap);
		float brk = smoothstep(0.40, 0.52, gf(vec2(dot(p, along) * 0.30 + row * 0.37, row * 0.173)));
		k = max(k, pen(abs(fract(u / gap) - 0.5) * gap, 1.2, px) * shaded * mix(0.35, 1.0, brk) * 0.85 * plan);
		k = max(k, pen(abs(fract(u / gap + 0.5) - 0.5) * gap, 1.0, px) * smoothstep(0.35, 0.8, shaded) * rocky * 0.8 * plan);      // twice as close on bare rock
		c *= 1.0 - 0.20 * shaded * rocky * plan;
		strata *= 1.0 - plan;
	}

	// the shore: one firm line
	float sl = max(fwidth(UV2.x), 1e-5);
	float half_w = OUTLINE * dpr * 0.5;
	k = max(k, (1.0 - smoothstep(half_w - 0.4, half_w + 0.7, abs(UV2.x - sea_y) / sl)) * 0.95);
	k = max(k, (1.0 - plan) * (1.0 - smoothstep(half_w - 0.4, half_w + 0.7, snow_px)) * 0.95 * smoothstep(0.35, 0.65, rocky) * step(sea_y, UV2.x));
	if (rocky > 0.05) {      // crests, and finer lines in the gullies and on the lesser spurs
		vec4 rl = ridge_off(p);
		float r1 = length(rl.xy), r2 = length(rl.zw);
		vec2 u1 = rl.xy / max(r1, 1e-6), u2 = rl.zw / max(r2, 1e-6);
		float w1 = clamp(length(vec2(dot(u1, dFdx(p)), dot(u1, dFdy(p)))) * dpr, px * 0.15, px * 5.0);
		float w2 = clamp(length(vec2(dot(u2, dFdx(p)), dot(u2, dFdy(p)))) * dpr, px * 0.15, px * 5.0);
		float bare = smoothstep(0.05, 0.35, rocky);
		k = max(k, pen(r1, OUTLINE, w1) * 0.95 * bare);
		k = max(k, pen(r2, DETAIL * 1.4, w2) * 0.85 * bare * mix(0.3, 1.0, fine_k) * (1.0 - plan * 0.7));
	}

	if (hex_lines > 0.0 && UV2.x > sea_y) {
		vec2 q = vec2(0.57735 * hexp.x - hexp.y / 3.0, 2.0 / 3.0 * hexp.y) / cell_r;
		vec3 cu = vec3(q.x, -q.x - q.y, q.y);
		vec3 r = round(cu);
		vec3 d = abs(r - cu);
		if (d.x > d.y && d.x > d.z) r.x = -r.y - r.z; else if (d.y > d.z) r.y = -r.x - r.z; else r.z = -r.x - r.y;
		vec3 o = cu - r;
		float m = max(max(abs(o.x - o.y), abs(o.y - o.z)), abs(o.z - o.x));      // 1 at the sides
		float dd = (1.0 - m) * cell_r * 0.866;
		k = max(k, pen(dd, 1.7, px) * 0.8 * hex_lines);
	}

	// ---- the political map: region and territory lines, owner washes, roads, rivers
	bool sea = UV2.x < sea_y;
	ivec2 home = cell_of(hexp);
	ivec4 ids[7];
	vec3 ws[7];
	vec4 tint = vec4(0.0);
	float total = 1e-5;
	for (int i = 0; i < 7; i++) {
		ivec2 n = cell_near(home, i);
		ids[i] = cell_ids(n);
		ws[i] = ((ids[i].a & 8) != 0) == sea ? cell_slope(hexp, n) : vec3(0.0);
		total += ws[i].z;
	}
	int region = -1, terr = -1;
	vec3 s1 = vec3(0.0), s2 = vec3(0.0), t1 = vec3(0.0), t2 = vec3(0.0);      // xy: slope, z: weight
	// well inside a territory all seven hexes are alike: most of the picture, and there is nothing to compare
	bool alike = total > 1e-4;
	for (int i = 1; i < 7; i++) if (ids[i].rgb != ids[0].rgb) alike = false;
	if (alike) {
		for (int j = 0; j < 7; j++) s1 += ws[j];
		t1 = s1;
		region = ids[0].r;
		terr = ids[0].g + ids[0].b * 256;
	} else for (int i = 0; i < 7; i++) {
		vec3 s = vec3(0.0);
		for (int j = 0; j < 7; j++) if (ids[j].r == ids[i].r) s += ws[j];
		if (s.z > s1.z) { s1 = s; region = ids[i].r; }
	}
	int mine = 0;
	vec3 part[7];             // the weight of the whole territory each hex near belongs to
	if (!alike) for (int i = 0; i < 7; i++) {
		vec3 s = vec3(0.0);
		if (ids[i].r != region) {
			for (int j = 0; j < 7; j++) if (ids[j].r == ids[i].r) s += ws[j];
			if (s.z > s2.z) s2 = s;
		} else {
			for (int j = 0; j < 7; j++) if (ids[j].gb == ids[i].gb) s += ws[j];
			part[i] = s;
			if (s.z > t1.z) { t1 = s; terr = ids[i].g + ids[i].b * 256; }
		}
	}
	float top = -1.0;
	for (int i = 0; i < 7; i++) {
		bool own = ids[i].r == region && ids[i].g + ids[i].b * 256 == terr;
		if (own && ws[i].z > top) { top = ws[i].z; mine = i; }
		if (!alike && ids[i].r == region && !own && part[i].z > t2.z) t2 = part[i];
	}
	tint = cell_tint(cell_near(home, mine));
	// how far off the line is: the lead of the strongest over how fast it changes. Without the second part a line
	// swells into a blot wherever the lead changes slowly.
	// The slopes are turned from hex space into world space, which the terrain's bent lens stretches unevenly.
	mat2 bend = mat2(dFdx(hexp), dFdy(hexp)) * inverse(mat2(dFdx(p), dFdy(p)));
	float near_e = smoothstep(0.10, 0.42, s2.z / max(s1.z, 1e-5)), near_t = smoothstep(0.35, 0.75, t2.z / max(t1.z, 1e-5));
	float to_edge = s2.z > 0.0 ? (s1.z - s2.z) / max(length((s1.xy - s2.xy) * bend), 1e-2) + 0.05 * (1.0 - near_e) : 0.3;
	float to_terr = t2.z > 0.0 ? (t1.z - t2.z) / max(length((t1.xy - t2.xy) * bend), 1e-2) + 0.05 * (1.0 - near_t) : 0.3;
	// a steep face squeezes the ground sideways, which would fatten a line running along its foot
	vec2 across = normalize((s1.xy - s2.xy) * bend + 1e-6);
	float epx = clamp(length(vec2(dot(across, dFdx(p)), dot(across, dFdy(p)))) * dpr, px * 0.2, px * 5.0);
	vec3 ln = line_dist(p);
	// each territory is its own patch of the wash: a little lighter or darker, warmer or cooler, pooling at its edge
	if (!sea) {
		float th = ink_hash(vec2(float(terr & 63), float(terr >> 6)) + 0.7);
		float tw = ink_hash(vec2(float(terr >> 6), float(terr & 63)) + 4.1) - 0.5;
		float pooled = 1.0 - smoothstep(0.0, 0.055, to_terr + wob * 0.02);
		c *= mix(vec3(1.0), (1.0 + (th - 0.5) * 0.30) * (1.0 + vec3(0.09, 0.0, -0.12) * tw * 2.0), (1.0 - snow) * mix(1.0, 0.55, plan));
		c *= 1.0 - 0.16 * pooled * (1.0 - snow) * mix(1.0, 0.4, plan);
	}
	// only land under a ruler is painted; the rest is left as a drawing, its neighbours' colour running over the line
	float keep = tint.a > 0.0 ? 1.0 : 0.0;
	float spill = 1.0 - smoothstep(0.02, 0.24, to_edge + wob * 0.30);
	bool by_realm = false;
	if (keep < 0.5) for (int i = 0; i < 7; i++) if (cell_tint(cell_near(home, i)).a > 0.0) by_realm = true;
	if (keep < 0.5 && by_realm) keep = spill * 0.8;
	keep = max(keep, rocky * 0.80);      // bare mountains keep their grey under any ruler and none
	c = sea ? mix(vec3(0.97), c, 0.82) : mix(vec3(1.0), c, mix(UNRULED, 1.0, keep));
	under = 0.0;
	{      // the land in tiers, like sheets of painted paper laid on one another: a pen line at each edge, a little shade below it
		float on = 1.0 - plan * 0.9;
		float fine = 1.0 - smoothstep(0.0040, 0.0075, px);      // from further off every second tier is left out
		float gap = sea ? 0.022 : TIER;
		float lv = sea ? depth / gap : (UV2.x + wob * 0.02) / gap;
		float n = floor(lv), f = fract(lv);
		float wide = gap / max(fwidth(UV2.x), 1e-6) / dpr;      // pixels from edge to edge
		float room = smoothstep(3.0, 9.0, wide);                // on steep faces the lines close up
		bool odd = mod(n, 2.0) > 0.5;
		if (sea) {
			if (lv < 4.0) {
				c *= mix(vec3(1.0), vec3(0.91, 0.96, 0.99), n * on);
				under = (1.0 - smoothstep(0.0, 9.0, f * wide)) * 0.5 * on;
			} else c *= mix(vec3(1.0), vec3(0.66, 0.84, 0.95), on);
		} else {
			c = mix(c, mix(c * (0.92 + 0.10 * mod(n, 2.0) * fine), vec3(1.0), clamp((n - 3.0) * 0.045, 0.0, 0.30)), on);
			under = (1.0 - smoothstep(0.0, 13.0, (1.0 - f) * wide)) * mix(0.55, 1.0, room) * on * (odd ? 1.0 : fine);
			k = max(k, (1.0 - smoothstep(0.4, 1.3, f * wide)) * TIER_PEN * mix(0.4, 1.0, room) * on * (odd ? fine : 1.0));
		}
	}
	vec3 base = c;
	ln += (gn(p * 0.55) - 0.5) * 0.008;
	float realm_e = 1.0;           // pixels from another nation's land
	if (plan > 0.0) {
		vec3 other = vec3(0.0), own = vec3(0.0);
		for (int i = 0; i < 7; i++) {
			vec4 tt = cell_tint(cell_near(home, i));
			if (distance(tt.rgb * step(0.01, tt.a), tint.rgb * step(0.01, tint.a)) > 0.01) other += ws[i]; else own += ws[i];
		}
		realm_e = other.z > 0.0 ? abs(own.z - other.z) / max(length((own.xy - other.xy) * bend), 1e-2) / px : 40.0;
	}
	int pattern = 0;
	vec4 second = vec4(0.0);
	if (staged && !sea) {
		second = cell_over(cell_near(home, mine));
		pattern = int(second.a * 255.0 + 0.5);
	}
	if (tint.a > 0.0) {
		// owner's wash: strong in a band along the border, a glaze inside
		vec3 g = tint.rgb * (0.62 + 0.55 * dot(c, vec3(0.30, 0.55, 0.15)));
		float band = 1.0 - smoothstep(0.018, 0.050, to_edge + wob * 0.02);
		float inner = INNER * 0.27 + INNER * 0.25 * smoothstep(0.004, 0.012, px);
		if (staged) inner = mix(pattern == 1 ? 0.07 : (pattern == 2 ? 0.44 : 0.27), 0.62, lens);
      // read from afar by colour, from close by the band
		c = mix(c, g, clamp(tint.a * mix(inner * (1.0 - max(snow * 0.75, rocky * 0.45)), 0.92, band) * (1.0 + wob * 0.5), 0.0, 0.95));
		k *= 1.0 - 0.35 * band * tint.a;
		if (plan > 0.0) {      // one even wash that pools along the frontier
			vec3 soft = mix(tint.rgb, vec3(dot(tint.rgb, vec3(0.30, 0.55, 0.15))), 0.36);
			float pool = 1.0 - smoothstep(2.0, 9.0, realm_e + wob * 6.0);
			float full = clamp(tint.a * 1.25, 0.0, 1.0) * (0.58 + 0.22 * pool) * (1.0 + (gn(p * 0.35) - 0.5) * 0.55);
			if (staged) full *= mix(pattern == 1 ? 0.30 : (pattern == 2 ? 1.18 : 0.86), 1.0, lens);
			c = mix(c, base * mix(vec3(1.0), soft * 1.12, clamp(full, 0.0, 0.92)), plan);
		}
	}
	if (pattern > 0 && lens < 0.5) {
		vec2 slant = vec2(0.8, 0.6), back = vec2(0.8, -0.6);
		float shake = wob * 0.10, bare = 1.0 - max(snow * 0.6, rocky * 0.35);
		if (pattern == 1) {            // claimed: open hatching in the claimant's colour
			c = mix(c, tint.rgb * 0.80, stripes(p, slant, 11.0, 0.13, px, shake) * 0.60 * bare);
		} else if (pattern == 3) {     // occupied: the occupier's stripes over the owner's wash
			c = mix(c, second.rgb * (0.70 + 0.35 * dot(c, vec3(0.33))), stripes(p, slant, 15.0, 0.42, px, shake) * 0.80);
		} else if (pattern == 4) {     // disputed: both colours woven
			float a = stripes(p, slant, 15.0, 0.34, px, shake), b = stripes(p, back, 15.0, 0.34, px, shake);
			c = mix(c, tint.rgb * 0.92, a * 0.72);
			c = mix(c, second.rgb * 0.92, b * mix(0.72, 0.30, a));
		}
	}
	if (!sea) {
		float rw = max(0.019, px * 2.6), roadw = max(0.015, px * 1.7);       // seen from afar, water still shows between its banks
		float river = 1.0 - smoothstep(rw - px, rw + px, ln.r);
		// territories: a dashed line, its strokes as long at any distance
		vec2 tn = normalize((t1.xy - t2.xy) * bend + 1e-6);
		float tgap = exp2(ceil(log2(px * 9.0 / 0.01))) * 0.01;
		float dash = 1.0 - smoothstep(0.60, 0.68, abs(fract((abs(tn.y) > abs(tn.x) ? p.x : p.y) / tgap + wob * 0.15) - 0.5) * 2.0);
		float tpx = clamp(length(vec2(dot(tn, dFdx(p)), dot(tn, dFdy(p)))) * dpr, px * 0.2, px * 5.0);
		ln.gb = mix(ln.gb, vec2(LINE_REACH), step(0.5, plan));       // roads and rails are left out
		// Both keep a clean margin, where nothing else is drawn, so that they stand apart from the lines of the ground.
		float there = smoothstep(0.02, 0.12, total);
		float dry_e = smoothstep(0.022, 0.034, ln.r), dry_t = smoothstep(0.02, 0.04, ln.r);
		float clear_ = max(pen(to_edge, BORDER + 5.0, epx) * dry_e, pen(to_terr, TERRITORY + 3.0, tpx) * 0.75 * dry_t) * there * (1.0 - plan);
		k *= 1.0 - clear_ * 0.85;
		c = mix(c, mix(c, vec3(1.0), 0.45), clear_);
		if (campaign_map) {
			float parcel = pen(to_terr, max(TERRITORY, 1.6), tpx) * there * dry_t;
			float holding = pen(to_edge, mix(BORDER + 0.8, 1.8, plan), epx) * there * dry_e;
			c = mix(c, vec3(0.31, 0.24, 0.17), parcel * mix(0.37, 0.23, plan));
			k = max(k, holding * mix(0.95, 0.63, plan));
		} else {
			k = max(k, mix(1.0, 0.35, plan) * pen(to_terr, TERRITORY, tpx) * there * dash * dry_t);
			k = max(k, pen(to_edge, mix(BORDER, DETAIL, plan), epx) * mix(1.15, 0.42, plan) * there * dry_e);
		}
		if (river > 0.0) {
			c = mix(c, mix(vec3(0.62, 0.74, 0.79), vec3(0.50, 0.63, 0.71), smoothstep(0.4, 0.6, gn(p * 0.5))), river);
			k *= 1.0 - river;
			wet = max(wet, river);
		}
		k = max(k, pen(abs(ln.r - rw), mix(OUTLINE, DETAIL, plan), across_px(ln.r, px)) * mix(0.95, 0.6, plan) * step(ln.r, 0.12));
		if (plan > 0.0) {      // the frontier: a firm line in the darkened colour of the land it bounds
			float line = 1.0 - smoothstep(2.2, 3.2, realm_e);
			c = mix(c, tint.a > 0.0 ? tint.rgb * 0.58 : c, line * plan * 0.9);
			k = max(k, (1.0 - smoothstep(0.5, 1.2, realm_e)) * plan * 0.9);
		}
		float road = 1.0 - smoothstep(roadw - px, roadw + px, ln.g);
		c = mix(c, vec3(0.90, 0.83, 0.68), road * 0.9);
		k *= 1.0 - road * 0.9;
		k = max(k, pen(abs(ln.g - roadw), OUTLINE * 0.8, across_px(ln.g, px)) * 0.95 * step(ln.g, 0.12));
		if (ln.b < 0.05) {
			vec2 e = vec2(0.012, 0.0);
			vec2 g = vec2(line_dist(p + e.xy).b - line_dist(p - e.xy).b, line_dist(p + e.yx).b - line_dist(p - e.yx).b);
			float along = dot(p, normalize(vec2(-g.y, g.x) + 1e-6));
			k = max(k, pen(ln.b, 2.6, px) * 0.95);
			k = max(k, pen(abs(fract(along / 0.028) - 0.5) * 0.028, 1.5, px) * step(ln.b, 0.018) * 0.85 * fine_k);
		}
	} else {
		k = max(k, pen(to_edge, 1.2, px) * 0.35 * step(0.5, fract((p.x + p.y) * 14.0)));
	}
	vec4 marks = vec4(0.0);
	vec2 fog = cell_fog(hexp);
	float drawn = smoothstep(0.42, 0.62, fog.x);      // nothing is lit on blank paper
	float shore = abs(UV2.x - sea_y) / sl / dpr;      // pixels from the water's edge
	if (!sea && region == lit_region.x && region != lit_region.y) lay(marks, vec3(1.0), 0.14 * drawn);
	if (!sea && region == lit_region.y) lay(marks, vec3(1.0), 0.24 * drawn);      // the chosen region is whitened; no line of its own, so no nation's colour is mistaken
	if (!sea && (marking || hex_grid > 0.0 || lit.x >= 0 || lit.y >= 0)) {
		// The hexes as the land cuts them: each keeps to its own territory, so their sides bend with the ground and run
		// into the borders drawn above. What pick() in flow_terrain.gd answers is the same division.
		int own_mark = marking ? cell_mark(cell_near(home, mine)) : 0;
		float side = 1e3, outer = 1e3, room1 = -1.0, room2 = -1.0;      // pixels to the nearest side, and to the nearest where the mark changes
		int mark_e = 0, mark_t = 0, terr_e = -9, terr_t = -9, beyond = 0, across = 0;
		vec2 c1 = cell_centre(cell_near(home, mine));
		for (int i = 0; i < 7; i++) {
			if (i == mine || ws[i].z <= 0.0) continue;
			int mk = marking ? cell_mark(cell_near(home, i)) : 0;
			int its = ids[i].g + ids[i].b * 256;
			if (ids[i].r != region) {
				if (ws[i].z > room1) { room1 = ws[i].z; mark_e = mk; terr_e = its; }
			} else if (its != terr) {
				if (ws[i].z > room2) { room2 = ws[i].z; mark_t = mk; terr_t = its; }
			} else {
				vec2 c2 = cell_centre(cell_near(home, i));
				vec2 to = (c2 - c1) / length(c2 - c1);
				float d = dot((c1 + c2) * 0.5 - hexp, to);
				vec2 n = to * bend;
				float len = max(length(n), 1e-3);
				n /= len;
				float one = clamp(length(vec2(dot(n, dFdx(p)), dot(n, dFdy(p)))) * dpr, px * 0.2, px * 5.0);
				d = abs(d) / len / one;
				if (d < side) { side = d; beyond = mk; }
				if (mk != own_mark && d < outer) { outer = d; across = mk; }
			}
		}
		// the territory's own border: how far off, and how brightly the land on its other side is lit
		float rim = shore;
		float lit_own = lifted(terr, own_mark), lit_far = 0.0;
		if (shore < side) { side = shore; beyond = 0; }
		if (own_mark != 0 && shore < outer) { outer = shore; across = 0; }
		if (s2.z > 0.0) {
			float d = to_edge / epx;
			if (d < side) { side = d; beyond = mark_e; }
			if (mark_e != own_mark && d < outer) { outer = d; across = mark_e; }
			if (d < rim) { rim = d; lit_far = lifted(terr_e, mark_e); }
		}
		if (t2.z > 0.0) {
			vec2 tn = normalize((t1.xy - t2.xy) * bend + 1e-6);
			float one = clamp(length(vec2(dot(tn, dFdx(p)), dot(tn, dFdy(p)))) * dpr, px * 0.2, px * 5.0);
			float d = to_terr / one;
			if (d < side) { side = d; beyond = mark_t; }
			if (mark_t != own_mark && d < outer) { outer = d; across = mark_t; }
			if (d < rim) { rim = d; lit_far = lifted(terr_t, mark_t); }
		}
		// a territory lit as a whole: white over its ground and a bold white line round it, no hexes inside
		if (lit_own > 0.0) lay(marks, vec3(1.0), (lit_own < 1.5 ? 0.24 : lit_own < 2.5 ? 0.42 : 0.50) * drawn);
		float lift = max(lit_own, lit_far);
		if (lift > 0.0) {
			float w = lift < 1.5 ? 2.6 : lift < 2.5 ? 4.4 : 5.0;
			lay(marks, vec3(0.14, 0.11, 0.10), (1.0 - smoothstep(w * 0.5 + 0.6, w * 0.5 + 2.2, rim)) * 0.55 * drawn);
			lay(marks, vec3(1.0), (1.0 - smoothstep(w * 0.5 - 0.35, w * 0.5 + 0.55, rim)) * drawn);
		}
		// marks laid hex by hex: reach and waiting orders are ruled round as one shape, what an army covers hex by hex
		if (own_mark > 0 && own_mark < 9) {
			bool red = own_mark == 5 || own_mark == 6;
			float full = own_mark == 1 ? 0.17 : own_mark == 3 ? 0.40 : own_mark == 4 ? 0.10 : own_mark == 5 ? 0.18 : own_mark == 7 ? 0.45 : 0.34;
			float pool = 1.0 - smoothstep(0.0, 16.0, (own_mark == 1 || own_mark == 8 ? outer : side) + wob * 8.0);      // the wash gathers at the edge
			if (own_mark == 8) lay(marks, mark_own, 0.16 * (0.80 + 0.70 * pool));
			else lay(marks, red ? vec3(0.74, 0.25, 0.18) : vec3(0.40, 0.55, 0.76), full * (0.80 + 0.70 * pool) * (1.0 + wob * 0.5));
		}
		int a = own_mark < 9 ? own_mark : 0, b = beyond < 9 ? beyond : 0, c3 = across < 9 ? across : 0;
		int kind = max(a % 8, b % 8);
		if (kind >= 4 && kind <= 6) rule(marks, side, kind == 6 ? 3.6 : 2.1, kind >= 5 ? MARK_RED : MARK_BLUE, kind == 5 ? 0.75 : 1.0);
		else if (max(a % 8, c3 % 8) > 0) rule(marks, outer, max(a % 8, c3 % 8) >= 3 ? 2.8 : 2.1, MARK_BLUE, 1.0);
		else if (max(a, c3) == 8) rule(marks, outer, 1.7, mark_own, 0.9);
		else if (hex_grid > 0.0) lay(marks, MARK_BLUE * 0.7, (1.0 - smoothstep(0.3, 1.1, side)) * 0.55 * hex_grid * drawn);
	}
	over = marks;
	float seen = smoothstep(0.35, 0.65, fog.y + wob * 0.3);
	c = mix(vec3(dot(c, vec3(0.33))) * 0.70 + 0.24, c, mix(0.40, 1.0, seen));
	k *= mix(0.65, 1.0, seen);

	// ragged edge of the sheet
	vec2 lo = p - bounds.xy, hi = bounds.zw - p;
	float ed = min(min(lo.x, lo.y), min(hi.x, hi.y));
	fade = smoothstep(0.10, 0.50, ed + (gn(p * 0.12) - 0.5) * 1.6 - 0.25 + (gn(p * 0.45) - 0.5) * 0.9 + (gf(p * 1.4) - 0.5) * 0.25);
	fade *= smoothstep(0.42, 0.62, fog.x + (gn(p * 0.45) - 0.5) * 0.45 + (gf(p * 1.4) - 0.5) * 0.15);
	grid = 0.0;
	if (fade < 1.0) {        // blank paper carries a faint graticule
		vec2 gp = abs(fract(p / 2.0) - 0.5) * 2.0;
		grid = max(pen(gp.x, 0.8, px), pen(gp.y, 0.8, px)) * 0.16 * step(0.32, gf(p * 0.4));
	}

	pig = c;
	inkk = k * GROUNDPEN;
	gpx = px;
	ALBEDO = vec3(1.0);
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	float t = clamp((nl - 0.60) * 1.35 + 0.64, 0.0, 1.0);
	float form = mix(mix(t, 0.70, wet), 0.76, plan * 0.9);
	form = mix(form, 0.74, (1.0 - wet) * (1.0 - plan) * 0.82);      // each tier lies flat
	vec3 c = ink_wash(pig, form * mix(0.50, 1.0, ATTENUATION), wpos.xz * 0.23, mix(0.0, 0.55, max(wet, snow)));
	{      // strokes fixed to the ground, their spacing stepping with the distance
		float unit = exp2(floor(log2(gpx / 0.001) + 0.5)) * 0.001;
		vec2 q = wpos.xz / unit;
		float shadow_ = 1.0 - ATTENUATION;
		float slope_ = smoothstep(0.02, 0.16, 1.0 - dot(NORMAL, normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz)));
		float dark = clamp((1.0 - form) * 1.35 * mix(0.35, 1.0, slope_) + shadow_ * 0.22, 0.0, 1.0) * (1.0 - wet) * (1.0 - snow * 0.4);
		float h = hatch(q, 1.95, HGAP * 1.15, smoothstep(0.30, 1.05, dark) * HATCH * 0.50);
		h = max(h, hatch(q, 1.30, HGAP * 1.4, smoothstep(0.75, 1.1, dark) * HATCH * 0.45));
		c = mix(c, INK, h * 0.68);
	}
	c *= mix(vec3(1.0), vec3(0.54, 0.55, 0.64), under * TIER_SHADE);
	c = mix(c, INK, STRATA * strata * max(1.0 - smoothstep(0.26, 0.60, form), bluff * 0.5) * (1.0 - wet) * 0.8);
	c = mix(c, INK, inkk * 0.85);
	DIFFUSE_LIGHT += ink_lin(mix(mix(mix(PAPER, INK, grid), c, fade), over.rgb, over.a));
}
