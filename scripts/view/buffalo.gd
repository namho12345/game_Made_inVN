extends Node3D
## Con trâu sống: gặm cỏ, thỉnh thoảng ngẩng lên nhìn quanh, vẫy đuôi, ve vẩy tai, thở; con cò trên lưng gật gù.
## Dáng tính bằng công thức theo thời gian, mỗi con một nhịp. Hình dựng ở Props.buffalo, đầu quay về +X.

const Kit = preload("res://scripts/view/mesh_kit.gd")
const Props = preload("res://scripts/view/props3d.gd")

## [tên, xương cha, vị trí]. Số thứ tự khớp với k.bone trong Props.buffalo.
const BONES := [["body", -1, Vector3.ZERO], ["belly", 0, Vector3(-0.04, 0.33, 0)], ["neck", 0, Vector3(0.22, 0.38, 0)], ["head", 2, Vector3(0.42, 0.29, 0.02)],
	["ear_l", 3, Vector3(0.41, 0.285, -0.045)], ["ear_r", 3, Vector3(0.41, 0.285, 0.085)], ["tail1", 0, Vector3(-0.35, 0.40, 0)], ["tail2", 6, Vector3(-0.41, 0.30, 0.03)],
	["egret", 1, Vector3(-0.07, 0.62, 0)]]
const MUZZLE := Vector3(0.592, 0.142, 0.0)
## Đầu gập thêm chừng này khi gặm.
const NOD := -0.12
## Trâu cử động chậm: tính dáng 30 lần mỗi giây là đủ mượt.
const BEAT := 0.03

static var _mesh: ArrayMesh
static var _skin: Skin

var sk: Skeleton3D
var _t := 0.0
var _wait := 0.0
var _cycle := 14.0
var _low := 0.0   # góc cổ để mõm vừa chạm cỏ


## view: View3D (không ghi kiểu để hai file khỏi nạp vòng lẫn nhau).
func _init(view, p: Vector2, yaw: float, scl: float) -> void:
	# nhịp lấy từ chỗ đứng, không xin số ngẫu nhiên của cảnh để cây cỏ khỏi xê dịch
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(p)
	_t = rng.randf() * 60.0
	_wait = rng.randf() * BEAT
	_cycle = rng.randf_range(11.0, 16.0)
	# nghiêng theo dốc cho bốn chân cùng chạm đất
	var fwd: Vector2 = Vector2(cos(yaw), -sin(yaw)) * scl / view.PX
	var hf: float = view.ground(p + fwd * 0.22)
	var hb: float = view.ground(p - fwd * 0.22)
	var pitch := atan2(hf - hb, 0.44 * scl)
	position = view.flat(p, (hf + hb) / 2.0)
	basis = Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, pitch) * Basis.from_scale(Vector3.ONE * scl)
	var rise: float = (view.ground(p + fwd * 0.52) - position.y) / scl - tan(pitch) * 0.52
	var o: Vector3 = BONES[2][2]
	var j: Vector3 = BONES[3][2]
	var m := (j - o) + (MUZZLE - j).rotated(Vector3.BACK, NOD)
	_low = asin(clampf((0.055 + rise - o.y) / Vector2(m.x, m.y).length(), -0.95, 0.0)) - atan2(m.y, m.x)
	_build(view.toon())
	_pose()


func _build(mat: Material) -> void:
	sk = Skeleton3D.new()
	for q in BONES:
		sk.add_bone(q[0])
	for i in BONES.size():
		var pa: int = BONES[i][1]
		sk.set_bone_parent(i, pa)
		sk.set_bone_rest(i, Transform3D(Basis.IDENTITY, BONES[i][2] - (BONES[pa][2] if pa >= 0 else Vector3.ZERO)))
	sk.reset_bone_poses()
	add_child(sk)
	if _mesh == null:
		var k := Kit.new(1)
		Props.buffalo(k)
		_mesh = k.mesh(mat, true)
		_skin = sk.create_skin_from_rest_transforms()
	var body := MeshInstance3D.new()
	body.mesh = _mesh
	body.skin = _skin
	sk.add_child(body)
	body.skeleton = NodePath("..")


func _process(delta: float) -> void:
	_wait += delta
	if _wait < BEAT:
		return
	_t += _wait
	_wait = 0.0
	_pose()


func _rot(i: int, x := 0.0, y := 0.0, z := 0.0) -> void:
	sk.set_bone_pose_rotation(i, Quaternion.from_euler(Vector3(x, y, z)))


func _pose() -> void:
	var u := fposmod(_t, _cycle)
	# 0 = đang gặm, 1 = ngẩng hẳn lên
	var up := smoothstep(_cycle - 5.2, _cycle - 4.0, u) * (1.0 - smoothstep(_cycle - 1.3, _cycle, u))
	var eat := 1.0 - up
	# ngẩng lên thì ngó một bên rồi sang bên kia; lượt sau đổi chiều
	var side := 1.0 if int(_t / _cycle) % 2 == 0 else -1.0
	var look := side * lerpf(-1.0, 1.0, smoothstep(_cycle - 3.2, _cycle - 2.3, u)) * up
	# giật cỏ: ghì nhẹ rồi hất, chỉ hất LÊN từ mức chạm cỏ nên mõm không chui xuống đất
	var tug := maxf(0.0, sin(_t * 4.4)) * eat
	var chew := sin(_t * 7.0) * up
	var graze := sin(_t * 0.55) * eat   # mõm lia chậm qua lại trên cỏ
	_rot(2, 0.0, graze * 0.22 + look * 0.42, lerpf(_low, 0.60, up) + tug * 0.07)
	_rot(3, chew * 0.05, graze * 0.12 + look * 0.30, lerpf(NOD, -0.28, up) + tug * 0.10 + chew * 0.035)
	# tai: phẩy từng chặp, hai bên không cùng lúc
	for s in [-1.0, 1.0]:
		var flick := smoothstep(0.55, 0.85, sin(_t * 1.15 + s * 0.9)) * sin(_t * 17.0)
		_rot(4 if s < 0.0 else 5, s * (0.12 - flick * 0.65), s * flick * 0.35)
	# đuôi: đong đưa chậm, từng chặp quất mạnh sang hai bên; ngọn đuôi trễ nhịp
	var lash := smoothstep(-0.1, 0.6, sin(_t * 0.83))
	var amp := lerpf(0.22, 0.95, lash)
	_rot(6, sin(_t * 4.2) * amp, 0.0, -0.10 - 0.35 * lash)
	_rot(7, sin(_t * 4.2 - 0.9) * amp * 0.9, 0.0, 0.10)
	var br := sin(_t * 1.9)
	sk.set_bone_pose_scale(1, Vector3(1.0, 1.0 + br * 0.022, 1.0 + br * 0.035))
	# cò: ngó quanh, chốc chốc cúi mổ ve trên lưng trâu
	var peck := smoothstep(0.80, 0.97, sin(_t * 0.71 + 1.0)) * (0.75 + 0.25 * sin(_t * 9.0))
	_rot(8, 0.0, sin(_t * 0.47) * 0.9 * (1.0 - peck), -1.15 * peck)
