// Ánh sáng hoạt hình: chuyển sáng–tối mềm hai nấc, bóng ngả xanh.
void light() {
	float nl = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	float band = smoothstep(0.40, 0.56, nl) * 0.72 + smoothstep(0.78, 0.98, nl) * 0.28;
	DIFFUSE_LIGHT += band * ATTENUATION * LIGHT_COLOR / PI;
}
