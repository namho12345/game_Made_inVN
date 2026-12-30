// Gió và sóng ép của vụ nổ làm cây cỏ ngả nghiêng. Thân (toon) và lá (leaf) dùng chung để không rời nhau.
uniform int blast_n = 0;             // các vụ nổ đang lay cây: (x, z, tầm mét, số giây đã qua)
uniform vec4 blast[4];
uniform vec3 breeze = vec3(1.5, 1.0, 0.45);   // nhịp lay, lay mạnh cỡ nào, và rung nhanh thêm bao nhiêu (view3d.gd _air)
vec3 windy(vec3 v, mat4 model, float wind, float now) {
	vec3 w = (model * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float k = max(0.0, v.y);
	float s = (sin(now * breeze.x + w.x * 0.6 + w.z * 0.4) + breeze.z * sin(now * 3.7 + w.x * 1.7 + v.y * 2.0)) * breeze.y;
	v.x += s * k * k * wind; v.z += s * 0.4 * k * k * wind;
	for (int i = 0; i < blast_n; i++) {
		vec2 d = w.xz - blast[i].xy;
		float L = length(d);
		float t = blast[i].w - L * 0.05;   // sóng ép chạy từ tâm ra
		if (L > blast[i].z || t < 0.0) continue;
		// ngả ra xa tâm nổ, bật lại, đu đưa tắt dần; cỏ mềm ngả nhiều hơn cây
		float a = smoothstep(0.0, 0.06, t) * exp(-t * 3.4) * (0.35 + 0.65 * cos(t * 13.0)) * smoothstep(1.0, 0.35, L / blast[i].z);
		a *= mix(0.72, 1.15, smoothstep(0.1, 0.5, wind)) * clamp(blast[i].z / 4.0, 0.4, 1.1);   // nổ nhỏ thì lay nhẹ
		vec3 away = normalize(vec3(d.x, 0.0, d.y + 0.001) * mat3(model));   // hướng ngả đổi về trục riêng của cây
		float h = k * k / (k + 0.12);
		v += away * h * a;
		v.y -= h * a * a * 0.4;
	}
	return v;
}
