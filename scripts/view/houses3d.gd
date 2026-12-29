extends RefCounted
## Nhà cửa và công trình: nhà ba gian, nhà sàn, nhà trình tường, nhà lá, tháp Chăm, giếng, xuồng, cổng thành.
## Đơn vị mét, gốc = điểm chạm đất, mặt trước nhìn về +Z.

const Kit = preload("res://scripts/view/mesh_kit.gd")
const Plants = preload("res://scripts/view/plants3d.gd")

const TIMBER := Color("#6b4a30")
const TILE := Color("#84503d")
const LIME := Color("#d8cdb2")
const STRAW := Color("#a38e66")
const BRICK := Color("#a9674a")


## Mái lợp rơm rạ, lá cọ: lớp rạ dày của Kit.thatch cộng thêm diềm lá lởm chởm ở mỗi lớp.
static func _shaggy(k: Kit, y0: float, y1: float, half: Vector2, top: Vector2, col: Color, cell := Plants.GRASS, layers := 5) -> void:
	k.thatch(y0 - 0.02, y1 - 0.03, half - Vector2(0.03, 0.03), top, col.darkened(0.30), layers)
	for l in layers:
		var t := float(l + 1) / layers
		for side in 4:
			var turned := side % 2 == 1
			var hw := lerpf(top.y if turned else top.x, half.y if turned else half.x, t)
			var hd := lerpf(top.x if turned else top.y, half.x if turned else half.y, t)
			var fall := Vector3(0, y0 - y1, (half.x - top.x) if turned else (half.y - top.y)).normalized()
			k.push(Vector3.ZERO, Vector3(0, PI / 2.0 * side, 0))
			var n := maxi(2, int(hw * 2.0 / 0.11))
			for i in n:
				var x := lerpf(-hw, hw, (i + 0.5) / n) + k.rnd(-0.02, 0.02)
				var c := k.jit(col, 0.14)
				k.leaf(Vector3(x, lerpf(y1, y0, t) + 0.085, hd - 0.02) - fall * 0.10, (fall + Vector3(k.rnd(-0.15, 0.15), 0, 0.06)) * k.rnd(0.26, 0.33), Vector3(0.26, 0, 0), cell, Vector3(0, 0.8, 0.6), c.lightened(0.10), 0.0, 0.15, c.darkened(0.2))
			k.pop()


## Mái ngói hai dốc, đầu hồi xây bít, bờ nóc đắp vôi.
static func _gable(k: Kit, y0: float, y1: float, half: Vector2, tile: Color, wall: Color, ridge: Color) -> void:
	k.tile_roof(y0, y1, half, Vector2(half.x, 0.02), tile, 0.0, 0.062, tile.darkened(0.2), [0, 2])
	var out := half.x - 0.05
	for s in [-1.0, 1.0]:
		var x: float = s * (out - 0.06)
		k.tri(Vector3(x, y0 - 0.02, -half.y + 0.08), Vector3(x, y0 - 0.02, half.y - 0.08), Vector3(x, y1, 0), wall, Vector3.ZERO)
		for z in [-1.0, 1.0]:   # bờ chảy
			var a := Vector3(s * out, y0 + 0.05, z * half.y)
			var b := Vector3(s * out, y1 + 0.05, 0)
			var m := a.lerp(b, 0.5) - Vector3(0, 0.012, 0)
			k.rod(a, m, 0.030, 0.030, k.jit(ridge, 0.06), 6)
			k.rod(m, b, 0.030, 0.030, k.jit(ridge, 0.06), 6)
		k.box(Vector3(s * (out - 0.02), y1 + 0.075, 0), Vector3(0.12, 0.10, 0.09), ridge, 0.015)
	k.box(Vector3(0, y1 + 0.045, 0), Vector3(out * 2.0, 0.055, 0.07), ridge, 0.015)


## Chum sành đựng nước, miệng có gáo dừa.
static func _jar(k: Kit, at: Vector3, s := 1.0) -> void:
	var c := Color("#7a4a30")
	k.lathe(at, [[0.0, 0.0, c], [0.07 * s, 0.0, c], [0.115 * s, 0.09 * s, c.lightened(0.08)], [0.105 * s, 0.17 * s, c.lightened(0.12)], [0.075 * s, 0.215 * s, c], [0.085 * s, 0.23 * s, c.lightened(0.1)], [0.065 * s, 0.225 * s, Color("#33586a")], [0.0, 0.20 * s, Color("#33586a")]], 12)


## Nong phơi ngô, thóc trên sân.
static func _tray(k: Kit, at: Vector3, r: float, grain: Color) -> void:
	k.lathe(at, [[r * 0.9, 0.0, Color("#a98a52")], [r, 0.035, Color("#c4a768")], [r * 0.92, 0.035, Color("#a98a52")], [r * 0.88, 0.018, grain], [0.0, 0.028, grain.lightened(0.08)]], 16)


## Cửa bức bàn: bốn cánh gỗ, nửa trên có chấn song.
static func _doors(k: Kit, x: float, w: float, y: float, h: float, z: float, open := false) -> void:
	k.box(Vector3(x, y + h / 2.0, z - 0.03), Vector3(w, h, 0.02), Color("#2c1d13"), 0.0)
	var n := 4
	for i in n:
		if open and (i == 1 or i == 2):
			continue
		var px := x + (i - 1.5) * w / n
		k.box(Vector3(px, y + h * 0.27, z), Vector3(w / n * 0.92, h * 0.52, 0.022), k.jit(Color("#6d4527"), 0.1), 0.006)
		for j in 3:
			k.box(Vector3(px + (j - 1) * w / n * 0.26, y + h * 0.76, z), Vector3(0.010, h * 0.42, 0.014), Color("#7a5030"), 0.0)
	k.box(Vector3(x, y + h * 0.985, z + 0.004), Vector3(w, 0.03, 0.03), Color("#5b3a22"), 0.0)


## Nhà ba gian đồng bằng Bắc Bộ: hiên cột gỗ, sân gạch, chum nước. tiled: mái ngói ta, không thì mái rạ vách đất.
static func three_bay(k: Kit, tiled: bool) -> void:
	var floor_y := 0.11
	k.box(Vector3(0, 0.02, 0.05), Vector3(1.98, 0.18, 1.02), Color("#a39781"), 0.02)
	# sân gạch
	for i in 9:
		for j in 4:
			k.box(Vector3((i - 4) * 0.20 + (0.05 if j % 2 else -0.05), 0.0, 0.66 + j * 0.115), Vector3(0.19, 0.06, 0.105), k.jit(BRICK, 0.14), 0.0)
	var wall := LIME if tiled else Color("#b7925f")
	k.box(Vector3(0, 0.36, -0.10), Vector3(1.78, 0.52, 0.62), wall, 0.01)
	if tiled:   # chân tường ẩm rêu
		k.box(Vector3(0, 0.16, -0.10), Vector3(1.80, 0.12, 0.64), Color("#a19b80"), 0.0)
	else:       # vách đất trộn rơm, khung tre
		for x in [-0.6, 0.0, 0.6]:
			k.rod(Vector3(x, 0.12, -0.42), Vector3(x, 0.62, -0.42), 0.018, 0.018, Color("#8f7a45"), 5)
	for i in 3:
		_doors(k, (i - 1) * 0.58, 0.50, floor_y, 0.46, 0.225, i == 1)
	for x in [-0.88, -0.29, 0.29, 0.88]:
		k.rod(Vector3(x, 0.10, 0.44), Vector3(x, 0.15, 0.44), 0.055, 0.048, Color("#b5ab97"), 8)
		k.rod(Vector3(x, 0.15, 0.44), Vector3(x, 0.66, 0.44), 0.034, 0.030, TIMBER, 7)
		k.rod(Vector3(x, 0.61, 0.20), Vector3(x, 0.60, 0.50), 0.020, 0.020, TIMBER, 5)
	k.rod(Vector3(-0.92, 0.62, 0.45), Vector3(0.92, 0.62, 0.45), 0.022, 0.022, TIMBER, 5)
	if tiled:
		_gable(k, 0.65, 1.12, Vector2(1.06, 0.62), TILE, LIME, Color("#c5bba3"))
	else:
		_shaggy(k, 0.58, 1.12, Vector2(1.10, 0.74), Vector2(0.74, 0.03), STRAW)
		k.rod(Vector3(-0.76, 1.15, 0), Vector3(0.76, 1.15, 0), 0.050, 0.050, STRAW.darkened(0.18), 7)
		for i in 5:
			for z in [-1.0, 1.0]:
				k.rod(Vector3(-0.6 + i * 0.3, 1.19, 0), Vector3(-0.6 + i * 0.3, 1.06, z * 0.15), 0.010, 0.010, Color("#7f6b3c"), 4)
	k.box(Vector3(0, 0.03, 0.62), Vector3(0.44, 0.10, 0.12), Color("#b0a58f"), 0.01)
	_jar(k, Vector3(1.10, 0.0, 0.36))
	_jar(k, Vector3(1.13, 0.0, 0.10), 0.8)
	_tray(k, Vector3(-0.52, 0.035, 0.84), 0.17, Color("#e0a83a"))
	_tray(k, Vector3(-0.12, 0.035, 0.96), 0.13, Color("#c9682f") if tiled else Color("#d9c27a"))
	# dậu tre một bên sân
	for i in 9:
		var z := 0.30 + i * 0.095
		k.rod(Vector3(-1.14, -0.02, z), Vector3(-1.14 + k.rnd(-0.02, 0.02), k.rnd(0.22, 0.28), z), 0.011, 0.009, k.jit(Color("#b39c5b"), 0.12), 4)
	for y in [0.09, 0.18]:
		k.rod(Vector3(-1.13, y, 0.28), Vector3(-1.13, y, 1.08), 0.008, 0.008, Color("#8f7a45"), 4)


## Nhà sàn: cột gỗ kê đá, sàn cao, lan can, cầu thang, mái lá cọ dốc có đôi khau cút.
static func stilt(k: Kit) -> void:
	var fy := 0.50
	for x in [-0.78, -0.26, 0.26, 0.78]:
		for z in [-0.42, 0.0, 0.46]:
			k.boulder(Vector3(x, -0.03, z), Vector3(0.065, 0.07, 0.065), Color("#8d8678"), Color("#a9a292"), 6)
			k.rod(Vector3(x, 0.02, z), Vector3(x, fy + (0.42 if z > 0.3 else 0.0), z), 0.036, 0.031, k.jit(TIMBER, 0.08), 7)
	for i in 12:
		k.box(Vector3(-0.88 + i * 0.16, fy, 0.03), Vector3(0.152, 0.035, 1.14), k.jit(Color("#8a6540"), 0.12), 0.0)
	k.box(Vector3(0, fy + 0.23, -0.10), Vector3(1.60, 0.42, 0.72), Color("#8b6a44"), 0.0)
	for i in 20:   # vách ván đứng
		var x := -0.76 + i * 0.08
		k.box(Vector3(x, fy + 0.23, 0.265), Vector3(0.072, 0.42, 0.018), k.jit(Color("#9b7850"), 0.13), 0.0)
	for s in [-1.0, 1.0]:
		for i in 9:
			k.box(Vector3(s * 0.805, fy + 0.23, -0.42 + i * 0.08), Vector3(0.018, 0.42, 0.072), k.jit(Color("#93704a"), 0.13), 0.0)
	k.box(Vector3(0.36, fy + 0.20, 0.28), Vector3(0.24, 0.36, 0.02), Color("#2f1f14"), 0.0)
	for x in [-0.45, -0.05]:
		k.box(Vector3(x, fy + 0.25, 0.28), Vector3(0.20, 0.17, 0.02), Color(1.0, 0.72, 0.34, 0.6), 0.0)
		for q in [-0.05, 0.0, 0.05]:
			k.box(Vector3(x + q, fy + 0.25, 0.292), Vector3(0.012, 0.17, 0.012), Color("#5b3a22"), 0.0)
	# lan can
	for y in [0.10, 0.19]:
		k.rod(Vector3(-0.84, fy + y, 0.56), Vector3(0.16, fy + y, 0.56), 0.012, 0.012, Color("#a58a50"), 5)
	for i in 9:
		k.rod(Vector3(-0.84 + i * 0.125, fy, 0.56), Vector3(-0.84 + i * 0.125, fy + 0.20, 0.56), 0.010, 0.010, Color("#a58a50"), 4)
	# cầu thang
	for x in [0.28, 0.54]:
		k.rod(Vector3(x, 0.0, 0.98), Vector3(x, fy + 0.06, 0.56), 0.022, 0.022, TIMBER, 5)
	for i in 6:
		var t := (i + 0.6) / 6.5
		k.box(Vector3(0.41, fy * t, lerpf(0.98, 0.58, t)), Vector3(0.28, 0.022, 0.075), Color("#97704a"), 0.0)
	_shaggy(k, 0.90, 1.58, Vector2(1.06, 0.78), Vector2(0.60, 0.03), Color("#8f7d57"), Plants.FROND, 6)
	k.rod(Vector3(-0.64, 1.61, 0), Vector3(0.64, 1.61, 0), 0.045, 0.045, Color("#6f5f40"), 7)
	for s in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			k.tube([Vector3(s * 0.62, 1.50, -z * 0.08), Vector3(s * 0.65, 1.70, z * 0.05), Vector3(s * 0.67, 1.82, z * 0.13), Vector3(s * 0.67, 1.88, z * 0.09)], 0.020, 0.010, TIMBER, 5)
	# củi xếp dưới gầm, gùi tre
	for r in 3:
		for i in 7 - r:
			k.rod(Vector3(-0.72 + (i + r * 0.5) * 0.075, 0.035 + r * 0.062, -0.30), Vector3(-0.72 + (i + r * 0.5) * 0.075, 0.035 + r * 0.062, 0.18), 0.032, 0.032, k.jit(Color("#8a6a48"), 0.16), 6)
	k.lathe(Vector3(0.02, 0.0, 0.62), [[0.0, 0.0, STRAW], [0.05, 0.0, STRAW], [0.085, 0.17, STRAW.lightened(0.1)], [0.075, 0.17, STRAW.darkened(0.3)], [0.0, 0.08, STRAW.darkened(0.5)]], 10)


## Tuyết phủ mái: dày ở nóc, mép dưới lượn không đều.
static func _snow_roof(k: Kit, y0: float, y1: float, half: Vector2) -> void:
	var n := 64
	for s in [0, 1]:
		k.push(Vector3.ZERO, Vector3(0, PI * s, 0))
		var ph := k.rnd(0, 9)
		var at := func(i: int, t: float, up: float) -> Vector3:
			return Vector3(lerpf(-half.x, half.x, float(i) / n), lerpf(y1, y0, t) + up, half.y * t)
		var reach := func(i: int) -> float:
			return clampf(0.64 + 0.17 * sin(i * 0.21 + ph) + 0.08 * sin(i * 0.53 + ph * 2.0), 0.3, 0.97)
		for i in n:
			var a: float = reach.call(i)
			var b: float = reach.call(i + 1)
			var c := k.jit(Color("#eef4fd"), 0.02)
			k.quad(at.call(i, 0.0, 0.075), at.call(i + 1, 0.0, 0.075), at.call(i + 1, b, 0.075), at.call(i, a, 0.075), c, Vector3(0, y0 - 5.0, 0))
			k.quad(at.call(i, a, 0.075), at.call(i + 1, b, 0.075), at.call(i + 1, b + 0.03, 0.02), at.call(i, a + 0.03, 0.02), Color("#c3d3ea"), Vector3(0, y0, 0))
		k.pop()
	k.rod(Vector3(-half.x, y1 + 0.075, 0), Vector3(half.x, y1 + 0.075, 0), 0.05, 0.05, Color("#f4f8ff"), 7)


## Nhà trình tường vùng cao: tường đất nện, mái ngói âm dương xám, hàng rào đá.
static func earthen(k: Kit) -> void:
	k.box(Vector3(0, 0.06, 0), Vector3(1.66, 0.18, 0.98), Color("#837f7a"), 0.02)
	for r in 5:   # vết từng khuôn đất nện
		k.box(Vector3(0, 0.20 + r * 0.112, 0), Vector3(1.52 - r * 0.012, 0.106, 0.84 - r * 0.012), k.jit(Color("#c08f55"), 0.09), 0.012)
	k.box(Vector3(0, 0.36, 0.425), Vector3(0.30, 0.44, 0.03), Color("#4a3222"), 0.0)
	for x in [-0.075, 0.075]:
		k.box(Vector3(x, 0.35, 0.442), Vector3(0.13, 0.40, 0.015), k.jit(Color("#75502f"), 0.08), 0.004)
	k.box(Vector3(0, 0.60, 0.44), Vector3(0.40, 0.045, 0.05), Color("#5b3f29"), 0.0)
	for x in [-0.48, 0.48]:
		k.box(Vector3(x, 0.46, 0.425), Vector3(0.18, 0.16, 0.02), Color(1.0, 0.70, 0.32, 0.55), 0.0)
		for q in [-0.05, 0.0, 0.05]:
			k.box(Vector3(x + q, 0.46, 0.44), Vector3(0.012, 0.16, 0.014), Color("#5b3f29"), 0.0)
	# ngô treo dưới hiên
	for i in 9:
		var x := -0.68 + i * 0.05 + (0.92 if i > 4 else 0.0)
		for j in 3:
			k.rod(Vector3(x + k.rnd(-0.01, 0.01), 0.72 - j * 0.045, 0.47), Vector3(x, 0.66 - j * 0.045, 0.485), 0.014, 0.010, k.jit(Color("#e0a030"), 0.12), 5)
	_gable(k, 0.74, 1.22, Vector2(0.98, 0.70), Color("#5f6068"), Color("#b98a52"), Color("#8b8c92"))
	_snow_roof(k, 0.74, 1.22, Vector2(0.92, 0.68))
	# hàng rào đá quanh sân
	for i in 24:
		var t := i / 23.0 * 2.6
		var p := Vector3(-1.02, 0, 0.1 + t) if t < 0.9 else Vector3(-1.02 + (t - 0.9), 0, 1.0)
		if absf(p.x) < 0.22:
			continue
		k.boulder(p + Vector3(0, -0.03, 0), Vector3(0.075, k.rnd(0.13, 0.19), 0.075), Color("#6e7480"), Color("#eef4fd"), 6)
	for r in 3:
		for i in 6 - r:
			k.rod(Vector3(0.98, 0.04 + r * 0.06, -0.36 + (i + r * 0.5) * 0.072), Vector3(0.80, 0.04 + r * 0.06, -0.36 + (i + r * 0.5) * 0.072), 0.031, 0.031, k.jit(Color("#7a5c42"), 0.15), 6)


## Nhà lá miệt vườn: sàn thấp trên cọc tràm, vách và mái lá dừa nước.
static func leaf_house(k: Kit) -> void:
	var fy := 0.26
	for x in [-0.72, -0.24, 0.24, 0.72]:
		for z in [-0.42, 0.10, 0.56]:
			k.rod(Vector3(x, -0.12, z), Vector3(x, 0.78 if z > 0.5 else fy, z), 0.026, 0.023, k.jit(Color("#7a6248"), 0.1), 6)
	for i in 11:
		k.box(Vector3(-0.80 + i * 0.16, fy, 0.08), Vector3(0.150, 0.03, 1.14), k.jit(Color("#927552"), 0.13), 0.0)
	var wall := Color("#a08a58")
	k.box(Vector3(0, fy + 0.26, -0.12), Vector3(1.46, 0.50, 0.66), wall.darkened(0.3), 0.0)
	for l in 3:   # vách lá chằm từng lớp
		var y := fy + 0.50 - l * 0.15
		for i in 10:
			k.leaf(Vector3(-0.66 + i * 0.147, y, 0.225 + l * 0.004), Vector3(0, -0.24, 0.012), Vector3(0.24, 0, 0), Plants.FROND, Vector3(0, 0.35, 0.95), k.jit(wall, 0.14).lightened(0.12))
		for s in [-1.0, 1.0]:
			for i in 5:
				k.leaf(Vector3(s * (0.74 + l * 0.004), y, -0.38 + i * 0.14), Vector3(s * 0.012, -0.24, 0), Vector3(0, 0, 0.24), Plants.FROND, Vector3(s * 0.95, 0.35, 0), k.jit(wall, 0.14).lightened(0.06))
	k.box(Vector3(0.18, fy + 0.22, 0.24), Vector3(0.30, 0.42, 0.02), Color("#2f2417"), 0.0)
	k.box(Vector3(-0.36, fy + 0.28, 0.245), Vector3(0.24, 0.18, 0.02), Color(1.0, 0.72, 0.34, 0.6), 0.0)
	for q in [-0.06, 0.0, 0.06]:
		k.box(Vector3(-0.36 + q, fy + 0.28, 0.258), Vector3(0.012, 0.18, 0.012), Color("#5b4630"), 0.0)
	_shaggy(k, 0.72, 1.24, Vector2(0.98, 0.76), Vector2(0.58, 0.03), Color("#94845a"), Plants.FROND, 5)
	k.rod(Vector3(-0.60, 1.27, 0), Vector3(0.60, 1.27, 0), 0.045, 0.045, Color("#75683f"), 6)
	_jar(k, Vector3(0.62, fy + 0.015, 0.40), 0.8)
	_jar(k, Vector3(0.46, fy + 0.015, 0.46), 0.65)
	for i in 3:
		k.box(Vector3(-0.35, fy * (i + 0.5) / 3.0 - 0.02, 0.86 - i * 0.07), Vector3(0.30, 0.025, 0.07), Color("#927552"), 0.0)


## Xuồng ba lá, có mái chèo gác ngang.
static func boat(k: Kit) -> void:
	var wood := Color("#6f5138")
	var n := 10
	var rim := func(i: int, s: float) -> Vector3:
		var t := float(i) / n * 2.0 - 1.0
		return Vector3(t * 0.78, 0.13 + 0.10 * pow(absf(t), 3.0), s * 0.17 * sqrt(maxf(0.0, 1.0 - pow(absf(t), 2.6))))
	var keel := func(i: int, s: float) -> Vector3:
		var t := float(i) / n * 2.0 - 1.0
		return Vector3(t * 0.66, 0.0 + 0.09 * pow(absf(t), 3.0), s * 0.10 * sqrt(maxf(0.0, 1.0 - pow(absf(t), 2.6))))
	for i in n:
		for s in [-1.0, 1.0]:
			var c := k.jit(wood, 0.08)
			k.quad(rim.call(i, s), rim.call(i + 1, s), keel.call(i + 1, s), keel.call(i, s), c, Vector3(0, 0.1, 0))
			k.quad(rim.call(i, s) - Vector3(0, 0, s * 0.02), rim.call(i + 1, s) - Vector3(0, 0, s * 0.02), keel.call(i + 1, s) + Vector3(0, 0.015, 0), keel.call(i, s) + Vector3(0, 0.015, 0), c.darkened(0.3), Vector3(0, 0.1, s * 3.0))
			k.rod(rim.call(i, s), rim.call(i + 1, s), 0.014, 0.014, wood.lightened(0.18), 5)
		k.quad(keel.call(i, -1.0) + Vector3(0, 0.02, 0), keel.call(i + 1, -1.0) + Vector3(0, 0.02, 0), keel.call(i + 1, 1.0) + Vector3(0, 0.02, 0), keel.call(i, 1.0) + Vector3(0, 0.02, 0), wood.darkened(0.2), Vector3(0, -1, 0))
	for x in [-0.36, 0.0, 0.36]:
		k.box(Vector3(x, 0.115, 0), Vector3(0.09, 0.018, 0.30), wood.lightened(0.12), 0.0)
	k.rod(Vector3(-0.34, 0.15, -0.20), Vector3(0.40, 0.17, 0.16), 0.012, 0.012, Color("#a08050"), 5)
	k.box(Vector3(0.47, 0.17, 0.195), Vector3(0.20, 0.012, 0.075), Color("#a08050"), 0.0)


## Giếng làng xây gạch tròn, gàu mo cau.
static func well(k: Kit) -> void:
	k.lathe(Vector3.ZERO, [[0.0, 0.03, Color("#9c6a4e")], [0.46, 0.03, Color("#a8755a")], [0.48, -0.05, Color("#7d5a46")]], 18)
	k.stone_ring(Vector3.ZERO, 0.26, 0.24, Color("#a36a4c"), 3, 14, 1.0)
	k.lathe(Vector3.ZERO, [[0.28, 0.23, LIME.darkened(0.1)], [0.29, 0.26, LIME], [0.19, 0.26, LIME], [0.19, 0.12, Color("#4a4038")], [0.0, 0.12, Color("#2f5a63")]], 18)
	k.ball(Vector3(0.36, 0.09, 0.20), Vector3(0.055, 0.05, 0.055), Color("#b59662"), 8)
	k.tube([Vector3(0.36, 0.12, 0.20), Vector3(0.30, 0.26, 0.14), Vector3(0.24, 0.27, 0.10)], 0.006, 0.006, Color("#cbb98a"), 4)


## Tháp Chăm đổ nát: gạch nung, ba tầng thu nhỏ dần, cửa giả, cỏ mọc trên đỉnh.
static func cham(k: Kit) -> void:
	var c := Color("#8a5644")
	k.box(Vector3(0, 0.07, 0), Vector3(1.24, 0.20, 1.24), Color("#6f625a"), 0.03)
	var y := 0.16
	var tiers := [[0.96, 0.86], [0.72, 0.42], [0.52, 0.30]]
	for i in 3:
		var w: float = tiers[i][0]
		var h: float = tiers[i][1]
		var rows := int(h / 0.072)
		for r in rows:
			var ww := w * (1.0 - 0.05 * r / rows)
			k.box(Vector3(0, y + (r + 0.5) * h / rows, 0), Vector3(ww, h / rows * 0.94, ww), k.jit(c, 0.13), 0.008)
		for s in 4:
			k.push(Vector3(0, y, 0), Vector3(0, PI / 2.0 * s, 0))
			for x in [-0.42, -0.22, 0.22, 0.42]:   # trụ áp tường
				k.box(Vector3(x * w, h * 0.48, w * 0.5), Vector3(w * 0.10, h * 0.94, 0.05), k.jit(c.lightened(0.06), 0.1), 0.008)
			var dh := h * 0.62
			k.box(Vector3(0, dh * 0.5, w * 0.5 + 0.01), Vector3(w * 0.26, dh, 0.09), c.lightened(0.10), 0.01)
			k.box(Vector3(0, dh * 0.45, w * 0.5 + 0.055), Vector3(w * 0.15, dh * 0.88, 0.02), Color("#2a1815") if i == 0 else c.darkened(0.35), 0.0)
			k.tri(Vector3(-w * 0.19, dh, w * 0.5 + 0.055), Vector3(w * 0.19, dh, w * 0.5 + 0.055), Vector3(0, dh + w * 0.24, w * 0.5 + 0.03), c.lightened(0.14), Vector3(0, dh, 0))
			k.pop()
		y += h
		for q in [[1.10, 0.05], [1.18, 0.045], [1.06, 0.04]]:   # gờ mái
			k.box(Vector3(0, y + q[1] * 0.5, 0), Vector3(w * q[0], q[1], w * q[0]), k.jit(c.lightened(0.05), 0.08), 0.008)
			y += q[1]
		if i < 2:
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					if i == 0 and sx > 0.0 and sz > 0.0:
						continue   # góc đã sập
					k.box(Vector3(sx * w * 0.46, y + 0.07, sz * w * 0.46), Vector3(0.11, 0.16, 0.11), k.jit(c, 0.1), 0.02, 0.5)
	k.box(Vector3(-0.04, y + 0.08, 0), Vector3(0.30, 0.18, 0.30), c, 0.03, 0.6)
	for i in 14:
		var a := k.rnd(0, TAU)
		k.box(Vector3(cos(a) * k.rnd(0.66, 0.92), 0.02, sin(a) * k.rnd(0.66, 0.92)), Vector3(0.12, 0.07, 0.08) * k.rnd(0.7, 1.2), k.jit(c.darkened(0.12), 0.12), 0.012)
	for q in [[0.30, 1.20, 0.32], [-0.36, 1.18, 0.30], [0.12, 1.74, 0.20], [-0.02, y + 0.12, 0.05]]:
		for i in 2:
			k.leaf(Vector3(q[0], q[1], q[2]), Vector3(0, 0.20, 0), Vector3(cos(i * 1.6), 0, sin(i * 1.6)) * 0.24, Plants.GRASS, Vector3.UP, Color("#8c8a4e"))


## Cờ ngũ sắc: năm ô vuông lồng nhau, diềm răng cưa.
## Miếu nhỏ bỏ hoang giữa rừng: bệ đá sứt, mái ngói rêu lệch một góc, bát hương còn đỏ, rễ cây bò lên.
static func shrine(k: Kit) -> void:
	var stone := Color("#7c8378")
	var moss := Color("#5f7d3e")
	for q in [[1.10, 0.10, 0.05], [0.90, 0.10, 0.15]]:
		k.box(Vector3(0, q[2], 0), Vector3(q[0], q[1], q[0] * 0.82), k.jit(stone, 0.06), 0.02)
	k.box(Vector3(0, 0.46, -0.18), Vector3(0.66, 0.52, 0.10), k.jit(Color("#9a8f7c"), 0.06), 0.01)
	for s in [-1.0, 1.0]:
		k.box(Vector3(s * 0.31, 0.46, -0.02), Vector3(0.08, 0.52, 0.32), k.jit(Color("#8f8573"), 0.06), 0.01)
		k.rod(Vector3(s * 0.33, 0.20, 0.27), Vector3(s * 0.33, 0.72, 0.27), 0.045, 0.040, Color("#7d3b2b"), 8)
	k.box(Vector3(0, 0.30, 0.0), Vector3(0.46, 0.18, 0.26), Color("#6d4a30"), 0.01)
	k.lathe(Vector3(0, 0.39, 0.05), [[0.05, 0.0, CLAY_POT], [0.085, 0.05, CLAY_POT], [0.075, 0.09, CLAY_POT.lightened(0.1)]], 9)
	for i in 3:
		var p := Vector3((i - 1) * 0.03, 0.46, 0.05)
		k.rod(p, p + Vector3((i - 1) * 0.02, 0.13, 0), 0.006, 0.006, Color("#b0452e"), 4)
		k.ball(p + Vector3((i - 1) * 0.02, 0.135, 0), Vector3.ONE * 0.013, Color(1.0, 0.42, 0.12, 0.05), 5)
	k.push(Vector3(0.02, 0, 0), Vector3(0, 0, -0.07))
	_gable(k, 0.72, 1.12, Vector2(0.56, 0.48), Color("#7a4c3a"), Color("#8f8573"), Color("#5d5a50"))
	for i in 9:   # rêu phủ mái
		k.ball(Vector3(k.rnd(-0.48, 0.48), 0.80 + k.rnd(0.0, 0.20), k.rnd(0.12, 0.34)), Vector3(k.rnd(0.07, 0.15), 0.035, k.rnd(0.06, 0.12)), k.jit(moss, 0.12), 7, 0.16, moss.lightened(0.15), true)
	k.pop()
	for i in 5:   # rễ ôm lấy bệ
		var x := -0.52 + i * 0.26
		k.tube([Vector3(x * 0.8, 0.70 - 0.08 * (i % 2), -0.30), Vector3(x * 1.05, 0.34, -0.36 if i % 2 else 0.40), Vector3(x * 1.25, -0.03, -0.46 if i % 2 else 0.52)], 0.022, 0.042, k.jit(Color("#5d4e3c"), 0.1), 5)
	k.shade_ground(0.2, 0.3)


const CLAY_POT := Color("#8a5a3e")


static func _festival_flag(k: Kit, at: Vector3, s: float) -> void:
	k.rod(at, at + Vector3(0, s * 2.2, 0), 0.016, 0.012, Color("#8a6a40"), 6)
	k.ball(at + Vector3(0, s * 2.22, 0), Vector3.ONE * 0.026, Color("#e8dfc8"), 7)
	var from := k.v.size()
	k.push(at + Vector3(s * 0.52, s * 1.62, 0))
	var cols := [Color("#3f7f4a"), Color("#e9dfc4"), Color("#d8a62e"), Color("#3a64a0"), Color("#bf3a2b")]
	for i in 5:
		var h := s * 0.46 * (1.0 - i * 0.19)
		for z in [-1.0, 1.0]:
			k.box(Vector3(0, 0, z * i * 0.0025), Vector3(h * 2.0, h * 2.0, 0.003), cols[i], 0.0)
	for i in 7:
		var t := (i / 7.0 - 0.5) * 0.92 * s
		var w := 0.92 * s / 7.0
		for q in [[Vector3(t, 0.46 * s, 0), Vector3(t + w, 0.46 * s, 0), Vector3(t + w * 0.5, 0.56 * s, 0)], [Vector3(t, -0.46 * s, 0), Vector3(t + w, -0.46 * s, 0), Vector3(t + w * 0.5, -0.56 * s, 0)], [Vector3(0.46 * s, t, 0), Vector3(0.46 * s, t + w, 0), Vector3(0.56 * s, t + w * 0.5, 0)]]:
			k.tri(q[0], q[1], q[2], Color("#c9472f"), Vector3(0, 0, -1))
	k.pop()
	# vải lượn nhẹ theo chiều ngang
	for i in range(from, k.v.size()):
		var x := k.v[i].x
		k.v[i].z += sin((x - at.x) * 9.0) * 0.03


## Cổng thành: đế đá xanh, tường gạch bạc màu mọc rêu, vọng lâu hai tầng mái ngói. Đường đi vào từ phía -Z (sau) hoặc xoay.
static func gate(k: Kit) -> void:
	var stone := Color("#8f8d84")
	var cap := Color("#bdb29a")
	var roof := Color("#80483a")
	var lime := Color("#b9ae95")
	for sx in [-1.0, 1.0]:
		var x0: float = sx * 0.62
		for row in 8:
			var base := stone if row < 2 else BRICK
			var n := 5 if row < 2 else 7
			var w := 1.35 / n
			for i in n:
				var x: float = x0 + sx * (w * 0.5 + i * w + (w * 0.5 if row % 2 else 0.0))
				if absf(x) > 2.1:
					continue
				# chân tường ngả rêu, càng lên càng khô
				var c := k.jit(base, 0.12).lerp(Color("#6f7550"), clampf(0.34 - row * 0.05, 0.0, 1.0) * k.rnd(0.2, 1.0))
				k.box(Vector3(x, 0.069 + row * 0.137, 0), Vector3(w * 0.985, 0.132, 0.64), c, 0.010)
		k.box(Vector3(sx * 1.36, 1.13, 0), Vector3(1.6, 0.07, 0.72), cap, 0.015)
		for i in 5:
			for z in [-0.29, 0.29]:
				k.box(Vector3(sx * (0.72 + i * 0.3), 1.25, z), Vector3(0.19, 0.18, 0.11), k.jit(BRICK.lightened(0.05), 0.1), 0.015)
				k.box(Vector3(sx * (0.72 + i * 0.3), 1.355, z), Vector3(0.21, 0.03, 0.13), cap, 0.0)
		# chòi canh góc, mái ngói bốn dốc
		k.push(Vector3(sx * 2.05, 0, 0))
		k.stone_ring(Vector3.ZERO, 0.42, 0.34, stone, 2, 10, 0.98)
		k.stone_ring(Vector3(0, 0.34, 0), 0.41, 1.20, BRICK, 8, 12, 0.94)
		k.lathe(Vector3(0, 1.54, 0), [[0.36, 0.0, cap], [0.45, 0.04, cap], [0.45, 0.11, cap], [0.0, 0.11, cap]], 14)
		for i in 4:
			var a := TAU * (i + 0.5) / 4.0
			k.rod(Vector3(cos(a) * 0.32, 1.64, sin(a) * 0.32), Vector3(cos(a) * 0.32, 2.03, sin(a) * 0.32), 0.032, 0.030, TIMBER, 6)
		k.tile_roof(2.00, 2.36, Vector2(0.50, 0.50), Vector2(0.04, 0.04), roof, 0.035, 0.07, lime)
		k.lathe(Vector3(0, 2.36, 0), [[0.07, 0.0, lime], [0.04, 0.05, lime], [0.055, 0.09, lime], [0.0, 0.17, lime]], 9)
		k.pop()
	# vòm cổng
	var seg := 11
	for i in seg:
		var am := PI * (i + 0.5) / seg
		k.push(Vector3(cos(am) * 0.60, 0.72 + sin(am) * 0.60, 0), Vector3(0, 0, am))
		k.box(Vector3.ZERO, Vector3(0.2, 0.192, 0.88), k.jit(cap, 0.09), 0.012)
		k.pop()
	for sx in [-1.0, 1.0]:
		for row in 4:
			k.box(Vector3(sx * 0.62, 0.09 + row * 0.18, 0), Vector3(0.22, 0.172, 0.88), k.jit(stone.lightened(0.12), 0.09), 0.015)
		k.box(Vector3(sx * 0.62, 1.22, 0), Vector3(0.36, 0.38, 0.8), BRICK, 0.015)
		# cánh cổng gỗ lim mở vào trong
		k.push(Vector3(sx * 0.5, 0.55, 0.36), Vector3(0, sx * 0.5, 0))
		for i in 3:
			k.box(Vector3(sx * 0.02, 0, 0.03 + i * 0.152), Vector3(0.05, 1.1, 0.146), k.jit(Color("#5e3a25"), 0.09), 0.008)
		for y in [-0.38, 0.0, 0.38]:
			k.box(Vector3(-sx * 0.01, y, 0.18), Vector3(0.03, 0.05, 0.44), Color("#6a6f7a"), 0.0)
		k.pop()
	k.box(Vector3(0, 1.5, 0), Vector3(1.7, 0.10, 0.95), cap, 0.015)
	# biển đá trên vòm
	k.box(Vector3(0, 1.36, 0.45), Vector3(0.70, 0.19, 0.03), lime, 0.01)
	k.box(Vector3(0, 1.36, 0.465), Vector3(0.62, 0.13, 0.012), Color("#59615c"), 0.0)
	k.ball(Vector3(0, 1.36, 0.472), Vector3(0.026, 0.026, 0.008), Color("#d9c98f"), 9)   # ngôi sao, hai bên là chim
	for i in 10:
		var a := TAU * i / 10.0
		k.rod(Vector3(cos(a) * 0.026, 1.36 + sin(a) * 0.026, 0.474), Vector3(cos(a) * 0.058, 1.36 + sin(a) * 0.058, 0.474), 0.009, 0.001, Color("#d9c98f"), 4)
	for s in [-1.0, 1.0]:
		var o := Vector3(s * 0.18, 1.355, 0.474)
		k.rod(o + Vector3(s * 0.07, 0, 0), o - Vector3(s * 0.05, 0, 0), 0.004, 0.016, Color("#d9c98f"), 4)
		k.rod(o - Vector3(s * 0.05, 0, 0), o - Vector3(s * 0.11, -0.008, 0), 0.010, 0.001, Color("#d9c98f"), 4)
		k.rod(o, o + Vector3(s * 0.045, 0.050, 0), 0.016, 0.002, Color("#d9c98f"), 4)
	for sx in [-1.0, 1.0]:
		_nghe(k, Vector3(sx * 0.92, 0.0, 0.66), sx)
		# hoa thị gạch thông gió
		k.push(Vector3(sx * 1.32, 0.72, 0.325), Vector3(PI / 2.0, 0, 0))
		k.lathe(Vector3.ZERO, [[0.13, 0.0, lime], [0.17, 0.0, lime], [0.17, 0.02, lime], [0.13, 0.02, lime], [0.13, 0.0, Color("#4a3a30")], [0.0, 0.0, Color("#4a3a30")]], 16)
		k.pop()
		for a in 4:
			k.push(Vector3(sx * 1.32, 0.72, 0.335), Vector3(0, 0, a * PI / 4.0))
			k.box(Vector3.ZERO, Vector3(0.28, 0.022, 0.018), lime, 0.0)
			k.pop()
	# vọng lâu
	k.box(Vector3(0, 1.58, 0), Vector3(1.50, 0.06, 0.84), Color("#a9674a"), 0.0)
	for x in [-0.66, -0.22, 0.22, 0.66]:
		for z in [-0.34, 0.34]:
			k.rod(Vector3(x, 1.58, z), Vector3(x, 1.63, z), 0.062, 0.055, stone, 8)
			k.rod(Vector3(x, 1.63, z), Vector3(x, 2.05, z), 0.042, 0.040, TIMBER, 7)
	k.box(Vector3(0, 1.82, 0), Vector3(1.24, 0.44, 0.52), lime, 0.0)
	for x in [-0.44, 0.0, 0.44]:
		k.box(Vector3(x, 1.81, 0.265), Vector3(0.32, 0.36, 0.01), Color(1.0, 0.74, 0.36, 0.55), 0.0)
		for q in [-0.15, -0.09, -0.03, 0.03, 0.09, 0.15]:
			k.box(Vector3(x + q, 1.81, 0.275), Vector3(0.018, 0.36, 0.014), Color("#5b3a22"), 0.0)
		k.box(Vector3(x, 1.72, 0.277), Vector3(0.32, 0.16, 0.012), Color("#6d4527"), 0.0)
	k.tile_roof(2.00, 2.36, Vector2(1.04, 0.70), Vector2(0.56, 0.26), roof, 0.055, 0.07, lime)
	k.box(Vector3(0, 2.44, 0), Vector3(0.94, 0.20, 0.42), lime, 0.0)
	for i in 9:
		k.box(Vector3(-0.40 + i * 0.10, 2.44, 0.215), Vector3(0.016, 0.16, 0.012), Color("#5b3a22"), 0.0)
	k.tile_roof(2.52, 2.90, Vector2(0.74, 0.48), Vector2(0.46, 0.03), roof, 0.050, 0.07, lime)
	k.ridge(Vector3(0, 2.88, 0), 0.47, true, lime)
	for s in [-1.0, 1.0]:
		_festival_flag(k, Vector3(s * 1.52, 1.16, 0.0), 0.42)


## Nghê đá ngồi trên bệ, canh hai bên cổng.
static func _nghe(k: Kit, at: Vector3, s: float) -> void:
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
