// An icon with a thin pale edge that follows its shape, so that it reads on a coloured ground.
shader_type canvas_item;

uniform vec4 edge : source_color = vec4(0.98, 0.96, 0.90, 1.0);
uniform float wide = 0.065;     // of the icon's side

void fragment() {
	vec2 uv = (UV - 0.5) * (1.0 + wide * 2.0) + 0.5;      // room for the edge
	vec2 texels = vec2(textureSize(TEXTURE, 0)) * fwidth(uv);
	float lod = log2(max(max(texels.x, texels.y), 1.0));      // worked out here: inside a branch the seams would show
	float around = 0.0;
	for (int i = 0; i < 16; i++) {
		vec2 q = uv + vec2(cos(float(i) * 0.3927), sin(float(i) * 0.3927)) * wide;
		float in_ = float(q == clamp(q, 0.0, 1.0));
		around = max(around, textureLod(TEXTURE, q, lod).a * in_);
	}
	vec4 c = textureLod(TEXTURE, uv, lod) * float(uv == clamp(uv, 0.0, 1.0));
	COLOR = vec4(mix(edge.rgb, c.rgb, c.a), max(c.a, smoothstep(0.2, 0.7, around)));
}
