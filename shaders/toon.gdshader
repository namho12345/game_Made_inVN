shader_type spatial;
// Vật liệu chung cho mô hình dựng bằng code: màu theo đỉnh, vân nhẹ, gió, chớp trắng khi trúng đòn.
render_mode specular_disabled, cull_disabled;
#include "toon.gdshaderinc"
uniform float wind = 0.0;
uniform float glow = 0.0;
uniform int blast_n = 0;             // các vụ nổ đang lay cây: (x, z, tầm mét, số giây đã qua)
uniform vec4 blast[4];
instance uniform float flash = 0.0;
instance uniform vec4 tint : source_color = vec4(1.0);
// Vải, tóc của nhân vật (actor.gd đặt): x = góc văng khi quay, y = dạt trước/sau, z = biên độ phất phơ, w = pha
instance uniform vec4 sway = vec4(0.0);
varying vec3 opos;
float hash(vec3 p) { p = fract(p * 0.3183 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float noise(vec3 x) {
	vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}
void vertex() {
	opos = VERTEX;
	if (wind > 0.0) {
		vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		float k = max(0.0, VERTEX.y);
		float s = sin(TIME * 1.5 + w.x * 0.6 + w.z * 0.4) + 0.45 * sin(TIME * 3.7 + w.x * 1.7 + VERTEX.y * 2.0);
		VERTEX.x += s * k * k * wind; VERTEX.z += s * 0.4 * k * k * wind;
		for (int i = 0; i < blast_n; i++) {
			vec2 d = w.xz - blast[i].xy;
			float L = length(d);
			float t = blast[i].w - L * 0.05;   // sóng ép chạy từ tâm ra
			if (L > blast[i].z || t < 0.0) continue;
			// ngả ra xa tâm nổ, bật lại, đu đưa tắt dần; cỏ mềm ngả nhiều hơn cây
			float a = smoothstep(0.0, 0.06, t) * exp(-t * 3.4) * (0.35 + 0.65 * cos(t * 13.0)) * smoothstep(1.0, 0.35, L / blast[i].z);
			a *= mix(0.72, 1.15, smoothstep(0.1, 0.5, wind)) * clamp(blast[i].z / 4.0, 0.4, 1.1);   // nổ nhỏ thì lay nhẹ
			mat3 m = mat3(MODEL_MATRIX);
			vec3 away = normalize(vec3(d.x, 0.0, d.y + 0.001) * m);   // hướng ngả đổi về trục riêng của cây
			float h = k * k / (k + 0.12);
			VERTEX += away * h * a;
			VERTEX.y -= h * a * a * 0.4;
		}
	}
	// UV.y = độ mềm do bake_cast.gd ghi, 0 ở mọi chỗ khác. Tới đây lưới có xương đã theo dáng,
	// nên VERTEX tính theo trục của cả người (z = trước mặt), không theo trục từng xương.
	if (UV.y > 0.0) {
		float soft = UV.y * UV.y;
		float ph = sway.w - UV.y * 2.4 + opos.x * 2.5;   // sóng chạy từ vai xuống gấu
		vec3 o = vec3(-opos.z * sway.x, 0.0, opos.x * sway.x * 0.35 + sway.y);
		o += vec3(cos(ph * 0.5) * 0.6, sin(ph + 1.2) * 0.6, sin(ph)) * sway.z;
		o *= soft;
		o.y += dot(o.xz, o.xz) * 0.5;   // vải không dãn: văng ra xa thì gấu nhấc lên
		VERTEX += o;
	}
}
void fragment() {
	// cull_disabled khiến Godot tự lật pháp tuyến ở mặt sau; mô hình ở đây đã ghi sẵn pháp tuyến đúng
	// nhưng thứ tự đỉnh thì tuỳ chỗ, nên lật trả lại, nếu không nhiều mặt hướng lên trời lại bị tối.
	if (!FRONT_FACING) NORMAL = -NORMAL;
	vec3 c = pow(COLOR.rgb, vec3(2.2)) * tint.rgb;   // màu đỉnh lưu dạng sRGB
	c *= 0.93 + 0.14 * noise(opos * 9.0);
	c = max(mix(vec3(dot(c, vec3(0.299, 0.587, 0.114))), c, 1.06), vec3(0.0));   // màu tươi hơn một chút
	ALBEDO = mix(c, vec3(1.0), flash);
	// COLOR.a < 1 đánh dấu phần tự phát sáng (đèn, cửa sổ, chữ khắc)
	EMISSION = c * (1.0 - COLOR.a) * 2.6 + c * glow + vec3(flash * 0.5);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION += c * rim * 0.22;
	// Ánh kim (UV.x do mesh_kit.gd đánh dấu): phản chiếu bầu trời giả thành một dải sáng và một đốm chói
	if (UV.x > 0.01) {
		vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
		float sky = smoothstep(-0.15, 0.55, r.y);
		float glint = smoothstep(0.86, 0.97, dot(r, normalize(vec3(-0.45, 0.78, 0.43))));
		float sat = 1.0 - min(c.r, min(c.g, c.b)) / max(max(c.r, max(c.g, c.b)), 0.001);
		vec3 warm = c * mix(vec3(1.0), vec3(1.04, 0.84, 0.80), sat);   // vàng ngả đồng, thép giữ nguyên
		ALBEDO = mix(ALBEDO, warm * (0.68 + 0.27 * sky), UV.x * (1.0 - flash));
		EMISSION += (warm * 0.22 * sky + mix(warm, vec3(1.0, 0.95, 0.85), 0.5) * glint * 0.55) * UV.x;
	}
}
