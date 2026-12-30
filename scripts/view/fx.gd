extends Node3D
## Hiệu ứng 3D: khói, bụi, mảnh vụn, đốm sáng, sét, vệt chém. Vòng tròn và vết cháy trên đất do shader địa hình vẽ.
## Các hàm nhận toạ độ logic (Vector2) và độ cao tính bằng mét.

const V = preload("res://scripts/view/view3d.gd")

## Mỗi lớp hạt có MAX chỗ cho khói nổ, mảnh vụn... và DECO chỗ riêng cho thứ trang trí (bụi chân, tia lửa nhỏ):
## trận đông tới đâu thì bụi chân cũng không chiếm được chỗ của khói nổ.
const MAX := 420
const DECO := 96
## Tên cắm trên đất: số mũi nhiều nhất, giây đứng yên, giây lún dần.
const STUCK := 48
const STUCK_HOLD := 4.0
const STUCK_SINK := 0.9


## Một lớp hạt. Mỗi hạt ghi vào MultiMesh đúng một lần lúc sinh, đường bay do shader tính (particle.gdshaderinc),
## nên số hạt đang sống không làm tốn thêm thời gian mỗi khung.
class Layer:
	var mm: MultiMesh
	var mat: ShaderMaterial
	var die := PackedFloat32Array()      # giờ tắt của hạt ở từng chỗ
	var head := PackedInt32Array([0, 0]) # chỗ sẽ thử trước: [trang trí, chính]
	var full := PackedFloat32Array([0.0, 0.0])   # đang chật thì giờ sớm nhất có chỗ trống
	var last := 0.0   # giờ hạt cuối cùng tắt
	var top := 0      # số chỗ đã dùng tới

	## Tìm chỗ trống, -1 là đã chật. Vùng trang trí nằm trước nên luôn vẽ dưới khói chính.
	func take(deco: bool, now: float, ttl: float) -> int:
		var w := 0 if deco else 1
		if full[w] > now:
			return -1
		var lo := 0 if deco else DECO
		var n := DECO if deco else MAX
		var h := head[w]
		var soon := INF
		for i in n:
			var s := lo + (h + i) % n
			var d := die[s]
			if d <= now:
				die[s] = now + ttl
				head[w] = (h + i + 1) % n
				last = maxf(last, now + ttl)
				if s >= top:
					top = s + 1
					mm.visible_instance_count = top
				return s
			soon = minf(soon, d)
		full[w] = soon
		return -1

	func reset() -> void:
		die.fill(0.0)
		head.fill(0)
		full.fill(0.0)
		last = 0.0
		top = 0
		mm.visible_instance_count = 0

var game
## Bộ số ngẫu nhiên riêng của phần hình: thêm bớt hiệu ứng không được làm đổi diễn biến ván chơi.
var rng := RandomNumberGenerator.new()
## Giờ của lớp hiệu ứng, chỉ chạy trong update() nên tạm dừng thì hạt đứng yên.
var _now := 0.0
var _sent := -1.0
## Vòng loang trên đất: {p, R, life, ttl, col}
var rings: Array = []
var texts: Array = []
var scorches: Array = []
## Tên lớp → Layer. Rỗng khi chạy không màn hình: mọi hiệu ứng hạt đều bỏ qua.
var _layers := {}
## Tên cắm đất: ô → {x, dir, life}; ô cũ nhất bị thay trước.
var _stuck := {}
var _stuck_i := 0
var _stuck_mm: MultiMesh
var _bolts: Array = []
var _slashes: Array = []
## Vệt lướt: {a, b, life, ttl, col}
var _dashes: Array = []
## Việc đang hoãn: [giây còn lại, hàm]
var _later: Array = []
var _streak: ImmediateMesh
var _light: OmniLight3D


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_layers.ripple = _quads("res://shaders/ripple.gdshader")
	_layers.soft = _quads("res://shaders/puff.gdshader")
	_layers.glow = _quads("res://shaders/glow.gdshader")
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE
	_layers.chip = _multi(bm, load("res://shaders/chip.gdshader"))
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
	_light.light_cull_mask = 1 | 4
	_light.light_color = Color("#ffb060")
	_light.light_energy = 0.0
	add_child(_light)


func _quads(shader: String) -> Layer:
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 2.0
	return _multi(q, load(shader))


func _multi(mesh: Mesh, sh: Shader) -> Layer:
	var y := Layer.new()
	y.mat = ShaderMaterial.new()
	y.mat.shader = sh
	mesh.surface_set_material(0, y.mat)
	y.mm = _batch(mesh, DECO + MAX, true)
	y.die.resize(DECO + MAX)
	return y


func _batch(mesh: Mesh, n: int, colors: bool) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = colors
	mm.mesh = mesh
	mm.instance_count = n
	var zero := PackedFloat32Array()   # chỗ chưa dùng phải là hạt chết, không được là rác
	zero.resize(n * (16 if colors else 12))
	mm.buffer = zero
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-40, -5, -40), Vector3(80, 40, 80))
	add_child(mi)
	return mm


## Hoãn một việc của phần hình / tiếng `sec` giây theo giờ ván chơi (đúng cả khi chơi x2 hay tạm dừng). Không được đụng luật chơi trong fn.
func after(sec: float, fn: Callable) -> void:
	if sec <= 0.0:
		fn.call()
	else:
		_later.append([sec, fn])


func clear() -> void:
	_later.clear()
	for a in [rings, texts, scorches, _bolts, _slashes, _dashes]:
		a.clear()
	_now += 60.0   # đẩy giờ qua hết đời mọi hạt, để hạt cũ còn trong bộ đệm không hiện lại
	for k in _layers:
		_layers[k].reset()
	_stuck.clear()
	_stuck_i = 0
	if _stuck_mm != null:
		_stuck_mm.visible_instance_count = 0


## k: "soft" khói · "glow" sáng · "chip" mảnh vụn. r và v tính bằng mét.
func _add(k: String, p: Vector3, v: Vector3, r: float, ttl: float, col: Color, g := 0.0, grow := 0.6) -> void:
	if k == "chip":
		_put(k, false, p, v, r, ttl, Color(col, 1.0), g, grow, rng.randf() * TAU)
	else:
		_put(k, false, p, v, r, ttl, col, g, grow, 0.0)


## Ghi một hạt vào lớp k. deco: thứ trang trí, dùng phần chỗ riêng, chật thì bỏ.
## extra: góc xoay đầu của mảnh vụn, hoặc độ kéo dài của tia lửa. grow < 0 ở lớp "chip": nảy trên mặt đất nằm dưới -grow mét.
func _put(k: String, deco: bool, p: Vector3, v: Vector3, r: float, ttl: float, col: Color, g: float, grow: float, extra: float) -> void:
	var y: Layer = _layers.get(k)
	if y == null:
		return
	var i := y.take(deco, _now, ttl)
	if i < 0:
		return
	y.mm.set_instance_transform(i, Transform3D(v, Vector3(r, ttl, _now), Vector3(grow, g, extra), p))
	y.mm.set_instance_color(i, col)


func _dir() -> Vector3:
	return Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.2, 1), rng.randf_range(-1, 1)).normalized()


func burst(p: Vector2, col: Color, n: int, spd := 90.0, up := 0.4) -> void:
	var o: Vector3 = game.view.at(p, up)
	for i in n:
		_add("chip", o, _dir() * rng.randf_range(0.25, 1.0) * spd * 0.026, rng.randf_range(0.04, 0.085), rng.randf_range(0.35, 0.7), col, 6.0)


## Màu bụi đất theo vùng: tuyết trắng, tro núi lửa xám, còn lại vàng.
func _dust_col() -> Color:
	var th: int = game.map.theme
	return Color(0.93, 0.96, 1.0, 0.8) if th == 2 else (Color(0.40, 0.35, 0.34, 0.75) if th == 4 else (Color(0.60, 0.54, 0.46, 0.72) if th == 5 else Color(0.83, 0.73, 0.56, 0.75)))


func dust(p: Vector2, n: int, spread := 16.0) -> void:
	var col := _dust_col()
	for i in n:
		var d := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.3, 1.0)
		_add("soft", game.view.at(p + d * spread, 0.08), Vector3(d.x * 0.7, rng.randf_range(0.2, 0.7), d.y * 0.7), rng.randf_range(0.12, 0.26), rng.randf_range(0.4, 0.75), col)


## Thân người đổ xuống: bụi mỏng, thấp, bò ra xung quanh để không che cái xác.
func thump(p: Vector2, big: float) -> void:
	var col := _dust_col()
	col.a *= 0.55
	var a0 := rng.randf() * TAU
	for i in 5:
		var d := Vector2.from_angle(a0 + TAU * (i + rng.randf_range(-0.3, 0.3)) / 5.0)
		_add("soft", game.view.at(p + d * 11.0 * big, 0.03), Vector3(d.x, 0.12, d.y) * rng.randf_range(0.7, 1.2) * big, rng.randf_range(0.06, 0.11) * big, rng.randf_range(0.28, 0.45), col)


func trail(p: Vector2, up: float, col: Color) -> void:
	_add("glow", game.view.at(p, up), Vector3.ZERO, 0.20, 0.28, col, 0.0, -0.7)


func smoke(p: Vector2, size := 1.0, up := 0.2) -> void:
	var o: Vector3 = game.view.at(p, up)
	for i in 7:
		_add("soft", o + _dir() * 0.15 * size, Vector3(rng.randf_range(-0.4, 0.4), rng.randf_range(0.5, 1.1), rng.randf_range(-0.4, 0.4)), rng.randf_range(0.14, 0.26) * size, rng.randf_range(0.45, 0.8), Color(0.93, 0.92, 0.89, 0.85))


func meteor_trail(p: Vector3, size: float) -> void:
	var cols := [Color("#ff9a2a"), Color("#ffd060"), Color("#ff5a1a")]
	_add("glow", p + _dir() * 0.1, _dir() * 0.4, rng.randf_range(0.25, 0.45) * size, 0.35, cols[rng.randi() % cols.size()], 0.0, -0.5)
	if rng.randf() < 0.5:
		_add("soft", p, _dir() * 0.3, rng.randf_range(0.16, 0.3) * size, 0.7, Color(0.28, 0.24, 0.23, 0.6))


## Miệng núi lửa phụt khói lửa.
func crater(p: Vector2, up: float) -> void:
	var o: Vector3 = game.view.at(p, up)
	for i in 34:
		var d := _dir()
		_add("glow", o, Vector3(d.x * 1.6, rng.randf_range(2.5, 6.0), d.z * 1.6), rng.randf_range(0.3, 0.7), rng.randf_range(0.6, 1.3), Color("#ff8a2a") if i % 2 else Color("#ffd060"), 5.0, -0.4)
	for i in 22:
		var d := _dir()
		_add("soft", o + d * 0.4, Vector3(d.x * 0.9, rng.randf_range(1.2, 3.2), d.z * 0.9), rng.randf_range(0.6, 1.1), rng.randf_range(1.4, 2.6), Color(0.24, 0.20, 0.20, 0.8), 0.0, 1.2)


func muzzle(p: Vector2, up: float) -> void:
	var o: Vector3 = game.view.at(p, up)
	for i in 5:
		_add("glow", o, _dir() * 1.2, rng.randf_range(0.2, 0.4), 0.16, Color("#ffd070"))
	for i in 9:
		_add("soft", o, _dir() * rng.randf_range(0.3, 1.1), rng.randf_range(0.14, 0.3), rng.randf_range(0.5, 1.0), Color(0.82, 0.8, 0.77, 0.8))


func explosion(p: Vector2, R: float, hot: bool) -> void:
	var o: Vector3 = game.view.at(p, 0.15)
	var m := R * V.PX
	var cols := [Color("#ff7a1a"), Color("#ffb13b"), Color("#5b331a")] if hot else [Color("#6b5033"), Color("#9a7b55"), Color("#8c877c")]
	for i in (22 if hot else 16):
		var d := _dir()
		_add("chip", o, Vector3(d.x * 2.6, absf(d.y) * 5.0 + 1.0, d.z * 2.6), rng.randf_range(0.05, 0.13), rng.randf_range(0.5, 0.9), cols[rng.randi() % cols.size()], 11.0)
	for i in 13:
		var a := Vector2.from_angle(TAU * i / 13.0 + rng.randf() * 0.4)
		_add("soft", o + Vector3(a.x, 0, a.y) * m * 0.35, Vector3(a.x * m * 1.5, rng.randf_range(0.3, 1.3), a.y * m * 1.5), rng.randf_range(0.22, 0.42), rng.randf_range(0.55, 1.05),
			Color(0.32, 0.27, 0.25, 0.8) if hot and i % 2 else Color(0.80, 0.71, 0.56, 0.85))
	if hot:
		for i in 14:
			_add("glow", o + _dir() * m * 0.3, _dir() * m * 0.9 + Vector3(0, 0.9, 0), rng.randf_range(0.3, 0.6), rng.randf_range(0.2, 0.45), Color("#ff8a2a") if i % 2 else Color("#ffd060"), 0.0, -0.3)
	_add("glow", o + Vector3(0, 0.2, 0), Vector3.ZERO, m * 1.1, 0.16, Color("#ffe2a0") if hot else Color(0.9, 0.8, 0.6, 0.5), 0.0, 0.5)
	if _light and hot:
		_light.position = o + Vector3(0, 0.9, 0)
		_light.light_energy = 5.0
	ring(p, R, Color("#ffae3b") if hot else Color("#eedcb0"), 0.32)
	blast_wave(p, R)
	scorches.append({"p": p, "R": R * 0.75, "life": 7.0, "a": 0.7 if hot else 0.4})
	if scorches.size() > 6:
		scorches.pop_front()


## Một giọt nước rơi.
func droplet(at: Vector3, v: Vector3) -> void:
	_add("soft", at + _dir() * 0.05, v + _dir() * 0.35, rng.randf_range(0.035, 0.075), rng.randf_range(0.25, 0.42), Color(0.78, 0.94, 1.0, 0.85), 5.0, -0.2)


## Nước vỡ tung chỗ p, vành nước loang trên đất.
func splash(p: Vector2, R: float) -> void:
	var o: Vector3 = game.view.at(p, 0.15)
	var m := R * V.PX
	for i in 13:
		var a := Vector2.from_angle(TAU * i / 13.0 + rng.randf() * 0.4)
		_add("soft", o, Vector3(a.x * m * 1.6, rng.randf_range(1.3, 2.9), a.y * m * 1.6), rng.randf_range(0.06, 0.13), rng.randf_range(0.35, 0.60), Color(0.74, 0.92, 1.0, 0.85), 7.0, 0.3)
	for i in 5:
		_add("soft", o + _dir() * m * 0.3, Vector3(0, rng.randf_range(0.3, 0.8), 0), rng.randf_range(0.14, 0.24), 0.4, Color(0.90, 0.97, 1.0, 0.55), 0.0, 0.8)
	_put("ripple", true, game.view.at(p, 0.05), Vector3.ZERO, m * 0.55, 0.7, Color(0.80, 0.95, 1.0, 0.75), 0.0, 1.5, 0.0)


## Con nước lăn trên đường: một bức tường bọt chắn ngang, gọi mỗi khung hình lúc đang lăn. way: chiều đường tới thành.
func surge(p: Vector2, way: Vector2, R: float) -> void:
	var side := Vector2(-way.y, way.x)
	for i in 5:
		var at := p + side * rng.randf_range(-R, R) + way * rng.randf_range(-4.0, 8.0)
		var o: Vector3 = game.view.at(at, rng.randf_range(0.05, 0.40))
		_add("soft", o, Vector3(-way.x * 1.3, rng.randf_range(0.5, 1.8), -way.y * 1.3), rng.randf_range(0.13, 0.27), rng.randf_range(0.28, 0.5), Color(0.55, 0.82, 0.95, 0.85) if i % 2 else Color(0.92, 0.98, 1.0, 0.9), 4.5, 0.4)
	if rng.randf() < 0.5:
		_put("ripple", true, game.view.at(p, 0.05), Vector3.ZERO, R * V.PX * 0.8, 0.6, Color(0.70, 0.90, 1.0, 0.7), 0.0, 1.3, 0.0)


## Cột nước phụt lên dưới chân quái.
func geyser(p: Vector2) -> void:
	for i in 20:
		var a := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, 0.5)
		_add("soft", game.view.at(p, 0.05 + 0.03 * i), Vector3(a.x, rng.randf_range(2.6, 5.4), a.y), rng.randf_range(0.10, 0.20), rng.randf_range(0.45, 0.8), Color(0.72, 0.92, 1.0, 0.9), 8.5, 0.4)
	splash(p, 26.0)


## Mưa rào trong cả tầm trụ.
func shower(p: Vector2, R: float) -> void:
	ring(p, R, Color("#9fe0ff"), 0.6)
	for i in 46:
		var at := p + Vector2.from_angle(rng.randf() * TAU) * R * sqrt(rng.randf())
		_put("glow", false, game.view.at(at, rng.randf_range(1.6, 3.4)), Vector3(-0.5, -6.5, 0.2), 0.055, rng.randf_range(0.28, 0.5), Color(0.70, 0.90, 1.0, 0.8), 0.0, 0.0, 0.0)
	for i in 10:
		_put("ripple", true, game.view.at(p + Vector2.from_angle(rng.randf() * TAU) * R * sqrt(rng.randf()), 0.04), Vector3.ZERO, 0.12, 0.6, Color(0.85, 0.96, 1.0, 0.7), 0.0, 1.8, 0.0)


## Chỗ tia gương chạm quái: đốm loé, nóng dần thì bắn tàn lửa.
func sunspot(at: Vector3, hot: float, moon: bool) -> void:
	var c := Color(0.66, 0.84, 1.0) if moon else Color(1.0, 0.80 - 0.25 * hot, 0.30)
	if rng.randf() < 0.45 + 0.35 * hot:
		_add("glow", at + _dir() * 0.05, Vector3.ZERO, rng.randf_range(0.13, 0.20) + 0.14 * hot, 0.12, c)
	if rng.randf() < 0.10 + 0.25 * hot:
		_add("glow", at, _dir() * rng.randf_range(0.6, 1.5) + Vector3(0, 0.6, 0), rng.randf_range(0.04, 0.09), 0.4, c, 2.0, -0.4)


## Tia nắng xuyên thẳng từ trụ a tới b.
func sunbeam(a: Vector2, b: Vector2) -> void:
	var pa: Vector3 = game.view.at(a, 1.4)
	var pb: Vector3 = game.view.at(b, 0.4)
	for i in 3:
		_dashes.append({"a": pb, "b": pa, "life": 0.45 + 0.08 * i, "ttl": 0.55, "col": [Color("#ff9a2a"), Color("#ffd060"), Color("#fff6d8")][i]})
	for i in 14:
		_add("glow", pa.lerp(pb, i / 13.0), _dir() * 0.5, rng.randf_range(0.10, 0.22), 0.4, Color("#ffd060"), 0.0, -0.3)
	burst(b, Color("#ffd98a"), 10, 90.0, 0.4)


## Sóng trống lan ra khắp tầm. big: Trống Đồng, sóng dày và bốc bụi.
func drum_wave(p: Vector2, R: float, big: bool) -> void:
	var col := Color("#ffc65a") if not big else Color("#7fe8c4")
	ring(p, R, Color(col, 0.85), 0.55)
	if big:
		after(0.12, func(): ring(p, R * 0.96, Color("#f0c04a"), 0.55))
		blast_wave(p, R * 0.45)
		var c := _dust_col()
		for i in 14:
			var d := Vector2.from_angle(TAU * i / 14.0)
			_put("soft", true, game.view.at(p + d * 34.0, 0.06), Vector3(d.x * 3.4, 0.25, d.y * 3.4), 0.13, 0.6, Color(c, 0.5), 0.0, 1.0, 0.0)
	# trụ nào nghe được trống thì chóp trụ loé lên
	if _layers.is_empty():
		return
	for tw in game.towers:
		if tw.kind != "drum" and tw.position.distance_to(p) <= R:
			for i in 5:
				var d := Vector2.from_angle(TAU * i / 5.0 + rng.randf())
				_put("glow", true, game.view.at(tw.position + d * 26.0, 0.25), Vector3(0, rng.randf_range(1.6, 2.4), 0), 0.07, 0.5, Color("#ffd268"), 0.0, -0.3, 0.0)


## Bụi và đốm sáng nảy khỏi mặt trống. at: toạ độ cảnh 3D, r: bán kính mặt trống.
func drum_top(at: Vector3, r: float, bronze: bool) -> void:
	var col := Color("#ffe2a0") if not bronze else Color("#a8ffdc")
	_add("glow", at, Vector3.ZERO, r * 1.1, 0.16, Color(col, 0.55), 0.0, 0.5)
	for i in 8:
		var d := Vector2.from_angle(TAU * i / 8.0 + rng.randf() * 0.5)
		_put("glow", true, at + Vector3(d.x, 0, d.y) * r * 0.7, Vector3(d.x * 1.3, rng.randf_range(0.9, 1.7), d.y * 1.3), 0.045, 0.34, col, 4.0, -0.3, 0.0)


## Bình thuốc độc vỡ.
func poison_splash(p: Vector2, up: float, size: float) -> void:
	var o: Vector3 = game.view.at(p, up)
	for i in int(7 * size):
		var d := _dir()
		_add("soft", o + d * 0.10 * size, d * rng.randf_range(0.4, 1.3) * size, rng.randf_range(0.13, 0.24) * size, rng.randf_range(0.45, 0.8), Color(0.50, 0.80, 0.20, 0.60))
	for i in int(9 * size):
		var d := _dir()
		_add("chip", o, Vector3(d.x * 1.9, absf(d.y) * 2.6 + 0.6, d.z * 1.9), rng.randf_range(0.03, 0.055), rng.randf_range(0.35, 0.6), Color("#b5683f") if i % 3 == 0 else Color("#a6ee3e"), 9.0)
	_add("glow", o, Vector3.ZERO, 0.42 * size, 0.18, Color(0.62, 1.0, 0.30, 0.6), 0.0, 0.5)


## Gió Bấc: những vệt gió trắng lùa ngang và tuyết bay trong vòng.
func gale(p: Vector2, R: float) -> void:
	if _layers.is_empty():
		return
	for i in 46:
		var o := Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * R
		_put("soft" if i % 3 else "glow", true, game.view.at(p + o, rng.randf_range(0.2, 1.2)), Vector3(rng.randf_range(2.2, 3.8), rng.randf_range(-0.3, 0.2), rng.randf_range(-0.5, 0.5)),
			rng.randf_range(0.10, 0.22), rng.randf_range(0.6, 1.3), Color(0.88, 0.96, 1.0, 0.55), 0.0, 0.7, 0.0)


## Khói độc lượn sát mặt đường.
func fume(p: Vector2, R: float) -> void:
	var d := Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * 0.85
	var col := Color(0.46, 0.74, 0.16, 0.50) if rng.randf() < 0.7 else Color(0.66, 0.90, 0.28, 0.45)
	_add("soft", game.view.at(p + d * R, rng.randf_range(0.10, 0.28)), Vector3(d.y * 0.35, rng.randf_range(0.10, 0.32), -d.x * 0.35), rng.randf_range(0.22, 0.36), rng.randf_range(0.9, 1.5), col, 0.0, 0.9)
	if rng.randf() < 0.45:
		_put("glow", true, game.view.at(p + d * R, 0.08), Vector3(0, rng.randf_range(0.5, 1.0), 0), 0.05, 0.6, Color("#c8ff5a"), 0.0, -0.2, 0.0)


## Hơi và bong bóng trên mặt nồi thuốc. o: toạ độ cảnh 3D.
func boil(o: Vector3, r: float, look: int) -> void:
	var d := Vector2.from_angle(rng.randf() * TAU) * rng.randf() * r * 0.7
	var at := o + Vector3(d.x, 0.03, d.y)
	var c := Color(0.52, 0.80, 0.22, 0.55) if look < 4 else Color(0.62, 0.42, 0.85, 0.5)
	if look == 3 or rng.randf() < 0.6:
		_put("soft", true, at, Vector3(d.x * 0.4, rng.randf_range(0.45, 0.8), d.y * 0.4), rng.randf_range(0.07, 0.12) * (1.5 if look == 3 else 1.0), rng.randf_range(0.7, 1.1), c, 0.0, 1.0, 0.0)
	_put("glow", true, at, Vector3(0, rng.randf_range(0.5, 1.1), 0), 0.04, 0.4, Color("#c8ff5a") if look < 4 else Color("#d79aff"), 1.5, -0.2, 0.0)


## Bong bóng độc sủi lên từ con đang trúng độc.
func venom_bubble(p: Vector2, up: float, scl: float) -> void:
	var at: Vector3 = game.view.at(p, up * rng.randf_range(0.7, 1.9)) + Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)) * 0.45 * scl
	_put("glow", true, at, Vector3(0, rng.randf_range(0.5, 0.9), 0), 0.085, 0.5, Color("#a8f03a"), 0.0, -0.3, 0.0)
	if rng.randf() < 0.4:
		_put("soft", true, at, Vector3(0, 0.5, 0), 0.10, 0.6, Color(0.50, 0.78, 0.20, 0.55), 0.0, 0.8, 0.0)


## Giọt thuốc rơi sau bình đang bay.
func drip(at: Vector3) -> void:
	_put("glow", true, at, Vector3(0, -0.2, 0), 0.075, 0.26, Color("#a8f03a"), 0.0, -0.5, 0.0)


## Độc nhảy từ con vừa gục sang con đứng gần.
func infect(a: Vector2, ha: float, b: Vector2, hb: float) -> void:
	if _layers.is_empty():
		return
	var pa: Vector3 = game.view.at(a, ha)
	var pb: Vector3 = game.view.at(b, hb)
	for i in 9:   # chuỗi giọt độc bắn theo cầu vồng, giọt sau trễ hơn giọt trước
		var u := (i + 0.5) / 9.0
		var at := pa.lerp(pb, u) + Vector3(0, sin(u * PI) * 0.55, 0)
		after(u * 0.22, func(): _add("glow", at, _dir() * 0.25, 0.13, 0.34, Color("#a8f03a"), 0.0, -0.4))
	for i in 5:
		_add("soft", pa, _dir() * 0.7, 0.17, 0.6, Color(0.50, 0.80, 0.20, 0.7))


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
		_add("glow", pb, _dir() * 1.4, rng.randf_range(0.1, 0.24), 0.22, Color("#c9b0ff"))
	_add("glow", pb, Vector3.ZERO, 0.5, 0.18, Color("#b89aff"))


## Sét từ trên trời giáng xuống p (up: chỗ trúng cao bao nhiêu), vài nhánh toẽ ra giữa đường.
func sky_bolt(p: Vector2, up: float) -> void:
	var foot: Vector3 = game.view.at(p, up)
	var top := foot + Vector3(rng.randf_range(-2.4, 2.4), 13.0, rng.randf_range(-3.0, -1.0))
	var pts := [top]
	for i in range(1, 30):
		pts.append(top.lerp(foot, i / 30.0) + Vector3(sin(i * 0.9 + top.x * 7.0) * 0.22 + rng.randf_range(-0.2, 0.2), 0, rng.randf_range(-0.2, 0.2)))
	pts.append(foot)
	for w in [0.075, 0.035]:
		_bolts.append({"pts": pts, "life": 0.34, "ttl": 0.34, "w": w})
	for k in 3:
		var from: Vector3 = pts[9 + k * 7]
		var way := Vector3(rng.randf_range(0.5, 1.0) * (1.0 if k % 2 else -1.0), -0.9, rng.randf_range(-0.3, 0.3))
		var twig := [from]
		for i in range(1, 6):
			twig.append(from + way * i * 0.42 + _dir() * 0.16)
		_bolts.append({"pts": twig, "life": 0.24, "ttl": 0.24, "w": 0.025})
	_add("glow", foot, Vector3.ZERO, 1.5, 0.30, Color("#a9bcff"))
	for i in 12:
		_add("glow", foot, _dir() * rng.randf_range(1.2, 3.0), rng.randf_range(0.08, 0.2), 0.4, Color("#cfe0ff"), 3.0)
	smoke(p, 0.8)


## Vệt đao hình lưỡi liềm trước mặt. yaw: hướng nhìn.
func slash(at: Vector3, yaw: float, r: float, col: Color) -> void:
	_slashes.append({"p": at, "yaw": yaw, "r": r, "life": 0.24, "ttl": 0.24, "col": col, "tilt": rng.randf_range(-0.35, 0.35)})


## Vệt sáng nối hai điểm, cho chiêu Lướt Bóng.
func streak(a: Vector2, b: Vector2, col: Color) -> void:
	_dashes.append({"a": game.view.at(a, 0.4), "b": game.view.at(b, 0.4), "life": 0.3, "ttl": 0.3, "col": col})


# ---------------------------------------------------------------- bước chân, trúng đòn, dấu vết trận đánh

## Bụi dưới một bàn chân. ground: "dust" đất khô · "snow" tuyết · "water" nước · "ash" tro. big: trùm, thú nặng.
func footstep(p: Vector2, yaw: float, side: float, ground: String, big: bool) -> void:
	if _layers.is_empty():
		return
	var s := 1.7 if big else 1.0
	var f := Vector2(sin(yaw), cos(yaw))
	var o: Vector3 = game.view.at(p + Vector2(-f.y, f.x) * side * 3.0 * s, 0.04)
	var n := rng.randi_range(4, 5) if big else rng.randi_range(1, 2)
	if ground == "water":
		o.y = maxf(o.y, game.view._level * V.PX + 0.02)
		_put("ripple", true, o, Vector3.ZERO, 0.10 * s, 0.6, Color(0.92, 0.98, 1.0, 0.6), 0.0, 1.8, 0.0)
	for i in n:
		# bụi bị hất ra sau gót, toả hai bên
		var a := f.rotated(rng.randf_range(-0.9, 0.9)) * -rng.randf_range(0.3, 0.7) * s
		match ground:
			"water":
				var w := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.3, 0.7) * s
				_put("soft", true, o, Vector3(w.x, rng.randf_range(1.2, 1.8) * s, w.y), rng.randf_range(0.035, 0.055) * s, 0.42, Color(0.90, 0.97, 1.0, 0.9), 7.0, 0.0, 0.0)
			"snow":
				_put("soft", true, o, Vector3(a.x * 1.5, rng.randf_range(0.5, 0.9), a.y * 1.5), rng.randf_range(0.05, 0.08) * s, rng.randf_range(0.35, 0.5), Color(0.97, 0.99, 1.0, 0.9), 3.5, 0.5, 0.0)
			"ash":
				_put("soft", true, o, Vector3(a.x, rng.randf_range(0.2, 0.45), a.y), rng.randf_range(0.07, 0.11) * s, rng.randf_range(0.5, 0.8), Color(0.44, 0.38, 0.36, 0.5), 0.0, 0.9, 0.0)
			_:
				_put("soft", true, o, Vector3(a.x, rng.randf_range(0.15, 0.4), a.y), rng.randf_range(0.07, 0.11) * s, rng.randf_range(0.35, 0.55), Color(0.90, 0.77, 0.53, 0.5), 0.0, 0.8, 0.0)


## Tia lửa khi sắt chạm sắt, bắn theo hướng yaw.
func spark(at: Vector3, yaw: float, heavy: bool) -> void:
	if _layers.is_empty():
		return
	var s := 1.5 if heavy else 1.0
	_put("glow", not heavy, at, Vector3.ZERO, 0.26 * s, 0.10, Color(1.0, 0.95, 0.75, 0.9), 0.0, 0.4, 0.0)
	for i in (14 if heavy else 6):
		var y := yaw + rng.randf_range(-0.75, 0.75)
		var v := Vector3(sin(y), rng.randf_range(0.1, 1.1), cos(y)) * rng.randf_range(1.6, 3.6) * s
		_put("glow", not heavy, at, v, rng.randf_range(0.035, 0.05) * s, rng.randf_range(0.16, 0.34), Color("#fff2b8") if i % 2 else Color("#ffb84a"), 9.0, -0.3, 0.9)


## Khối băng vỡ vụn. at: giữa thân, size: 1 là cỡ người thường.
func shatter(at: Vector3, size: float) -> void:
	if _layers.is_empty():
		return
	var low := _floor_under(at)
	var cols := [Color(0.72, 0.92, 1.0, 0.5), Color(0.90, 0.98, 1.0, 0.5), Color(0.52, 0.80, 0.98, 0.5)]
	for i in mini(24, int(12 + 4 * size)):
		var d := _dir()
		var o := at + Vector3(d.x * 0.14, rng.randf_range(-0.32, 0.38), d.z * 0.14) * size
		_put("chip", false, o, Vector3(d.x * 1.7, rng.randf_range(0.6, 2.6), d.z * 1.7) * (0.6 + 0.4 * size), rng.randf_range(0.055, 0.12) * size, rng.randf_range(0.8, 1.4), cols[i % 3], 9.0, minf(-0.01, low - o.y), rng.randf() * TAU)
	for i in 5:
		_put("soft", false, at + _dir() * 0.15 * size, _dir() * 0.7, rng.randf_range(0.10, 0.18) * size, rng.randf_range(0.3, 0.5), Color(0.86, 0.96, 1.0, 0.55), 0.0, 0.8, 0.0)
	_put("glow", false, at, Vector3.ZERO, 0.6 * size, 0.16, Color(0.6, 0.85, 1.0, 0.7), 0.0, 0.4, 0.0)


## Xác cháy bốc khói: gọi rải rác nhiều lần, mỗi lần một cụm khói đen, thỉnh thoảng kèm đốm than.
func char_smoke(at: Vector3) -> void:
	if _layers.is_empty():
		return
	_put("soft", true, at + _dir() * 0.08, Vector3(rng.randf_range(-0.15, 0.15), rng.randf_range(0.8, 1.4), rng.randf_range(-0.15, 0.15)), rng.randf_range(0.09, 0.15), rng.randf_range(0.7, 1.1), Color(0.24, 0.21, 0.21, 0.65), 0.0, 1.3, 0.0)
	if rng.randf() < 0.5:
		_put("glow", true, at + _dir() * 0.12, Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(0.6, 1.2), rng.randf_range(-0.3, 0.3)), rng.randf_range(0.05, 0.08), rng.randf_range(0.4, 0.7), Color("#ff8a2a"), 0.0, -0.5, 0.0)


## Vụn gỗ / đá văng quanh p rồi nảy trên đất.
func debris(p: Vector2, wood: bool, n: int) -> void:
	if _layers.is_empty():
		return
	var cols := [Color(0.62, 0.42, 0.24, 0.75), Color(0.78, 0.58, 0.34, 0.75), Color(0.46, 0.30, 0.18, 0.75)] if wood else [Color(0.60, 0.58, 0.54), Color(0.74, 0.71, 0.65), Color(0.47, 0.45, 0.43)]
	for i in n:
		var d := Vector2.from_angle(rng.randf() * TAU)
		var up := rng.randf_range(0.15, 0.7)
		var o: Vector3 = game.view.at(p + d * rng.randf_range(8.0, 20.0), up)
		var v := d * rng.randf_range(0.5, 1.5)
		_put("chip", false, o, Vector3(v.x, rng.randf_range(1.0, 2.8), v.y), rng.randf_range(0.05, 0.10), rng.randf_range(0.9, 1.4), cols[i % 3], 10.0, -up + 0.02, rng.randf() * TAU)


## Sóng nổ: cây quanh đó bị lắc.
func blast_wave(p: Vector2, R: float) -> void:
	if not _layers.is_empty() and game.view.has_method("shake_trees"):
		game.view.shake_trees(p, R)


## Tên trượt cắm nghiêng trên đất vài giây rồi lún mất. yaw: hướng tên bay.
func stick_arrow(p: Vector2, yaw: float, big: bool) -> void:
	if _layers.is_empty():
		return
	if _stuck_mm == null:
		_stuck_mm = _batch(game.stage._shot_mesh("arrow"), STUCK, true)
	var s := 1.6 if big else 1.0
	var pitch := rng.randf_range(0.75, 1.15)
	var y := yaw + rng.randf_range(-0.25, 0.25)
	var dir := Vector3(sin(y) * cos(pitch), -sin(pitch), cos(y) * cos(pitch))
	var b := Basis.looking_at(-dir).scaled(Vector3.ONE * s)
	# mũi nằm ở +0.30 trên trục tên, ngập hết đầu sắt
	var q := {"i": _stuck_i, "x": Transform3D(b, game.view.at(p) - dir * 0.13 * s), "dir": dir * 0.55 * s, "life": STUCK_HOLD + STUCK_SINK}
	_stuck[_stuck_i] = q
	_stuck_mm.set_instance_transform(_stuck_i, q.x)
	_stuck_mm.set_instance_color(_stuck_i, Color(0.72, 0.34, 0.30) if big else Color.WHITE)
	_stuck_mm.visible_instance_count = maxi(_stuck_mm.visible_instance_count, _stuck_i + 1)
	_stuck_i = (_stuck_i + 1) % STUCK


func _sink_arrows(dt: float) -> void:
	for i in _stuck.keys():
		var q: Dictionary = _stuck[i]
		q.life -= dt
		if q.life >= STUCK_SINK:
			continue
		var x: Transform3D = q.x
		if q.life > 0.0:
			x.origin += q.dir * (1.0 - q.life / STUCK_SINK)
		else:
			x = Transform3D(Basis.from_scale(Vector3.ZERO), x.origin)
			_stuck.erase(i)
		_stuck_mm.set_instance_transform(i, x)
	if _stuck.is_empty() and _stuck_mm != null and _stuck_i > 0:
		_stuck_i = 0
		_stuck_mm.visible_instance_count = 0


## Độ cao mặt đất ngay dưới một điểm 3D.
func _floor_under(at: Vector3) -> float:
	return game.view.ground(Vector2(at.x, at.z) / V.PX + V.CENTER) + 0.02


func update(dt: float) -> void:
	var due := []
	for q in _later:
		q[0] -= dt
		if q[0] <= 0.0:
			due.append(q)
	for q in due:
		_later.erase(q)
	for q in due:
		q[1].call()
	_now += dt
	_sink_arrows(dt)
	for a in [rings, texts, scorches, _bolts, _slashes, _dashes]:
		for i in range(a.size() - 1, -1, -1):
			a[i].life = a[i].life - dt
			if a[i].life <= 0.0:
				a.remove_at(i)
	for q in texts:
		q.up = q.up + dt * 0.75


func _process(delta: float) -> void:
	if _layers.is_empty() or game.view == null:
		return
	_light.light_energy = maxf(0.0, _light.light_energy - delta * 22.0)
	if _sent != _now:
		_sent = _now
		for k in _layers:
			var y: Layer = _layers[k]
			if y.top > 0:
				if y.last <= _now:
					y.reset()
				else:
					y.mat.set_shader_parameter("now", _now)
	_draw_streaks()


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
