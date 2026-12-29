extends RefCounted
## Bộ dựng mô hình 3D bằng code: hộp vát cạnh, trụ, tiện tròn, khối tán lá, mái ngói...
## Màu lưu theo đỉnh. Màu có alpha < 1 là phần tự phát sáng.

## Màu nào là kim loại (và bóng tới mức nào). Đỉnh mang đúng màu này sẽ có ánh kim, xem shaders/toon.gdshader.
const METAL := {Color("#f0c04a"): 1.0, Color("#c3ccd6"): 0.9, Color("#dfe5ec"): 0.9, Color("#6a6f7a"): 0.6,
	Color("#dc9a40"): 0.9, Color("#d6dfee"): 0.9, Color("#4b5168"): 0.7}   # đồng, bạc, thép đen của tướng (regalia.gd)

## Bản nhẹ cho điện thoại (View3D.model bật lên lúc dựng): bớt cạnh ống tròn, bỏ vát cạnh khối nhỏ, ngói và rạ to hơn một chút.
## Trên màn điện thoại một cây chỉ cao vài chục điểm ảnh nên nhìn không khác, mà nhẹ hơn mấy lần.
static var lite := false

var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
## Gửi cho shader qua UV: x = độ ánh kim, y = độ mềm (0 = cứng, 1 = đầu mút vải, tóc; chỉ cast.gd đặt khác 0).
var sheen := PackedVector2Array()
## Xương đang gắn cho các đỉnh thêm vào (dùng cho thú có xương).
var bone := 0
var b := PackedInt32Array()
## Tấm lá (textures/leaves.png): thành mặt riêng trong lưới, dùng shaders/leaf.gdshader.
var leaf_v := PackedVector3Array()
var leaf_n := PackedVector3Array()
var leaf_c := PackedColorArray()
var leaf_uv := PackedVector2Array()
var xf := Transform3D.IDENTITY
var _stack: Array[Transform3D] = []
var rng := RandomNumberGenerator.new()


func _init(seed_value := 1) -> void:
	rng.seed = seed_value


func push(at := Vector3.ZERO, euler := Vector3.ZERO, scl := Vector3.ONE) -> void:
	_stack.push_back(xf)
	xf = xf * Transform3D(Basis.from_euler(euler).scaled_local(scl), at)


func pop() -> void:
	xf = _stack.pop_back()


func rnd(a: float, b: float) -> float:
	return rng.randf_range(a, b)


func jit(col: Color, k := 0.08) -> Color:
	var q := rng.randf_range(-k, k)
	var o := col.lightened(q) if q > 0.0 else col.darkened(-q)
	o.a = col.a
	return o


func _put(p: Vector3, nm: Vector3, col: Color) -> void:
	v.append(xf * p)
	n.append((xf.basis * nm).normalized())
	c.append(col)
	b.append(bone)
	sheen.append(Vector2(METAL.get(col, 0.0), 0.0))


## Tam giác phẳng, pháp tuyến hướng ra xa điểm `inside`.
func tri(a: Vector3, b: Vector3, d: Vector3, col: Color, inside := Vector3.INF) -> void:
	var nm := (b - a).cross(d - a).normalized()
	if inside != Vector3.INF and nm.dot(a - inside) < 0.0:
		nm = -nm
	_put(a, nm, col)
	_put(b, nm, col)
	_put(d, nm, col)


func quad(a: Vector3, b: Vector3, d: Vector3, e: Vector3, col: Color, inside := Vector3.INF) -> void:
	tri(a, b, d, col, inside)
	tri(a, d, e, col, inside)


func _leaf_put(p: Vector3, nm: Vector3, col: Color, flutter: float, cell: int, uv: Vector2) -> void:
	leaf_v.append(xf * p)
	leaf_n.append((xf.basis * nm).normalized())
	leaf_c.append(Color(col, flutter))
	# chừa mép ô để ảnh thu nhỏ không lem sang ô bên
	var q := Vector2(0.012, 0.012) + uv * 0.976
	leaf_uv.append((Vector2(cell % 4, floorf(cell / 4.0)) + q) / Vector2(4.0, 2.0))


## Một tấm lá: root = cuống (giữa mép dưới ô ảnh), up = chiều cao tấm, right = bề ngang.
## f0, f1: độ rung ở cuống và ở ngọn. low: màu phía cuống, bỏ trống thì như col.
func leaf(root: Vector3, up: Vector3, right: Vector3, cell: int, nm: Vector3, col: Color, f0 := 0.0, f1 := 1.0, low := Color(0, 0, 0, 0)) -> void:
	var lo := low if low.a > 0.0 else col
	for q: Vector2 in [Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(1, 0)]:
		_leaf_put(root + right * (q.x - 0.5) + up * q.y, nm, col if q.y > 0.0 else lo, f1 if q.y > 0.0 else f0, cell, Vector2(q.x, 1.0 - q.y))


## Tàu lá cong qua các điểm pts, hai nửa phiến xệ xuống hai bên sống lá.
func frond(pts: Array, half: float, cell: int, sag: float, col: Color) -> void:
	var m := pts.size() - 1
	var along: Vector3 = pts[m] - pts[0]
	var side := along.cross(Vector3.UP).normalized()
	for s in [-1.0, 1.0]:
		var out: Vector3 = side * s * half - Vector3(0, half * sag, 0)
		for i in m:
			var t0 := float(i) / m
			var t1 := float(i + 1) / m
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[i + 1]
			var up := (b - a).cross(side).normalized()
			if up.y < 0.0:
				up = -up
			var nm: Vector3 = (up + side * s * 0.45 + Vector3(0, 0.3, 0)).normalized()
			var c := col.darkened(0.16 * (1.0 - t0)) if s > 0.0 else col.darkened(0.08 + 0.16 * (1.0 - t0))
			for q in [[a, 0.5, t0], [b, 0.5, t1], [b + out, 0.5 + s * 0.5, t1], [a, 0.5, t0], [b + out, 0.5 + s * 0.5, t1], [a + out, 0.5 + s * 0.5, t0]]:
				_leaf_put(q[0], nm, c, q[2] * (0.4 if q[1] == 0.5 else 1.0), cell, Vector2(q[1], 1.0 - q[2]))


## Hộp vát cạnh. at = tâm.
func box(at: Vector3, size: Vector3, col: Color, bevel := 0.02, taper := 1.0) -> void:
	var h := size / 2.0
	if lite and minf(size.x, minf(size.y, size.z)) < 0.16:
		bevel = 0.0
	var b := minf(bevel, minf(h.x, minf(h.y, h.z)) * 0.8)
	var p := func(sx: float, sy: float, sz: float, ax: int) -> Vector3:
		var q := Vector3(sx * (h.x - b), sy * (h.y - b), sz * (h.z - b))
		q[ax] += [sx, sy, sz][ax] * b
		if sy > 0.0:
			q.x *= taper
			q.z *= taper
		return at + q
	for s in [-1.0, 1.0]:
		quad(p.call(s, -1, -1, 0), p.call(s, 1, -1, 0), p.call(s, 1, 1, 0), p.call(s, -1, 1, 0), col, at)
		quad(p.call(-1, s, -1, 1), p.call(1, s, -1, 1), p.call(1, s, 1, 1), p.call(-1, s, 1, 1), col.lightened(0.06) if s > 0.0 and col.a >= 1.0 else col, at)
		quad(p.call(-1, -1, s, 2), p.call(1, -1, s, 2), p.call(1, 1, s, 2), p.call(-1, 1, s, 2), col, at)
	if b < 0.004:
		return
	var e := col.lightened(0.16) if col.a >= 1.0 else col
	for s in [-1.0, 1.0]:
		for t in [-1.0, 1.0]:
			quad(p.call(s, t, -1, 0), p.call(s, t, 1, 0), p.call(s, t, 1, 1), p.call(s, t, -1, 1), e, at)
			quad(p.call(s, -1, t, 0), p.call(s, 1, t, 0), p.call(s, 1, t, 2), p.call(s, -1, t, 2), e, at)
			quad(p.call(-1, s, t, 1), p.call(1, s, t, 1), p.call(1, s, t, 2), p.call(-1, s, t, 2), e, at)
			for u in [-1.0, 1.0]:
				tri(p.call(s, t, u, 0), p.call(s, t, u, 1), p.call(s, t, u, 2), e, at)


## Thanh tròn từ a tới b, hai đầu bán kính ra, rb.
func rod(a: Vector3, b: Vector3, ra: float, rb: float, col: Color, seg := 8, col_b := Color(0, 0, 0, 0)) -> void:
	if lite:
		seg = maxi(3, ceili(seg * 0.6))
	var cap := 0.004 if not lite else 0.03   # đầu ống mảnh thì khỏi bịt
	var cb := col_b if col_b != Color(0, 0, 0, 0) else col
	var d := (b - a).normalized()
	var u := d.cross(Vector3.RIGHT if absf(d.x) < 0.9 else Vector3.UP).normalized()
	var w := d.cross(u)
	for i in seg:
		var a0 := TAU * i / seg
		var a1 := TAU * (i + 1) / seg
		var n0 := u * cos(a0) + w * sin(a0)
		var n1 := u * cos(a1) + w * sin(a1)
		var k := d * ((ra - rb) / maxf(0.001, a.distance_to(b)))
		_put(a + n0 * ra, n0 + k, col)
		_put(b + n0 * rb, n0 + k, cb)
		_put(b + n1 * rb, n1 + k, cb)
		_put(a + n0 * ra, n0 + k, col)
		_put(b + n1 * rb, n1 + k, cb)
		_put(a + n1 * ra, n1 + k, col)
		if ra > cap:
			tri(a, a + n0 * ra, a + n1 * ra, col, b)
		if rb > cap:
			tri(b, b + n0 * rb, b + n1 * rb, cb, a)


## Ống cong qua nhiều điểm. soft: độ mềm ở đầu mút (dải khăn, đuôi tóc), root: phần gốc ống vẫn dính cứng vào người.
func tube(pts: Array, r0: float, r1: float, col: Color, seg := 6, soft := 0.0, root := 0.0) -> void:
	for i in pts.size() - 1:
		var from := v.size()
		var k0 := float(i) / (pts.size() - 1)
		var k1 := float(i + 1) / (pts.size() - 1)
		rod(pts[i], pts[i + 1], lerpf(r0, r1, k0), lerpf(r0, r1, k1), col, seg)
		if soft <= 0.0:
			continue
		var a: Vector3 = xf * pts[i]
		var b: Vector3 = xf * pts[i + 1]
		for j in range(from, v.size()):
			var k := k0 if v[j].distance_squared_to(a) < v[j].distance_squared_to(b) else k1
			sheen[j].y = soft * clampf((k - root) / (1.0 - root), 0.0, 1.0)


## Tấm vải rủ: các đỉnh thêm từ số `from` trở đi mềm dần từ cao độ top xuống bottom.
func hang(from: int, top: float, bottom: float, soft := 1.0) -> void:
	for j in range(from, v.size()):
		sheen[j].y = soft * clampf((v[j].y - top) / (bottom - top), 0.0, 1.0)


## Tiện tròn quanh trục Y: prof = [[bán kính, y, màu], ...]
func lathe(at: Vector3, prof: Array, seg := 16, flat := false, spin := 0.0) -> void:
	if lite and seg > 8:
		seg = maxi(8, ceili(seg * 0.7))
	for i in prof.size() - 1:
		var r0: float = prof[i][0]
		var r1: float = prof[i + 1][0]
		var y0: float = prof[i][1]
		var y1: float = prof[i + 1][1]
		var col: Color = prof[i + 1][2]
		var nr := y1 - y0
		var ny := r0 - r1
		for s in seg:
			var a0 := TAU * s / seg + spin
			var a1 := TAU * (s + 1) / seg + spin
			var d0 := Vector3(cos(a0), 0, sin(a0))
			var d1 := Vector3(cos(a1), 0, sin(a1))
			var dm := (d0 + d1).normalized()
			var n0 := (dm if flat else d0) * nr + Vector3(0, ny, 0)
			var n1 := (dm if flat else d1) * nr + Vector3(0, ny, 0)
			var up := Vector3(0, y0, 0)
			var uq := Vector3(0, y1, 0)
			_put(at + d0 * r0 + up, n0, col)
			_put(at + d0 * r1 + uq, n0, col)
			_put(at + d1 * r1 + uq, n1, col)
			_put(at + d0 * r0 + up, n0, col)
			_put(at + d1 * r1 + uq, n1, col)
			_put(at + d1 * r0 + up, n1, col)


## Khối cầu dẹt; lump > 0 thì gồ ghề (đá, tán lá). top = màu phía trên.
func ball(at: Vector3, r: Vector3, col: Color, seg := 10, lump := 0.0, top := Color(0, 0, 0, 0), flat := false) -> void:
	if lite:
		seg = maxi(4, ceili(seg * 0.65))
	var rings := maxi(4 if not lite else 3, seg / 2 + 1)
	var pts := []
	var ph := rng.randf() * 50.0
	for i in rings + 1:
		var row := []
		var th := PI * i / rings
		for s in seg:
			var a := TAU * (s + (0.5 if i % 2 else 0.0)) / seg
			var d := Vector3(sin(th) * cos(a), cos(th), sin(th) * sin(a))
			var k := 1.0
			if lump > 0.0:
				k += lump * (sin(d.x * 5.1 + ph) * cos(d.y * 4.3 + ph * 1.7) + sin(d.z * 6.3 + ph * 0.6) * 0.7)
			row.append(d * k)
		pts.append(row)
	var hi := top if top != Color(0, 0, 0, 0) else col
	for i in rings:
		for s in seg:
			var s1 := (s + 1) % seg
			var odd := i % 2 == 1
			var q0: Vector3 = pts[i][s]
			var q1: Vector3 = pts[i][s1]
			var q2: Vector3 = pts[i + 1][s]
			var q3: Vector3 = pts[i + 1][s1]
			var tris := [[q0, q1, q3], [q0, q3, q2]] if odd else [[q0, q1, q2], [q1, q3, q2]]
			for t in tris:
				if (t[1] - t[0]).cross(t[2] - t[0]).length_squared() < 1e-9:
					continue
				var fn: Vector3 = (t[1] - t[0]).cross(t[2] - t[0]).normalized()
				if fn.dot(t[0] + t[1] + t[2]) < 0.0:
					fn = -fn
				for p in t:
					var nm: Vector3 = fn if flat else (p / r * r.x).normalized()
					_put(at + p * r, nm, col.lerp(hi, smoothstep(-0.5, 0.9, p.y)))


## Mái ngói mũi hài kiểu đình làng: hàng ngói so le, mũi tròn như vảy cá, dốc gần thẳng, chỉ sát góc mới nhếch lên thành đầu đao.
## half = nửa cạnh dưới, top = nửa cạnh trên, curl = độ nhếch của góc (0: mái đầu hồi, không có đao), trim = màu bờ mái đắp vôi.
## sides: các phía có mái (0 trước, 2 sau, 1 và 3 là hai đầu hồi).
func tile_roof(y0: float, y1: float, half: Vector2, top: Vector2, col: Color, curl := 0.10, pitch := 0.085, trim := Color("#cbbfa3"), sides := [0, 1, 2, 3]) -> void:
	if lite:
		pitch *= 1.4
	var rows := maxi(3, int((half - top).length() / (0.10 if not lite else 0.15)))
	for side: int in sides:
		var turned := side % 2 == 1
		var hw := half.y if turned else half.x
		var tw := top.y if turned else top.x
		var hd := half.x if turned else half.y
		var td := top.x if turned else top.y
		push(Vector3.ZERO, Vector3(0, PI / 2.0 * side, 0))
		var pt := func(u: float, k: float) -> Vector3:
			# u: -1..1 dọc mép, k: 0 đỉnh mái → 1 mép dưới
			var tip := curl * pow(absf(u), 7.0) * pow(k, 5.0)
			return Vector3(u * lerpf(tw, hw, k) + signf(u) * tip * 0.45, lerpf(y1, y0, pow(k, 0.92)) + tip, lerpf(td, hd, k) + tip * 0.45)
		for r in rows:
			var k0 := float(r) / rows
			var k1 := float(r + 1) / rows + 0.02
			var w := lerpf(tw, hw, (k0 + k1) / 2.0)
			var cnt := maxi(1, int(round(w * 2.0 / pitch)))
			var off := 0.5 if r % 2 else 0.0
			for i in cnt + r % 2:
				var u0 := maxf(-1.0, -1.0 + 2.0 * (i - off) / cnt)
				var u1 := minf(1.0, -1.0 + 2.0 * (i + 1 - off) / cnt)
				var um := (u0 + u1) / 2.0
				var cc := jit(col, 0.16).lerp(Color("#6b6a48"), maxf(0.0, rnd(-0.5, 0.38)))   # viên này viên kia bám rêu
				var up := Vector3(0, 0.020, 0.006)
				var a: Vector3 = pt.call(u0, k0)
				var d: Vector3 = pt.call(u1, k0)
				var e: Vector3 = pt.call(u0, k1) + up
				var f: Vector3 = pt.call(um, k1 + 0.32 / rows) + up * 1.2
				var g: Vector3 = pt.call(u1, k1) + up
				var under := Vector3(0, y0 - 5.0, 0)
				quad(a, d, g, e, cc, under)
				tri(e, f, g, cc.lightened(0.10), under)
				var thick := Vector3(0, 0.024, 0)
				quad(e, f, f - thick, e - thick, cc.darkened(0.42), Vector3(0, y0, 0))
				quad(f, g, g - thick, f - thick, cc.darkened(0.42), Vector3(0, y0, 0))
		# tàu mái gỗ dưới mép
		var us := [-1.0, -0.94, -0.84, -0.6, 0.0, 0.6, 0.84, 0.94, 1.0]
		for i in 8:
			rod(pt.call(us[i], 1.0) - Vector3(0, 0.012, 0), pt.call(us[i + 1], 1.0) - Vector3(0, 0.012, 0), 0.020, 0.020, Color("#4f3220"), 5)
		if curl > 0.0:   # bờ dải chạy xuống góc, cuối là đầu đao cuộn nhẹ
			var ks := [0.0, 0.35, 0.62, 0.80, 0.92, 1.0]
			for i in 5:
				rod(pt.call(1.0, ks[i]) + Vector3(0, 0.03, 0), pt.call(1.0, ks[i + 1]) + Vector3(0, 0.03, 0), 0.030, 0.030, jit(trim, 0.06), 6)
			var s := curl / 0.10
			var o: Vector3 = pt.call(1.0, 1.0) + Vector3(0, 0.03, 0)
			tube([o, o + Vector3(0.040, 0.030, 0.040) * s, o + Vector3(0.055, 0.075, 0.055) * s, o + Vector3(0.035, 0.105, 0.035) * s], 0.030, 0.012, trim, 6)
		pop()
	# mặt dưới mái
	var u := y0 - 0.005
	quad(Vector3(-half.x, u, -half.y), Vector3(half.x, u, -half.y), Vector3(half.x, u, half.y), Vector3(-half.x, u, half.y), Color("#3a281b"), Vector3(0, y0 + 1.0, 0))


## Bờ nóc đắp vôi, hai đầu có con kìm cuộn vào trong; sun: mặt trời đắp nổi giữa nóc.
func ridge(at: Vector3, hl: float, sun := false, col := Color("#cbbfa3")) -> void:
	box(at + Vector3(0, 0.035, 0), Vector3(hl * 2.0, 0.080, 0.070), col, 0.012)
	box(at + Vector3(0, 0.082, 0), Vector3(hl * 2.0 + 0.03, 0.022, 0.092), col.lightened(0.10), 0.006)
	for s in [-1.0, 1.0]:
		tube([at + Vector3(s * hl, 0.05, 0), at + Vector3(s * (hl + 0.075), 0.10, 0), at + Vector3(s * (hl + 0.055), 0.18, 0), at + Vector3(s * (hl - 0.02), 0.185, 0), at + Vector3(s * (hl - 0.02), 0.135, 0)], 0.040, 0.016, col, 6)
	if not sun:
		return
	push(at + Vector3(0, 0.19, 0), Vector3(PI / 2.0, 0, 0))
	lathe(Vector3(0, -0.02, 0), [[0.0, 0.0, col], [0.075, 0.0, col], [0.075, 0.04, col], [0.0, 0.04, col]], 14)
	pop()
	for i in 5:
		var a := PI * i / 4.0
		rod(at + Vector3(cos(a) * 0.07, 0.19 + sin(a) * 0.07, 0), at + Vector3(cos(a) * 0.13, 0.19 + sin(a) * 0.13, 0), 0.018, 0.004, col, 5)


## Mái rạ: nhiều lớp bện, mép lởm chởm.
func thatch(y0: float, y1: float, half: Vector2, top: Vector2, col: Color, layers := 4) -> void:
	for l in range(layers - 1, -1, -1):
		var k0 := maxf(0.0, float(l) / layers - 0.05)
		var k1 := float(l + 1) / layers
		for side in 4:
			var turned := side % 2 == 1
			var hw := half.y if turned else half.x
			var tw := top.y if turned else top.x
			var hd := half.x if turned else half.y
			var td := top.x if turned else top.y
			push(Vector3.ZERO, Vector3(0, PI / 2.0 * side, 0))
			var w0 := lerpf(tw, hw, k0)
			var w1 := lerpf(tw, hw, k1)
			var cnt := maxi(3, int(w1 * 2.0 / (0.055 if not lite else 0.085)))
			var puff := 0.05
			for i in cnt:
				var u0 := -1.0 + 2.0 * i / cnt
				var u1 := -1.0 + 2.0 * (i + 1) / cnt
				var drop := rnd(-0.035, 0.03)
				var cc := jit(col, 0.17).darkened(0.12 * (1.0 - k1))
				var a := Vector3(u0 * w0, lerpf(y1, y0, k0) + puff * 0.3, lerpf(td, hd, k0))
				var b := Vector3(u1 * w0, a.y, a.z)
				var e := Vector3(u0 * w1, lerpf(y1, y0, k1) + puff + drop, lerpf(td, hd, k1) + 0.03)
				var g := Vector3(u1 * w1, e.y, e.z)
				quad(a, b, g, e, cc, Vector3(0, y0 - 5.0, 0))
				quad(e, g, g - Vector3(0, 0.07, 0.03), e - Vector3(0, 0.07, 0.03), cc.darkened(0.3), Vector3(0, e.y, 0))
			pop()
	var u := y0 - 0.01
	quad(Vector3(-half.x, u, -half.y), Vector3(half.x, u, -half.y), Vector3(half.x, u, half.y), Vector3(-half.x, u, half.y), col.darkened(0.65), Vector3(0, y0 + 1.0, 0))


## Vòng đá xếp (chân tháp).
func stone_ring(at: Vector3, r: float, h: float, col: Color, rows := 2, seg := 14, taper := 0.94) -> void:
	for row in rows:
		var rr := r * lerpf(1.0, taper, float(row) / maxi(1, rows))
		var hh := h / rows
		for i in seg:
			var a := TAU * (i + (0.5 if row % 2 else 0.0)) / seg
			push(at + Vector3(cos(a) * rr * 0.86, hh * (row + 0.5), sin(a) * rr * 0.86), Vector3(0, -a, 0))
			box(Vector3.ZERO, Vector3(rr * 0.32, hh * 0.97, TAU * rr / seg * 0.96), jit(col, 0.12), 0.022)
			pop()
	lathe(at, [[0.0, h * 0.97, col], [r * taper * 0.9, h * 0.97, col.darkened(0.1)]], seg)


## Đuốc tre: ống tre cắm nghiêng theo lean, đầu quấn giẻ tẩm dầu đang cháy.
func torch(at: Vector3, h := 0.42, lean := Vector3.ZERO) -> void:
	var top := at + Vector3(0, h, 0) + lean
	rod(at, top, 0.020, 0.024, Color("#b3a05a"), 6)
	for t in [0.35, 0.70]:
		var p := at.lerp(top, t)
		rod(p - Vector3(0, 0.008, 0), p + Vector3(0, 0.008, 0), 0.027, 0.027, Color("#84733a"), 6)
	rod(top - Vector3(0, 0.01, 0), top + Vector3(0, 0.055, 0), 0.032, 0.036, Color("#4a3020"), 7)
	for i in 4:
		var a := TAU * i / 4.0
		var d := Vector3(cos(a), 0, sin(a)) * 0.020
		rod(top + d + Vector3(0, 0.05, 0), top + d * 0.4 + Vector3(0, rnd(0.13, 0.17), 0), 0.022, 0.0, Color(1.0, 0.40, 0.08, 0.42), 5)
	rod(top + Vector3(0, 0.05, 0), top + Vector3(0, 0.20, 0), 0.026, 0.0, Color(1.0, 0.76, 0.24, 0.32), 5)


## Tối dần về phía chân (y = 0 → h) để mô hình bám đất, không như đang nổi.
func shade_ground(h := 0.35, k := 0.35) -> void:
	for i in v.size():
		if v[i].y < h and c[i].a >= 1.0:
			c[i] = c[i].darkened(k * (1.0 - clampf(v[i].y / h, 0.0, 1.0)))


## Tảng đá đẽo mặt phẳng: vài vòng lệch nhau, mỗi mặt một sắc, mặt trên sáng (hoặc phủ tuyết).
func boulder(at: Vector3, r: Vector3, col: Color, top: Color, seg := 7) -> void:
	var rows := [[0.92, 0.0], [1.0, 0.34], [0.80, 0.72], [0.42, 0.97]]
	var pts := []
	for i in rows.size():
		var row := []
		for s in seg:
			var a := TAU * (s + 0.5 * (i % 2)) / seg + rnd(-0.16, 0.16)
			var rr: float = rows[i][0] * rnd(0.84, 1.10)
			row.append(at + Vector3(cos(a) * rr * r.x, (rows[i][1] + rnd(-0.05, 0.05) * i) * r.y, sin(a) * rr * r.z))
		pts.append(row)
	var mid := at + Vector3(0, r.y * 0.4, 0)
	for i in rows.size() - 1:
		for s in seg:
			var s1 := (s + 1) % seg
			var lit := float(i) / (rows.size() - 1)
			var q: Array = [pts[i][s], pts[i][s1], pts[i + 1][s], pts[i + 1][s1]]
			var tris := [[q[0], q[1], q[3]], [q[0], q[3], q[2]]] if i % 2 else [[q[0], q[1], q[2]], [q[1], q[3], q[2]]]
			for t in tris:
				tri(t[0], t[1], t[2], jit(col.lerp(top, lit * lit * 0.9), 0.10), mid)
	var peak := at + Vector3(rnd(-0.1, 0.1) * r.x, r.y * 1.04, rnd(-0.1, 0.1) * r.z)
	for s in seg:
		tri(pts[-1][s], pts[-1][(s + 1) % seg], peak, jit(top, 0.05), mid)


func arrays(skinned := false) -> Array:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_TEX_UV] = sheen
	if skinned:
		var bi := PackedInt32Array()
		var bw := PackedFloat32Array()
		for i in b:
			bi.append_array([i, 0, 0, 0])
			bw.append_array([1.0, 0.0, 0.0, 0.0])
		arr[Mesh.ARRAY_BONES] = bi
		arr[Mesh.ARRAY_WEIGHTS] = bw
	return arr


## Lưới chỉ để đổ bóng: đủ thân cành nhưng lá thì lấy một phần ba số tấm, phóng to bù lại. Bóng nhìn vẫn thế mà nhẹ hơn nhiều.
func shade_mesh(mat: Material, leaf_mat: Material) -> ArrayMesh:
	var lite := new()
	lite.v = v
	lite.n = n
	lite.c = c
	lite.b = b
	lite.sheen = sheen
	for i in range(0, leaf_v.size(), 18):
		var mid := (leaf_v[i] + leaf_v[i + 2]) * 0.5
		for j in 6:
			lite.leaf_v.append(mid + (leaf_v[i + j] - mid) * 1.5)
			lite.leaf_n.append(leaf_n[i + j])
			lite.leaf_c.append(leaf_c[i + j])
			lite.leaf_uv.append(leaf_uv[i + j])
	return lite.mesh(mat, false, leaf_mat)


## Xếp đỉnh cho mặt trước quay đúng hướng pháp tuyến, rồi ghi vào TANGENT pháp tuyến chung của các đỉnh trùng chỗ.
## Game đã bỏ viền mực nên hiện chưa chỗ nào dùng TANGENT; giữ lại cho khớp với các mô hình đã đúc.
static func ink(arr: Array) -> void:
	var p: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(p.size()))
	var sum := {}
	for t in range(0, idx.size(), 3):
		var a := idx[t]
		var b := idx[t + 1]
		var d := idx[t + 2]
		var face := (p[d] - p[a]).cross(p[b] - p[a])   # Godot: mặt trước xếp theo chiều kim đồng hồ
		if face.dot(nm[a] + nm[b] + nm[d]) < 0.0:
			idx[t + 1] = d
			idx[t + 2] = b
			face = -face
		face = face.normalized()
		for q in [[a, b, d], [b, d, a], [d, a, b]]:
			var key := Vector3i((p[q[0]] * 2000.0).round())
			sum[key] = sum.get(key, Vector3.ZERO) + face * (p[q[1]] - p[q[0]]).angle_to(p[q[2]] - p[q[0]])
	var tan := PackedFloat32Array()
	for i in p.size():
		var s: Vector3 = sum.get(Vector3i((p[i] * 2000.0).round()), nm[i])
		s = s.normalized() if s.length() > 0.05 else nm[i]
		tan.append_array([s.x, s.y, s.z, 1.0])
	arr[Mesh.ARRAY_TANGENT] = tan
	arr[Mesh.ARRAY_INDEX] = idx


func mesh(mat: Material, skinned := false, leaf_mat: Material = null) -> ArrayMesh:
	var m := ArrayMesh.new()
	if not v.is_empty():
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays(skinned))
		m.surface_set_material(0, mat)
	if not leaf_v.is_empty():
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = leaf_v
		arr[Mesh.ARRAY_NORMAL] = leaf_n
		arr[Mesh.ARRAY_COLOR] = leaf_c
		arr[Mesh.ARRAY_TEX_UV] = leaf_uv
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		m.surface_set_material(m.get_surface_count() - 1, leaf_mat)
	return m
