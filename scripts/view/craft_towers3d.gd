extends RefCounted
## Mô hình Cọn Nước và Gương Đồng. Cách ghép bộ phận xem towers3d.gd; look: 0–2 = cấp 1–3, 3 và 4 = hai nhánh.

const Kit = preload("res://scripts/view/mesh_kit.gd")
const Aid = preload("res://scripts/view/aid_towers3d.gd")

const WOOD := Color("#96622f")
const WOOD_D := Color("#6b4322")
const LAC := Color("#6a3d26")
const BAMBOO := Color("#c0ab5c")
const CUT := Color("#efe3ae")
const STONE := Color("#aaa294")
const MOSS := Color("#7d8a62")
const STRAW := Color("#b79a5e")
const TILE := Color("#7f4632")
const GOLD := Color("#f0c04a")
const BRONZE := Color("#b98a42")
const PATINA := Color("#4f8a76")
const SILVER := Color("#c9d6e4")
## Nước: alpha thấp hơn 1 là hơi sáng lên.
const WATER := Color(0.24, 0.62, 0.78, 0.82)
const FOAM := Color(0.80, 0.95, 1.0, 0.70)

## Bánh xe nước: bán kính, độ cao trục, đứng lùi về phía sau.
const WHEEL_R := [0.50, 0.57, 0.64, 0.74, 0.66]
const AXLE := [0.80, 0.88, 0.98, 1.06, 1.00]
const WHEEL_Z := -0.16
## Vòi phun trên cọc trước bánh xe.
const SPOUT := [Vector3(0.0, 0.92, 0.42), Vector3(0.0, 1.02, 0.42), Vector3(0.0, 1.12, 0.44), Vector3(0.0, 0.72, 0.46), Vector3(0.0, 1.26, 0.42)]
const PUMPER := Vector3(-0.56, 0.0, 0.30)

## Gương: bán kính mặt chính, độ cao tâm.
const DISC_R := [0.34, 0.40, 0.46, 0.56, 0.48]
const DISC_Y := [1.12, 1.22, 1.34, 1.46, 1.42]
const FLOOR := [0.24, 0.28, 0.38, 0.40, 0.40]
const KEEPER := Vector3(-0.52, 0.0, 0.28)


# ------------------------------------------------------------ Cọn Nước

static func wheel_static(k: Kit, look: int) -> void:
	var cy: float = AXLE[look]
	var rock: Color = [STONE, STONE, STONE, Color("#9aa3a8"), Color("#93a596")][look]
	k.stone_ring(Vector3(0, 0.02, 0), 0.84, 0.24 if look < 2 else 0.30, rock, 1 if look < 2 else 2, 16)
	# bể nước quanh chân bánh xe
	var y := 0.20 if look < 2 else 0.26
	k.lathe(Vector3.ZERO, [[0.72, y, rock.darkened(0.25)], [0.68, y - 0.04, rock.darkened(0.35)], [0.66, y - 0.03, FOAM], [0.60, y - 0.02, WATER], [0.0, y - 0.015, WATER.lightened(0.08)]], 20)
	for q in [[0.30, 0.20, 0.10], [-0.34, -0.10, 0.08], [0.12, -0.36, 0.12]]:   # gợn sóng
		k.lathe(Vector3(q[0], y - 0.005, q[1]), [[q[2], 0.0, FOAM], [q[2] * 0.82, 0.004, FOAM]], 12)
	# hai giá đỡ trục hình chữ A, trước và sau bánh xe
	var post := BAMBOO if look < 2 else (LAC if look != 4 else Color("#5b6d4a"))
	for z in [WHEEL_Z - 0.24, WHEEL_Z + 0.24]:
		for s in [-1.0, 1.0]:
			if look < 2:
				Aid._bamboo(k, Vector3(s * 0.40, 0.10, z), Vector3(s * -0.03, cy + 0.10, z), 0.042)
			else:
				k.rod(Vector3(s * 0.44, 0.12, z), Vector3(s * -0.02, cy + 0.10, z), 0.056, 0.046, post, 8)
		k.rod(Vector3(-0.27, cy * 0.52, z), Vector3(0.27, cy * 0.52, z), 0.028, 0.028, post.darkened(0.12), 6)
	k.rod(Vector3(0, cy, WHEEL_Z - 0.34), Vector3(0, cy, WHEEL_Z + 0.34), 0.050, 0.050, WOOD_D, 9)
	for z in [WHEEL_Z - 0.35, WHEEL_Z + 0.35]:
		k.ball(Vector3(0, cy, z), Vector3.ONE * 0.070, GOLD if look >= 2 else WOOD, 9)
	# máng tre hứng nước đổ về vòi
	var sp: Vector3 = SPOUT[look]
	if look != 3:
		k.rod(Vector3(sp.x, y - 0.02, sp.z), Vector3(sp.x, sp.y - 0.05, sp.z), 0.050 if look < 2 else 0.062, 0.044, post, 8)
		var top := Vector3(0.10, cy + WHEEL_R[look] - 0.04, WHEEL_Z + 0.10)
		k.rod(top, sp + Vector3(0, 0.02, -0.05), 0.050, 0.040, BAMBOO if look != 4 else PATINA, 8)
		k.rod(top + Vector3(0, 0.032, 0.02), top.lerp(sp, 0.55) + Vector3(0, 0.034, 0), 0.034, 0.028, WATER, 7)
	match look:
		1:
			_lilies(k, y, 3)
		2:
			_lilies(k, y, 4)
			for s in [-1.0, 1.0]:   # chum sành chứa nước
				_jar(k, Vector3(s * 0.62, y, -0.40), 0.9)
		3:   # Cọn Lũ: cửa cống gỗ chắn cả dòng nước, hai cột đá
			for s in [-1.0, 1.0]:
				k.box(Vector3(s * 0.46, y + 0.26, 0.48), Vector3(0.17, 0.62, 0.20), rock, 0.025)
				k.box(Vector3(s * 0.46, y + 0.60, 0.48), Vector3(0.23, 0.07, 0.26), rock.lightened(0.08), 0.02)
				k.lathe(Vector3(s * 0.46, y + 0.63, 0.48), [[0.08, 0.0, GOLD], [0.10, 0.07, GOLD], [0.0, 0.17, GOLD]], 10)
			k.box(Vector3(0, y + 0.55, 0.48), Vector3(0.92, 0.09, 0.12), LAC, 0.02)
			for i in 5:
				k.box(Vector3(-0.29 + i * 0.145, y + 0.36, 0.50), Vector3(0.13, 0.30, 0.05), k.jit(WOOD, 0.12), 0.012)
			k.box(Vector3(0, y + 0.10, 0.60), Vector3(0.76, 0.20, 0.10), WATER, 0.03)
			for i in 7:
				k.ball(Vector3(-0.33 + i * 0.11, y + 0.04, 0.70 + 0.03 * (i % 2)), Vector3.ONE * k.rnd(0.05, 0.08), FOAM, 7)
			for s in [-1.0, 1.0]:
				k.tube([Vector3(s * 0.62, y, -0.30), Vector3(s * 0.66, y + 0.35, -0.34), Vector3(s * 0.56, y + 0.52, -0.32), Vector3(s * 0.50, y + 0.44, -0.28)], 0.06, 0.02, WATER, 7)
		4:   # Cọn Sương: giàn vòi đồng xoè như đài sen, lá sen quanh bể
			_lilies(k, y, 6)
			for i in 6:
				var a := TAU * i / 6.0 + 0.3
				var d := Vector3(cos(a), 0, sin(a))
				var base := d * 0.70 + Vector3(0, y - 0.06, 0)
				if d.z > 0.75:
					continue
				k.rod(base, base + Vector3(0, 0.62, 0) + d * 0.04, 0.030, 0.024, PATINA, 7)
				k.lathe(base + Vector3(0, 0.62, 0) + d * 0.04, [[0.024, 0.0, PATINA], [0.075, 0.06, PATINA.lightened(0.15)], [0.060, 0.07, FOAM], [0.0, 0.08, FOAM]], 10)


## Lá sen và nụ sen nổi trong bể.
static func _lilies(k: Kit, y: float, n: int) -> void:
	for i in n:
		var a := i * 2.4 + 0.9
		var p := Vector3(cos(a) * 0.50, y + 0.004, sin(a) * 0.50)
		if absf(p.x) < 0.2 and p.z < 0.1:
			p.x = 0.42 * signf(p.x + 0.01)
		var c := k.jit(Color("#5f8f4a"), 0.12)
		k.lathe(p, [[0.0, 0.006, c.lightened(0.12)], [0.10, 0.008, c], [0.115, 0.020, c.darkened(0.1)]], 11)
		if i % 2 == 0:
			k.lathe(p + Vector3(0.03, 0.01, 0.02), [[0.012, 0.0, c], [0.012, 0.08, c], [0.040, 0.11, Color("#e58aa8")], [0.028, 0.16, Color("#f4b6c8")], [0.0, 0.20, Color("#f8d8e0")]], 8)


static func _jar(k: Kit, at: Vector3, s: float) -> void:
	var c := Color("#9a5636")
	k.lathe(at, [[0.0, 0.0, c.darkened(0.3)], [0.09 * s, 0.0, c.darkened(0.3)], [0.15 * s, 0.13 * s, c], [0.12 * s, 0.26 * s, c.lightened(0.08)], [0.13 * s, 0.30 * s, c.lightened(0.16)], [0.10 * s, 0.28 * s, c.darkened(0.3)], [0.0, 0.26 * s, WATER]], 13)


## Bánh xe: hai vành, nan hoa, cánh quạt và ống múc nước. Tâm ở gốc toạ độ, trục dọc theo Z.
static func wheel_body(k: Kit, look: int) -> void:
	var R: float = WHEEL_R[look]
	var n: int = [10, 12, 14, 14, 12][look]
	var rim: Color = [BAMBOO, BAMBOO, WOOD, Color("#8f3a24"), Color("#6f8f5a")][look]
	var spoke: Color = [BAMBOO.darkened(0.1), BAMBOO.darkened(0.1), WOOD_D, WOOD_D, WOOD][look]
	k.rod(Vector3(0, 0, -0.17), Vector3(0, 0, 0.17), 0.085, 0.085, WOOD_D, 10)
	for z in [-0.13, 0.13]:
		for i in n:
			var a := TAU * i / n
			var b := TAU * (i + 1) / n
			var d := Vector3(cos(a), sin(a), 0)
			var e := Vector3(cos(b), sin(b), 0)
			k.rod(d * R + Vector3(0, 0, z), e * R + Vector3(0, 0, z), 0.028, 0.028, k.jit(rim, 0.07), 6)
			k.rod(d * 0.07 + Vector3(0, 0, z * 0.6), d * R + Vector3(0, 0, z), 0.018, 0.016, spoke, 5)
			if look >= 2:
				k.rod(d * R * 0.62 + Vector3(0, 0, z * 0.85), e * R * 0.62 + Vector3(0, 0, z * 0.85), 0.014, 0.014, spoke, 5)
	for i in n:
		var a := TAU * i / n
		var d := Vector3(cos(a), sin(a), 0)
		var t := Vector3(-sin(a), cos(a), 0)
		# cánh quạt đón nước
		k.push(d * (R + 0.02), Vector3(0, 0, a))
		k.box(Vector3(0.03, 0, 0), Vector3(0.14, 0.022, 0.25), k.jit(WOOD if look != 4 else Color("#8fa86a"), 0.12), 0.0)
		k.pop()
		# ống tre múc nước, miệng ống sáng nước
		var p := d * (R - 0.01) + Vector3(0, 0, 0.17)
		k.rod(p - t * 0.075, p + t * 0.075 + d * 0.02, 0.036, 0.036, BAMBOO if look != 3 else GOLD.darkened(0.15), 7)
		k.rod(p + t * 0.070 + d * 0.02, p + t * 0.090 + d * 0.024, 0.030, 0.030, WATER, 7)
	if look >= 2:
		k.push(Vector3(0, 0, 0.17), Vector3(PI / 2.0, 0, 0))
		k.lathe(Vector3.ZERO, [[0.13, 0.0, GOLD], [0.11, 0.03, GOLD], [0.0, 0.045, GOLD.lightened(0.15)]], 12)
		k.pop()


## Vòi phun, miệng quay về +Z.
static func spout(k: Kit, look: int) -> void:
	if look == 3:
		return
	var c: Color = [BAMBOO, BAMBOO, BRONZE, BRONZE, PATINA][look]
	k.ball(Vector3.ZERO, Vector3.ONE * (0.075 if look < 2 else 0.090), c.darkened(0.12), 9)
	if look == 4:   # đài sen nhiều lỗ
		k.rod(Vector3.ZERO, Vector3(0, 0.05, 0.16), 0.042, 0.050, c, 8)
		k.push(Vector3(0, 0.05, 0.16), Vector3(PI / 2.0 - 0.3, 0, 0))
		k.lathe(Vector3.ZERO, [[0.05, 0.0, c], [0.15, 0.09, c.lightened(0.15)], [0.13, 0.10, c.darkened(0.2)], [0.0, 0.11, FOAM]], 14)
		for i in 6:
			var a := TAU * i / 6.0
			k.ball(Vector3(cos(a) * 0.075, 0.11, sin(a) * 0.075), Vector3.ONE * 0.018, FOAM, 6)
		k.pop()
		return
	k.rod(Vector3(0, 0.0, -0.10), Vector3(0, 0.05, 0.30), 0.046, 0.040, c, 9)
	k.rod(Vector3(0, 0.044, 0.25), Vector3(0, 0.054, 0.32), 0.054, 0.054, c.lightened(0.14), 9)
	k.rod(Vector3(0, 0.054, 0.32), Vector3(0, 0.055, 0.335), 0.038, 0.038, FOAM, 8)


## Giọt nước to bay tới quái.
static func jet_shot(k: Kit) -> void:
	k.push(Vector3.ZERO, Vector3(PI / 2.0, 0, 0))
	k.lathe(Vector3.ZERO, [[0.0, -0.34, FOAM], [0.05, -0.16, WATER], [0.105, 0.04, WATER], [0.085, 0.13, FOAM], [0.0, 0.18, FOAM]], 10)
	k.pop()
	for i in 5:
		k.ball(Vector3(k.rnd(-0.09, 0.09), k.rnd(-0.09, 0.09), k.rnd(-0.34, -0.05)), Vector3.ONE * k.rnd(0.022, 0.040), FOAM, 6)


# ------------------------------------------------------------ Gương Đồng

static func mirror_static(k: Kit, look: int) -> void:
	var y: float = FLOOR[look]
	var top: float = DISC_Y[look]
	var stone: Color = [STONE, STONE, STONE, Color("#b3a184"), Color("#96a2b4")][look]
	k.stone_ring(Vector3(0, 0.02, 0), 0.80, y - 0.05, stone, 1 if look < 2 else 2, 15)
	var deck: Color = WOOD if look < 2 else stone.lightened(0.08)
	k.lathe(Vector3.ZERO, [[0.75, y - 0.04, deck.darkened(0.25)], [0.76, y, deck.darkened(0.15)], [0.70, y + 0.012, deck], [0.0, y + 0.012, deck]], 20)
	# vòng khắc trên sàn như mặt đồng hồ nắng
	var ink: Color = [WOOD_D, WOOD_D, BRONZE, GOLD, SILVER][look]
	for r in [0.64, 0.44]:
		k.lathe(Vector3(0, y + 0.013, 0), [[r, 0.0, ink], [r - 0.022, 0.006, ink]], 24)
	for i in 12:
		var a := TAU * i / 12.0
		var d := Vector3(cos(a), 0, sin(a))
		k.push(d * 0.54 + Vector3(0, y + 0.016, 0), Vector3(0, -a, 0))
		k.box(Vector3.ZERO, Vector3(0.13 if i % 3 == 0 else 0.07, 0.008, 0.022), ink, 0.0)
		k.pop()
	k.rod(Vector3(0, y, 0), Vector3(0, y + 0.10, 0), 0.19, 0.15, LAC if look < 3 else stone, 12)
	if look >= 1:   # lư hương, hộp đồ lau gương
		k.box(Vector3(0.50, y + 0.08, 0.34), Vector3(0.22, 0.14, 0.17), LAC, 0.015)
		k.box(Vector3(0.50, y + 0.16, 0.34), Vector3(0.24, 0.03, 0.19), WOOD, 0.01)
		k.ball(Vector3(0.50, y + 0.19, 0.34), Vector3(0.07, 0.03, 0.05), Color("#e8dcc0"), 8)
	match look:
		2:
			for s in [-1.0, 1.0]:
				k.torch(Vector3(s * 0.62, y, -0.42), 0.50, Vector3(s * 0.03, 0, -0.02))
		3:   # tám cọc vàng như tia nắng quanh bệ
			for i in 8:
				var a := TAU * (i + 0.5) / 8.0
				var d := Vector3(cos(a), 0, sin(a))
				if d.z > 0.85:
					continue
				k.rod(d * 0.72 + Vector3(0, y - 0.02, 0), d * 0.80 + Vector3(0, y + 0.40, 0), 0.050, 0.0, GOLD, 5)
				k.ball(d * 0.73 + Vector3(0, y + 0.02, 0), Vector3.ONE * 0.055, Color(1.0, 0.55, 0.12, 0.35), 8)
		4:   # hai gương nhỏ trên cọc hai bên
			for s in [-1.0, 1.0]:
				k.rod(Vector3(s * 0.62, y, -0.22), Vector3(s * 0.62, top - 0.42, -0.22), 0.045, 0.035, Color("#4c5a78"), 8)
				k.ball(Vector3(s * 0.62, top - 0.42, -0.22), Vector3.ONE * 0.055, SILVER, 8)


## Giá xoay đỡ gương: hai càng ôm lấy trục, quay theo hướng quái.
static func yoke(k: Kit, look: int) -> void:
	var R: float = DISC_R[look]
	var y: float = FLOOR[look] + 0.09
	var cy: float = DISC_Y[look]
	var c: Color = [BAMBOO, WOOD, LAC, Color("#8f5a24"), Color("#4c5a78")][look]
	k.box(Vector3(0, y + 0.05, -0.02), Vector3(R * 2.0 + 0.22, 0.09, 0.17), c.darkened(0.15), 0.02)
	for s in [-1.0, 1.0]:
		var x: float = s * (R + 0.075)
		if look == 0:
			Aid._bamboo(k, Vector3(x, y, -0.02), Vector3(x, cy + 0.10, -0.02), 0.042)
		else:
			k.rod(Vector3(x, y, -0.02), Vector3(x, cy + 0.10, -0.02), 0.052, 0.042, c, 8)
			k.ball(Vector3(x, cy + 0.13, -0.02), Vector3.ONE * 0.055, GOLD if look != 4 else SILVER, 8)
		k.rod(Vector3(x, cy, -0.02), Vector3(s * (R - 0.02), cy, -0.02), 0.026, 0.026, BRONZE, 7)
		k.rod(Vector3(x, y + 0.30, -0.02), Vector3(x * 0.72, y + 0.08, -0.02), 0.024, 0.024, c.darkened(0.12), 6)


## Mặt gương: đĩa đồng đánh bóng, vành chạm, hình mặt trời hoặc trăng khuyết. Tâm ở gốc, soi về +Z.
static func disc(k: Kit, look: int) -> void:
	var R: float = DISC_R[look]
	_plate(k, R, look)
	if look == 3:   # tia nắng tua quanh vành
		for i in 16:
			var a := TAU * i / 16.0
			var d := Vector3(cos(a), sin(a), 0)
			var l := 0.19 if i % 2 == 0 else 0.11
			k.rod(d * (R + 0.01), d * (R + l), 0.042, 0.0, GOLD if i % 2 == 0 else Color("#e8862a"), 5)
	elif look == 4:   # trăng khuyết ôm phía dưới
		var pts := []
		for i in 13:
			var a := lerpf(PI * 1.02, PI * 1.98, i / 12.0)
			pts.append(Vector3(cos(a), sin(a), 0) * (R + 0.085))
		for i in 12:
			var w: float = sin((i + 0.5) / 12.0 * PI)
			k.rod(pts[i], pts[i + 1], 0.022 + 0.040 * w, 0.022 + 0.040 * sin((i + 1.0) / 12.0 * PI), SILVER, 7)


static func _plate(k: Kit, R: float, look: int) -> void:
	var rim: Color = [BRONZE.darkened(0.1), BRONZE, GOLD.darkened(0.12), GOLD, Color("#8fa2bc")][look]
	var shine: Color = Color(1.0, 0.86, 0.46, 0.62) if look < 4 else Color(0.80, 0.90, 1.0, 0.58)
	var mid: Color = Color("#e6b45a") if look < 4 else Color("#b8cadf")
	k.push(Vector3.ZERO, Vector3(PI / 2.0, 0, 0))
	# lathe quay quanh Y; đã xoay để +Y thành +Z
	k.lathe(Vector3.ZERO, [[0.0, -0.055, rim.darkened(0.4)], [R * 0.80, -0.05, rim.darkened(0.35)], [R + 0.015, -0.012, rim.darkened(0.15)], [R + 0.015, 0.030, rim], [R * 0.90, 0.045, rim.lightened(0.15)], [R * 0.86, 0.022, rim.darkened(0.25)],
		[R * 0.66, 0.020, mid], [R * 0.62, 0.030, rim], [R * 0.58, 0.020, mid.darkened(0.08)], [R * 0.30, 0.026, shine], [0.0, 0.034, shine.lightened(0.2)]], 30)
	for i in 24:   # hoa văn răng cưa trên vành
		var a := TAU * i / 24.0
		var d := Vector3(cos(a), 0, sin(a))
		k.push(d * R * 0.76 + Vector3(0, 0.025, 0), Vector3(0, -a, 0))
		k.box(Vector3.ZERO, Vector3(R * 0.13, 0.010, R * 0.055), rim.lightened(0.2), 0.0)
		k.pop()
	k.pop()
	for i in 8:   # ngôi sao giữa mặt gương
		var a := TAU * (i + 0.5) / 8.0
		var d := Vector3(cos(a), sin(a), 0)
		k.rod(d * R * 0.10 + Vector3(0, 0, 0.034), d * R * 0.44 + Vector3(0, 0, 0.026), R * 0.055, 0.0, shine.lightened(0.25), 4)


## Gương con của nhánh Mặt Trăng.
static func small_disc(k: Kit) -> void:
	_plate(k, 0.22, 4)
