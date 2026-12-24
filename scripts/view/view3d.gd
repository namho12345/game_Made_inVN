extends Node3D
## Toàn bộ phần hình 3D: địa hình, cảnh vật, camera, ánh sáng và quy đổi toạ độ.
## Luật chơi chạy trên mặt phẳng logic 960×640; ở đây 1 đơn vị logic = PX mét.

const Kit = preload("res://scripts/view/mesh_kit.gd")
const Props = preload("res://scripts/view/props3d.gd")
const Buffalo = preload("res://scripts/view/buffalo.gd")
const Levels = preload("res://scripts/levels.gd")
const ToonShader = preload("res://shaders/toon.gdshader")
const InkShader = preload("res://shaders/ink.gdshader")
const Ambience = preload("res://scripts/view/ambience.gd")

const PX := 0.025
const CENTER := Vector2(480, 326)
const REGION := Rect2(-260, -460, 1480, 1360)
const HRES := Vector2i(740, 680)
const PITCH := 50.0
const FOV := 26.0
## Đường rộng thêm mỗi bên từng này đơn vị (nửa bề ngang gốc là 25).
const ROAD_EXTRA := 11.0
const DIST := 36.5
const WATER := -7.0
const WATER_LOW := -10.5
const WATER_HIGH := -1.7
## Núi lửa ở hậu cảnh: chỗ đứng và cỡ.
var _lotus: Array[MeshInstance3D] = []   # sen nổi theo mực nước
const PEAK := Vector2(765, 22)
const PEAK_S := 0.52

## Bảng màu ánh sáng theo chủ đề bản đồ.
const MOOD := [
	{"sun": Color("#ffedc4"), "sun_e": 1.12, "amb": Color("#a9c8ee"), "amb_e": 0.46, "sky": Color("#bfe0ee"), "fog": Color("#e4e2d3"), "fog_d": 0.010},
	{"sun": Color("#ffe2a8"), "sun_e": 1.05, "amb": Color("#8fbcc9"), "amb_e": 0.46, "sky": Color("#b6cac0"), "fog": Color("#bdc9b9"), "fog_d": 0.016},
	{"sun": Color("#fff0dc"), "sun_e": 0.86, "amb": Color("#9db8ea"), "amb_e": 0.44, "sky": Color("#cfdcf0"), "fog": Color("#d5e1f4"), "fog_d": 0.016},
	{"sun": Color("#ffe9b8"), "sun_e": 0.92, "amb": Color("#86a9a4"), "amb_e": 0.50, "sky": Color("#93a596"), "fog": Color("#a0b09c"), "fog_d": 0.02},
	{"sun": Color("#ffc79a"), "sun_e": 1.10, "amb": Color("#a08cae"), "amb_e": 0.55, "sky": Color("#5a3a3c"), "fog": Color("#7a4a42"), "fog_d": 0.016},
]

## Đêm trăng: thay cho bảng màu theo chủ đề ở những màn đánh đêm.
const NIGHT := {"sun": Color("#a9c0ff"), "sun_e": 0.8, "amb": Color("#7f97d6"), "amb_e": 0.62, "sky": Color("#1b2645"), "fog": Color("#2c3a63"), "fog_d": 0.016}
## Chỉ giữ địa hình của vài màn chơi gần nhất, mỗi màn tốn vài chục MB.
const KEEP_BAKES := 3
## Cây rung sau một vụ nổ chừng này giây.
const SHAKE_T := 1.4

static var _bakes := {}
static var _mats := {}
static var _meshes := {}
static var _windy: Array[ShaderMaterial] = []   # vật liệu biết đung đưa (cây, cỏ, lúa)

var level := 0
var map: Dictionary
var cam: Camera3D
var hmap: Image
var paths: Array = []
var is_ready := false
var zoom := 1.0
var pan := Vector2.ZERO
var shake := 0.0
## Màn menu: máy quay lượn chậm quanh cảnh.
var drift := false
var _drift_t := 0.0
var _drift_k := 0.0
var _ground_mat: ShaderMaterial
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
var _trees: Array = []   # gốc các cây có lá, để thả lá rụng


static func toon(wind := 0.0, glow := 0.0) -> ShaderMaterial:
	var key := "%f/%f" % [wind, glow]
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = ToonShader
		m.set_shader_parameter("wind", wind)
		m.set_shader_parameter("glow", glow)
		_mats[key] = m
		if wind > 0.0:
			_windy.append(m)
	return _mats[key]


## Vật liệu của người và quái: như toon() nhưng tươi hơn một chút và có viền mực.
static func living() -> ShaderMaterial:
	if not _mats.has("living"):
		var m := ShaderMaterial.new()
		m.shader = ToonShader
		m.set_shader_parameter("pop", 1.0)
		var ink := ShaderMaterial.new()
		ink.shader = InkShader
		m.next_pass = ink
		_mats["living"] = m
	return _mats["living"]


## Dựng mô hình một lần rồi dùng lại. fn(kit) thêm hình vào kit.
static func model(key: String, fn: Callable, wind := 0.0, seed_value := 1) -> ArrayMesh:
	if not _meshes.has(key):
		var k := Kit.new(seed_value)
		fn.call(k)
		_meshes[key] = k.mesh(toon(wind))
	return _meshes[key]


static func flat(p: Vector2, y := 0.0) -> Vector3:
	return Vector3((p.x - CENTER.x) * PX, y, (p.y - CENTER.y) * PX)


func setup(idx: int, path_list: Array) -> void:
	level = idx
	map = Levels.get_level(idx)
	paths = path_list
	_headless = DisplayServer.get_name() == "headless"
	cam = Camera3D.new()
	cam.fov = FOV
	cam.near = 2.0
	cam.far = 90.0
	add_child(cam)
	_place_camera(1.0)
	if _headless:
		is_ready = true
		return
	_lights()
	await _bake()
	_terrain()
	_scenery()
	_push_blasts()   # vật liệu dùng chung giữa các màn: xoá vụ nổ còn sót của màn trước
	var air := Ambience.new()
	add_child(air)
	air.setup(self, _trees, _huts)
	is_ready = true


# ---------------------------------------------------------------- toạ độ

## Độ cao mặt đất (mét) tại toạ độ logic p.
func ground(p: Vector2) -> float:
	for b in map.bridges:
		var q: Vector2 = p - b
		if absf(q.x) < 54.0 and absf(q.y) < 46.0:
			return 0.05 + cos(clampf(q.x / 54.0, -1.0, 1.0) * PI / 2.0) * 0.16
	if hmap == null:
		return 0.0
	var u := (p - REGION.position) / REGION.size * Vector2(HRES) - Vector2(0.5, 0.5)
	var x := clampi(int(u.x), 0, HRES.x - 2)
	var y := clampi(int(u.y), 0, HRES.y - 2)
	var f := (u - Vector2(x, y)).clamp(Vector2.ZERO, Vector2.ONE)
	var a := lerpf(hmap.get_pixel(x, y).r, hmap.get_pixel(x + 1, y).r, f.x)
	var b2 := lerpf(hmap.get_pixel(x, y + 1).r, hmap.get_pixel(x + 1, y + 1).r, f.x)
	return lerpf(a, b2, f.y) * PX


func at(p: Vector2, up := 0.0) -> Vector3:
	return flat(p, ground(p) + up)


## Toạ độ logic → điểm trên khung giao diện 960×640. up tính bằng mét.
func to_screen(p: Vector2, up := 0.0) -> Vector2:
	return cam.unproject_position(at(p, up))


## Điểm trên màn hình → toạ độ logic trên mặt đất.
func to_logic(s: Vector2) -> Vector2:
	var o := cam.project_ray_origin(s)
	var d := cam.project_ray_normal(s)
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
	_zoom_now = lerpf(_zoom_now, zoom + 0.5 * dk, k)
	_pan_now = _pan_now.lerp(pan + Vector2(sin(_drift_t * 0.09) * 120.0, cos(_drift_t * 0.07) * 50.0) * dk, k)
	var a := deg_to_rad(PITCH - (_zoom_now - 1.0) * 7.0)
	var dist := DIST / _zoom_now
	var look := Vector3(_pan_now.x * PX, 0.0, _pan_now.y * PX)
	var jolt := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shake * 0.012
	cam.position = look + Vector3(0, sin(a) * dist, cos(a) * dist) + jolt
	cam.rotation = Vector3(-a, 0, 0)


## Đưa máy quay tới đích ngay, bỏ đoạn lướt.
func settle() -> void:
	drift = false
	_drift_k = 0.0
	_place_camera(1.0)


func set_zoom(z: float, focus := Vector2.INF) -> void:
	zoom = clampf(z, 1.0, 2.2)
	if focus != Vector2.INF and zoom > 1.0:
		pan = pan.lerp(focus - CENTER, 0.25)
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
	_ground_mat.set_shader_parameter("dec_n", v.size())
	if v.size() > 0:
		v.resize(24)
		c.resize(24)
		_ground_mat.set_shader_parameter("dec", v)
		_ground_mat.set_shader_parameter("dec_col", c)


## Vụ nổ bán kính R tại p làm cây cỏ quanh đó ngả ra rồi đu đưa tắt dần.
func shake_trees(p: Vector2, R: float) -> void:
	if _headless:
		return
	var c := flat(p)
	_blasts.append(Vector4(c.x, c.z, R * PX * 2.5, 0.0))
	if _blasts.size() > 4:
		_blasts.pop_front()
	_push_blasts()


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
	_place_camera(1.0 - exp(-delta * 9.0))


# ---------------------------------------------------------------- dựng cảnh

func _lights() -> void:
	var mood: Dictionary = NIGHT if map.night else MOOD[map.theme]
	var sun := DirectionalLight3D.new()
	sun.look_at_from_position(Vector3(-7, 12, 6.5), Vector3.ZERO)
	sun.light_color = mood.sun
	sun.light_energy = mood.sun_e
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.82
	sun.shadow_blur = 0.8
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 48.0
	add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = mood.sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = mood.amb
	env.ambient_light_energy = mood.amb_e
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 1.6
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = mood.fog
	env.fog_depth_begin = 39.0
	env.fog_depth_end = 60.0
	env.fog_density = 0.85
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.02
	env.glow_hdr_threshold = 1.15
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.05
	env.adjustment_contrast = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


func _params(m: ShaderMaterial) -> void:
	var segs := PackedVector4Array()
	for path in map.paths:
		for i in path.size() - 1:
			var s := Vector4(path[i].x, path[i].y, path[i + 1].x, path[i + 1].y)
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
	sv.render_target_update_mode = SubViewport.UPDATE_ONCE
	var r := ColorRect.new()
	r.size = size
	var m := ShaderMaterial.new()
	m.shader = load(shader_path)
	_params(m)
	r.material = m
	sv.add_child(r)
	add_child(sv)
	return sv


func _bake() -> void:
	if not _bakes.has(level):
		var a := _bake_view(HRES, "res://shaders/terrain_height.gdshader")
		var b := _bake_view(Vector2i(2960, 2720), "res://shaders/terrain_color.gdshader")
		for i in 3:
			await RenderingServer.frame_post_draw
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
			var fm: ShaderMaterial = sv.get_child(0).material
			fm.set_shader_parameter("height_map", ht)
			fm.set_shader_parameter("color_in", b.get_texture())
			fm.set_shader_parameter("texel", Vector2.ONE / Vector2(HRES))
			fm.set_shader_parameter("mode", mode)
			made.append(sv)
		for i in 3:
			await RenderingServer.frame_post_draw
		var texs := []
		for sv in made:
			var im: Image = sv.get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			im.generate_mipmaps()
			texs.append(ImageTexture.create_from_image(im))
			sv.queue_free()
		_bakes[level] = {"h": hi, "ht": ht, "ct": texs[0], "nt": texs[1]}
		a.queue_free()
		b.queue_free()
	else:
		# vừa dùng lại thì xếp xuống cuối hàng chờ dọn
		var again: Dictionary = _bakes[level]
		_bakes.erase(level)
		_bakes[level] = again
	while _bakes.size() > KEEP_BAKES:
		_bakes.erase(_bakes.keys()[0])
	hmap = _bakes[level].h


func _terrain() -> void:
	var pm := PlaneMesh.new()
	pm.size = REGION.size * PX
	pm.subdivide_width = 270
	pm.subdivide_depth = 250
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/terrain.gdshader")
	mat.set_shader_parameter("height_map", _bakes[level].ht)
	mat.set_shader_parameter("color_map", _bakes[level].ct)
	mat.set_shader_parameter("normal_map", _bakes[level].nt)
	mat.set_shader_parameter("region_size", REGION.size)
	mat.set_shader_parameter("region_pos", REGION.position)
	mat.set_shader_parameter("cloud", Ambience.cloud(map))
	_ground_mat = mat
	pm.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.position = flat(REGION.get_center())
	mi.custom_aabb = AABB(Vector3(-20, -2, -18), Vector3(40, 24, 36))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = 2   # đèn nhỏ không chiếu mặt đất, nếu không cả màn hình phải tính lại cho từng đèn
	add_child(mi)
	var wm := PlaneMesh.new()
	wm.size = REGION.size * PX
	var wmat := ShaderMaterial.new()
	wmat.shader = load("res://shaders/water3d.gdshader")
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
	wm.material = wmat
	var wi := MeshInstance3D.new()
	wi.mesh = wm
	wi.position = flat(REGION.get_center(), WATER * PX)
	_water = wi
	wi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wi)


func place(m: Mesh, p: Vector2, yaw := 0.0, scl := 1.0, up := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.position = at(p, up)
	mi.rotation.y = yaw
	mi.scale = Vector3.ONE * scl
	add_child(mi)
	if m == _meshes.get("hut"):
		_huts.append(mi.position)
	return mi


func path_near(p: Vector2) -> float:
	var d := INF
	for q in paths:
		d = minf(d, q.nearest(p).dist)
	return d


## Như path_near nhưng tính cho đường đã nới rộng (dùng khi rải cây cối).
func _road_near(p: Vector2) -> float:
	return path_near(p) - ROAD_EXTRA


## Chỗ đặt nhà, trâu, đống rơm: không được nằm trên đường hay ô tháp.
func _clear_at(p: Vector2, r := 34.0) -> bool:
	return _road_near(p) > r + 25.0 and _slot_near(p) > r + 28.0


## Khoảng cách tới mép nước (âm = đang ở dưới nước).
func _water_near(p: Vector2) -> float:
	var d := INF
	for q in map.water:
		d = minf(d, Geometry2D.get_closest_point_to_segment(p, q[0], q[1]).distance_to(p) - q[2])
	return d


func _slot_near(p: Vector2) -> float:
	var d := INF
	for s in map.slots:
		d = minf(d, p.distance_to(s))
	return d


## Có lọt vào khung hình rộng nhất không (cây ngoài khung thì khỏi dựng).
func _in_frame(at: Vector3) -> bool:
	var s := cam.unproject_position(at)
	return s.x > -55.0 and s.x < 1015.0 and s.y > -25.0 and s.y < 740.0


func _many(m: Mesh, xs: Array, shadow := true) -> void:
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
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _scenery() -> void:
	var th: int = map.theme
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242 + level
	for s in map.slots:
		# (bệ đá nằm yên cả khi có tháp ở trên)
		place(model("slot", Props.slot), s, rng.randf() * TAU)
	place(model("gate", Props.gate), map.gate[0], PI / 2.0 * map.gate[1], 1.0, 0.0)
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
			for i in 3:
				var c: Color = [Color("#64793f"), Color("#8c8447"), Color("#506a43")][i]
				kinds.append([model("tree0_%d" % i, func(k): Props.round_tree(k, c, i == 1), 0.012, 11 + i), 1.0])
			kinds.append([model("bamboo", Props.bamboo, 0.012, 5), 0.8])
			kinds.append([model("banana", Props.banana, 0.03, 6), 0.95])
		1:
			for i in 3:
				kinds.append([model("bamboo%d" % i, Props.bamboo, 0.012, 21 + i), 1.05])
			kinds.append([model("tree1", func(k): Props.round_tree(k, Color("#4a653f")), 0.012, 31), 1.05])
			kinds.append([model("banana", Props.banana, 0.03, 6), 0.95])
		3:
			for i in 3:
				kinds.append([model("mangrove%d" % i, Props.mangrove, 0.008, 51 + i), 1.05])
			kinds.append([model("dead_swamp", func(k): Props.dead_tree(k, Color("#6b6152")), 0.0, 55), 1.15])
			kinds.append([model("reed", Props.reed, 0.05, 56), 1.1])
		4:
			for i in 3:
				kinds.append([model("dead_ash%d" % i, func(k): Props.dead_tree(k, Color("#332c2d"), i > 0), 0.0, 61 + i), 1.2])
			for i in 2:
				kinds.append([model("basalt%d" % i, Props.basalt, 0.0, 65 + i), 1.35])
		_:
			for i in 2:
				kinds.append([model("pine%d" % i, func(k): Props.pine(k, true), 0.006, 41 + i), 1.1])
			kinds.append([model("pine_g", func(k): Props.pine(k, false), 0.006, 43), 1.0])
	var lots := []
	for i in kinds.size():
		lots.append([])
	var used := []
	if map.made < 0:
		_landmarks(th, rng, used)
	for i in 9000:
		if used.size() >= [170, 230, 170, 210, 130][th]:
			break
		var p := Vector2(rng.randf_range(-190, 1150), rng.randf_range(-330, 770))
		var s := rng.randf_range(0.78, 1.18)
		var inside := p.x > 0 and p.x < 960 and p.y > 0 and p.y < 640
		if _road_near(p) < 50.0 or _road_near(p - Vector2(0, 45)) < 34.0 or _slot_near(p) < 66.0 or _slot_near(p - Vector2(0, 55)) < 50.0 or _water_near(p) < 30.0:
			continue
		if th == 4 and p.distance_to(PEAK) < 105.0:
			continue
		if p.distance_to(map.gate[0]) < 125.0 or used.any(func(q): return q.distance_to(p) < (44.0 if inside else 32.0)):
			continue
		var h := ground(p)
		if h < (0.02 if th == 3 else 0.05) or absf(ground(p + Vector2(9, 0)) - h) > 0.14 or absf(ground(p + Vector2(0, 9)) - h) > 0.14:
			continue
		if th == 0 and inside and h > 0.45 and rng.randf() < 0.55:
			continue
		used.append(p)
		var kd := rng.randi_range(0, kinds.size() - 1)
		s *= kinds[kd][1]
		lots[kd].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.92, 1.12), s)), flat(p, h - 0.03)))
	for i in kinds.size():
		_many(kinds[i][0], lots[i])
		if i < 4:   # (loại thứ năm là chuối, sậy: không rụng lá)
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
		var d := _road_near(p)
		if d < 29.0 or _slot_near(p) < 44.0 or _water_near(p) < 9.0:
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
		bits[key].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), flat(p, h - 0.005)))
	var gc: Color = [Color("#8b8d4b"), Color("#667645"), Color("#9a9878"), Color("#6d7a45"), Color("#7a5f4a")][th]
	_many(model("rock%d" % th, Props.basalt if th == 4 else (func(k): Props.rock(k, th == 2)), 0.0, 3), bits.rock)
	_many(model("bush%d" % th, func(k): Props.bush(k, [Color("#69763d"), Color("#4b633e"), Color("#dfe9f8"), Color("#4d5f38"), Color("#5a4038")][th]), 0.02, 4), bits.bush)
	_many(model("tuft%d" % th, func(k): Props.tuft(k, gc), 0.9, 5), bits.tuft, false)
	_many(model("tuftb%d" % th, func(k): Props.tuft(k, gc.lightened(0.16)), 0.9, 6), bits.tuft2, false)
	var fc := [Color("#ffd94a"), Color("#ff8db0"), Color("#fdfaf0")] if th != 4 else [Color("#ff9a3a"), Color("#e0503a"), Color("#ffc46a")]
	for i in 3:
		_many(model("fl%d_%d" % [th, i], func(k): Props.tuft(k, gc, fc[i]), 0.5, 7 + i), bits["f%d" % i], false)
	_many(model("rice", Props.rice, 0.7, 8), bits.rice, false)

	if map.made < 0:
		if th != 2:
			_lotuses(rng)
		return
	# điểm nhấn của bản đồ vẽ tay
	if th == 0:
		for q in [[330, 95, 0.3], [700, 395, -0.5], [985, 440, -1.1]]:
			if _clear_at(Vector2(q[0], q[1])):
				place(model("hut", Props.hut), Vector2(q[0], q[1]), q[2], 1.05)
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
			place(model("hut", Props.hut), Vector2(q[0], q[1]), q[2], 1.05)
		for q in [[400, 300, true], [412, 90, false], [408, 440, true], [396, 350, false]]:
			place(model("lotus%s" % q[2], func(k): Props.lotus(k, q[2]), 0.0, 5), Vector2(q[0], q[1]), rng.randf() * TAU, 1.0).position.y = -7.0 * PX
	elif th == 3:
		for q in [[395, 212, true], [440, 205, false], [420, 390, true], [385, 402, false], [450, 398, true], [105, 336, true], [925, 535, true], [900, 45, false]]:
			_lotus.append(place(model("lotus%s" % q[2], func(k): Props.lotus(k, q[2]), 0.0, 5), Vector2(q[0], q[1]), rng.randf() * TAU, 1.0))
		for i in 90:
			# sậy viền quanh mép nước
			var w: Array = map.water[i % map.water.size()]
			var p: Vector2 = w[0].lerp(w[1], rng.randf()) + Vector2.from_angle(rng.randf() * TAU) * (float(w[2]) + rng.randf_range(4.0, 14.0))
			if _road_near(p) > 32.0 and _slot_near(p) > 48.0 and _water_near(p) > 0.0:
				bits.f0.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.05)), at(p, -0.02)))
		_many(model("reed", Props.reed, 0.05, 56), bits.f0.slice(-60))
		if _clear_at(Vector2(840, 150)):
			place(model("hut", Props.hut), Vector2(840, 150), -0.7, 1.0)
	elif th == 4:
		place(model("volcano", Props.volcano), PEAK, 0.35, PEAK_S, -0.4)


## Nhà, trâu, đống rơm cho màn sinh sẵn: tự tìm chỗ trống. Chỗ đã đặt ghi vào used để cây né ra.
func _landmarks(th: int, rng: RandomNumberGenerator, used: Array) -> void:
	var want := [["hut", 2, 40.0], ["hay", 4, 18.0], ["buffalo", 3, 20.0]]
	if th == 1:
		want = [["hut", 2, 40.0]]
	elif th == 2:
		want = []
	for w in want:
		var left: int = w[1]
		for i in 400:
			if left == 0:
				break
			var p := Vector2(rng.randf_range(50, 910), rng.randf_range(60, 600))
			if not _clear_at(p, w[2]) or _water_near(p) < 46.0 or p.distance_to(map.gate[0]) < 150.0 or used.any(func(q): return q.distance_to(p) < 74.0):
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
				for o in [Vector2(30, 0), Vector2(-30, 0), Vector2(0, 34)]:
					used.append(p + o)
			if w[0] == "buffalo":
				add_child(Buffalo.new(self, p, rng.randf() * TAU, 0.95))
				continue
			var fn: Callable = {"hut": Props.hut, "hay": Props.haystack}[w[0]]
			place(model(w[0], fn), p, rng.randf_range(-0.9, 0.9) if w[0] == "hut" else rng.randf() * TAU, 1.05 if w[0] == "hut" else 0.95)


## Sen nổi trên ao và khúc sông trong khung hình, chừa gầm cầu.
func _lotuses(rng: RandomNumberGenerator) -> void:
	for q in map.water:
		for i in 5:
			var p: Vector2 = q[0].lerp(q[1], rng.randf()) + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, q[2] * 0.5)
			if p.y < 20.0 or p.y > 630.0 or map.bridges.any(func(b): return absf(b.y - p.y) < 58.0):
				continue
			var bloom := i < 2
			place(model("lotus%s" % bloom, func(k): Props.lotus(k, bloom), 0.0, 5), p, rng.randf() * TAU, 1.0).position.y = -7.0 * PX
