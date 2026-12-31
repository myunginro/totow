// Trees, rocks, pieces: vertex colour (sRGB) as pigment. Foliage: vertex alpha 0 = trunk, else the crown's light and
// shade, which the instance colour tints.
// March convention as army_body.gdshader: UV.x bob phase, UV.y leg swing, UV2.x leg side.
shader_type spatial;
render_mode cull_back, specular_disabled, ambient_light_disabled, fog_disabled;

#include "res://map3d/ink/ink_prop.gdshaderinc"
