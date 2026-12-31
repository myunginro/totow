// The scrap of parchment map round a region in the side panel: washes of land and sea that run out into the paper
// with a torn watercolour edge. TEXTURE, made by ui/region_map.gd: r how far from the region, g sea, b other borders.
shader_type canvas_item;

uniform vec2 px = vec2(360.0, 220.0);      // the size drawn, in interface units

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	return noise(p) * 0.6 + noise(p * 2.3 + 11.0) * 0.3 + noise(p * 5.1 + 29.0) * 0.1;
}

void fragment() {
	vec2 p = UV * px;
	vec2 wob = vec2(fbm(p / 13.0), fbm(p / 13.0 + 31.7)) - 0.5;
	vec4 t = texture(TEXTURE, UV + wob * 7.0 / px);
	float d = t.r * 64.0 + (fbm(p / 24.0 + 5.0) - 0.5) * 34.0 + (fbm(p / 6.0) - 0.5) * 9.0;
	float a = 1.0 - smoothstep(12.0, 31.0, d);
	vec2 e = min(p, px - p);
	a *= smoothstep(0.0, 9.0, min(e.x, e.y) + (fbm(p / 11.0 + 3.0) - 0.5) * 14.0);

	float wash = fbm(p / 38.0);
	vec3 col = mix(vec3(0.875, 0.820, 0.665), vec3(0.735, 0.760, 0.600), smoothstep(0.38, 0.66, wash));
	col = mix(col, vec3(0.640, 0.725, 0.730) + (wash - 0.5) * 0.08, smoothstep(0.40, 0.60, t.g));
	col = mix(col, vec3(0.27, 0.30, 0.30), (1.0 - smoothstep(0.04, 0.16, abs(t.g - 0.5))) * 0.55);
	col = mix(col, vec3(0.30, 0.25, 0.18), smoothstep(0.15, 0.6, t.b) * 0.45);
	col *= 1.0 - 0.13 * exp(-pow((d - 25.0) / 3.5, 2.0));      // pigment pools at the torn edge
	col += (hash(floor(p * 1.3)) - 0.5) * 0.055 + (noise(p / 2.6) - 0.5) * 0.045;
	COLOR = vec4(col, a * 0.95);
}
