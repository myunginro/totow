// MultiMesh terrain tiles, as built by map3d/tiles/terrain_tiles.gd.
// Mesh vertex COLOR = albedo (sRGB). INSTANCE_CUSTOM = (fog / 2, owner r, g, b): fog 0, 0.5, 1 = unexplored,
// explored, in sight; owner rgb black = unowned. MultiMesh.use_colors must be ON with every instance
// Color.WHITE: Godot multiplies instance colour into vertex COLOR (so it cannot carry a separate tint), and the
// Compatibility renderer draws vertex colours black with custom data but no instance colours.
// Cost: the slow-changing things (blots, cloud shadow, fog) are worked out per vertex.
shader_type spatial;
render_mode cull_back, specular_disabled;

#include "res://map3d/fx/paper.gdshaderinc"
#include "res://map3d/fx/light.gdshaderinc"
#include "res://map3d/fx/sea.gdshaderinc"
#include "res://map3d/fx/edge.gdshaderinc"

uniform float owner_strength : hint_range(0.0, 1.0) = 0.4;
uniform float hatch_amount : hint_range(0.0, 1.0) = 0.45;
uniform float contour_amount : hint_range(0.0, 1.0) = 0.35;
uniform float contour_step = 0.06;
// unexplored tiles are pressed flat so their relief does not give the map away
uniform bool flatten_unexplored = true;
uniform float flat_y = 0.02;
// hexes placed below this height are water: their pale ground is repainted as sea, dark ink marks are kept
uniform float water_below = -0.03;
uniform float relief_on = 0.0;             // 1: bend the land tiles over the smooth elevation surface
uniform sampler2D relief_tex : filter_nearest, repeat_disable;    // Relief.data_image
uniform vec2 relief_lo;                    // MiniHex.lo
uniform float relief_r = 0.19;             // mini-hex radius
uniform float relief_plateau = 0.55;
uniform float height_tint : hint_range(0.0, 1.0) = 1.0;    // hypsometric colouring
uniform float slope_shade : hint_range(0.0, 1.0) = 0.42;

varying vec3 wpos;
varying vec3 wnrm;
varying flat float vfog;
varying flat float vwater;
varying flat vec3 vtint;
varying vec3 vwash;     // x: thin (paper shows), y: pooled, z: cloud light
varying float vdrop;    // elevation mode: -1 on ground, -2 on things standing on it, else the height of a riser

ivec2 hex_cell(vec2 p) {
	p /= relief_r;
	float q = 0.57735027 * p.x - p.y / 3.0;
	float r = 2.0 / 3.0 * p.y;
	float s = -q - r;
	float rq = round(q), rr = round(r), rs = round(s);
	float dq = abs(rq - q), dr = abs(rr - r), ds = abs(rs - s);
	if (dq > dr && dq > ds) rq = -rr - rs;
	else if (dr > ds) rr = -rq - rs;
	int row = int(rr);
	return ivec2(int(rq) + (row - (row & 1)) / 2, row);
}

vec2 hex_centre(ivec2 c) {
	return vec2(1.7320508 * (float(c.x) + 0.5 * float(c.y & 1)), 1.5 * float(c.y)) * relief_r;
}

// MiniHex.ground()
float hex_ground(ivec2 c, vec2 p) {
	ivec2 at = c - ivec2(relief_lo);
	ivec2 size = textureSize(relief_tex, 0);
	if (at.x < 0 || at.y < 0 || at.x * 2 >= size.x || at.y >= size.y) return -0.06;
	vec4 m = texelFetch(relief_tex, ivec2(at.x * 2, at.y), 0);
	vec4 n = texelFetch(relief_tex, ivec2(at.x * 2 + 1, at.y), 0);
	float corner[6] = float[](m.g, m.b, m.a, n.r, n.g, n.b);
	vec2 q = p - hex_centre(c);
	int k = int(mod(floor((atan(q.y, q.x + 1e-7) + PI / 6.0) / (PI / 3.0)), 6.0));
	float a0 = -PI / 6.0 + float(k) * PI / 3.0;
	vec2 a = vec2(cos(a0), sin(a0)) * relief_r;
	vec2 b = vec2(cos(a0 + PI / 3.0), sin(a0 + PI / 3.0)) * relief_r;
	float det = a.x * b.y - a.y * b.x;
	float u = (q.x * b.y - q.y * b.x) / det;
	float v = (a.x * q.y - a.y * q.x) / det;
	float t = u + v;
	if (t <= relief_plateau) return m.r;
	float rim = mix(corner[k], corner[(k + 1) % 6], clamp(v / t, 0.0, 1.0));
	return mix(m.r, rim, clamp((t - relief_plateau) / (1.0 - relief_plateau), 0.0, 1.0));
}

void vertex() {
	vtint = INSTANCE_CUSTOM.gba;
	if (fog_mode == 1) {
		vfog = INSTANCE_CUSTOM.r;
	} else if (fog_mode == 2) {
		vfog = textureLod(fog_tex, (MODEL_MATRIX[3].xz - fog_origin) / fog_size, 0.0).r;    // whole tile at once
	} else {
		vfog = fog_mode == 3 ? fog_value : 1.0;
	}
	vwater = MODEL_MATRIX[3].y < water_below ? 1.0 : 0.0;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vdrop = -2.0;
	if (relief_on > 0.5 && vwater < 0.5) {
		ivec2 cell = hex_cell(MODEL_MATRIX[3].xz);
		float ground = hex_ground(cell, w.xz);
		float y;
		if (VERTEX.y < -0.0005) {
			// a riser ("skirt" part, side 0 of its basis): its foot (y = -1) meets the neighbour across that side
			vec2 out_ = normalize(MODEL_MATRIX[0].xz);
			float there = hex_ground(hex_cell(MODEL_MATRIX[3].xz + out_ * relief_r * 1.7320508), w.xz);
			vdrop = ground - min(ground, there);
			y = VERTEX.y < -0.5 ? ground - vdrop : ground;
		} else {
			y = ground + (w.y - MODEL_MATRIX[3].y);
			if (VERTEX.y < 0.013) vdrop = -1.0;
			if (VERTEX.y > 0.0005 && VERTEX.y < 0.013) y += 0.004;    // decals must not sink where the ground bends
		}
		VERTEX.y += (y - w.y) / max(length(MODEL_MATRIX[1].xyz), 0.001);
		w.y = y;
	}
	// relief is pressed into the sheet where nothing is known, and settles where the drawing fades out
	float sink = vfog < 0.25 && flatten_unexplored ? 1.0 : smoothstep(0.05, 0.75, fx_edge(w.xz));
	if (sink > 0.0 && w.y > flat_y) {
		VERTEX.y -= (w.y - flat_y) * sink / max(length(MODEL_MATRIX[1].xyz), 0.001);
		w.y = mix(w.y, flat_y, sink);
		wnrm = normalize(mix(wnrm, vec3(0.0, 1.0, 0.0), sink));
	}
	wpos = w;
	float blot = (textureLod(grain_tex, w.xz * 0.11, 0.0).g - 0.5) * 1.4 + (textureLod(grain_tex, w.xz * 0.37 + vec2(0.5, 0.2), 0.0).g - 0.5) * 0.8;
	float a = textureLod(grain_tex, w.xz * 0.028 + TIME * vec2(0.0045, 0.0021), 0.0).g;
	float b = textureLod(grain_tex, w.xz * 0.064 - TIME * vec2(0.0032, 0.0047) + vec2(0.4), 0.0).g;
	vwash = vec3(clamp(blot, 0.0, 1.0), clamp(-blot, 0.0, 1.0), 1.0 - cloud_amount * smoothstep(0.50, 0.68, a * 0.65 + b * 0.35));
}

void fragment() {
	float k = vfog < 0.25 ? 1.0 : fx_edge(wpos.xz);
	vec3 lit = vec3(0.0);
	if (k < 1.0) {
		vec3 col = COLOR.rgb;
		float strength = dot(vtint, vec3(1.0)) > 0.01 ? owner_strength : 0.0;
		vec3 n = wnrm;
		if (relief_on > 0.5 && vwater < 0.5) {
			// crisp facets: the true face normal
			vec3 fn = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
			if (dot(fn, VIEW) < 0.0) fn = -fn;
			NORMAL = fn;
			n = normalize((INV_VIEW_MATRIX * vec4(fn, 0.0)).xyz);
		}
		float flatness = smoothstep(0.55, 0.8, n.y);
		if (vwater > 0.5 && dot(col, vec3(0.30, 0.55, 0.15)) > 0.575 && col.b > col.r + 0.02) {
			col = fx_sea(wpos.xz, TIME, false);
			strength = 0.0;
		} else {
			float fine = fx_grain(wpos.xz * 0.9).r;
			col = mix(col, paper_col, vwash.x * wash_amount * 0.8);
			col *= (1.0 - vwash.y * wash_amount) * (1.0 + (fine - 0.5) * grain_amount * 2.0);
			if (strength > 0.0) {
				// a glaze that mostly keeps the lightness of the ground beneath, so terrain still reads through it;
				// grey tints (land no player holds) barely mark it, as the borders carry that
				float luma = dot(col, vec3(0.30, 0.55, 0.15));
				float keep = luma / max(dot(vtint, vec3(0.30, 0.55, 0.15)), 0.12);
				vec3 glaze = vtint * mix(keep, 0.55 + 0.75 * luma, 0.3);
				float chroma = max(vtint.r, max(vtint.g, vtint.b)) - min(vtint.r, min(vtint.g, vtint.b));
				strength *= mix(0.25, 1.0, smoothstep(0.06, 0.35, chroma));
				col = mix(col, glaze, clamp(strength * (1.0 + (vwash.y - vwash.x) * 0.5), 0.0, 0.9));
			}
			float earthy = 1.0;
			if (relief_on > 0.5) {
				// low ground greener and darker, high ground paler and warmer
				float low = 1.0 - smoothstep(0.02, 0.17, wpos.y);
				float high = smoothstep(0.2, 0.62, wpos.y);
				col *= mix(vec3(1.0), vec3(0.84, 0.92, 0.88), low * height_tint);
				col = mix(col, col * vec3(1.03, 0.99, 0.92), high * height_tint);
				// light from the north-west: slopes facing it brighten, the others fall into shade
				float lit = dot(n, normalize(vec3(-0.55, 0.65, -0.52))) - 0.65;
				float steep = 1.0 - n.y;
				col *= 1.0 + clamp(lit, -0.6, 0.3) * slope_shade * smoothstep(0.0, 0.12, steep) - steep * 0.12;
				// ground slopes are not walls; risers only show as earth when they are tall
				if (vdrop > -1.5) earthy = vdrop < -0.5 ? 0.0 : smoothstep(0.05, 0.16, vdrop);
				if (vdrop >= 0.0) col *= 0.86;
			}
			// walls: an earth section, hatched like a map's escarpment
			if (flatness < 1.0) {
				float wall = (1.0 - flatness) * earthy;
				vec3 earth = mix(col, vec3(0.55, 0.44, 0.31), 0.4);
				float u = dot(wpos.xz, vec2(-n.z, n.x)) * 38.0 + wpos.y * 38.0;
				float aa = fwidth(u);
				float h = smoothstep(0.34 - aa, 0.34 + aa, abs(fract(u) - 0.5));
				h = mix(h, 0.32, smoothstep(0.3, 0.8, aa));    // fade to its average tone far away
				col = mix(col, mix(earth, ink_col, h * hatch_amount), wall);
			}
			// pen contours on slopes (flat tops and vertical walls get none)
			float slope = smoothstep(0.015, 0.1, 1.0 - n.y) * flatness;
			if (slope > 0.0) {
				float f = wpos.y / contour_step;
				float line = 1.0 - smoothstep(0.0, fwidth(f) * 1.5 + 0.02, abs(fract(f + 0.5) - 0.5));
				col = mix(col, ink_col, line * slope * contour_amount * (relief_on > 0.5 ? 0.45 : 1.0));
			}
		}
		col *= vwash.z;
		if (vfog < 0.75) col = fx_stale(col);
		lit = col;
	}
	ALBEDO = lit * (1.0 - k);
	EMISSION = k > 0.0 ? fx_edge_paper(wpos.xz) * k : vec3(0.0);
}
