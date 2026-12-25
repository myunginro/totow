// Painted sea, shared by water.gdshader, tile.gdshader (water hexes) and the terrain shader.
// Include after paper.gdshaderinc.
uniform vec3 deep_col = vec3(0.50, 0.62, 0.66);
uniform vec3 shallow_col = vec3(0.64, 0.72, 0.70);
// coast distance (materials.gd: shore_texture): r = distance from land / shore_range
uniform sampler2D shore_tex : hint_default_white, filter_linear, repeat_disable;
uniform vec2 shore_origin = vec2(0.0);
uniform vec2 shore_size = vec2(0.0);
uniform float shore_range = 1.5;
uniform float wave_amount : hint_range(0.0, 1.0) = 0.55;
uniform float grid_step = 4.0;             // faint graticule, 0 = none

// world distance to land, capped at shore_range (and = shore_range when there is no coast texture)
float fx_shore(vec2 p) {
	if (shore_size.x <= 0.0) return shore_range;
	return textureLod(shore_tex, (p - shore_origin) / shore_size, 0.0).r * shore_range;
}

float fx_line(float d, float w) {
	float px = max(fwidth(d), 1e-5);
	return (1.0 - smoothstep(w - px, w + px, abs(d))) * clamp(2.0 * w / px, 0.0, 1.0);
}

// rings: draw the echoing coast lines (leave off where the geometry already has them)
vec3 fx_sea(vec2 p, float t, bool rings) {
	float sd = fx_shore(p);
	float broad = fx_grain(p * 0.051 + t * vec2(0.003, 0.0015)).g;
	float drift = fx_grain(p * 0.17 - t * vec2(0.004, 0.006)).g;
	float depth = shore_size.x > 0.0 ? smoothstep(0.0, shore_range, sd + (drift - 0.5) * 0.9) : 0.55 + (drift - 0.5) * 0.8;
	vec3 col = mix(shallow_col, deep_col, clamp(depth, 0.0, 1.0));
	col *= 1.0 + (fx_grain(p * 0.9).r - 0.5) * 0.09;
	col = mix(col, paper_col, clamp((broad - 0.56) * 1.0, 0.0, 0.16));
	if (rings && sd < shore_range * 0.98) {
		float wob = (drift - 0.5) * 0.07;
		col = mix(col, paper_col, (1.0 - smoothstep(0.02, 0.12, sd + wob)) * 0.7);
		float ink = 0.0;
		for (int i = 1; i <= 3; i++) {
			float at = 0.13 * float(i) + 0.012 * sin(t * 0.8 - float(i));
			ink += fx_line(sd + wob - at, 0.009) * (0.55 - 0.14 * float(i));
		}
		col = mix(col, ink_col, clamp(ink, 0.0, 1.0));
	}
	// pen wave marks: scattered in loose patches, never in rows, and gone before they can shimmer
	float near = 1.0 - smoothstep(0.012, 0.045, length(fwidth(p)) * 0.5);
	if (near > 0.0) {
		vec2 warp = vec2(fx_grain(p * 0.09).g, fx_grain(p * 0.09 + vec2(0.5)).g) - 0.5;
		vec2 q = (p + warp * 2.2) * vec2(1.15, 1.9);
		vec2 id = floor(q);
		float h1 = fract(sin(dot(id, vec2(127.1, 311.7))) * 43758.5453);
		float h2 = fract(sin(dot(id, vec2(269.5, 183.3))) * 43758.5453);
		vec2 f = fract(q) - 0.5 - vec2(h1 - 0.5, h2 - 0.5) * 0.55;
		f.x += 0.04 * sin(t * 0.7 + h1 * 30.0);
		float len = 0.10 + 0.13 * h2;
		float stroke = fx_line(f.y + 0.07 * cos(f.x * 13.0), 0.022) * (1.0 - smoothstep(len * 0.6, len, abs(f.x)));
		float patch_ = smoothstep(0.48, 0.62, fx_grain(p * 0.063 + vec2(0.2, 0.8)).g);
		float show = step(0.55, fract(h1 * 7.3 + h2)) * patch_ * near * smoothstep(0.35, 0.7, sd);
		col = mix(col, ink_col, stroke * show * wave_amount * 0.55);
	}
	if (grid_step > 0.0) {
		vec2 g = (fract(p / grid_step + 0.5) - 0.5) * grid_step;
		col = mix(col, ink_col, max(fx_line(g.x, 0.007), fx_line(g.y, 0.007)) * 0.16);
	}
	return col;
}
