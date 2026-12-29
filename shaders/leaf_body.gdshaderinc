// Thân của leaf.gdshader và leaf_rich.gdshader. RICH: mục "Ánh sáng đẹp", chỉ máy bàn mới bật.
#include "wind.gdshaderinc"
uniform sampler2D leaves : source_color, filter_linear_mipmap, repeat_disable;
uniform float wind = 0.0;
uniform float burnt = 0.0;   // 1: lá cháy sém (cây đổ vì thiên thạch)
#ifdef RICH
#include "lamp.gdshaderinc"
varying vec3 hue;
#endif
void vertex() {
	vec3 o = VERTEX;
	if (wind > 0.0) VERTEX = windy(VERTEX, MODEL_MATRIX, wind, TIME);
	// COLOR.a = độ rung của mép lá (0 ở cuống)
	vec3 w = (MODEL_MATRIX * vec4(o, 1.0)).xyz;
#ifdef RICH
	// mỗi cây ngả màu một chút: cây vàng hơn, cây xanh hơn, cây sẫm hơn
	vec2 id = fract(sin(MODEL_MATRIX[3].xz * mat2(vec2(12.99, 78.23), vec2(39.35, 11.14))) * 43758.5);
	hue = mix(vec3(0.86, 0.98, 0.92), vec3(1.14, 1.04, 0.80), id.x) * (0.90 + 0.18 * id.y);
#endif
	float f = TIME * 2.6 + dot(w, vec3(3.1, 4.7, 2.3));
	VERTEX += vec3(sin(f), sin(f * 1.31 + 1.0), cos(f * 0.83)) * COLOR.a * 0.009;
}
void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL;   // pháp tuyến ghi sẵn theo cả tán, không theo từng tấm
	vec4 t = texture(leaves, UV);
	// ảnh thu nhỏ bị loãng, bù lại cho tán khỏi thưa đi khi nhìn xa
	ALPHA = min(1.0, t.a * (1.0 + 0.22 * textureQueryLod(leaves, UV).x));
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	vec3 c = pow(COLOR.rgb, vec3(2.2)) * t.rgb * 1.5;
	c = max(mix(vec3(dot(c, vec3(0.299, 0.587, 0.114))), c, 1.12), vec3(0.0));
#ifdef RICH
	// ngọn hứng nắng, trong và dưới tán tối dần
	float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y * 0.5 + 0.5;
	c *= hue * mix(0.70, 1.20, smoothstep(0.15, 0.95, up));
#endif
	c = mix(c, vec3(dot(c, vec3(0.35, 0.55, 0.10))) * vec3(0.62, 0.40, 0.24), burnt * 0.85);
	ALBEDO = c;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = c * rim * 0.12;
#ifdef RICH
	if (lamps > 0.0) EMISSION += c * lamp_light((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
#endif
}
// Lá mỏng: nắng lọt qua nên phía khuất vẫn sáng và ngả vàng.
void light() {
	float nl = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	float band = smoothstep(0.34, 0.62, nl) * 0.62 + smoothstep(0.62, 1.0, nl) * 0.42;
#ifdef RICH
	vec3 through = vec3(0.30, 0.30, 0.06) * smoothstep(0.80, 0.15, nl);
#else
	vec3 through = vec3(0.15, 0.17, 0.05) * smoothstep(0.75, 0.2, nl);
#endif
	DIFFUSE_LIGHT += (vec3(band) + through) * ATTENUATION * LIGHT_COLOR / PI;
}
