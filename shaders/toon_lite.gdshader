shader_type spatial;
// Như toon.gdshader nhưng nhẹ hơn cho điện thoại yếu (mức đồ hoạ thấp trong gfx.gd).
render_mode specular_disabled, cull_disabled;
#define LITE
#include "toon_body.gdshaderinc"
