// Vải, tóc của nhân vật phất theo gió và theo cú quay. Dùng chung cho thân (toon) và viền mực (ink) để hai lớp khớp nhau.
// soft_y = độ mềm do bake_cast.gd ghi ở UV.y, 0 ở mọi chỗ khác. Tới đây lưới có xương đã theo dáng,
// nên toạ độ tính theo trục của cả người (z = trước mặt), không theo trục từng xương.
vec3 sway_off(vec3 p, float soft_y, vec4 sway, float now) {
	float soft = soft_y * soft_y;
	float ph = sway.w - soft_y * 2.4 + p.x * 2.5;   // sóng chạy từ vai xuống gấu
	vec3 o = vec3(-p.z * sway.x, 0.0, p.x * sway.x * 0.35 + sway.y);
	o += vec3(cos(ph * 0.5) * 0.6, sin(ph + 1.2) * 0.6, sin(ph)) * sway.z;
	o *= soft;
	o.y += dot(o.xz, o.xz) * 0.5;   // vải không dãn: văng ra xa thì gấu nhấc lên
	return o;
}
