extends RefCounted
## Mô hình 3D của tháp. look: 0–2 = cấp 1–3, 3 = nhánh A, 4 = nhánh B.
## build() trả về Node3D, các bộ phận chuyển động nằm trong meta "parts".

const Kit = preload("res://scripts/view/mesh_kit.gd")
const V = preload("res://scripts/view/view3d.gd")

const GOLD := Color("#f0c04a")
const WOOD := Color("#96622f")
const WOOD_D := Color("#6b4322")
const BAMBOO := Color("#cdb75a")
const STONE := Color("#aaa294")
const RED := Color("#a83c28")
const BLUE := Color("#2c6f91")
const LAC := Color("#93301f")
const IRON := Color("#6a6f7a")

## Độ cao sàn đứng của lính nỏ và độ cao pha lê (mét).
const DECK := [1.12, 1.26, 1.42, 1.56, 1.62]
const CRYSTAL := [1.72, 1.86, 2.02, 2.1, 2.1]


static func build(kind: String, look: int) -> Node3D:
	var root := Node3D.new()
	var parts := {}
	var key := "%s_%d" % [kind, look]
	_mesh(root, "tw_" + key, func(k): _static(k, kind, look))
	match kind:
		"archer":
			parts["deck"] = DECK[look]
			if look >= 2:
				parts["flag"] = _flag(root, Vector3(-0.42, DECK[look], -0.42), 0.95, [Color("#c5362a"), Color("#d99a22"), Color("#2c6f91")][look - 2])
		"barracks":
			var y: float = [1.5, 1.6, 2.12, 2.2, 2.2][look]
			parts["flag"] = _flag(root, Vector3(0, y, 0), 0.62, [Color("#d99a22"), Color("#d99a22"), Color("#c5362a"), Color("#2c6f91"), Color("#7a2230")][look])
		"mage":
			var cr := _mesh(root, "tw_crystal_%d" % look, func(k): _crystal(k, look), 0.35)
			cr.position.y = CRYSTAL[look]
			parts["crystal"] = cr
			var orbit := Node3D.new()
			orbit.position.y = CRYSTAL[look]
			root.add_child(orbit)
			for i in [0, 2, 4, 5, 5][look]:
				var a: float = TAU * i / float([1, 2, 4, 5, 5][look])
				var sh := _mesh(orbit, "tw_shard_%d" % look, func(k): _shard(k, 0.16, _tone(look)), 0.35)
				sh.position = Vector3(cos(a) * 0.42, 0, sin(a) * 0.42)
			parts["orbit"] = orbit
			var lamp := OmniLight3D.new()
			lamp.light_color = _tone(look)
			lamp.light_energy = 0.9
			lamp.omni_range = 2.4
			lamp.light_cull_mask = 1
			lamp.position.y = CRYSTAL[look]
			root.add_child(lamp)
			parts["lamp"] = lamp
		"artillery":
			var turn := Node3D.new()
			turn.position.y = _pad_h(look)
			root.add_child(turn)
			parts["turn"] = turn
			if look == 4:
				var gun := _mesh(turn, "tw_cannon", _cannon)
				gun.position.y = 0.36
				parts["gun"] = gun
				_mesh(turn, "tw_carriage", _carriage)
			else:
				_mesh(turn, "tw_frame_%d" % look, func(k): _frame(k, look))
				var arm := _mesh(turn, "tw_arm_%d" % look, func(k): _arm(k, look))
				arm.position.y = 0.78 + mini(look, 2) * 0.05
				parts["arm"] = arm
				var ball := _mesh(arm, "tw_ball_%d" % look, func(k): k.ball(Vector3.ZERO, Vector3.ONE * (0.12 + mini(look, 2) * 0.015), Color("#6f6b64") if look < 3 else Color(1.0, 0.45, 0.12, 0.3), 9, 0.08, Color("#a9a398") if look < 3 else Color(1.0, 0.8, 0.3, 0.2), true))
				ball.position = Vector3(-0.82, 0.12, 0)
				parts["ball"] = ball
			if look >= 2:
				parts["flag"] = _flag(root, Vector3(-0.5, _pad_h(look), -0.4), 0.7, Color("#c5362a"))
	root.set_meta("parts", parts)
	return root


static func _mesh(parent: Node3D, key: String, fn: Callable, glow := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = V.model(key, fn)
	if glow > 0.0:
		mi.material_override = V.toon(0.0, glow)
	parent.add_child(mi)
	return mi


static func _flag(root: Node3D, at: Vector3, h: float, col: Color) -> MeshInstance3D:
	var pole := _mesh(root, "tw_pole_%d" % int(h * 100), func(k):
		k.rod(Vector3.ZERO, Vector3(0, h, 0), 0.02, 0.016, WOOD_D, 6)
		k.ball(Vector3(0, h, 0), Vector3.ONE * 0.035, GOLD, 7))
	pole.position = at
	var f := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(0.44, 0.27)
	pm.subdivide_width = 10
	pm.orientation = PlaneMesh.FACE_Z
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/flag.gdshader")
	m.set_shader_parameter("col", col)
	pm.material = m
	f.mesh = pm
	f.position = at + Vector3(0.23, h - 0.17, 0)
	root.add_child(f)
	return f


static func _tone(look: int) -> Color:
	return [Color("#4fc8ff"), Color("#4fc8ff"), Color("#58d6ff"), Color("#a5ecff"), Color("#c69bff")][look]


static func _pad_h(look: int) -> float:
	return 0.30 + mini(look, 2) * 0.07


static func _static(k: Kit, kind: String, look: int) -> void:
	match kind:
		"archer":
			_archer(k, look)
		"barracks":
			_barracks(k, look)
		"mage":
			_mage(k, look)
		_:
			_artillery(k, look)


# ------------------------------------------------------------ Chòi Nỏ

static func _bamboo(k: Kit, a: Vector3, b: Vector3, r: float) -> void:
	k.rod(a, b, r, r * 0.92, k.jit(BAMBOO, 0.06), 8)
	var n := int(a.distance_to(b) / 0.17)
	for i in range(1, n):
		var p := a.lerp(b, float(i) / n)
		var d := (b - a).normalized() * 0.01
		k.rod(p - d, p + d, r * 1.16, r * 1.16, Color("#8f7b33"), 8)


static func _archer(k: Kit, look: int) -> void:
	var y: float = DECK[look]
	var col: Color = [RED, RED, RED, Color("#8c5a1e"), BLUE][look]
	k.stone_ring(Vector3(0, 0.04, 0), 0.62, 0.17, STONE, 1, 13)
	if look < 2:
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				_bamboo(k, Vector3(sx * 0.42, 0.18, sz * 0.42), Vector3(sx * 0.33, y, sz * 0.33), 0.062)
		for q in [[-1.0, -1.0, 1.0, -1.0], [1.0, -1.0, 1.0, 1.0], [1.0, 1.0, -1.0, 1.0], [-1.0, 1.0, -1.0, -1.0]]:
			_bamboo(k, Vector3(q[0] * 0.40, 0.3, q[1] * 0.40), Vector3(q[2] * 0.35, y - 0.18, q[3] * 0.35), 0.03)
			_bamboo(k, Vector3(q[0] * 0.38, 0.62, q[1] * 0.38), Vector3(q[2] * 0.38, 0.62, q[3] * 0.38), 0.032)
		if look == 1:
			k.push(Vector3.ZERO)
			k.thatch(y - 0.34, y - 0.02, Vector2(0.72, 0.72), Vector2(0.44, 0.44), Color("#d9ad4a"), 2)
			k.pop()
	else:
		# thân tháp gạch vuông, cửa vòm, mái ngói viền dưới sàn
		k.box(Vector3(0, y * 0.5 + 0.05, 0), Vector3(0.78, y - 0.2, 0.78), Color("#8d5a40"), 0.03, 0.9)
		for side in 4:
			k.push(Vector3.ZERO, Vector3(0, PI / 2.0 * side, 0))
			for row in 6:
				for i in 4:
					var yy := 0.27 + row * 0.145
					if yy > y - 0.35:
						continue
					var inset := lerpf(0.385, 0.35, yy / y)
					k.box(Vector3(-0.27 + i * 0.18 + (0.045 if row % 2 else -0.02), yy, inset), Vector3(0.17, 0.13, 0.05), k.jit(Color("#b57552"), 0.12), 0.012)
			k.box(Vector3(0, 0.62, 0.40), Vector3(0.16, 0.26, 0.04), Color(1.0, 0.72, 0.3, 0.5), 0.0)
			k.box(Vector3(0, 0.62, 0.41), Vector3(0.025, 0.26, 0.04), WOOD_D, 0.0)
			k.box(Vector3(0, 0.77, 0.41), Vector3(0.24, 0.05, 0.06), GOLD.darkened(0.1), 0.01)
			k.pop()
		k.tile_roof(y - 0.36, y - 0.03, Vector2(0.80, 0.80), Vector2(0.42, 0.42), col, 0.14)
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				k.lantern(Vector3(sx * 0.80, y - 0.42, sz * 0.80), 0.06)
	# sàn và lan can
	k.box(Vector3(0, y - 0.02, 0), Vector3(1.02, 0.07, 1.02), WOOD_D, 0.015)
	for i in 7:
		k.box(Vector3(-0.42 + i * 0.14, y + 0.02, 0), Vector3(0.13, 0.04, 0.98), k.jit(WOOD, 0.1), 0.01)
	var rail := BAMBOO if look < 2 else LAC
	for side in 4:
		k.push(Vector3.ZERO, Vector3(0, PI / 2.0 * side, 0))
		for i in 6:
			k.rod(Vector3(-0.47 + i * 0.188, y, 0.48), Vector3(-0.47 + i * 0.188, y + 0.24, 0.48), 0.024, 0.024, k.jit(rail, 0.07), 6)
		k.rod(Vector3(-0.52, y + 0.25, 0.48), Vector3(0.52, y + 0.25, 0.48), 0.034, 0.034, rail.lightened(0.05), 7)
		k.pop()
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			k.rod(Vector3(sx * 0.48, y, sz * 0.48), Vector3(sx * 0.48, y + 0.38, sz * 0.48), 0.05, 0.045, rail, 8)
			k.ball(Vector3(sx * 0.48, y + 0.42, sz * 0.48), Vector3.ONE * 0.055, GOLD if look >= 1 else BAMBOO, 8)
	if look == 3:
		for i in 3:
			k.box(Vector3(-0.3 + i * 0.3, y + 0.1, -0.34), Vector3(0.2, 0.2, 0.2), WOOD, 0.02)
			for z in 5:
				k.rod(Vector3(-0.3 + i * 0.3 + k.rnd(-0.06, 0.06), y + 0.15, -0.34 + k.rnd(-0.06, 0.06)), Vector3(-0.3 + i * 0.3 + k.rnd(-0.08, 0.08), y + 0.48, -0.34 + k.rnd(-0.08, 0.08)), 0.01, 0.01, Color("#e9e1c8"), 4)
	# khiên treo
	if look >= 1:
		for s in [-1.0, 1.0]:
			k.push(Vector3(s * 0.3, y + 0.12, 0.53))
			k.lathe(Vector3.ZERO, [[0.0, 0.0, col]], 3)
			k.push(Vector3.ZERO, Vector3(PI / 2.0, 0, 0))
			k.lathe(Vector3.ZERO, [[0.12, -0.02, Color("#b5833f")], [0.12, 0.015, Color("#b5833f")], [0.06, 0.035, Color("#d3a35a")], [0.03, 0.05, GOLD], [0.0, 0.055, GOLD]], 12)
			k.pop()
			k.pop()


# ------------------------------------------------------------ Trại Lính

static func _barracks(k: Kit, look: int) -> void:
	var stone := look >= 1
	k.stone_ring(Vector3(0, 0.02, 0), 0.80, 0.14, STONE, 1, 15)
	var y := 0.16
	if stone:
		k.box(Vector3(0, y + 0.09, 0), Vector3(1.24, 0.18, 0.96), STONE.darkened(0.08), 0.03)
		for i in 3:
			k.box(Vector3(0, y + 0.03 + i * 0.055, 0.62 - i * 0.07), Vector3(0.42, 0.06, 0.12), STONE.lightened(0.08), 0.012)
		y += 0.18
	k.box(Vector3(0, y + 0.27, 0), Vector3(1.08, 0.54, 0.78), Color("#ecd49c"), 0.015)
	for x in [-0.54, -0.18, 0.18, 0.54]:
		for z in [-0.39, 0.39]:
			k.rod(Vector3(x, y, z), Vector3(x, y + 0.58, z), 0.045, 0.04, LAC if stone else WOOD_D, 7)
	k.box(Vector3(0, y + 0.23, 0.40), Vector3(0.29, 0.44, 0.03), Color("#3c1d12"), 0.0)
	for s in [-1.0, 1.0]:
		k.box(Vector3(s * 0.07, y + 0.22, 0.415), Vector3(0.13, 0.42, 0.03), Color("#8f3322") if stone else WOOD, 0.01)
		k.ball(Vector3(s * 0.03, y + 0.22, 0.44), Vector3.ONE * 0.018, GOLD, 6)
		k.box(Vector3(s * 0.36, y + 0.29, 0.40), Vector3(0.22, 0.2, 0.02), Color(1.0, 0.72, 0.32, 0.5), 0.0)
		for i in 3:
			k.box(Vector3(s * 0.36 - 0.07 + i * 0.07, y + 0.29, 0.415), Vector3(0.018, 0.2, 0.015), WOOD_D, 0.0)
	var roof: Color = [Color.WHITE, RED, RED, BLUE, Color("#5c2430")][look]
	if look == 0:
		k.thatch(y + 0.52, y + 1.08, Vector2(0.80, 0.64), Vector2(0.42, 0.05), Color("#d9ad4a"), 4)
		k.rod(Vector3(-0.44, y + 1.11, 0), Vector3(0.44, y + 1.11, 0), 0.045, 0.045, Color("#b98d38"), 7)
	else:
		k.tile_roof(y + 0.52, y + 0.98, Vector2(0.86, 0.68), Vector2(0.44, 0.10), roof, 0.15)
		k.rod(Vector3(-0.47, y + 1.02, 0), Vector3(0.47, y + 1.02, 0), 0.05, 0.05, roof.darkened(0.3) if look < 2 else GOLD, 7)
		for s in [-1.0, 1.0]:
			k.lantern(Vector3(s * 0.26, y + 0.40, 0.56), 0.055)
	if look >= 2:
		k.box(Vector3(0, y + 1.08, 0), Vector3(0.66, 0.26, 0.4), Color("#ecd49c"), 0.01)
		for x in [-0.32, 0.0, 0.32]:
			k.rod(Vector3(x, y + 0.95, 0.2), Vector3(x, y + 1.22, 0.2), 0.03, 0.03, LAC, 6)
		k.tile_roof(y + 1.17, y + 1.52, Vector2(0.60, 0.44), Vector2(0.28, 0.05), roof, 0.13)
		k.rod(Vector3(-0.32, y + 1.55, 0), Vector3(0.32, y + 1.55, 0), 0.042, 0.042, GOLD, 7)
	# giá giáo, khiên, bao cát
	for i in 4:
		k.rod(Vector3(0.66 + i * 0.045, 0.14, 0.2 - i * 0.1), Vector3(0.58 + i * 0.045, 0.95, 0.1 - i * 0.1), 0.014, 0.014, WOOD, 5)
		k.rod(Vector3(0.58 + i * 0.045, 0.95, 0.1 - i * 0.1), Vector3(0.57 + i * 0.045, 1.08, 0.09 - i * 0.1), 0.03, 0.0, Color("#dfe5ec"), 4)
	for q in [[-0.66, 0.24, 0.34, 0.3], [-0.72, 0.24, 0.05, 0.1]]:
		k.push(Vector3(q[0], q[1] + 0.06, q[2]), Vector3(PI / 2.0 - 0.35, 0, 0.5 + q[3]))
		k.lathe(Vector3.ZERO, [[0.16, -0.02, Color("#a8763a")], [0.165, 0.01, Color("#a8763a")], [0.1, 0.045, Color("#cf9f58")], [0.045, 0.06, roof if look else Color("#c0392b")], [0.0, 0.075, GOLD]], 14)
		k.pop()
	for q in [[-0.46, 0.62], [-0.32, 0.66], [0.42, 0.64]]:
		k.ball(Vector3(q[0], 0.19, q[1]), Vector3(0.1, 0.06, 0.07), Color("#b39a68"), 8, 0.05, Color("#d8c08c"))


# ------------------------------------------------------------ Tháp Pha Lê

static func _shard(k: Kit, h: float, col: Color) -> void:
	var r := h * 0.30
	for i in 6:
		var a0 := TAU * i / 6.0
		var a1 := TAU * (i + 1) / 6.0
		var p0 := Vector3(cos(a0) * r, h * 0.12, sin(a0) * r)
		var p1 := Vector3(cos(a1) * r, h * 0.12, sin(a1) * r)
		var c := col.lightened(0.45) if i % 2 else col
		c.a = 0.72
		k.tri(p0, p1, Vector3(0, h, 0), c, Vector3.ZERO)
		k.tri(p0, p1, Vector3(0, -h * 0.7, 0), c.darkened(0.18), Vector3.ZERO)


static func _crystal(k: Kit, look: int) -> void:
	_shard(k, [0.36, 0.42, 0.5, 0.54, 0.54][look], _tone(look))


static func _mage(k: Kit, look: int) -> void:
	var st: Color = [Color("#8f8cab"), Color("#8f8cab"), Color("#8f8cab"), Color("#a3bcd3"), Color("#6d5f8d")][look]
	var top: float = CRYSTAL[look] - 0.52
	k.stone_ring(Vector3(0, 0.02, 0), 0.70, 0.17, st.darkened(0.1), 1, 13)
	k.stone_ring(Vector3(0, 0.17, 0), 0.52, 0.16, st, 1, 11)
	var rows := int((top - 0.3) / 0.13)
	for r in rows:
		var t := float(r) / rows
		var rr := lerpf(0.33, 0.23, t)
		var y := 0.31 + r * 0.13
		for i in 8:
			var a := TAU * i / 8.0 + PI / 8.0
			k.push(Vector3(cos(a) * rr * 0.86, y + 0.065, sin(a) * rr * 0.86), Vector3(0, -a, 0))
			k.box(Vector3.ZERO, Vector3(rr * 0.4, 0.126, TAU * rr / 8.0 * 1.02), k.jit(st, 0.1), 0.016)
			k.pop()
	for i in 4:
		var a := PI / 4.0 + PI / 2.0 * i
		var tone := _tone(look)
		tone.a = 0.25
		for z in 3:
			var y := 0.5 + z * (top - 0.7) / 3.0
			var rr := lerpf(0.36, 0.26, (y - 0.3) / (top - 0.3))
			k.push(Vector3(cos(a) * rr, y, sin(a) * rr), Vector3(0, -a, PI / 4.0))
			k.box(Vector3.ZERO, Vector3(0.05, 0.085, 0.085) if z % 2 else Vector3(0.05, 0.06, 0.06), tone, 0.0)
			k.pop()
	k.lathe(Vector3.ZERO, [[0.27, top - 0.06, GOLD], [0.30, top - 0.03, GOLD], [0.30, top + 0.02, GOLD], [0.0, top + 0.02, st]], 16)
	# đài sen
	for ring in 2:
		var n := 8
		for i in n:
			var a := TAU * (i + 0.5 * ring) / n
			var d := Vector3(cos(a), 0, sin(a))
			var o := d.cross(Vector3.UP) * (0.13 - ring * 0.02)
			var base := d * 0.16 + Vector3(0, top, 0)
			var mid := d * (0.40 - ring * 0.08) + Vector3(0, top + 0.12 + ring * 0.06, 0)
			var tip := d * (0.46 - ring * 0.12) + Vector3(0, top + 0.30 + ring * 0.08, 0)
			var c := (st.lightened(0.25) if look < 2 else (GOLD if look == 2 else _tone(look).darkened(0.1)))
			c = c.darkened(0.12 * (1 - ring))
			var ins := Vector3(0, top + 0.6, 0)
			k.quad(base - o * 0.5, base + o * 0.5, mid + o, mid - o, c, ins)
			k.tri(mid + o, tip, mid - o, c.lightened(0.12), ins)
			var up := Vector3(0, 0.02, 0)
			k.quad(base - o * 0.5 + up, base + o * 0.5 + up, mid + o + up, mid - o + up, c.darkened(0.2), ins - d)
	for i in [3, 4, 5, 6, 6][look]:
		var a: float = TAU * i / float([3, 4, 5, 6, 6][look]) + 0.6
		k.push(Vector3(cos(a) * 0.60, 0.16, sin(a) * 0.60), Vector3(sin(a) * 0.35, 0, -cos(a) * 0.35))
		_shard(k, 0.17 + 0.02 * mini(look, 3) + k.rnd(0, 0.06), _tone(look))
		k.pop()


# ------------------------------------------------------------ Máy Bắn Đá

static func _artillery(k: Kit, look: int) -> void:
	var h := _pad_h(look)
	k.stone_ring(Vector3(0, 0.02, 0), 0.80, h - 0.02, STONE if look < 4 else Color("#8c8a92"), 2, 15)
	k.lathe(Vector3.ZERO, [[0.0, h + 0.01, WOOD], [0.60, h + 0.01, WOOD], [0.64, h + 0.03, GOLD if look >= 2 else WOOD_D], [0.70, h, GOLD if look >= 2 else WOOD_D]], 20)
	for i in 7:
		k.box(Vector3(-0.45 + i * 0.15, h + 0.015, 0), Vector3(0.14, 0.02, sqrt(maxf(0.01, 0.34 - pow(-0.45 + i * 0.15, 2))) * 2.0), k.jit(WOOD, 0.1), 0.004)
	for q in [[0.52, 0.42, 0.10], [0.62, 0.26, 0.09], [0.42, 0.55, 0.09], [0.54, 0.38, 0.09]]:
		k.ball(Vector3(q[0], h + 0.09 + (0.13 if q[1] == 0.38 else 0.0), q[1]), Vector3.ONE * q[2], Color("#77736b") if look < 3 else Color("#3a3438"), 8, 0.07, Color("#a9a398") if look < 3 else Color("#6b6068"), true)
	if look == 3:
		k.lathe(Vector3(-0.5, h, 0.42), [[0.08, 0.0, IRON], [0.05, 0.12, IRON], [0.16, 0.24, IRON], [0.17, 0.30, IRON], [0.0, 0.27, Color(1.0, 0.5, 0.15, 0.1)]], 10)
		for i in 5:
			k.ball(Vector3(-0.5 + k.rnd(-0.07, 0.07), h + 0.32, 0.42 + k.rnd(-0.07, 0.07)), Vector3(0.05, 0.10, 0.05), Color(1.0, 0.62, 0.2, 0.05), 6)


static func _frame(k: Kit, look: int) -> void:
	var top := 0.78 + mini(look, 2) * 0.05
	for z in [-0.24, 0.24]:
		k.box(Vector3(0, 0.05, z), Vector3(0.95, 0.09, 0.09), WOOD, 0.015)
		k.rod(Vector3(-0.32, 0.08, z), Vector3(0.0, top, z), 0.042, 0.036, WOOD, 7)
		k.rod(Vector3(0.32, 0.08, z), Vector3(0.0, top, z), 0.042, 0.036, WOOD, 7)
		k.rod(Vector3(-0.18, 0.4, z), Vector3(0.18, 0.4, z), 0.028, 0.028, WOOD_D, 6)
		k.push(Vector3(0, top, z), Vector3(PI / 2.0, 0, 0))
		k.lathe(Vector3.ZERO, [[0.0, -0.04, IRON], [0.07, -0.04, IRON], [0.07, 0.04, IRON], [0.0, 0.04, GOLD]], 10)
		k.pop()
		for x in [-0.36, 0.36]:
			k.push(Vector3(x, 0.09, z + signf(z) * 0.08), Vector3(PI / 2.0, 0, 0))
			k.lathe(Vector3.ZERO, [[0.0, -0.035, WOOD_D], [0.14, -0.035, WOOD_D], [0.15, 0.0, WOOD_D], [0.14, 0.035, WOOD], [0.05, 0.035, WOOD], [0.045, 0.06, IRON], [0.0, 0.06, IRON]], 12)
			k.pop()
	k.rod(Vector3(0, top, -0.28), Vector3(0, top, 0.28), 0.035, 0.035, IRON, 8)
	for x in [-0.42, 0.42]:
		k.box(Vector3(x, 0.05, 0), Vector3(0.09, 0.09, 0.56), WOOD_D, 0.015)


## Cần bắn: gốc xoay ở tâm, đầu gầu hướng -X, đối trọng +X.
static func _arm(k: Kit, look: int) -> void:
	k.rod(Vector3(-0.84, 0, 0), Vector3(0.36, 0, 0), 0.036, 0.055, WOOD, 8)
	for i in 5:
		k.rod(Vector3(-0.62 + i * 0.17, 0, 0), Vector3(-0.59 + i * 0.17, 0, 0), 0.058, 0.058, GOLD if look >= 2 else Color("#5b3a1c"), 8)
	k.lathe(Vector3(-0.82, -0.03, 0), [[0.05, -0.03, IRON], [0.13, 0.02, IRON], [0.155, 0.10, IRON], [0.12, 0.09, WOOD_D], [0.0, 0.03, WOOD_D]], 11)
	var s := 0.30 + mini(look, 2) * 0.05
	k.box(Vector3(0.42, -0.12, 0), Vector3(s, s, s), IRON if look else WOOD_D, 0.03)
	for x in [-1.0, 1.0]:
		k.box(Vector3(0.42 + x * s * 0.36, -0.12, 0), Vector3(0.035, s * 1.03, s * 1.03), GOLD if look >= 2 else Color("#8b8f99"), 0.005)


static func _carriage(k: Kit) -> void:
	k.box(Vector3(0, 0.16, 0), Vector3(0.9, 0.13, 0.4), LAC, 0.02)
	for z in [-0.26, 0.26]:
		k.box(Vector3(0.02, 0.28, z * 0.72), Vector3(0.6, 0.2, 0.07), LAC.lightened(0.05), 0.02)
		for x in [-0.28, 0.3]:
			k.push(Vector3(x, 0.15, z), Vector3(PI / 2.0, 0, 0))
			k.lathe(Vector3.ZERO, [[0.0, -0.04, WOOD_D], [0.15, -0.04, WOOD_D], [0.165, 0.0, GOLD], [0.15, 0.04, WOOD], [0.05, 0.04, WOOD], [0.0, 0.07, GOLD]], 12)
			k.pop()


## Nòng thần công đúc đồng, miệng hình đầu rồng, hướng +X.
static func _cannon(k: Kit) -> void:
	var br := Color("#b07a35")
	k.push(Vector3.ZERO, Vector3(0, 0, -PI / 2.0))
	k.lathe(Vector3.ZERO, [[0.0, -0.46, GOLD], [0.06, -0.45, GOLD], [0.05, -0.38, br], [0.2, -0.34, br], [0.21, -0.2, br], [0.18, 0.0, br], [0.19, 0.02, GOLD], [0.19, 0.07, GOLD], [0.165, 0.09, br],
		[0.14, 0.42, br], [0.17, 0.44, GOLD], [0.20, 0.52, GOLD], [0.20, 0.58, GOLD], [0.12, 0.6, GOLD], [0.1, 0.5, Color("#1a1210")], [0.0, 0.45, Color("#1a1210")]], 16)
	k.pop()
	for s in [-1.0, 1.0]:
		k.tube([Vector3(0.44, 0.14, s * 0.1), Vector3(0.34, 0.26, s * 0.14), Vector3(0.2, 0.30, s * 0.12)], 0.035, 0.008, GOLD, 6)
		k.ball(Vector3(0.48, 0.15, s * 0.09), Vector3.ONE * 0.035, Color(1.0, 0.3, 0.12, 0.3), 7)
