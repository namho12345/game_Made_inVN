extends Node3D
## Toàn bộ phần hình 3D: địa hình, cảnh vật, camera, ánh sáng và quy đổi toạ độ.
## Luật chơi chạy trên mặt phẳng logic 960×640; ở đây 1 đơn vị logic = PX mét.

const Kit = preload("res://scripts/view/mesh_kit.gd")
const Props = preload("res://scripts/view/props3d.gd")
const Plants = preload("res://scripts/view/plants3d.gd")
const Houses = preload("res://scripts/view/houses3d.gd")
const Buffalo = preload("res://scripts/view/buffalo.gd")
const Levels = preload("res://scripts/levels.gd")
const ToonLite = preload("res://shaders/toon_lite.gdshader")
## Mục "Ánh sáng đẹp": shader thường → bản đẹp. Nạp lúc cần, điện thoại không phải biên dịch.
const RICH := {"toon": "toon_rich", "leaf": "leaf_rich", "terrain": "terrain_rich", "water3d": "water_rich"}
const Ambience = preload("res://scripts/view/ambience.gd")
const Still = preload("res://scripts/view/still.gd")
const Blobs = preload("res://scripts/view/blobs.gd")
const Scars = preload("res://scripts/view/scars.gd")
const Lamps = preload("res://scripts/view/lamps.gd")

const PX := 0.025
const CENTER := Vector2(480, 326)
const REGION := Rect2(-260, -460, 1480, 1360)
const HRES := Vector2i(740, 680)
const PITCH := 50.0
const FOV := 26.0
## Đường rộng thêm mỗi bên từng này đơn vị (nửa bề ngang gốc là 25).
const ROAD_EXTRA := 11.0
## Màn hình điện thoại dài hơn khung 3:2 nên thấy cả chỗ quái vào: vẽ đường kéo dài thêm chừng này, quái cũng hiện từ ngoài đó đi vào.
const RUN := 330.0
const DIST := 36.5
## Trùm gục thì dí lại gần cỡ này.
const GAZE_ZOOM := 1.7
const WATER := -7.0
const WATER_LOW := -10.5
const WATER_HIGH := -1.7
## Núi lửa ở hậu cảnh: chỗ đứng và cỡ.
var _lotus: Array[MeshInstance3D] = []   # sen nổi theo mực nước
const PEAK := Vector2(765, 22)
const PEAK_S := 0.52
const ELDER := Vector2(485, 318)   # gốc đa giữa màn trùm Rừng Già

## Bảng màu ánh sáng theo chủ đề bản đồ.
const MOOD := [
	{"sun": Color("#ffedc4"), "sun_e": 1.12, "amb": Color("#a9c8ee"), "amb_e": 0.46, "sky": Color("#bfe0ee"), "fog": Color("#e4e2d3"), "fog_d": 0.010},
	{"sun": Color("#ffe2a8"), "sun_e": 1.05, "amb": Color("#8fbcc9"), "amb_e": 0.46, "sky": Color("#b6cac0"), "fog": Color("#bdc9b9"), "fog_d": 0.016},
	{"sun": Color("#fff0dc"), "sun_e": 0.86, "amb": Color("#9db8ea"), "amb_e": 0.44, "sky": Color("#cfdcf0"), "fog": Color("#d5e1f4"), "fog_d": 0.016},
	{"sun": Color("#ffe9b8"), "sun_e": 0.92, "amb": Color("#86a9a4"), "amb_e": 0.50, "sky": Color("#93a596"), "fog": Color("#a0b09c"), "fog_d": 0.02},
	{"sun": Color("#ffc79a"), "sun_e": 1.10, "amb": Color("#a08cae"), "amb_e": 0.55, "sky": Color("#5a3a3c"), "fog": Color("#7a4a42"), "fog_d": 0.016},
	{"sun": Color("#f6d2bb"), "sun_e": 0.74, "amb": Color("#7f9bd0"), "amb_e": 0.60, "sky": Color("#62777f"), "fog": Color("#86a2a8"), "fog_d": 0.021},
]

## Đêm trăng: thay cho bảng màu theo chủ đề ở những màn đánh đêm.
const NIGHT := {"sun": Color("#a9c0ff"), "sun_e": 0.8, "amb": Color("#7f97d6"), "amb_e": 0.62, "sky": Color("#1b2645"), "fog": Color("#2c3a63"), "fog_d": 0.016}
## Ánh sáng đẹp: nắng và ánh trời nhân lên từng này theo vùng, bù cho bóng khe và tán lá sẫm để cả cảnh vẫn sáng như cũ.
const RICH_LIGHT := [Vector2(1.16, 1.00), Vector2(1.20, 1.10), Vector2(1.10, 1.05), Vector2(1.25, 1.15), Vector2(1.20, 1.10), Vector2(1.28, 1.15)]
const RICH_NIGHT := Vector2(0.50, 0.60)
## Trăng và ánh trời ngả lam hẳn khi có đèn đêm, để quầng đèn ấm nổi lên.
const MOON := {"sun": Color("#86a6ff"), "amb": Color("#5f7fd8")}
## Chỉ giữ địa hình của vài màn chơi gần nhất, mỗi màn tốn vài chục MB.
const KEEP_BAKES := 3
## Mặt đất vẽ sẵn thành chừng này dải (xem _paint).
const STRIPS := 16
## Cây rung sau một vụ nổ chừng này giây.
const SHAKE_T := 1.4

static var _bakes := {}
static var _mats := {}
static var _meshes := {}
static var _shades := {}      # mô hình có lá → lưới nhẹ chỉ để đổ bóng
static var _windy: Array[ShaderMaterial] = []   # vật liệu biết đung đưa (cây, cỏ, lúa)

## Phần màn hình thừa ra mỗi bên khung 960×640 (game.gd đặt).
static var pad := Vector2.ZERO

## Điện thoại: dựng mô hình và mặt đất bản nhẹ (xem mesh_kit.gd). fine: đang dựng hình to cho các trang ngoài trận, vẫn lấy bản đủ.
static var lite := false
static var fine := false
## Mức đồ hoạ thấp: nhân vật dùng lưới ít đỉnh (tools/thin_cast.gd) và vật liệu nhẹ.
static var thin := false
## Hào quang quanh chỗ sáng: phải vẽ lại cả khung hình nhiều lượt, điện thoại chỉ bật khi chọn đồ hoạ cao.
static var glow := true
## Có bóng không, và loại bóng (0 tắt, 1 thấp: đĩa tròn mềm dưới chân, xem blobs.gd, 2 cao: mặt trời đổ bóng thật).
static var shadows := true
static var shadow_q := 2
## Ánh sáng đẹp (chỉ máy bàn): bóng khe, nước phản chiếu, vân đất nổi, nắng xuyên lá, cỏ sỏi viền đường.
static var rich := false
## Mỗi lần đổi mức đồ hoạ thì tăng, để ảnh nền chụp lại.
var rev := 0
var _env: Environment
## Vẽ cảnh tĩnh một lần rồi giữ làm ảnh nền (xem still.gd). Bật tắt theo mức đồ hoạ.
static var keep_still := false
## Điện thoại để Cây đung đưa: vẫn dùng ảnh nền nhưng chụp lại 24 lần mỗi giây. Cây lay chậm nên nhìn y hệt, mà đỡ vẽ đất, cây, nhà 120 lần mỗi giây.
static var slow_sway := false
var still: Still
var scars := Scars.new()   # hố thiên thạch, cây đổ
## Mọi đám cây cỏ, để thiên thạch rơi trúng thì biết ẩn cây nào: {mm, sm (lưới đổ bóng), at (chỗ từng cây), low (cỏ, hoa, đá), off (đang ẩn → chỗ cũ)}.
var plots: Array = []
var blobs: Blobs   # bóng tròn dưới chân, thay bóng thật ở mức bóng Thấp
var _sun: DirectionalLight3D

var level := 0
var map: Dictionary
var cam: Camera3D
var hmap: Image
var _hdata := PackedFloat32Array()
var paths: Array = []
## Đoạn đường nối thêm từ chỗ quái vào và từ sau cổng thành ra khỏi mép màn hình dài nhất: [điểm trong, điểm ngoài xa].
var _runs: Array = []
var is_ready := false
var zoom := 1.0
var pan := Vector2.ZERO
var shake := 0.0
## Màn menu: máy quay lượn chậm quanh cảnh.
var drift := false
var _drift_t := 0.0
var _drift_k := 0.0
var _ground_mat: ShaderMaterial
## Chỗ trùm vừa gục: máy quay tự dí lại gần, xong thì về đúng chỗ người chơi đang để. INF = không có.
var gaze := Vector2.INF
var _gaze_at := Vector2.ZERO
var _gaze_k := 0.0
var _zoom_now := 1.0
var _pan_now := Vector2.ZERO
var _headless := false
var _water: MeshInstance3D
## Mực nước (đơn vị logic): bình thường và lúc dâng. Chỉ đầm lầy có nước dâng.
var flood := false
var _level := WATER
## Các vụ nổ đang lay cây: (x, z, tầm, số giây đã qua), mới nhất ở cuối.
var _blasts: Array[Vector4] = []
var _huts: Array = []    # chỗ các mái nhà tranh, để thả khói bếp
var _glows: Array = []   # chỗ nấm tự sáng ở Rừng Già, để đêm có đèn
var _trees: Array = []   # gốc các cây có lá, để thả lá rụng
var _tree_shadows: Array[MultiMeshInstance3D] = []
var _extra: Array[Node] = []   # cỏ sỏi thêm và tấm bóng khe, chỉ hiện khi rich
var _plain: Array[Node] = []   # cỏ kiểu tấm ảnh, chỉ hiện khi không rich (lúc đó đã có cỏ từng lá thay)
var _water_mat: ShaderMaterial
var _lamp_view: SubViewport   # tấm ảnh quầng đèn, chỉ màn đêm mới có (xem lamps.gd)
var _lamp_sig := []
var _kept: Array = []   # ô xây và mồ hoang: cây, nhà phải chừa ra
static var _lamp_k := 0.0
static var _lamp_tex: Texture2D
static var _blade: ShaderMaterial
static var _crop_mats: Array[ShaderMaterial] = []


static func _shader(name: String) -> Shader:
	return load("res://shaders/%s.gdshader" % (RICH[name] if rich else name))


static func _toon_shader() -> Shader:
	return ToonLite if thin else _shader("toon")


## Báo cho vật liệu biết có đèn đêm không, tra ở tấm ảnh nào.
static func _lamp_up(m: ShaderMaterial) -> void:
	m.set_shader_parameter("lamps", _lamp_k)
	m.set_shader_parameter("lamp_map", _lamp_tex)


static func toon(wind := 0.0, glow := 0.0) -> ShaderMaterial:
	var key := "%f/%f" % [wind, glow]
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = _toon_shader()
		m.set_shader_parameter("wind", wind)
		m.set_shader_parameter("glow", glow)
		_lamp_up(m)
		_mats[key] = m
		if wind > 0.0:
			_windy.append(m)
	return _mats[key]


## Vật liệu lá, đi kèm thân cây có cùng độ gió.
static func leafy(wind := 0.0) -> ShaderMaterial:
	var key := "leaf%f" % wind
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = _shader("leaf")
		m.set_shader_parameter("leaves", load("res://textures/leaves.png"))
		m.set_shader_parameter("wind", wind)
		_lamp_up(m)
		_mats[key] = m
		if wind > 0.0:
			_windy.append(m)
	return _mats[key]


## Lá cháy sém của cây vừa đổ.
static func scorched() -> ShaderMaterial:
	if not _mats.has("leaf_chay"):
		var m := ShaderMaterial.new()
		m.shader = _shader("leaf")
		m.set_shader_parameter("leaves", load("res://textures/leaves.png"))
		m.set_shader_parameter("burnt", 1.0)
		_lamp_up(m)
		_mats["leaf_chay"] = m
	return _mats["leaf_chay"]


## Vật liệu của người và quái: như toon() nhưng tươi hơn một chút.
static func living() -> ShaderMaterial:
	if not _mats.has("living"):
		var m := ShaderMaterial.new()
		m.shader = _toon_shader()
		m.set_shader_parameter("pop", 1.0)
		_lamp_up(m)
		_mats["living"] = m
	return _mats["living"]


## Vải cờ, col là màu riêng của trụ.
static func cloth(col: Color) -> ShaderMaterial:
	var key := "flag" + col.to_html()
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/flag.gdshader")
		m.set_shader_parameter("col", col)
		_lamp_up(m)
		_mats[key] = m
	return _mats[key]


## Dựng mô hình một lần rồi dùng lại. fn(kit) thêm hình vào kit.
static func model(key: String, fn: Callable, wind := 0.0, seed_value := 1) -> ArrayMesh:
	var thin := lite and not fine
	if thin:
		key += "/nhe"
	if not _meshes.has(key):
		var k := Kit.new(seed_value)
		Kit.lite = thin
		fn.call(k)
		Kit.lite = false
		_meshes[key] = k.mesh(toon(wind), false, leafy(wind) if not k.leaf_v.is_empty() else null)
		if k.leaf_v.size() > 200:
			_shades[_meshes[key]] = k.shade_mesh(toon(wind), leafy(wind))
	return _meshes[key]


static func flat(p: Vector2, y := 0.0) -> Vector3:
	return Vector3((p.x - CENTER.x) * PX, y, (p.y - CENTER.y) * PX)


## m: màn idx, có thể đã đổi luật (xem dare.gd).
func setup(idx: int, path_list: Array, m: Dictionary) -> void:
	level = idx
	map = m
	paths = path_list
	_kept = map.slots + (map.graves.at if map.has("graves") else [])
	_lamp_k = 0.0
	_lamp_tex = null
	for q in map.paths:
		_runs.append([q[0], q[0] + (q[0] - q[1]).normalized() * RUN])
		_runs.append([q[-1], q[-1] + (q[-1] - q[-2]).normalized() * RUN])
	_headless = DisplayServer.get_name() == "headless"
	cam = Camera3D.new()
	cam.near = 2.0
	cam.far = 90.0
	add_child(cam)
	add_child(scars)
	_place_camera(1.0)
	if _headless:
		is_ready = true
		return
	_lights()
	await _bake()
	_terrain()
	_scenery()
	_night()
	_push_blasts()   # vật liệu dùng chung giữa các màn: xoá vụ nổ còn sót của màn trước
	blobs = Blobs.new()
	add_child(blobs)
	blobs.setup(self, model("bridge", Props.bridge))
	_freeze()
	scars.setup(self)
	if not lite:
		_creases()
	var air := Ambience.new()
	add_child(air)
	air.setup(self, _trees, _huts)
	_air()
	is_ready = true


# ---------------------------------------------------------------- toạ độ

## Độ cao mặt đất (mét) tại toạ độ logic p.
func ground(p: Vector2) -> float:
	for b in map.bridges:
		var q: Vector2 = p - b
		if absf(q.x) < 54.0 and absf(q.y) < 46.0:
			return 0.05 + cos(clampf(q.x / 54.0, -1.0, 1.0) * PI / 2.0) * 0.16
	if _hdata.is_empty():
		return 0.0
	var u := (p - REGION.position) / REGION.size * Vector2(HRES) - Vector2(0.5, 0.5)
	var x := clampi(int(u.x), 0, HRES.x - 2)
	var y := clampi(int(u.y), 0, HRES.y - 2)
	var f := (u - Vector2(x, y)).clamp(Vector2.ZERO, Vector2.ONE)
	var i := y * HRES.x + x
	var a := lerpf(_hdata[i], _hdata[i + 1], f.x)
	var b2 := lerpf(_hdata[i + HRES.x], _hdata[i + HRES.x + 1], f.x)
	return lerpf(a, b2, f.y) * PX


func at(p: Vector2, up := 0.0) -> Vector3:
	return flat(p, ground(p) + up)


## Toạ độ logic → điểm trên khung giao diện 960×640. up tính bằng mét.
func to_screen(p: Vector2, up := 0.0) -> Vector2:
	return on_screen(at(p, up))


## Điểm 3D → điểm trên khung giao diện.
func on_screen(v: Vector3) -> Vector2:
	return cam.unproject_position(v) - pad


## Điểm trên màn hình → toạ độ logic trên mặt đất.
func to_logic(s: Vector2) -> Vector2:
	var o := cam.project_ray_origin(s + pad)
	var d := cam.project_ray_normal(s + pad)
	var y := 0.0
	var p := Vector2.ZERO
	for i in 5:
		var q := o + d * ((y - o.y) / d.y)
		p = Vector2(q.x, q.z) / PX + CENTER
		y = lerpf(y, ground(p), 0.8)
	return p


func _place_camera(k: float) -> void:
	_drift_k = move_toward(_drift_k, 1.0 if drift else 0.0, k * 0.35)
	var dk := smoothstep(0.0, 1.0, _drift_k)
	if gaze != Vector2.INF:
		_gaze_at = gaze
	_gaze_k = move_toward(_gaze_k, 0.0 if gaze == Vector2.INF else 1.0, k * 0.45)
	var gk := smoothstep(0.0, 1.0, _gaze_k)
	var z := lerpf(zoom, maxf(zoom, GAZE_ZOOM), gk)
	var room := Vector2(480, 320) * (1.0 - 1.0 / z)
	var p := pan.lerp((_gaze_at - CENTER).clamp(-room, room), gk)
	_zoom_now = lerpf(_zoom_now, z + 0.5 * dk, k)
	_pan_now = _pan_now.lerp(p + Vector2(sin(_drift_t * 0.09) * 120.0, cos(_drift_t * 0.07) * 50.0) * dk, k)
	if (keep_still or slow_sway) and not drift and absf(_zoom_now - zoom) < 0.002 and _pan_now.distance_to(pan) < 0.4 and dk == 0.0 and gk == 0.0:
		_zoom_now = zoom   # tới nơi thì đứng hẳn, để còn chụp ảnh nền
		_pan_now = pan
	var a := deg_to_rad(PITCH - (_zoom_now - 1.0) * 7.0)
	var dist := DIST / _zoom_now
	var look := Vector3(_pan_now.x * PX, 0.0, _pan_now.y * PX)
	var kick := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake * 0.012 if shake > 0.0 else Vector2.ZERO
	var jolt := Vector3.ZERO
	if (keep_still or slow_sway) and not drift and not gazing():
		_slide(kick * Vector2(1.0, cos(a)) / (dist * tan(deg_to_rad(cam.fov / 2.0))))
	else:
		_slide(Vector2.ZERO)
		if not keep_still:
			jolt = Vector3(kick.x, kick.y, 0)
	cam.position = look + Vector3(0, sin(a) * dist, cos(a) * dist) + jolt
	cam.rotation = Vector3(-a, 0, 0)
	# màn hình cao hơn 3:2 (tablet) thì mở góc nhìn dọc, để khung 960×640 ở giữa vẫn y nguyên
	cam.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(FOV / 2.0)) * (640.0 + pad.y * 2.0) / 640.0))


## Rung màn hình lúc đang dùng ảnh nền: máy quay đứng yên, chỉ xê cả khung hình đi vài điểm ảnh, nên ảnh nền vẫn dùng được, khỏi vẽ lại cảnh.
## by: xê bao nhiêu phần nửa chiều cao khung hình, theo máy quay (x sang phải, y lên trên).
var slid := Vector2.ZERO   # đã xê bao nhiêu, tính bằng phần của cả khung hình (y xuống dưới)

func _slide(by: Vector2) -> void:
	var size := Vector2(still.size()) if still != null else Vector2.ONE
	var px := (by * size.y / 2.0).round() if still != null and still.on else Vector2.ZERO   # tròn điểm ảnh, kẻo ảnh nền bị nhoè
	if px == Vector2.ZERO:
		if slid != Vector2.ZERO:
			slid = Vector2.ZERO
			cam.projection = Camera3D.PROJECTION_PERSPECTIVE
			still.slide(slid)
		return
	slid = Vector2(px.x, -px.y) / size
	var tall := 2.0 * cam.near * tan(deg_to_rad(cam.fov / 2.0))
	cam.set_frustum(tall, px * tall / size.y, cam.near, cam.far)
	still.slide(slid)


## Đưa máy quay tới đích ngay, bỏ đoạn lướt.
func settle() -> void:
	drift = false
	_drift_k = 0.0
	gaze = Vector2.INF
	_gaze_k = 0.0
	_place_camera(1.0)


## Có đang dí máy quay vào trùm không.
func gazing() -> bool:
	return _gaze_k > 0.0 or gaze != Vector2.INF


func set_zoom(z: float, focus := Vector2.INF) -> void:
	zoom = clampf(z, 1.0, 2.2)
	if focus != Vector2.INF and zoom > 1.0:
		pan = pan.lerp(focus - CENTER, 0.25)
	clamp_pan()


## Chụm hai ngón: phóng to k lần, điểm `focus` trên bản đồ nằm yên dưới tay.
func pinch(k: float, focus: Vector2) -> void:
	var old := zoom
	zoom = clampf(zoom * k, 1.0, 2.2)
	pan = focus - CENTER - (focus - CENTER - pan) * old / zoom
	clamp_pan()


func clamp_pan() -> void:
	var m := Vector2(480, 320) * (1.0 - 1.0 / zoom)
	pan = pan.clamp(-m, m)


## Kéo bản đồ khi đang phóng to.
func drag(rel: Vector2) -> void:
	pan -= rel * 1.05 / zoom * Vector2(1.0, 1.25)
	clamp_pan()


## Vòng tầm bắn, vết cháy... vẽ thẳng lên địa hình (xem stage.gd).
func set_decals(v: PackedVector4Array, c: PackedVector4Array) -> void:
	if _ground_mat == null:
		return
	var n := v.size()
	_ground_mat.set_shader_parameter("dec_n", n)
	if n > 0:
		v.resize(24)
		c.resize(24)
		_ground_mat.set_shader_parameter("dec", v)
		_ground_mat.set_shader_parameter("dec_col", c)
	if still != null:
		still.set_decals(v, c, n)


## Vụ nổ bán kính R tại p làm cây cỏ quanh đó ngả ra rồi đu đưa tắt dần.
func shake_trees(p: Vector2, R: float) -> void:
	if _headless:
		return
	var c := flat(p)
	_blasts.append(Vector4(c.x, c.z, R * PX * 2.5, 0.0))
	if _blasts.size() > 4:
		_blasts.pop_front()
	_push_blasts()


## Gió hợp với cách vẽ đang dùng. Cây lay nhanh mà ảnh nền chỉ chụp 8 lần mỗi giây thì hai ảnh hoà vào nhau thành hai hình, mép lá nhấp nháy:
## lúc đó cho gió chậm và êm. Mức không đung đưa thì cây đứng yên cả khi vẽ thẳng, kẻo mỗi lần kéo bản đồ là cây nhảy sang thế khác.
const AIR := {"live": Vector3(1.5, 1.0, 0.45), "slow": Vector3(0.9, 1.0, 0.0), "none": Vector3(1.5, 0.0, 0.0)}

var _aloft := false   # lần chỉnh gió trước máy quay có đang lượn ngoài menu không: ở đó cảnh vẽ thẳng nên cây cứ lay

func _air() -> void:
	_aloft = drift
	var v: Vector3 = AIR.none if keep_still and not drift else (AIR.slow if slow_sway else AIR.live)
	for m in _windy:
		m.set_shader_parameter("breeze", v)


## Có vụ nổ vừa làm cây ngả mạnh.
func blown() -> bool:
	return _blasts.any(func(b: Vector4) -> bool: return b.w < 0.6)


func _push_blasts() -> void:
	var v := PackedVector4Array(_blasts)
	v.resize(4)
	for m in _windy:
		m.set_shader_parameter("blast_n", _blasts.size())
		if not _blasts.is_empty():
			m.set_shader_parameter("blast", v)


func _process(delta: float) -> void:
	_drift_t += delta
	if not _blasts.is_empty():
		for i in range(_blasts.size() - 1, -1, -1):
			_blasts[i].w += delta
			if _blasts[i].w > SHAKE_T:
				_blasts.remove_at(i)
		_push_blasts()
	if _water != null and map.has("ford"):
		_level = move_toward(_level, WATER_HIGH if flood else WATER_LOW, delta * 3.2)
		_water.position.y = _level * PX
		for l in _lotus:
			l.position.y = _level * PX
		_water.mesh.material.set_shader_parameter("level", _level)
	if _aloft != drift:
		_air()
	_place_camera(1.0 - exp(-delta * 9.0))
	if still != null:
		still.follow(delta)


# ---------------------------------------------------------------- dựng cảnh

## Mép bóng luôn làm mềm một chút: tắt đi thì mái ngói, mái rơm nổi sọc tối.
static func _soft(s: DirectionalLight3D) -> void:
	s.shadow_blur = 0.8
	s.shadow_bias = 0.04
	s.shadow_normal_bias = 1.2


## Nắng gắt hơn, bóng râm sâu hơn khi bật Ánh sáng đẹp; bóng khe đã lo phần chuyển.
func _tone() -> void:
	var mood: Dictionary = NIGHT if map.night else MOOD[map.theme]
	var k: Vector2 = Vector2.ONE if not rich else (RICH_NIGHT if map.night else RICH_LIGHT[map.theme])
	_sun.light_energy = mood.sun_e * k.x
	# nắng ngày bớt vàng một chút: đất đã vàng sẵn, thêm nắng vàng nữa thì người với đất lẫn vào nhau
	_sun.light_color = mood.sun if not rich else (_moon("sun") if map.night else (mood.sun as Color).lerp(Color("#fff6ea"), 0.55))
	_env.ambient_light_color = _moon("amb") if rich and map.night else mood.amb
	_env.ambient_light_energy = mood.amb_e * k.y
	_env.tonemap_white = 1.75 if rich else 1.6
	_env.glow_intensity = 0.7 if rich else 0.55
	_env.glow_hdr_threshold = 1.05 if rich else 1.15


## Tấm phủ màn hình làm tối các khe, xem crease.gdshader.
func _creases() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/crease.gdshader")
	mat.render_priority = -128   # vẽ trước nước, khói, tia sáng
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 2.0
	q.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0)
	mi.visible = rich
	_extra.append(mi)
	add_child(mi)


## Sỏi viền mép đường, quanh bệ trụ. Có hạt giống riêng, nên bật hay tắt thì cây cối khác vẫn y chỗ cũ.
func _trim(th: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 977 + level
	var stones := []
	for i in 9000:
		var p := Vector2(rng.randf_range(-120, 1080), rng.randf_range(-160, 700))
		var near := _slot_near(p)
		if near < 31.0 or _water_near(p) < 5.0:
			continue
		var d := _road_near(p)
		if d < 21.0 or (d > 36.0 and near > 44.0 and rng.randf() < 0.72):
			continue
		var h := ground(p)
		if h < -0.02 or absf(ground(p + Vector2(5, 0)) - h) > 0.1 or absf(ground(p + Vector2(0, 5)) - h) > 0.1:
			continue
		if rng.randf() > (0.16 if th != 4 else 0.5):
			continue
		stones.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.10, 0.24)), flat(p, h - 0.005)))
	var n := get_child_count()
	_many(model("rock%d" % th, Props.basalt if th == 4 else (func(k): Props.rock(k, th == 2)), 0.0, 3), stones, false)
	for c in get_children().slice(n):
		c.visible = rich
		_extra.append(c)


## Đồng cỏ từng lá (blade.gdshader), chỗ dày chỗ thưa, cao dần khi xa đường. Thay cho cỏ kiểu tấm ảnh khi bật Ánh sáng đẹp.
func _meadow(th: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 311 + level
	var lush := FastNoiseLite.new()
	lush.seed = level
	lush.frequency = 0.011
	# hỏi đường, ô xây, mép nước ở lưới thưa rồi nội suy: hỏi từng bụi cỏ thì vào màn chậm thấy rõ
	const CELL := 12.0
	const ROOM := Rect2(-216, -204, 1392, 1020)
	var w := int(ROOM.size.x / CELL) + 2
	var near := PackedFloat32Array()
	for y in int(ROOM.size.y / CELL) + 2:
		for x in w:
			var p := ROOM.position + Vector2(x, y) * CELL
			near.append(minf(_road_near(p) - 25.0, minf(_slot_near(p) - 31.0, _water_near(p) - 7.0)))
	var many: int = [15000, 13000, 1500, 13000, 700, 13000][th]
	var xs := []
	for i in many * 3:
		if xs.size() >= many:
			break
		var p := ROOM.position + Vector2(rng.randf() * ROOM.size.x, rng.randf() * ROOM.size.y)
		var g := (p - ROOM.position) / CELL
		var a := int(g.y) * w + int(g.x)
		var f := Vector2(fmod(g.x, 1.0), fmod(g.y, 1.0))
		var room := lerpf(lerpf(near[a], near[a + 1], f.x), lerpf(near[a + w], near[a + w + 1], f.x), f.y)
		if room < 0.0 or th == 0 and _in_paddy(p):
			continue
		var thick := lush.get_noise_2d(p.x, p.y) * 0.5 + 0.5
		if rng.randf() > smoothstep(0.22, 0.62, thick) + (0.35 if room < 12.0 else 0.0):
			continue
		var h := ground(p)
		if h < -0.02 or absf(ground(p + Vector2(5, 0)) - h) > 0.10 or absf(ground(p + Vector2(0, 5)) - h) > 0.10:
			continue
		var s := rng.randf_range(0.75, 1.15) * lerpf(0.62, 1.25, thick) * lerpf(0.72, 1.0, smoothstep(0.0, 26.0, room))
		xs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s)), flat(p, h - 0.01)))
	if _blade == null:   # một vật liệu dùng cho mọi màn
		_blade = ShaderMaterial.new()
		_blade.shader = load("res://shaders/blade.gdshader")
		_windy.append(_blade)
	var m := _blade
	m.set_shader_parameter("color_map", _bakes[level].ct)
	m.set_shader_parameter("tip", [Color("#c9cf62"), Color("#93b04a"), Color("#c0ad78"), Color("#97a552"), Color("#8a5f44"), Color("#7fa06a")][th])
	m.set_shader_parameter("tip_mix", [0.24, 0.24, 0.72, 0.24, 0.55, 0.26][th])
	var n := get_child_count()
	_many(Plants.blades(), xs, false)
	for c in get_children().slice(n):
		c.material_override = m
		c.visible = rich
		_extra.append(c)


## Lúa cấy theo hàng trên các thửa: mạ thưa ở thửa ngập, lúa non và lúa chín dày kín.
func _crops() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 59 + level
	var lots := [[], [], []]
	var gap := Vector2(6.0, 8.0)
	var from := Vector2(-216, -204)
	for j in int(1020 / gap.y):
		for i in int(1392 / gap.x):
			var p := from + Vector2(i + 0.5 * (j % 2), j) * gap + Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-0.9, 0.9))
			var c := _paddy(p)
			var k := 0 if c.r > 0.75 else (1 if c.g > 0.6 else (2 if c.b > 0.6 else -1))
			if k < 0 or k == 0 and (j % 2 == 1 or hash(Vector2i(p / 150.0)) % 3 == 0):   # có thửa mới bừa xong, chưa cấy
				continue
			var s: float = rng.randf_range(0.85, 1.15) * [0.85, 0.95, 1.15][k]
			lots[k].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s * [0.50, 0.62, 0.70][k], s, s * [0.50, 0.62, 0.70][k])), flat(p, ground(p) - 0.01)))
	for k in 3:
		if _crop_mats.size() <= k:
			var m := ShaderMaterial.new()
			m.shader = load("res://shaders/blade.gdshader")
			m.set_shader_parameter("foot", [Color("#5c8a2e"), Color("#4c7426"), Color("#8a7426")][k])
			m.set_shader_parameter("tip", [Color("#a5d653"), Color("#93c244"), Color("#e6bf4c")][k])
			m.set_shader_parameter("foot_mix", 0.9)
			m.set_shader_parameter("tip_mix", 0.92)
			_crop_mats.append(m)
			_windy.append(m)
		_crop_mats[k].set_shader_parameter("color_map", _bakes[level].ct)
		var n := get_child_count()
		_many(Plants.blades(), lots[k], false)
		for c in get_children().slice(n):
			c.material_override = _crop_mats[k]
			c.visible = rich
			_extra.append(c)


func _lights() -> void:
	var mood: Dictionary = NIGHT if map.night else MOOD[map.theme]
	var sun := DirectionalLight3D.new()
	sun.look_at_from_position(Vector3(-7, 12, 6.5), Vector3.ZERO)
	sun.light_color = mood.sun
	sun.shadow_enabled = shadows and shadow_q > 1
	sun.shadow_opacity = 0.82
	_soft(sun)
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 48.0   # máy quay đã cách mặt đất 36,5: gần hơn thì bóng nhạt mất ở nửa trên bản đồ
	add_child(sun)
	_sun = sun
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = mood.sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = mood.amb
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = mood.fog
	env.fog_depth_begin = 39.0 if not map.fog else 29.0   # màn sương: cả cảnh nhạt đi, càng xa càng mờ
	env.fog_depth_end = 60.0 if not map.fog else 58.0
	env.fog_density = 0.85
	env.glow_enabled = glow
	_env = env
	env.glow_bloom = 0.02
	_tone()
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.05
	env.adjustment_contrast = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


## Tuyết trắng ăn màu trăng nhiều nhất nên trăng ở đó nhạt hơn, kẻo cả cảnh xanh lè.
func _moon(k: String) -> Color:
	return (MOON[k] as Color).lerp(Color("#c8cfe4"), 0.5 if map.theme == 2 else 0.0)


## Chia cảnh thành phần tĩnh và phần cử động. Gọi sau khi dựng xong cây cối, trước khi thả chim, khói.
func _freeze() -> void:
	for c in get_children():
		if c is GeometryInstance3D and c != _water and not (c is MeshInstance3D and _lotus.has(c)) and c.layers == 1:
			c.layers = 4
	still = Still.new()
	add_child(still)
	still.setup(self, _sun, _env, _bakes[level].ht)


## Đổi mức đồ hoạ giữa chừng.
func refresh() -> void:
	rev += 1
	if _sun != null:
		_sun.shadow_enabled = shadows and shadow_q > 1
		_soft(_sun)
	if blobs != null:
		blobs.refresh()
	for si in _tree_shadows:
		si.visible = shadows and shadow_q > 1
	for k in _mats:
		if k.begins_with("flag"):
			continue
		_mats[k].shader = _shader("leaf") if k.begins_with("leaf") else _toon_shader()
	if _ground_mat != null:
		_ground_mat.shader = _shader("terrain")
		_water_mat.shader = _shader("water3d")
	for c in _extra:
		c.visible = rich
	for c in _plain:
		c.visible = not rich
	if _env != null:
		_env.glow_enabled = glow
		_tone()
	_air()
	if is_ready:   # đang dựng cảnh thì setup tự thắp sau khi có đủ nhà
		_night()


## Màn đêm có Ánh sáng đẹp thì thắp đèn: dựng tấm ảnh quầng sáng rồi báo cho mọi vật liệu. Màn khác thì tắt.
func _night() -> void:
	if _headless:
		return
	var want: bool = map.night and rich
	if want and _lamp_view == null:
		_lamp_view = Lamps.make(REGION)
		add_child(_lamp_view)
		_lamp_view.get_child(1).fixed = _hearths()
	if _lamp_view != null:
		_lamp_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if want else SubViewport.UPDATE_DISABLED
	_lamp_k = 1.0 if want else 0.0
	_lamp_tex = _lamp_view.get_texture() if want else null
	for m in _mats.values() + [_ground_mat, _water_mat, _blade] + _crop_mats:
		if m != null:
			_lamp_up(m)


func _exit_tree() -> void:
	if _lamp_view != null and _lamp_tex == _lamp_view.get_texture():   # màn sau chưa thắp đèn của nó thì gỡ tấm ảnh sắp mất này ra
		_lamp_k = 0.0
		_lamp_tex = null
		for m in _mats.values() + [_blade] + _crop_mats:
			if m != null:
				_lamp_up(m)


## Đèn đứng yên của cảnh: đuốc hai bên cổng, bếp lửa trong nhà, dung nham, miệng núi lửa.
func _hearths() -> Array:
	var out := []
	var across := Vector2.RIGHT.rotated(-PI / 2.0 * map.gate[1]) * 84.0
	for s in [-1.0, 1.0]:
		out.append([map.gate[0] + across * s, 150.0, Color(0.62, 0.34, 0.13)])
	for h in _huts:
		out.append([Vector2(h.x, h.z) / PX + CENTER + Vector2(0, 26), 125.0, Color(0.62, 0.36, 0.13)])
	if map.theme == 4:
		out.append([PEAK, 260.0, Color(0.55, 0.16, 0.03)])
		for q in map.water:
			for k in 3:
				out.append([q[0].lerp(q[1], k / 2.0), q[2] * 2.6 + 40.0, Color(0.34, 0.10, 0.02)])
	for p in _glows:   # nấm rừng già
		out.append([p, 64.0, Color(0.05, 0.26, 0.24)])
	return out


## Đèn của ván chơi: [chỗ, tầm, màu]. steady: phần đứng yên của chúng, đổi thì ảnh nền phải chụp lại.
func set_lamps(list: Array, steady: Array) -> void:
	if _lamp_view == null or _lamp_k == 0.0:
		return
	var pen = _lamp_view.get_child(1)
	pen.live = list if not keep_still else steady
	pen.queue_redraw()
	if steady != _lamp_sig:
		_lamp_sig = steady
		rev += 1


## Đang kéo, phóng bản đồ, hoặc vừa đổi mức: lúc này máy vẽ nặng hơn bình thường, đừng lấy làm số đo.
func unsettled() -> bool:
	return gazing() or ((keep_still or slow_sway) and still != null and not still.on)


func _params(m: ShaderMaterial) -> void:
	var segs := PackedVector4Array()
	for path in map.paths:
		for i in path.size() - 1:
			var from: Vector2 = path[i] if i > 0 else path[0] + (path[0] - path[1]).normalized() * RUN
			var to: Vector2 = path[i + 1]
			if i == path.size() - 2:   # qua cổng thành đường vẫn đi tiếp ra ngoài khung hình
				to += (to - path[i]).normalized() * RUN
			var s := Vector4(from.x, from.y, to.x, to.y)
			if not segs.has(s):
				segs.append(s)
	m.set_shader_parameter("seg_n", segs.size())
	segs.resize(40)
	m.set_shader_parameter("seg", segs)
	var w := PackedVector4Array()
	var wr := PackedFloat32Array()
	for q in map.water:
		w.append(Vector4(q[0].x, q[0].y, q[1].x, q[1].y))
		wr.append(q[2])
	m.set_shader_parameter("water_n", w.size())
	w.resize(8)
	wr.resize(8)
	m.set_shader_parameter("water", w)
	m.set_shader_parameter("water_r", wr)
	var sl := PackedVector2Array(map.slots)
	m.set_shader_parameter("slot_n", sl.size())
	sl.resize(20)
	m.set_shader_parameter("slots", sl)
	m.set_shader_parameter("theme", map.theme)
	if map.has("ford"):
		var fd: Array = map.ford
		m.set_shader_parameter("ford", Vector4(fd[0].x, fd[0].y, fd[1].x, fd[1].y))
	m.set_shader_parameter("road_extra", ROAD_EXTRA)
	m.set_shader_parameter("region_pos", REGION.position)
	m.set_shader_parameter("region_size", REGION.size)


func _bake_view(size: Vector2i, shader_path: String) -> SubViewport:
	var sv := SubViewport.new()
	sv.size = size
	sv.disable_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_DISABLED
	sv.render_target_clear_mode = SubViewport.CLEAR_MODE_NEVER   # các dải vẽ nối vào nhau
	var cut := Control.new()   # chỉ phần nằm trong khung này mới được vẽ, xem _paint
	cut.clip_contents = true
	var r := ColorRect.new()
	r.size = size
	var m := ShaderMaterial.new()
	m.shader = load(shader_path)
	_params(m)
	r.material = m
	cut.add_child(r)
	sv.add_child(cut)
	add_child(sv)
	return sv


func _baker(sv: SubViewport) -> ShaderMaterial:
	return sv.get_child(0).get_child(0).material


## Vẽ các ảnh nền, mỗi khung hình một dải ngang. Vẽ cả ảnh một lượt thì chip yếu (Adreno 610) làm quá hai giây,
## Android tưởng chip treo nên cắt luôn, game văng ra ngoài.
func _paint(views: Array, strips: int) -> void:
	for i in strips:
		for sv: SubViewport in views:
			var cut: Control = sv.get_child(0)
			var y0 := sv.size.y * i / strips
			cut.position.y = y0
			cut.size = Vector2(sv.size.x, sv.size.y * (i + 1) / strips - y0)
			cut.get_child(0).position.y = -y0
			sv.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
	for i in 2:
		await RenderingServer.frame_post_draw


func _bake() -> void:
	if not _bakes.has(level):
		var a := _bake_view(HRES, "res://shaders/terrain_height.gdshader")
		var big := Vector2i(2960, 2720) if not lite else Vector2i(2220, 2040)
		var grass := _bake_view(big, "res://shaders/terrain_grass.gdshader")
		var dirt := _bake_view(big, "res://shaders/terrain_dirt.gdshader")
		var b := _bake_view(big, "res://shaders/terrain_color.gdshader")
		_baker(b).set_shader_parameter("grass_in", grass.get_texture())
		_baker(b).set_shader_parameter("dirt_in", dirt.get_texture())
		await _paint([a, grass, dirt], STRIPS)
		await _paint([b], STRIPS)
		var raw := a.get_texture().get_image()
		raw.convert(Image.FORMAT_RGBA8)
		var src := raw.get_data()
		var out := PackedFloat32Array()
		out.resize(HRES.x * HRES.y)
		for i in out.size():
			out[i] = (src[i * 4] * 256.0 + src[i * 4 + 1]) / 65535.0 * 1024.0 - 64.0
		var hi := Image.create_from_data(HRES.x, HRES.y, false, Image.FORMAT_RF, out.to_byte_array())
		var ht := ImageTexture.create_from_image(hi)
		var made := []
		for mode in 2:
			var sv := _bake_view(b.size if mode == 0 else HRES * 2, "res://shaders/terrain_finish.gdshader")
			var fm := _baker(sv)
			fm.set_shader_parameter("height_map", ht)
			fm.set_shader_parameter("color_in", b.get_texture())
			fm.set_shader_parameter("texel", Vector2.ONE / Vector2(HRES))
			fm.set_shader_parameter("mode", mode)
			made.append(sv)
		await _paint(made, 4)
		var texs := []
		for sv in made:
			var im: Image = sv.get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			im.generate_mipmaps()
			texs.append(ImageTexture.create_from_image(im))
			sv.queue_free()
		_bakes[level] = {"h": hi, "hd": out, "ht": ht, "ct": texs[0], "nt": texs[1]}
		if map.theme == 0 and not lite:   # các thửa ruộng: ảnh cho shader, và cho code biết chỗ nào cấy lúa
			var pv := _bake_view(HRES * 2, "res://shaders/terrain_paddy.gdshader")
			await _paint([pv], 4)
			var im: Image = pv.get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			var pi: Image = im.duplicate()
			im.generate_mipmaps()
			_bakes[level].pt = ImageTexture.create_from_image(im)
			_bakes[level].pi = pi
			pv.queue_free()
		for sv in [a, b, grass, dirt]:
			sv.queue_free()
	else:
		# vừa dùng lại thì xếp xuống cuối hàng chờ dọn
		var again: Dictionary = _bakes[level]
		_bakes.erase(level)
		_bakes[level] = again
	while _bakes.size() > KEEP_BAKES:
		_bakes.erase(_bakes.keys()[0])
	hmap = _bakes[level].h
	_hdata = _bakes[level].hd


func _terrain() -> void:
	var pm := PlaneMesh.new()
	pm.size = REGION.size * PX
	pm.subdivide_width = 270 if not lite else 120
	pm.subdivide_depth = 250 if not lite else 110
	var mat := ShaderMaterial.new()
	mat.shader = _shader("terrain")
	mat.set_shader_parameter("height_map", _bakes[level].ht)
	mat.set_shader_parameter("color_map", _bakes[level].ct)
	mat.set_shader_parameter("normal_map", _bakes[level].nt)
	mat.set_shader_parameter("region_size", REGION.size)
	mat.set_shader_parameter("region_pos", REGION.position)
	mat.set_shader_parameter("cloud", Ambience.cloud(map))
	if _bakes[level].has("pt"):
		var mood: Dictionary = NIGHT if map.night else MOOD[map.theme]
		mat.set_shader_parameter("paddy_map", _bakes[level].pt)
		mat.set_shader_parameter("paddies", 1.0)
		mat.set_shader_parameter("sky", mood.sky if not map.night else Color("#a39fa6"))   # đêm thì soi ánh trăng, không thì ruộng nước đen kịt
		mat.set_shader_parameter("sun", mood.sun * mood.sun_e)
	_ground_mat = mat
	if not lite:
		mat.render_priority = 1   # vẽ đất sau cùng trong các vật đặc: chỗ bị nhà, cây, người che thì khỏi tính màu
	pm.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.position = flat(REGION.get_center())
	mi.custom_aabb = AABB(Vector3(-20, -2, -18), Vector3(40, 24, 36))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = 2   # đèn nhỏ không chiếu mặt đất, nếu không cả màn hình phải tính lại cho từng đèn
	add_child(mi)
	var far := MeshInstance3D.new()
	far.mesh = _rim()
	far.material_override = mat
	far.position = mi.position - Vector3(0, 0.03, 0)
	far.custom_aabb = AABB(Vector3(-50, -2, -48), Vector3(100, 24, 96))
	far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	far.layers = 2
	add_child(far)
	var wm := PlaneMesh.new()
	wm.size = REGION.size * PX
	var wmat := ShaderMaterial.new()
	wmat.shader = _shader("water3d")
	_water_mat = wmat
	var mood: Dictionary = NIGHT if map.night else MOOD[map.theme]
	wmat.set_shader_parameter("sky", (mood.sky as Color).darkened(0.12))
	wmat.set_shader_parameter("sun", mood.sun * mood.sun_e)
	wmat.set_shader_parameter("height_map", _bakes[level].ht)
	if map.theme == 1:
		wmat.set_shader_parameter("flow", Vector2(0.0, 0.5))
		wmat.set_shader_parameter("deep", Color("#2b5753"))
		wmat.set_shader_parameter("shallow", Color("#849f82"))
	elif map.theme == 2:
		wmat.set_shader_parameter("ice", 1.0)
		wmat.set_shader_parameter("deep", Color("#7fb6df"))
		wmat.set_shader_parameter("shallow", Color("#c8e6f7"))
	elif map.theme == 3:
		wmat.set_shader_parameter("deep", Color("#2f463a"))
		wmat.set_shader_parameter("shallow", Color("#75805a"))
	elif map.theme == 4:
		wmat.set_shader_parameter("lava", 1.0)
		wmat.set_shader_parameter("flow", Vector2(0.0, 0.22))
	elif map.theme == 5:
		if not map.bridges.is_empty():
			wmat.set_shader_parameter("flow", Vector2(0.0, 0.4))
		wmat.set_shader_parameter("deep", Color("#1c3a3f"))
		wmat.set_shader_parameter("shallow", Color("#56786e"))
	wm.material = wmat
	var wi := MeshInstance3D.new()
	wi.mesh = wm
	wi.position = flat(REGION.get_center(), WATER * PX)
	_water = wi
	wi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wi)


## Đất nối thêm ở sau và hai bên, lật gương mặt đất ra: màn hình dài thấy tới đó.
static func _rim() -> ArrayMesh:
	const N := 72
	const M := 20
	const OUT := 0.3
	var xs := []
	for i in M:
		xs.append(-OUT + OUT * i / M)
	for i in N:
		xs.append(float(i) / N)
	for i in M + 1:
		xs.append(1.0 + OUT * i / M)
	var ys := xs.slice(0, M + N + 1)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in ys:
		for x in xs:
			st.set_uv(Vector2(1.0 - absf(1.0 - absf(x)), absf(y)))
			st.add_vertex(Vector3((x - 0.5) * REGION.size.x * PX, 0, (y - 0.5) * REGION.size.y * PX))
	var w := xs.size()
	for j in ys.size() - 1:
		for i in w - 1:
			if j > M and i > M and i < M + N - 1:   # chỗ của mặt đất chính, chừa một ô gối lên nhau để không hở khe
				continue
			var a := j * w + i
			for k in [a, a + 1, a + w + 1, a, a + w + 1, a + w]:
				st.add_index(k)
	return st.commit()


func place(m: Mesh, p: Vector2, yaw := 0.0, scl := 1.0, up := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.position = at(p, up)
	mi.rotation.y = yaw
	mi.scale = Vector3.ONE * scl
	add_child(mi)
	return mi


## Đa cổ thụ của rừng già, lá sẫm hơn đa đầu làng.
static func _elder(k: Kit) -> void:
	Plants.banyan(k, Color("#34523a"))


## Nhà kiểu số n của vùng này. Vùng núi lửa không có nhà, chỉ còn tháp Chăm đổ.
func _house(n: int, p: Vector2, yaw: float, scl := 1.0) -> void:
	var kind: Array = [
		[["house_tile", Houses.three_bay.bind(true), 1.14], ["house_straw", Houses.three_bay.bind(false), 1.18]],
		[["house_stilt", Houses.stilt, 1.62]],
		[["house_earth", Houses.earthen, 1.26]],
		[["house_leaf", Houses.leaf_house, 1.28]],
		[["cham", Houses.cham, 0.0]],
		[["shrine", Houses.shrine, 0.0]],
	][map.theme]
	var q: Array = kind[n % kind.size()]
	var mi := place(model(q[0], q[1], 0.0, 17), p, yaw, scl)
	if q[2] > 0.0:
		_huts.append(mi.position + Vector3(0, (q[2] - 1.28) * scl, 0))   # khói bốc từ nóc


## Cây cối quanh nhà: cau trước sân, chuối sau hè, giếng, xuồng.
func _yard(p: Vector2, yaw: float, rng: RandomNumberGenerator) -> void:
	var things: Array = {
		0: [["areca", Plants.areca, 0.008, Vector2(-52, 6), 1.0], ["areca", Plants.areca, 0.008, Vector2(-44, -22), 0.88], ["banana", Plants.banana, 0.03, Vector2(46, -26), 0.9], ["well", Houses.well, 0.0, Vector2(58, 22), 0.85]],
		1: [["banana", Plants.banana, 0.03, Vector2(-46, -20), 0.95], ["areca", Plants.areca, 0.008, Vector2(48, -18), 0.95]],
		3: [["nipa", Plants.nipa, 0.03, Vector2(-46, -8), 1.0], ["nipa", Plants.nipa, 0.03, Vector2(44, -24), 0.85], ["boat", Houses.boat, 0.0, Vector2(20, 44), 1.0]],
	}.get(map.theme, [])
	for t in things:
		var at2: Vector2 = p + t[3].rotated(-yaw)
		if _road_near(at2) < 38.0 or _slot_near(at2) < 50.0 or _water_near(at2) < 14.0 or absf(ground(at2) - ground(p)) > 0.3 or _paddy(at2).r > 0.1:
			continue
		place(model(t[0], t[1], t[2], 6), at2, rng.randf() * TAU if t[0] != "boat" else yaw + 0.3, t[4])


func path_near(p: Vector2) -> float:
	var d := INF
	for q in paths:
		d = minf(d, q.far(p))
	for q in _runs:
		d = minf(d, Geometry2D.get_closest_point_to_segment(p, q[0], q[1]).distance_to(p))
	return d


## Như path_near nhưng tính cho đường đã nới rộng (dùng khi rải cây cối).
func _road_near(p: Vector2) -> float:
	return path_near(p) - ROAD_EXTRA


## Chỗ đặt nhà, trâu, đống rơm: không được nằm trên đường hay ô tháp.
func _clear_at(p: Vector2, r := 34.0) -> bool:
	return _road_near(p) > r + 25.0 and _slot_near(p) > r + 28.0


## Nhà cao tall (đơn vị logic) dựng ở p có che mất ô xây hay đường ở phía sau không.
func _hides(p: Vector2, tall: float) -> bool:
	for y in range(20, int(tall) + 1, 15):
		if _slot_near(p - Vector2(0, y)) < 62.0 or _road_near(p - Vector2(0, y)) < 50.0:
			return true
	return false


## Khoảng cách tới mép nước (âm = đang ở dưới nước).
func _water_near(p: Vector2) -> float:
	var d := INF
	for q in map.water:
		d = minf(d, Geometry2D.get_closest_point_to_segment(p, q[0], q[1]).distance_to(p) - q[2])
	return d


## Thửa ruộng ở p: r ngập nước, g lúa non, b lúa chín, cả ba bằng 0 là không phải ruộng.
func _paddy(p: Vector2) -> Color:
	if not _bakes[level].has("pi"):
		return Color.BLACK
	var im: Image = _bakes[level].pi
	var u := ((p - REGION.position) / REGION.size * Vector2(im.get_size())).floor()
	return im.get_pixelv(Vector2i(u).clamp(Vector2i.ZERO, im.get_size() - Vector2i.ONE))


func _in_paddy(p: Vector2, room := 0.0) -> bool:
	for o in [Vector2.ZERO] + ([] if room == 0.0 else [Vector2(room, 0), Vector2(-room, 0), Vector2(0, room), Vector2(0, -room)]):
		var c := _paddy(p + o)
		if c.r + c.g + c.b > 0.15:
			return true
	return false


func _slot_near(p: Vector2) -> float:
	var d := INF
	for s in _kept:
		d = minf(d, p.distance_to(s))
	return d


## Có lọt vào khung hình rộng nhất không (cây ngoài khung thì khỏi dựng).
func _in_frame(at: Vector3) -> bool:
	var s := on_screen(at)
	# tính theo màn hình chứ không theo cửa sổ: phóng ra toàn màn hình thì hai bên vẫn có cây
	var full := Vector2(DisplayServer.screen_get_size())
	var side := maxf(pad.x, clampf((640.0 * full.x / maxf(1.0, full.y) - 960.0) / 2.0, 0.0, 260.0))
	var tall := maxf(pad.y, clampf((960.0 * full.y / maxf(1.0, full.x) - 640.0) / 2.0, 0.0, 100.0))
	return s.x > -55.0 - side and s.x < 1015.0 + side and s.y > -25.0 - tall and s.y < 740.0 + tall


## plant: cây cỏ, thiên thạch phá được (bệ đá của ô xây thì không).
func _many(m: Mesh, xs: Array, shadow := true, plant := true) -> void:
	xs = xs.filter(func(x): return _in_frame(x.origin))
	if xs.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = m
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.layers = 2
	if not shadow or _shades.has(m):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var plot := {"mm": mm, "sm": null, "low": not (shadow and _shades.has(m)) or m.get_aabb().end.y < 0.7, "off": {},
		"at": PackedVector2Array(xs.map(func(x): return Vector2(x.origin.x, x.origin.z) / PX + CENTER))}
	if plant:
		plots.append(plot)
	if shadow and _shades.has(m):
		var sm := mm.duplicate() as MultiMesh
		sm.mesh = _shades[m]
		plot.sm = sm
		var si := MultiMeshInstance3D.new()
		si.multimesh = sm
		si.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		si.visible = shadows and shadow_q > 1
		_tree_shadows.append(si)
		add_child(si)


func _scenery() -> void:
	var th: int = map.theme
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242 + level
	var slots_xf := []
	for s in map.slots:
		# (bệ đá nằm yên cả khi có tháp ở trên)
		slots_xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), at(s)))
	_many(model("slot", Props.slot), slots_xf, true, false)
	place(model("gate", Houses.gate), map.gate[0], PI / 2.0 * map.gate[1], 1.0, 0.0)
	for b in map.bridges:
		var br := place(model("bridge", Props.bridge), b)
		br.position.y = 0.0
		br.scale.z = 1.42
	var start: Vector2 = map.paths[0][0]
	var near: Vector2 = map.paths[0][1]
	place(model("signpost", Props.signpost), start.lerp(near, 0.24) + Vector2(0, 42))

	# rừng cây: tránh đường, ô tháp, nước, và không che tầm nhìn đường phía sau
	var kinds := []
	match th:
		0:
			kinds.append([model("tree0_0", func(k): Plants.tree(k, Color("#5f7d3a"), Plants.BROAD), 0.012, 11), 1.0])
			kinds.append([model("tree0_1", func(k): Plants.tree(k, Color("#5a7836"), Plants.SMALL, 0.82, 0.86, Color("#f08a2c")), 0.012, 12), 0.95])
			kinds.append([model("tree0_2", func(k): Plants.tree(k, Color("#78894a"), Plants.SMALL, 1.22, 1.0), 0.012, 13), 1.0])
			kinds.append([model("bamboo", Plants.bamboo, 0.012, 5), 0.8])
			kinds.append([model("banana", Plants.banana, 0.03, 6), 0.95])
		1:
			for i in 3:
				kinds.append([model("bamboo%d" % i, Plants.bamboo, 0.012, 21 + i), 1.05])
			kinds.append([model("tree1", func(k): Plants.tree(k, Color("#4c6b39"), Plants.BROAD, 1.1, 1.1), 0.012, 31), 1.05])
			kinds.append([model("banana", Plants.banana, 0.03, 6), 0.95])
		3:
			for i in 2:
				kinds.append([model("mangrove%d" % i, Plants.mangrove, 0.008, 51 + i), 1.05])
			kinds.append([model("nipa", Plants.nipa, 0.03, 6), 1.0])
			kinds.append([model("dead_swamp", func(k): Plants.dead_tree(k, Color("#6b6152")), 0.0, 55), 1.15])
			kinds.append([model("reed", Plants.reed, 0.05, 56), 1.1])
		4:
			for i in 3:
				kinds.append([model("dead_ash%d" % i, func(k): Plants.dead_tree(k, Color("#332c2d"), i > 0), 0.0, 61 + i), 1.2])
			for i in 2:
				kinds.append([model("basalt%d" % i, Props.basalt, 0.0, 65 + i), 1.35])
		5:
			kinds.append([model("banyan", _elder, 0.008, 71), 1.12])
			kinds.append([model("tree5_0", func(k): Plants.tree(k, Color("#2c4a3a"), Plants.BROAD, 1.25, 1.12), 0.010, 72), 1.12])
			kinds.append([model("tree5_1", func(k): Plants.tree(k, Color("#3c5740"), Plants.SMALL, 1.35, 0.92), 0.010, 73), 1.05])
			kinds.append([model("dead_moss", func(k): Plants.dead_tree(k, Color("#5d6350")), 0.0, 74), 1.2])
			kinds.append([model("shrooms", Props.shrooms, 0.0, 75), 1.15])
		_:
			for i in 2:
				kinds.append([model("pine%d" % i, func(k): Plants.pine(k, true), 0.006, 41 + i), 1.1])
			kinds.append([model("pine_g", func(k): Plants.pine(k, false), 0.006, 43), 1.0])
	var lots := []
	for i in kinds.size():
		lots.append([])
	var used := []
	if map.made < 0:
		_landmarks(th, rng, used)
	for i in 9000:
		if used.size() >= [170, 230, 170, 210, 130, 190][th]:
			break
		var p := Vector2(rng.randf_range(-190, 1150), rng.randf_range(-330, 770))
		var s := rng.randf_range(0.78, 1.18)
		var inside := p.x > 0 and p.x < 960 and p.y > 0 and p.y < 640
		if _slot_near(p) < 66.0 or _slot_near(p - Vector2(0, 55)) < 50.0 or _water_near(p) < 30.0 or _road_near(p) < 50.0 or _road_near(p - Vector2(0, 45)) < 34.0:   # hỏi đường sau cùng vì lâu nhất
			continue
		if th == 4 and p.distance_to(PEAK) < 105.0:
			continue
		if th == 5 and (_slot_near(p - Vector2(0, 88)) < 58.0 or _road_near(p - Vector2(0, 85)) < 26.0 or map.made >= 0 and p.distance_to(ELDER) < 90.0):   # cây rừng già cao, tán rộng
			continue
		if p.distance_to(map.gate[0]) < 125.0 or used.any(func(q): return q.distance_to(p) < (44.0 if inside else 32.0)):
			continue
		var h := ground(p)
		if h < (0.02 if th == 3 else 0.05) or absf(ground(p + Vector2(9, 0)) - h) > 0.14 or absf(ground(p + Vector2(0, 9)) - h) > 0.14:
			continue
		if th == 0 and inside and h > 0.45 and rng.randf() < 0.55:
			continue
		if _in_paddy(p, 9.0):
			continue
		used.append(p)
		var kd := rng.randi_range(0, kinds.size() - 1)
		s *= kinds[kd][1]
		lots[kd].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.92, 1.12), s)), flat(p, h - 0.03)))
	for i in kinds.size():
		_many(kinds[i][0], lots[i])
		if th == 5 and i == 4:   # nấm tự sáng: soi luôn đất quanh nó
			for x in lots[i]:
				if _in_frame(x.origin):
					_glows.append(Vector2(x.origin.x, x.origin.z) / PX + CENTER)
			_glows = _glows.slice(0, 26)
		if i < 4:   # (loại thứ năm là chuối, sậy, nấm: không rụng lá)
			for x in lots[i]:
				if _in_frame(x.origin):
					_trees.append(x.origin)

	# núi đá vôi làm hậu cảnh
	for q in [[-60, -60, 0.8], [40, -120, 1.1], [330, -70, 0.7], [520, -130, 1.2], [600, -60, 0.6], [905, -100, 1.1], [1060, -20, 0.9], [-150, 330, 0.8]]:
		var kp := Vector2(q[0], q[1])
		if th == 4 and kp.distance_to(PEAK) < 190.0:
			continue   # chỗ của ngọn núi lửa
		if _road_near(kp) > 95.0:
			place(model("karst%d_%d" % [th, int(q[0]) % 3], func(k): Props.karst(k, th), 0.0, int(q[0]) % 3 + 9), kp, rng.randf() * TAU, q[2], -0.3)

	# đá, bụi, cỏ, hoa, lúa
	var bits := {"rock": [], "bush": [], "tuft": [], "tuft2": [], "f0": [], "f1": [], "f2": [], "rice": []}
	for i in 5200:
		var p := Vector2(rng.randf_range(-120, 1080), rng.randf_range(-160, 700))
		if _slot_near(p) < 44.0 or _water_near(p) < 9.0:
			continue
		var d := _road_near(p)
		if d < 29.0:
			continue
		var h := ground(p)
		var steep := maxf(absf(ground(p + Vector2(6, 0)) - h), absf(ground(p + Vector2(0, 6)) - h))
		if h < -0.02 or steep > 0.12:
			continue
		var r := rng.randf()
		var s := rng.randf_range(0.8, 1.5)
		var key := "tuft" if r < 0.42 else ("tuft2" if r < 0.74 else ("f%d" % rng.randi_range(0, 2) if r < 0.84 else ("bush" if r < 0.875 else ("rock" if r < 0.90 else "rice"))))
		if (key == "bush" or key == "rock") and (d < 42.0 or _slot_near(p) < 58.0):
			key = "tuft"
		if key == "rice" and (th != 0 or h < 0.4):
			continue
		if (th == 2 or th == 4) and key != "rock" and rng.randf() < (0.72 if th == 2 else 0.86):
			continue
		if key == "rock":
			s *= rng.randf_range(0.5, 1.0)
		if key[0] != "t" and key != "rice" and _in_paddy(p, 0.0 if key[0] == "f" else 7.0):
			continue
		bits[key].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), flat(p, h - 0.005)))
	var gc: Color = [Color("#8b8d4b"), Color("#667645"), Color("#9a9878"), Color("#6d7a45"), Color("#7a5f4a"), Color("#56704c")][th]
	_many(model("rock%d" % th, Props.basalt if th == 4 else (func(k): Props.rock(k, th == 2)), 0.0, 3), bits.rock)
	_many(model("bush%d" % th, func(k): Plants.bush(k, [Color("#69803c"), Color("#4b683b"), Color("#dfe9f8"), Color("#4d6338"), Color("#5a4038"), Color("#3d5b3f")][th]), 0.02, 4), bits.bush)
	var n := get_child_count()
	_many(model("tuft%d" % th, func(k): Plants.tuft(k, gc), 0.9, 5), bits.tuft, false)
	_many(model("tuftb%d" % th, func(k): Plants.tuft(k, gc.lightened(0.16)), 0.9, 6), bits.tuft2, false)
	var fc := [Color("#ffd94a"), Color("#ff8db0"), Color("#fdfaf0")] if th != 4 else [Color("#ff9a3a"), Color("#e0503a"), Color("#ffc46a")]
	if th == 5:
		fc = [Color("#b79cf5"), Color("#8fe6d2"), Color("#f1e8ff")]
	for i in 3:
		_many(model("fl%d_%d" % [th, i], func(k): Plants.tuft(k, gc, fc[i]), 0.5, 7 + i), bits["f%d" % i], false)
	if not lite:
		for c in get_children().slice(n):
			c.visible = not rich
			_plain.append(c)
		n = get_child_count()
		for i in 3:
			_many(model("bloom%d_%d" % [th, i], func(k): Plants.bloom(k, gc, fc[i]), 0.5, 7 + i), bits["f%d" % i], false)
		for c in get_children().slice(n):
			c.visible = rich
			_extra.append(c)
	n = get_child_count()
	_many(model("rice", Plants.rice, 0.7, 8), bits.rice, false)
	if not lite:
		for c in get_children().slice(n):
			c.visible = not rich
			_plain.append(c)
		if th == 0:
			_crops()
		_trim(th)
		_meadow(th)

	if th == 4:
		place(model("volcano", Props.volcano), PEAK, 0.35, PEAK_S, -0.4)
	elif th == 3:
		var rim := []
		for i in 90:
			# sậy viền quanh mép nước
			var w: Array = map.water[i % map.water.size()]
			var p: Vector2 = w[0].lerp(w[1], rng.randf()) + Vector2.from_angle(rng.randf() * TAU) * (float(w[2]) + rng.randf_range(4.0, 14.0))
			if _road_near(p) > 32.0 and _slot_near(p) > 48.0 and _water_near(p) > 0.0:
				rim.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.05)), at(p, -0.02)))
		_many(model("reed", Plants.reed, 0.05, 56), rim.slice(-60))
	if map.made < 0:
		if th != 2 and th != 4:
			_lotuses(rng)
		return
	# điểm nhấn của bản đồ vẽ tay
	if th == 0:
		for q in [[330, 95, 0.3], [700, 395, -0.5], [985, 440, -1.1]]:
			if _clear_at(Vector2(q[0], q[1])):
				_house(q[0] / 330, Vector2(q[0], q[1]), q[2])
		for q in [[372, 118], [300, 108], [668, 420], [60, 330], [430, 40], [60, 590]]:
			if _clear_at(Vector2(q[0], q[1]), 16.0):
				place(model("hay", Props.haystack), Vector2(q[0], q[1]), rng.randf() * TAU, 0.95)
		for q in [[395, 330, 0.4], [40, 385, 2.4], [735, 615, -0.6], [660, 60, 2.6]]:
			if _clear_at(Vector2(q[0], q[1]), 16.0):
				add_child(Buffalo.new(self, Vector2(q[0], q[1]), q[2], 0.95))
		for q in [[398, 190, true], [446, 204, true], [420, 212, false], [440, 183, false], [380, 203, false]]:
			place(model("lotus%s" % q[2], func(k): Props.lotus(k, q[2]), 0.0, 5), Vector2(q[0], q[1]), rng.randf() * TAU, 1.0).position.y = -7.0 * PX
	elif th == 1:
		for q in [[330, 60, 0.4], [900, 480, -0.8]]:
			_house(0, Vector2(q[0], q[1]), q[2])
		for q in [[400, 300, true], [412, 90, false], [408, 440, true], [396, 350, false]]:
			place(model("lotus%s" % q[2], func(k): Props.lotus(k, q[2]), 0.0, 5), Vector2(q[0], q[1]), rng.randf() * TAU, 1.0).position.y = -7.0 * PX
	elif th == 3:
		for q in [[395, 212, true], [440, 205, false], [420, 390, true], [385, 402, false], [450, 398, true], [105, 336, true], [925, 535, true], [900, 45, false]]:
			_lotus.append(place(model("lotus%s" % q[2], func(k): Props.lotus(k, q[2]), 0.0, 5), Vector2(q[0], q[1]), rng.randf() * TAU, 1.0))
		if _clear_at(Vector2(840, 150)):
			_house(0, Vector2(840, 150), -0.7)
			_yard(Vector2(840, 150), -0.7, rng)
	elif th == 5:
		place(model("banyan", _elder, 0.008, 71), ELDER, 0.6, 1.4)
		for q in [[440, 300, 0.85], [534, 306, 0.75], [486, 352, 0.85]]:
			place(model("shrooms", Props.shrooms, 0.0, 75), Vector2(q[0], q[1]), rng.randf() * TAU, q[2])
			_glows.append(Vector2(q[0], q[1]))
		for q in [[300, 560, 0.3], [880, 440, -0.7]]:
			if _clear_at(Vector2(q[0], q[1]), 16.0):
				_house(0, Vector2(q[0], q[1]), q[2])


## Nhà, trâu, đống rơm cho màn sinh sẵn: tự tìm chỗ trống. Chỗ đã đặt ghi vào used để cây né ra.
func _landmarks(th: int, rng: RandomNumberGenerator, used: Array) -> void:
	var want: Array = [
		[["hut", 2, 40.0], ["hay", 4, 18.0], ["buffalo", 3, 20.0]],
		[["hut", 2, 40.0]],
		[["hut", 2, 40.0]],
		[["hut", 2, 40.0], ["buffalo", 2, 20.0]],
		[["hut", 2, 34.0]],
		[["hut", 2, 32.0], ["elder", 2, 40.0]],
	][th]
	for w in want:
		var left: int = w[1]
		for i in 400:
			if left == 0:
				break
			var p := Vector2(rng.randf_range(50, 910), rng.randf_range(60, 600))
			if not _clear_at(p, w[2]) or _water_near(p) < 46.0 or (w[0] == "hut" and _hides(p, 90.0 if th == 4 else 50.0)) or (w[0] == "elder" and _hides(p, 95.0)) or p.distance_to(map.gate[0]) < 150.0 or used.any(func(q): return q.distance_to(p) < 74.0):
				continue
			if w[0] != "buffalo" and _in_paddy(p, w[2]) and i < 330:   # nhà, đống rơm đừng đứng giữa ruộng; hết chỗ thì đành chịu
				continue
			var h := ground(p)
			var tilt := 0.0
			for o in [Vector2(24, 0), Vector2(-24, 0), Vector2(0, 24), Vector2(0, -24)]:
				tilt = maxf(tilt, absf(ground(p + o) - h))
			if tilt > 0.16:
				continue
			left -= 1
			used.append(p)
			if w[0] == "hut":
				for o in [Vector2(36, 0), Vector2(-36, 0), Vector2(0, 36), Vector2(56, 20), Vector2(-50, -8)]:
					used.append(p + o)
				var yaw := rng.randf_range(-0.6, 0.6)
				_house(left, p, yaw)
				_yard(p, yaw, rng)
				continue
			if w[0] == "elder":
				place(model("banyan", _elder, 0.008, 71), p, rng.randf() * TAU, 1.5)
				continue
			if w[0] == "buffalo":
				add_child(Buffalo.new(self, p, rng.randf() * TAU, 0.95))
				continue
			place(model("hay", Props.haystack), p, rng.randf() * TAU, 0.95)


## Sen nổi trên ao và khúc sông trong khung hình, chừa gầm cầu.
func _lotuses(rng: RandomNumberGenerator) -> void:
	for q in map.water:
		for i in 5:
			var p: Vector2 = q[0].lerp(q[1], rng.randf()) + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, q[2] * 0.5)
			if p.y < 20.0 or p.y > 630.0 or map.bridges.any(func(b): return absf(b.y - p.y) < 58.0):
				continue
			var bloom := i < 2
			var mi := place(model("lotus%s" % bloom, func(k): Props.lotus(k, bloom), 0.0, 5), p, rng.randf() * TAU, 1.0)
			mi.position.y = -7.0 * PX
			if map.has("ford"):
				_lotus.append(mi)
