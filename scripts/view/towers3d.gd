extends RefCounted
## Mô hình 3D của tháp. look: 0–2 = cấp 1–3, 3 = nhánh A, 4 = nhánh B.
## build() trả về Node3D, các bộ phận chuyển động nằm trong meta "parts".

const Kit = preload("res://scripts/view/mesh_kit.gd")
const V = preload("res://scripts/view/view3d.gd")
const Aid = preload("res://scripts/view/aid_towers3d.gd")
const Houses = preload("res://scripts/view/houses3d.gd")
const Field = preload("res://scripts/view/field_towers3d.gd")
const Craft = preload("res://scripts/view/craft_towers3d.gd")

const GOLD := Color("#f0c04a")
const WOOD := Color("#96622f")
const WOOD_D := Color("#6b4322")
const BAMBOO := Color("#c0ab5c")
const STONE := Color("#aaa294")
const RED := Color("#a83c28")
const BLUE := Color("#2c6f91")
## Gỗ lim để mộc, ngói nung, vôi đắp, đá ong, đồng và gỉ đồng.
const LAC := Color("#6a3d26")
const TILE := Color("#7f4632")
const LIME := Color("#d8cdb2")
const LATERITE := Color("#b0713a")
const STRAW := Color("#b79a5e")
const BRONZE := Color("#b98a42")
const PATINA := Color("#4f8a76")
const IRON := Color("#6a6f7a")

## Độ cao sàn đứng của lính nỏ và độ cao pha lê (mét).
const DECK := [1.12, 1.26, 1.42, 1.56, 1.62]
const CRYSTAL := [2.18, 2.32, 2.48, 2.56, 2.56]
## Đài sen thấp hơn pha lê bấy nhiêu: vừa một pháp sư đội mũ đứng ở giữa.
const HEAD_ROOM := 1.22
const WIZARD := ["wizard", "wizard", "wizard_gold", "wizard_ice", "wizard_storm"]
## Máy thu nhỏ lại để quanh bệ còn lối đi cho hai người.
const MACHINE := 0.86
## Chỗ đứng quanh máy, theo trục của máy (x: hướng bắn). Khoá: có phải thần công không.
## stand: cạnh sọt đạn, pile: sọt đạn, serve: chỗ đứng nạp, mouth: gầu hoặc miệng nòng, mate: người kéo tời / châm ngòi, lever: cái người đó thao tác.
const SPOT := {
	false: {"stand": Vector2(-0.34, 0.56), "pile": Vector2(-0.02, 0.60), "serve": Vector2(-0.62, 0.34), "mouth": Vector2(-0.64, 0.0), "mate": Vector2(0.0, -0.58), "lever": Vector2(0.0, 0.0)},
	true: {"stand": Vector2(0.14, 0.56), "pile": Vector2(-0.18, 0.58), "serve": Vector2(0.55, 0.42), "mouth": Vector2(0.50, 0.0), "mate": Vector2(-0.56, -0.40), "lever": Vector2(-0.30, 0.0)},
}


static func build(kind: String, look: int) -> Node3D:
	var root := Node3D.new()
	var parts := {}
	var key := "%s_%d" % [kind, look]
	_mesh(root, "tw_" + key, func(k): _static(k, kind, look))
	match kind:
		"archer":
			parts["deck"] = DECK[look]
			if look >= 2:
				parts["flag"] = _flag(root, Vector3(-0.42, DECK[look] + (0.2 if look == 3 else 0.0), -0.42), 0.95, [Color("#c5362a"), Color("#d99a22"), Color("#2c6f91")][look - 2])
		"barracks":
			var y: float = [1.25, 1.35, 1.87, 1.87, 1.87][look]   # đúng nóc mái, cờ phải cắm vào bờ nóc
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
			lamp.light_cull_mask = 1 | 4
			lamp.position.y = CRYSTAL[look]
			root.add_child(lamp)
			parts["lamp"] = lamp
		"artillery":
			var turn := Node3D.new()
			turn.position.y = _pad_h(look)
			turn.scale = Vector3.ONE * MACHINE
			root.add_child(turn)
			parts["turn"] = turn
			# sọt đạn xoay theo máy nhưng không giật lùi khi bắn
			var rack := _mesh(root, "tw_rack_%d" % look, func(k): _rack(k, look))
			rack.position.y = _pad_h(look)
			parts["rack"] = rack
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
				var winch := _mesh(turn, "tw_winch", _winch)
				winch.position = Vector3(0, 0.34, -0.36)
				parts["winch"] = winch
				var ball := MeshInstance3D.new()
				ball.mesh = stone_mesh(look)
				arm.add_child(ball)
				ball.position = Vector3(-0.82, 0.12, 0)
				parts["ball"] = ball
			if look >= 2:
				parts["flag"] = _flag(root, Vector3(-0.66, _pad_h(look) - 0.1, -0.66), 0.95, Color("#c5362a"))
		"drum":
			var drum := _mesh(root, "tw_skin_%d" % look, func(k): Aid.drum_body(k, look))
			drum.position = Aid.DRUM_AT + Vector3(0, Aid.FLOOR[look], 0) if look < 4 else Vector3(0, Aid.FLOOR[4] + 0.11, 0.06)
			drum.rotation.x = Aid.TILT[look]
			parts["drum"] = drum
			if look == 1 or look == 2:
				parts["flag"] = _flag(root, Vector3(-0.72, Aid.FLOOR[look] - 0.1, -0.40), 1.10, Color("#d99a22") if look == 1 else Color("#c5362a"))
			elif look == 3:
				for s in [-1.0, 1.0]:
					parts["flag"] = _flag(root, Vector3(s * 0.56, Aid.FLOOR[look] - 0.1, -0.62), 1.55, Color("#c5362a") if s < 0.0 else Color("#e0a52a"))
		"poison":
			var soup := _mesh(root, "tw_soup_%d" % look, func(k): Aid.soup(k, look), 0.08)
			soup.position = Aid.POT_AT + Vector3(0, Aid.HEARTH[look] + Aid.SOUP_Y[look], 0)
			parts["soup"] = soup
		"kite":
			var sail := _mesh(root, "tw_sail_%d" % look, func(k): Field.kite_body(k, look))
			sail.position = Vector3(0.10, Field.DECK[look] + Field.PERCH, -0.10)
			sail.rotation = Vector3(-0.35, 0.0, -0.12)
			parts["sail"] = sail
			# dây diều: một sợi dài 1 m, kéo giãn theo từng khung hình
			var line := _mesh(root, "tw_line", func(k): k.rod(Vector3.ZERO, Vector3(0, 1, 0), 0.007, 0.007, Color("#efe6cc"), 4))
			parts["line"] = line
			string(line, Vector3(0.0, Field.DECK[look] + 0.62, 0.12), sail.position)
		"wheel":
			var wheel := _mesh(root, "tw_wheelrim_%d" % look, func(k): Craft.wheel_body(k, look))
			wheel.position = Vector3(0, Craft.AXLE[look], Craft.WHEEL_Z)
			parts["wheel"] = wheel
			if look != 3:
				var spout := _mesh(root, "tw_spout_%d" % look, func(k): Craft.spout(k, look))
				spout.position = Craft.SPOUT[look]
				parts["spout"] = spout
		"mirror":
			var turn := _mesh(root, "tw_yoke_%d" % look, func(k): Craft.yoke(k, look))
			parts["turn"] = turn
			var disc := _mesh(turn, "tw_disc_%d" % look, func(k): Craft.disc(k, look))
			disc.position = Vector3(0, Craft.DISC_Y[look], -0.02)
			disc.rotation.x = 0.12
			parts["discs"] = [disc]
			if look == 4:
				for s in [-1.0, 1.0]:
					var small := _mesh(root, "tw_disc_small", Craft.small_disc)
					small.position = Vector3(s * 0.62, Craft.DISC_Y[look] - 0.16, -0.20)
					small.rotation = Vector3(0.10, s * 0.25, 0)
					parts["discs"].append(small)
	root.set_meta("parts", parts)
	return root


## Kéo sợi dây từ a tới b (toạ độ của trụ).
static func string(line: Node3D, a: Vector3, b: Vector3) -> void:
	var d := b - a
	var up := d.normalized()
	var x := up.cross(Vector3(0, 0, 1)).normalized()
	line.transform = Transform3D(Basis(x, d, x.cross(up)), a)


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
	pm.size = Vector2(0.38, 0.36)   # cờ hội hình vuông
	pm.subdivide_width = 10
	pm.orientation = PlaneMesh.FACE_Z
	pm.center_offset = Vector3(0.20, 0, 0)   # gốc nằm ở cán, xoay thì vải quay quanh cán
	pm.material = V.cloth(col)
	f.mesh = pm
	f.position = at + Vector3(0, h - 0.21, 0)
	root.add_child(f)
	return f


static func _tone(look: int) -> Color:
	return [Color("#4fc8ff"), Color("#4fc8ff"), Color("#4fd0ff"), Color("#6fd4ff"), Color("#9a55ff")][look]


static func _pad_h(look: int) -> float:
	return 0.30 + mini(look, 2) * 0.07


## Mặt đài sen nơi pháp sư đứng.
static func mage_top(look: int) -> float:
	return CRYSTAL[look] - HEAD_ROOM


## Viên đạn: vừa nằm trong gầu, vừa là thứ người nạp bê trên tay.
static func stone_mesh(look: int) -> Mesh:
	return V.model("tw_ball_%d" % look, func(k):
		if look == 4:
			k.ball(Vector3.ZERO, Vector3.ONE * 0.095, Color("#2c2a30"), 10)
		else:
			k.ball(Vector3.ZERO, Vector3.ONE * (0.12 + mini(look, 2) * 0.012), Color("#6f6b64") if look < 3 else Color(1.0, 0.45, 0.12, 0.3), 9, 0.08, Color("#a9a398") if look < 3 else Color(1.0, 0.8, 0.3, 0.2), true))


static func _static(k: Kit, kind: String, look: int) -> void:
	match kind:
		"archer":
			_archer(k, look)
		"barracks":
			_barracks(k, look)
		"mage":
			_mage(k, look)
		"drum":
			Aid.drum_static(k, look)
		"poison":
			Aid.poison_static(k, look)
		"spike":
			Field.spike_static(k, look)
		"kite":
			Field.kite_static(k, look)
		"wheel":
			Craft.wheel_static(k, look)
		"mirror":
			Craft.mirror_static(k, look)
		_:
			_artillery(k, look)
	k.shade_ground(0.30, 0.32)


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
	var col: Color = [RED, RED, TILE, Color("#a3682c"), Color("#547c69")][look]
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
			k.thatch(y - 0.34, y - 0.02, Vector2(0.72, 0.72), Vector2(0.44, 0.44), STRAW, 2)
			k.pop()
	else:
		# thân vuông xây đá ong (nhánh: gạch nung, đá xanh rêu), mái ngói viền dưới sàn
		var wall: Color = [LATERITE, Color("#a9674a"), Color("#8c9484")][look - 2]
		k.box(Vector3(0, y * 0.5 + 0.05, 0), Vector3(0.78, y - 0.2, 0.78), wall.darkened(0.35), 0.03, 0.9)
		for side in 4:
			k.push(Vector3.ZERO, Vector3(0, PI / 2.0 * side, 0))
			for row in 6:
				for i in 4:
					var yy := 0.27 + row * 0.145
					if yy > y - 0.35:
						continue
					var inset := lerpf(0.385, 0.35, yy / y)
					k.box(Vector3(-0.27 + i * 0.18 + (0.045 if row % 2 else -0.02), yy, inset), Vector3(0.17, 0.13, 0.05), k.jit(wall, 0.15), 0.012)
			k.box(Vector3(0, 0.62, 0.40), Vector3(0.16, 0.26, 0.04), Color(1.0, 0.72, 0.3, 0.5), 0.0)
			k.box(Vector3(0, 0.62, 0.41), Vector3(0.025, 0.26, 0.04), WOOD_D, 0.0)
			k.box(Vector3(0, 0.77, 0.41), Vector3(0.24, 0.05, 0.06), LIME, 0.01)
			k.pop()
		k.tile_roof(y - 0.36, y - 0.03, Vector2(0.76, 0.76), Vector2(0.42, 0.42), col, 0.05)
		for sx in [-1.0, 1.0]:
			k.torch(Vector3(sx * 0.50, 0.18, 0.50), 0.44, Vector3(sx * 0.03, 0, 0.03))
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
			k.ball(Vector3(sx * 0.48, y + 0.42, sz * 0.48), Vector3.ONE * 0.055, rail.lightened(0.10), 8)
	if look == 3:
		for i in 3:
			k.box(Vector3(-0.3 + i * 0.3, y + 0.1, -0.34), Vector3(0.2, 0.2, 0.2), WOOD, 0.02)
			for z in 5:
				k.rod(Vector3(-0.3 + i * 0.3 + k.rnd(-0.06, 0.06), y + 0.15, -0.34 + k.rnd(-0.06, 0.06)), Vector3(-0.3 + i * 0.3 + k.rnd(-0.08, 0.08), y + 0.48, -0.34 + k.rnd(-0.08, 0.08)), 0.01, 0.01, Color("#e9e1c8"), 4)
	if look < 2:
		_archer_camp(k, y)
	elif look == 3:
		_archer_volley(k, y, col)
	elif look == 4:
		_archer_divine(k, y)
	# khiên treo
	if look >= 1:
		for s in [-1.0, 1.0]:
			k.push(Vector3(s * 0.3, y + 0.12, 0.53))
			k.lathe(Vector3.ZERO, [[0.0, 0.0, col]], 3)
			k.push(Vector3.ZERO, Vector3(PI / 2.0, 0, 0))
			k.lathe(Vector3.ZERO, [[0.12, -0.02, Color("#b5833f")], [0.12, 0.015, Color("#b5833f")], [0.06, 0.035, Color("#d3a35a")], [0.03, 0.05, BRONZE], [0.0, 0.055, BRONZE]], 12)
			k.pop()
			k.pop()


## Cấp đầu: thang tre, dây buộc ở mối nối, giỏ tên và bó rơm dưới chân.
static func _archer_camp(k: Kit, y: float) -> void:
	var rope := Color("#7a3b22")
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			for h in [0.62, y - 0.14]:
				var r := lerpf(0.42, 0.33, (h - 0.18) / (y - 0.18))
				k.rod(Vector3(sx * r, h - 0.035, sz * r), Vector3(sx * r, h + 0.035, sz * r), 0.082, 0.082, k.jit(rope, 0.1), 8)
	for z in [-0.11, 0.11]:
		_bamboo(k, Vector3(0.70, 0.16, z), Vector3(0.50, y + 0.16, z), 0.026)
	for i in 6:
		var p := Vector3(0.70, 0.16, 0).lerp(Vector3(0.50, y + 0.16, 0), (i + 0.7) / 6.6)
		k.rod(p - Vector3(0, 0, 0.13), p + Vector3(0, 0, 0.13), 0.018, 0.018, BAMBOO.darkened(0.12), 6)
	k.lathe(Vector3(-0.08, 0.19, 0.44), [[0.0, 0.0, WOOD_D], [0.075, 0.0, WOOD_D], [0.10, 0.10, WOOD], [0.11, 0.20, WOOD], [0.085, 0.19, WOOD_D], [0.0, 0.15, WOOD_D]], 10)
	for i in 7:
		var d := Vector3(k.rnd(-0.06, 0.06), 0, k.rnd(-0.06, 0.06))
		k.rod(Vector3(-0.08, 0.30, 0.44) + d * 0.6, Vector3(-0.08, 0.52, 0.44) + d * 1.5, 0.008, 0.008, WOOD, 4)
		k.rod(Vector3(-0.08, 0.49, 0.44) + d * 1.4, Vector3(-0.08, 0.55, 0.44) + d * 1.6, 0.020, 0.006, RED.lightened(0.15) if i % 2 else Color("#f3ead2"), 4)


## Nỏ Liên Châu: mái che phía sau, giá tên đầy, hai nỏ nhỏ gác trên lan can.
static func _archer_volley(k: Kit, y: float, col: Color) -> void:
	for x in [-0.48, 0.48]:
		k.rod(Vector3(x, y + 0.3, -0.48), Vector3(x, y + 0.60, -0.48), 0.036, 0.036, LAC, 7)
		k.rod(Vector3(x, y, -0.20), Vector3(x, y + 0.60, -0.20), 0.036, 0.036, LAC, 7)
	k.push(Vector3(0, 0, -0.36))
	Houses._gable(k, y + 0.56, y + 0.80, Vector2(0.66, 0.32), col, WOOD_D, LIME)
	k.pop()
	for s in [-1.0, 1.0]:
		k.push(Vector3(s * 0.52, y + 0.30, 0.10), Vector3(0, s * PI / 2.0, 0))
		k.box(Vector3(0, 0, 0.04), Vector3(0.05, 0.05, 0.34), WOOD_D, 0.01)
		k.tube([Vector3(0, 0.01, 0.20), Vector3(0.13, 0.01, 0.16), Vector3(0.21, 0.01, 0.07)], 0.022, 0.012, BRONZE, 6)
		k.tube([Vector3(0, 0.01, 0.20), Vector3(-0.13, 0.01, 0.16), Vector3(-0.21, 0.01, 0.07)], 0.022, 0.012, BRONZE, 6)
		k.rod(Vector3(-0.21, 0.01, 0.07), Vector3(0.21, 0.01, 0.07), 0.005, 0.005, Color("#f3ead2"), 4)
		k.pop()


## Nỏ Thần: cánh nỏ vàng khổng lồ sau lưng xạ thủ, rùa vàng Kim Quy trấn trước cửa.
static func _archer_divine(k: Kit, y: float) -> void:
	var z := -0.54
	for s in [-1.0, 1.0]:
		k.tube([Vector3(0, y + 0.52, z), Vector3(s * 0.24, y + 0.66, z), Vector3(s * 0.50, y + 0.66, z), Vector3(s * 0.72, y + 0.50, z), Vector3(s * 0.84, y + 0.30, z), Vector3(s * 0.94, y + 0.34, z)], 0.068, 0.022, GOLD, 8)
		k.rod(Vector3(s * 0.84, y + 0.30, z), Vector3(0, y + 0.16, z), 0.008, 0.008, Color("#dff6ff"), 4)
		k.lathe(Vector3(s * 0.50, y + 0.66, z), [[0.0, -0.05, BLUE], [0.085, -0.04, BLUE], [0.085, 0.04, BLUE], [0.0, 0.05, BLUE]], 9)
	k.rod(Vector3(0, y + 0.02, z), Vector3(0, y + 0.86, z), 0.030, 0.026, LAC, 7)
	k.rod(Vector3(0, y + 0.84, z), Vector3(0, y + 1.06, z), 0.085, 0.0, Color("#dfe5ec"), 6)
	k.ball(Vector3(0, y + 0.55, z + 0.06), Vector3(0.09, 0.09, 0.05), Color(0.45, 0.85, 1.0, 0.45), 9)
	# rùa vàng
	k.push(Vector3(0, 0.23, 0.55))
	k.ball(Vector3(0, 0.05, 0), Vector3(0.145, 0.095, 0.165), GOLD, 11)
	k.lathe(Vector3(0, 0.02, 0), [[0.13, 0.0, GOLD.darkened(0.3)], [0.17, 0.01, GOLD.darkened(0.15)], [0.145, 0.045, GOLD.darkened(0.15)]], 12)
	k.rod(Vector3(0, 0.05, 0.13), Vector3(0, 0.11, 0.22), 0.040, 0.034, GOLD, 7)
	k.ball(Vector3(0, 0.125, 0.235), Vector3(0.045, 0.038, 0.055), GOLD, 8)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			k.ball(Vector3(sx * 0.13, 0.0, sz * 0.10), Vector3(0.05, 0.03, 0.04), GOLD, 7)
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
	k.box(Vector3(0, y + 0.27, 0), Vector3(1.08, 0.54, 0.78), LIME if stone and look < 4 else Color("#b7925f"), 0.015)
	for x in [-0.54, -0.18, 0.18, 0.54]:
		for z in [-0.39, 0.39]:
			k.rod(Vector3(x, y, z), Vector3(x, y + 0.58, z), 0.045, 0.04, LAC if stone else WOOD_D, 7)
	k.box(Vector3(0, y + 0.23, 0.40), Vector3(0.29, 0.44, 0.03), Color("#3c1d12"), 0.0)
	for s in [-1.0, 1.0]:
		k.box(Vector3(s * 0.07, y + 0.22, 0.415), Vector3(0.13, 0.42, 0.03), Color("#74492b") if stone else WOOD, 0.01)
		k.ball(Vector3(s * 0.03, y + 0.22, 0.44), Vector3.ONE * 0.018, GOLD, 6)
		k.box(Vector3(s * 0.36, y + 0.29, 0.40), Vector3(0.22, 0.2, 0.02), Color(1.0, 0.72, 0.32, 0.5), 0.0)
		for i in 3:
			k.box(Vector3(s * 0.36 - 0.07 + i * 0.07, y + 0.29, 0.415), Vector3(0.018, 0.2, 0.015), WOOD_D, 0.0)
	var roof: Color = [Color.WHITE, TILE, TILE, Color("#5a7480"), Color("#7a2230")][look]
	if look == 0:
		k.thatch(y + 0.52, y + 1.08, Vector2(0.80, 0.64), Vector2(0.42, 0.05), STRAW, 4)
		k.rod(Vector3(-0.44, y + 1.11, 0), Vector3(0.44, y + 1.11, 0), 0.045, 0.045, STRAW.darkened(0.2), 7)
	elif look == 1:   # nhà ba gian ngói, đầu hồi bít đốc
		Houses._gable(k, y + 0.52, y + 1.00, Vector2(0.82, 0.66), roof, LIME, LIME.darkened(0.06))
	elif look == 4:   # lán nghĩa quân: mái lá cọ sẫm, sống nóc kẹp tre
		k.thatch(y + 0.48, y + 1.46, Vector2(0.86, 0.72), Vector2(0.44, 0.05), Color("#7d6a46"), 6)
		k.rod(Vector3(-0.48, y + 1.49, 0), Vector3(0.48, y + 1.49, 0), 0.050, 0.050, Color("#5c4c30"), 7)
		for i in 5:
			for z in [-1.0, 1.0]:
				k.rod(Vector3(-0.40 + i * 0.20, y + 1.56, -z * 0.03), Vector3(-0.40 + i * 0.20, y + 1.36, z * 0.16), 0.012, 0.012, BAMBOO, 4)
	else:   # đình làng: mái cao trùm gần hết thân nhà, bốn góc đầu đao
		k.tile_roof(y + 0.50, y + 1.46, Vector2(0.90, 0.74), Vector2(0.52, 0.03), roof, 0.085)
		k.ridge(Vector3(0, y + 1.45, 0), 0.52)
	if look >= 1:
		for s in [-1.0, 1.0]:
			k.torch(Vector3(s * 0.34, 0.14, 0.72), 0.40)
	if look == 3:
		_barracks_guard(k, y)
	elif look == 4:
		_barracks_storm(k, y)
	# giá giáo, khiên, bao cát
	for i in 4:
		k.rod(Vector3(0.66 + i * 0.045, 0.14, 0.2 - i * 0.1), Vector3(0.58 + i * 0.045, 0.95, 0.1 - i * 0.1), 0.014, 0.014, WOOD, 5)
		k.rod(Vector3(0.58 + i * 0.045, 0.95, 0.1 - i * 0.1), Vector3(0.57 + i * 0.045, 1.08, 0.09 - i * 0.1), 0.03, 0.0, Color("#dfe5ec"), 4)
	for q in [[-0.66, 0.24, 0.34, 0.3], [-0.72, 0.24, 0.05, 0.1]]:
		k.push(Vector3(q[0], q[1] + 0.06, q[2]), Vector3(PI / 2.0 - 0.35, 0, 0.5 + q[3]))
		k.lathe(Vector3.ZERO, [[0.16, -0.02, Color("#a8763a")], [0.165, 0.01, Color("#a8763a")], [0.1, 0.045, Color("#cf9f58")], [0.045, 0.06, roof if look else Color("#8a5a30")], [0.0, 0.075, BRONZE]], 14)
		k.pop()
	for q in [[-0.46, 0.62], [-0.32, 0.66], [0.42, 0.64]]:
		k.ball(Vector3(q[0], 0.19, q[1]), Vector3(0.1, 0.06, 0.07), Color("#b39a68"), 8, 0.05, Color("#d8c08c"))


## Cấm Vệ Quân: khiên vàng lớn trên nóc, hai trụ đá có rồng lửa canh cửa, phướn xanh.
static func _barracks_guard(k: Kit, y: float) -> void:
	k.push(Vector3(0, y + 1.74, 0.07), Vector3(PI / 2.0, 0, 0))
	k.lathe(Vector3.ZERO, [[0.0, -0.05, GOLD], [0.24, -0.04, GOLD], [0.25, 0.0, GOLD], [0.20, 0.035, BLUE], [0.12, 0.055, BLUE.lightened(0.15)], [0.11, 0.075, GOLD], [0.0, 0.105, GOLD]], 18)
	k.pop()
	for s in [-1.0, 1.0]:
		var p := Vector3(s * 0.60, 0.14, 0.52)
		k.box(p + Vector3(0, 0.05, 0), Vector3(0.24, 0.10, 0.24), STONE.darkened(0.05), 0.02)
		k.box(p + Vector3(0, 0.27, 0), Vector3(0.16, 0.36, 0.16), STONE.lightened(0.08), 0.02)
		k.box(p + Vector3(0, 0.47, 0), Vector3(0.22, 0.06, 0.22), LIME, 0.012)
		k.ball(p + Vector3(0, 0.57, 0), Vector3.ONE * 0.075, Color(0.45, 0.82, 1.0, 0.35), 9)
		k.box(p + Vector3(0, 0.27, 0.088), Vector3(0.10, 0.30, 0.012), BLUE.lightened(0.08), 0.0)
		k.box(p + Vector3(0, 0.29, 0.096), Vector3(0.05, 0.05, 0.012), GOLD, 0.0)


## Đội Cảm Tử: song đao bắt chéo trên nóc, cọc nhọn rào quanh, hai đuốc cháy.
static func _barracks_storm(k: Kit, y: float) -> void:
	for s in [-1.0, 1.0]:
		k.push(Vector3(s * 0.05, y + 1.66, 0.08 + s * 0.02), Vector3(0, 0, -s * 0.72), Vector3(s, 1, 1))
		k.rod(Vector3(0, -0.16, 0), Vector3(0, 0.02, 0), 0.026, 0.026, Color("#3a1a14"), 7)
		k.box(Vector3(0, 0.03, 0), Vector3(0.16, 0.035, 0.07), GOLD, 0.008)
		var edge := [[-0.035, 0.05, 0.045], [-0.045, 0.24, 0.065], [-0.01, 0.44, 0.095], [0.13, 0.62, 0.135]]
		for i in 3:
			var a: Array = edge[i]
			var b: Array = edge[i + 1]
			for f in [-1.0, 1.0]:
				k.quad(Vector3(a[0], a[1], f * 0.016), Vector3(a[2], a[1], 0), Vector3(b[2], b[1], 0), Vector3(b[0], b[1], f * 0.016), Color("#dfe5ec"), Vector3(0.02, 0.3, -f))
		k.pop()
	for i in 13:
		var a := PI * 0.86 + (PI * 1.28) * i / 12.0
		var o := Vector3(cos(a) * 0.80, 0.10, sin(a) * 0.80)
		var h := k.rnd(0.36, 0.48)
		var tip := o + Vector3(cos(a) * 0.07, h, sin(a) * 0.07)
		k.rod(o, tip, 0.048, 0.044, k.jit(WOOD, 0.14), 6)
		k.rod(tip, tip + Vector3(cos(a) * 0.02, 0.12, sin(a) * 0.02), 0.044, 0.0, Color("#d9b27c"), 6)
	for s in [-1.0, 1.0]:
		var p := Vector3(s * 0.60, 0.12, 0.56)
		k.rod(p, p + Vector3(0, 0.46, 0), 0.030, 0.024, WOOD_D, 7)
		_brazier(k, p + Vector3(0, 0.42, 0), 0.085)


## Chậu lửa: chén sắt với ngọn lửa nhiều lớp.
static func _brazier(k: Kit, at: Vector3, r: float) -> void:
	k.lathe(at, [[0.0, 0.0, IRON], [r * 0.6, 0.0, IRON], [r * 1.15, r * 0.8, IRON], [r * 1.0, r * 0.85, IRON], [0.0, r * 0.6, Color(0.9, 0.25, 0.05, 0.4)]], 10)
	for i in 6:
		var a := TAU * i / 6.0
		var d := Vector3(cos(a), 0, sin(a)) * r * 0.5
		k.rod(at + d + Vector3(0, r * 0.6, 0), at + d * 0.5 + Vector3(0, r * k.rnd(2.0, 2.7), 0), r * 0.42, 0.0, Color(1.0, 0.36, 0.06, 0.45), 5)
	k.rod(at + Vector3(0, r * 0.6, 0), at + Vector3(0, r * 3.1, 0), r * 0.55, 0.0, Color(1.0, 0.72, 0.18, 0.35), 6)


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
	_shard(k, [0.30, 0.33, 0.38, 0.40, 0.40][look], _tone(look))


static func _mage(k: Kit, look: int) -> void:
	var st: Color = [Color("#8f8cab"), Color("#8f8cab"), Color("#8f8cab"), Color("#a3bcd3"), Color("#6d5f8d")][look]
	var top: float = mage_top(look)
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
			var c := (Color("#cf7f92") if look < 3 else _tone(look).darkened(0.1))   # sen hồng, nhánh thì theo màu phép
			c = c.darkened(0.12 * (1 - ring))
			var ins := Vector3(0, top + 0.6, 0)
			k.quad(base - o * 0.5, base + o * 0.5, mid + o, mid - o, c, ins)
			k.tri(mid + o, tip, mid - o, (GOLD if look == 2 else c.lightened(0.16)), ins)
			var up := Vector3(0, 0.02, 0)
			k.quad(base - o * 0.5 + up, base + o * 0.5 + up, mid + o + up, mid - o + up, c.darkened(0.2), ins - d)
	match look:
		1:
			_mage_band(k, top, 0.55)
		2:
			_mage_band(k, top, 0.12)
			_mage_dragon(k, top)
		3:
			_mage_ice(k, top)
		4:
			_mage_storm(k, top)
	for i in [3, 4, 5, 6, 6][look]:
		var a: float = TAU * i / float([3, 4, 5, 6, 6][look]) + 0.6
		k.push(Vector3(cos(a) * 0.60, 0.16, sin(a) * 0.60), Vector3(sin(a) * 0.35, 0, -cos(a) * 0.35))
		_shard(k, 0.17 + 0.02 * mini(look, 3) + k.rnd(0, 0.06), _tone(look))
		k.pop()


## Bán kính ngoài của thân tháp ở độ cao y.
static func _mage_r(y: float, top: float) -> float:
	return lerpf(0.345, 0.245, clampf((y - 0.31) / (top - 0.3), 0.0, 1.0))


static func _mage_band(k: Kit, top: float, t: float) -> void:
	var y := lerpf(0.31, top, t)
	var r := _mage_r(y, top)
	k.lathe(Vector3(0, y, 0), [[r, -0.045, GOLD], [r + 0.035, -0.02, GOLD], [r + 0.035, 0.02, GOLD], [r, 0.045, GOLD]], 16)


## Rồng uốn quanh thân tháp: thân trơn lượn sóng thắt túi, đầu ngẩng dưới đài sen.
static func _mage_dragon(k: Kit, top: float) -> void:
	var n := 58
	var pt := func(i: int) -> Vector3:
		var t := float(i) / n
		var y := lerpf(0.40, top - 0.10, t)
		var a := -1.9 + t * TAU * 1.55
		var r := _mage_r(y, top) + 0.045
		return Vector3(cos(a) * r, y + 0.030 * sin(t * 58.0), sin(a) * r)
	for i in n:
		var t := float(i) / n
		var a: Vector3 = pt.call(i)
		var b: Vector3 = pt.call(i + 1)
		k.rod(a, b, lerpf(0.016, 0.050, minf(1.0, t * 2.2)), lerpf(0.016, 0.050, minf(1.0, (t + 1.0 / n) * 2.2)), GOLD, 7)
	var h: Vector3 = pt.call(n)
	var out := Vector3(h.x, 0, h.z).normalized()
	var fwd: Vector3 = (h - pt.call(n - 1)).normalized()
	var head := h + out * 0.05 + fwd * 0.04
	k.ball(head, Vector3.ONE * 0.068, GOLD, 8)
	k.rod(head, head + (out + fwd * 0.5).normalized() * 0.15, 0.050, 0.030, GOLD, 7)
	for s in [-1.0, 1.0]:
		var side: Vector3 = fwd.cross(out).normalized() * s
		k.tube([head + side * 0.03, head + side * 0.07 - fwd * 0.07 + Vector3(0, 0.05, 0), head + side * 0.06 - fwd * 0.13 + Vector3(0, 0.11, 0)], 0.018, 0.004, Color("#f3ead2"), 5)
		k.ball(head + side * 0.045 + out * 0.045 + Vector3(0, 0.02, 0), Vector3.ONE * 0.016, Color(1.0, 0.3, 0.15, 0.2), 6)


## Tháp Băng: măng băng mọc quanh chân, nhũ băng rủ dưới đài sen.
static func _mage_ice(k: Kit, top: float) -> void:
	var ice := Color("#9fe0ff")
	for i in 11:
		var a := TAU * i / 11.0 + k.rnd(-0.12, 0.12)
		var d := Vector3(cos(a), 0, sin(a))
		var h := k.rnd(0.22, 0.52)
		var r := k.rnd(0.40, 0.50)
		var c := k.jit(ice, 0.12)
		c.a = 0.88
		k.rod(d * r + Vector3(0, 0.26, 0), d * (r + 0.05 + h * 0.12) + Vector3(0, 0.30 + h, 0), 0.066, 0.0, c, 5, Color(0.96, 1.0, 1.0, 0.9))
	for i in 14:
		var a := TAU * i / 14.0
		var d := Vector3(cos(a), 0, sin(a))
		k.rod(d * 0.285 + Vector3(0, top - 0.02, 0), d * 0.295 + Vector3(0, top - k.rnd(0.14, 0.32), 0), 0.036, 0.0, Color(0.90, 0.98, 1.0, 0.9), 5)
	k.lathe(Vector3(0, 0.17, 0), [[0.70, -0.02, Color("#eef8ff")], [0.66, 0.035, Color("#f7fcff")], [0.50, 0.03, Color("#f7fcff")]], 13)


## Tháp Sấm: ba vuốt sắt cong ôm lấy pha lê, quả cầu điện ở đầu, vòng khắc chữ phát sáng.
static func _mage_storm(k: Kit, top: float) -> void:
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		var d := Vector3(cos(a), 0, sin(a))
		k.tube([d * 0.25 + Vector3(0, top - 0.24, 0), d * 0.46 + Vector3(0, top - 0.10, 0), d * 0.64 + Vector3(0, top + 0.18, 0), d * 0.66 + Vector3(0, top + 0.48, 0), d * 0.54 + Vector3(0, top + 0.74, 0)], 0.055, 0.022, IRON, 7)
		k.lathe(d * 0.66 + Vector3(0, top + 0.44, 0), [[0.0, -0.03, GOLD], [0.056, -0.03, GOLD], [0.056, 0.03, GOLD], [0.0, 0.03, GOLD]], 8)
		k.ball(d * 0.53 + Vector3(0, top + 0.77, 0), Vector3.ONE * 0.060, Color(0.80, 0.55, 1.0, 0.25), 9)
	for t in [0.22, 0.62]:
		var y := lerpf(0.31, top, t)
		var r := _mage_r(y, top)
		k.lathe(Vector3(0, y, 0), [[r, -0.03, IRON], [r + 0.028, -0.03, IRON], [r + 0.028, 0.03, IRON], [r, 0.03, IRON]], 16)
		for i in 10:
			var a := TAU * i / 10.0
			k.push(Vector3(cos(a) * (r + 0.03), y, sin(a) * (r + 0.03)), Vector3(0, -a, 0))
			k.box(Vector3.ZERO, Vector3(0.012, 0.034, 0.05), Color(0.72, 0.42, 1.0, 0.3), 0.0)
			k.pop()


# ------------------------------------------------------------ Máy Bắn Đá

static func _artillery(k: Kit, look: int) -> void:
	var h := _pad_h(look)
	k.stone_ring(Vector3(0, 0.02, 0), 0.90, h - 0.02, STONE if look < 4 else Color("#8c8a92"), 2, 17)
	k.lathe(Vector3.ZERO, [[0.0, h + 0.01, WOOD], [0.76, h + 0.01, WOOD], [0.80, h + 0.03, GOLD if look >= 2 else WOOD_D], [0.85, h, GOLD if look >= 2 else WOOD_D]], 22)
	for i in 9:
		k.box(Vector3(-0.60 + i * 0.15, h + 0.015, 0), Vector3(0.14, 0.02, sqrt(maxf(0.01, 0.55 - pow(-0.60 + i * 0.15, 2))) * 2.0), k.jit(WOOD, 0.1), 0.004)
	if look == 3:
		# bốn chậu lửa quanh bệ, viền đỏ
		for i in 4:
			var a := PI / 4.0 + PI / 2.0 * i
			_brazier(k, Vector3(cos(a) * 0.92, h - 0.08, sin(a) * 0.92), 0.085)
		k.lathe(Vector3.ZERO, [[0.90, h * 0.46, LAC], [0.93, h * 0.5, LAC.lightened(0.1)], [0.90, h * 0.56, LAC]], 20)
	elif look == 4:
		# thùng thuốc súng và bao cát
		for q in [[-0.86, 0.42], [-0.70, 0.66]]:
			k.lathe(Vector3(q[0], 0.06, q[1]), [[0.0, 0.0, WOOD_D], [0.085, 0.0, WOOD_D], [0.088, 0.04, IRON], [0.088, 0.065, IRON], [0.10, 0.12, LAC], [0.088, 0.175, IRON], [0.088, 0.20, IRON], [0.082, 0.24, WOOD], [0.0, 0.235, WOOD]], 11)
		for i in 5:
			var a := -2.45 + i * 0.36
			k.push(Vector3(cos(a) * 0.90, h + 0.03, sin(a) * 0.90), Vector3(0, -a + PI / 2.0, 0))
			k.ball(Vector3.ZERO, Vector3(0.13, 0.062, 0.08), k.jit(Color("#b39a68"), 0.08), 9, 0.04, Color("#dcc894"))
			k.pop()
			if i < 4:
				k.push(Vector3(cos(a + 0.18) * 0.90, h + 0.125, sin(a + 0.18) * 0.90), Vector3(0, -a - 0.18 + PI / 2.0, 0))
				k.ball(Vector3.ZERO, Vector3(0.12, 0.058, 0.075), k.jit(Color("#b39a68"), 0.08), 9, 0.04, Color("#dcc894"))
				k.pop()
	elif look < 2:
		# cuộn thừng và thùng gỗ
		k.box(Vector3(-0.84, 0.15, 0.46), Vector3(0.19, 0.18, 0.19), WOOD, 0.02)
		k.box(Vector3(-0.84, 0.15, 0.46), Vector3(0.20, 0.04, 0.20), WOOD_D, 0.005)
		for i in 3:
			k.lathe(Vector3(-0.66, 0.07 + i * 0.035, 0.72), [[0.05, 0.0, Color("#c9a868")], [0.10, 0.0, Color("#c9a868")], [0.10, 0.03, Color("#dcc08a")], [0.05, 0.03, Color("#dcc08a")]], 11)


## Sọt đan đựng đạn đá (thần công thì là kệ đạn sắt), nằm cạnh người nạp.
static func _rack(k: Kit, look: int) -> void:
	var p: Vector2 = SPOT[look == 4].pile
	var at := Vector3(p.x, 0.02, p.y)
	var w := Color("#b98a45") if look < 4 else WOOD_D
	k.lathe(at, [[0.0, 0.0, w.darkened(0.3)], [0.12, 0.0, w.darkened(0.2)], [0.155, 0.13, w], [0.165, 0.15, w.lightened(0.12)], [0.14, 0.14, w.darkened(0.3)], [0.0, 0.08, w.darkened(0.4)]], 12)
	var stone := Color("#77736b") if look < 3 else (Color(1.0, 0.45, 0.12, 0.45) if look == 3 else Color("#2c2a30"))
	var top := Color("#a9a398") if look < 3 else (Color(1.0, 0.75, 0.3, 0.35) if look == 3 else Color("#55525c"))
	for q in [[0.06, 0.13, 0.03], [-0.06, 0.13, 0.05], [0.0, 0.13, -0.07], [0.0, 0.22, 0.0]]:
		k.ball(at + Vector3(q[0], q[1], q[2]), Vector3.ONE * 0.078, stone, 8, 0.07, top, true)


## Tay tời kéo cần xuống: trục ngang với hai tay quay.
static func _winch(k: Kit) -> void:
	k.rod(Vector3(0, 0, -0.06), Vector3(0, 0, 0.12), 0.05, 0.05, WOOD_D, 9)
	for i in 4:
		var a := TAU * i / 4.0
		var d := Vector3(cos(a), sin(a), 0) * 0.17
		k.rod(Vector3(0, 0, -0.05), d + Vector3(0, 0, -0.05), 0.018, 0.018, IRON, 6)
		k.rod(d + Vector3(0, 0, -0.04), d + Vector3(0, 0, -0.13), 0.020, 0.020, WOOD, 6)


static func _frame(k: Kit, look: int) -> void:
	var top := 0.78 + mini(look, 2) * 0.05
	var beam := LAC.lightened(0.06) if look == 3 else WOOD
	for z in [-0.24, 0.24]:
		k.box(Vector3(0, 0.05, z), Vector3(0.95, 0.09, 0.09), beam, 0.015)
		k.rod(Vector3(-0.32, 0.08, z), Vector3(0.0, top, z), 0.042, 0.036, beam, 7)
		k.rod(Vector3(0.32, 0.08, z), Vector3(0.0, top, z), 0.042, 0.036, beam, 7)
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
	k.rod(Vector3(-0.84, 0, 0), Vector3(0.36, 0, 0), 0.036, 0.055, LAC if look == 3 else WOOD, 8)
	if look == 3:
		# sừng rồng ôm lấy gầu lửa
		for s in [-1.0, 1.0]:
			k.tube([Vector3(-0.72, 0.02, s * 0.06), Vector3(-0.80, 0.08, s * 0.20), Vector3(-0.92, 0.20, s * 0.22), Vector3(-0.98, 0.34, s * 0.15)], 0.034, 0.006, GOLD, 6)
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
	var br := Color("#c08a3c")
	k.push(Vector3.ZERO, Vector3(0, 0, -PI / 2.0))
	k.lathe(Vector3.ZERO, [[0.0, -0.46, GOLD], [0.06, -0.45, GOLD], [0.05, -0.38, br], [0.2, -0.34, br], [0.21, -0.2, br], [0.18, 0.0, br], [0.19, 0.02, GOLD], [0.19, 0.07, GOLD], [0.165, 0.09, br],
		[0.14, 0.42, br], [0.17, 0.44, GOLD], [0.20, 0.52, GOLD], [0.20, 0.58, GOLD], [0.12, 0.6, GOLD], [0.1, 0.5, Color("#1a1210")], [0.0, 0.45, Color("#1a1210")]], 16)
	k.pop()
	for s in [-1.0, 1.0]:
		k.tube([Vector3(0.44, 0.14, s * 0.1), Vector3(0.34, 0.26, s * 0.14), Vector3(0.2, 0.30, s * 0.12)], 0.035, 0.008, GOLD, 6)
		k.ball(Vector3(0.48, 0.15, s * 0.09), Vector3.ONE * 0.035, Color(1.0, 0.3, 0.12, 0.3), 7)
