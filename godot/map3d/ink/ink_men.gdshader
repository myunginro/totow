// As ink_prop.gdshader, for the men and counters of an army: they also mark their pixels in the stencil, which
// keeps army_ring.gdshader's outline off them.
shader_type spatial;
render_mode cull_back, specular_disabled, ambient_light_disabled, fog_disabled;
stencil_mode write, compare_always, 7;

#include "res://map3d/ink/ink_prop.gdshaderinc"
