shader_type spatial;
// Lá cây, cỏ, lúa: mỗi tấm là một ô trong textures/leaves.png (tools/make_leaves.py), màu lấy theo đỉnh.
render_mode specular_disabled, cull_disabled;
#include "leaf_body.gdshaderinc"
