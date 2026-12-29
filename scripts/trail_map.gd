extends Control
## Bản đồ hành trình của một vùng: tranh vẽ bằng code theo màu của vùng, đường mòn nối các màn, mỗi màn một nút tròn.
## Số nút lấy theo số màn của vùng, tự rải đều dọc đường mòn.

const Painter = preload("res://scripts/painter.gd")
const Ink = preload("res://scripts/ink.gd")
const Woodcut = preload("res://scripts/woodcut.gd")
const Showcase = preload("res://scripts/showcase.gd")

const WIDE := 640.0
const TALL := 440.0

## Đường mòn của từng vùng (theo tỉ lệ khung), đi từ mép vào tới chỗ trùm ở điểm cuối. Vùng thêm sau này dùng lại từ đầu.
const TRAILS := [
	[Vector2(-0.03, 0.84), Vector2(0.1, 0.83), Vector2(0.24, 0.68), Vector2(0.13, 0.45), Vector2(0.2, 0.2), Vector2(0.38, 0.17), Vector2(0.44, 0.42), Vector2(0.42, 0.7), Vector2(0.56, 0.84), Vector2(0.76, 0.78), Vector2(0.73, 0.55), Vector2(0.62, 0.33), Vector2(0.74, 0.16), Vector2(0.89, 0.25)],
	[Vector2(-0.03, 0.22), Vector2(0.1, 0.2), Vector2(0.29, 0.22), Vector2(0.36, 0.44), Vector2(0.19, 0.56), Vector2(0.14, 0.78), Vector2(0.36, 0.85), Vector2(0.56, 0.74), Vector2(0.55, 0.46), Vector2(0.6, 0.2), Vector2(0.8, 0.17), Vector2(0.88, 0.42), Vector2(0.8, 0.72)],
	[Vector2(0.12, 1.04), Vector2(0.12, 0.84), Vector2(0.34, 0.78), Vector2(0.58, 0.86), Vector2(0.82, 0.82), Vector2(0.88, 0.62), Vector2(0.68, 0.52), Vector2(0.44, 0.56), Vector2(0.2, 0.56), Vector2(0.12, 0.38), Vector2(0.3, 0.26), Vector2(0.52, 0.32), Vector2(0.76, 0.24)],
	[Vector2(1.03, 0.8), Vector2(0.88, 0.8), Vector2(0.7, 0.68), Vector2(0.84, 0.42), Vector2(0.72, 0.18), Vector2(0.5, 0.22), Vector2(0.52, 0.5), Vector2(0.42, 0.8), Vector2(0.18, 0.76), Vector2(0.13, 0.5), Vector2(0.24, 0.24)],
	[Vector2(-0.03, 0.82), Vector2(0.12, 0.82), Vector2(0.36, 0.86), Vector2(0.6, 0.82), Vector2(0.85, 0.8), Vector2(0.89, 0.56), Vector2(0.68, 0.52), Vector2(0.42, 0.6), Vector2(0.16, 0.54), Vector2(0.14, 0.27), Vector2(0.36, 0.24), Vector2(0.6, 0.27)],
	[Vector2(0.5, 1.04), Vector2(0.48, 0.86), Vector2(0.24, 0.84), Vector2(0.1, 0.66), Vector2(0.2, 0.44), Vector2(0.12, 0.2), Vector2(0.36, 0.16), Vector2(0.62, 0.17), Vector2(0.87, 0.2), Vector2(0.89, 0.48), Vector2(0.84, 0.76), Vector2(0.66, 0.68), Vector2(0.53, 0.47)],
]
## Màu của từng vùng: nền trên, nền dưới, mảng đậm, mảng nhạt, viền đường, lòng đường.
const TINT := [
	[Color("#a9a152"), Color("#74813f"), Color("#5f7434"), Color("#c9b45c"), Color("#7d5a30"), Color("#d9b47c")],
	[Color("#5f8052"), Color("#3f6242"), Color("#2f5136"), Color("#7f9c5c"), Color("#5d4526"), Color("#c9a468")],
	[Color("#c3d3e4"), Color("#e6eef6"), Color("#a5bcd4"), Color("#f7fbff"), Color("#77879c"), Color("#b3bfcd")],
	[Color("#3e5a48"), Color("#2c4438"), Color("#213830"), Color("#597452"), Color("#3a2f20"), Color("#94835a")],
	[Color("#5b3a36"), Color("#3a2828"), Color("#281b1d"), Color("#7a4a3c"), Color("#1f1516"), Color("#8f7060")],
	[Color("#35564f"), Color("#23403d"), Color("#1a3231"), Color("#5a7d62"), Color("#2b2420"), Color("#9a8566")],
]

var theme_id := 0
## Đường mòn đã làm mượt, và quãng đường cộng dồn tới từng điểm.
var line := PackedVector2Array()
var _run := PackedFloat32Array()
## Tâm từng nút, và quãng đường của nút đó trên đường mòn.
var spots: Array = []
var _marks: Array = []
## Đã đi tới nút thứ mấy: đoạn đường sau đó vẽ mờ. -1: vẽ rõ hết.
var reached := -1
var _props: Array = []


static func make(region_theme: int, n: int, at := -1) -> Control:
	var c = new()
	c.theme_id = region_theme
	c.reached = at
	c.custom_minimum_size = Vector2(WIDE, TALL)
	c.size = Vector2(WIDE, TALL)
	c.clip_contents = true
	c.mouse_filter = MOUSE_FILTER_IGNORE
	c._lay(n)
	return c


## Làm mượt đường mòn rồi rải n nút: nút đầu gần mép vào, nút cuối ở cuối đường, ở giữa so le một chút cho tự nhiên.
func _lay(n: int) -> void:
	var K: Array = TRAILS[theme_id % TRAILS.size()].map(func(q): return q * Vector2(WIDE, TALL))
	for i in K.size() - 1:
		var a: Vector2 = K[maxi(i - 1, 0)]
		var b: Vector2 = K[mini(i + 2, K.size() - 1)]
		for k in 14:
			line.append(K[i].cubic_interpolate(K[i + 1], a, b, k / 14.0))
	line.append(K[-1])
	var s := 0.0
	for i in line.size():
		s += line[i].distance_to(line[i - 1]) if i > 0 else 0.0
		_run.append(s)
	var first := minf(66.0, s * 0.1)
	for i in n:
		var d := s
		if i < n - 1:
			var gap := (s - first) / (n - 1)
			d = first + gap * (i + (0.13 * sin(i * 2.4 + theme_id) if i > 0 else 0.0))
		_marks.append(d)
		spots.append(point(d))


## Nối các nút cho phím mũi tên: từ nút nào cũng sang được nút liền trước và liền sau, theo hướng gần đúng nhất.
func link() -> void:
	var stops := get_children().filter(func(c): return c is Stop)
	for k in stops.size():
		var free := {SIDE_LEFT: Vector2.LEFT, SIDE_TOP: Vector2.UP, SIDE_RIGHT: Vector2.RIGHT, SIDE_BOTTOM: Vector2.DOWN}
		for j in [k + 1, k - 1]:
			if j < 0 or j >= stops.size():
				continue
			var to: Vector2 = spots[j] - spots[k]
			var side: int = free.keys().reduce(func(a, b): return a if free[a].dot(to) >= free[b].dot(to) else b)
			stops[k].set_focus_neighbor(side, stops[k].get_path_to(stops[j]))
			free.erase(side)


## Điểm trên đường mòn sau quãng d.
func point(d: float) -> Vector2:
	for i in range(1, line.size()):
		if _run[i] >= d:
			return line[i - 1].lerp(line[i], (d - _run[i - 1]) / maxf(0.001, _run[i] - _run[i - 1]))
	return line[-1]


# ---------------------------------------------------------------- vẽ tranh

## Tranh đã chụp sẵn, theo vùng, số nút và chỗ đang tới.
static var _baked := {}
static var _inks: ShaderMaterial
## Bản này nằm trong khung chụp, chỉ để vẽ.
var _raw := false

func _key() -> String:
	return "%d/%d/%d" % [theme_id, spots.size(), reached]


func _ready() -> void:
	if _raw or DisplayServer.get_name() == "headless":
		return
	if _inks == null:
		_inks = Showcase.print_mat(BAKE, 0.0, 0.7)
		_inks.set_shader_parameter("bite", 0.11)
		_inks.set_shader_parameter("steps", 9.0)
	material = _inks
	if not _baked.has(_key()):
		_bake()


## Vẽ một lần vào khung riêng rồi giữ lại thành ảnh, để mực in (print.gdshader) đọc được cả bức.
const BAKE := 2.0

func _bake() -> void:
	var sv := SubViewport.new()
	sv.size = Vector2i(Vector2(WIDE, TALL) * BAKE)
	sv.disable_3d = true
	sv.msaa_2d = Viewport.MSAA_4X
	sv.render_target_update_mode = SubViewport.UPDATE_ONCE
	var c = get_script().new()
	c._raw = true
	for k in ["theme_id", "line", "_run", "spots", "_marks", "reached"]:
		c.set(k, get(k))
	c.size = Vector2(WIDE, TALL)
	c.scale = Vector2.ONE * BAKE
	sv.add_child(c)
	add_child(sv)
	for i in 2:
		await RenderingServer.frame_post_draw
	var im := sv.get_texture().get_image()
	im.generate_mipmaps()
	_baked[_key()] = ImageTexture.create_from_image(im)
	sv.queue_free()
	queue_redraw()


func _draw() -> void:
	if not _raw:
		if _baked.has(_key()):
			draw_texture_rect(_baked[_key()], Rect2(0, 0, WIDE, TALL), false)
		else:
			draw_rect(Rect2(0, 0, WIDE, TALL), TINT[theme_id % TINT.size()][0])
		return
	var P = Painter.new(self, 40 + theme_id)
	P.lit = false
	var T: Array = TINT[theme_id % TINT.size()]
	P.grad_rect(Rect2(0, 0, WIDE, TALL), T[0], T[1])
	for i in 60:
		var c := Vector2(P.rnd(0, WIDE), P.rnd(0, TALL))
		P.poly(_blob(P, c, P.rnd(30, 95), P.rnd(14, 46)), Color(T[2] if i % 2 else T[3], P.rnd(0.06, 0.17)))
	_props = []
	_water = []
	_bridges = []
	match theme_id % TINT.size():
		0:
			_fields(P)
		1:
			_river(P, [Vector2(0.75, -0.05), Vector2(0.775, 0.16), Vector2(0.74, 0.36), Vector2(0.7, 0.62), Vector2(0.62, 0.92), Vector2(0.6, 1.05)], 30.0, Color("#3f8896"), Color("#8cc9c4"))
		2:
			_lake(P, Vector2(0.33, 0.4), 62.0, 24.0, Color("#8fb9d6"), Color("#d9eefb"))
			_lake(P, Vector2(0.62, 0.67), 58.0, 20.0, Color("#8fb9d6"), Color("#d9eefb"))
		3:
			for q in [[0.33, 0.45, 74.0, 40.0], [0.68, 0.34, 62.0, 34.0], [0.6, 0.88, 66.0, 26.0], [0.1, 0.1, 60.0, 22.0], [0.93, 0.6, 40.0, 24.0], [0.3, 0.95, 60.0, 16.0]]:
				_lake(P, Vector2(q[0], q[1]), q[2], q[3], Color("#1d3b3a"), Color("#4e7f73"))
		4:
			_river(P, [Vector2(0.72, 0.12), Vector2(0.77, 0.3), Vector2(0.76, 0.52), Vector2(0.72, 0.68), Vector2(0.765, 0.88), Vector2(0.72, 1.05)], 15.0, Color("#e2501c"), Color("#ffc14a"), true)
		5:
			for q in [[0.36, 0.52, 50.0, 26.0], [0.72, 0.38, 46.0, 20.0], [0.92, 0.93, 60.0, 22.0]]:
				_lake(P, Vector2(q[0], q[1]), q[2], q[3], Color("#173338"), Color("#5f9a94"))
	_trail(P, T)
	match theme_id % TINT.size():
		0:
			_plant(P, 8, 30.0, 30.0, _house)
			_plant(P, 70, 16.0, 26.0, _tree)
			_plant(P, 60, 9.0, 8.0, _tuft)
		1:
			_plant(P, 80, 16.0, 40.0, _bamboo)
			_plant(P, 40, 13.0, 14.0, _bush)
			_plant(P, 60, 9.0, 8.0, _tuft)
		2:
			_plant(P, 9, 48.0, 62.0, _peak)
			_plant(P, 70, 14.0, 32.0, _pine)
			_plant(P, 25, 10.0, 10.0, _rock)
		3:
			_plant(P, 34, 22.0, 34.0, _mangrove)
			_plant(P, 80, 10.0, 18.0, _reed)
			_plant(P, 20, 10.0, 10.0, _rock)
		4:
			_volcano(P)
			_plant(P, 6, 40.0, 46.0, _crag)
			_plant(P, 22, 16.0, 28.0, _dead_tree)
			_plant(P, 60, 11.0, 12.0, _rock)
		5:
			_plant(P, 26, 34.0, 40.0, _old_tree)
			_plant(P, 40, 13.0, 14.0, _bush)
			_plant(P, 26, 11.0, 12.0, _shroom)
			_plant(P, 40, 9.0, 8.0, _tuft)
	# vẽ từ xa tới gần để cái ở dưới đè lên cái ở trên
	_props.sort_custom(func(a, b): return a[0].y < b[0].y)
	for q in _props:
		P.lit = true
		q[1].call(P, q[0])
	P.lit = false
	if theme_id % TINT.size() in [3, 5]:   # sương trên mặt đầm, trong rừng già
		for i in 9:
			P.poly(_blob(P, Vector2(P.rnd(0, WIDE), P.rnd(30, TALL)), P.rnd(70, 150), P.rnd(6, 13)), Color(0.8, 0.92, 0.85, 0.07))


func _trail(P, T: Array) -> void:
	var far: float = _run[-1] if reached < 0 or _marks.is_empty() else _marks[clampi(reached, 0, _marks.size() - 1)]
	var near := PackedVector2Array()
	for i in line.size():
		if _run[i] <= far:
			near.append(line[i])
	near.append(point(far))
	for q in [[17.0, Color(T[4], 0.5)], [14.0, T[4]], [10.0, T[5]]]:
		if near.size() > 1:
			_stroke(P, near, q[0], q[1])
	# đoạn chưa tới: chỉ là vệt chấm
	var d := far + 14.0
	while d < _run[-1]:
		var a := point(d)
		var b := point(minf(d + 9.0, _run[-1]))
		P.line(a + Vector2(0, 1.5), b + Vector2(0, 1.5), Color(T[4], 0.75), 5.0)
		P.line(a, b, Color(T[5], 0.85), 4.0)
		d += 18.0
	for i in 26:   # sỏi trên đường
		var p := point(P.rnd(0.0, far)) + Vector2(P.rnd(-3.5, 3.5), P.rnd(-3, 3))
		P.flat_circle(p, P.rnd(0.7, 1.4), Color(T[4], 0.5))


func _stroke(P, pts: PackedVector2Array, w: float, col: Color) -> void:
	P.polyline(pts, col, w)
	if col.a > 0.95:
		for p in pts:
			P.flat_circle(p, w / 2.0, col)


## Hình tròn méo, mượt.
func _blob(P, c: Vector2, rx: float, ry: float, rough := 0.16) -> PackedVector2Array:
	var a: float = P.rnd(0, TAU)
	var b: float = P.rnd(0, TAU)
	var pts := PackedVector2Array()
	for i in 36:
		var t := TAU * i / 36.0
		var k := 1.0 + rough * (sin(t * 2.0 + a) * 0.6 + sin(t * 3.0 + b) * 0.4)
		pts.append(c + Vector2(cos(t) * rx, sin(t) * ry) * k)
	return pts


## Khoảng cách từ p tới đường mòn.
func _gap(p: Vector2) -> float:
	var best := INF
	for q in line:
		best = minf(best, q.distance_squared_to(p))
	return sqrt(best)


## Trồng n thứ cao `tall`, chiếm bề ngang `room`, ở chỗ không che đường mòn, nút màn và những thứ đã trồng.
func _plant(P, n: int, room: float, tall: float, how: Callable) -> void:
	for i in n * 3:
		if n <= 0:
			return
		var p := Vector2(P.rnd(room * 0.6, WIDE - room * 0.6), P.rnd(tall + 6.0, TALL - 10.0))
		if _wet(p, room * 0.5) or _gap(p) < room * 0.5 + 15.0 or _gap(p - Vector2(0, tall * 0.5)) < room * 0.45 + 13.0 or _gap(p - Vector2(0, tall)) < room * 0.3 + 12.0:
			continue
		if spots.any(func(s): return Rect2(s - Vector2(36, 34), Vector2(72, 76)).intersects(Rect2(p - Vector2(room * 0.5, tall), Vector2(room, tall)))):
			continue
		if _props.any(func(q): return absf(q[0].x - p.x) < (q[2] + room) * 0.42 and absf(q[0].y - p.y) < (q[2] + room) * 0.3):
			continue
		_props.append([p, how, room])
		n -= 1


# ---- nước và ruộng ----

## Các mảng nước để cây cối tránh ra: [tâm, bán kính ngang, bán kính dọc].
var _water: Array = []

func _wet(p: Vector2, r: float) -> bool:
	for w in _water:
		var q: Vector2 = (p - w[0]) / Vector2(w[1] + r, w[2] + r)
		if q.length_squared() < 1.0:
			return true
	return false


func _lake(P, at: Vector2, rx: float, ry: float, deep: Color, shine: Color) -> void:
	var c := at * Vector2(WIDE, TALL)
	_water.append([c, rx, ry])
	P.poly(_blob(P, c + Vector2(0, 2), rx + 5.0, ry + 4.0, 0.1), Color(deep.darkened(0.45), 0.55))
	P.poly(_blob(P, c, rx, ry, 0.1), deep)
	P.poly(_blob(P, c + Vector2(-rx * 0.1, ry * 0.12), rx * 0.78, ry * 0.7, 0.1), Color(shine, 0.28))
	for i in 5:
		var p := c + Vector2(P.rnd(-rx, rx) * 0.6, P.rnd(-ry, ry) * 0.6)
		var w: float = P.rnd(5, 13)
		P.line(p - Vector2(w, 0), p + Vector2(w, 0), Color(shine, 0.7), 1.3)


func _river(P, K: Array, w: float, deep: Color, shine: Color, hot := false) -> void:
	var pts := PackedVector2Array()
	for i in K.size() - 1:
		for k in 12:
			pts.append(K[i].cubic_interpolate(K[i + 1], K[maxi(i - 1, 0)], K[mini(i + 2, K.size() - 1)], k / 12.0) * Vector2(WIDE, TALL))
	for p in pts:
		_water.append([p, w * 0.5, w * 0.5])
	if hot:
		for k in 3:
			P.polyline(pts, Color(1.0, 0.35, 0.08, 0.1), w + 26.0 - k * 7.0)
	_stroke(P, pts, w + 5.0, deep.darkened(0.55))
	_stroke(P, pts, w, deep)
	P.polyline(pts, Color(shine, 0.45 if not hot else 0.9), w * 0.42)
	for i in range(2, pts.size() - 3, 4):
		var off := Vector2(P.rnd(-w, w) * 0.28, 0)
		P.line(pts[i] + off, pts[i + 1] + off, Color(shine.lightened(0.3), 0.8), 1.4)
	# cầu ở chỗ đường mòn đi qua
	for i in range(1, line.size()):
		for k in range(1, pts.size()):
			var x = Geometry2D.segment_intersects_segment(line[i - 1], line[i], pts[k - 1], pts[k])
			if x != null:
				_bridges.append([x, (line[mini(i + 2, line.size() - 1)] - line[maxi(i - 3, 0)]).normalized(), w * 0.5 + 12.0, hot])
	for b in _bridges:
		_props.append([b[0], func(Q, _p): _bridge(Q, b), 30.0])


var _bridges: Array = []

func _bridge(P, b: Array) -> void:
	P.lit = false
	var c: Vector2 = b[0]
	var dir: Vector2 = b[1]
	var side := dir.orthogonal() * 9.5
	var wood: Color = Color("#5d5450") if b[3] else Color("#a8763c")
	P.poly(PackedVector2Array([c - dir * b[2] - side + Vector2(0, 4), c + dir * b[2] - side + Vector2(0, 4), c + dir * b[2] + side + Vector2(0, 4), c - dir * b[2] + side + Vector2(0, 4)]), Color(0, 0, 0, 0.35))
	var n := int(b[2] * 2.0 / 5.0)
	for i in n:
		var a: Vector2 = c + dir * (-b[2] + (i + 0.5) * b[2] * 2.0 / n)
		P.line(a - side, a + side, P.jitter(wood, 0.14), 4.4)
	for s in [-1.0, 1.0]:
		P.line(c - dir * b[2] + side * s, c + dir * b[2] + side * s, wood.darkened(0.45), 2.2)


## Ruộng bậc thang: từng khoảnh lồng nhau, bờ đất sáng ở mép trên.
func _fields(P) -> void:
	for q in [[0.3, 0.42, 88.0, 74.0], [0.56, 0.58, 62.0, 78.0], [0.88, 0.52, 74.0, 78.0], [0.1, 0.12, 78.0, 34.0], [0.55, 0.1, 78.0, 36.0], [0.26, 0.93, 96.0, 30.0], [0.93, 0.93, 74.0, 34.0]]:
		var c: Vector2 = Vector2(q[0], q[1]) * Vector2(WIDE, TALL)
		var a: float = P.rnd(0, TAU)
		var b: float = P.rnd(0, TAU)
		var n := 5
		for k in n:
			var s := 1.0 - k * 0.19
			var pts := PackedVector2Array()
			for i in 48:
				var t := TAU * i / 48.0
				var r := 1.0 + 0.1 * sin(t * 2.0 + a) + 0.07 * sin(t * 3.0 + b) + 0.02 * sin(t * 7.0 + a + k)
				pts.append(c + Vector2(cos(t) * q[2], sin(t) * q[3]) * r * s - Vector2(0, k * 3.0))
			var low := PackedVector2Array()
			for p in pts:
				low.append(p + Vector2(0, 3.0))
			P.poly(low, Color("#6b5a2c"))
			P.poly(pts, [Color("#8fa045"), Color("#a9ad49"), Color("#c6b64f"), Color("#d8c25c"), Color("#b3b850")][k])
			var rim := pts.slice(24)
			P.polyline(rim, Color(1.0, 0.95, 0.68, 0.45), 1.1)
		for i in 26:   # hàng lúa
			var t: float = P.rnd(0, TAU)
			var p: Vector2 = c + Vector2(cos(t) * q[2], sin(t) * q[3]) * P.rnd(0.15, 0.82) - Vector2(0, 5)
			P.line(p, p + Vector2(P.rnd(4, 9), 0), Color("#6f7f35"), 1.0)
		_water.append([c, q[2] * 0.75, q[3] * 0.75])


# ---- cây, nhà, đá. p là chân ----

func _shadow(P, p: Vector2, w: float) -> void:
	P.ellipse(p + Vector2(w * 0.18, 0), w, w * 0.34, Color(0.04, 0.03, 0.05, 0.28))


func _tuft(P, p: Vector2) -> void:
	var col: Color = P.jitter(TINT[theme_id % TINT.size()][2], 0.12)
	for i in 4:
		P.line(p + Vector2(i * 1.6 - 2.4, 0), p + Vector2(i * 2.6 - 3.9, -P.rnd(3, 6)), col, 1.1)


func _tree(P, p: Vector2) -> void:
	_shadow(P, p, 9.0)
	P.line(p, p - Vector2(0, 9), Color("#5d4122"), 2.6)
	var col: Color = P.jitter(Color("#5c7d34"), 0.14)
	for q in [[-4.5, -11.0, 5.5], [4.5, -11.5, 5.5], [0.0, -16.0, 7.0]]:
		P.circle(p + Vector2(q[0], q[1]), q[2], col)


## Đa cổ thụ: thân nhiều rễ, tán rộng.
func _old_tree(P, p: Vector2) -> void:
	_shadow(P, p, 17.0)
	var bark := Color("#5b4c3a")
	for x in [-7.0, -3.0, 3.0, 7.0]:
		P.line(p + Vector2(x, 0), p + Vector2(x * 0.35, -14), bark, 2.4)
	P.line(p, p - Vector2(0, 18), bark, 5.0)
	for x in [-13.0, 12.0]:
		P.line(p + Vector2(x, -1), p + Vector2(x, -18), bark.lightened(0.1), 1.3)
	var col: Color = P.jitter(Color("#33583f"), 0.14)
	for q in [[-12.0, -20.0, 8.5], [12.0, -20.5, 8.5], [-5.0, -25.0, 9.5], [6.0, -26.0, 9.0], [0.0, -31.0, 7.5]]:
		P.circle(p + Vector2(q[0], q[1]), q[2], col)


func _shroom(P, p: Vector2) -> void:
	P.glow(p - Vector2(0, 5), 13.0, Color(0.35, 0.95, 0.85, 0.22))
	for q in [[-3.0, 5.0, 3.4], [2.5, 8.0, 4.4]]:
		P.line(p + Vector2(q[0], 0), p + Vector2(q[0], -q[1]), Color("#d8d0b4"), 1.6)
		P.ellipse(p + Vector2(q[0], -q[1]), q[2], q[2] * 0.62, Color("#58c9b8"))


func _bush(P, p: Vector2) -> void:
	_shadow(P, p, 8.0)
	var col: Color = P.jitter(Color("#3e6b3b"), 0.14)
	for q in [[-4.0, -3.5, 4.5], [4.0, -3.5, 4.5], [0.0, -6.0, 5.5]]:
		P.circle(p + Vector2(q[0], q[1]), q[2], col)


func _house(P, p: Vector2) -> void:
	_shadow(P, p + Vector2(0, -1), 19.0)
	P.rect(Rect2(p.x - 11, p.y - 11, 22, 11), Color("#c9a06a"))
	P.rect(Rect2(p.x - 3, p.y - 8, 6, 8), Color("#4a2e18"))
	var tl := p + Vector2(-9, -23)
	var tr := p + Vector2(9, -23)
	P.thatch(tl, tr, p + Vector2(16, -9), p + Vector2(-16, -9), 3, Color("#c9973f"))
	P.line(tl, tr, Color("#7a5320"), 2.4)


func _bamboo(P, p: Vector2) -> void:
	_shadow(P, p, 10.0)
	var n: int = 4 + P.rng.randi() % 3
	for i in n:
		var foot := p + Vector2((i - n / 2.0) * 2.8, P.rnd(-2, 1))
		var lean: float = (i - (n - 1) / 2.0) * 3.0 + P.rnd(-2, 2)
		var pts := Painter.quad_pts(foot, foot + Vector2(0, -20), foot + Vector2(lean, -P.rnd(26, 38)), 7)
		var col: Color = P.jitter(Color("#8fae4c"), 0.16)
		P.polyline(pts, col.darkened(0.35), 2.8)
		P.polyline(pts, col, 1.7)
		for k in 5:
			var a: Vector2 = pts[3 + k % 5]
			var s := -1.0 if (k + i) % 2 else 1.0
			P.tri(a, a + Vector2(s * P.rnd(6, 9), P.rnd(-1, 3)), a + Vector2(s * 3.0, -2.5), P.jitter(Color("#5f9140"), 0.18))


func _pine(P, p: Vector2) -> void:
	_shadow(P, p, 9.0)
	P.line(p, p - Vector2(0, 6), Color("#5b4433"), 2.6)
	var col: Color = P.jitter(Color("#47705f"), 0.14)
	for k in 3:
		var y := -5.0 - k * 7.0
		var w := 9.5 - k * 2.3
		P.tri(p + Vector2(-w, y), p + Vector2(0, y - 12.0), p + Vector2(w, y), col)
		P.lit = false
		P.tri(p + Vector2(-w * 0.45, y - 6.4), p + Vector2(0, y - 12.6), p + Vector2(w * 0.38, y - 7.4), Color("#f6fbff"))
		P.lit = true


## Núi: mặt sáng bên trái, mặt tối bên phải, chóp tuyết răng cưa.
func _peak(P, p: Vector2) -> void:
	_mount(P, p, P.rnd(25, 33), P.rnd(48, 62), Color("#8496ad"), Color("#f8fcff"))


func _crag(P, p: Vector2) -> void:
	_mount(P, p, P.rnd(20, 27), P.rnd(32, 44), Color("#54403f"), Color("#6d5350"))


func _mount(P, p: Vector2, w: float, h: float, col: Color, cap: Color) -> void:
	P.lit = false
	P.ellipse(p + Vector2(4, 0), w * 1.05, 6.0, Color(0.04, 0.03, 0.08, 0.22))
	var top := p + Vector2(P.rnd(-4, 4), -h)
	var l := p + Vector2(-w, 0)
	var r := p + Vector2(w, 0)
	var mid := p + Vector2(P.rnd(1, 6), 2)
	P.poly(PackedVector2Array([l, l.lerp(top, 0.45) + Vector2(-2.5, 0), top, mid]), col.lightened(0.22))
	P.poly(PackedVector2Array([top, r.lerp(top, 0.5) + Vector2(2.5, 0), r, mid]), col.darkened(0.24))
	for k in 3:
		var a := top.lerp(mid, 0.45 + k * 0.17)
		P.line(a, a + Vector2(-w * (0.16 + k * 0.1), h * 0.13), Color(col.darkened(0.3), 0.6), 1.2)
	var a := top.lerp(l, 0.36)
	var b := top.lerp(r, 0.36)
	var c := top.lerp(mid, 0.3)
	var rim := [a, a.lerp(c, 0.35) + Vector2(0, -h * 0.05), a.lerp(c, 0.65) + Vector2(0, h * 0.08), c, c.lerp(b, 0.4) + Vector2(0, h * 0.08), c.lerp(b, 0.7) + Vector2(0, -h * 0.05), b]
	for k in rim.size() - 1:
		P.tri(top, rim[k], rim[k + 1], cap if k < 3 else cap.darkened(0.14))


func _rock(P, p: Vector2) -> void:
	var col: Color = P.jitter([Color("#8f8a70"), Color("#7d8a78"), Color("#93a4b8"), Color("#5e6c5c"), Color("#54444a"), Color("#5b6e68")][theme_id % TINT.size()], 0.14)
	var s: float = P.rnd(0.7, 1.25)
	_shadow(P, p, 7.0 * s)
	P.poly(PackedVector2Array([p + Vector2(-6, 0) * s, p + Vector2(-5, -5) * s, p + Vector2(-1, -8) * s, p + Vector2(4, -6) * s, p + Vector2(7, 0) * s, p + Vector2(0, 1.5) * s]), col)


func _reed(P, p: Vector2) -> void:
	for i in 5:
		var top := p + Vector2((i - 2) * 3.0 + P.rnd(-1, 1), -P.rnd(9, 17))
		P.line(p + Vector2((i - 2) * 1.5, 0), top, P.jitter(Color("#7d9457"), 0.2), 1.2)
		if i % 2 == 0:
			P.line(top, top + Vector2(0, 4.5), Color("#7a4d26"), 2.6)


## Cây đước: chùm rễ chống, tán bẹt.
func _mangrove(P, p: Vector2) -> void:
	_shadow(P, p, 12.0)
	var bark := Color("#54452f")
	for x in [-8.0, -4.0, 4.0, 8.0]:
		P.polyline(Painter.quad_pts(p + Vector2(x, 0), p + Vector2(x * 0.7, -9), p + Vector2(0, -12), 6), bark, 1.7)
	P.line(p + Vector2(0, -10), p + Vector2(0, -21), bark, 3.4)
	var col: Color = P.jitter(Color("#4d7044"), 0.14)
	for q in [[-8.0, -22.0, 9.0], [8.0, -22.5, 9.0], [0.0, -27.0, 11.0]]:
		P.ellipse(p + Vector2(q[0], q[1]), q[2], q[2] * 0.6, col)


func _dead_tree(P, p: Vector2) -> void:
	_shadow(P, p, 7.0)
	var col := Color("#1d1414")
	P.line(p, p + Vector2(1, -14), col, 3.0)
	for q in [[1.0, -10.0, -8.0, -19.0], [1.0, -13.0, 7.0, -24.0], [1.0, -14.0, -2.0, -26.0], [4.0, -18.0, 11.0, -20.0]]:
		P.line(p + Vector2(q[0], q[1]), p + Vector2(q[2], q[3]), col, 1.6)


## Núi lửa ở góc trên, dòng dung nham chảy từ miệng xuống.
func _volcano(P) -> void:
	var c := Vector2(0.76, 0.2) * Vector2(WIDE, TALL)
	_props.append([c + Vector2(0, 4), func(Q, _p): _cone(Q, c), 150.0])


func _cone(P, c: Vector2) -> void:
	P.lit = false
	for k in 5:   # khói
		P.flat_circle(c + Vector2(10.0 + k * 13.0, -62.0 - k * 5.0), 9.0 + k * 3.0, Color(0.16, 0.12, 0.13, 0.34 - k * 0.05))
	var lip := -52.0
	P.poly(PackedVector2Array([c + Vector2(-78, 6), c + Vector2(-46, -18), c + Vector2(-19, lip), c + Vector2(2, lip + 3), c + Vector2(-4, 10)]), Color("#6b4a44"))
	P.poly(PackedVector2Array([c + Vector2(2, lip + 3), c + Vector2(19, lip), c + Vector2(42, -20), c + Vector2(80, 6), c + Vector2(-4, 10)]), Color("#3d2a2b"))
	P.ellipse(c + Vector2(0, lip), 19.0, 5.5, Color("#ff8a2a"))
	P.ellipse(c + Vector2(0, lip + 1), 13.0, 3.4, Color("#ffe08a"))
	for q in [[-6.0, -28.0, -34.0, 6.0], [3.0, 4.0, -8.0, 9.0], [10.0, 30.0, -22.0, 4.0]]:
		var pts := Painter.quad_pts(c + Vector2(q[0], lip + 4), c + Vector2(q[0] * 1.3, q[2]), c + Vector2(q[1], q[3]), 9)
		P.polyline(pts, Color("#c93f16"), 5.0)
		P.polyline(pts, Color("#ffb347"), 2.0)
	P.glow(c + Vector2(0, lip), 34.0, Color(1.0, 0.5, 0.15, 0.3))


# ---------------------------------------------------------------- nút màn

## Nút tròn của một màn: số, sao, ổ khóa; màn trùm to hơn và có sừng; màn đang tới thì nhấp nháy.
class Stop extends Button:
	const HARD := Color("#ff7a4a")
	var num := 0
	var stars := 0
	var boss := false
	var hard := false
	var next := false
	var font_big: Font

	static func make(n: int, big: bool, f: Font) -> Stop:
		var b := Stop.new()
		b.num = n
		b.boss = big
		b.font_big = f
		var r := 27.0 if big else 20.0
		b.custom_minimum_size = Vector2(r * 2.0 + 8.0, r * 2.0 + 22.0)
		b.size = b.custom_minimum_size
		for st in ["normal", "hover", "pressed", "disabled", "focus"]:
			b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		for sig in [b.mouse_entered, b.mouse_exited, b.focus_entered, b.focus_exited]:
			sig.connect(b.queue_redraw)
		return b

	## Tâm nút trong khung của nó.
	func mid() -> Vector2:
		return Vector2(size.x / 2.0, custom_minimum_size.x / 2.0)

	func _process(_d: float) -> void:
		if next:
			queue_redraw()

	func _draw() -> void:
		var P = Painter.new(self)
		var c := mid()
		var r := size.x / 2.0 - 4.0
		var hot := (is_hovered() or has_focus()) and not disabled
		if hot:
			r += 1.5
		var now := Time.get_ticks_msec() / 1000.0
		if next:
			var k := fmod(now, 1.4) / 1.4
			P.ring(c, r + 1.0 + 11.0 * k, Color(1.0, 0.92, 0.45, 0.9 * (1.0 - k)), 3.0)
		P.lit = false
		P.ellipse(c + Vector2(1.5, r * 0.55), r + 1.0, r * 0.72, Color(0, 0, 0, 0.35))
		if boss:
			var bone := Color("#f0dcb4") if not disabled else Color("#b8a785")
			for s in [-1.0, 1.0]:
				var horn := PackedVector2Array([c + Vector2(s * r * 0.5, -r * 0.82), c + Vector2(s * r * 0.98, -r * 1.02), c + Vector2(s * r * 1.02, -r * 1.36), c + Vector2(s * r * 1.3, -r * 0.86), c + Vector2(s * r * 0.92, -r * 0.4)])
				P.poly(horn, bone)
				horn.append(horn[0])
				P.polyline(horn, Woodcut.INK, 2.2)
		var fill := Color("#b8a47c")
		if not disabled:
			fill = Woodcut.GOLD if next else (Color("#8a2418") if boss else (HARD if hard else Woodcut.RED))
		P.flat_circle(c + Vector2(1.4, 1.2), r - 1.0, fill)
		P.ring(c, r - 1.2, Color(Woodcut.INK, 0.6) if disabled else Woodcut.INK, 3.0)
		if not disabled:
			P.ring(c, r - 5.0, Color(Woodcut.CREAM, 0.7), 1.2)
		if has_focus() or (hot and not next):
			P.ring(c, r + 2.6, Color("#fff3c9"), 2.6)
		P.reset()
		if disabled:
			_lock(P, c)
		else:
			Ink.write(self, font_big, str(num), c, 23 if boss else 19, Woodcut.INK if next else Woodcut.CREAM, "center")
		if stars > 0:
			for i in 3:
				var s := Vector2(c.x + (i - 1) * 13.0, c.y + r + 6.0)
				_star(P, s, 7.4, Color("#22160d"))
				_star(P, s, 5.4, (HARD if hard else Color("#ffd24a")) if i < stars else Color("#6a5c48"))
		elif next:   # mũi tên chỉ xuống màn đang tới
			var y := c.y - r - (18.0 if not boss else 24.0) + sin(now * 4.0) * 2.5
			P.poly(PackedVector2Array([Vector2(c.x - 9, y - 4), Vector2(c.x + 9, y - 4), Vector2(c.x, y + 9)]), Color("#22160d"))
			P.poly(PackedVector2Array([Vector2(c.x - 6, y - 2), Vector2(c.x + 6, y - 2), Vector2(c.x, y + 6)]), Color("#ffe07a"))

	func _star(P, c: Vector2, r: float, col: Color) -> void:
		var pts := PackedVector2Array()
		for k in 10:
			pts.append(c + Vector2.from_angle(-PI / 2 + k * PI / 5) * (r * 0.48 if k % 2 else r))
		P.poly(pts, col)

	func _lock(P, c: Vector2) -> void:
		var col := Color("#5d4a37")
		P.ring(c + Vector2(0, -3), 4.4, col, 2.2, PI, TAU)
		P.rect(Rect2(c.x - 6.5, c.y - 3, 13, 10), col)
		P.flat_circle(c + Vector2(0, 1.5), 1.7, Color("#b8a47c"))
