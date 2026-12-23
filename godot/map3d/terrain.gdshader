// Cel-shaded ground for the organic map. The region a pixel belongs to is worked out here, per pixel,
// with the same rule the CPU uses (domain warp + power diagram over jittered hex centres), so borders
// are smooth curves at any zoom. Each region is cut into territories by the hex side it faces from its
// centre; the palette has one colour per territory (and one per sea), rewritten by the game on change.
// Rivers are drawn along region borders whose hex side carries a river.
shader_type spatial;
render_mode unshaded, cull_back;

uniform sampler2D palette : filter_nearest;   // row 0: colour, a = water; row 1: highlight; row 2: terrain; row 3: owner (a = owned)
uniform sampler2D cells : filter_nearest;     // (W+4)x(H+4): centre.xy, weight, region id
uniform sampler2D cells2 : filter_nearest;    // (W+4)x(H+4): first slot, slots, river-side mask
uniform sampler2D warp : filter_linear;        // per-sample warp offsets
uniform sampler2D detail : filter_linear, repeat_enable;
uniform vec2 origin;
uniform float step_;
uniform vec2 nsamp;
uniform vec3 light_dir = vec3(-0.45, 1.0, 0.4);
uniform vec3 sand = vec3(0.86, 0.80, 0.62);
uniform vec3 river_col = vec3(0.24, 0.50, 0.78);
uniform float line_w = 0.035;
uniform int debug_mode = 0;
// 0 cel-shaded, 1 antique atlas, 2 watercolour, 3 flat board game, 4 relief + border ribbons, 5 night (glowing borders)
uniform int style = 0;
// 0 organic regions, 1 mini hexes: every territory is a clump of small hexes; only territory and region outlines show
uniform int hexmode = 0;
uniform float mh = 0.19;
uniform sampler2D fogtex : filter_nearest;
uniform sampler2D mhdata : filter_nearest;   // per mini-hex: RG slot, BA region cell + 2
uniform ivec2 mhlo;
uniform int fog_on = 0;

varying float vcoast;
varying vec3 wpos;

const float SQ3 = 1.7320508;
// territory of each hex side (E, NE, NW, W, SW, SE) for regions of 2..5 territories
const int SIDES[24] = int[24](0, 0, 0, 1, 1, 1,   0, 0, 1, 1, 2, 2,   0, 0, 1, 2, 2, 3,   0, 0, 1, 2, 3, 4);

ivec2 to_cell(vec2 p) {
	float q = SQ3 / 3.0 * p.x - p.y / 3.0;
	float r = 2.0 / 3.0 * p.y;
	float s = -q - r;
	float rq = round(q); float rr = round(r); float rs = round(s);
	float dq = abs(rq - q); float dr = abs(rr - r); float ds = abs(rs - s);
	if (dq > dr && dq > ds) { rq = -rr - rs; } else if (dr > ds) { rr = -rq - rs; }
	int row = int(rr);
	return ivec2(int(rq) + (row - (row & 1)) / 2, row);
}

bool s_mtn(vec3 t) { return abs(t.r - t.g) < 0.04 && abs(t.g - t.b) < 0.05 && t.r > 0.5; }

ivec2 clampc(ivec2 c) {
	ivec2 sz = textureSize(cells, 0);
	return clamp(c + ivec2(2), ivec2(0), sz - ivec2(1));
}

vec4 cell(ivec2 c) { return texelFetch(cells, clampc(c), 0); }
vec4 cell2(ivec2 c) { return texelFetch(cells2, clampc(c), 0); }

int slot_of(ivec2 c, vec2 q, vec2 centre) {
	vec4 e = cell2(c);
	int k = int(e.y + 0.5);
	if (k <= 1) return int(e.x + 0.5);
	vec2 v = q - centre;
	float a = degrees(atan(v.y, v.x));
	int d = int(mod(round(-a / 60.0), 6.0));
	return int(e.x + 0.5) + SIDES[(k - 2) * 6 + d];
}

vec2 hex_centre(ivec2 c) { return vec2(SQ3 * (float(c.x) + 0.5 * float(c.y & 1)), 1.5 * float(c.y)); }

void vertex() {
	vcoast = UV.y;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (fog_on == 1 && hexmode == 1) {
		// unexplored land is blank paper: flatten it so its relief doesn't give the map away
		vec2 c = UV2;    // the mini-hex this vertex belongs to
		float fv = textureLod(fogtex, ((c - origin) / step_ + 0.5) / nsamp, 0.0).r;
		if (fv < 0.25) { VERTEX.y = 0.02; wpos.y = 0.02; }
	}
}

vec2 warp_at(vec2 p) { return texture(warp, ((p - origin) / step_ + 0.5) / nsamp).rg; }

// mini-hex data: palette slot and its region's hex cell
int mh_slot(ivec2 c, out ivec2 g) {
	ivec2 sz = textureSize(mhdata, 0);
	vec4 d = texelFetch(mhdata, clamp(c - mhlo, ivec2(0), sz - ivec2(1)), 0);
	ivec4 b = ivec4(round(d * 255.0));
	g = ivec2(b.b - 2, b.a - 2);
	return b.r + 256 * b.g;
}

// region id of a warped point (power diagram over the 7 nearest cells); also its site and cell
float assign(vec2 q, out vec2 cen, out ivec2 kc) {
	ivec2 c0 = to_cell(q);
	int odd = c0.y & 1;
	ivec2 nb[7] = ivec2[7](ivec2(0, 0), ivec2(1, 0), ivec2(odd, -1), ivec2(odd - 1, -1), ivec2(-1, 0), ivec2(odd - 1, 1), ivec2(odd, 1));
	float d1 = 1e9; float id1 = -1.0; cen = vec2(0.0); kc = c0;
	for (int i = 0; i < 7; i++) {
		ivec2 cc = c0 + nb[i];
		vec4 e = cell(cc);
		float d = dot(q - e.xy, q - e.xy) - e.z;
		if (d < d1) { d1 = d; id1 = e.w; cen = e.xy; kc = cc; }
	}
	return id1;
}

// neighbour direction index (E=0 ... SE=5) from cell a to cell b, -1 if not neighbours
int dir_to(ivec2 a, ivec2 b) {
	int odd = a.y & 1;
	ivec2 d = b - a;
	if (d == ivec2(1, 0)) return 0;
	if (d == ivec2(odd, -1)) return 1;
	if (d == ivec2(odd - 1, -1)) return 2;
	if (d == ivec2(-1, 0)) return 3;
	if (d == ivec2(odd - 1, 1)) return 4;
	if (d == ivec2(odd, 1)) return 5;
	return -1;
}

void fragment() {
	vec2 p = wpos.xz;
	vec2 q; vec2 c1; vec2 c2; ivec2 k1; ivec2 k2;
	float bd; float td; int sl; int sl2; bool inner_edge; bool lake_edge;
	vec4 base; vec4 hl; vec4 e1; int kk; bool water; bool shore;
	vec2 fogp = p;
	if (hexmode == 1) {
		// mini hexes: every small hex carries its territory slot and region cell in a data texture
		ivec2 cc = to_cell(p / mh);
		vec2 pc = hex_centre(cc) * mh;
		fogp = pc;
		ivec2 g1;
		sl = mh_slot(cc, g1);
		q = p; c1 = pc; k1 = g1;
		base = texelFetch(palette, ivec2(sl, 0), 0);
		hl = texelFetch(palette, ivec2(sl, 1), 0);
		water = base.a > 0.5;
		e1 = cell2(k1);
		kk = int(e1.y + 0.5);
		bd = 9.0; td = 9.0; sl2 = sl; k2 = k1; c2 = c1;
		int slt = sl;
		for (int i = 0; i < 6; i++) {
			float a = radians(60.0 * float(i));
			vec2 dv = vec2(cos(a), sin(a));
			ivec2 cn = to_cell((pc + dv * mh * SQ3) / mh);
			ivec2 gn;
			int sn = mh_slot(cn, gn);
			float ed = mh * SQ3 * 0.5 - dot(p - pc, dv);
			if (gn != g1) {
				if (ed < bd) { bd = ed; sl2 = sn; k2 = gn; }
			} else if (sn != sl) {
				if (ed < td) { td = ed; slt = sn; }
			}
		}
		shore = water != (texelFetch(palette, ivec2(sl2, 0), 0).a > 0.5);
		inner_edge = td < 8.0;
		lake_edge = inner_edge && (water != (texelFetch(palette, ivec2(slt, 0), 0).a > 0.5));
	} else {
		vec2 uvw = ((p - origin) / step_ + 0.5) / nsamp;
		q = p + texture(warp, uvw).rg;
		ivec2 c0 = to_cell(q);
		int odd = c0.y & 1;
		ivec2 nb[7] = ivec2[7](ivec2(0, 0), ivec2(1, 0), ivec2(odd, -1), ivec2(odd - 1, -1), ivec2(-1, 0), ivec2(odd - 1, 1), ivec2(odd, 1));
		float d1 = 1e9; float d2 = 1e9;
		float id1 = -1.0; float id2 = -1.0;
		c1 = vec2(0.0); c2 = vec2(0.0);
		k1 = c0; k2 = c0;
		for (int i = 0; i < 7; i++) {
			ivec2 cc = c0 + nb[i];
			vec4 e = cell(cc);
			float d = dot(q - e.xy, q - e.xy) - e.z;
			if (d < d1) {
				if (abs(e.w - id1) > 0.5) { d2 = d1; id2 = id1; c2 = c1; k2 = k1; }
				d1 = d; id1 = e.w; c1 = e.xy; k1 = cc;
			} else if (d < d2 && abs(e.w - id1) > 0.5) {
				d2 = d; id2 = e.w; c2 = e.xy; k2 = cc;
			}
		}
		// distance from q to the bisector between the two best sites (power diagram)
		bd = (d2 - d1) / (2.0 * max(length(c2 - c1), 1e-3));
		sl = slot_of(k1, q, c1);
		base = texelFetch(palette, ivec2(sl, 0), 0);
		hl = texelFetch(palette, ivec2(sl, 1), 0);
		sl2 = slot_of(k2, q, c2);
		water = base.a > 0.5;
		shore = water != (texelFetch(palette, ivec2(sl2, 0), 0).a > 0.5);
		// territory borders inside a region: distance to the nearest sector edge
		vec2 vv = q - c1;
		float ang = degrees(atan(vv.y, vv.x));
		float rel = mod(-ang + 30.0, 60.0);                // 0..60 inside the sector
		float edge_a = radians(min(rel, 60.0 - rel));
		td = length(vv) * sin(edge_a);
		float other = mod(round(-ang / 60.0) + (rel < 30.0 ? -1.0 : 1.0), 6.0);
		e1 = cell2(k1);
		kk = int(e1.y + 0.5);
		inner_edge = kk > 1 && SIDES[(kk - 2) * 6 + int(mod(round(-ang / 60.0), 6.0))] != SIDES[(kk - 2) * 6 + int(other)];
		vec4 base_o = texelFetch(palette, ivec2(int(e1.x + 0.5) + (kk > 1 ? SIDES[(kk - 2) * 6 + int(other)] : 0), 0), 0);
		lake_edge = inner_edge && (water != (base_o.a > 0.5));
	}
	vec2 v = q - c1;
	vec3 l = normalize((VIEW_MATRIX * vec4(normalize(light_dir), 0.0)).xyz);
	float nd = dot(normalize(NORMAL), l);
	float cel = nd > 0.72 ? 1.0 : (nd > 0.45 ? 0.86 : 0.7);
	float det = texture(detail, p * 0.35).r;
	vec3 col = base.rgb;
	if (water) {
		float w = sin(p.x * 2.7 + TIME * 0.7 + sin(p.y * 1.3)) * sin(p.y * 3.1 - TIME * 0.5);
		col *= 0.94 + 0.1 * step(0.75, w);
		float sh = shore ? bd : (lake_edge ? td : 9.0);
		col = mix(col * 1.4 + vec3(0.03, 0.07, 0.07), col, smoothstep(0.05, 0.45, min(sh, vcoast * step_)));
		if ((shore && bd < 0.07) || (lake_edge && td < 0.05)) col = mix(col, vec3(0.92, 0.95, 0.93), 0.55);
		cel = 1.0;
	} else {
		col *= 0.9 + 0.2 * det;
		if (shore) col = mix(sand, col, smoothstep(0.05, 0.14, bd));
		if (lake_edge) col = mix(sand, col, smoothstep(0.04, 0.1, td));
	}
	col *= cel;
	float line = 1.0 - smoothstep(line_w * 0.5, line_w, bd);
	float lw = water ? (shore ? 0.0 : 0.18) : (shore ? 0.55 : 0.85);
	col = mix(col, col * 0.3, line * lw);
	// thin, lighter lines between the territories of one region
	if (inner_edge && !water && !lake_edge) col = mix(col, col * 0.55, (1.0 - smoothstep(0.016, 0.03, td)) * 0.8);
	// rivers along hex sides
	int dr = dir_to(k1, k2);
	if (dr >= 0 && !water) {
		int mask = int(e1.z + 0.5);
		if (((mask >> dr) & 1) == 1) {
			float rw = 1.0 - smoothstep(0.045, 0.075, bd);
			col = mix(col, river_col * (0.95 + 0.1 * sin(p.x * 9.0 + TIME)), rw);
		}
	}
	float rim = (1.0 - smoothstep(line_w, line_w * 4.0, bd)) * hl.a;
	col = mix(col, hl.rgb, rim * 0.9);
	col = mix(col, hl.rgb, hl.a * 0.16);
	if (style != 0) {
		vec3 terr = texelFetch(palette, ivec2(sl, 2), 0).rgb;
		vec4 own = texelFetch(palette, ivec2(sl, 3), 0);
		vec4 own2 = texelFetch(palette, ivec2(sl2, 3), 0);
		bool owner_edge = own.a > 0.5 && (own2.a < 0.5 || distance(own.rgb, own2.rgb) > 0.02);
		float edge = 1.0 - smoothstep(line_w * 0.4, line_w, bd);
		float tedge = (inner_edge && !lake_edge) ? 1.0 - smoothstep(0.012, 0.022, td) : 0.0;
		float sh = shore ? bd : 9.0;
		if (style == 1) {          // antique atlas: parchment, ink, coloured washes along borders
			vec3 paper = vec3(0.91, 0.86, 0.72) * (0.93 + 0.1 * det);
			if (water) {
				col = vec3(0.70, 0.76, 0.74) * (0.95 + 0.06 * det);
				float ripple = step(0.55, fract(sh * 22.0)) * (1.0 - smoothstep(0.08, 0.32, sh));
				col = mix(col, vec3(0.30, 0.26, 0.20), ripple * 0.5);
			} else {
				col = mix(paper, terr, 0.18);
				if (own.a > 0.5) col = mix(col, own.rgb, 0.16 + 0.5 * (1.0 - smoothstep(0.0, 0.22, bd)) * (owner_edge ? 1.0 : 0.35));
				if (s_mtn(terr)) col = mix(col, vec3(0.35, 0.28, 0.2), step(0.7, fract((p.x + p.y) * 18.0)) * 0.35);
				col = mix(col, vec3(0.25, 0.18, 0.1), edge * 0.85);
				col = mix(col, vec3(0.35, 0.27, 0.18), tedge * step(0.5, fract(length(v) * 14.0)) * 0.7);
				if (shore) col = mix(vec3(0.2, 0.15, 0.1), col, smoothstep(0.012, 0.03, bd));
			}
		} else if (style == 2) {   // watercolour: pigment pools at the edges, soft borders
			vec3 paper = vec3(0.97, 0.95, 0.9);
			float gran = 0.85 + 0.3 * det;
			if (water) {
				col = mix(paper, vec3(0.45, 0.62, 0.78), 0.55 * gran + 0.25 * (1.0 - smoothstep(0.0, 0.5, sh)));
			} else {
				vec3 pig = own.a > 0.5 ? own.rgb : terr;
				float pool = 1.0 - smoothstep(0.0, 0.16, bd);
				col = mix(paper, pig, (own.a > 0.5 ? 0.42 : 0.3) * gran + pool * 0.35);
				col = mix(col, col * 0.82, tedge * 0.5);
				col *= 0.96 + 0.04 * cel;
			}
		} else if (style == 3) {   // flat board game: flat colours, thick white borders
			if (water) {
				col = vec3(0.38, 0.66, 0.86);
				if (shore && sh < 0.05) col = vec3(0.95);
			} else {
				col = own.a > 0.5 ? mix(own.rgb, vec3(1.0), 0.18) : mix(terr, vec3(1.0), 0.25);
				col = mix(col, vec3(1.0), edge);
				col = mix(col, vec3(1.0), tedge * step(0.45, fract(length(v) * 10.0)) * 0.85);
			}
		} else if (style == 4) {   // relief: natural terrain, ownership as ribbons inside the border
			if (water) {
				col = mix(vec3(0.20, 0.42, 0.55), vec3(0.42, 0.68, 0.74), 1.0 - smoothstep(0.0, 0.4, sh));
			} else {
				vec3 nat = terr * (0.8 + 0.3 * det);
				float shade = clamp(dot(normalize(NORMAL), l) * 1.2, 0.35, 1.15);
				col = nat * shade;
				col = mix(col, col * 0.55, edge * 0.6);
				if (own.a > 0.5) {
					float ribbon = (1.0 - smoothstep(0.05, 0.09, bd)) * (1.0 - smoothstep(0.0, 0.02, line_w * 0.5 - bd + 0.02));
					col = mix(col, own.rgb, (1.0 - smoothstep(0.045, 0.085, bd)) * (owner_edge ? 0.9 : 0.25));
					col = mix(col, own.rgb, 0.1);
				}
			}
		} else if (style == 5) {   // night: dark land, glowing borders
			if (water) {
				col = vec3(0.02, 0.04, 0.07) + vec3(0.0, 0.25, 0.3) * step(0.97, fract(p.x * 2.0)) * 0.2 + vec3(0.0, 0.25, 0.3) * step(0.97, fract(p.y * 2.0)) * 0.2;
				if (shore) col += vec3(0.1, 0.4, 0.5) * (1.0 - smoothstep(0.0, 0.06, sh));
			} else {
				col = terr * 0.22 * (0.85 + 0.3 * det) * cel;
				if (own.a > 0.5) {
					col += own.rgb * 0.12;
					col += own.rgb * (1.0 - smoothstep(0.0, 0.07, bd)) * (owner_edge ? 1.1 : 0.3);
				}
				col += vec3(0.25) * tedge * 0.25;
			}
		}
		else if (style == 6) {   // euro cardboard: printed board, linen stock, wooden pieces
			vec3 stock = vec3(0.93, 0.89, 0.80);
			float linen = 0.955 + 0.025 * sin(p.x * 140.0 + det * 3.0) + 0.025 * sin(p.y * 140.0 + det * 3.0);
			if (water) {
				col = mix(vec3(0.50, 0.66, 0.72), vec3(0.66, 0.79, 0.82), 1.0 - smoothstep(0.0, 0.35, sh));
				col = mix(col, vec3(0.42, 0.57, 0.64), step(0.82, fract(sh * 9.0)) * (1.0 - smoothstep(0.1, 0.5, sh)) * 0.6);
				if (shore) col = mix(vec3(0.97, 0.95, 0.9), col, smoothstep(0.012, 0.026, sh));
			} else {
				bool neutral = own.a > 0.5 && abs(own.r - 0.55) < 0.02 && abs(own.b - 0.62) < 0.02;
				col = (own.a > 0.5 && !neutral) ? mix(own.rgb, stock, 0.22) : mix(terr, stock, 0.3);
				col *= 0.92 + 0.08 * det;
				if (own.a > 0.5 && owner_edge && !neutral) col = mix(col, own.rgb * 0.7, (1.0 - smoothstep(0.02, 0.06, bd)));
				col = mix(col, vec3(0.97, 0.95, 0.9), (1.0 - smoothstep(0.018, 0.03, bd)) * 0.7);
				col = mix(col, vec3(0.2, 0.16, 0.12), edge * 0.9);
				col = mix(col, vec3(0.3, 0.25, 0.2), tedge * step(0.5, fract(length(v) * 16.0)) * 0.55);
			}
			col *= linen;
		}
		else if (style == 7) {   // field manual: watercolour washes, pen-and-ink lines, hatched relief, laid paper
			vec3 paper = vec3(0.95, 0.91, 0.83);
			vec3 ink = vec3(0.17, 0.15, 0.13);
			float grain = texture(detail, p * 2.3).r;
			float blot = texture(detail, p * 0.13 + vec2(0.37, 0.71)).r;
			float wob = (texture(detail, p * 1.1 + vec2(0.5)).r - 0.5) * 0.02;
			float bdw = bd + wob;
			float tdw = td + wob * 0.6;
			float fib = 0.975 + 0.025 * sin(p.y * 90.0 + grain * 5.0);
			if (water) {
				col = mix(paper, vec3(0.60, 0.68, 0.72), 0.34 + 0.18 * blot);
				col *= 0.95 + 0.08 * grain;
				float rr = abs(fract(sh * 8.0 + wob * 4.0) - 0.5);
				float ripple = (1.0 - smoothstep(0.035, 0.07, 0.5 - rr)) * (1.0 - smoothstep(0.12, 0.42, sh));
				col = mix(col, ink, ripple * 0.45);
				if (shore) col = mix(col, ink, 1.0 - smoothstep(0.008, 0.02, bdw));
				if (lake_edge) col = mix(col, ink, 1.0 - smoothstep(0.008, 0.02, tdw));
			} else {
				bool neutral = own.a > 0.5 && abs(own.r - 0.55) < 0.02 && abs(own.b - 0.62) < 0.02;
				bool owned = own.a > 0.5 && !neutral;
				vec3 pig = owned ? own.rgb : mix(terr, vec3(0.80, 0.74, 0.55), 0.35);
				pig = mix(pig, vec3(dot(pig, vec3(0.333))), owned ? 0.25 : 0.1);
				float wash = (owned ? 0.42 : (neutral ? 0.16 : 0.12)) * (0.65 + 0.7 * blot);
				float pool = (1.0 - smoothstep(0.0, 0.09, bd)) * (owned ? (owner_edge ? 0.35 : 0.12) : 0.05);
				col = mix(paper, pig, clamp(wash + pool, 0.0, 0.85));
				col = mix(col, col * 0.86, (1.0 - smoothstep(0.0, 0.025, abs(bd - 0.09))) * pool * 2.0);
				col *= 0.95 + 0.07 * grain;
				float dark = clamp(1.0 - nd, 0.0, 1.0);
				float h1 = smoothstep(0.40, 0.47, abs(fract(dot(p, vec2(0.7071, 0.7071)) * 24.0 + wob * 9.0) - 0.5));
				float h2 = smoothstep(0.40, 0.47, abs(fract(dot(p, vec2(0.7071, -0.7071)) * 24.0 + wob * 9.0) - 0.5));
				float m = s_mtn(terr) ? 0.25 : 0.0;
				float hatch = h1 * smoothstep(0.2, 0.32, dark + m) + h2 * smoothstep(0.38, 0.5, dark + m * 0.6);
				col = mix(col, ink, hatch * 0.5);
				if (shore) col = mix(col, paper, (1.0 - smoothstep(0.02, 0.06, bd)) * 0.5);
				float bline = 1.0 - smoothstep(0.006, 0.016, bdw);
				col = mix(col, ink, bline * (shore ? 1.0 : (owner_edge ? 0.95 : 0.7)));
				if (owned && owner_edge && !shore) col = mix(col, own.rgb * 0.55, (1.0 - smoothstep(0.004, 0.012, abs(bdw - 0.04))) * 0.6);
				float tl = (inner_edge && !lake_edge) ? (1.0 - smoothstep(0.004, 0.011, tdw)) * (hexmode == 1 ? 0.55 : step(0.42, fract(length(v) * 11.0 + wob * 6.0))) : 0.0;
				col = mix(col, ink, tl * 0.6);
				if (lake_edge) col = mix(col, ink, 1.0 - smoothstep(0.008, 0.02, tdw));
			}
			col *= fib;
		}
		if (dr >= 0 && !water && ((int(e1.z + 0.5) >> dr) & 1) == 1) {
			float rw = style == 7 ? (1.0 - smoothstep(0.018, 0.03, bd)) * 0.85 : 1.0 - smoothstep(0.04, 0.07, bd);
			vec3 rc = style == 7 ? vec3(0.32, 0.42, 0.52) : style == 6 ? vec3(0.42, 0.62, 0.74) : style == 5 ? vec3(0.78, 0.82, 0.95) : (style == 1 ? vec3(0.32, 0.42, 0.5) : (style == 3 ? vec3(0.38, 0.66, 0.86) : river_col));
			col = mix(col, rc, rw);
		}
		col = mix(col, hl.rgb, rim * 0.6 * float(hl.a > 0.9));
	}
	if (fog_on == 1) {
		float fv = texture(fogtex, ((fogp - origin) / step_ + 0.5) / nsamp).r;
		vec3 blank = style == 7 ? vec3(0.93, 0.89, 0.81) * (0.96 + 0.06 * texture(detail, p * 2.3).r) : vec3(0.16, 0.18, 0.21);
		float g = dot(col, vec3(0.333));
		if (fv < 0.25) col = blank;
		else if (fv < 0.75) col = mix(vec3(g), col, 0.35) * 0.82 + (style == 7 ? vec3(0.12, 0.11, 0.09) : vec3(0.03));
	}
	if (style == 7) { vec2 sc = SCREEN_UV - 0.5; col *= 1.0 - 0.35 * smoothstep(0.35, 0.75, length(sc * vec2(1.0, 0.8))); }
	ALBEDO = col;
	if (debug_mode == 1) ALBEDO = vec3(float(kk) / 5.0, float(sl % 7) / 7.0, inner_edge ? 1.0 : 0.0);
}
