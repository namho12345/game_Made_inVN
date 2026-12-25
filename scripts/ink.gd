extends RefCounted
## Các nét vẽ dùng chung cho giao diện kiểu tranh Đông Hồ: giấy màu, nét cọ, mây xoắn, mặt trời, đồi, chữ khắc, triện, thanh đo.
## Hàm nào cũng vẽ lên CanvasItem truyền vào, chỉ gọi trong _draw() của nó.

const Woodcut = preload("res://scripts/woodcut.gd")

const INK := Woodcut.INK


## Cả màn hình tính theo khung giao diện: rộng hơn 960×640 khi màn hình không đúng tỉ lệ 3:2 (game.gd đặt). Nền các trang phải vẽ kín chừng này.
static var room := Rect2(0, 0, 960, 640)


static func paper(ci: CanvasItem, r: Rect2, col: Color) -> void:
	ci.draw_texture_rect_region(Woodcut.Paper, r, Rect2(Vector2.ZERO, r.size * 1.5), col)


static func _loop(pts: PackedVector2Array) -> PackedVector2Array:
	var q := pts.duplicate()
	q.append(pts[0])
	return q


## Nét cọ: to ở giữa, nhọn dần hai đầu.
static func brush(ci: CanvasItem, pts: PackedVector2Array, w: float, col := INK) -> void:
	var n := pts.size()
	for i in n - 1:
		var k := sin(PI * (i + 0.7) / n)
		ci.draw_line(pts[i], pts[i + 1], col, maxf(0.7, w * k), true)


static func spiral(c: Vector2, r: float, turn: float, a0: float, way := 1.0) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var n := 26
	for i in n + 1:
		var t := float(i) / n
		pts.append(c + Vector2.from_angle(a0 + way * t * turn) * r * (1.0 - t * 0.86))
	return pts


## Mây xoắn: mấy búp tròn dính nhau, mỗi búp một vòng xoáy, đuôi kéo dài sang một bên.
static func cloud(ci: CanvasItem, at: Vector2, s: float, col: Color, way := 1.0, ink := INK) -> void:
	var lobes := [[-34.0, 2.0, 15.0], [-12.0, -9.0, 21.0], [16.0, -3.0, 17.0], [38.0, 5.0, 11.0]]
	var w := 1.7 * s
	for q in lobes:
		ci.draw_circle(at + Vector2(q[0] * way, q[1]) * s, q[2] * s + w, ink, true, -1.0, true)
	var tail := PackedVector2Array([at + Vector2(-88 * way, 15) * s, at + Vector2(-46 * way, 8) * s, at + Vector2(48 * way, 8) * s, at + Vector2(104 * way, 14) * s, at + Vector2(50 * way, 17) * s, at + Vector2(-50 * way, 17) * s])
	ci.draw_colored_polygon(tail, col)
	ci.draw_polyline(_loop(tail), ink, w, true)
	for q in lobes:
		ci.draw_circle(at + Vector2(q[0] * way, q[1]) * s, q[2] * s, col, true, -1.0, true)
	for q in lobes:
		brush(ci, spiral(at + Vector2(q[0] * way, q[1]) * s, q[2] * 0.74 * s, 7.4, 0.9 if way > 0.0 else PI - 0.9, way), 2.0 * s, ink)


## Mặt trời đỏ có tia, kiểu mặt trống đồng.
static func sun(ci: CanvasItem, c: Vector2, r: float, col: Color, ray: Color, spin := 0.0) -> void:
	for i in 28:
		var a := TAU * i / 28.0 + spin
		var d := Vector2.from_angle(a)
		var far := r * (1.62 if i % 2 == 0 else 1.40)
		ci.draw_colored_polygon(PackedVector2Array([c + d.rotated(-0.062) * r * 1.13, c + d * far, c + d.rotated(0.062) * r * 1.13]), ray)
	ci.draw_circle(c + Vector2(2.5, 2.0), r, col, true, -1.0, true)
	ci.draw_arc(c, r, 0, TAU, 72, INK, 2.6, true)
	ci.draw_arc(c, r * 0.9, 0, TAU, 72, Color(INK, 0.55), 1.1, true)


## Dãy đồi: mép lượn sóng, tô phẳng, viền mực, vài nét sườn.
static func hills(ci: CanvasItem, y: float, h: float, col: Color, k: float) -> void:
	var pts := PackedVector2Array()
	var bottom := room.end.y
	for i in range(floori((room.position.x - 10.0) / 16.4), ceili((room.end.x + 10.0) / 16.4) + 1):
		var x := i * 16.4
		pts.append(Vector2(x, y - h * (0.5 + 0.32 * sin(x * 0.0113 + k) + 0.24 * sin(x * 0.0237 + k * 2.3))))
	var body := pts.duplicate()
	body.append(Vector2(pts[-1].x, bottom))
	body.append(Vector2(pts[0].x, bottom))
	ci.draw_colored_polygon(body, col)
	ci.draw_polyline(pts, INK, 2.2, true)
	for i in range(3, pts.size() - 3, 5):
		var p := pts[i]
		var l := 16.0 + 14.0 * absf(sin(i * 1.7 + k))
		brush(ci, PackedVector2Array([p + Vector2(4, 9), p + Vector2(10, 9 + l * 0.4), p + Vector2(13, 9 + l * 0.75), p + Vector2(14, 9 + l)]), 1.8, Color(INK, 0.6))


## Chữ khắc to: từng chữ cái nhấp nhô, xoay nhẹ, viền mực dày, màu in lệch.
static func carve(ci: CanvasItem, f: Font, s: String, at: Vector2, fs: int, col: Color, seed_value := 3.0) -> float:
	var x := at.x
	var spots := []
	for i in s.length():
		var ch := s[i]
		var a := sin(i * 2.3 + seed_value) * 0.035
		spots.append([ch, Transform2D(a, Vector2(x, at.y + sin(i * 1.7 + seed_value) * fs * 0.028))])
		x += f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + fs * 0.012
	for layer in 4:
		for q in spots:
			ci.draw_set_transform_matrix(q[1])
			match layer:
				0:
					ci.draw_string_outline(f, Vector2(3, 6), q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, int(fs * 0.20), Color(INK, 0.9))
				1:
					ci.draw_string_outline(f, Vector2.ZERO, q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, int(fs * 0.20), INK)
				2:
					ci.draw_string_outline(f, Vector2.ZERO, q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, int(fs * 0.075), Woodcut.CREAM)
				3:
					ci.draw_string(f, Vector2(1.2, 1.0), q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	return x - at.x


## Dấu triện son vuông, trong là hình tháp nhỏ.
static func seal(ci: CanvasItem, c: Vector2, r: float, tilt := -0.08) -> void:
	ci.draw_set_transform_matrix(Transform2D(tilt, c))
	var box := PackedVector2Array([Vector2(-r, -r * 0.94), Vector2(-r * 0.2, -r), Vector2(r * 0.95, -r * 0.97), Vector2(r, r * 0.3), Vector2(r * 0.94, r), Vector2(-r * 0.4, r * 0.95), Vector2(-r * 0.97, r)])
	ci.draw_colored_polygon(box, Woodcut.RED)
	var c2 := Woodcut.CREAM
	ci.draw_polyline(_loop(PackedVector2Array([Vector2(-r, -r) * 0.78, Vector2(r, -r) * 0.78, Vector2(r, r) * 0.78, Vector2(-r, r) * 0.78])), c2, r * 0.09, true)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-0.52, -0.06) * r, Vector2(0, -0.55) * r, Vector2(0.52, -0.06) * r]), c2)
	ci.draw_rect(Rect2(Vector2(-0.34, 0.02) * r, Vector2(0.68, 0.5) * r), c2)
	ci.draw_rect(Rect2(Vector2(-0.12, 0.2) * r, Vector2(0.24, 0.33) * r), Woodcut.RED)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


## Chữ không viền, canh theo tâm dọc.
static func write(ci: CanvasItem, f: Font, s: String, p: Vector2, fs: int, col: Color, align := "left", fine := 0.0) -> void:
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var x := p.x - (w / 2.0 if align == "center" else (w if align == "right" else 0.0))
	ci.draw_string(f, Vector2(x, p.y + fs * 0.33), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col, 3, 0, 0, fine)


## Thanh đo kiểu nét mực: khung mảnh, phần đã đạt tô son.
static func gauge(ci: CanvasItem, r: Rect2, k: float, col: Color) -> void:
	ci.draw_rect(r, Color("#dcc493"))
	if k > 0.0:
		ci.draw_rect(Rect2(r.position, Vector2(maxf(2.0, r.size.x * minf(k, 1.0)), r.size.y)), col)
	ci.draw_polyline(_loop(PackedVector2Array([r.position, Vector2(r.end.x + 0.5, r.position.y - 0.4), r.end + Vector2(0.2, 0.4), Vector2(r.position.x - 0.3, r.end.y)])), INK, 1.3, true)
