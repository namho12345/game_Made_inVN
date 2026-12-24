shader_type spatial;
// Chim: đường bay và nhịp vỗ cánh đều tính từ TIME. Gốc của instance là chỗ đứng trong đàn;
// INSTANCE_CUSTOM = (pha, nhịp vỗ, cỡ sải cánh mét, hạt ngẫu nhiên). Mô hình nhìn về +z, sải cánh theo x.
render_mode specular_disabled, cull_disabled, skip_vertex_transform;
#include "toon.gdshaderinc"
uniform float circle = 0.0;          // > 0: lượn vòng bán kính này quanh `center`; 0: bay ngang qua khung hình
uniform vec3 center = vec3(0.0);     // bay ngang thì chỉ dùng y (độ cao)
uniform float turn = 0.3;            // tốc độ lượn vòng (rad/giây)
uniform float period = 50.0;         // bao lâu mới có một lượt bay ngang
uniform float cross_t = 15.0;        // bay hết khung hình trong bấy nhiêu giây
uniform float start = 0.0;           // lệch pha, để mỗi màn thấy chim vào một lúc khác nhau
uniform vec2 lane = vec2(-6.0, 7.0); // khoảng z của lượt bay
uniform float reach = 19.0;
uniform float flap = 8.0;
float hash(float p) { p = fract(p * 0.1031); p *= p + 33.33; return fract(p * (p + p)); }
void vertex() {
	vec4 k = INSTANCE_CUSTOM;
	vec3 off = MODEL_MATRIX[3].xyz;
	vec3 at; vec2 fwd; float bank = 0.0; float show = 1.0;
	if (circle > 0.0) {
		float a = TIME * turn * (0.85 + 0.3 * k.w) + k.x * 6.2832;
		float r = circle * (0.65 + 0.5 * k.w);
		at = center + vec3(cos(a) * r, off.y, sin(a) * r * 0.8);
		fwd = normalize(vec2(-sin(a), cos(a) * 0.8)) * sign(turn);
		bank = 0.22 * sign(turn);
	} else {
		float c = TIME / period + start;
		float n = floor(c);
		float u = fract(c) * period / cross_t;
		show = step(u, 1.0);
		float side = hash(n + 3.0) < 0.5 ? -1.0 : 1.0;
		float slope = (hash(n + 11.0) - 0.5) * 9.0;
		fwd = normalize(vec2(side * 2.0 * reach, slope));
		at = vec3(side * (u * 2.0 - 1.0) * reach, center.y, mix(lane.x, lane.y, hash(n + 23.0)) + slope * (u - 0.5));
		at += vec3(fwd.x * off.z + fwd.y * off.x, off.y, fwd.y * off.z - fwd.x * off.x);
		at.y += 0.12 * sin(TIME * 0.9 + k.w * 20.0);
	}
	float t = TIME * flap * k.y + k.x * 9.0;
	float g = smoothstep(-0.5, 0.3, sin(TIME * 0.6 + k.w * 9.0));   // thỉnh thoảng dang cánh lượn
	float x = abs(VERTEX.x);
	vec3 p = VERTEX;
	p.y += x * (0.16 + 0.75 * g * sin(t)) + max(0.0, x - 0.26) * 0.8 * g * sin(t - 1.1) - 0.07 * g * sin(t);
	p.y += p.x * bank;   // cánh phía ngoài vòng nâng lên
	p *= k.z * show;
	vec3 fw = vec3(fwd.x, 0.0, fwd.y);
	vec3 rt = vec3(fwd.y, 0.0, -fwd.x);
	VERTEX = (VIEW_MATRIX * vec4(at + rt * p.x + vec3(0.0, p.y, 0.0) + fw * p.z, 1.0)).xyz;
	NORMAL = normalize(mat3(VIEW_MATRIX) * (rt * NORMAL.x + vec3(0.0, NORMAL.y, 0.0) + fw * NORMAL.z));
}
void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ALBEDO = COLOR.rgb * COLOR.rgb;
	EMISSION = ALBEDO * 0.12;
}
