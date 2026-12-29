extends SubViewport
## Dựng mô hình 3D của game vào một khung riêng cho các trang ngoài trận: cổng làng ở trang chính, tướng, trụ, quái ở trang riêng.
## Nền trong suốt; nơi dùng gắn material print() để ra hình in mộc bản. Chỉ có một khung, đổi trang thì đổi mô hình bên trong.

const V = preload("res://scripts/view/view3d.gd")
const Actor = preload("res://scripts/view/actor.gd")
const Towers = preload("res://scripts/view/towers3d.gd")
const Crew = preload("res://scripts/view/crew.gd")
const Houses = preload("res://scripts/view/houses3d.gd")
const Plants = preload("res://scripts/view/plants3d.gd")
const Props = preload("res://scripts/view/props3d.gd")
const Print = preload("res://shaders/print.gdshader")
const Woodcut = preload("res://scripts/woodcut.gd")
const Data = preload("res://scripts/data.gd")

## Con nào quá to hoặc quá nhỏ so với khung thì chỉnh lại, và nhấc lên cho vừa giữa khung.
const SIZES := {"wolf": 2.2, "wolfking": 2.2, "bat": 2.1, "chief": 0.88, "ogre": 0.92, "king": 0.85, "golem": 0.88, "serpent": 1.12, "yeti": 0.88, "yetling": 0.8, "warder": 0.9, "witch": 0.84, "wisp": 1.7, "bull": 0.86, "treant": 0.8}
const LIFT := {"bat": 0.62, "serpent": 0.3, "wolf": 0.15, "wolfking": 0.12, "wisp": 0.1}
const AID := {"drum": 1.25, "poison": 1.25, "artillery": 1.15, "wheel": 1.0, "mirror": 1.1}

var _cam: Camera3D
var _root: Node3D
var _acts: Array = []      # [nhân vật, chỗ đứng, hướng mặt]
var _what := ""
## Mức đồ hoạ thấp nhất: hai khung hình mới vẽ lại một lần, khử răng cưa ít hơn.
static var thrifty := false
var _live := false
var _off := false          # chạy --headless thì không có gì để chụp


func _ready() -> void:
	_off = DisplayServer.get_name() == "headless"
	own_world_3d = true
	transparent_bg = true
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	size = Vector2i(64, 64)
	if _off:
		return
	_cam = Camera3D.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#c3cfe2")
	env.ambient_light_energy = 0.60
	_cam.environment = env
	add_child(_cam)
	var sun := DirectionalLight3D.new()
	sun.look_at_from_position(Vector3(-6, 8, 9), Vector3.ZERO)
	sun.light_energy = 1.12
	sun.light_color = Color("#fff0d0")
	sun.shadow_enabled = true
	sun.shadow_blur = 0.6
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 40.0
	add_child(sun)
	_root = Node3D.new()
	add_child(_root)


## Mực in cho hình lấy từ khung này hoặc từ bảng biểu tượng. px: một điểm giao diện bằng mấy điểm ảnh.
static func print_mat(px: float, edge := 2.2, line := 0.75, ghost := Color(0, 0, 0, 0)) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Print
	m.set_shader_parameter("paper", Woodcut.Paper)
	m.set_shader_parameter("px", px)
	m.set_shader_parameter("edge", edge)
	m.set_shader_parameter("line", line)
	m.set_shader_parameter("ink", Woodcut.INK)
	m.set_shader_parameter("ghost", ghost)
	return m


## Tắt khung khi không trang nào dùng tới.
func rest() -> void:
	_live = false
	render_target_update_mode = SubViewport.UPDATE_DISABLED


## Bắt đầu một cảnh mới cỡ `area` (điểm giao diện). Trả về false nếu cảnh đó đang bày sẵn.
func _open(what: String, area: Vector2, px: float) -> bool:
	if _off:
		return false
	_live = true
	msaa_3d = Viewport.MSAA_2X if thrifty else Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var want := Vector2i(area * px)
	if size != want:
		size = want
	if what == _what:
		return false
	_what = what
	_acts.clear()
	for c in _root.get_children():
		c.queue_free()
	return true


## tall: khung cao gấp mấy lần khung chuẩn (tablet 4:3); mở góc nhìn theo thì hình không bị phóng to.
func _camera(at: Vector3, to: Vector3, fov: float, tall := 1.0) -> void:
	_cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	_cam.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(fov / 2.0)) * tall))
	_cam.near = 0.5
	_cam.far = 80.0
	_cam.look_at_from_position(at, to)


func _actor(key: String, at: Vector3, face: float, scl: float) -> void:
	var a = Actor.new()
	_root.add_child(a)
	V.fine = true
	a.setup(Data.ENEMIES[key].get("look", key) if Data.ENEMIES.has(key) else key, at, face)
	V.fine = false
	a._born = 1.0
	a.scl = scl
	a.tick(0.01, at, 0.0, face)
	_acts.append([a, at, face])


func _thing(key: String, fn: Callable, at: Vector3, yaw := 0.0, scl := 1.0, wind := 0.0, seed_value := 1) -> void:
	var m := MeshInstance3D.new()
	V.fine = true
	m.mesh = V.model(key, fn, wind, seed_value)
	V.fine = false
	m.position = at
	m.rotation.y = yaw
	m.scale = Vector3.ONE * scl
	_root.add_child(m)


## Trang chính: cổng làng, hai tướng đang chọn đứng to phía trước.
func home(looks: Array, area: Vector2, px: float) -> void:
	if not _open("home%s%s" % [",".join(looks), area], area, px):
		return
	_camera(Vector3(0, 2.0, 13.6), Vector3(0, 1.70, 0), 27.0, area.y / 640.0)
	_thing("menu_hill", func(k):
		k.ball(Vector3(1.6, -1.52, -0.6), Vector3(7.6, 1.6, 5.4), Color("#8b9a4e"), 40)
		k.ball(Vector3(1.5, -1.49, 0.9), Vector3(1.35, 1.6, 6.2), Color("#d9b577"), 30), Vector3.ZERO)
	_thing("gate", Houses.gate, Vector3(2.05, 0.0, -1.6), 0.0, 1.22)
	_thing("areca", Plants.areca, Vector3(-1.75, -0.12, -2.0), 0.3, 1.25, 0.008)
	_thing("banana", Plants.banana, Vector3(-1.35, -0.1, -0.6), 0.8, 1.05, 0.03, 6)
	_thing("bamboo", Plants.bamboo, Vector3(5.0, -0.25, -2.4), 0.2, 1.15, 0.012, 5)
	_thing("banana", Plants.banana, Vector3(4.65, -0.2, -0.7), 2.4, 0.9, 0.03, 6)
	_thing("hay", Props.haystack, Vector3(-0.55, 0.0, -0.9), 0.4, 1.1)
	for q in [[-2.6, 1.6, 1.0], [-0.9, 3.0, 0.9], [4.3, 1.8, 1.1], [3.7, 3.2, 0.9], [-1.9, 0.2, 1.2], [5.2, 0.6, 1.1], [0.5, 3.6, 0.7]]:
		_thing("menu_tuft", func(k): Plants.tuft(k, Color("#7f9a45")), Vector3(q[0], -0.02 - 0.012 * (q[0] - 1.6) * (q[0] - 1.6), q[1]), q[0] * 2.0, q[2] * 1.5, 0.9, 5)
	_actor(looks[0], Vector3(2.85, 0.04, 3.2), -0.85, 1.02)
	_actor(looks[1], Vector3(0.95, 0.04, 3.3), 0.30, 0.98)


## Một nhân vật đứng giữa khung.
## fresh: vừa thay đồ mới thì nảy lên, chớp sáng một cái.
func person(key: String, area: Vector2, px: float, fresh := false) -> void:
	if not _open("person" + key, area, px):
		return
	_camera(Vector3(0, 1.75, 9.0), Vector3(0, 1.02, 0), 17.5)
	var face := -0.5 if Actor.Cast.base(key) == "hero" else 0.42   # đại đao dài, quay sang trái thì lưỡi đao mới lọt trong khung
	_actor(key, Vector3(0, LIFT.get(key, 0.0), 0), face, SIZES.get(key, 1.0) * (0.84 if key.begins_with("hero") else 0.92))
	if fresh:
		_acts[-1][0]._born = 0.2
		_acts[-1][0]._flash = 1.0


## Một loại trụ ở dạng `look`, có người đứng trong như ngoài trận.
func tower(kind: String, look: int, area: Vector2, px: float) -> void:
	if not _open("tower%s%d" % [kind, look], area, px):
		return
	_camera(Vector3(0, 4.1, 9.0), Vector3(0, 1.10, 0), 18.0)
	V.fine = true
	var t: Node3D = Towers.build(kind, look)
	V.fine = false
	_root.add_child(t)
	t.rotation.y = -0.35
	t.scale = Vector3.ONE * AID.get(kind, 1.0)
	var parts: Dictionary = t.get_meta("parts")
	if parts.has("lamp"):
		parts.lamp.visible = false
	if kind == "barracks":
		return
	var r := {"crew": [], "yaw": 0.6}
	Crew.make(kind, look, t, r)
	if parts.has("turn"):
		parts.turn.rotation.y = -r.yaw
		parts.rack.rotation.y = -r.yaw
	for a in r.crew:
		_acts.append([a, a.position, 0.8 if kind == "archer" or kind == "mage" else a.yaw])


## Nhân vật thở, nghiêng ngó như lúc rảnh trong trận.
func _process(delta: float) -> void:
	if not _live:
		return
	if thrifty:
		render_target_update_mode = SubViewport.UPDATE_DISABLED if Engine.get_process_frames() % 2 else SubViewport.UPDATE_ONCE
	for q in _acts:
		if is_instance_valid(q[0]):
			q[0].tick(minf(delta, 0.05), q[1], 0.0, q[2])
