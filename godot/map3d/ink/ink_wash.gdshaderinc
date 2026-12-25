// The ink-and-watercolour look shared by ground, props and pieces. All colours here are sRGB.
// The whole tone is worked out in light(), so materials use ambient_light_disabled and a single sun.
uniform sampler2D grain_tex : repeat_enable, filter_linear_mipmap;   // Materials.grain(): r fine, g broad

const float OUTLINE = 2.2;      // width of every outline, near or far, in pixels of a 900-line picture
const float DETAIL = 1.0;       // and of the finer strokes inside
const vec3 PAPER = vec3(0.945, 0.930, 0.890);
const vec3 INK = vec3(0.140, 0.122, 0.112);

vec3 ink_lin(vec3 c) {
	return pow(max(c, vec3(0.0)), vec3(2.2));
}

float ink_hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

// pig: pigment; t: light 0..1; np: wash noise coordinates; body: 0 thin wash .. 1 full pigment.
vec3 ink_wash(vec3 pig, float t, vec2 np, float body) {
	float n = textureLod(grain_tex, np, 0.0).g;
	float f = textureLod(grain_tex, np * 3.7 + vec2(0.3, 0.6), 0.0).r;
	float tw = t + (n - 0.5) * 0.30 + (f - 0.5) * 0.10;
	float lit = smoothstep(0.62, 0.86, tw);
	float shade = 1.0 - smoothstep(0.36, 0.46, tw);
	float deep = 1.0 - smoothstep(0.12, 0.24, tw);
	// thin washes: the paper shows through where the light falls and where the pigment ran out
	float thin = clamp(0.12 + 0.42 * lit + (n - 0.5) * 0.7, 0.0, 0.75) * (1.0 - body * 0.65);
	vec3 c = mix(pig, PAPER, thin);
	// a second, cooler wash in the shade, pooling darker along its edge
	c *= mix(vec3(1.0), vec3(0.76, 0.77, 0.83), shade);
	c *= mix(vec3(1.0), vec3(0.84, 0.84, 0.88), deep);
	float e = (tw - 0.45) / 0.022;
	c *= 1.0 - 0.10 * exp(-e * e);
	return c;
}
