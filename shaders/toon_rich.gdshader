shader_type spatial;
// Như toon.gdshader, thêm ánh sáng hắt từ trời và đất.
render_mode specular_disabled, cull_disabled;
#define RICH
#include "toon_body.gdshaderinc"
