extends RefCounted
## Mô hình cảnh vật: cây, tre, đá, núi đá vôi, nhà tranh, cổng thành, cầu, ô tháp.
## Đơn vị mét (1 m = 40 đơn vị logic). Gốc = điểm chạm đất.

const Kit = preload("res://scripts/view/mesh_kit.gd")

const GOLD := Color("#f0c04a")
const WOOD := Color("#8c5a30")
const STONE := Color("#a8a091")


## Tán lá: lõi tối bên trong, bên ngoài phủ lá nhỏ chĩa ra, càng lên trên càng sáng.
static func _leafy(k: Kit, at: Vector3, r: float, base: Color, n: int, size: float) -> void:
	k.ball(at, Vector3.ONE * r * 0.93, base.darkened(0.36), 9, 0.06, base.darkened(0.08), true)
	var sun := Color.from_hsv(base.h - 0.035, base.s * 0.92, minf(base.v * 1.34, 0.80)) if base.s > 0.15 else Color.WHITE
	for i in n:
		# rải đều trên mặt cầu, bỏ phần đáy không nhìn thấy
		var y := 1.0 - (i + 0.5) / n * 1.55
		var rr := sqrt(maxf(0.0, 1.0 - y * y))
		var a := i * 2.39996 + k.rnd(-0.2, 0.2)
		var d := Vector3(cos(a) * rr, y, sin(a) * rr)
		var p := at + d * r * k.rnd(0.86, 1.0)
		var side := d.cross(Vector3.UP if absf(y) < 0.9 else Vector3.RIGHT).normalized()
		var out := (d * 0.55 + side.cross(d) * k.rnd(-1.0, 0.2) + side * k.rnd(-0.6, 0.6)).normalized()
		var w := out.cross(d).normalized() * size * 0.42
		var c := k.jit(base.lerp(sun, clampf(y * 0.6 + 0.35, 0.0, 1.0) * 0.55).darkened(clampf(-y, 0.0, 1.0) * 0.3), 0.10)
		# pháp tuyến theo mặt cầu để cả tán nhận sáng mềm như một khối
		var nm := (d + Vector3(0, 0.25, 0)).normalized()
		var tip := p + out * size
		var mid := p + out * size * 0.45 + d * size * 0.12
		for t in [[p, mid - w, tip], [p, tip, mid + w]]:
			k._put(t[0], nm, c.darkened(0.14))
			k._put(t[1], nm, c)
			k._put(t[2], nm, c.lerp(sun, 0.25))


static func round_tree(k: Kit, base: Color, fruit := false) -> void:
	k.rod(Vector3.ZERO, Vector3(0.03, 0.62, 0), 0.10, 0.065, Color("#7a5230"), 7)
	for i in 4:
		var a := i * TAU / 4.0 + 0.4
		k.rod(Vector3(cos(a) * 0.16, 0.0, sin(a) * 0.16), Vector3(0, 0.16, 0), 0.022, 0.06, Color("#6b4628"), 5)
	for q in [[0.0, 0.92, 0.0, 0.46], [-0.33, 0.78, 0.10, 0.31], [0.34, 0.80, 0.05, 0.31], [0.05, 0.78, 0.34, 0.31], [-0.02, 0.80, -0.32, 0.31], [0.08, 1.24, 0.0, 0.33], [-0.2, 1.12, 0.12, 0.27]]:
		_leafy(k, Vector3(q[0] + k.rnd(-0.05, 0.05), q[1], q[2] + k.rnd(-0.05, 0.05)), q[3] * k.rnd(0.94, 1.08), k.jit(base, 0.07), 66, 0.145)
	if fruit:
		for i in 14:
			var a := k.rnd(0, TAU)
			k.ball(Vector3(cos(a) * k.rnd(0.35, 0.55), k.rnd(0.65, 1.2), sin(a) * k.rnd(0.35, 0.55)), Vector3.ONE * 0.045, Color("#ff7a2a"), 6)


static func pine(k: Kit, snow: bool) -> void:
	k.rod(Vector3.ZERO, Vector3(0, 0.5, 0), 0.09, 0.07, Color("#6b4528"), 7)
	for l in 5:
		var y := 0.28 + l * 0.27
		var r := 0.52 - l * 0.088
		var g := Color("#3a5a49").lightened(l * 0.05)
		var pts := 11
		for i in pts:
			var a0 := TAU * i / pts + l * 0.3
			var a1 := TAU * (i + 1) / pts + l * 0.3
			var am := (a0 + a1) / 2.0
			var tip := Vector3(0, y + 0.44, 0)
			var e0 := Vector3(cos(a0) * r * 0.84, y + 0.07, sin(a0) * r * 0.84)
			var e1 := Vector3(cos(a1) * r * 0.84, y + 0.07, sin(a1) * r * 0.84)
			var em := Vector3(cos(am) * r * 1.06, y - 0.05, sin(am) * r * 1.06)
			var c := k.jit(g, 0.1)
			k.tri(tip, e0, em, c, Vector3(0, y - 0.5, 0))
			k.tri(tip, em, e1, c.darkened(0.07), Vector3(0, y - 0.5, 0))
			k.tri(e0, em, e1, g.darkened(0.45), Vector3(0, y + 1.0, 0))
			if snow:
				k.tri(tip + Vector3(0, 0.02, 0), tip.lerp(e0, 0.72) + Vector3(0, 0.035, 0), tip.lerp(em, 0.80) + Vector3(0, 0.045, 0), Color("#f4f8ff"), Vector3(0, y - 0.5, 0))
				k.tri(tip + Vector3(0, 0.02, 0), tip.lerp(em, 0.80) + Vector3(0, 0.045, 0), tip.lerp(e1, 0.72) + Vector3(0, 0.035, 0), Color("#e6eefb"), Vector3(0, y - 0.5, 0))


static func _blade(k: Kit, a: Vector3, dir: Vector3, l: float, w: float, col: Color, droop := 0.3) -> void:
	var s := dir.cross(Vector3.UP).normalized() * w
	var m := a + dir * l * 0.5 + Vector3(0, -droop * l * 0.12, 0)
	var t := a + dir * l + Vector3(0, -droop * l * 0.6, 0)
	k.tri(a, m + s, m - s, col, m - Vector3(0, 1, 0))
	k.tri(m + s, t, m - s, col.lightened(0.08), m - Vector3(0, 1, 0))


static func bamboo(k: Kit) -> void:
	for i in 9:
		var a := k.rnd(0, TAU)
		var b := Vector3(cos(a) * k.rnd(0.03, 0.28), 0, sin(a) * k.rnd(0.03, 0.28))
		var h := k.rnd(1.35, 2.15)
		var lean := Vector3(b.x, 0, b.z) * k.rnd(0.7, 1.7)
		var col := k.jit(Color("#8f9a52") if i % 3 else Color("#b3a35a"), 0.12)
		var prev := b
		var n := 8
		for s in n:
			var t := float(s + 1) / n
			var q := b + Vector3(0, h * t, 0) + lean * t * t
			k.rod(prev, q, 0.034 * (1.0 - t * 0.55), 0.033 * (1.0 - t * 0.6), col, 6)
			k.rod(q - Vector3(0, 0.012, 0), q + Vector3(0, 0.012, 0), 0.041 * (1.0 - t * 0.55), 0.041 * (1.0 - t * 0.55), col.darkened(0.3), 6)
			if s > 2:
				for z in 5:
					var d := Vector3.FORWARD.rotated(Vector3.UP, k.rnd(0, TAU)) + Vector3(0, k.rnd(-0.1, 0.4), 0)
					_blade(k, q, d.normalized(), k.rnd(0.24, 0.40), 0.032, k.jit(Color("#5b6f3e").lerp(Color("#a19c58"), t * k.rnd(0.2, 0.9)), 0.12), 1.0)
			prev = q


static func banana(k: Kit) -> void:
	k.rod(Vector3.ZERO, Vector3(0.03, 0.85, 0), 0.095, 0.06, Color("#a39f62"), 8, Color("#8f9658"))
	for i in 8:
		var a := TAU * i / 8.0 + k.rnd(-0.2, 0.2)
		var d := Vector3(cos(a), 0, sin(a))
		var side := d.cross(Vector3.UP)
		var l := k.rnd(0.65, 0.9)
		var col := k.jit(Color("#677a3d"), 0.1)
		var prev := Vector3(0.03, 0.84, 0)
		var pw := 0.02
		for s in 6:
			var t := (s + 1) / 6.0
			var q := Vector3(0.03, 0.84, 0) + d * l * t + Vector3(0, sin(t * PI * 0.72) * 0.42 - t * t * 0.22, 0)
			var w := sin(minf(1.0, t * 1.02) * PI * 0.94) * 0.13 + 0.012
			var dn := Vector3(0, -0.05, 0)
			k.quad(prev, prev + side * pw + dn, q + side * w + dn, q, col, prev - Vector3(0, 2, 0))
			k.quad(prev, prev - side * pw + dn, q - side * w + dn, q, col.darkened(0.12), prev - Vector3(0, 2, 0))
			k.rod(prev, q, 0.012, 0.01, Color("#c0c088"), 4)
			prev = q
			pw = w
	k.tube([Vector3(0.03, 0.82, 0.02), Vector3(0.10, 0.80, 0.14), Vector3(0.12, 0.62, 0.19), Vector3(0.12, 0.44, 0.19)], 0.020, 0.013, Color("#7f9a3e"), 6)
	for row in 3:
		for i in 7:
			var a := TAU * i / 7.0 + row * 0.4
			var d := Vector3(cos(a), 0, sin(a))
			var p := Vector3(0.12, 0.72 - row * 0.075, 0.185)
			k.tube([p + d * 0.012, p + d * 0.055 + Vector3(0, 0.012, 0), p + d * 0.068 + Vector3(0, 0.055, 0)], 0.018, 0.008, k.jit(Color("#e9d24a") if row < 2 else Color("#b5cc4c"), 0.08), 5)
	k.lathe(Vector3(0.12, 0.34, 0.19), [[0.0, 0.0, Color("#6e2348")], [0.034, 0.035, Color("#8a2d58")], [0.036, 0.075, Color("#8a2d58")], [0.0, 0.12, Color("#a8487a")]], 8)


## Cụm đá: ba tảng đẽo mặt phẳng, rêu (hoặc tuyết) phủ phía trên, vài viên sỏi dưới chân.
static func rock(k: Kit, snow := false) -> void:
	var c := Color("#847d72") if not snow else Color("#6f7a90")
	var hi := Color("#cfc7b4") if not snow else Color("#f6faff")
	k.boulder(Vector3(-0.04, -0.03, 0), Vector3(0.27, 0.36, 0.24), c, hi, 8)
	k.boulder(Vector3(0.23, -0.03, 0.09), Vector3(0.17, 0.20, 0.16), c.lightened(0.05), hi, 7)
	k.boulder(Vector3(-0.22, -0.03, 0.17), Vector3(0.11, 0.12, 0.11), c.darkened(0.06), hi, 6)
	for i in 5:
		var a := k.rnd(0, TAU)
		k.boulder(Vector3(cos(a) * k.rnd(0.30, 0.40), -0.02, sin(a) * k.rnd(0.28, 0.36)), Vector3.ONE * k.rnd(0.03, 0.055), c, hi, 5)
	if not snow:
		for q in [[-0.10, 0.30, 0.06, 0.11], [0.05, 0.31, -0.05, 0.08], [0.24, 0.155, 0.10, 0.08]]:
			k.ball(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[3] * 0.38, q[3] * 0.9), Color("#5e6d3c"), 8, 0.12, Color("#8f985c"), true)
	k.shade_ground(0.14, 0.3)


## Núi đá vôi dựng đứng có cây bụi trên đỉnh.
static func karst(k: Kit, theme: int) -> void:
	var lo: Color = [Color("#7b7c72"), Color("#7b7c72"), Color("#68728a"), Color("#5f665c"), Color("#2b2628")][theme]
	var hi: Color = [Color("#c3c0ae"), Color("#c3c0ae"), Color("#eef4ff"), Color("#9aa08a"), Color("#6b5a55")][theme]
	for q in [[0.0, 0.0, 1.0, 3.6], [0.85, 0.25, 0.72, 2.5], [-0.8, 0.2, 0.66, 2.1], [0.2, 0.7, 0.6, 1.5]]:
		var h: float = q[3]
		var r: float = q[2]
		var prof := []
		var seg := 11
		var rows := 9
		var ph := k.rnd(0, 9)
		var ring := func(i: int, s: int) -> Vector3:
			var t := float(i) / rows
			var a := TAU * s / seg
			var rr := r * (1.0 - 0.28 * t - 0.72 * pow(t, 5.0)) * (1.0 + 0.16 * sin(a * 3.0 + ph) + 0.10 * sin(t * 11.0 + a * 2.0 + ph))
			return Vector3(q[0] + cos(a) * rr, h * t - 0.3, q[1] + sin(a) * rr)
		prof.clear()
		for i in rows:
			for s in seg:
				var ctr := Vector3(q[0], h * (i + 0.5) / rows, q[1])
				var t := float(i) / rows
				var col := k.jit(lo.lerp(hi, 0.25 + 0.65 * t * (0.6 + 0.4 * sin(s * 2.3 + ph))), 0.09)
				k.quad(ring.call(i, s), ring.call(i + 1, s), ring.call(i + 1, s + 1), ring.call(i, s + 1), col, ctr)
		if theme < 2 or theme == 3:
			for z in 7:
				var a := k.rnd(0, TAU)
				k.ball(Vector3(q[0] + cos(a) * r * k.rnd(0.0, 0.62), h - k.rnd(0.32, 0.62), q[1] + sin(a) * r * k.rnd(0.0, 0.62)), Vector3.ONE * k.rnd(0.16, 0.32) * r * 1.3, Color("#44572f"), 8, 0.1, Color("#838c4f"), true)


## Cây đước: rễ chống xoè trên bùn, tán thấp và rậm.
static func mangrove(k: Kit) -> void:
	var bark := Color("#5d4a37")
	for i in 9:
		var a := TAU * i / 9.0 + k.rnd(-0.2, 0.2)
		var d := Vector3(cos(a), 0, sin(a))
		var r := k.rnd(0.32, 0.52)
		k.tube([d * r - Vector3(0, 0.05, 0), d * r * 0.86 + Vector3(0, 0.22, 0), d * r * 0.42 + Vector3(0, 0.42, 0), Vector3(0, 0.56, 0)], 0.022, 0.045, k.jit(bark, 0.12), 5)
	k.rod(Vector3(0, 0.46, 0), Vector3(0.05, 0.95, 0.02), 0.085, 0.06, bark, 7)
	for i in 4:
		var a := i * TAU / 4.0 + 0.6
		k.rod(Vector3(0.03, 0.80, 0), Vector3(cos(a) * 0.36, 1.08, sin(a) * 0.36), 0.045, 0.02, bark, 5)
	for q in [[0.0, 1.22, 0.0, 0.40], [-0.38, 1.08, 0.12, 0.29], [0.38, 1.10, -0.05, 0.30], [0.05, 1.06, 0.38, 0.28], [-0.05, 1.08, -0.38, 0.28]]:
		_leafy(k, Vector3(q[0], q[1], q[2]), q[3] * k.rnd(0.92, 1.1), k.jit(Color("#3f5636"), 0.09), 58, 0.13)
	# rêu rủ
	for i in 10:
		var a := k.rnd(0, TAU)
		var p := Vector3(cos(a) * k.rnd(0.3, 0.6), 0.96, sin(a) * k.rnd(0.3, 0.6))
		k.rod(p, p - Vector3(0, k.rnd(0.16, 0.34), 0), 0.022, 0.003, Color("#7d8a5a"), 4)


## Cây chết khô; ember: than còn đỏ ở đầu cành.
static func dead_tree(k: Kit, bark: Color, ember := false) -> void:
	var top := Vector3(k.rnd(-0.08, 0.08), 0.86, k.rnd(-0.08, 0.08))
	k.rod(Vector3.ZERO, top * Vector3(0.5, 0.55, 0.5), 0.10, 0.075, bark, 7)
	k.rod(top * Vector3(0.5, 0.55, 0.5), top, 0.075, 0.045, bark, 7)
	for i in 5:
		var a := TAU * i / 5.0
		k.rod(Vector3(cos(a) * 0.2, -0.02, sin(a) * 0.2), Vector3(0, 0.16, 0), 0.02, 0.06, bark.darkened(0.15), 5)
	for i in 7:
		var a := i * 2.4 + k.rnd(-0.3, 0.3)
		var y := 0.42 + i * 0.075
		var d := Vector3(cos(a), k.rnd(0.35, 0.9), sin(a)).normalized()
		var l := k.rnd(0.34, 0.58)
		var o := top * (y / 0.86)
		var m := o + d * l * 0.6
		var e := o + d * l + Vector3(0, k.rnd(0.02, 0.14), 0)
		k.rod(o, m, 0.038, 0.024, k.jit(bark, 0.1), 5)
		k.rod(m, e, 0.024, 0.004, k.jit(bark, 0.1), 5)
		var s := d.cross(Vector3.UP).normalized()
		k.rod(m, m + (d + s * k.rnd(-1.0, 1.0)).normalized() * l * 0.42, 0.017, 0.003, bark, 4)
		if ember and i % 2 == 0:
			k.ball(e, Vector3.ONE * 0.026, Color(1.0, 0.45, 0.1, 0.0), 6)


## Cụm sậy cao mọc ở mép nước.
static func reed(k: Kit) -> void:
	for i in 12:
		var a := k.rnd(0, TAU)
		var b := Vector3(cos(a), 0, sin(a)) * k.rnd(0.02, 0.16)
		var t := b * 1.7 + Vector3(0, k.rnd(0.42, 0.72), 0)
		k.rod(b, t, 0.011, 0.006, k.jit(Color("#7d8347"), 0.14), 4)
		if i % 2:
			k.rod(t - Vector3(0, 0.02, 0), t + Vector3(0, 0.10, 0), 0.022, 0.018, k.jit(Color("#6b4527"), 0.1), 6)
		else:
			_blade(k, b.lerp(t, 0.5), Vector3(cos(a), 0.8, sin(a)).normalized(), 0.3, 0.014, k.jit(Color("#8b9350"), 0.12), 0.8)


## Cột đá ba-dan sáu cạnh, khe còn đỏ.
static func basalt(k: Kit) -> void:
	for q in [[0.0, 0.0, 0.62], [0.20, 0.05, 0.42], [-0.19, 0.07, 0.48], [0.08, 0.20, 0.30], [-0.10, -0.18, 0.36], [0.17, -0.16, 0.24]]:
		var c := k.jit(Color("#3b3537"), 0.12)
		k.lathe(Vector3(q[0], -0.05, q[1]), [[0.115, 0.0, c.darkened(0.25)], [0.11, q[2], c], [0.0, float(q[2]) + 0.012, c.lightened(0.18)]], 6, true)
	k.ball(Vector3(0.0, -0.03, 0.02), Vector3(0.36, 0.045, 0.34), Color(1.0, 0.36, 0.06, 0.25), 10, 0.1)


## Ngọn núi lửa ở hậu cảnh: sườn đá xẻ rãnh, miệng rực lửa, dung nham chảy xuống.
static func volcano(k: Kit) -> void:
	var seg := 26
	var rows := 9
	var H := 4.6
	var ring := func(i: int, s: int) -> Vector3:
		var t := float(i) / rows
		var a := TAU * s / seg
		var r := lerpf(4.3, 1.05, pow(t, 0.62)) * (1.0 + 0.07 * sin(a * 7.0) * (1.0 - t * 0.5) + 0.05 * sin(a * 3.0 + 1.0))
		return Vector3(cos(a) * r, H * t + 0.12 * sin(a * 5.0) * t, sin(a) * r)
	for i in rows:
		for s in seg:
			var t := float(i) / rows
			var a := TAU * (s + 0.5) / seg
			var c := k.jit(Color("#2d2729").lerp(Color("#6a5550"), 0.15 + 0.5 * t + 0.25 * maxf(0.0, sin(a * 7.0))), 0.10)
			if (s == 5 or s == 6 or s == 9) and t > (0.1 if s != 9 else 0.45):
				c = Color(1.0, 0.16 + 0.16 * t, 0.02, 0.62)
			k.quad(ring.call(i, s), ring.call(i + 1, s), ring.call(i + 1, s + 1), ring.call(i, s + 1), c, Vector3(0, H * (i + 0.3) / rows, 0))
	for s in seg:
		var a0 := TAU * s / seg
		var a1 := TAU * (s + 1) / seg
		k.tri(Vector3(0, H - 0.25, 0), Vector3(cos(a1) * 1.05, H, sin(a1) * 1.05), Vector3(cos(a0) * 1.05, H, sin(a0) * 1.05), Color(1.0, 0.36, 0.05, 0.5), Vector3(0, H - 3.0, 0))


static func bush(k: Kit, base: Color) -> void:
	for q in [[0.0, 0.14, 0.0, 0.2], [0.18, 0.10, 0.05, 0.15], [-0.17, 0.10, 0.03, 0.15], [0.02, 0.09, 0.16, 0.14]]:
		_leafy(k, Vector3(q[0], q[1], q[2]), q[3], k.jit(base, 0.07), 34, 0.088)


static func tuft(k: Kit, base: Color, flower := Color(0, 0, 0, 0)) -> void:
	for i in 7:
		var a := TAU * i / 7.0 + k.rnd(-0.3, 0.3)
		var d := Vector3(cos(a), 0, sin(a))
		var h := k.rnd(0.10, 0.18)
		var s := d.cross(Vector3.UP) * 0.013
		var t := d * k.rnd(0.03, 0.09) + Vector3(0, h, 0)
		var c := k.jit(base, 0.14)
		var p := d * 0.015
		k._put(p - s, Vector3.UP, c.darkened(0.25))
		k._put(t, Vector3.UP, c.lightened(0.22))
		k._put(p + s, Vector3.UP, c.darkened(0.25))
	if flower.a > 0.0:
		for i in 3:
			var p := Vector3(k.rnd(-0.09, 0.09), k.rnd(0.13, 0.2), k.rnd(-0.09, 0.09))
			k.rod(Vector3(p.x * 0.3, 0, p.z * 0.3), p, 0.006, 0.005, base, 3)
			for z in 5:
				var a := TAU * z / 5.0
				k.ball(p + Vector3(cos(a) * 0.026, 0, sin(a) * 0.026), Vector3(0.02, 0.012, 0.02), k.jit(flower, 0.06), 5)
			k.ball(p + Vector3(0, 0.01, 0), Vector3.ONE * 0.014, GOLD, 5)


static func rice(k: Kit) -> void:
	for i in 6:
		var a := k.rnd(0, TAU)
		var d := Vector3(cos(a), 0, sin(a))
		var s := d.cross(Vector3.UP) * 0.012
		var t := d * 0.07 + Vector3(0, k.rnd(0.14, 0.2), 0)
		k._put(-s, Vector3.UP, Color("#8a9a2c"))
		k._put(t, Vector3.UP, Color("#f2d650"))
		k._put(s, Vector3.UP, Color("#8a9a2c"))
		k.ball(t, Vector3(0.012, 0.028, 0.012), Color("#f0c23a"), 4)


static func hut(k: Kit) -> void:
	k.box(Vector3(0, 0.05, 0), Vector3(1.25, 0.1, 0.95), Color("#9a8a6c"), 0.02)
	k.box(Vector3(0, 0.38, 0), Vector3(1.05, 0.58, 0.75), Color("#e3c78c"), 0.02)
	for x in [-0.53, 0.0, 0.53]:
		for z in [-0.38, 0.38]:
			k.rod(Vector3(x, 0.08, z), Vector3(x, 0.72, z), 0.032, 0.03, Color("#7a4f2a"), 6)
	k.box(Vector3(-0.25, 0.32, 0.385), Vector3(0.24, 0.44, 0.02), Color("#5b3a20"), 0.01)
	k.box(Vector3(0.27, 0.42, 0.385), Vector3(0.26, 0.2, 0.02), Color(1.0, 0.72, 0.3, 0.6), 0.005)
	k.thatch(0.66, 1.16, Vector2(0.78, 0.62), Vector2(0.42, 0.05), Color("#d9ad4a"), 4)
	k.rod(Vector3(-0.44, 1.19, 0), Vector3(0.44, 1.19, 0), 0.045, 0.045, Color("#b98d38"), 6)
	for s in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			k.rod(Vector3(s * 0.40, 1.08, z * 0.11), Vector3(s * 0.43, 1.32, -z * 0.10), 0.020, 0.014, Color("#7a4f2a"), 5)
	k.box(Vector3(-0.25, 0.05, 0.54), Vector3(0.34, 0.07, 0.16), Color("#a89a7e"), 0.015)
	k.rod(Vector3(0.10, 0.62, 0.45), Vector3(0.46, 0.62, 0.45), 0.010, 0.010, Color("#7a4f2a"), 5)
	for i in 6:
		k.rod(Vector3(0.13 + i * 0.06, 0.61, 0.45), Vector3(0.13 + i * 0.06, 0.50, 0.45), 0.017, 0.010, k.jit(Color("#f0b030"), 0.12), 5)
	for q in [[0.27, 0.42, 0.40, 0.022, 0.2], [0.27, 0.42, 0.40, 0.26, 0.022]]:
		k.box(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[4], 0.014), Color("#6b4322"), 0.0)
	k.lathe(Vector3(0.78, 0.0, 0.3), [[0.0, 0.0, Color("#a5623a")], [0.1, 0.0, Color("#a5623a")], [0.14, 0.1, Color("#b8703f")], [0.11, 0.2, Color("#b8703f")], [0.08, 0.2, Color("#2a5b74")], [0.0, 0.18, Color("#2a5b74")]], 10)


## Cây rơm: nhiều lớp rơm rủ quanh một cọc tre, mép lởm chởm.
static func haystack(k: Kit) -> void:
	var prof := [[0.05, 0.74], [0.17, 0.62], [0.27, 0.46], [0.33, 0.30], [0.35, 0.15], [0.32, 0.0]]
	k.lathe(Vector3.ZERO, [[0.29, 0.0, Color("#8f6a22")], [0.31, 0.16, Color("#a67c2c")], [0.24, 0.42, Color("#b98d38")], [0.03, 0.70, Color("#cda043")]], 12)
	for l in range(prof.size() - 2, -1, -1):
		var r0: float = prof[l][0]
		var r1: float = prof[l + 1][0] + 0.025
		var n := 14 + l * 5
		for i in n:
			var a0 := TAU * i / n + k.rnd(-0.03, 0.03)
			var a1 := a0 + TAU / n * 1.12
			var y1: float = prof[l + 1][1] + k.rnd(-0.045, 0.02)
			if l == prof.size() - 2:
				y1 = maxf(y1, 0.0)
			var c := k.jit(Color("#d39a34").lerp(Color("#e9c360"), 1.0 - l / 4.0), 0.15)
			var a := Vector3(cos(a0) * r0, prof[l][1] + 0.02, sin(a0) * r0)
			var b := Vector3(cos(a1) * r0, prof[l][1] + 0.02, sin(a1) * r0)
			var d := Vector3(cos(a1) * r1, y1, sin(a1) * r1)
			var e := Vector3(cos(a0) * r1, y1, sin(a0) * r1)
			k.quad(a, b, d, e, c, Vector3(0, prof[l + 1][1], 0))
	k.rod(Vector3(0, 0.6, 0), Vector3(0, 0.96, 0), 0.020, 0.014, Color("#cdb75a"), 6)
	k.rod(Vector3(0, 0.70, 0), Vector3(0, 0.75, 0), 0.050, 0.044, Color("#8f5a2a"), 8)
	for i in 9:
		var a := k.rnd(0, TAU)
		var p := Vector3(cos(a) * k.rnd(0.33, 0.46), 0.012, sin(a) * k.rnd(0.33, 0.46))
		var q := k.rnd(0, TAU)
		k.rod(p, p + Vector3(cos(q) * 0.11, 0.004, sin(q) * 0.11), 0.008, 0.006, Color("#dcb04a"), 4)


## Trâu gặm cỏ, trên lưng có con cò trắng đậu. k.bone là số thứ tự trong BONES của buffalo.gd.
static func buffalo(k: Kit) -> void:
	var g := Color("#5b5765")
	var hi := g.lightened(0.16)
	for x in [-0.23, 0.20]:
		for s in [-1.0, 1.0]:
			k.rod(Vector3(x, 0.26, s * 0.10), Vector3(x + 0.02, 0.06, s * 0.105), 0.060, 0.038, g, 8)
			k.rod(Vector3(x + 0.02, 0.06, s * 0.105), Vector3(x + 0.025, 0.0, s * 0.105), 0.042, 0.048, Color("#2b272e"), 8)
	k.bone = 1
	k.ball(Vector3(-0.04, 0.33, 0), Vector3(0.33, 0.175, 0.175), g.darkened(0.18), 14, 0.0, hi)
	k.bone = 0
	k.ball(Vector3(-0.22, 0.34, 0), Vector3(0.16, 0.17, 0.165), g.darkened(0.1), 11, 0.0, hi)
	k.ball(Vector3(0.17, 0.37, 0), Vector3(0.17, 0.17, 0.15), g.darkened(0.1), 11, 0.0, hi)
	k.bone = 2
	k.rod(Vector3(0.24, 0.37, 0), Vector3(0.43, 0.27, 0.02), 0.110, 0.075, g, 9)
	k.lathe(Vector3(0.335, 0.215, 0.012), [[0.0, 0.0, Color("#cfc6c4")], [0.055, 0.01, Color("#cfc6c4")], [0.04, 0.035, Color("#cfc6c4")]], 8)
	# đầu cúi xuống, mõm sáng màu
	k.bone = 3
	k.ball(Vector3(0.46, 0.26, 0.02), Vector3(0.095, 0.085, 0.075), g, 10, 0.0, hi)
	k.rod(Vector3(0.48, 0.25, 0.02), Vector3(0.58, 0.15, 0.025), 0.066, 0.050, g, 8)
	k.ball(Vector3(0.592, 0.142, 0.025), Vector3(0.050, 0.045, 0.055), Color("#a8989c"), 8)
	for s in [-1.0, 1.0]:
		k.tube([Vector3(0.43, 0.32, 0.02 + s * 0.05), Vector3(0.40, 0.37, 0.02 + s * 0.17), Vector3(0.33, 0.43, 0.02 + s * 0.24), Vector3(0.23, 0.47, 0.02 + s * 0.22), Vector3(0.16, 0.48, 0.02 + s * 0.15)], 0.036, 0.007, Color("#eadfc2"), 7)
		k.ball(Vector3(0.515, 0.265, 0.02 + s * 0.062), Vector3.ONE * 0.015, Color("#120d10"), 6)
		k.bone = 4 if s < 0.0 else 5
		k.ball(Vector3(0.41, 0.28, 0.02 + s * 0.12), Vector3(0.032, 0.020, 0.064), g.darkened(0.1), 7)
		k.bone = 3
	k.bone = 6
	k.rod(Vector3(-0.35, 0.40, 0), Vector3(-0.41, 0.30, 0.03), 0.020, 0.016, g, 5)
	k.bone = 7
	k.ball(Vector3(-0.41, 0.30, 0.03), Vector3.ONE * 0.016, g, 5)
	k.rod(Vector3(-0.41, 0.30, 0.03), Vector3(-0.40, 0.18, 0.05), 0.016, 0.011, g, 5)
	k.ball(Vector3(-0.40, 0.15, 0.05), Vector3(0.020, 0.045, 0.020), Color("#2b272e"), 6)
	# cò trắng
	k.bone = 1
	var w := Color("#fbfbf6")
	for z in [-0.015, 0.015]:
		k.rod(Vector3(-0.10, 0.49, z), Vector3(-0.10, 0.58, z), 0.005, 0.005, Color("#3b3a30"), 4)
	k.ball(Vector3(-0.115, 0.61, 0), Vector3(0.070, 0.038, 0.036), w, 9)
	k.rod(Vector3(-0.17, 0.605, 0), Vector3(-0.23, 0.58, 0), 0.026, 0.004, w, 5)
	k.bone = 8
	k.tube([Vector3(-0.06, 0.625, 0), Vector3(-0.03, 0.66, 0), Vector3(-0.05, 0.70, 0), Vector3(-0.02, 0.735, 0)], 0.017, 0.012, w, 6)
	k.ball(Vector3(-0.012, 0.742, 0), Vector3(0.024, 0.018, 0.017), w, 7)
	k.rod(Vector3(0.005, 0.740, 0), Vector3(0.065, 0.722, 0), 0.007, 0.001, Color("#f0a020"), 4)
	k.bone = 0


## Ô xây tháp: nền đất nện lát đá phiến không đều, viền đá thấp, cọc mốc buộc dải đỏ.
static func slot(k: Kit) -> void:
	k.lathe(Vector3.ZERO, [[0.0, 0.055, Color("#a08a66")], [0.56, 0.05, Color("#a08a66")], [0.66, 0.02, Color("#8a7452")], [0.74, -0.06, Color("#7a6646")]], 22)
	for ring in [[0, 1, 0.0], [1, 6, 0.27], [2, 11, 0.49]]:
		for i in ring[1]:
			var a: float = TAU * (i + 0.5 * ring[0]) / ring[1] + k.rnd(-0.07, 0.07)
			var r: float = ring[2] + k.rnd(-0.015, 0.015)
			k.push(Vector3(cos(a) * r, 0.06 + k.rnd(-0.008, 0.012), sin(a) * r), Vector3(k.rnd(-0.03, 0.03), -a + k.rnd(-0.12, 0.12), k.rnd(-0.03, 0.03)))
			var w := 0.12 if ring[0] == 0 else 0.105
			var n := 6
			var c := k.jit(Color("#b9ad95"), 0.13)
			var top := []
			for j in n:
				var b := TAU * j / n + 0.3
				top.append(Vector3(cos(b) * w * k.rnd(0.85, 1.08), 0.022, sin(b) * w * k.rnd(0.95, 1.2)))
			for j in n:
				var p: Vector3 = top[j]
				var q: Vector3 = top[(j + 1) % n]
				k.tri(Vector3(0, 0.024, 0), p, q, c, Vector3(0, -1, 0))
				k.quad(p, q, q * Vector3(1.08, -0.6, 1.08), p * Vector3(1.08, -0.6, 1.08), c.darkened(0.3), Vector3.ZERO)
			k.pop()
	for i in 4:
		var a := TAU * i / 4.0 + 0.5
		var p := Vector3(cos(a) * 0.66, 0.0, sin(a) * 0.66)
		k.rod(p, p + Vector3(0, 0.24, 0), 0.032, 0.026, WOOD, 6)
		k.rod(p + Vector3(0, 0.17, 0), p + Vector3(0, 0.215, 0), 0.036, 0.036, Color("#c5362a"), 6)


static func signpost(k: Kit) -> void:
	k.rod(Vector3.ZERO, Vector3(0, 0.75, 0), 0.04, 0.035, WOOD, 7)
	k.push(Vector3(0.05, 0.62, 0.03), Vector3(0, -0.15, 0.03))
	k.box(Vector3(0.1, 0, 0), Vector3(0.62, 0.2, 0.05), Color("#b98048"), 0.02)
	k.tri(Vector3(0.41, 0.1, 0.02), Vector3(0.41, -0.1, 0.02), Vector3(0.55, 0, 0.02), Color("#b98048"), Vector3(0.4, 0, -1))
	k.box(Vector3(0.08, 0, 0.03), Vector3(0.34, 0.035, 0.01), Color("#f7e7bd"), 0.0)
	k.pop()


## Cổng thành: tường gạch, vòm cổng, lầu hai tầng mái cong. Đường đi vào từ phía -Z (sau) hoặc xoay.
static func gate(k: Kit) -> void:
	var brick := Color("#b0714e")
	var cap := Color("#cdbd9b")
	for sx in [-1.0, 1.0]:
		var x0: float = sx * 0.62
		for row in 6:
			for i in 5:
				var x: float = x0 + sx * (0.14 + i * 0.27 + (0.12 if row % 2 else 0.0))
				if absf(x) > 2.1:
					continue
				k.box(Vector3(x, 0.09 + row * 0.18, 0), Vector3(0.265, 0.172, 0.62), k.jit(brick, 0.1), 0.02)
		k.box(Vector3(sx * 1.36, 1.14, 0), Vector3(1.6, 0.09, 0.72), cap, 0.02)
		for i in 5:
			for z in [-0.28, 0.28]:
				k.box(Vector3(sx * (0.72 + i * 0.3), 1.27, z), Vector3(0.18, 0.2, 0.13), k.jit(brick.lightened(0.05), 0.08), 0.02)
		# tháp canh góc
		k.push(Vector3(sx * 2.05, 0, 0))
		k.stone_ring(Vector3.ZERO, 0.42, 1.55, brick, 8, 10, 0.92)
		k.lathe(Vector3(0, 1.55, 0), [[0.36, 0.0, cap], [0.46, 0.04, cap], [0.46, 0.13, cap], [0.0, 0.13, cap]], 12)
		for i in 4:
			var a := TAU * (i + 0.5) / 4.0
			k.rod(Vector3(cos(a) * 0.32, 1.66, sin(a) * 0.32), Vector3(cos(a) * 0.32, 2.05, sin(a) * 0.32), 0.035, 0.035, Color("#93301f"), 6)
		k.tile_roof(2.02, 2.46, Vector2(0.52, 0.52), Vector2(0.04, 0.04), Color("#a83c28"), 0.12)
		k.ball(Vector3(0, 2.52, 0), Vector3.ONE * 0.07, GOLD, 8)
		k.lantern(Vector3(0, 1.86, 0), 0.085)
		k.pop()
	# khối cổng có vòm
	var seg := 9
	for i in seg:
		var a0 := PI * i / seg
		var a1 := PI * (i + 1) / seg
		var am := (a0 + a1) / 2.0
		k.push(Vector3(cos(am) * 0.60, 0.72 + sin(am) * 0.60, 0), Vector3(0, 0, am))
		k.box(Vector3.ZERO, Vector3(0.2, 0.235, 0.86), k.jit(cap, 0.07), 0.02)
		k.pop()
	for sx in [-1.0, 1.0]:
		for row in 4:
			k.box(Vector3(sx * 0.62, 0.09 + row * 0.18, 0), Vector3(0.22, 0.172, 0.86), k.jit(cap, 0.07), 0.02)
		k.box(Vector3(sx * 0.62, 1.22, 0), Vector3(0.36, 0.38, 0.8), brick, 0.02)
		# cánh cổng mở vào trong
		k.push(Vector3(sx * 0.5, 0.55, 0.36), Vector3(0, sx * 0.5, 0))
		k.box(Vector3(sx * 0.02, 0, 0.18), Vector3(0.06, 1.1, 0.46), Color("#8a3222"), 0.015)
		for y in [-0.35, 0.0, 0.35]:
			k.ball(Vector3(-sx * 0.02, y, 0.18), Vector3.ONE * 0.035, GOLD, 6)
		k.pop()
	k.box(Vector3(0, 1.5, 0), Vector3(1.7, 0.12, 0.95), cap, 0.02)
	k.box(Vector3(0, 1.34, 0.44), Vector3(0.66, 0.2, 0.04), Color("#8a2f1f"), 0.01)
	for i in 3:
		k.ball(Vector3(-0.18 + i * 0.18, 1.34, 0.47), Vector3(0.045, 0.045, 0.02), GOLD, 7)
	for sx in [-1.0, 1.0]:
		# phướn đỏ treo mặt tường
		k.rod(Vector3(sx * 1.12, 1.02, 0.37), Vector3(sx * 1.50, 1.02, 0.37), 0.018, 0.018, GOLD, 6)
		k.box(Vector3(sx * 1.31, 0.70, 0.355), Vector3(0.30, 0.60, 0.016), Color("#c23326"), 0.0)
		k.tri(Vector3(sx * 1.31 - 0.15, 0.40, 0.355), Vector3(sx * 1.31 + 0.15, 0.40, 0.355), Vector3(sx * 1.31, 0.27, 0.355), Color("#c23326"), Vector3(sx * 1.31, 0.4, -1))
		k.push(Vector3(sx * 1.31, 0.74, 0.368), Vector3(PI / 2.0, 0, 0))
		k.lathe(Vector3.ZERO, [[0.06, 0.0, GOLD], [0.10, 0.0, GOLD], [0.10, 0.008, GOLD], [0.06, 0.008, GOLD]], 14)
		k.pop()
		_lion(k, Vector3(sx * 0.92, 0.0, 0.66), sx)
	# lầu trên
	for x in [-0.66, -0.22, 0.22, 0.66]:
		for z in [-0.34, 0.34]:
			k.rod(Vector3(x, 1.55, z), Vector3(x, 2.05, z), 0.05, 0.05, Color("#9c3322"), 7)
	k.box(Vector3(0, 1.8, 0), Vector3(1.2, 0.48, 0.56), Color("#e2c182"), 0.01)
	for x in [-0.44, 0.0, 0.44]:
		k.box(Vector3(x, 1.82, 0.285), Vector3(0.26, 0.28, 0.01), Color(1.0, 0.74, 0.32, 0.45), 0.0)
		for q in [-0.065, 0.065]:
			k.box(Vector3(x + q, 1.82, 0.295), Vector3(0.018, 0.28, 0.012), Color("#6b2c1a"), 0.0)
	k.tile_roof(2.02, 2.42, Vector2(1.08, 0.72), Vector2(0.56, 0.26), Color("#a83c28"), 0.16)
	k.box(Vector3(0, 2.52, 0), Vector3(0.9, 0.24, 0.4), Color("#e2c182"), 0.01)
	k.tile_roof(2.6, 2.98, Vector2(0.74, 0.46), Vector2(0.38, 0.04), Color("#a83c28"), 0.14)
	k.rod(Vector3(-0.42, 3.0, 0), Vector3(0.42, 3.0, 0), 0.05, 0.05, GOLD, 7)
	k.ball(Vector3(0, 3.1, 0), Vector3.ONE * 0.085, GOLD, 9)
	for s in [-1.0, 1.0]:
		k.tube([Vector3(s * 0.42, 3.0, 0), Vector3(s * 0.52, 3.12, 0), Vector3(s * 0.44, 3.22, 0), Vector3(s * 0.54, 3.32, 0)], 0.045, 0.012, GOLD, 6)
		k.lantern(Vector3(s * 0.86, 1.78, 0.42), 0.1)


## Nghê đá ngồi trên bệ, canh hai bên cổng.
static func _lion(k: Kit, at: Vector3, s: float) -> void:
	var c := Color("#c9c0ac")
	k.push(at, Vector3(0, -s * 0.15, 0))
	k.box(Vector3(0, 0.08, 0), Vector3(0.30, 0.16, 0.34), c.darkened(0.18), 0.02)
	k.ball(Vector3(0, 0.27, -0.05), Vector3(0.105, 0.125, 0.12), c, 10)
	k.ball(Vector3(0, 0.35, 0.02), Vector3(0.09, 0.12, 0.08), c, 10)
	for x in [-0.055, 0.055]:
		k.rod(Vector3(x, 0.32, 0.07), Vector3(x, 0.17, 0.10), 0.034, 0.030, c, 7)
		k.ball(Vector3(x, 0.175, 0.125), Vector3(0.036, 0.022, 0.045), c, 7)
		k.ball(Vector3(x * 0.75, 0.515, 0.125), Vector3.ONE * 0.014, Color("#3a2c22"), 5)
	k.ball(Vector3(0, 0.49, 0.045), Vector3(0.088, 0.082, 0.085), c.lightened(0.05), 10)
	k.box(Vector3(0, 0.465, 0.125), Vector3(0.085, 0.055, 0.06), c.lightened(0.08), 0.015)
	for i in 9:
		var a := -0.5 + i * (PI + 1.0) / 8.0
		k.ball(Vector3(cos(a) * 0.092, 0.485 + sin(a) * 0.085, 0.01), Vector3.ONE * 0.032, c.darkened(0.10), 6)
	k.pop()


## Cầu gỗ cong bắc theo trục X.
static func bridge(k: Kit) -> void:
	var L := 2.7
	var arc := func(t: float) -> float: return 0.02 + sin(t * PI) * 0.16
	for i in 20:
		var t := (i + 0.5) / 20.0
		k.push(Vector3((t - 0.5) * L, arc.call(t), 0), Vector3(0, 0, cos(t * PI) * 0.18))
		k.box(Vector3.ZERO, Vector3(L / 20.0 * 0.93, 0.06, 1.28), k.jit(Color("#a8713e"), 0.13), 0.012)
		k.pop()
	for z in [-0.64, 0.64]:
		for i in 6:
			var t := i / 5.0
			var y: float = arc.call(t)
			k.rod(Vector3((t - 0.5) * L, y - 0.45, z), Vector3((t - 0.5) * L, y + 0.36, z), 0.042, 0.038, Color("#7c4c26"), 7)
			k.ball(Vector3((t - 0.5) * L, y + 0.38, z), Vector3.ONE * 0.05, Color("#c0392b"), 7)
		for i in 10:
			var t0 := i / 10.0
			var t1 := (i + 1) / 10.0
			k.rod(Vector3((t0 - 0.5) * L, arc.call(t0) + 0.28, z), Vector3((t1 - 0.5) * L, arc.call(t1) + 0.28, z), 0.026, 0.026, Color("#9c6433"), 6)


## Sen: lá tròn xẻ khía có gân, vành hơi cong; bông nở ba lớp cánh và nụ.
static func lotus(k: Kit, bloom: bool) -> void:
	for i in 5:
		var p := Vector3(k.rnd(-0.30, 0.30), 0.008 + i * 0.004, k.rnd(-0.25, 0.25))
		var r := k.rnd(0.10, 0.17)
		var c := k.jit(Color("#587d4c"), 0.12)
		var spin := k.rnd(0, TAU)
		var n := 15
		for s in n:
			if s == 0:
				continue
			var a0 := spin + TAU * s / n
			var a1 := spin + TAU * (s + 1) / n
			var d0 := Vector3(cos(a0), 0, sin(a0))
			var d1 := Vector3(cos(a1), 0, sin(a1))
			var lift := Vector3(0, 0.018, 0)
			var cc := c.lightened(0.10) if s % 2 else c
			k.tri(p, p + d0 * r * 0.84, p + d1 * r * 0.84, cc, Vector3(0, -9, 0))
			k.quad(p + d0 * r * 0.84, p + d1 * r * 0.84, p + d1 * r + lift, p + d0 * r + lift, cc.lightened(0.16), Vector3(0, -9, 0))
		k.ball(p + Vector3(0, 0.004, 0), Vector3(0.016, 0.006, 0.016), Color("#b0c088"), 6)
	var bud := Vector3(k.rnd(-0.16, 0.16), 0, k.rnd(-0.22, -0.12))
	k.rod(bud, bud + Vector3(0, 0.13, 0), 0.008, 0.007, Color("#5d8f3c"), 5)
	k.lathe(bud + Vector3(0, 0.12, 0), [[0.0, 0.0, Color("#ff9cc0")], [0.032, 0.03, Color("#ff8db5")], [0.024, 0.07, Color("#ff6fa0")], [0.0, 0.11, Color("#f0508a")]], 8)
	if bloom:
		var o0 := Vector3(0, 0.05, 0)
		k.rod(Vector3.ZERO, o0, 0.012, 0.012, Color("#5d8f3c"), 5)
		for ring in 3:
			var n := 9 - ring
			for i in n:
				var a := TAU * i / n + ring * 0.35
				var d := Vector3(cos(a), 0, sin(a))
				var o := d.cross(Vector3.UP) * (0.046 - ring * 0.006)
				var m := o0 + d * (0.095 - ring * 0.022) + Vector3(0, 0.035 + ring * 0.028, 0)
				var t := o0 + d * (0.175 - ring * 0.050) + Vector3(0, 0.075 + ring * 0.050, 0)
				var ins := o0 + Vector3(0, -1, 0)
				k.tri(o0 + d * 0.012, m + o, m - o, Color("#ffe4ee").lerp(Color("#ffc2d8"), ring * 0.3), ins)
				k.tri(m + o, t, m - o, Color("#ff86b2") if ring < 2 else Color("#ffa9c8"), ins)
		k.lathe(o0, [[0.0, 0.0, Color("#d9c24a")], [0.022, 0.02, Color("#d9c24a")], [0.034, 0.06, Color("#e8d45c")], [0.0, 0.064, Color("#9fbf4a")]], 9)
