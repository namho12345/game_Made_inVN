shader_type spatial;
// Như water3d.gdshader, thêm trời phản chiếu, vân nắng, lấp lánh.
render_mode unshaded, cull_disabled, shadows_disabled;
#define RICH
#include "water_body.gdshaderinc"
