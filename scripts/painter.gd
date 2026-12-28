extends RefCounted
## Bút vẽ gọn: giữ stack transform và bọc các hàm draw_* của CanvasItem,
## để code vẽ thủ tục (tháp, quái, icon) viết giống canvas 2D.
## Chỉ dùng bên trong _draw() của node được truyền vào.

const SHADOW := Color(0.08, 0.05, 0.02, 0.9)
const OUTLINE := Color("#22160d")

## Hướng tới nguồn sáng (trên – trái), dùng chung cho mọi hình để khối sáng tối thống nhất.
const LIGHT := Vector2(-0.55, -0.835)

var ci: CanvasItem
var xf := Transform2D.IDENTITY
## Bật thì hình đặc tự có chuyển sắc sáng → tối theo LIGHT.
var lit := true
## Ngẫu nhiên có hạt giống cố định, để vân gỗ/ngói giống nhau ở mọi khung hình.
var rng := RandomNumberGenerator.new()
var _stack: Array[Transform2D] = []


func _init(canvas: CanvasItem, seed_value := 1) -> void:
	ci = canvas
	rng.seed = seed_value


func rnd(a: float, b: float) -> float:
	return rng.randf_range(a, b)


## Màu lệch sáng/tối ngẫu nhiên quanh col, cho gạch, ngói, sợi rạ.
func jitter(col: Color, k := 0.1) -> Color:
	var v := rng.randf_range(-k, k)
	return col.lightened(v) if v > 0.0 else col.darkened(-v)


static func outline_of(col: Color) -> Color:
	return OUTLINE.lerp(col.darkened(0.72), 0.45)


func _shaded(pts: PackedVector2Array, col: Color) -> PackedColorArray:
	var out := PackedColorArray()
	if not lit or col.a < 0.95 or col == OUTLINE:
		return out
	var lo := INF
	var hi := -INF
	var pr := PackedFloat32Array()
	for q in pts:
		var v := xf.basis_xform(q).dot(LIGHT)
		pr.append(v)
		lo = minf(lo, v)
		hi = maxf(hi, v)
	var unit := maxf(0.001, sqrt(absf(xf.determinant())))
	var span := (hi - lo) / unit
	if span < 1.5:
		return out
	var k := clampf(span / 12.0, 0.35, 1.0)
	var hot := col.lerp(Color(1.0, 0.95, 0.76), 0.3 * k)
	var cold := col.darkened(0.36 * k).lerp(Color(0.16, 0.11, 0.32), 0.18 * k)
	for v in pr:
		out.append(cold.lerp(hot, (v - lo) / (hi - lo)))
	return out


func push() -> void:
	_stack.push_back(xf)


func pop() -> void:
	xf = _stack.pop_back()


func translate(v: Vector2) -> void:
	xf = xf * Transform2D(0.0, v)


func rotate(a: float) -> void:
	xf = xf * Transform2D(a, Vector2.ZERO)


func scale(s: Vector2) -> void:
	xf = xf * Transform2D(0.0, s, 0.0, Vector2.ZERO)


## Phóng to k lần quanh điểm `at`: nơi vẽ vẫn dùng toạ độ như cũ.
func zoom(at: Vector2, k: float) -> void:
	xf = xf * Transform2D(0.0, Vector2(k, k), 0.0, at * (1.0 - k))


func reset() -> void:
	xf = Transform2D.IDENTITY
	_stack.clear()
	ci.draw_set_transform_matrix(xf)


func _apply() -> void:
	ci.draw_set_transform_matrix(xf)


func circle(c: Vector2, r: float, col: Color) -> void:
	if lit and col.a >= 0.95 and r >= 1.4 and col != OUTLINE:
		poly(ellipse_pts(c, r, r, clampi(int(r * 2.0) + 10, 12, 36)), col)
		return
	_apply()
	ci.draw_circle(c, r, col)


func ring(c: Vector2, r: float, col: Color, w := 2.0, a0 := 0.0, a1 := TAU) -> void:
	_apply()
	ci.draw_arc(c, r, a0, a1, 40, col, w, true)


func poly(pts: PackedVector2Array, col: Color) -> void:
	if pts.size() < 3:
		return
	_apply()
	var cols := _shaded(pts, col)
	if cols.is_empty():
		ci.draw_colored_polygon(pts, col)
	else:
		ci.draw_polygon(pts, cols)


func tri(a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
	poly(PackedVector2Array([a, b, c]), col)


func line(a: Vector2, b: Vector2, col: Color, w := 1.0) -> void:
	_apply()
	ci.draw_line(a, b, col, w, true)


func polyline(pts: PackedVector2Array, col: Color, w := 1.0) -> void:
	_apply()
	ci.draw_polyline(pts, col, w, true)


func rect(r: Rect2, col: Color) -> void:
	if lit and col.a >= 0.95:
		poly(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), col)
		return
	_apply()
	ci.draw_rect(r, col)


func rect_line(r: Rect2, col: Color, w := 1.0) -> void:
	_apply()
	ci.draw_rect(r, col, false, w)


func ellipse(c: Vector2, rx: float, ry: float, col: Color) -> void:
	poly(ellipse_pts(c, rx, ry), col)


func ellipse_line(c: Vector2, rx: float, ry: float, col: Color, w := 2.0) -> void:
	var pts := ellipse_pts(c, rx, ry)
	pts.append(pts[0])
	polyline(pts, col, w)


# ---- Phong cách hoạt hình: hình có viền đậm và khối sáng tối ----

func circle_o(c: Vector2, r: float, col: Color, w := 2.0) -> void:
	circle(c, r + w * 0.7, outline_of(col))
	circle(c, r, col)


## Khối cầu kiểu hoạt hình: viền, mặt tối, mặt sáng, đốm bóng.
func ball(c: Vector2, r: float, col: Color, w := 2.0) -> void:
	circle(c, r + w * 0.7, outline_of(col))
	circle(c, r, col)
	ellipse(c + Vector2(-r * 0.36, -r * 0.42), r * 0.3, r * 0.18, col.lightened(0.45))


func ellipse_o(c: Vector2, rx: float, ry: float, col: Color, w := 2.0) -> void:
	ellipse(c, rx + w * 0.7, ry + w * 0.7, outline_of(col))
	ellipse(c, rx, ry, col)


func poly_o(pts: PackedVector2Array, col: Color, w := 2.0) -> void:
	poly(pts, col)
	var q := pts.duplicate()
	q.append(pts[0])
	polyline(q, outline_of(col), w * 0.7)


func tri_o(a: Vector2, b: Vector2, c: Vector2, col: Color, w := 2.0) -> void:
	poly_o(PackedVector2Array([a, b, c]), col, w)


func rect_o(r: Rect2, col: Color, w := 2.0) -> void:
	rect(r, col)
	rect_line(r, outline_of(col), w * 0.7)


func line_o(a: Vector2, b: Vector2, col: Color, w := 3.0, ow := 1.5) -> void:
	pole(a, b, w, col, ow * 0.7)


## Thanh tròn có khối trụ: viền, mặt tối, mặt giữa, vệt sáng.
func pole(a: Vector2, b: Vector2, w: float, col: Color, ow := 0.8) -> void:
	var o := outline_of(col)
	line(a, b, o, w + ow * 2.0)
	flat_circle(a, w / 2.0 + ow, o)
	flat_circle(b, w / 2.0 + ow, o)
	var n := (b - a).normalized().orthogonal()
	if xf.basis_xform(n).dot(LIGHT) < 0.0:
		n = -n
	flat_circle(a, w / 2.0, col.darkened(0.22))
	flat_circle(b, w / 2.0, col.darkened(0.22))
	line(a, b, col.darkened(0.3), w)
	line(a + n * w * 0.12, b + n * w * 0.12, col, w * 0.68)
	line(a + n * w * 0.25, b + n * w * 0.25, col.lerp(Color(1, 0.96, 0.8), 0.38), w * 0.24)


func flat_circle(c: Vector2, r: float, col: Color) -> void:
	_apply()
	ci.draw_circle(c, r, col)


# ---- Chất liệu ----

static func _quad_at(tl: Vector2, tr: Vector2, br: Vector2, bl: Vector2, u: float, v: float) -> Vector2:
	return tl.lerp(tr, u).lerp(bl.lerp(br, u), v)


## Mái ngói vảy: từng viên một, hàng trên đè hàng dưới.
func tile_roof(tl: Vector2, tr: Vector2, br: Vector2, bl: Vector2, rows: int, cols: int, col: Color, sag := 0.0) -> void:
	var under := col.darkened(0.55)
	poly(PackedVector2Array([tl, tr, br, bl]), under)
	for r in range(rows - 1, -1, -1):
		var v0 := float(r) / rows
		var v1 := float(r + 1) / rows + 0.35 / rows
		var shift := 0.5 if r % 2 else 0.0
		var depth := 1.0 - 0.28 * (1.0 - v0)
		for c in range(-1, cols + 1):
			var u0 := (c + shift) / cols
			var u1 := (c + 1.0 + shift) / cols
			if u1 <= 0.01 or u0 >= 0.99:
				continue
			u0 = maxf(u0, 0.0)
			u1 = minf(u1, 1.0)
			var um := (u0 + u1) / 2.0
			var lift := func(u: float) -> Vector2: return Vector2(0, -sag * pow(absf(u - 0.5) * 2.0, 3.0))
			var a: Vector2 = _quad_at(tl, tr, br, bl, u0, v0) + lift.call(u0) * v0
			var b: Vector2 = _quad_at(tl, tr, br, bl, u1, v0) + lift.call(u1) * v0
			var vb := v1 - 0.3 / rows
			var e: Vector2 = _quad_at(tl, tr, br, bl, u1, vb) + lift.call(u1) * vb
			var d: Vector2 = _quad_at(tl, tr, br, bl, u0, vb) + lift.call(u0) * vb
			var m: Vector2 = _quad_at(tl, tr, br, bl, um, v1) + lift.call(um) * v1
			var tc := jitter(col.darkened(1.0 - depth), 0.11)
			var side := 1.0 - um
			tc = tc.lerp(Color(1.0, 0.9, 0.7), side * 0.1).darkened((1.0 - side) * 0.16)
			poly(PackedVector2Array([a, b, e, m, d]), tc)
			polyline(PackedVector2Array([e, m, d]), under, 0.55)


## Mái rạ: nhiều lớp sợi, mép dưới tua rua.
func thatch(tl: Vector2, tr: Vector2, br: Vector2, bl: Vector2, layers: int, col: Color) -> void:
	poly(PackedVector2Array([tl, tr, br, bl]), col.darkened(0.45))
	var n := int(bl.distance_to(br) / 1.15)
	for l in range(layers - 1, -1, -1):
		var v0 := maxf(0.0, float(l) / layers - 0.06)
		var v1 := float(l + 1) / layers
		for i in n:
			var u := (i + rng.randf()) / n
			var a: Vector2 = _quad_at(tl, tr, br, bl, u, v0)
			var b: Vector2 = _quad_at(tl, tr, br, bl, u + rng.randf_range(-0.012, 0.012), v1 + rng.randf_range(-0.02, 0.09))
			var c := jitter(col, 0.2).lerp(Color(1, 0.96, 0.75), (1.0 - u) * 0.16)
			line(a, b, c.darkened(u * 0.22), rng.randf_range(0.7, 1.3))
		var y0 := _quad_at(tl, tr, br, bl, 0.0, v1)
		var y1 := _quad_at(tl, tr, br, bl, 1.0, v1)
		if l < layers - 1:
			line(y0, y1, Color(0.25, 0.14, 0.03, 0.35), 1.4)


## Tường xây: gạch/đá lệch hàng, mỗi viên một sắc độ.
func bricks(r: Rect2, bw: float, bh: float, col: Color, mortar := 0.45) -> void:
	rect(r, col.darkened(mortar))
	var row := 0
	var y := r.position.y
	while y < r.end.y - 0.5:
		var x := r.position.x - (bw * 0.5 if row % 2 else 0.0)
		while x < r.end.x - 0.4:
			var w := bw * rng.randf_range(0.86, 1.14)
			var x0 := maxf(x, r.position.x) + 0.3
			var x1 := minf(x + w, r.end.x) - 0.3
			var y1 := minf(y + bh, r.end.y) - 0.35
			if x1 - x0 > 1.3 and y1 - y > 1.3:
				var side := (x0 - r.position.x) / r.size.x
				var bc := jitter(col, 0.12).darkened(side * 0.24)
				poly(PackedVector2Array([Vector2(x0 + 0.4, y), Vector2(x1 - 0.4, y), Vector2(x1, y + 0.5), Vector2(x1, y1 - 0.4),
					Vector2(x1 - 0.5, y1), Vector2(x0 + 0.4, y1), Vector2(x0, y1 - 0.5), Vector2(x0, y + 0.5)]), bc)
				line(Vector2(x0 + 0.5, y + 0.35), Vector2(x1 - 0.6, y + 0.35), Color(1, 1, 0.9, 0.22), 0.5)
			x += w
		y += bh
		row += 1


## Tấm gỗ có vân, mắt gỗ và đinh.
func wood(r: Rect2, col: Color, vertical := false, nails := false) -> void:
	rect(r, col)
	var n := int((r.size.x if vertical else r.size.y) / 1.3)
	for i in n:
		var k := (i + rng.randf()) / maxf(1.0, n)
		var c := Color(0.16, 0.07, 0.02, rng.randf_range(0.12, 0.34)) if rng.randf() < 0.7 else Color(1, 0.85, 0.55, 0.2)
		if vertical:
			var x := r.position.x + k * r.size.x
			line(Vector2(x, r.position.y + rng.randf() * r.size.y * 0.4), Vector2(x + rng.randf_range(-0.4, 0.4), r.end.y - rng.randf() * r.size.y * 0.3), c, 0.5)
		else:
			var y := r.position.y + k * r.size.y
			line(Vector2(r.position.x + rng.randf() * r.size.x * 0.4, y), Vector2(r.end.x - rng.randf() * r.size.x * 0.3, y + rng.randf_range(-0.3, 0.3)), c, 0.5)
	rect_line(r, outline_of(col), 0.9)
	if nails:
		for x in [r.position.x + 1.6, r.end.x - 1.6]:
			flat_circle(Vector2(x, r.get_center().y), 0.6, Color("#2a1a10"))


## Bệ đá tròn: các viên đá ghép quanh mặt trước, mặt trên lát phiến.
func stone_base(c: Vector2, rx: float, ry: float, h: float, col: Color) -> void:
	ellipse(c, rx + 1.0, ry + 1.0, outline_of(col))
	var rows := maxi(1, int(h / 4.2))
	for r in rows:
		var y := c.y - h * r / rows
		var n := int(rx / 3.6) + 2
		for i in n:
			var a0 := PI * (i + (0.5 if r % 2 else 0.0)) / n
			var a1 := minf(PI, PI * (i + 1.0 + (0.5 if r % 2 else 0.0)) / n)
			if a0 >= PI:
				continue
			var p0 := Vector2(c.x + cos(a0) * rx, y + sin(a0) * ry)
			var p1 := Vector2(c.x + cos(a1) * rx, y + sin(a1) * ry)
			var up := Vector2(0, -h / rows - 0.4)
			var u := (p0.x - c.x) / rx * 0.5 + 0.5
			var pts := PackedVector2Array([p0 + Vector2(-0.35, -0.3), p1 + Vector2(0.35, -0.3), p1 + up + Vector2(0.35, 0), p0 + up + Vector2(-0.35, 0)])
			poly(pts, jitter(col, 0.12).darkened(u * 0.36))
			pts.append(pts[0])
			polyline(pts, outline_of(col), 0.6)
	var t := c + Vector2(0, -h)
	ellipse(t, rx, ry, col.darkened(0.35))
	ellipse(t + Vector2(0, -0.6), rx - 0.8, ry - 0.8, col.lightened(0.12))
	for i in 9:
		var a := TAU * i / 9.0
		line(t + Vector2(cos(a) * rx * 0.45, sin(a) * ry * 0.45), t + Vector2(cos(a) * rx * 0.95, sin(a) * ry * 0.92), Color(0.1, 0.08, 0.1, 0.3), 0.7)
	ellipse_line(t, rx * 0.45, ry * 0.45, Color(0.1, 0.08, 0.1, 0.3), 0.7)


## Đốm sáng tròn mềm (dùng nhiều vòng trong suốt chồng nhau).
func glow(c: Vector2, r: float, col: Color, steps := 6) -> void:
	for i in steps:
		var k := 1.0 - float(i) / steps
		flat_circle(c, r * k, Color(col, col.a / steps * 1.4))


func grad_rect(r: Rect2, top: Color, bottom: Color) -> void:
	_apply()
	ci.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([top, top, bottom, bottom]))


func grad_quad(pts: PackedVector2Array, cols: PackedColorArray) -> void:
	_apply()
	ci.draw_polygon(pts, cols)


func texture(t: Texture2D, pos: Vector2, modulate := Color.WHITE) -> void:
	_apply()
	ci.draw_texture(t, pos, modulate)


func box(sb: StyleBox, r: Rect2) -> void:
	_apply()
	ci.draw_style_box(sb, r)


func hp_bar(p: Vector2, w: float, f: float, col: Color) -> void:
	f = clampf(f, 0.0, 1.0)
	_apply()
	ci.draw_rect(Rect2(p.x - w / 2 - 1.2, p.y - 1.2, w + 2.4, 5.6), Color("#1c120b"))
	ci.draw_rect(Rect2(p.x - w / 2, p.y, w, 3.2), Color("#5a1717"))
	var c := col if f > 0.35 else Color("#ef6a3a")
	ci.draw_rect(Rect2(p.x - w / 2, p.y, w * f, 3.2), c)
	ci.draw_rect(Rect2(p.x - w / 2, p.y, w * f, 1.1), c.lightened(0.45))


## Cắt chữ thành nhiều dòng cho vừa bề ngang w.
static func wrap(f: Font, s: String, size: int, w: float) -> Array:
	var out := [""]
	for word in s.split(" "):
		var t: String = word if out[-1] == "" else out[-1] + " " + word
		if out[-1] != "" and f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > w:
			out.append(word)
		else:
			out[-1] = t
	return out


## Chữ có viền. p.y là tâm dọc của dòng chữ.
func text(font: Font, s: String, p: Vector2, size: int, col: Color, align := "left") -> void:
	_apply()
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var x := p.x
	if align == "center":
		x -= w / 2.0
	elif align == "right":
		x -= w
	var pos := Vector2(x, p.y + size * 0.36)
	var outline := Color(SHADOW, SHADOW.a * col.a)
	var fine := sharp()
	ci.draw_string_outline(font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, maxi(3, int(size / 4.0)), outline, 3, 0, 0, fine)
	ci.draw_string(font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col, 3, 0, 0, fine)


## Chữ nằm trong khối phóng to phải dựng nét ở cỡ thật, không thì nhoè. 0: để máy tự tính.
func sharp() -> float:
	var k := xf.get_scale().x
	return 0.0 if k < 1.01 else ci.get_viewport().get_oversampling() * k


static func ellipse_pts(c: Vector2, rx: float, ry: float, n := 28) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


static func arc_pts(c: Vector2, r: float, a0: float, a1: float, n := 16) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n + 1:
		pts.append(c + Vector2.from_angle(lerpf(a0, a1, float(i) / n)) * r)
	return pts


static func quad_pts(a: Vector2, c: Vector2, b: Vector2, n := 10) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n + 1:
		var t := float(i) / n
		pts.append(a.lerp(c, t).lerp(c.lerp(b, t), t))
	return pts


static func cubic_pts(a: Vector2, c1: Vector2, c2: Vector2, b: Vector2, n := 12) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n + 1:
		pts.append(a.bezier_interpolate(c1, c2, b, float(i) / n))
	return pts
