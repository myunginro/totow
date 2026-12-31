// Soldiers and base of an army piece: vertex-coloured, toon lit. Soldiers bob and step while marching.
// UV.x = bob phase (< 0: does not move), UV.y = leg swing weight (1 at the foot), UV2.x = which leg (-1 / +1).
shader_type spatial;
render_mode diffuse_toon, specular_disabled;

uniform float march = 0.0;

void vertex() {
	if (UV.x >= 0.0) {
		float t = TIME * 10.0 + UV.x * 6.2831;
		VERTEX.y += abs(sin(t)) * 0.012 * march;
		VERTEX.z += UV2.x * UV.y * sin(t) * 0.018 * march;
	}
}

void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	ALBEDO = c;
	EMISSION = c * 0.08; // keeps the piece readable on its unlit side
	ROUGHNESS = 1.0;
}
