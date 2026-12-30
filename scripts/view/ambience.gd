extends Node3D
## Trời và gió của từng vùng: chim, khói bếp, lá rụng, tuyết, đom đóm, sương, tàn lửa.
## Chỉ xếp chỗ một lần lúc dựng cảnh; sau đó shader tự chạy theo TIME nên CPU không tốn gì.
## Mọi thứ nằm ở chỗ trống hoặc rất nhỏ: không được che đường quái đi, không được giống đạn hay quái.

const Kit = preload("res://scripts/view/mesh_kit.gd")
const MoteShader = preload("res://shaders/mote.gdshader")
const BirdShader = preload("res://shaders/bird.gdshader")
const RainShader = preload("res://shaders/rain.gdshader")
const SplashShader = preload("res://shaders/splash.gdshader")
const PuddleShader = preload("res://shaders/puddle.gdshader")

## Bóng mây trên mặt đất đậm cỡ nào theo vùng (núi lửa và ban đêm thì không có).
const CLOUD := [0.26, 0.24, 0.17, 0.22, 0.0, 0.14]

var view
## Bộ ngẫu nhiên riêng, để cây cối của màn vẫn nằm y chỗ cũ.
var rng := RandomNumberGenerator.new()


static func cloud(map: Dictionary) -> float:
	return 0.0 if map.night else CLOUD[map.theme]


## trees: gốc các cây có lá đang hiện trong khung hình; huts: gốc các mái nhà tranh.
func setup(v, trees: Array, huts: Array) -> void:
	view = v
	rng.seed = 977 + view.level
	var th: int = view.map.theme
	var night: bool = view.map.night
	if not view.map.storm:
		_smoke(huts, night)
	if view.map.fog:
		_banks(night)
	if view.map.storm:   # mưa thì chim, đom đóm, lá bay đều nghỉ
		_storm()
		return
	match th:
		0, 1:
			if night:
				_fireflies(40, 26.0, 1.0)
			else:
				_leaves(trees, th)
				_flock(7 if th == 0 else 4)
		2:
			_snow(night)
			if not night:
				_soar(2, Color("#6b4a30"), Color("#e9dcc2"), 0.95, 2.6, 0.22, 3.2)
		3:
			_mist()
			_fireflies(16, 30.0, 0.7)
			if not night:
				_soar(4, Color("#23232b"), Color("#2e2e3a"), 0.55, 1.9, -0.5, 7.5)
		4:
			_embers()
		5:
			_mist()
			_fireflies(34, 26.0, 1.0 if night else 0.75)
			if not night:
				_leaves(trees, th)


# ---------------------------------------------------------------- mưa giông

## Hạt mưa rơi xiên, giọt vỡ trên mặt đất, vũng nước đọng ven đường. Đều là vài tấm mỏng do shader dời chỗ, gần như không tốn gì.
func _storm() -> void:
	var xs := []
	for i in (190 if view.lite else 330):
		xs.append([_anywhere(0.0), rng.randf_range(0.7, 1.2), Color(0.70, 0.80, 0.98, rng.randf_range(0.16, 0.34))])
	var q := QuadMesh.new()
	q.size = Vector2(1.0, 1.0)
	_layer(q, RainShader, xs, {})
	xs = []
	for i in (70 if view.lite else 130):
		var p := Vector2(rng.randf_range(-60, 1020), rng.randf_range(-60, 700))
		xs.append([view.at(p, 0.05), rng.randf_range(0.10, 0.17), Color(0.80, 0.88, 1.0, 0.5)])
	var flat := PlaneMesh.new()
	flat.size = Vector2.ONE * 2.0
	_layer(flat, SplashShader, xs, {})
	_puddles()


## Vũng nước nằm chỗ bằng, sát mép đường, không nằm trong sông hồ hay dưới ô xây.
func _puddles() -> void:
	var xs := []
	for i in 900:
		if xs.size() >= 16:
			break
		var p := Vector2(rng.randf_range(30, 930), rng.randf_range(20, 620))
		var near: float = view.path_near(p)
		if near > 62.0 or view._slot_near(p) < 44.0 or view._water_near(p) < 40.0 or xs.any(func(q): return q[3].distance_to(p) < 74.0):
			continue
		var y: float = view.ground(p)
		if range(6).any(func(k): return absf(view.ground(p + Vector2.from_angle(k * TAU / 6.0) * 20.0) - y) > 1.6):
			continue
		xs.append([view.at(p, 0.0), rng.randf_range(0.42, 0.72), Color.WHITE, p])
	if xs.is_empty():
		return
	var m := PlaneMesh.new()
	m.size = Vector2.ONE * 2.0
	m.subdivide_width = 5
	m.subdivide_depth = 5
	var mi := _layer(m, PuddleShader, xs, {"height_map": view._bakes[view.level].ht, "center": view.CENTER})
	mi.material_override.render_priority = -112   # dưới hố đất, bóng tròn


# ---------------------------------------------------------------- hạt trôi

## xs: [[chỗ sinh, cỡ, màu], ...]
func _motes(xs: Array, params: Dictionary) -> void:
	if xs.is_empty():
		return
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 2.0
	_layer(q, MoteShader, xs, params)


func _layer(mesh: Mesh, sh: Shader, xs: Array, params: Dictionary) -> MultiMeshInstance3D:
	var m := ShaderMaterial.new()
	m.shader = sh
	for k in params:
		m.set_shader_parameter(k, params[k])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, xs[i][0]))
		mm.set_instance_color(i, xs[i][2])
		mm.set_instance_custom_data(i, Color((i + rng.randf()) / xs.size(), rng.randf_range(0.85, 1.15), xs[i][1], rng.randf()))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-20, -1, -16), Vector3(40, 9, 32))   # shader dời đỉnh đi nên phải báo khung bao
	add_child(mi)
	return mi


## Khói bếp bốc từ nóc nhà, dạt theo gió.
func _smoke(huts: Array, night: bool) -> void:
	var col := Color(0.50, 0.55, 0.70, 0.30) if night else Color(0.95, 0.94, 0.91, 0.42)
	# mỗi nhà một lớp: các cụm khói của một nhà phải cách đều nhau thì làn khói mới liền
	for h in huts:
		# đường quái đi ngay phía trên (trên màn hình) thì khói tan sớm, khỏi che quái
		var tall := 1.7
		var top: Vector3 = h + Vector3(1.0, 0.0, -2.2)
		if view.path_near(Vector2(top.x, top.z) / view.PX + view.CENTER) < 48.0:
			tall = 0.8
		var xs := []
		for i in 9:
			xs.append([h + Vector3(0.2, 1.28, 0.0), rng.randf_range(0.11, 0.15), col])
		_motes(xs, {"life": 6.5 if tall > 1.0 else 4.5, "travel": Vector3(0.45 * tall, tall, -0.1 * tall), "sway": 0.06, "sway_w": 0.9, "grow": 2.1, "soft": 0.75})


## Lá rời khỏi cành rồi chao xuống ngay quanh gốc, nên không bay ra giữa đường.
func _leaves(trees: Array, th: int) -> void:
	var cols: Array = [[Color("#d9a63a"), Color("#c9c04e"), Color("#d8843a")], [Color("#c7cf62"), Color("#dcc65a"), Color("#a9bf5c")], [Color("#8aa052"), Color("#b58a4a"), Color("#6f8f4c")]][mini(th, 2)]
	var xs := []
	for i in mini(trees.size(), 26 if th == 0 else 40):
		var p: Vector3 = trees[rng.randi() % trees.size()]
		xs.append([p + Vector3(rng.randf_range(-0.4, 0.2), 1.5, rng.randf_range(0.1, 0.5)), rng.randf_range(0.065, 0.09), Color(cols[i % 3], 0.95)])
	_motes(xs, {"life": 6.0, "travel": Vector3(0.7, -1.45, 0.25), "roam": 0.5, "sway": 0.16, "sway_w": 1.8, "pose": 1})


func _anywhere(y: float) -> Vector3:
	return Vector3(rng.randf_range(-14.0, 13.0), y, rng.randf_range(-11.0, 10.0))


func _snow(night: bool) -> void:
	var xs := []
	var col := Color(0.72, 0.80, 1.0, 0.75) if night else Color(1.0, 1.0, 1.0, 0.85)
	for i in 130:
		xs.append([_anywhere(5.0), rng.randf_range(0.035, 0.07), col])
	_motes(xs, {"life": 7.0, "travel": Vector3(1.4, -5.0, 0.5), "roam": 3.0, "sway": 0.14, "sway_w": 1.2, "soft": 0.5})


## Đom đóm bay quẩn trong bụi, cách đường ít nhất `away`.
func _fireflies(n: int, away: float, strong: float) -> void:
	var xs := []
	for i in 600:
		if xs.size() >= n:
			break
		var p := Vector2(rng.randf_range(20, 940), rng.randf_range(10, 630))
		if view.path_near(p) > 36.0 + away and view._slot_near(p) > 50.0:
			xs.append([view.at(p, rng.randf_range(0.3, 0.9)), rng.randf_range(0.11, 0.16), Color(1.25, 1.35, 0.55, strong)])
	_motes(xs, {"life": 14.0, "sway": 0.45, "sway_w": 0.6, "blink": 1.0, "soft": 1.0, "roam": 0.6})


## Sương là là trên mặt đầm.
func _mist() -> void:
	var xs := []
	for w in view.map.water:
		for i in 4:
			var p: Vector2 = w[0].lerp(w[1], (i + 0.5) / 4.0) + Vector2(rng.randf_range(-8, 8), rng.randf_range(-0.4, 0.4) * w[2])
			if view.path_near(p) > 52.0:
				xs.append([view.flat(p, 0.12), rng.randf_range(0.5, 0.85), Color(0.86, 0.92, 0.88, 0.17)])
	_motes(xs, {"life": 13.0, "travel": Vector3(0.7, 0.1, 0.0), "grow": 0.35, "soft": 1.0, "pose": 2, "sway": 0.1, "sway_w": 0.3})


## Màn sương mù: mấy dải sương lớn trôi ngang rất chậm, nhạt để vẫn thấy quái.
func _banks(night: bool) -> void:
	var xs := []
	var col := Color(0.50, 0.58, 0.78, 0.11) if night else Color(0.80, 0.90, 0.92, 0.13)
	for i in 16:
		xs.append([Vector3(rng.randf_range(-14.0, 11.0), rng.randf_range(0.5, 1.4), -8.5 + 17.0 * (i + rng.randf()) / 16.0), rng.randf_range(1.9, 3.0), col])
	_motes(xs, {"life": 26.0, "travel": Vector3(4.0, 0.1, 0.0), "grow": 0.25, "soft": 1.0, "pose": 2, "sway": 0.2, "sway_w": 0.2})


## Tàn lửa bốc lên từ hồ dung nham, tro xám rơi lất phất khắp nơi.
func _embers() -> void:
	var xs := []
	for i in 54:
		var w: Array = view.map.water[i % view.map.water.size()]
		var p: Vector2 = w[0].lerp(w[1], rng.randf()) + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, w[2] * 0.8)
		xs.append([view.flat(p, -0.1), rng.randf_range(0.04, 0.065), Color(1.4, rng.randf_range(0.7, 1.0), 0.25, 1.0)])
	_motes(xs, {"life": 3.6, "travel": Vector3(0.5, 2.1, -0.1), "sway": 0.16, "sway_w": 2.3, "grow": -0.5, "soft": 0.7, "roam": 0.5})
	xs = []
	for i in 80:
		xs.append([_anywhere(4.6), rng.randf_range(0.03, 0.05), Color(0.62, 0.57, 0.56, 0.7)])
	_motes(xs, {"life": 9.0, "travel": Vector3(1.8, -4.6, 0.4), "roam": 3.0, "sway": 0.22, "sway_w": 1.1, "pose": 1})


# ---------------------------------------------------------------- chim

## Sải cánh khoảng 1 đơn vị, nhìn về +z. neck: cổ dài và chân duỗi sau như cò.
func _bird_mesh(body: Color, wing: Color, tip: Color, neck: bool) -> ArrayMesh:
	var k := Kit.new(1)
	k.ball(Vector3(0, 0, 0), Vector3(0.05, 0.05, 0.16), body, 6)
	if neck:
		k.rod(Vector3(0, 0.02, 0.12), Vector3(0, 0.05, 0.30), 0.028, 0.022, body, 5)
		k.rod(Vector3(0, 0.05, 0.30), Vector3(0, 0.04, 0.42), 0.018, 0.0, Color("#e8a03a"), 4)
		k.rod(Vector3(0, 0, -0.14), Vector3(0, -0.01, -0.38), 0.014, 0.010, Color("#3a3a3a"), 4)
	else:
		k.ball(Vector3(0, 0.03, 0.17), Vector3(0.04, 0.04, 0.06), tip, 5)
		k.tri(Vector3(0, 0.01, -0.08), Vector3(-0.08, 0.0, -0.32), Vector3(0.08, 0.0, -0.32), tip, Vector3(0, -1, 0))
	for s in [-1.0, 1.0]:
		var under := Vector3(0, -1, 0)
		k.quad(Vector3(s * 0.02, 0.03, 0.09), Vector3(s * 0.26, 0.03, 0.13), Vector3(s * 0.26, 0.03, -0.07), Vector3(s * 0.02, 0.03, -0.10), wing, under)
		k.quad(Vector3(s * 0.26, 0.03, 0.13), Vector3(s * 0.52, 0.03, 0.00), Vector3(s * 0.50, 0.03, -0.10), Vector3(s * 0.26, 0.03, -0.07), tip if neck else wing.darkened(0.35), under)
	return k.mesh(null)


func _birds(mesh: Mesh, xs: Array, params: Dictionary) -> void:
	var mi := _layer(mesh, BirdShader, xs, params)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON   # bóng lướt trên đất cho biết chim ở tít trên cao


## Đàn cò trắng xếp hình mũi tên, lâu lâu bay ngang một lượt.
func _flock(n: int) -> void:
	var xs := []
	for i in n:
		var side := 1.0 if i % 2 else -1.0
		var row := (i + 1) / 2
		xs.append([Vector3(side * row * 0.62 + rng.randf_range(-0.1, 0.1), rng.randf_range(-0.15, 0.15), -row * 0.55 + rng.randf_range(-0.12, 0.12)), rng.randf_range(0.80, 0.92), Color.WHITE])
	_birds(_bird_mesh(Color("#fbfaf3"), Color("#ffffff"), Color("#eef0ee"), true), xs,
		{"center": Vector3(0, 4.6, 0), "period": 46.0, "cross_t": 16.0, "start": rng.randf(), "flap": 6.5})


## Vài con lượn vòng trên góc trống nhất của bản đồ, xa mọi ngả đường để khỏi lẫn với quái Dơi.
func _soar(n: int, body: Color, tip: Color, size: float, r: float, turn: float, flap: float) -> void:
	var alt := 4.2
	var best := Vector2(480, 60)
	var most := -INF
	for x in range(160, 820, 40):
		for y in range(60, 560, 40):
			var p := Vector2(x, y)
			if (y < 110 and (x < 380 or x > 820)) or (y > 470 and x < 440):
				continue   # chỗ của bảng số và hàng nút
			var d: float = minf(view.path_near(p), 190.0) - p.distance_to(Vector2(480, 320)) * 0.05
			if d > most:
				most = d
				best = p
	# chim ở trên cao nên trên màn hình bị đẩy lên phía trên; lùi tâm xuống để nó hiện đúng chỗ trống
	var c: Vector3 = view.flat(best, alt) + Vector3(0, 0, alt / tan(deg_to_rad(view.PITCH)))
	var xs := []
	for i in n:
		xs.append([Vector3(0, i * 0.35, 0), size * rng.randf_range(0.9, 1.1), Color.WHITE])
	_birds(_bird_mesh(body, body.lightened(0.08), tip, false), xs, {"circle": r, "center": c, "turn": turn, "flap": flap})
