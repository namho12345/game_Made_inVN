shader_type spatial;
// Bóng khe: chân trụ, gốc cây, kẽ mái, chỗ người đứng tối lại cho vật dính xuống đất. Một tấm phủ kín màn hình, đọc độ sâu rồi phủ màu sẫm.
// Không dùng blend_mul: bộ dựng hình Mobile lưu màu đã chia đôi, nhân vào là cả cảnh tối theo.
// Tự viết vì SSAO của Godot chỉ có ở Forward+, mà đổi sang đó thì riêng việc vẽ cảnh đã nặng thêm hơn nửa.
render_mode unshaded, blend_mix, depth_test_disabled, depth_draw_never, fog_disabled, cull_disabled, shadows_disabled;
uniform sampler2D deep : hint_depth_texture, filter_nearest, repeat_disable;
uniform float radius = 0.62;         // mét
uniform float power = 1.7;
uniform vec3 dark : source_color = vec3(0.13, 0.08, 0.12);   // khe không đen kịt mà ngả tím nâu
uniform float strength = 0.85;
const int N = 6;
void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }
// Điểm trong mắt máy quay. Ma trận nghịch của phép chiếu phối cảnh chỉ có mấy ô khác 0, khỏi nhân cả ma trận.
vec3 spot(vec2 uv, mat4 inv) {
	float w = inv[2][3] * textureLod(deep, uv, 0.0).r + inv[3][3];
	return vec3((uv * 2.0 - 1.0) * vec2(inv[0][0], inv[1][1]) + inv[3].xy, inv[3].z) / w;
}
void fragment() {
	vec2 px = 1.0 / VIEWPORT_SIZE;
	vec3 o = spot(SCREEN_UV, INV_PROJECTION_MATRIX);
	// pháp tuyến: trong lòng một mặt thì suy từ điểm bên cạnh, khỏi đọc thêm độ sâu; sát mép vật mới đọc bốn phía, lấy bên liền mặt hơn
	vec3 r = dFdx(o);
	vec3 d = dFdy(o);
	if (abs(r.z) + abs(d.z) > 0.0035 * -o.z) {
		r = spot(SCREEN_UV + vec2(px.x, 0.0), INV_PROJECTION_MATRIX) - o;
		vec3 l = o - spot(SCREEN_UV - vec2(px.x, 0.0), INV_PROJECTION_MATRIX);
		d = spot(SCREEN_UV + vec2(0.0, px.y), INV_PROJECTION_MATRIX) - o;
		vec3 u = o - spot(SCREEN_UV - vec2(0.0, px.y), INV_PROJECTION_MATRIX);
		if (abs(l.z) < abs(r.z)) r = l;
		if (abs(u.z) < abs(d.z)) d = u;
	}
	vec3 n = normalize(cross(d, r));
	if (dot(n, o) > 0.0) n = -n;
	float span = radius * 0.5 / -o.z;
	vec2 reach = vec2(PROJECTION_MATRIX[0][0], PROJECTION_MATRIX[1][1]) * span;
	float turn = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) * 6.2832;
	float occ = 0.0;
	for (int i = 0; i < N; i++) {
		float k = (float(i) + 0.5) / float(N);
		float a = turn + float(i) * 2.39996;
		vec3 v = spot(SCREEN_UV + vec2(cos(a), sin(a)) * reach * sqrt(k), INV_PROJECTION_MATRIX) - o;
		float L = length(v) + 0.0001;
		occ += max(dot(n, v) / L - 0.14, 0.0) * smoothstep(radius * 1.25, radius * 0.25, L);
	}
	float ao = pow(clamp(1.0 - occ / float(N) * power, 0.0, 1.0), 1.25);
	ALBEDO = dark;
	ALPHA = (1.0 - ao) * strength;
}
