extends Node
## Chụp mô hình 3D thành ảnh biểu tượng cho giao diện: tháp (5 dạng), quái, tướng. Chụp một lần lúc mở game.

const V = preload("res://scripts/view/view3d.gd")
const Actor = preload("res://scripts/view/actor.gd")
const Towers = preload("res://scripts/view/towers3d.gd")
const Crew = preload("res://scripts/view/crew.gd")
const Data = preload("res://scripts/data.gd")
const Heroes = preload("res://scripts/heroes.gd")
const Emblems = preload("res://scripts/view/emblems3d.gd")

const COLS := 8
const CELL := 256
const GAP := 13
const M := 3.0   # mỗi ô rộng M mét
## Biểu tượng chiêu và nút lệnh: bảng riêng, ô nhỏ hơn vì chỉ hiện cỡ nhỏ.
const SMALL := 128
const SMALL_COLS := 13
const SMALL_M := 2.3
## Phóng to hai loại trụ thấp cho đầy ô, theo dáng.
const AID := {"drum": [1.5, 1.35, 1.12, 1.1, 1.3], "poison": [1.45, 1.25, 1.15, 1.4, 1.3], "spike": [1.4, 1.2, 1.1, 1.2, 1.1]}

var tex: ImageTexture
var small: ImageTexture
var _at := {}


func build() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var keys := []
	for k in Data.TOWERS:
		for L in 5:
			keys.append("%s_%d" % [k, L])
	for k in Data.ENEMIES:
		keys.append(k)
	for id in Heroes.ORDER:
		for n in ["", "_2", "_3"]:
			keys.append(Heroes.HEROES[id].look + n)
			keys.append("")   # chừa ô trống vì vũ khí dài thò sang bên
	keys.append("reinf")
	var rows := ceili(float(keys.size()) / COLS)
	var sv := SubViewport.new()
	sv.size = Vector2i(COLS, 1) * CELL   # chụp từng hàng: chụp cả bảng một lượt thì chip yếu làm quá giờ, Android cắt, văng game
	sv.own_world_3d = true
	sv.transparent_bg = true
	sv.msaa_3d = Viewport.MSAA_4X
	sv.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(sv)
	var root := Node3D.new()
	sv.add_child(root)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = M
	cam.far = 120.0
	var tilt := deg_to_rad(24.0)
	cam.rotation.x = -tilt
	cam.position = Vector3(0, sin(tilt), cos(tilt)) * 50.0
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#b9cdf0")
	env.ambient_light_energy = 0.55
	cam.environment = env
	root.add_child(cam)
	var sun := DirectionalLight3D.new()
	sun.look_at_from_position(Vector3(-5, 7, 8), Vector3.ZERO)
	sun.light_energy = 1.15
	sun.light_color = Color("#fff0d0")
	root.add_child(sun)
	# trải mô hình trên mặt phẳng vuông góc hướng nhìn để không che nhau
	var up := cam.basis.y
	for i in keys.size():
		var c := i % COLS
		var r := i / COLS
		var k: String = keys[i]
		if k == "":
			continue
		_at[k] = Rect2(c * CELL, r * CELL, CELL, CELL)
		var at := Vector3((c - COLS / 2.0 + 0.5) * M, 0, 0) + up * ((rows / 2.0 - r - 0.5) * M)
		if i < Data.TOWERS.size() * 5:
			var t := Towers.build(k.get_slice("_", 0), int(k.get_slice("_", 1)))
			root.add_child(t)
			t.scale = Vector3.ONE * 0.99
			t.position = at - up * 1.18
			t.rotation.y = -0.35
			if k.begins_with("artillery"):   # bệ thấp nên phóng to cho đầy ô
				t.scale *= 1.2
				t.position += up * 0.22
			elif AID.has(k.get_slice("_", 0)):
				var z: float = AID[k.get_slice("_", 0)][int(k.get_slice("_", 1))]
				t.scale *= z
				t.position += up * (z - 1.0) * 0.6
			_people(t, k.get_slice("_", 0), int(k.get_slice("_", 1)))
			if t.get_meta("parts").has("lamp"):
				t.get_meta("parts").lamp.visible = false
		else:
			var a = Actor.new()
			root.add_child(a)
			var look: String = Data.ENEMIES[k].get("look", k) if Data.ENEMIES.has(k) else k
			if k == "bat":
				Actor.Bat._rng.seed = 2   # đúng lúc cánh dang cao
			a.setup(look, Vector3.ZERO, 0.45)
			Actor.Bat._rng.randomize()
			a._born = 1.0
			var face := -0.5 if Actor.Cast.base(k) == "hero" else 0.45   # đại đao dài, quay sang trái cho mũi đao lọt trong ô
			a.yaw = face
			a.scl = {"wolf": 2.6, "wolfking": 2.6, "bat": 2.15, "chief": 1.06, "ogre": 0.95, "king": 0.88, "golem": 0.92, "serpent": 1.15, "yeti": 0.92, "yetling": 0.78, "warder": 0.92, "digger": 1.1, "witch": 0.94, "wisp": 1.9, "bull": 0.94, "treant": 0.82, "hero": 0.9, "hero_van": 0.94, "hero_hac": 0.98}.get(Actor.Cast.base(k), 1.05)
			a.tick(0.02, at - up * (0.1 if k == "bat" else (1.08 if k == "witch" else 1.22)), 0.0, face)
	await RenderingServer.frame_post_draw
	var home := cam.position
	var img: Image
	for r in rows:
		cam.position = home + up * ((rows / 2.0 - r - 0.5) * M)
		sv.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		var row := sv.get_texture().get_image()
		if img == null:
			img = Image.create_empty(COLS * CELL, rows * CELL, false, row.get_format())
		img.blit_rect(row, Rect2i(Vector2i.ZERO, row.get_size()), Vector2i(0, r * CELL))
	# vũ khí, chân đế thò sang ô bên: xoá sạch mép từng ô
	for i in keys.size():
		if keys[i] != "":
			var o := Vector2i(i % COLS, i / COLS) * CELL
			for r in [Rect2i(0, 0, CELL, GAP), Rect2i(0, CELL - GAP, CELL, GAP), Rect2i(0, 0, GAP, CELL), Rect2i(CELL - GAP, 0, GAP, CELL)]:
				img.fill_rect(Rect2i(o + r.position, r.size), Color(0, 0, 0, 0))
	img.generate_mipmaps()
	var first := ImageTexture.create_from_image(img)
	for n in root.get_children():
		if n != cam and n != sun:
			n.queue_free()
	await _build_small(sv, root, cam)
	tex = first   # có bảng này nghĩa là đã vẽ xong hết
	sv.queue_free()


## Chụp các biểu tượng nhỏ, cũng từng hàng một.
func _build_small(sv: SubViewport, root: Node3D, cam: Camera3D) -> void:
	var keys: Array = Emblems.KEYS
	var rows := ceili(float(keys.size()) / SMALL_COLS)
	sv.size = Vector2i(SMALL_COLS, 1) * SMALL
	cam.size = SMALL_M
	cam.rotation = Vector3.ZERO
	cam.position = Vector3(0, 0, 50)
	for i in keys.size():
		var at := Vector2i(i % SMALL_COLS, i / SMALL_COLS)
		_at[keys[i]] = Rect2(Vector2(at) * SMALL, Vector2(SMALL, SMALL))
		var n := MeshInstance3D.new()
		n.mesh = V.model("em_" + keys[i], func(k): Emblems.build(k, keys[i]))
		n.position = Vector3((at.x - SMALL_COLS / 2.0 + 0.5) * SMALL_M, -at.y * SMALL_M, 0)
		n.rotation = Vector3(0.16, -0.20, 0)   # nghiêng nhẹ cho thấy bề dày
		root.add_child(n)
	var img: Image
	for r in rows:
		cam.position.y = -r * SMALL_M
		sv.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		var row := sv.get_texture().get_image()
		if img == null:
			img = Image.create_empty(SMALL_COLS * SMALL, rows * SMALL, false, row.get_format())
		img.blit_rect(row, Rect2i(Vector2i.ZERO, row.get_size()), Vector2i(0, r * SMALL))
	for i in keys.size():
		var o := Vector2i(i % SMALL_COLS, i / SMALL_COLS) * SMALL
		for r in [Rect2i(0, 0, SMALL, 3), Rect2i(0, SMALL - 3, SMALL, 3), Rect2i(0, 0, 3, SMALL), Rect2i(SMALL - 3, 0, 3, SMALL)]:
			img.fill_rect(Rect2i(o + r.position, r.size), Color(0, 0, 0, 0))
	img.generate_mipmaps()
	small = ImageTexture.create_from_image(img)


## Bảng ảnh chứa biểu tượng `key`.
func _sheet(key: String) -> ImageTexture:
	return small if Emblems.KEYS.has(key) else tex


## Mỗi ô của biểu tượng này rộng bao nhiêu điểm ảnh.
func cell(key: String) -> int:
	return SMALL if Emblems.KEYS.has(key) else CELL


## Biểu tượng tháp cũng có người đứng trong, giống ngoài trận.
func _people(t: Node3D, kind: String, look: int) -> void:
	if kind == "barracks":
		return
	var r := {"crew": [], "yaw": 0.6}
	Crew.make(kind, look, t, r)
	var P: Dictionary = t.get_meta("parts")
	if P.has("turn"):
		P.turn.rotation.y = -r.yaw
		if P.has("rack"):
			P.rack.rotation.y = -r.yaw
	for a in r.crew:
		a.tick(0.02, a.position, 0.0, 0.8 if kind == "archer" or kind == "mage" else a.yaw)


## Vẽ biểu tượng `key` vào ô vuông tâm c, nửa cạnh r.
func draw(ci: CanvasItem, key: String, c: Vector2, r: float, tint := Color.WHITE, xf := Transform2D.IDENTITY) -> void:
	var sheet := _sheet(key)
	if sheet == null or not _at.has(key):
		return
	ci.draw_set_transform_matrix(xf)
	ci.draw_texture_rect_region(sheet, Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), _at[key], tint)


## Ảnh rời để gắn vào nút / danh sách.
func atlas(key: String) -> Texture2D:
	var sheet := _sheet(key)
	if sheet == null or not _at.has(key):
		return null
	var a := AtlasTexture.new()
	a.atlas = sheet
	a.region = _at[key]
	return a
