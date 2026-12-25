// Soft painted light: a little wrap so faces turn gently, and no hard terminator. Lit flat ground keeps its colour.
void light() {
	float nd = clamp((dot(NORMAL, LIGHT) + 0.25) / 1.25, 0.0, 1.0);
	DIFFUSE_LIGHT += nd * ATTENUATION * LIGHT_COLOR / PI;
}
