shader_type spatial;
// Mặt nước: màu theo độ sâu, bọt sát bờ, lấp lánh. Bản đồ tuyết thì là băng.
render_mode unshaded, cull_disabled, shadows_disabled;
#include "water_body.gdshaderinc"
