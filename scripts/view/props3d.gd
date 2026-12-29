extends RefCounted
## Mô hình cảnh vật: đá, núi đá vôi, cây rơm, sen, cầu, ô tháp. Cây cỏ ở plants3d.gd, nhà cửa ở houses3d.gd.
## Đơn vị mét (1 m = 40 đơn vị logic). Gốc = điểm chạm đất.

const Kit = preload("res://scripts/view/mesh_kit.gd")
const Plants = preload("res://scripts/view/plants3d.gd")

const GOLD := Color("#f0c04a")
const WOOD := Color("#8c5a30")
const STONE := Color("#a8a091")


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
	var lo: Color = [Color("#7b7c72"), Color("#7b7c72"), Color("#68728a"), Color("#5f665c"), Color("#2b2628"), Color("#4b5854")][theme]
	var hi: Color = [Color("#c3c0ae"), Color("#c3c0ae"), Color("#eef4ff"), Color("#9aa08a"), Color("#6b5a55"), Color("#8b9c8c")][theme]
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
		if theme < 2 or theme == 3 or theme == 5:
			for z in 7:
				var a := k.rnd(0, TAU)
				var p := Vector3(q[0] + cos(a) * r * k.rnd(0.0, 0.62), h - k.rnd(0.32, 0.62), q[1] + sin(a) * r * k.rnd(0.0, 0.62))
				Plants._puff(k, p, k.rnd(0.18, 0.30) * r * 1.3, p - Vector3(0, 0.1, 0), k.jit(Color("#4f6a35"), 0.1), Plants.SMALL, 9, 0.42)


## Khúc cây mục mọc nấm tự sáng.
static func shrooms(k: Kit) -> void:
	var bark := Color("#54483a")
	k.push(Vector3(-0.02, 0.10, -0.08), Vector3(0, 0.35, 0.06))
	k.rod(Vector3(-0.36, 0, 0), Vector3(0.34, 0.02, 0), 0.115, 0.095, bark, 9)
	k.rod(Vector3(-0.365, 0, 0), Vector3(-0.37, 0, 0), 0.09, 0.02, Color("#a08a62"), 9)
	k.ball(Vector3(-0.06, 0.09, 0.0), Vector3(0.24, 0.045, 0.10), Color("#5f7d3e"), 9, 0.14, Color("#8aa552"), true)
	k.pop()
	for q in [[-0.24, 0.12, 0.30, 0.15], [-0.05, 0.20, 0.42, 0.20], [0.14, 0.10, 0.25, 0.125], [0.27, 0.03, 0.33, 0.14], [-0.36, -0.02, 0.19, 0.09], [0.06, 0.30, 0.14, 0.075]]:
		var top := Vector3(q[0] + k.rnd(-0.03, 0.03), q[2], q[1])
		var r: float = q[3]
		k.rod(Vector3(q[0], -0.03, q[1]), top, r * 0.24, r * 0.17, Color("#dcd6bd"), 6)
		k.lathe(top, [[r * 0.25, -0.012, Color(0.55, 1.0, 0.88, 0.30)], [r, 0.0, Color(0.34, 0.80, 0.74, 0.62)], [r * 0.82, r * 0.42, Color("#3b7f7c")], [r * 0.42, r * 0.66, Color("#5b9c90")], [0.0, r * 0.72, Color("#86b8a4")]], 11)
		for i in 3:
			var a := i * 2.1 + r * 20.0
			k.ball(top + Vector3(cos(a) * r * 0.58, r * 0.50, sin(a) * r * 0.58), Vector3(1, 0.6, 1) * r * 0.13, Color(0.80, 1.0, 0.94, 0.4), 5)
	k.shade_ground(0.12, 0.35)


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


## Cây rơm: rơm phơi khô đánh đống quanh cọc tre, từng lớp rủ xuống, chân đống xơ xác.
static func haystack(k: Kit) -> void:
	var straw := Color("#ad8f4a")
	k.lathe(Vector3.ZERO, [[0.27, 0.0, straw.darkened(0.45)], [0.30, 0.16, straw.darkened(0.35)], [0.24, 0.42, straw.darkened(0.3)], [0.03, 0.74, straw.darkened(0.2)]], 12)
	var prof := [[0.30, 0.16], [0.32, 0.30], [0.27, 0.46], [0.19, 0.62], [0.08, 0.77]]
	for l in prof.size():
		var r: float = prof[l][0]
		var n := 15 - l * 2
		for i in n:
			var a := TAU * (i + 0.5 * (l % 2)) / n + k.rnd(-0.08, 0.08)
			var d := Vector3(cos(a), 0, sin(a))
			var fall := (d * lerpf(0.10, 0.75, l / 4.0) + Vector3(0, -1, 0)).normalized()
			var c := k.jit(straw, 0.13)
			k.leaf(d * r * 0.86 + Vector3(0, float(prof[l][1]) + 0.05, 0), fall * k.rnd(0.24, 0.30), d.cross(Vector3.UP) * k.rnd(0.24, 0.30), Plants.GRASS, (d + Vector3(0, 0.6, 0)).normalized(), c.lightened(0.12), 0.0, 0.15, c.darkened(0.15))
	k.rod(Vector3(0, 0.6, 0), Vector3(0, 0.98, 0), 0.016, 0.011, Color("#a8955a"), 6)
	k.rod(Vector3(0, 0.76, 0), Vector3(0, 0.80, 0), 0.040, 0.034, Color("#8a6a38"), 8)
	for i in 6:
		var a := k.rnd(0, TAU)
		k.leaf(Vector3(cos(a) * 0.30, 0.025, sin(a) * 0.30), Vector3(cos(a), 0.02, sin(a)) * 0.20, Vector3(-sin(a), 0, cos(a)) * 0.2, Plants.GRASS, Vector3.UP, straw.lightened(0.1))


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


## Mồ hoang: nấm đất có cỏ dại, bia đá xiêu, bát hương còn đỏ. state: 0 còn nguyên, 1 đã nứt (khe xanh ma trơi), 2 vỡ tan.
static func grave(k: Kit, state: int) -> void:
	var soil := Color("#5b4a38")
	var stone := Color("#8d9189")
	var ghost := Color(0.35, 1.0, 0.55, 0.35)
	k.ball(Vector3(0, -0.03, 0.10), Vector3(0.36, 0.20 if state < 2 else 0.09, 0.46), soil, 12, 0.16, Color("#7b6a4c"), true)
	for i in 7:   # đá kè quanh nấm mồ
		var a := TAU * i / 7.0 + 0.3
		k.boulder(Vector3(cos(a) * 0.39, -0.03, 0.10 + sin(a) * 0.48), Vector3.ONE * k.rnd(0.06, 0.10), stone.darkened(0.22), Color("#8a9068"), 6)
	if state == 2:
		for q in [[-0.16, 0.05, -0.30, 0.3], [0.15, 0.06, -0.22, 1.1], [0.02, 0.14, -0.05, 2.0], [-0.22, 0.10, 0.12, 0.7], [0.24, 0.07, 0.20, 1.7]]:
			k.push(Vector3(q[0], q[1], q[2]), Vector3(q[3] * 0.5, q[3] * 2.0, q[3] * 0.4))
			k.box(Vector3.ZERO, Vector3(0.19, 0.08, 0.13), k.jit(stone, 0.12), 0.02)
			k.pop()
		k.ball(Vector3(0, 0.03, 0.10), Vector3(0.16, 0.05, 0.22), Color("#241c17"), 9, 0.2)
		k.shade_ground(0.12, 0.3)
		return
	k.push(Vector3(0, 0, -0.36), Vector3(-0.10, 0, 0.09 if state == 0 else 0.20))
	k.box(Vector3(0, 0.05, 0), Vector3(0.52, 0.12, 0.20), stone.darkened(0.15), 0.02)
	k.box(Vector3(0, 0.31, 0), Vector3(0.38, 0.46, 0.10), stone, 0.02)
	k.push(Vector3(0, 0.53, 0), Vector3(PI / 2.0, 0, 0))   # trán bia cong, giữa khắc mặt trời
	k.lathe(Vector3(0, -0.05, 0), [[0.0, 0.0, stone], [0.18, 0.0, stone], [0.19, 0.01, stone], [0.19, 0.09, stone], [0.18, 0.10, stone.lightened(0.06)], [0.0, 0.10, stone.lightened(0.04)]], 18)
	k.pop()
	var cut := stone.darkened(0.34)
	k.ball(Vector3(0, 0.55, 0.050), Vector3(0.035, 0.035, 0.008), cut, 9)
	for i in 10:
		var a := TAU * i / 10.0
		k.rod(Vector3(cos(a) * 0.045, 0.55 + sin(a) * 0.045, 0.052), Vector3(cos(a) * 0.10, 0.55 + sin(a) * 0.10, 0.052), 0.010, 0.002, cut, 4)
	k.box(Vector3(0, 0.40, 0.052), Vector3(0.28, 0.012, 0.008), cut, 0.0)
	for i in 5:   # bông sen dưới chân bia
		var a := (i - 2) * 0.52
		k.rod(Vector3(sin(a) * 0.02, 0.18, 0.052), Vector3(sin(a) * 0.13, 0.18 + cos(a) * 0.15, 0.054), 0.030, 0.004, cut.lightened(0.10 if i % 2 else 0.0), 5)
	if state == 1:
		k.rod(Vector3(-0.17, 0.60, 0.058), Vector3(-0.02, 0.38, 0.062), 0.011, 0.014, ghost, 4)
		k.rod(Vector3(-0.02, 0.38, 0.062), Vector3(0.10, 0.12, 0.058), 0.014, 0.008, ghost, 4)
		k.rod(Vector3(-0.02, 0.38, 0.062), Vector3(0.15, 0.46, 0.058), 0.010, 0.006, ghost, 4)
	k.pop()
	if state == 1:
		k.rod(Vector3(-0.20, 0.13, 0.02), Vector3(0.06, 0.18, 0.14), 0.016, 0.016, ghost, 4)
		k.rod(Vector3(0.06, 0.18, 0.14), Vector3(0.20, 0.10, 0.36), 0.016, 0.010, ghost, 4)
	k.lathe(Vector3(0, 0.12, -0.20), [[0.03, 0.0, Color("#6b4a34")], [0.06, 0.07, Color("#8a6040")], [0.05, 0.075, Color("#3b2c20")], [0.0, 0.06, Color("#3b2c20")]], 9)
	for q in [[-0.02, 0.02], [0.02, 0.0], [0.0, -0.02]]:
		k.rod(Vector3(q[0], 0.18, -0.20 + q[1]), Vector3(q[0] * 2.4, 0.31, -0.20 + q[1] * 1.5), 0.005, 0.005, Color("#a8402c"), 4)
		k.ball(Vector3(q[0] * 2.4, 0.315, -0.20 + q[1] * 1.5), Vector3.ONE * 0.011, Color(1.0, 0.35, 0.1, 0.1), 5)
	k.shade_ground(0.14, 0.3)


static func signpost(k: Kit) -> void:
	k.rod(Vector3.ZERO, Vector3(0, 0.75, 0), 0.04, 0.035, WOOD, 7)
	k.push(Vector3(0.05, 0.62, 0.03), Vector3(0, -0.15, 0.03))
	k.box(Vector3(0.1, 0, 0), Vector3(0.62, 0.2, 0.05), Color("#b98048"), 0.02)
	k.tri(Vector3(0.41, 0.1, 0.02), Vector3(0.41, -0.1, 0.02), Vector3(0.55, 0, 0.02), Color("#b98048"), Vector3(0.4, 0, -1))
	k.box(Vector3(0.08, 0, 0.03), Vector3(0.34, 0.035, 0.01), Color("#f7e7bd"), 0.0)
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
			k.ball(Vector3((t - 0.5) * L, y + 0.38, z), Vector3.ONE * 0.05, Color("#8a5a30"), 7)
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
