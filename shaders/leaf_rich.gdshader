shader_type spatial;
// Như leaf.gdshader, thêm nắng xuyên lá, mỗi cây một sắc.
render_mode specular_disabled, cull_disabled;
#define RICH
#include "leaf_body.gdshaderinc"
