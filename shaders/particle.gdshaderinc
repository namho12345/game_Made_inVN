// Hạt tự bay trong shader: fx.gd chỉ ghi mỗi hạt một lần lúc sinh ra, sau đó gửi giờ `now`.
// Khuôn dữ liệu nằm trong ma trận của từng hạt (xem _put trong fx.gd):
//   cột 0 = vận tốc đầu · cột 1 = (bán kính, đời, giờ sinh) · cột 2 = (độ nở, trọng lực, số phụ) · cột 3 = chỗ sinh
uniform float now;
const vec4 HIDDEN = vec4(2.0, 2.0, 2.0, 1.0);   // mọi đỉnh dồn về một điểm ngoài khung: không tốn điểm ảnh

float age_of(mat4 m) { return now - m[1].z; }
bool gone(mat4 m) { float t = age_of(m); return t < 0.0 || t >= m[1].y; }
// phần đời còn lại, 1 → 0
float left_of(mat4 m) { return 1.0 - age_of(m) / max(m[1].y, 0.0001); }
float radius_of(mat4 m) { return m[1].x * (1.0 + (1.0 - left_of(m)) * m[2].x); }
