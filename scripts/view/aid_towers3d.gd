extends RefCounted
## Mô hình hai loại trụ hỗ trợ: Trống Trận (drum) và Lò Thuốc Độc (poison). towers3d.gd gọi vào đây; look: 0–2 = cấp 1–3, 3 và 4 = hai nhánh.

const Kit = preload("res://scripts/view/mesh_kit.gd")

const GOLD := Color("#f0c04a")
const WOOD := Color("#96622f")
const WOOD_D := Color("#6b4322")
const BAMBOO := Color("#cdb75a")
const STONE := Color("#aaa294")
const RED := Color("#a83c28")
const LAC := Color("#93301f")
const IRON := Color("#6a6f7a")
const HIDE := Color("#efdfb6")
const BRONZE := Color("#b98a42")
const PATINA := Color("#4f8a76")
const CLAY := Color("#b5683f")
const BRICK := Color("#a4553c")
const JADE := Color("#3f7d56")
const PLUM := Color("#4c2c5e")
## Nước độc: alpha thấp là tự sáng.
const VENOM := Color(0.30, 0.66, 0.06, 0.55)
const VENOM_HOT := Color(0.56, 0.92, 0.20, 0.45)

## Sàn đứng, cỡ mặt trống, chiều cao thân trống, trống ngả về phía người xem.
const FLOOR := [0.28, 0.32, 0.42, 0.44, 0.42]
const SKIN := [0.29, 0.33, 0.37, 0.46, 0.47]
const BODY := [0.40, 0.44, 0.48, 0.54, 0.44]
const TILT := [0.42, 0.42, 0.42, 0.46, 0.0]
const DRUM_AT := Vector3(0, 0.13, 0.16)
## Chỗ đứng của người đánh trống: một người sau trống, riêng Trống Đồng có hai người hai bên.
const BEATER := [[Vector3(0, 0.32, -0.27)], [Vector3(0, 0.37, -0.29)], [Vector3(0, 0.40, -0.33)], [Vector3(0, 0.49, -0.37)], [Vector3(-0.60, 0.36, -0.10), Vector3(0.60, 0.36, -0.10)]]

## Lò độc: sàn, mặt nước thuốc cao hơn sàn bao nhiêu, rộng bao nhiêu, chỗ đứng của thầy thuốc.
const HEARTH := [0.24, 0.28, 0.38, 0.36, 0.38]
const SOUP_Y := [0.42, 0.52, 0.60, 0.72, 0.66]
const SOUP_R := [0.21, 0.25, 0.30, 0.42, 0.22]
const POT_AT := Vector3(0.04, 0, 0.16)
const BREWER := [Vector3(-0.10, 0.10, -0.40), Vector3(-0.10, 0.12, -0.42), Vector3(-0.08, 0.16, -0.46), Vector3(0, 0.24, -0.56), Vector3(-0.06, 0.18, -0.46)]


static func drum_static(k: Kit, look: int) -> void:
	var y: float = FLOOR[look]
	var P: Vector3 = BEATER[look][0]
	if look == 4:
		_bronze_dais(k, y)
		return
	k.stone_ring(Vector3(0, 0.02, 0), 0.80, y - 0.06, STONE, 1 if look < 2 else 2, 15)
	k.lathe(Vector3.ZERO, [[0.0, y - 0.02, WOOD], [0.70, y - 0.02, WOOD_D], [0.76, y, GOLD if look >= 2 else WOOD_D], [0.74, y + 0.015, WOOD], [0.0, y + 0.015, WOOD]], 20)
	for i in 9:
		k.box(Vector3(-0.56 + i * 0.14, y + 0.012, 0), Vector3(0.13, 0.03, sqrt(maxf(0.01, 0.50 - pow(-0.56 + i * 0.14, 2))) * 2.0), k.jit(WOOD, 0.1), 0.004)
	# bục cho người đánh đứng cao hơn mặt trống
	k.box(Vector3(P.x, y + P.y / 2.0, P.z), Vector3(0.44, P.y, 0.30), LAC if look >= 1 else WOOD_D, 0.015)
	_step(k, Vector3(P.x, y + P.y, P.z), look >= 2)
	_stand(k, look)
	match look:
		0:
			for s in [-1.0, 1.0]:
				_bamboo(k, Vector3(s * 0.56, y, -0.44), Vector3(s * 0.56, y + 0.66, -0.44), 0.036)
				k.rod(Vector3(s * 0.56, y + 0.60, -0.44), Vector3(s * 0.56, y + 0.72, -0.44), 0.05, 0.03, RED, 7)
			_bamboo(k, Vector3(-0.56, y + 0.46, -0.44), Vector3(-0.30, y + 0.46, -0.62), 0.024)
			_bamboo(k, Vector3(0.56, y + 0.46, -0.44), Vector3(0.30, y + 0.46, -0.62), 0.024)
			_bamboo(k, Vector3(-0.30, y + 0.46, -0.62), Vector3(0.30, y + 0.46, -0.62), 0.024)
			for s in [-1.0, 1.0]:
				_bamboo(k, Vector3(s * 0.30, y - 0.1, -0.62), Vector3(s * 0.30, y + 0.52, -0.62), 0.030)
		1:
			_gate(k, y, 1.06, LAC, 0.60)
			for s in [-1.0, 1.0]:
				k.lantern(Vector3(s * 0.40, y + 0.80, -0.60), 0.06)
		2:
			_gate(k, y, 1.34, LAC, 0.62)
			k.push(Vector3(0, 0, -0.68))
			k.tile_roof(y + 1.34, y + 1.54, Vector2(0.84, 0.23), Vector2(0.60, 0.03), RED, 0.13)
			k.rod(Vector3(-0.62, y + 1.57, 0), Vector3(0.62, y + 1.57, 0), 0.04, 0.04, GOLD, 7)
			k.pop()
			for s in [-1.0, 1.0]:
				k.lantern(Vector3(s * 0.74, y + 0.94, -0.50), 0.06)
				_side_drum(k, Vector3(s * 0.56, y, 0.28), 0.13, 0.20, LAC)
		3:
			# giá giáo hai bên, rào khiên quanh bệ; cờ do towers3d cắm
			for s in [-1.0, 1.0]:
				_side_drum(k, Vector3(s * 0.62, y, 0.22), 0.14, 0.24, Color("#6e1f18"))
				k.rod(Vector3(s * 0.50, y + 0.42, -0.36), Vector3(s * 0.72, y + 0.42, -0.10), 0.024, 0.024, WOOD_D, 6)
				k.rod(Vector3(s * 0.50, y, -0.36), Vector3(s * 0.50, y + 0.46, -0.36), 0.030, 0.026, WOOD_D, 6)
				k.rod(Vector3(s * 0.72, y, -0.10), Vector3(s * 0.72, y + 0.46, -0.10), 0.030, 0.026, WOOD_D, 6)
				for i in 3:
					var a := Vector3(s * (0.55 + i * 0.06), y, -0.31 + i * 0.08)
					var b := a + Vector3(s * 0.10, 0.86 + 0.05 * (i % 2), -0.10)
					k.rod(a, b, 0.016, 0.016, WOOD, 5)
					k.rod(b - Vector3(0, 0.02, 0), b + Vector3(s * 0.004, 0.05, -0.004), 0.034, 0.030, RED, 6)
					k.rod(b + Vector3(0, 0.05, 0), b + Vector3(s * 0.02, 0.21, -0.02), 0.034, 0.0, Color("#dfe5ec"), 5)
			for i in 7:
				var a := 0.42 + i * (PI - 0.84) / 6.0
				k.push(Vector3(cos(a) * 0.80, y - 0.10, sin(a) * 0.80), Vector3(PI / 2.0 - 0.15, PI / 2.0 - a, 0))
				k.lathe(Vector3.ZERO, [[0.13, -0.02, LAC], [0.135, 0.01, GOLD], [0.10, 0.03, RED], [0.04, 0.045, GOLD], [0.0, 0.06, GOLD]], 12)
				k.pop()


## Mặt bục: ba tấm ván, lên cấp thì nẹp vàng ở mép.
static func _step(k: Kit, at: Vector3, trim: bool) -> void:
	for i in 3:
		k.box(at + Vector3(0, 0, (i - 1) * 0.112), Vector3(0.48, 0.03, 0.105), k.jit(WOOD, 0.1), 0.006)
	if trim:
		k.box(at + Vector3(0, -0.012, 0.172), Vector3(0.50, 0.035, 0.016), GOLD, 0.0)


static func _bamboo(k: Kit, a: Vector3, b: Vector3, r: float) -> void:
	k.rod(a, b, r, r * 0.92, k.jit(BAMBOO, 0.06), 7)
	for i in range(1, int(a.distance_to(b) / 0.17)):
		var p := a.lerp(b, i * 0.17 / a.distance_to(b))
		var d := (b - a).normalized() * 0.01
		k.rod(p - d, p + d, r * 1.16, r * 1.16, Color("#8f7b33"), 7)


## Khung cổng sau lưng người đánh trống.
static func _gate(k: Kit, y: float, h: float, col: Color, x: float) -> void:
	for s in [-1.0, 1.0]:
		k.rod(Vector3(s * x, y - 0.1, -0.60), Vector3(s * x, y + h, -0.60), 0.048, 0.042, col, 8)
		k.lathe(Vector3(s * x, y, -0.60), [[0.075, 0.0, GOLD], [0.075, 0.05, GOLD], [0.05, 0.06, GOLD]], 9)
		k.ball(Vector3(s * x, y + h + 0.03, -0.60), Vector3.ONE * 0.055, GOLD, 8)
	k.tube([Vector3(-x - 0.16, y + h - 0.02, -0.60), Vector3(-x, y + h - 0.08, -0.60), Vector3(0, y + h - 0.10, -0.60), Vector3(x, y + h - 0.08, -0.60), Vector3(x + 0.16, y + h - 0.02, -0.60)], 0.045, 0.045, col.lightened(0.05), 7)
	k.rod(Vector3(-x, y + h - 0.24, -0.60), Vector3(x, y + h - 0.24, -0.60), 0.026, 0.026, col, 6)


## Giá đỡ: bốn chân chéo, vòng ôm thân trống.
static func _stand(k: Kit, look: int) -> void:
	var y: float = FLOOR[look]
	var r: float = SKIN[look]
	var col := LAC if look >= 1 else WOOD_D
	for i in 4:
		var a := PI / 4.0 + PI / 2.0 * i
		var d := Vector3(cos(a), 0, sin(a))
		var lift := DRUM_AT.y + (0.20 if d.z < 0.0 else 0.06)
		var foot := DRUM_AT * Vector3(1, 0, 1) + d * (r * 1.28) + Vector3(0, y, 0)
		var top := DRUM_AT * Vector3(1, 0, 1) + d * (r * 1.12) + Vector3(0, y + lift + 0.10, 0)
		k.rod(foot, top, 0.038, 0.034, col, 7)
		k.ball(top, Vector3.ONE * 0.045, GOLD if look >= 1 else col, 7)
		var e := Vector3(cos(a + PI / 2.0), 0, sin(a + PI / 2.0))
		k.rod(foot + Vector3(0, 0.08, 0), DRUM_AT * Vector3(1, 0, 1) + e * (r * 1.28) + Vector3(0, y + 0.08, 0), 0.026, 0.026, col, 6)


static func _side_drum(k: Kit, at: Vector3, r: float, h: float, col: Color) -> void:
	k.lathe(at, [[0.0, 0.0, col], [r * 0.9, 0.0, GOLD], [r * 1.12, h * 0.5, col], [r, h, col], [r * 1.02, h + 0.012, GOLD], [r * 0.92, h + 0.016, HIDE], [0.0, h + 0.018, HIDE]], 14)


## Thân trống, gốc ở đáy. Mặt da ngửa lên.
static func drum_body(k: Kit, look: int) -> void:
	var r: float = SKIN[look]
	var h: float = BODY[look]
	if look == 4:
		_bronze(k, r, h)
		return
	var col: Color = [Color("#a06a35"), Color("#a8321f"), Color("#b02c1c"), Color("#8c1d16")][look]
	var trim := GOLD if look >= 1 else WOOD_D
	k.lathe(Vector3.ZERO, [[0.0, 0.0, HIDE], [r * 0.95, 0.0, HIDE], [r * 1.0, 0.03, trim], [r * 1.02, 0.05, trim], [r * 1.13, h * 0.32, col], [r * 1.17, h * 0.5, col.lightened(0.05)], [r * 1.13, h * 0.68, col], [r * 1.03, h - 0.06, col],
		[r * 1.04, h - 0.035, trim], [r * 1.02, h, trim], [r * 0.96, h + 0.012, HIDE.darkened(0.08)], [0.0, h + 0.016, HIDE]], 24)
	for i in 20:
		var a := TAU * i / 20.0
		k.ball(Vector3(cos(a) * r * 1.05, h - 0.075, sin(a) * r * 1.05), Vector3.ONE * 0.017, GOLD if look >= 1 else IRON, 5)
	if look == 0:   # dây chão căng da
		for i in 12:
			var a := TAU * i / 12.0
			var b := TAU * (i + 0.5) / 12.0
			for q in [[a, b, 0.05, h * 0.5], [b, a + TAU / 12.0, h * 0.5, h - 0.05]]:
				k.rod(Vector3(cos(q[0]) * r * (1.05 if q[2] < 0.1 else 1.18), q[2], sin(q[0]) * r * (1.05 if q[2] < 0.1 else 1.18)),
					Vector3(cos(q[1]) * r * (1.18 if q[2] < 0.1 else 1.05), q[3], sin(q[1]) * r * (1.18 if q[2] < 0.1 else 1.05)), 0.011, 0.011, Color("#e5d2a0"), 4)
	else:
		k.lathe(Vector3.ZERO, [[r * 1.165, h * 0.45, GOLD], [r * 1.19, h * 0.5, GOLD], [r * 1.165, h * 0.55, GOLD]], 24)
	var top := h + 0.022
	var under := Vector3(0, -9, 0)
	var ink := RED if look < 3 else Color("#8c1d16")
	_band(k, top, r * 0.80, r * 0.72, ink)
	if look < 3:   # tam thái: ba giọt nước đuổi nhau
		for i in 3:
			var a0 := TAU * i / 3.0
			for j in 9:
				var u0 := j / 9.0
				var u1 := (j + 1) / 9.0
				var p := func(u: float, side: float) -> Vector3:
					var a := a0 + u * 2.3
					var m := r * lerpf(0.34, 0.60, u)
					var w := r * 0.19 * pow(1.0 - u, 0.7)
					return Vector3(cos(a) * (m + w * side), top, sin(a) * (m + w * side))
				k.quad(p.call(u0, -1), p.call(u0, 1), p.call(u1, 1), p.call(u1, -1), ink if i else Color("#2a1d18"), under)
			var c := Vector3(cos(a0), 0, sin(a0)) * r * 0.34 + Vector3(0, top, 0)
			for j in 8:
				var b0 := TAU * j / 8.0
				var b1 := TAU * (j + 1) / 8.0
				k.tri(c, c + Vector3(cos(b0), 0, sin(b0)) * r * 0.19, c + Vector3(cos(b1), 0, sin(b1)) * r * 0.19, ink if i else Color("#2a1d18"), under)
	else:   # mặt trời tám cánh vàng viền đỏ
		for q in [[0.68, 0.36, ink, 0.0], [0.56, 0.27, Color("#f2b61e"), 0.003]]:
			for i in 16:
				var a0 := i * PI / 8.0
				var a1 := a0 + PI / 8.0
				var r0: float = r * (q[0] if i % 2 == 0 else q[1])
				var r1: float = r * (q[1] if i % 2 == 0 else q[0])
				k.tri(Vector3(0, top + q[3], 0), Vector3(cos(a0) * r0, top + q[3], sin(a0) * r0), Vector3(cos(a1) * r1, top + q[3], sin(a1) * r1), q[2], under)
		k.ball(Vector3(0, top, 0), Vector3(r * 0.14, 0.02, r * 0.14), ink, 12)


## Vành tròn phẳng nằm ngửa.
static func _band(k: Kit, y: float, r0: float, r1: float, col: Color, seg := 26) -> void:
	for i in seg:
		var a := TAU * i / seg
		var b := TAU * (i + 1) / seg
		var u := Vector3(cos(a), 0, sin(a))
		var w := Vector3(cos(b), 0, sin(b))
		k.quad(u * r1 + Vector3(0, y, 0), u * r0 + Vector3(0, y, 0), w * r0 + Vector3(0, y, 0), w * r1 + Vector3(0, y, 0), col, Vector3(0, -9, 0))


## Trống đồng Đông Sơn: mặt có ngôi sao nhiều cánh và các vành hoa văn, tang phình, lưng thắt, chân choãi, bốn con cóc trên vành.
static func _bronze(k: Kit, r: float, h: float) -> void:
	var p := PATINA
	k.lathe(Vector3.ZERO, [[r * 0.98, 0.0, p.darkened(0.15)], [r * 0.95, 0.03, BRONZE], [r * 0.80, h * 0.26, p], [r * 0.76, h * 0.34, BRONZE], [r * 0.76, h * 0.40, p], [r * 0.77, h * 0.56, p], [r * 0.79, h * 0.60, BRONZE],
		[r * 1.05, h * 0.72, p], [r * 1.10, h * 0.84, p.lightened(0.08)], [r * 1.03, h * 0.96, BRONZE], [r * 1.05, h, GOLD], [r * 0.98, h + 0.012, GOLD], [0.0, h + 0.012, p.lightened(0.10)]], 28)
	for i in 12:   # nẹp dọc ở lưng trống
		var a := TAU * i / 12.0
		k.rod(Vector3(cos(a) * r * 0.79, h * 0.34, sin(a) * r * 0.79), Vector3(cos(a) * r * 0.79, h * 0.58, sin(a) * r * 0.79), 0.012, 0.012, BRONZE, 4)
	for i in 4:   # quai
		var a := TAU * i / 4.0 + 0.4
		var d := Vector3(cos(a), 0, sin(a))
		k.tube([d * r * 1.02 + Vector3(0, h * 0.72, 0), d * r * 1.22 + Vector3(0, h * 0.62, 0), d * r * 1.12 + Vector3(0, h * 0.44, 0), d * r * 0.78 + Vector3(0, h * 0.42, 0)], 0.022, 0.022, BRONZE, 6)
	var top := h + 0.018
	for q in [[0.90, 0.84], [0.70, 0.665], [0.44, 0.40]]:
		_band(k, top, r * q[0], r * q[1], GOLD)
	for i in 28:   # hoa văn răng lược
		var a := TAU * i / 28.0
		var d := Vector3(cos(a), 0, sin(a))
		var o := Vector3(-sin(a), 0, cos(a)) * r * 0.045
		k.tri(d * r * 0.72 + o + Vector3(0, top, 0), d * r * 0.72 - o + Vector3(0, top, 0), d * r * 0.81 + Vector3(0, top, 0), GOLD.darkened(0.12), Vector3(0, -9, 0))
	for i in 9:   # vành chim Lạc bay
		var a := TAU * i / 9.0
		var at := Vector3(cos(a), 0, sin(a)) * r * 0.55 + Vector3(0, top, 0)
		var f := Vector3(-sin(a), 0, cos(a)) * r * 0.10
		var s := Vector3(cos(a), 0, sin(a)) * r * 0.075
		k.tri(at + f * 1.3, at - f * 0.5 + s * 0.4, at - f * 0.5 - s * 0.4, GOLD, Vector3(0, -9, 0))
		k.tri(at + f * 0.3, at - f * 0.7 + s * 1.3, at - f * 0.2, GOLD, Vector3(0, -9, 0))
	for i in 12:   # ngôi sao mười hai cánh
		var a := TAU * i / 12.0
		var d := Vector3(cos(a), 0, sin(a))
		var o := Vector3(-sin(a), 0, cos(a)) * r * 0.10
		k.tri(d * r * 0.10 + o + Vector3(0, top + 0.004, 0), d * r * 0.10 - o + Vector3(0, top + 0.004, 0), d * r * 0.37 + Vector3(0, top + 0.002, 0), GOLD, Vector3(0, -9, 0))
	k.ball(Vector3(0, top, 0), Vector3(r * 0.15, 0.022, r * 0.15), Color(1.0, 0.86, 0.42, 0.6), 12)
	for i in 4:   # cóc
		var a := TAU * i / 4.0 + PI / 4.0
		k.push(Vector3(cos(a) * r * 0.93, top, sin(a) * r * 0.93), Vector3(0, -a, 0))
		k.ball(Vector3(0, 0.035, 0), Vector3(0.036, 0.034, 0.055), BRONZE, 8)
		k.ball(Vector3(0, 0.055, 0.045), Vector3(0.026, 0.024, 0.028), BRONZE.lightened(0.1), 7)
		k.pop()


## Đài đá tròn ba bậc, hai cột đồng có chim Lạc đậu.
static func _bronze_dais(k: Kit, y: float) -> void:
	var st := Color("#9a968c")
	k.stone_ring(Vector3(0, 0.02, 0), 0.94, 0.15, st.darkened(0.08), 1, 17)
	k.stone_ring(Vector3(0, 0.16, 0), 0.86, y - 0.16, st, 1, 17)
	k.lathe(Vector3.ZERO, [[0.80, y, GOLD], [0.83, y + 0.015, GOLD], [0.77, y + 0.02, st.lightened(0.12)], [0.0, y + 0.02, st.lightened(0.06)]], 26)
	_band(k, y + 0.026, 0.60, 0.565, PATINA)
	k.lathe(Vector3(DRUM_AT.x, y, 0.06), [[0.46, 0.0, st.darkened(0.1)], [0.46, 0.09, st.lightened(0.1)], [0.42, 0.11, GOLD], [0.0, 0.11, st]], 22)
	for q in BEATER[4]:
		k.lathe(Vector3(q.x, y, q.z), [[0.20, 0.0, st.darkened(0.12)], [0.18, q.y - 0.05, st.lightened(0.05)], [0.20, q.y - 0.04, GOLD], [0.20, q.y, st.lightened(0.14)], [0.0, q.y, st.lightened(0.14)]], 14)
	for s in [-1.0, 1.0]:
		var at := Vector3(s * 0.42, y, -0.66)
		k.lathe(at, [[0.085, 0.0, PATINA], [0.085, 0.05, BRONZE], [0.05, 0.08, PATINA], [0.042, 0.56, PATINA], [0.075, 0.62, BRONZE], [0.075, 0.66, GOLD], [0.0, 0.67, GOLD]], 12)
		_lac(k, at + Vector3(0, 0.76, 0), s)


## Chim Lạc: mỏ dài, mào vươn ra sau, cánh dang.
static func _lac(k: Kit, at: Vector3, s: float) -> void:
	k.push(at, Vector3(0, s * 0.9, 0), Vector3.ONE * 1.25)
	k.ball(Vector3.ZERO, Vector3(0.045, 0.042, 0.095), GOLD, 9)
	k.tube([Vector3(0, 0.02, 0.07), Vector3(0, 0.09, 0.13), Vector3(0, 0.13, 0.17)], 0.026, 0.020, GOLD, 6)
	k.rod(Vector3(0, 0.13, 0.17), Vector3(0, 0.10, 0.33), 0.022, 0.002, BRONZE, 6)
	k.tube([Vector3(0, 0.145, 0.16), Vector3(0, 0.19, 0.07), Vector3(0, 0.18, -0.04)], 0.018, 0.004, GOLD, 5)
	k.tube([Vector3(0, 0.0, -0.08), Vector3(0, 0.0, -0.18), Vector3(0, 0.03, -0.26)], 0.030, 0.010, GOLD, 5)
	for w in [-1.0, 1.0]:
		k.quad(Vector3(w * 0.03, 0.02, 0.05), Vector3(w * 0.03, 0.02, -0.06), Vector3(w * 0.24, 0.11, -0.13), Vector3(w * 0.20, 0.10, 0.0), BRONZE.lightened(0.12), Vector3(0, -9, 0))
		k.quad(Vector3(w * 0.03, 0.01, 0.05), Vector3(w * 0.03, 0.01, -0.06), Vector3(w * 0.24, 0.10, -0.13), Vector3(w * 0.20, 0.09, 0.0), BRONZE.darkened(0.2), Vector3(0, 9, 0))
	k.pop()


# ------------------------------------------------------------ Lò Thuốc Độc

static func poison_static(k: Kit, look: int) -> void:
	var y: float = HEARTH[look]
	var P: Vector3 = BREWER[look]
	var st: Color = [STONE, STONE, Color("#9aa394"), Color("#8f9a88"), Color("#7d748a")][look]
	k.stone_ring(Vector3(0, 0.02, 0), 0.80, y - 0.04, st, 1 if look < 2 else 2, 15)
	k.lathe(Vector3.ZERO, [[0.76, y - 0.03, st.darkened(0.15)], [0.76, y, GOLD if look >= 2 else st.lightened(0.05)], [0.70, y + 0.012, Color("#8f7a55")], [0.0, y + 0.012, Color("#8f7a55")]], 20)
	k.box(Vector3(P.x, y + P.y / 2.0, P.z), Vector3(0.46, P.y, 0.30), WOOD_D if look < 4 else PLUM, 0.015)
	_step(k, Vector3(P.x, y + P.y, P.z), look >= 2)
	_furnace(k, look)
	match look:
		0:
			_drying_rack(k, y, 0.92, 0.56)
			_jar(k, Vector3(0.52, y, 0.24), 0.10, CLAY, true)
			_jar(k, Vector3(0.60, y, 0.02), 0.075, Color("#8a5a3a"), false)
			_jar(k, Vector3(-0.54, y, 0.22), 0.085, Color("#8a5a3a"), false)
		1:
			_lean_to(k, y, false)
			_jar(k, Vector3(0.56, y, 0.24), 0.11, CLAY, true)
			_jar(k, Vector3(0.62, y, -0.02), 0.085, Color("#6f8f5a"), false)
			_basket(k, Vector3(-0.56, y, 0.20))
		2:
			_lean_to(k, y, true)
			_cabinet(k, Vector3(-0.58, y, -0.02), PI / 2.0 - 0.35)
			_jar(k, Vector3(0.58, y, 0.22), 0.12, Color("#3f7d56"), true)
			_jar(k, Vector3(0.64, y, -0.06), 0.09, CLAY, false)
		3:
			# bốn lư đồng nhả khói quanh vạc
			for i in 4:
				var a := PI / 4.0 + PI / 2.0 * i
				_censer(k, Vector3(cos(a) * 0.74, y, sin(a) * 0.74))
			k.lathe(Vector3.ZERO, [[0.80, y * 0.42, JADE], [0.83, y * 0.5, JADE.lightened(0.15)], [0.80, y * 0.58, JADE]], 20)
		4:
			# năm hũ ngũ độc xếp vòng cung
			for i in 5:
				var a := PI * 0.10 + i * PI * 0.20
				_jar(k, Vector3(cos(a) * 0.64, y, sin(a) * 0.60 + 0.02), 0.085, [Color("#7a2f6a"), Color("#3f7d56"), Color("#b5452f"), Color("#3d5f94"), Color("#b98a2f")][i], true)
			for s in [-1.0, 1.0]:
				k.rod(Vector3(s * 0.56, y, -0.46), Vector3(s * 0.56, y + 0.98, -0.52), 0.036, 0.028, Color("#2f2236"), 7)
				k.tube([Vector3(s * 0.56, y + 0.92, -0.52), Vector3(s * 0.70, y + 1.08, -0.50), Vector3(s * 0.66, y + 1.26, -0.44), Vector3(s * 0.52, y + 1.30, -0.40)], 0.034, 0.008, Color("#2f2236"), 6)
				k.lathe(Vector3(s * 0.56, y + 0.62, -0.36), [[0.0, -0.09, PLUM], [0.05, -0.08, GOLD], [0.07, 0.0, Color(0.74, 0.40, 1.0, 0.35)], [0.05, 0.07, GOLD], [0.0, 0.09, PLUM]], 9)
				k.rod(Vector3(s * 0.56, y + 0.72, -0.36), Vector3(s * 0.56, y + 0.80, -0.50), 0.01, 0.01, Color("#2f2236"), 4)


## Bếp và nồi. Mặt nước thuốc là bộ phận riêng để sủi lên xuống.
static func _furnace(k: Kit, look: int) -> void:
	var y: float = HEARTH[look]
	var top: float = y + SOUP_Y[look]
	var r: float = SOUP_R[look]
	k.push(POT_AT)
	match look:
		0:   # ba ông đầu rau
			for i in 3:
				var a := TAU * i / 3.0 + PI / 2.0
				k.ball(Vector3(cos(a) * 0.20, y + 0.09, sin(a) * 0.20), Vector3(0.085, 0.12, 0.085), Color("#8d8578"), 7, 0.08, Color("#b3ab9c"), true)
			_flames(k, Vector3(0, y + 0.02, 0), 0.13)
			k.lathe(Vector3(0, y + 0.14, 0), [[0.0, 0.0, CLAY.darkened(0.35)], [0.16, 0.01, CLAY.darkened(0.3)], [0.28, 0.13, CLAY], [0.25, 0.25, CLAY.lightened(0.08)], [0.25, 0.30, CLAY.lightened(0.14)], [0.21, 0.31, CLAY.lightened(0.14)], [0.21, 0.22, CLAY.darkened(0.4)]], 18)
		1, 2:   # bếp gạch, miệng lò đỏ lửa quay ra ngoài
			var R := r + 0.13
			var h: float = SOUP_Y[look] - 0.18
			k.lathe(Vector3(0, y, 0), [[R + 0.03, 0.0, BRICK.darkened(0.3)], [R, h, BRICK.darkened(0.2)], [r, h + 0.01, BRICK.darkened(0.3)]], 18)
			for row in int(h / 0.085):
				for i in 12:
					var a := TAU * (i + 0.5 * (row % 2)) / 12.0
					if row < 2 and absf(angle_difference(a, PI / 2.0)) < 0.42:
						continue
					k.push(Vector3(cos(a) * R, y + 0.045 + row * 0.085, sin(a) * R), Vector3(0, -a, 0))
					k.box(Vector3.ZERO, Vector3(0.05, 0.075, TAU * R / 12.0 * 0.93), k.jit(BRICK, 0.13), 0.012)
					k.pop()
			k.box(Vector3(0, y + 0.085, R + 0.01), Vector3(0.24, 0.17, 0.05), Color("#2a1712"), 0.0)
			_flames(k, Vector3(0, y + 0.02, R + 0.03), 0.085)
			var m := IRON.darkened(0.25) if look == 1 else BRONZE
			k.lathe(Vector3(0, y + h - 0.02, 0), [[r * 0.9, 0.0, m.darkened(0.25)], [r + 0.075, 0.08, m], [r + 0.055, 0.19, m], [r + 0.095, 0.215, m.lightened(0.12)], [r + 0.08, 0.245, m.lightened(0.12)], [r, 0.235, m], [r, 0.14, m.darkened(0.5)]], 22)
			for s in [-1.0, 1.0]:
				k.tube([Vector3(s * (r + 0.06), y + h + 0.13, 0), Vector3(s * (r + 0.17), y + h + 0.17, 0), Vector3(s * (r + 0.17), y + h + 0.08, 0), Vector3(s * (r + 0.07), y + h + 0.06, 0)], 0.018, 0.018, GOLD if look == 2 else IRON, 5)
		3:   # vạc đồng ba chân
			_flames(k, Vector3(0, y + 0.02, 0), 0.20)
			for i in 3:
				var a := TAU * i / 3.0 + PI / 2.0 + 0.5
				var d := Vector3(cos(a), 0, sin(a))
				k.tube([d * 0.30 + Vector3(0, y + 0.34, 0), d * 0.44 + Vector3(0, y + 0.22, 0), d * 0.42 + Vector3(0, y, 0)], 0.075, 0.045, BRONZE.darkened(0.1), 8)
				k.ball(d * 0.45 + Vector3(0, y + 0.30, 0), Vector3(0.07, 0.07, 0.07), GOLD, 8)
			k.lathe(Vector3(0, y + 0.22, 0), [[0.0, 0.0, BRONZE.darkened(0.35)], [0.26, 0.02, BRONZE.darkened(0.2)], [0.45, 0.16, BRONZE], [0.49, 0.28, PATINA], [0.49, 0.36, PATINA.lightened(0.08)], [0.46, 0.44, BRONZE], [0.54, 0.50, GOLD], [0.53, 0.55, GOLD], [0.42, 0.53, BRONZE], [0.42, 0.40, Color("#2a3a1c")]], 28)
			for i in 10:
				var a := TAU * i / 10.0
				k.ball(Vector3(cos(a) * 0.49, y + 0.54, sin(a) * 0.49), Vector3.ONE * 0.026, GOLD, 6)
			for s in [-1.0, 1.0]:   # hai quai đứng
				k.tube([Vector3(s * 0.46, y + 0.74, -0.10), Vector3(s * 0.56, y + 0.94, -0.08), Vector3(s * 0.56, y + 0.94, 0.08), Vector3(s * 0.46, y + 0.74, 0.10)], 0.030, 0.030, BRONZE, 6)
		4:   # chum sành tím, rắn quấn
			var c := Color("#5b3a72")
			k.lathe(Vector3(0, y, 0), [[0.0, 0.0, c.darkened(0.3)], [0.20, 0.0, c.darkened(0.3)], [0.34, 0.20, c], [0.36, 0.34, c.lightened(0.06)], [0.27, 0.52, c], [0.22, 0.58, GOLD], [0.28, 0.66, c.lightened(0.12)], [0.27, 0.69, GOLD], [0.22, 0.68, c], [0.22, 0.56, Color("#1a2010")]], 24)
			for i in 9:
				var a := TAU * i / 9.0
				k.push(Vector3(cos(a) * 0.352, y + 0.40, sin(a) * 0.352), Vector3(0, -a, 0.25))
				k.box(Vector3.ZERO, Vector3(0.018, 0.10, 0.05), Color(0.62, 0.95, 0.25, 0.4), 0.0)
				k.pop()
			_snake(k, y)
	k.pop()


static func _snake(k: Kit, y: float) -> void:
	var c := Color("#4f8f35")
	var pts := []
	for i in 30:
		var u := i / 29.0
		var a := 0.9 - u * TAU * 1.45
		var r := lerpf(0.40, 0.37, u)
		pts.append(Vector3(cos(a) * r, y + 0.05 + u * 0.48, sin(a) * r))
	for i in 29:
		k.rod(pts[i], pts[i + 1], lerpf(0.018, 0.058, minf(1.0, i / 8.0)), lerpf(0.018, 0.058, minf(1.0, (i + 1) / 8.0)), c if i % 3 else Color("#d9c23a"), 8)
	# cổ ngóc lên rồi chúi về phía trước
	var e: Vector3 = pts[29]
	var d := Vector3(e.x, 0, e.z).normalized()
	var n := [e, e + d * 0.08 + Vector3(0, 0.12, 0.02), e + d * 0.10 + Vector3(0, 0.25, 0.05), e + d * 0.16 + Vector3(0, 0.32, 0.12)]
	k.tube(n, 0.056, 0.048, c, 8)
	var h: Vector3 = n[3]
	k.push(h, Vector3(0.35, atan2(d.x * 0.5, 0.9), 0))
	k.ball(Vector3(0, 0.0, 0.06), Vector3(0.072, 0.048, 0.10), c.lightened(0.08), 10)
	for s in [-1.0, 1.0]:
		k.ball(Vector3(s * 0.045, 0.03, 0.10), Vector3.ONE * 0.017, Color(1.0, 0.25, 0.1, 0.1), 6)
		k.rod(Vector3(0, -0.02, 0.15), Vector3(s * 0.025, -0.05, 0.25), 0.007, 0.003, Color("#d8342a"), 4)
	k.pop()


static func _flames(k: Kit, at: Vector3, r: float) -> void:
	for i in 7:
		var a := TAU * i / 7.0
		var d := Vector3(cos(a), 0, sin(a)) * r * 0.75
		k.rod(at + d, at + d * 0.55 + Vector3(0, r * k.rnd(1.1, 1.6), 0), r * 0.36, 0.0, Color(1.0, 0.36, 0.06, 0.4), 5)
	k.rod(at, at + Vector3(0, r * 1.7, 0), r * 0.5, 0.0, Color(1.0, 0.74, 0.2, 0.3), 6)


## Hũ sành bịt miệng bằng vải đỏ, hoặc để hở thấy thuốc.
static func _jar(k: Kit, at: Vector3, r: float, col: Color, capped: bool) -> void:
	k.lathe(at, [[0.0, 0.0, col.darkened(0.3)], [r * 0.65, 0.0, col.darkened(0.3)], [r, r * 0.8, col], [r * 0.92, r * 1.35, col.lightened(0.06)], [r * 0.52, r * 1.85, col], [r * 0.62, r * 2.0, col.lightened(0.15)], [0.0, r * 1.95, VENOM if not capped else col]], 13)
	if capped:
		k.lathe(at + Vector3(0, r * 1.95, 0), [[r * 0.80, -r * 0.22, RED.darkened(0.15)], [r * 0.62, 0.02, RED], [r * 0.5, r * 0.22, RED.lightened(0.08)], [0.0, r * 0.28, RED.lightened(0.08)]], 11)
		k.lathe(at + Vector3(0, r * 1.92, 0), [[r * 0.66, -0.012, GOLD], [r * 0.70, 0.0, GOLD], [r * 0.66, 0.012, GOLD]], 11)


static func _basket(k: Kit, at: Vector3) -> void:
	var w := Color("#b98a45")
	k.lathe(at, [[0.0, 0.0, w.darkened(0.3)], [0.11, 0.0, w.darkened(0.2)], [0.155, 0.13, w], [0.165, 0.15, w.lightened(0.12)], [0.14, 0.14, w.darkened(0.3)], [0.0, 0.10, Color("#4c6b32")]], 13)
	for i in 8:
		var a := i * 2.4
		k.ball(at + Vector3(cos(a) * 0.075, 0.15 + 0.01 * (i % 3), sin(a) * 0.075), Vector3(0.05, 0.035, 0.05), k.jit(Color("#6f9a3e") if i % 3 else Color("#b8483a"), 0.12), 6)


## Sào tre phơi bó thuốc và quả bầu.
static func _drying_rack(k: Kit, y: float, h: float, x: float) -> void:
	for s in [-1.0, 1.0]:
		_bamboo(k, Vector3(s * x, y - 0.1, -0.52), Vector3(s * x, y + h, -0.52), 0.034)
	_bamboo(k, Vector3(-x - 0.12, y + h - 0.06, -0.52), Vector3(x + 0.12, y + h - 0.06, -0.52), 0.030)
	_herbs(k, y + h - 0.08, -0.50, x)


static func _herbs(k: Kit, y: float, z: float, x: float) -> void:
	for i in 6:
		var px := lerpf(-x + 0.08, x - 0.08, i / 5.0)
		if i == 2 or i == 3:
			continue   # chừa chỗ cho đầu thầy thuốc
		if i % 3 == 1:   # quả bầu
			k.rod(Vector3(px, y, z), Vector3(px, y - 0.08, z), 0.008, 0.008, WOOD_D, 4)
			k.ball(Vector3(px, y - 0.12, z), Vector3.ONE * 0.042, Color("#d8a93e"), 8)
			k.ball(Vector3(px, y - 0.20, z), Vector3.ONE * 0.065, Color("#d8a93e"), 9)
		else:
			var c := k.jit(Color("#6f9a3e") if i % 2 else Color("#a8783a"), 0.1)
			for j in 5:
				k.rod(Vector3(px, y - 0.02, z), Vector3(px + (j - 2) * 0.028, y - 0.24 - 0.02 * (j % 2), z + 0.02 * (j % 3 - 1)), 0.014, 0.030, c, 5)
			k.rod(Vector3(px, y - 0.04, z), Vector3(px, y - 0.08, z), 0.024, 0.026, RED, 6)


## Mái che sau lưng thầy thuốc: mái rạ, lên cấp thì lợp ngói xanh.
static func _lean_to(k: Kit, y: float, tiled: bool) -> void:
	var h := 1.14 if not tiled else 1.24
	var col := WOOD_D if not tiled else LAC
	for s in [-1.0, 1.0]:
		k.rod(Vector3(s * 0.60, y - 0.1, -0.60), Vector3(s * 0.60, y + h, -0.60), 0.042, 0.038, col, 7)
	k.rod(Vector3(-0.66, y + h - 0.06, -0.60), Vector3(0.66, y + h - 0.06, -0.60), 0.034, 0.034, col, 7)
	_herbs(k, y + h - 0.08, -0.54, 0.54)
	k.push(Vector3(0, 0, -0.68))
	if tiled:
		k.tile_roof(y + h - 0.02, y + h + 0.24, Vector2(0.82, 0.27), Vector2(0.54, 0.03), JADE, 0.13)
		k.rod(Vector3(-0.56, y + h + 0.27, 0), Vector3(0.56, y + h + 0.27, 0), 0.038, 0.038, GOLD, 7)
	else:
		k.thatch(y + h - 0.04, y + h + 0.24, Vector2(0.78, 0.34), Vector2(0.50, 0.04), Color("#c9b04a"), 3)
		k.rod(Vector3(-0.52, y + h + 0.27, 0), Vector3(0.52, y + h + 0.27, 0), 0.036, 0.036, Color("#8f7b33"), 7)
	k.pop()


## Tủ thuốc nhiều ngăn kéo.
static func _cabinet(k: Kit, at: Vector3, yaw: float) -> void:
	k.push(at, Vector3(0, yaw, 0))
	k.box(Vector3(0, 0.24, 0), Vector3(0.46, 0.48, 0.16), WOOD_D, 0.015)
	k.box(Vector3(0, 0.49, 0), Vector3(0.52, 0.035, 0.20), LAC, 0.01)
	for i in 4:
		for j in 4:
			var p := Vector3(-0.165 + i * 0.11, 0.075 + j * 0.108, 0.083)
			k.box(p, Vector3(0.095, 0.092, 0.02), k.jit(WOOD, 0.1), 0.008)
			k.ball(p + Vector3(0, 0, 0.018), Vector3.ONE * 0.012, GOLD, 5)
	_jar(k, Vector3(-0.12, 0.505, 0), 0.055, Color("#5f7fae"), true)
	_jar(k, Vector3(0.10, 0.505, 0), 0.048, CLAY, false)
	k.pop()


## Lư đồng nhỏ có lửa xanh.
static func _censer(k: Kit, at: Vector3) -> void:
	k.lathe(at, [[0.0, 0.0, BRONZE], [0.075, 0.0, BRONZE], [0.045, 0.05, BRONZE.darkened(0.15)], [0.04, 0.16, PATINA], [0.10, 0.23, BRONZE], [0.11, 0.30, GOLD], [0.08, 0.29, BRONZE], [0.0, 0.26, VENOM]], 12)
	for i in 5:
		var a := TAU * i / 5.0
		var d := Vector3(cos(a), 0, sin(a)) * 0.04
		k.rod(at + d + Vector3(0, 0.26, 0), at + d * 0.3 + Vector3(0, k.rnd(0.40, 0.48), 0), 0.036, 0.0, Color(0.45, 0.95, 0.15, 0.3), 5)


## Mặt nước thuốc: hơi gồ, vài bong bóng.
static func soup(k: Kit, look: int) -> void:
	var r: float = SOUP_R[look] * 1.02
	var c := VENOM if look < 4 else Color(0.46, 0.18, 0.72, 0.55)
	var hot := VENOM_HOT if look < 4 else Color(0.50, 0.90, 0.20, 0.45)
	k.lathe(Vector3.ZERO, [[r, -0.01, c.darkened(0.25)], [r * 0.7, 0.012, c], [r * 0.3, 0.02, c.lightened(0.2)], [0.0, 0.022, hot]], 20)
	for q in [[0.45, 0.2, 0.13], [-0.5, 0.3, 0.10], [0.05, -0.55, 0.14], [-0.15, 0.62, 0.09], [0.62, -0.35, 0.08]]:
		k.ball(Vector3(q[0] * r, 0.01, q[1] * r), Vector3(q[2], q[2] * 0.7, q[2]) * r, hot, 7)


## Bình ném: hũ nhỏ bịt vải, thuốc rỉ sáng.
static func jar_shot(k: Kit) -> void:
	k.ball(Vector3.ZERO, Vector3(0.085, 0.085, 0.10), CLAY.darkened(0.05), 9)
	k.lathe(Vector3(0, 0.02, 0), [[0.088, -0.02, VENOM], [0.094, 0.0, VENOM], [0.088, 0.02, VENOM]], 10)
	k.rod(Vector3(0, 0.07, 0), Vector3(0, 0.13, 0), 0.045, 0.055, VENOM_HOT, 7)


static func pot_shot(k: Kit) -> void:
	k.ball(Vector3.ZERO, Vector3.ONE * 0.13, BRONZE, 10)
	k.lathe(Vector3.ZERO, [[0.13, -0.03, VENOM], [0.142, 0.0, VENOM], [0.13, 0.03, VENOM]], 12)
	k.lathe(Vector3(0, 0.11, 0), [[0.06, 0.0, GOLD], [0.075, 0.04, GOLD], [0.0, 0.05, VENOM_HOT]], 9)
