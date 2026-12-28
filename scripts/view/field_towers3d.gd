extends RefCounted
## Mô hình Lò Chông Tre và Nhà Diều Sáo. Cách ghép bộ phận xem towers3d.gd.

const Kit = preload("res://scripts/view/mesh_kit.gd")
const Aid = preload("res://scripts/view/aid_towers3d.gd")

const WOOD := Color("#96622f")
const WOOD_D := Color("#6b4322")
const LAC := Color("#6a3d26")
const BAMBOO := Color("#c0ab5c")
const CUT := Color("#efe3ae")
const STONE := Color("#aaa294")
const STRAW := Color("#b79a5e")
const TILE := Color("#7f4632")
const LIME := Color("#d8cdb2")
const EARTH := Color("#8a6a45")
const IRON := Color("#6a6f7a")
const GOLD := Color("#f0c04a")
const RED := Color("#b8382a")

## Sàn đứng và chỗ của thợ, theo dáng.
const FLOOR := [0.26, 0.30, 0.38, 0.34, 0.38]
const MAN := [Vector3(0.0, 0.0, -0.06), Vector3(0.0, 0.0, -0.06), Vector3(0.0, 0.0, -0.04), Vector3(0.0, 0.46, -0.12), Vector3(0.0, 0.0, -0.04)]
## Sàn của Nhà Diều Sáo và chỗ đứng trên sàn.
const DECK := [0.62, 0.74, 0.90, 0.98, 0.98]
## Con diều: cao hơn sàn bấy nhiêu lúc đứng yên trong biểu tượng, và lúc bay ngoài trận; sải cánh.
const PERCH := 1.28
const SKY := 2.15
const SPAN := [0.44, 0.50, 0.56, 0.62, 0.66]


# ------------------------------------------------------------ Lò Chông

## Cọc tre vót nhọn, đầu vát sáng.
static func _stake(k: Kit, a: Vector3, b: Vector3, r: float, tip := CUT) -> void:
	var d := (b - a).normalized()
	var m := b - d * minf(r * 5.0, a.distance_to(b) * 0.4)
	k.rod(a, m, r, r * 0.94, k.jit(BAMBOO, 0.08), 6)
	k.rod(m, b, r * 0.94, 0.0, tip, 6)


## Bó chông dựng đứng, thắt lạt.
static func _bundle(k: Kit, at: Vector3, r: float, h: float, tip := CUT) -> void:
	for i in 9:
		var a := i * 2.4
		var q := r * sqrt(i / 9.0)
		_stake(k, at + Vector3(cos(a) * q, 0, sin(a) * q), at + Vector3(cos(a) * q * 1.35, h * k.rnd(0.90, 1.10), sin(a) * q * 1.35), 0.026, tip)
	k.lathe(at, [[r * 1.10, h * 0.40, STRAW], [r * 1.20, h * 0.46, STRAW], [r * 1.12, h * 0.52, STRAW]], 10)


## Ụ chông nằm trên đường (dùng chung cho đạn bay và ụ dưới đất).
static func caltrop(k: Kit, n: int, R: float, tip: Color, pit: bool) -> void:
	if pit:
		k.lathe(Vector3.ZERO, [[R, 0.0, EARTH], [R * 0.92, 0.07, EARTH.lightened(0.10)], [R * 0.80, 0.05, EARTH.darkened(0.15)], [R * 0.70, 0.015, Color("#3a2a1c")], [0.0, 0.012, Color("#2a1d13")]], 18)
	for i in n:
		var a := i * 2.4
		var q := R * (0.80 if not pit else 0.62) * sqrt((i + 0.4) / n)
		var o := Vector3(cos(a) * q, 0.0, sin(a) * q)
		_stake(k, o, o + Vector3(k.rnd(-0.07, 0.07), k.rnd(0.18, 0.27), k.rnd(-0.07, 0.07)), 0.022, tip)


static func spike_static(k: Kit, look: int) -> void:
	var y: float = FLOOR[look]
	var tip: Color = CUT if look != 4 else Color(0.52, 0.86, 0.22, 0.6)
	k.stone_ring(Vector3(0, 0.02, 0), 0.80, y - 0.05, STONE, 1 if look < 2 else 2, 15)
	k.lathe(Vector3.ZERO, [[0.76, y - 0.04, WOOD_D], [0.77, y, WOOD_D], [0.72, y + 0.012, EARTH], [0.0, y + 0.012, EARTH]], 20)
	# hàng chông vót nhọn tua ra quanh bệ
	var n: int = [9, 11, 13, 15, 13][look]
	for i in n:
		var a := PI * 0.16 + (PI * 1.68) * i / (n - 1) + PI / 2.0
		var d := Vector3(cos(a), 0, sin(a))
		_stake(k, d * 0.70 + Vector3(0, y - 0.10, 0), d * [1.0, 1.02, 1.04, 1.08, 1.04][look] + Vector3(0, y + [0.20, 0.24, 0.28, 0.34, 0.28][look], 0), 0.034, tip)
	if look == 3:   # Hố Chông: chòi đất đắp cao, rào chông hai tầng
		k.lathe(Vector3.ZERO, [[0.56, y, EARTH.darkened(0.1)], [0.46, y + 0.34, EARTH], [0.38, y + 0.46, EARTH.lightened(0.12)], [0.0, y + 0.47, EARTH.lightened(0.12)]], 14)
		for i in 9:
			var a := TAU * i / 9.0 + 0.2
			var d := Vector3(cos(a), 0, sin(a))
			_stake(k, d * 0.46 + Vector3(0, y + 0.20, 0), d * 0.70 + Vector3(0, y + 0.66, 0), 0.038)
		for s in [-1.0, 1.0]:
			_bundle(k, Vector3(s * 0.62, y, 0.34), 0.10, 0.62)
	else:
		# thớt gỗ và dao rựa để vót
		k.rod(Vector3(0.40, y, 0.30), Vector3(0.40, y + 0.20, 0.30), 0.13, 0.12, WOOD_D, 10, WOOD)
		k.box(Vector3(0.40, y + 0.25, 0.30), Vector3(0.04, 0.10, 0.26), IRON, 0.01)
		k.rod(Vector3(0.40, y + 0.26, 0.42), Vector3(0.40, y + 0.31, 0.56), 0.022, 0.022, WOOD, 6)
		_bundle(k, Vector3(-0.46, y, 0.26), 0.10 + 0.012 * mini(look, 2), 0.56, tip)
		if look >= 1:
			_bundle(k, Vector3(-0.60, y, -0.04), 0.08, 0.48, tip)
	match look:
		1, 2, 4:
			var h := 1.16 if look == 1 else 1.26
			for s in [-1.0, 1.0]:
				for z in [-0.60, -0.10]:
					Aid._bamboo(k, Vector3(s * 0.58, y, z), Vector3(s * 0.54, y + h, z), 0.036)
			k.push(Vector3(0, 0, -0.35))
			if look == 1:
				k.thatch(y + h - 0.04, y + h + 0.30, Vector2(0.78, 0.44), Vector2(0.52, 0.05), STRAW, 3)
				k.rod(Vector3(-0.54, y + h + 0.33, 0), Vector3(0.54, y + h + 0.33, 0), 0.036, 0.036, STRAW.darkened(0.25), 7)
			else:
				k.tile_roof(y + h - 0.04, y + h + 0.32, Vector2(0.80, 0.46), Vector2(0.50, 0.04), TILE if look == 2 else Color("#5c6a44"), 0.09)
				k.ridge(Vector3(0, y + h + 0.32, 0), 0.50)
			k.pop()
	if look == 4:   # chum thuốc ngâm chông
		k.lathe(Vector3(0.52, y, -0.02), [[0.0, 0.0, Color("#5a3a28")], [0.14, 0.0, Color("#5a3a28")], [0.20, 0.16, Color("#9a5636")], [0.17, 0.32, Color("#a8623e")], [0.18, 0.35, Color("#b87248")], [0.15, 0.33, Color("#5a3a28")], [0.0, 0.30, Aid.VENOM]], 14)
		for i in 5:
			var a := i * 1.3
			_stake(k, Vector3(0.52 + cos(a) * 0.08, y + 0.26, -0.02 + sin(a) * 0.08), Vector3(0.52 + cos(a) * 0.16, y + 0.62, -0.02 + sin(a) * 0.16), 0.022, tip)


# ------------------------------------------------------------ Nhà Diều Sáo

static func kite_static(k: Kit, look: int) -> void:
	var y: float = DECK[look]
	k.stone_ring(Vector3(0, 0.03, 0), 0.72, 0.18, STONE, 1, 14)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			if look < 2:
				Aid._bamboo(k, Vector3(sx * 0.48, 0.16, sz * 0.40), Vector3(sx * 0.44, y, sz * 0.36), 0.052)
			else:
				k.lathe(Vector3(sx * 0.48, 0.17, sz * 0.40), [[0.10, 0.0, STONE], [0.09, 0.07, STONE], [0.0, 0.08, STONE]], 9)
				k.rod(Vector3(sx * 0.48, 0.20, sz * 0.40), Vector3(sx * 0.46, y, sz * 0.38), 0.062, 0.054, LAC, 8)
	for s in [-1.0, 1.0]:
		k.rod(Vector3(s * 0.47, 0.28, -0.39), Vector3(s * 0.45, y - 0.10, 0.37), 0.026, 0.026, BAMBOO.darkened(0.1) if look < 2 else LAC.lightened(0.08), 6)
		k.rod(Vector3(-0.47, 0.28, s * 0.39), Vector3(0.45, y - 0.10, s * 0.37), 0.026, 0.026, BAMBOO.darkened(0.1) if look < 2 else LAC.lightened(0.08), 6)
	# sàn ván
	for i in 8:
		k.box(Vector3(-0.525 + i * 0.15, y, 0), Vector3(0.142, 0.05, 1.02), k.jit(WOOD, 0.12), 0.008)
	# lan can ba phía, phía trước để trống
	var rail := BAMBOO if look < 2 else LAC.lightened(0.10)
	for q in [[Vector3(-0.56, 0, 0.46), Vector3(-0.56, 0, -0.46)], [Vector3(-0.56, 0, -0.46), Vector3(0.56, 0, -0.46)], [Vector3(0.56, 0, -0.46), Vector3(0.56, 0, 0.46)]]:
		var a: Vector3 = q[0] + Vector3(0, y, 0)
		var b: Vector3 = q[1] + Vector3(0, y, 0)
		k.rod(a + Vector3(0, 0.26, 0), b + Vector3(0, 0.26, 0), 0.024, 0.024, rail, 6)
		for i in 5:
			var p := a.lerp(b, i / 4.0)
			k.rod(p, p + Vector3(0, 0.27, 0), 0.020, 0.020, rail, 6)
	# thang
	for s in [-1.0, 1.0]:
		k.rod(Vector3(0.30 + s * 0.09, 0.05, 0.86), Vector3(0.30 + s * 0.09, y + 0.02, 0.52), 0.020, 0.020, WOOD_D, 6)
	for i in 5:
		var t := (i + 0.6) / 5.0
		k.rod(Vector3(0.21, lerpf(0.05, y, t), lerpf(0.86, 0.52, t)), Vector3(0.39, lerpf(0.05, y, t), lerpf(0.86, 0.52, t)), 0.014, 0.014, WOOD, 5)
	# guồng dây
	k.rod(Vector3(-0.40, y + 0.20, 0.30), Vector3(-0.16, y + 0.20, 0.30), 0.09, 0.09, Color("#e8dcc0"), 11)
	for x in [-0.42, -0.14]:
		k.rod(Vector3(x - 0.012, y + 0.20, 0.30), Vector3(x + 0.012, y + 0.20, 0.30), 0.14, 0.14, WOOD_D, 11)
		k.rod(Vector3(x, y, 0.24), Vector3(x, y + 0.20, 0.30), 0.020, 0.020, WOOD_D, 5)
		k.rod(Vector3(x, y, 0.36), Vector3(x, y + 0.20, 0.30), 0.020, 0.020, WOOD_D, 5)
	if look >= 1:   # diều dự phòng treo sau lưng
		var cols := [Color("#d99a22"), Color("#2c6f91"), Color("#6f9a3e")]
		for i in mini(look, 3):
			k.push(Vector3((i - (mini(look, 3) - 1) * 0.5) * 0.36, y + 0.20, -0.53), Vector3(-0.12, 0, 0.2 * (i - 1)))
			_sail(k, 0.17, cols[i], LIME, false)
			k.pop()
	if look >= 2:   # cột treo dải cờ đuôi nheo
		for s in [-1.0, 1.0]:
			k.rod(Vector3(s * 0.56, y, -0.46), Vector3(s * 0.56, y + 0.92, -0.46), 0.032, 0.026, LAC, 7)
			k.ball(Vector3(s * 0.56, y + 0.95, -0.46), Vector3.ONE * 0.05, GOLD, 8)
			for i in 3:
				k.quad(Vector3(s * 0.56, y + 0.86 - i * 0.17, -0.46), Vector3(s * 0.56, y + 0.74 - i * 0.17, -0.46), Vector3(s * 0.88, y + 0.76 - i * 0.17, -0.40), Vector3(s * 0.88, y + 0.80 - i * 0.17, -0.40), [RED, GOLD, Color("#2c6f91")][i], Vector3(0, y, -4))
	if look == 4:   # giá sáo ba ống trước sàn
		for i in 3:
			k.rod(Vector3(-0.30, y - 0.08 - i * 0.11, 0.54), Vector3(0.16 - i * 0.08, y - 0.08 - i * 0.11, 0.54), 0.044, 0.044, Color("#c98a3a"), 9)
	elif look == 3:   # dao gió gài quanh sàn
		for i in 5:
			var x := -0.48 + i * 0.24
			k.rod(Vector3(x, y - 0.03, 0.51), Vector3(x, y - 0.30, 0.56), 0.05, 0.0, Color("#dfe5ec"), 4)


## Cánh diều: thân hình lá, đuôi hình trăng khuyết, sáo gắn trên lưng. Nằm trong mặt phẳng XY, đầu quay lên.
static func _sail(k: Kit, s: float, col: Color, trim: Color, flute := true, pipes := 1) -> void:
	var up := []
	for i in 11:
		var t := i / 10.0
		up.append(Vector3(lerpf(-1.0, 1.0, t), 0.10 + sin(t * PI) * 0.34, -0.10 * pow(absf(t * 2.0 - 1.0), 2.0)) * s)
	for i in 10:
		var a: Vector3 = up[i]
		var b: Vector3 = up[i + 1]
		var a1 := Vector3(a.x * 0.86, -0.16 * s - a.y * 0.35, a.z)
		var b1 := Vector3(b.x * 0.86, -0.16 * s - b.y * 0.35, b.z)
		var c := col if i % 5 != 0 and i % 5 != 4 else trim
		for z in [-1.0, 1.0]:
			k.quad(a, b, b1, a1, c if z > 0.0 else c.darkened(0.12), Vector3(0, 0, -z * 5.0))
	k.tube(up, 0.018 * s * 2.0, 0.018 * s * 2.0, BAMBOO, 5)
	k.rod(Vector3(0, 0.46, 0.02) * s, Vector3(0, -0.92, 0.02) * s, 0.034 * s, 0.024 * s, BAMBOO, 6)
	# đuôi
	for e in [-1.0, 1.0]:
		var tail := [Vector3(0, -0.66, 0) * s, Vector3(e * 0.36, -0.60, 0) * s, Vector3(e * 0.52, -0.94, -0.03) * s, Vector3(0, -0.88, 0) * s]
		for z in [-1.0, 1.0]:
			k.quad(tail[0], tail[1], tail[2], tail[3], trim if z > 0.0 else trim.darkened(0.12), Vector3(0, 0, -z * 5.0))
	k.push(Vector3(0, 0.12, 0.03) * s, Vector3(PI / 2.0, 0, 0))
	k.lathe(Vector3.ZERO, [[0.15 * s, 0.0, trim], [0.15 * s, 0.02 * s, trim], [0.0, 0.03 * s, trim]], 14)
	k.pop()
	if flute:
		for i in pipes:
			var q := Vector3(0, 0.40 + i * 0.13, 0.10) * s
			var w := (0.52 - i * 0.09) * s
			k.rod(q - Vector3(w, 0, 0), q + Vector3(w, 0, 0), 0.055 * s, 0.055 * s, Color("#c98a3a"), 8)
			for e in [-1.0, 1.0]:
				k.ball(q + Vector3(e * w, 0, 0), Vector3.ONE * 0.075 * s, Color("#7a4a22"), 8)


static func kite_body(k: Kit, look: int) -> void:
	_sail(k, SPAN[look], [RED, RED, Color("#c8582a"), Color("#3a4a5e"), Color("#7a3a8a")][look], [Color("#f0d79a"), Color("#f0d79a"), GOLD, Color("#dfe5ec"), GOLD][look], look != 3, 3 if look == 4 else 1)
	if look == 3:   # mép cánh gắn lưỡi thép
		for s in [-1.0, 1.0]:
			for i in 3:
				var x: float = s * (0.36 + i * 0.12)
				k.rod(Vector3(x, 0.20 - i * 0.03, 0), Vector3(x + s * 0.07, 0.33 - i * 0.03, 0), 0.035, 0.0, Color("#dfe5ec"), 4)


## Con diều nhỏ bổ xuống đánh, đầu quay về phía trước (+Z).
static func gust_shot(k: Kit) -> void:
	k.push(Vector3.ZERO, Vector3(-PI / 2.0, PI, 0))
	_sail(k, 0.26, RED, Color("#ffe9b0"), false)
	k.pop()
