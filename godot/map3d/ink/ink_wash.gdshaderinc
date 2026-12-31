// The ink-and-watercolour look shared by ground, props and pieces. All colours here are sRGB.
// The whole tone is worked out in light(), so materials use ambient_light_disabled and a single sun.
uniform sampler2D grain_tex : repeat_enable, filter_linear_mipmap;   // Materials.grain(): r fine, g broad

const float OUTLINE = 0.80;     // width of outlines, near or far, in pixels of a 900-line picture
const float EDGEW = 0.45;       // of ruled edges (plots, buildings), as a share of their own width
const float DETAIL = 0.75;      // of the finer strokes inside
const float SAT = 1.15;         // strength of colour: 1 = as the pigment is given
const float COVER = 0.95;       // how much of the paper a wash hides
const float SHADE = 0.80;       // depth of the second, cooler wash
const float HATCH = 0.75;       // pen strokes in the shade, and the space between them
const float HGAP = 4.4;
const float GAPS = 0.75;        // how often the pen lifts off along an outline
const float CREASE = 0.013;     // relative depth break that starts to draw
const float GROUNDPEN = 0.85;   // strength of the lines on the ground
const float STRATA = 0.2;       // and of the strokes along slopes
const float TIER = 0.055;       // height of one tier of the land
const float TIER_PEN = 0.42;      // the pen line along each tier: weaker than any border
const float BORDER = 2.8;         // width of the line between regions, in pixels of a 900-line picture
const float TERRITORY = 1.9;      // and of the dashes between territories
const float TIER_SHADE = 0.3;   // shade under a tier: 0 none, 0.6 medium, 1 strong
const float INNER = 0.45;       // the owner's glaze over the inside of a territory
const float UNRULED = 0.08;     // how much colour land without a ruler keeps
const vec3 PAPER = vec3(0.945, 0.930, 0.890);
const vec3 INK = vec3(0.140, 0.122, 0.112);

vec3 ink_sat(vec3 c) {
	return clamp(mix(vec3(dot(c, vec3(0.3, 0.55, 0.15))), c, SAT), vec3(0.0), vec3(1.0));
}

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
	float b = textureLod(grain_tex, np * 0.31 + 0.4, 0.0).g;
	float f = textureLod(grain_tex, np * 3.7 + vec2(0.3, 0.6), 0.0).r;
	float tw = t + (n - 0.5) * 0.36 + (f - 0.5) * 0.14;
	pig = ink_sat(pig);
	float lit = smoothstep(0.55, 0.95, tw);
	// transparent pigment on paper: it runs out towards the light and in blots
	float cover = clamp(mix(COVER, 1.0, body * 0.55) * (1.25 - 0.95 * lit) + (n - 0.5) * 0.95 * (1.0 - body * 0.5) + (b - 0.5) * 0.9, 0.04, 1.0);
	vec3 c = PAPER * mix(vec3(1.0), min(pig * 1.10, vec3(1.0)), cover);
	float shade = 1.0 - smoothstep(0.34, 0.50, tw);
	float deep = 1.0 - smoothstep(0.10, 0.26, tw);
	float grit = 0.75 + 0.5 * smoothstep(0.35, 0.65, f);
	c *= mix(vec3(1.0), vec3(0.70, 0.73, 0.82), shade * SHADE * grit);
	c *= mix(vec3(1.0), vec3(0.74, 0.75, 0.82), deep * SHADE);
	float e = (tw - 0.47) / 0.020;                    // the dried edge of the second wash
	c *= 1.0 - 0.16 * exp(-e * e) * SHADE;
	float e2 = (cover - 0.42) / 0.035;
	c *= 1.0 - 0.07 * exp(-e2 * e2);
	return c;
}

// Pen strokes laid side by side. p in pen pixels, tone 0 none .. 1 closed.
float hatch(vec2 p, float ang, float gap, float tone) {
	vec2 d = vec2(cos(ang), sin(ang));
	float v = dot(p, d), u = dot(p, vec2(-d.y, d.x));
	u += (textureLod(grain_tex, p / 420.0, 0.0).g - 0.5) * gap * 1.2;
	float row = floor(u / gap);
	float brk = textureLod(grain_tex, vec2(v / 210.0 + row * 0.37, row * 0.173), 0.0).r;
	float w = gap * (0.05 + 0.27 * tone) * smoothstep(0.30, 0.55, brk + tone * 0.22);
	float off = abs(fract(u / gap) - 0.5) * gap;
	return (1.0 - smoothstep(w - 0.3, w + 0.45, off)) * smoothstep(0.0, 0.25, tone) * step(0.02, w);
}
