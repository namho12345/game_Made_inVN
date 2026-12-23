extends Node3D
## Hiệu ứng 3D: khói, bụi, mảnh vụn, đốm sáng, sét, vệt chém. Vòng tròn và vết cháy trên đất do shader địa hình vẽ.
## Các hàm nhận toạ độ logic (Vector2) và độ cao tính bằng mét.

const V = preload("res://scripts/view/view3d.gd")

const MAX := 420

var game
var parts: Array = []
## Vòng loang trên đất: {p, R, life, ttl, col}
var rings: Array = []
var texts: Array = []
var scorches: Array = []
var _soft: MultiMesh
var _glow: MultiMesh
var _chip: MultiMesh
var _bolts: Array = []
var _slashes: Array = []
## Vệt lướt: {a, b, life, ttl, col}
var _dashes: Array = []
var _streak: ImmediateMesh
var _light: OmniLight3D


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_soft = _layer("res://shaders/puff.gdshader")
	_glow = _layer("res://shaders/glow.gdshader")
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE
	_chip = _multi(bm, load("res://shaders/chip.gdshader"))
	_streak = ImmediateMesh.new()
	var mi := MeshInstance3D.new()
	mi.mesh = _streak
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/streak.gdshader")
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-40, -5, -40), Vector3(80, 40, 80))
	add_child(mi)
	_light = OmniLight3D.new()
	_light.omni_range = 5.0
	_light.light_cull_mask = 1
	_light.light_color = Color("#ffb060")
	_light.light_energy = 0.0
	add_child(_light)


func _layer(shader: String) -> MultiMesh:
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 2.0
	return _multi(q, load(shader))


func _multi(mesh: Mesh, sh: Shader) -> MultiMesh:
	var m := ShaderMaterial.new()
	m.shader = sh
	mesh.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = MAX
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-40, -5, -40), Vector3(80, 40, 80))
	add_child(mi)
	return mm


func clear() -> void:
	for a in [parts, rings, texts, scorches, _bolts, _slashes, _dashes]:
		a.clear()


## k: "soft" khói · "glow" sáng · "chip" mảnh vụn. r và v tính bằng mét.
func _add(k: String, p: Vector3, v: Vector3, r: float, ttl: float, col: Color, g := 0.0, grow := 0.6) -> void:
	if parts.size() < 700:
		parts.append({"k": k, "p": p, "v": v, "r": r, "life": ttl, "ttl": ttl, "col": col, "g": g, "grow": grow, "a": randf() * TAU})


func _dir() -> Vector3:
	return Vector3(randf_range(-1, 1), randf_range(-0.2, 1), randf_range(-1, 1)).normalized()


func burst(p: Vector2, col: Color, n: int, spd := 90.0, up := 0.4) -> void:
	var o: Vector3 = game.view.at(p, up)
	for i in n:
		_add("chip", o, _dir() * randf_range(0.25, 1.0) * spd * 0.026, randf_range(0.04, 0.085), randf_range(0.35, 0.7), col, 6.0)


func dust(p: Vector2, n: int, spread := 16.0) -> void:
	for i in n:
		var d := Vector2.from_angle(randf() * TAU) * randf_range(0.3, 1.0)
		_add("soft", game.view.at(p + d * spread, 0.08), Vector3(d.x * 0.7, randf_range(0.2, 0.7), d.y * 0.7), randf_range(0.12, 0.26), randf_range(0.4, 0.75), Color(0.83, 0.73, 0.56, 0.75))


func trail(p: Vector2, up: float, col: Color) -> void:
	_add("glow", game.view.at(p, up), Vector3.ZERO, 0.20, 0.28, col, 0.0, -0.7)


func smoke(p: Vector2, size := 1.0, up := 0.2) -> void:
	var o: Vector3 = game.view.at(p, up)
	for i in 7:
		_add("soft", o + _dir() * 0.15 * size, Vector3(randf_range(-0.4, 0.4), randf_range(0.5, 1.1), randf_range(-0.4, 0.4)), randf_range(0.14, 0.26) * size, randf_range(0.45, 0.8), Color(0.93, 0.92, 0.89, 0.85))


func meteor_trail(p: Vector3, size: float) -> void:
	var cols := [Color("#ff9a2a"), Color("#ffd060"), Color("#ff5a1a")]
	_add("glow", p + _dir() * 0.1, _dir() * 0.4, randf_range(0.25, 0.45) * size, 0.35, cols.pick_random(), 0.0, -0.5)
	if randf() < 0.5:
		_add("soft", p, _dir() * 0.3, randf_range(0.16, 0.3) * size, 0.7, Color(0.28, 0.24, 0.23, 0.6))


## Miệng núi lửa phụt khói lửa.
func crater(p: Vector2, up: float) -> void:
	var o: Vector3 = game.view.at(p, up)
	for i in 34:
		var d := _dir()
		_add("glow", o, Vector3(d.x * 1.6, randf_range(2.5, 6.0), d.z * 1.6), randf_range(0.3, 0.7), randf_range(0.6, 1.3), Color("#ff8a2a") if i % 2 else Color("#ffd060"), 5.0, -0.4)
	for i in 22:
		var d := _dir()
		_add("soft", o + d * 0.4, Vector3(d.x * 0.9, randf_range(1.2, 3.2), d.z * 0.9), randf_range(0.6, 1.1), randf_range(1.4, 2.6), Color(0.24, 0.20, 0.20, 0.8), 0.0, 1.2)


func muzzle(p: Vector2, up: float) -> void:
	var o: Vector3 = game.view.at(p, up)
	for i in 5:
		_add("glow", o, _dir() * 1.2, randf_range(0.2, 0.4), 0.16, Color("#ffd070"))
	for i in 9:
		_add("soft", o, _dir() * randf_range(0.3, 1.1), randf_range(0.14, 0.3), randf_range(0.5, 1.0), Color(0.82, 0.8, 0.77, 0.8))


func explosion(p: Vector2, R: float, hot: bool) -> void:
	var o: Vector3 = game.view.at(p, 0.15)
	var m := R * V.PX
	var cols := [Color("#ff7a1a"), Color("#ffb13b"), Color("#5b331a")] if hot else [Color("#6b5033"), Color("#9a7b55"), Color("#8c877c")]
	for i in (22 if hot else 16):
		var d := _dir()
		_add("chip", o, Vector3(d.x * 2.6, absf(d.y) * 5.0 + 1.0, d.z * 2.6), randf_range(0.05, 0.13), randf_range(0.5, 0.9), cols.pick_random(), 11.0)
	for i in 13:
		var a := Vector2.from_angle(TAU * i / 13.0 + randf() * 0.4)
		_add("soft", o + Vector3(a.x, 0, a.y) * m * 0.35, Vector3(a.x * m * 1.5, randf_range(0.3, 1.3), a.y * m * 1.5), randf_range(0.22, 0.42), randf_range(0.55, 1.05),
			Color(0.32, 0.27, 0.25, 0.8) if hot and i % 2 else Color(0.80, 0.71, 0.56, 0.85))
	if hot:
		for i in 14:
			_add("glow", o + _dir() * m * 0.3, _dir() * m * 0.9 + Vector3(0, 0.9, 0), randf_range(0.3, 0.6), randf_range(0.2, 0.45), Color("#ff8a2a") if i % 2 else Color("#ffd060"), 0.0, -0.3)
	_add("glow", o + Vector3(0, 0.2, 0), Vector3.ZERO, m * 1.1, 0.16, Color("#ffe2a0") if hot else Color(0.9, 0.8, 0.6, 0.5), 0.0, 0.5)
	if _light and hot:
		_light.position = o + Vector3(0, 0.9, 0)
		_light.light_energy = 5.0
	ring(p, R, Color("#ffae3b") if hot else Color("#eedcb0"), 0.32)
	scorches.append({"p": p, "R": R * 0.75, "life": 7.0, "a": 0.7 if hot else 0.4})
	if scorches.size() > 6:
		scorches.pop_front()


func ring(p: Vector2, R: float, col: Color, ttl := 0.45) -> void:
	rings.append({"p": p, "R": R, "life": ttl, "ttl": ttl, "col": col})


func text(p: Vector2, s: String, col: Color, up := 0.9) -> void:
	texts.append({"p": p, "s": s, "col": col, "life": 1.1, "up": up})
	if texts.size() > 24:
		texts.pop_front()


## Dấu xác nhận nơi vừa ra lệnh tới.
func mark(p: Vector2) -> void:
	rings.append({"p": p, "R": 20.0, "life": 0.6, "ttl": 0.6, "col": Color("#ffe66a"), "in": true})


## Tia sét gấp khúc giữa hai điểm.
func lightning(a: Vector2, ha: float, b: Vector2, hb: float) -> void:
	var pa: Vector3 = game.view.at(a, ha)
	var pb: Vector3 = game.view.at(b, hb)
	for w in 2:
		var pts := [pa]
		var n := maxi(4, int(pa.distance_to(pb) / 0.3))
		for i in range(1, n):
			pts.append(pa.lerp(pb, float(i) / n) + _dir() * 0.17)
		pts.append(pb)
		_bolts.append({"pts": pts, "life": 0.20, "ttl": 0.20, "w": 0.055 if w == 0 else 0.03})
	for i in 6:
		_add("glow", pb, _dir() * 1.4, randf_range(0.1, 0.24), 0.22, Color("#c9b0ff"))
	_add("glow", pb, Vector3.ZERO, 0.5, 0.18, Color("#b89aff"))


## Vệt đao hình lưỡi liềm trước mặt. yaw: hướng nhìn.
func slash(at: Vector3, yaw: float, r: float, col: Color) -> void:
	_slashes.append({"p": at, "yaw": yaw, "r": r, "life": 0.24, "ttl": 0.24, "col": col, "tilt": randf_range(-0.35, 0.35)})


## Vệt sáng nối hai điểm, cho chiêu Lướt Bóng.
func streak(a: Vector2, b: Vector2, col: Color) -> void:
	_dashes.append({"a": game.view.at(a, 0.4), "b": game.view.at(b, 0.4), "life": 0.3, "ttl": 0.3, "col": col})


func update(dt: float) -> void:
	var keep := []
	for q in parts:
		q.life = q.life - dt
		if q.life <= 0.0:
			continue
		var v: Vector3 = q.v
		v.y -= q.g * dt
		if q.k == "soft":
			v *= 1.0 - minf(1.0, dt * 2.2)
		q.v = v
		q.p = q.p + v * dt
		keep.append(q)
	parts = keep
	for a in [rings, texts, scorches, _bolts, _slashes, _dashes]:
		for i in range(a.size() - 1, -1, -1):
			a[i].life = a[i].life - dt
			if a[i].life <= 0.0:
				a.remove_at(i)
	for q in texts:
		q.up = q.up + dt * 0.75


func _process(delta: float) -> void:
	if _soft == null or game.view == null:
		return
	_light.light_energy = maxf(0.0, _light.light_energy - delta * 22.0)
	var bufs := {"soft": PackedFloat32Array(), "glow": PackedFloat32Array(), "chip": PackedFloat32Array()}
	var num := {"soft": 0, "glow": 0, "chip": 0}
	for q in parts:
		if num[q.k] >= MAX:
			continue
		num[q.k] += 1
		var k: float = q.life / q.ttl
		var c: Color = q.col
		var p: Vector3 = q.p
		var r: float = q.r * (1.0 + (1.0 - k) * q.grow)
		if q.k == "chip":
			var b := Basis.from_euler(Vector3(q.a + q.life * 9.0, q.a * 2.0, q.life * 7.0)).scaled(Vector3.ONE * r * minf(1.0, k * 2.5))
			bufs.chip.append_array([b.x.x, b.y.x, b.z.x, p.x, b.x.y, b.y.y, b.z.y, p.y, b.x.z, b.y.z, b.z.z, p.z, c.r, c.g, c.b, 1.0])
		else:
			var a: float = c.a * (minf(1.0, k * 1.8) if q.k == "soft" else k)
			bufs[q.k].append_array([r, 0.0, 0.0, p.x, 0.0, r, 0.0, p.y, 0.0, 0.0, r, p.z, c.r, c.g, c.b, a])
	_flush(_soft, bufs.soft, num.soft)
	_flush(_glow, bufs.glow, num.glow)
	_flush(_chip, bufs.chip, num.chip)
	_draw_streaks()


func _flush(mm: MultiMesh, buf: PackedFloat32Array, n: int) -> void:
	if n > 0:
		buf.resize(MAX * 16)
		mm.buffer = buf
	mm.visible_instance_count = n


func _draw_streaks() -> void:
	_streak.clear_surfaces()
	var trails: Array = game.stage.trails if game.stage != null and is_instance_valid(game.stage) else []
	if _bolts.is_empty() and _slashes.is_empty() and _dashes.is_empty() and trails.is_empty():
		return
	var eye: Vector3 = game.view.cam.global_basis.z
	_streak.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in _bolts:
		var a: float = b.life / b.ttl
		for i in b.pts.size() - 1:
			_ribbon(b.pts[i], b.pts[i + 1], eye, b.w * 2.6, b.w * 2.6, Color(0.55, 0.35, 1.0, a * 0.45), Color(0.55, 0.35, 1.0, a * 0.45))
			_ribbon(b.pts[i], b.pts[i + 1], eye, b.w, b.w, Color(1, 0.97, 1, a), Color(1, 0.97, 1, a))
	for q in _dashes:
		var a: float = q.life / q.ttl
		_ribbon(q.a, q.b, eye, 0.03 * a, 0.17 * a, Color(q.col, 0.0), Color(q.col, a))
	for tr in trails:
		_ribbon(tr[0], tr[1], eye, tr[2], 0.0, tr[3], Color(tr[3], 0.0))
	for s in _slashes:
		var k: float = 1.0 - s.life / s.ttl
		var bs := Basis(Vector3.UP, s.yaw) * Basis(Vector3.BACK, s.tilt)
		var n := 12
		var head := lerpf(-1.3, 1.3, minf(1.0, k * 1.8))
		for i in n:
			var u0 := float(i) / n
			var u1 := float(i + 1) / n
			var a0 := lerpf(-1.35, head, u0)
			var a1 := lerpf(-1.35, head, u1)
			var fade: float = 1.0 - k
			var c0 := Color(s.col, u0 * fade)
			var c1 := Color(s.col, u1 * fade)
			var o0: Vector3 = s.p + bs * Vector3(-sin(a0), 0, cos(a0)) * s.r
			var o1: Vector3 = s.p + bs * Vector3(-sin(a1), 0, cos(a1)) * s.r
			var i0: Vector3 = s.p + bs * Vector3(-sin(a0), 0, cos(a0)) * s.r * lerpf(1.0, 0.62, u0)
			var i1: Vector3 = s.p + bs * Vector3(-sin(a1), 0, cos(a1)) * s.r * lerpf(1.0, 0.62, u1)
			_tri(o0, o1, i1, c0, c1, Color(c1, 0.0))
			_tri(o0, i1, i0, c0, Color(c1, 0.0), Color(c0, 0.0))
	_streak.surface_end()


func _tri(a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color) -> void:
	_streak.surface_set_color(ca)
	_streak.surface_add_vertex(a)
	_streak.surface_set_color(cb)
	_streak.surface_add_vertex(b)
	_streak.surface_set_color(cc)
	_streak.surface_add_vertex(c)


func _ribbon(a: Vector3, b: Vector3, eye: Vector3, wa: float, wb: float, ca: Color, cb: Color) -> void:
	var s := (b - a).cross(eye).normalized()
	_tri(a - s * wa, a + s * wa, b + s * wb, ca, ca, cb)
	_tri(a - s * wa, b + s * wb, b - s * wb, ca, cb, cb)
