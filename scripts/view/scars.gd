extends Node3D
## Dấu vết của mưa thiên thạch: miệng hố còn đỏ than, cỏ cháy trụi, cây gần thì cháy đen, cây xa hơn thì đổ ngả ra ngoài.
## Một lúc sau hố lành, cây cỏ mọc lại. Chỉ là hình, không đụng tới luật chơi.

const V = preload("res://scripts/view/view3d.gd")

## Bán kính (đơn vị bản đồ): miệng hố, cây cháy đen, cây đổ.
const PIT := 21.0
const CHAR := 38.0
const FELL := 76.0
const MAX_PITS := 16
## Hố của đạn đá, đá núi lửa: cùng lúc tối đa chừng này cái, coi như đã nguội sẵn chừng này giây.
const MAX_QUICK := 7
const QUICK := 3.5
## Hố nguội sau chừng này giây, bắt đầu lành, lành xong; cỏ mọc lại lúc giữa chừng.
const COOL := 9.0
const HEAL := 17.0
const HEALED := 22.0
## Cây đổ mất chừng này giây, nằm tới LIE, lún xong thì mọc lại trong GROW giây.
const DROP := 0.8
const LIE := 13.0
const SINK := 2.0
const GROW := 5.0
const BURN := 7.0

var view
var logs: Array = []       # cây đang đổ hoặc đang mọc lại
var _pits: Array = []
var _grass: Array = []     # cỏ đang trụi: {plot, i, t}
var _mm: MultiMesh
var _clods: MultiMesh
var _rng := RandomNumberGenerator.new()
static var _bare := {}     # mô hình cây → bản chỉ còn thân cành


func setup(v) -> void:
	view = v
	_mm = _batch(PlaneMesh.new(), true)
	_mm.mesh.size = Vector2.ONE * 2.0
	_mm.mesh.subdivide_width = 13
	_mm.mesh.subdivide_depth = 13
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/crater.gdshader")
	mat.set_shader_parameter("height_map", view._bakes[view.level].ht)
	mat.set_shader_parameter("center", V.CENTER)
	mat.render_priority = -110   # dưới bóng tròn, khói, vòng tầm bắn
	_mm.mesh.material = mat
	_clods = _batch(V.model("clods", _lumps, 0.0, 5), false)


func _batch(m: Mesh, custom: bool) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = custom
	mm.mesh = m
	mm.instance_count = MAX_PITS
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.custom_aabb = AABB(Vector3(-40, -4, -40), Vector3(80, 20, 80))
	if custom:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mm


## Đất đá văng quanh miệng hố (bán kính 1) và viên thiên thạch nằm giữa.
static func _lumps(k) -> void:
	for i in 13:
		var a: float = TAU * i / 13.0 + k.rnd(-0.2, 0.2)
		var far: float = k.rnd(0.92, 1.45)
		var s: float = k.rnd(0.06, 0.15) * (1.25 - 0.35 * far)
		k.ball(Vector3(cos(a) * far, s * 0.4, sin(a) * far), Vector3(s * k.rnd(0.9, 1.4), s * 0.8, s), k.jit(Color("#4a3526"), 0.16), 6, 0.35, Color("#6b4e36"), true)
	k.ball(Vector3(0.05, 0.02, -0.04), Vector3(0.24, 0.17, 0.21), Color("#2a2322"), 8, 0.35, Color("#443735"), true)
	k.ball(Vector3(-0.17, 0.0, 0.12), Vector3(0.10, 0.08, 0.09), Color("#2a2322"), 6, 0.3, Color("#443735"), true)


## Trả mọi cây cỏ về chỗ cũ, xoá hết hố.
func clear() -> void:
	for q in logs:
		_show(q.plot, q.i, true)
		q.n.queue_free()
	for q in _grass:
		_show(q.plot, q.i, true)
	if not logs.is_empty() or not _grass.is_empty():
		view.rev += 1
	logs.clear()
	_grass.clear()
	_pits.clear()
	if _mm != null:
		_mm.visible_instance_count = 0
		_clods.visible_instance_count = 0


## Một tảng rơi xuống p. big: 1 là tảng chính.
## wild = false: đạn đá, đá núi lửa. Hố nhỏ, mau lành, không đụng tới cây cỏ, nên bắn liên tục cũng không nặng máy.
func hit(p: Vector2, big: float, wild := true) -> void:
	if _mm == null or view._water_near(p) < 6.0:
		return
	var r := PIT * big
	var flat: bool = view._slot_near(p) < 36.0 or view.map.bridges.any(func(b): return absf(p.x - b.x) < 60.0 and absf(p.y - b.y) < 50.0)   # chỗ lát đá, ván cầu thì chỉ cháy xém
	if not wild:   # rơi chồng lên hố còn mới thì thôi
		if flat or _pits.any(func(q): return q.t < HEAL and q.p.distance_to(p) < q.r * 0.8):
			return
		while _pits.reduce(func(n, q): return n + int(q.quick), 0) >= MAX_QUICK:
			_pits.remove_at(_pits.find_custom(func(q): return q.quick))
	if _pits.size() >= MAX_PITS:
		_pits.remove_at(maxi(0, _pits.find_custom(func(q): return q.quick)))
	_pits.append({"quick": not wild, "p": p, "r": r, "t": 0.0 if wild else QUICK, "seed": _rng.randf(), "deep": 0.0 if flat else 1.0, "yaw": _rng.randf() * TAU})
	if not wild:
		return
	var gone := false
	for plot in view.plots:
		var at: PackedVector2Array = plot.at
		var reach: float = (r * 1.25 if plot.low else FELL * big)
		for i in at.size():
			var d := at[i].distance_to(p)
			if d > reach or plot.off.has(i):
				continue
			gone = true
			_show(plot, i, false)
			if plot.low:
				_grass.append({"plot": plot, "i": i, "t": _rng.randf_range(HEAL - 2.0, HEALED + 2.0)})
			else:
				_fell(plot, i, p, d, big)
	if gone:
		view.rev += 1   # nền vẽ sẵn phải chụp lại


## Ẩn hoặc hiện lại một cây trong cả đám.
func _show(plot: Dictionary, i: int, yes: bool) -> void:
	var x: Transform3D
	if yes:
		x = plot.off[i]
		plot.off.erase(i)
	else:
		x = plot.mm.get_instance_transform(i)
		plot.off[i] = x
		x = Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), x.origin)
	plot.mm.set_instance_transform(i, x)
	if plot.sm != null:
		plot.sm.set_instance_transform(i, x)
		view.blobs.lift(plot.at[i], yes)


func _fell(plot: Dictionary, i: int, from: Vector2, d: float, big: float) -> void:
	var x: Transform3D = plot.off[i]
	var p: Vector2 = plot.at[i]
	var way := (p - from).normalized() if d > 1.0 else Vector2.from_angle(_rng.randf() * TAU)
	way = way.rotated(_rng.randf_range(-0.35, 0.35))
	var box: AABB = plot.mm.mesh.get_aabb()
	var s := x.basis.get_scale()
	var tall := box.end.y * s.y
	var burnt := d < CHAR * big
	var n := MeshInstance3D.new()
	n.mesh = _trunk(plot.mm.mesh) if burnt else plot.mm.mesh
	n.transform = x
	n.set_instance_shader_parameter("tint", Color(0.16, 0.13, 0.12) if burnt else Color(0.55, 0.48, 0.42))
	if not burnt and n.mesh.get_surface_count() > 1:
		n.set_surface_override_material(1, V.scorched())
	add_child(n)
	var tip := p + way * tall * 0.75 / V.PX
	# ngọn sẽ gác lên trụ, lên đường hay xuống nước thì cứ đứng đó mà cháy
	var stands: bool = tall < 0.7 or view._slot_near(tip) < 40.0 or view.path_near(tip) < 24.0 or view._water_near(tip) < 4.0
	var lie := atan2(tall * 0.75, maxf(view.ground(tip), -0.12) - x.origin.y + box.size.x * s.x * (0.08 if burnt else 0.24))
	logs.append({"n": n, "plot": plot, "i": i, "x": x, "p": p, "way": way, "tall": tall, "t": -d * 0.002, "lie": 0.10 if stands else clampf(lie, 0.9, 1.75),
		"drop": DROP * _rng.randf_range(0.85, 1.25), "stands": stands, "end": LIE + _rng.randf_range(-1.5, 2.5), "thud": stands, "grow": false, "burnt": burnt})


## Cây bị cháy trụi lá: chỉ lấy phần thân cành của mô hình.
static func _trunk(m: Mesh) -> Mesh:
	if m.get_surface_count() < 2:
		return m
	if not _bare.has(m):
		var b := ArrayMesh.new()
		b.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m.surface_get_arrays(0))
		b.surface_set_material(0, m.surface_get_material(0))
		_bare[m] = b
	return _bare[m]


## stage.gd gọi mỗi khung hình; dt: giờ trong trận.
func follow(fx, dt: float) -> void:
	if dt <= 0.0 or _mm == null:
		return
	_tick_pits(fx, dt)
	for j in range(_grass.size() - 1, -1, -1):
		var q: Dictionary = _grass[j]
		q.t -= dt
		if q.t <= 0.0:
			_show(q.plot, q.i, true)
			_grass.remove_at(j)
			if _grass.is_empty():
				view.rev += 1
	for j in range(logs.size() - 1, -1, -1):
		if _tick_log(fx, logs[j], dt):
			logs[j].n.queue_free()
			logs.remove_at(j)


func _tick_pits(fx, dt: float) -> void:
	_pits = _pits.filter(func(q): return q.t < HEALED)
	_mm.visible_instance_count = _pits.size()
	_clods.visible_instance_count = _pits.size()
	for i in _pits.size():
		var q: Dictionary = _pits[i]
		q.t += dt
		var well := smoothstep(HEAL, HEALED, q.t)
		var m: float = q.r * V.PX / 0.46
		var o: Vector3 = view.at(q.p, 0.015)
		_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(m, 1.0, m)), o))
		var heat := pow(clampf(1.0 - q.t / COOL, 0.0, 1.0), 1.4)
		_mm.set_instance_custom_data(i, Color(q.seed, heat, 1.0 - well, q.deep * (1.0 - 0.6 * well)))
		var s: float = q.r * V.PX * q.deep
		_clods.set_instance_transform(i, Transform3D(Basis(Vector3.UP, q.yaw).scaled(Vector3.ONE * maxf(s, 0.0001)), o - Vector3(0, s * (0.05 + 0.5 * well), 0)))
		if fx.rng.randf() < dt * 7.0 * heat + dt * 1.2 * (1.0 - smoothstep(COOL, HEAL, q.t)):
			var a: Vector2 = Vector2.from_angle(fx.rng.randf() * TAU) * q.r * 0.6 * sqrt(fx.rng.randf())
			fx.char_smoke(view.at(q.p + a, 0.06))


## Trả về true là cây đã mọc xong, hình tạm bỏ được.
func _tick_log(fx, q: Dictionary, dt: float) -> bool:
	q.t += dt
	var x: Transform3D = q.x
	var n: MeshInstance3D = q.n
	if q.grow:
		var k: float = clampf(q.t / GROW, 0.0, 1.0)
		var s := maxf(0.02, 1.0 - pow(1.0 - k, 3.0) + 0.06 * sin(k * PI) * k)
		n.transform = Transform3D(x.basis.scaled(Vector3(lerpf(0.55, 1.0, k) * s, s, lerpf(0.55, 1.0, k) * s)), x.origin)
		if k >= 1.0:
			_show(q.plot, q.i, true)
			view.rev += 1
			return true
		return false
	var f: float = clampf(q.t / q.drop, 0.0, 1.0)
	var a: float = q.lie * f * f
	if q.t > q.drop:   # nảy lên một cái rồi nằm im
		var z: float = q.t - q.drop
		a -= 0.09 * absf(sin(z * 9.0)) * exp(-z * 5.0) * float(not q.stands)
		if not q.thud:
			q.thud = true
			for i in 3:
				fx.thump(q.p + q.way * q.tall * (0.35 + 0.25 * i) / V.PX, 1.3)
	var sunk: float = clampf((q.t - q.end) / SINK, 0.0, 1.0)
	n.transform = Transform3D(Basis(Vector3(q.way.y, 0.0, -q.way.x), a) * x.basis, x.origin - Vector3(0, sunk * (q.tall * 1.1 if q.stands else 0.75), 0))
	if q.t < BURN and fx.rng.randf() < dt * (16.0 if q.burnt else 7.0) * (1.0 - q.t / BURN):
		var up := Basis(Vector3(q.way.y, 0.0, -q.way.x), a) * Vector3(0, q.tall * fx.rng.randf_range(0.1, 0.8), 0)
		var at: Vector3 = x.origin + up
		fx.char_smoke(at)
		fx._put("glow", true, at, Vector3(0, fx.rng.randf_range(0.5, 1.1), 0), fx.rng.randf_range(0.12, 0.24), 0.45, Color("#ff9a2a") if fx.rng.randf() < 0.6 else Color("#ffd060"), 0.0, -0.4, 0.0)
	if sunk >= 1.0:
		q.grow = true
		q.t = 0.0
		n.mesh = q.plot.mm.mesh
		n.set_instance_shader_parameter("tint", Color.WHITE)
		if n.mesh.get_surface_count() > 1:
			n.set_surface_override_material(1, null)
	return false
