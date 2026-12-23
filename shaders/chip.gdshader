shader_type spatial;
render_mode specular_disabled, cull_back;
#include "toon.gdshaderinc"
void fragment() { ALBEDO = COLOR.rgb * COLOR.rgb; }
