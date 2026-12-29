extends Node3D
## Bóng tròn mềm dưới chân mọi thứ, thay cho bóng đổ thật ở mức bóng Thấp: ít điểm ảnh thì bóng thật ra mép răng cưa,
## đĩa mờ nhìn dịu hơn mà cũng khỏi phải vẽ cả cảnh thêm một lượt để lấy bóng.

const V = preload("res://scripts/view/view3d.gd")
const Actor = preload("res://scripts/view/actor.gd")
const Buffalo = preload("res://scripts/view/buffalo.gd")
## Nắng chiếu xiên: thứ cao một mét thì bóng ngả đi chừng này (x, z), mét.
const LEAN := Vector2(0.20, -0.18)
const HOUSE := 0.80   # độ đậm
const TREE := 0.66
const FOLK := 0.95

var view
var _fixed: MultiMeshInstance3D
var _live: MultiMeshInstance3D
var _buf := PackedFloat32Array()
var _n := 0
var _feet := {}   # gốc cây (làm tròn) → số thứ tự đĩa bóng


## Gọi khi đã dựng xong nhà cửa, cây cối. `skip`: mô hình không có bóng (cầu).
func setup(v, skip: Mesh) -> void:
	view = v
	_fixed = _discs(4)
	_live = _discs(1)
	for c in view.get_children():
		if c is Buffalo:
			_lay(c.position, 0.62, 0.62, 0.0, 0.5, HOUSE)
		elif c is MeshInstance3D:
			if c.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON and c.mesh != skip and c.mesh is ArrayMesh:
				_under(c.mesh, c.transform, HOUSE, 1.28)
		elif c is MultiMeshInstance3D and c.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			var leafy: bool = c.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			for i in c.multimesh.instance_count:
				_feet[_key(c.multimesh.get_instance_transform(i).origin)] = _n
				_under(c.multimesh.mesh, c.multimesh.get_instance_transform(i), TREE if leafy else HOUSE, 0.98 if leafy else 1.28)
	_push(_fixed)
	refresh()


static func _key(at: Vector3) -> Vector2i:
	return Vector2i(roundi(at.x * 50.0), roundi(at.z * 50.0))


## Cây ở p (toạ độ bản đồ) vừa bị nhổ đi thì cất bóng của nó, mọc lại thì trả về.
func lift(p: Vector2, yes: bool) -> void:
	var i: int = _feet.get(_key(V.flat(p)), -1)
	if i >= 0:
		_fixed.multimesh.set_instance_color(i, Color(1, 1, 1, TREE if yes else 0.0))


func refresh() -> void:
	visible = V.shadow_q == 1


func _discs(layer: int) -> MultiMeshInstance3D:
	var q := PlaneMesh.new()
	q.size = Vector2.ONE * 2.0
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/blob.gdshader")
	mat.render_priority = -100   # nằm dưới khói, tia sáng, vòng tầm bắn
	q.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = q
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.layers = layer
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-40, -4, -40), Vector3(80, 20, 80))
	add_child(mi)
	return mi


## Đĩa bóng dưới một mô hình đứng yên, vừa theo bề ngang bề dọc của nó.
func _under(m: Mesh, x: Transform3D, dark: float, wide: float) -> void:
	var box := m.get_aabb()
	var s := x.basis.get_scale()
	var tall := box.end.y * s.y
	if tall < 0.28:   # lá sen, sỏi: dán sát đất rồi
		return
	var mid := x * Vector3(box.get_center().x, 0.0, box.get_center().z)
	_lay(mid, box.size.x * s.x * 0.5 * wide, box.size.z * s.z * 0.5 * wide, x.basis.get_euler().y, tall, dark)


## at: chỗ đứng; rx, rz: nửa bề ngang, bề dọc (mét); tall: cao bao nhiêu, càng cao bóng càng ngả theo nắng.
func _lay(at: Vector3, rx: float, rz: float, yaw: float, tall: float, dark: float, up := 0.0) -> void:
	var o := (LEAN * tall).limit_length(minf(rx, rz) * 0.45)
	var p := Vector2(at.x + o.x, at.z + o.y)
	var g := _ground(p) + 0.02
	# nghiêng theo mặt đất, lấy hai điểm cách nhau nửa bán kính
	var e := minf(rx, rz) * 0.5
	var dx := (_ground(p + Vector2(e, 0)) - _ground(p - Vector2(e, 0))) / (2.0 * e)
	var dz := (_ground(p + Vector2(0, e)) - _ground(p - Vector2(0, e))) / (2.0 * e)
	var b := Basis(Vector3.UP, yaw)
	var ax := b.x * rx
	var az := b.z * rz
	ax.y = clampf(ax.x * dx + ax.z * dz, -0.4 * rx, 0.4 * rx)
	az.y = clampf(az.x * dx + az.z * dz, -0.4 * rz, 0.4 * rz)
	_buf.append_array([ax.x, 0.0, az.x, p.x, ax.y, 1.0, az.y, g + up, ax.z, 0.0, az.z, p.y, 1.0, 1.0, 1.0, dark])
	_n += 1


func _ground(p: Vector2) -> float:
	return maxf(view.ground(p / V.PX + V.CENTER), -0.12)


func _push(to: MultiMeshInstance3D) -> void:
	var mm := to.multimesh
	if mm.instance_count < _n:
		mm.instance_count = _n + (24 if to == _live else 0)
	mm.visible_instance_count = _n
	if _n > 0:
		_buf.resize(mm.instance_count * 16)
		mm.buffer = _buf
	_buf.clear()
	_n = 0


## Mỗi khung hình: bóng của quân, quái, tướng và trụ.
func follow(stage) -> void:
	if not visible:
		return
	for id in stage._towers:
		var r: Dictionary = stage._towers[id]
		_lay(r.n.position, 0.98 * r.born, 0.98 * r.born, 0.0, 1.6, 0.72)
	for q in view.scars.logs:   # cây đổ thì bóng nằm dọc theo thân
		if not q.grow and not q.stands:
			var f: float = clampf(q.t / q.drop, 0.0, 1.0) * clampf(q.end + 1.0 - q.t, 0.0, 1.0)
			_lay(q.x.origin + Vector3(q.way.x, 0, q.way.y) * q.tall * 0.55, 0.42, q.tall * 0.55, atan2(q.way.x, q.way.y), 0.2, TREE * f)
	for q in stage._graves:
		_lay(q.at, 0.5, 0.42, 0.0, 0.5, HOUSE)
	for a in stage.get_children():
		if not a is Actor or not a.visible or not a.body.visible:
			continue
		var at: Vector3 = a.position
		var air := at.y - _ground(Vector2(at.x, at.z))
		var k := clampf(1.0 + air * 2.5, 0.0, 1.0) if air < 0.0 else 1.0 / (1.0 + air * 0.45)   # đang chui lên, chìm xuống thì mờ; bay cao thì nhạt
		if k < 0.03:
			continue
		var box: AABB = a.body.mesh.get_aabb()
		var rx: float
		var rz: float
		if a.beast:
			rz = maxf(box.size.x, box.size.z) * 0.52 * a.scl
			rx = clampf(minf(box.size.x, box.size.z) * 0.5 * a.scl, rz * 0.62, rz)
			if box.size.x > box.size.z:   # con dang cánh ngang
				var t := rx
				rx = rz
				rz = t
		else:
			rx = box.size.y * 0.36 * a.scl   # người thì tính theo chiều cao, vì mô hình lưu dáng dang tay
			rz = rx
		var wide := 1.0 + maxf(air, 0.0) * 0.12
		_lay(at, rx * wide, rz * wide, a.yaw, 0.5, FOLK * k)
	_push(_live)
