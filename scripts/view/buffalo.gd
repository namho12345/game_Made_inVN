extends Node3D
## Con trâu sống: 36 xương, da liền qua các khớp. Gặm cỏ, thỉnh thoảng ngẩng lên nhìn quanh và nhai, dồn trọng lượng từ chân này
## sang chân kia, co nghỉ một chân sau, lâu lâu nhích một hai bước; con cò trên lưng ngả nghiêng giữ thăng bằng theo.
## Dáng tính bằng công thức theo thời gian, bốn chân đặt bằng IK theo mặt đất, mỗi con một nhịp.

const Kit = preload("res://scripts/view/mesh_kit.gd")
const Hide = preload("res://scripts/view/hide.gd")

## [tên, xương cha, vị trí lúc đứng]. Trong khung xương z = trước mặt, x = bên trái; cả bộ xương xoay để đầu quay về +X của node.
const BONES := [["hips", -1, Vector3(0, 0.42, -0.22)], ["spine", 0, Vector3(0, 0.43, -0.06)], ["chest", 1, Vector3(0, 0.42, 0.12)],
	["neck1", 2, Vector3(0, 0.415, 0.25)], ["neck2", 3, Vector3(0, 0.42, 0.355)], ["head", 4, Vector3(0, 0.425, 0.46)], ["jaw", 5, Vector3(0, 0.385, 0.475)],
	["ear.l", 5, Vector3(0.066, 0.445, 0.445)], ["ear.r", 5, Vector3(-0.066, 0.445, 0.445)],
	["tail1", 0, Vector3(0, 0.455, -0.385)], ["tail2", 9, Vector3(0, 0.375, -0.425)], ["tail3", 10, Vector3(0, 0.29, -0.432)], ["tail4", 11, Vector3(0, 0.21, -0.430)],
	["belly", 1, Vector3(0, 0.37, -0.03)],
	["sc.l", 2, Vector3(0.080, 0.49, 0.165)], ["fa.l", 14, Vector3(0.115, 0.345, 0.232)], ["fb.l", 15, Vector3(0.108, 0.255, 0.142)], ["fc.l", 16, Vector3(0.104, 0.150, 0.162)], ["fd.l", 17, Vector3(0.102, 0.052, 0.157)],
	["sc.r", 2, Vector3(-0.080, 0.49, 0.165)], ["fa.r", 19, Vector3(-0.115, 0.345, 0.232)], ["fb.r", 20, Vector3(-0.108, 0.255, 0.142)], ["fc.r", 21, Vector3(-0.104, 0.150, 0.162)], ["fd.r", 22, Vector3(-0.102, 0.052, 0.157)],
	["ha.l", 0, Vector3(0.095, 0.385, -0.262)], ["hb.l", 24, Vector3(0.122, 0.268, -0.170)], ["hc.l", 25, Vector3(0.107, 0.160, -0.328)], ["hd.l", 26, Vector3(0.105, 0.052, -0.302)],
	["ha.r", 0, Vector3(-0.095, 0.385, -0.262)], ["hb.r", 28, Vector3(-0.122, 0.268, -0.170)], ["hc.r", 29, Vector3(-0.107, 0.160, -0.328)], ["hd.r", 30, Vector3(-0.105, 0.052, -0.302)],
	["egret", 1, Vector3(0, 0.525, -0.10)], ["egret_neck", 32, Vector3(0, 0.652, -0.062)], ["wing.l", 32, Vector3(0.026, 0.655, -0.085)], ["wing.r", 32, Vector3(-0.026, 0.655, -0.085)]]
## Xương đùi / cánh tay của từng chân: trái trước, phải trước, trái sau, phải sau.
const LEG := [15, 20, 24, 28]
const MUZZLE := Vector3(0, 0.285, 0.672)
const TOE := 0.036        # mũi móng nằm trước khớp cổ chân chừng này
const NOD := 0.10         # đầu gập thêm chừng này khi gặm
const STOOP := 0.05       # ngực chúi xuống khi gặm
## Trâu cử động chậm: tính dáng 30 lần mỗi giây là đủ mượt.
const BEAT := 0.033
## Lúc nhích chân: mỗi chân đưa lâu bấy nhiêu giây, chân sau nối chân trước.
const SWING := 0.62
const NEXT := 0.50
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK

static var _mesh: ArrayMesh
static var _skin: Skin

var sk: Skeleton3D
var _view
var _eye: VisibleOnScreenNotifier3D
var _rng := RandomNumberGenerator.new()
var _t := 0.0
var _wait := 0.0
var _cycle := 14.0
var _low := 0.0    # góc cổ để mõm vừa chạm cỏ
var _low_to := 0.0
# chỗ đứng của thân (x, góc quay, z) so với chỗ được đặt, và lượt nhích đang làm
var _at := Vector3.ZERO
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _go := -1.0
var _order := [2, 0, 3, 1]
# từng chân: mũi móng đang đứng ở đâu, đang đưa từ đâu tới đâu, móng quay hướng nào
var _toe := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _toe_from := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _toe_to := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _turn := [0.0, 0.0, 0.0, 0.0]
var _lift := [0.0, 0.0, 0.0, 0.0]
var _next := 4.0
var _rest := -1       # chân sau đang co nghỉ
var _rest_t := 0.0
var _rest_len := 0.0
var _sway := 0.0      # -1 dồn sang phải, 1 dồn sang trái
var _high := 0.0      # mặt đất trung bình dưới bốn chân
var _lean := 0.0
var _flap := 0.0      # cò xoè cánh lấy thăng bằng
var _bird := Vector2.ZERO


## view: View3D (không ghi kiểu để hai file khỏi nạp vòng lẫn nhau).
func _init(view, p: Vector2, yaw: float, scl: float) -> void:
	# nhịp lấy từ chỗ đứng, không xin số ngẫu nhiên của cảnh để cây cỏ khỏi xê dịch
	_view = view
	_rng.seed = hash(p)
	_t = _rng.randf() * 60.0
	_wait = _rng.randf() * BEAT
	_cycle = _rng.randf_range(11.0, 16.0)
	_next = _rng.randf_range(1.5, 8.0)
	# nghiêng theo dốc trước sau, phần lệch còn lại để từng chân tự co duỗi
	var fwd: Vector2 = Vector2(cos(yaw), -sin(yaw)) * scl / view.PX
	var hf: float = view.ground(p + fwd * 0.19)
	var hb: float = view.ground(p - fwd * 0.27)
	var pitch := atan2(hf - hb, 0.46 * scl)
	position = view.flat(p, (hf * 0.27 + hb * 0.19) / 0.46)
	basis = Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, pitch) * Basis.from_scale(Vector3.ONE * scl)
	_build()
	for i in 4:
		_toe[i] = _spot(i, _at)
	_low_to = _reach()
	_low = _low_to
	_lean = clampf((_toe[0].y + _toe[2].y - _toe[1].y - _toe[3].y) * 2.2, -0.20, 0.20)
	_high = _soil()
	_pose(0.0)


func _build() -> void:
	sk = Skeleton3D.new()
	sk.rotation.y = PI / 2.0
	for q in BONES:
		sk.add_bone(q[0])
	for i in BONES.size():
		var pa: int = BONES[i][1]
		sk.set_bone_parent(i, pa)
		sk.set_bone_rest(i, Transform3D(Basis.IDENTITY, BONES[i][2] - (BONES[pa][2] if pa >= 0 else Vector3.ZERO)))
	sk.reset_bone_poses()
	add_child(sk)
	if _mesh == null:
		_mesh = _hide()
		_skin = sk.create_skin_from_rest_transforms()
	var body := MeshInstance3D.new()
	body.mesh = _mesh
	body.skin = _skin
	sk.add_child(body)
	body.skeleton = NodePath("..")
	_eye = VisibleOnScreenNotifier3D.new()
	_eye.aabb = AABB(Vector3(-0.9, -0.3, -0.7), Vector3(1.9, 1.4, 1.4))
	add_child(_eye)


func _process(delta: float) -> void:
	_wait += delta
	if _wait < BEAT or not _eye.is_on_screen():
		return
	_pose(minf(_wait, 0.1))
	_wait = 0.0


## Mặt đất dưới một điểm (toạ độ bộ xương), tính từ mặt phẳng node đang nằm.
func _ground(x: float, z: float) -> float:
	var q := transform * Vector3(z, 0.0, -x)
	return (float(_view.ground(Vector2(q.x, q.z) / _view.PX + _view.CENTER)) - q.y) / basis.y.y


## Chỗ đặt mũi móng của chân i khi thân đứng ở at.
func _spot(i: int, at: Vector3) -> Vector3:
	var f: Vector3 = BONES[LEG[i] + 3][2]
	var q := Vector3(f.x, 0.0, f.z + TOE).rotated(Y, at.y) + Vector3(at.x, 0.0, at.z)
	q.y = _ground(q.x, q.z)
	return q


## Độ cao thân đứng: gần mức trung bình bốn chân nhưng hạ bớt về phía chân thấp nhất cho nó với tới đất.
func _soil() -> float:
	var mid: float = (_toe[0].y + _toe[1].y + _toe[2].y + _toe[3].y) * 0.25
	return lerpf(mid, minf(minf(_toe[0].y, _toe[1].y), minf(_toe[2].y, _toe[3].y)), 0.5)


## Góc cổ để mõm vừa chạm cỏ ở chỗ đang đứng.
func _reach() -> float:
	var out := Vector3(0, 0, 0.56).rotated(Y, _to.y) + Vector3(_to.x, 0, _to.z)
	var soil := _ground(out.x, out.z) - (_ground(_to.x, _to.z))
	var c: Vector3 = BONES[2][2]
	var n1: Vector3 = BONES[3][2]
	var n2: Vector3 = BONES[4][2]
	var h: Vector3 = BONES[5][2]
	var a := 0.0
	var b := 1.7
	for i in 12:
		var m := (a + b) * 0.5
		var p := c + (n1 - c).rotated(X, STOOP) + (n2 - n1).rotated(X, STOOP + m * 0.55) + (h - n2).rotated(X, STOOP + m) + (MUZZLE - h).rotated(X, STOOP + m + NOD)
		if p.y - 0.045 > soil:
			a = m
		else:
			b = m
	return a


func _rot(i: int, x := 0.0, y := 0.0, z := 0.0) -> void:
	sk.set_bone_pose_rotation(i, Quaternion.from_euler(Vector3(x, y, z)))


## Quyết định lúc nào nhích bước, lúc nào co chân nghỉ, rồi đưa từng chân.
func _plan(dt: float) -> void:
	if _go >= 0.0:
		_go += dt
		_at = _from.lerp(_to, smoothstep(0.0, NEXT * 3.0 + SWING, _go))
		for k in 4:
			var i: int = _order[k]
			var u := clampf((_go - NEXT * k) / SWING, 0.0, 1.0)
			if u <= 0.0:
				continue
			var s := smoothstep(0.12, 0.92, u)
			_toe[i] = _toe_from[i].lerp(_toe_to[i], s)
			_turn[i] = lerpf(_from.y, _to.y, s)
			_lift[i] = sin(PI * pow(u, 0.8)) if u < 1.0 else 0.0
		if _go >= NEXT * 3.0 + SWING:
			_go = -1.0
	elif _rest >= 0:
		_rest_t += dt
		if _rest_t >= _rest_len:
			_rest = -1
	else:
		_next -= dt
		if _next <= 0.0:
			_next = _rng.randf_range(4.0, 11.0)
			if _rng.randf() < 0.5:
				_rest = _rng.randi_range(2, 3)
				_rest_t = 0.0
				_rest_len = _rng.randf_range(6.0, 12.0)
			else:
				_step()
	_low = lerpf(_low, _low_to, 1.0 - exp(-dt * 1.5))


## Nhích một bước ngắn, loanh quanh chỗ cũ: đã lệch nhiều về phía nào thì thường quay về phía kia.
func _step() -> void:
	var turn := clampf(_at.y * 0.4 + _rng.randf_range(-0.16, 0.16), -0.30, 0.30)
	var go := _rng.randf_range(0.05, 0.11) * (-1.0 if _at.z > 0.10 else (1.0 if _at.z < -0.04 or _rng.randf() < 0.75 else -1.0))
	_from = _at
	_to = Vector3(clampf(_at.x + sin(turn) * go, -0.06, 0.06), turn, clampf(_at.z + go, -0.16, 0.16))
	_go = 0.0
	_flap = maxf(_flap, _rng.randf_range(0.4, 1.0))
	_order = [2, 0, 3, 1] if _rng.randf() < 0.5 else [3, 1, 2, 0]
	if go < 0.0:   # lùi thì chân trước đi trước
		_order.reverse()
	for i in 4:
		_toe_from[i] = _toe[i]
		_toe_to[i] = _spot(i, _to)
	_low_to = _reach()


func _pose(dt: float) -> void:
	_t += dt
	_plan(dt)
	var u := fposmod(_t, _cycle)
	# 0 = đang gặm, 1 = ngẩng hẳn lên
	var up := smoothstep(_cycle - 5.4, _cycle - 4.0, u) * (1.0 - smoothstep(_cycle - 1.4, _cycle, u))
	var eat := 1.0 - up
	# ngẩng lên thì ngó một bên rồi sang bên kia; lượt sau đổi chiều
	var side := 1.0 if int(_t / _cycle) % 2 == 0 else -1.0
	var look := side * lerpf(-1.0, 1.0, smoothstep(_cycle - 3.2, _cycle - 2.3, u)) * up
	var br := sin(_t * 1.9)

	# ---- dồn trọng lượng: đứng thì đổi bên từng chặp, nhấc chân nào thì ngả sang bên kia
	var want := clampf(sin(_t * 0.37 + _cycle) * 2.6, -1.0, 1.0) * 0.55
	var rk := 0.0
	if _rest >= 0:
		rk = smoothstep(0.0, 0.9, _rest_t) * (1.0 - smoothstep(_rest_len - 0.7, _rest_len, _rest_t))
		want = lerpf(want, -1.0 if _rest == 2 else 1.0, rk)
	if _go >= 0.0:
		want *= 0.3
		for i in 4:
			want += (-1.0 if i % 2 == 0 else 1.0) * _lift[i] * 0.8
	_sway = lerpf(_sway, clampf(want, -1.1, 1.1), 1.0 - exp(-dt * (5.0 if _go >= 0.0 else 1.8)))
	_high = lerpf(_high, _soil(), 1.0 - exp(-dt * 4.0))
	_lean = lerpf(_lean, clampf((_toe[0].y + _toe[2].y - _toe[1].y - _toe[3].y) * 2.2, -0.20, 0.20), 1.0 - exp(-dt * 4.0))

	# ---- thân
	var face := Quaternion(Y, _at.y)
	var roll := _lean + _sway * (0.022 + 0.035 * rk)
	var qh := face * Quaternion.from_euler(Vector3(0.0, _sway * 0.03, roll))
	var ph := face * (BONES[0][2] + Vector3(_sway * (0.016 + 0.010 * rk), -absf(_sway) * 0.004 - 0.006 * rk, 0.0)) + Vector3(_at.x, _high, _at.z)
	var ls := Quaternion.from_euler(Vector3(0.0, -_sway * 0.03 + look * 0.05, -_sway * 0.02 * (1.0 + rk)))
	var lc := Quaternion.from_euler(Vector3(STOOP * eat, look * 0.07, -_sway * 0.015))
	sk.set_bone_pose_position(0, ph)
	sk.set_bone_pose_rotation(0, qh)
	sk.set_bone_pose_rotation(1, ls)
	sk.set_bone_pose_rotation(2, lc)
	sk.set_bone_pose_scale(13, Vector3(1.0 + br * 0.028, 1.0 + br * 0.020, 1.0))
	var qs := qh * ls
	var qc := qs * lc
	var pc: Vector3 = ph + qh * (BONES[1][2] - BONES[0][2]) + qs * (BONES[2][2] - BONES[1][2])

	# ---- bốn chân
	for i in 4:
		if i < 2:
			var b: int = LEG[i]
			var near: Vector3 = face.inverse() * (_toe[i] - Vector3(_at.x, 0.0, _at.z))
			var ahead: float = near.z - TOE - BONES[b + 3][2].z
			var lb := Quaternion(X, clampf(-ahead * 1.6, -0.25, 0.25) - 0.10 * _lift[i])
			sk.set_bone_pose_rotation(b - 1, lb)
			var qb := qc * lb
			_leg(i, qb, pc + qc * (BONES[b - 1][2] - BONES[2][2]) + qb * (BONES[b][2] - BONES[b - 1][2]), 0.0)
		else:
			_leg(i, qh, ph + qh * (BONES[LEG[i]][2] - BONES[0][2]), rk if i == _rest else 0.0)

	# ---- cổ, đầu, hàm: ghì cỏ rồi hất, chỉ hất LÊN từ mức chạm cỏ nên mõm không chui xuống đất
	var tug := maxf(0.0, sin(_t * 4.4)) * eat
	tug *= tug
	var pick := smoothstep(-0.3, 0.6, sin(_t * 0.9)) * eat   # từng chặp: giật cỏ, rồi lia mõm tìm chỗ khác
	var graze := sin(_t * 0.55) * eat
	var chew := _t * 6.4
	var a := lerpf(_low, -0.42, up) - tug * pick * 0.10 + br * 0.012 * up - (0.10 * eat if _go >= 0.0 else 0.0)
	_rot(3, a * 0.55, graze * 0.16 + look * 0.30, 0.0)
	_rot(4, a * 0.45, graze * 0.10 + look * 0.30, -look * 0.08)
	_rot(5, lerpf(NOD, 0.34, up) - tug * pick * 0.10, look * 0.28 + sin(_t * 1.7) * 0.05 * eat, look * 0.10 + tug * pick * 0.10 * side)
	# nhai: hàm dưới đưa ngang vòng tròn; gặm: hé ra ngậm lại
	_rot(6, up * (0.03 + 0.04 * sin(chew)) + eat * (0.07 * maxf(0.0, sin(_t * 4.4 + 2.2))), up * 0.13 * cos(chew), 0.0)

	# ---- tai phẩy từng chặp, hai bên không cùng lúc; đuôi đong đưa, từng chặp quất mạnh, đốt sau trễ nhịp đốt trước
	for s in [-1.0, 1.0]:
		var flick := smoothstep(0.55, 0.85, sin(_t * 1.15 + s * 0.9)) * sin(_t * 17.0)
		_rot(7 if s > 0.0 else 8, flick * 0.30, s * flick * 0.35, s * (-0.22 + flick * 0.55))
	var lash := smoothstep(-0.1, 0.6, sin(_t * 0.83))
	var amp := lerpf(0.08, 0.42, lash)
	for i in 4:
		_rot(9 + i, 0.16 * lash if i == 0 else -0.05 * lash, 0.0, sin(_t * 3.6 - i * 0.75) * amp * (0.8 + 0.25 * i))

	# ---- cò: chân bám lưng trâu, người giữ thẳng đứng, trễ một nhịp nên hơi chao; trâu nhích thì xoè cánh vỗ vài cái
	var tilt: Vector3 = qs.inverse() * Y
	var aim := Vector2(tilt.z, -tilt.x) * 0.9
	_bird = _bird.lerp(aim, 1.0 - exp(-dt * 3.0))
	_flap = maxf(0.0, _flap - dt * (0.25 if _go >= 0.0 else 0.9))
	var open := smoothstep(0.0, 0.35, _flap)
	var peck := smoothstep(0.80, 0.97, sin(_t * 0.71 + 1.0)) * (0.75 + 0.25 * sin(_t * 9.0)) * (1.0 - open)
	_rot(32, _bird.x + 0.10 * open + 0.10 * peck, 0.0, _bird.y + sin(_t * 5.0) * 0.07 * open)
	_rot(33, 1.0 * peck - 0.12 * open - _bird.x, sin(_t * 0.47) * 0.9 * (1.0 - peck), -_bird.y)
	for s in [0, 1]:
		sk.set_bone_pose_scale(34 + s, Vector3.ONE * (1.0 + 1.1 * open))
		_rot(34 + s, 0.0, 0.0, (1.0 if s == 0 else -1.0) * open * (1.75 + 0.55 * sin(_t * 15.0)))


## Đặt một chân: móng ở đúng chỗ, ống chân nghiêng theo thân, còn lại giải tam giác hai khúc trên.
## q, p: hướng của xương cha và vị trí khớp háng / khớp vai; rk: mức co nghỉ của chân sau.
func _leg(i: int, q: Quaternion, p: Vector3, rk: float) -> void:
	var b: int = LEG[i]
	var r0: Vector3 = BONES[b][2]
	var r1: Vector3 = BONES[b + 1][2]
	var r2: Vector3 = BONES[b + 2][2]
	var r3: Vector3 = BONES[b + 3][2]
	var fore := i < 2
	var lift: float = _lift[i]
	var yaw := Quaternion(Y, _turn[i])
	# móng: nhấc thì chúc mũi, co nghỉ thì đứng trên đầu móng
	var hoof := yaw * Quaternion(X, lift * (0.75 if fore else 0.55) + rk * 0.62)
	var toe: Vector3 = _toe[i] + yaw * Vector3(0.0, lift * 0.040 + 0.006 * rk, 0.030 * rk)
	var f := toe + hoof * Vector3(0.0, r3.y, -TOE)
	# ống chân ngả theo thân khi thân đi qua chân; nhấc lên thì gập khớp
	var over := (p - f).dot(yaw * Z) - (r0.z - r3.z)
	var shin := yaw * Quaternion(X, clampf(over * 1.5, -0.35, 0.35) + (0.75 * lift if fore else 0.30 * lift + 0.34 * rk))
	var k := f + shin * (r2 - r3)
	var la := (r1 - r0).length()
	var lb := (r2 - r1).length()
	var d := k - p
	var n := clampf(d.length(), absf(la - lb) + 0.002, (la + lb) * 0.999)
	d = d.normalized()
	var pole := yaw * (-Z if fore else Z)
	pole = (pole - d * pole.dot(d)).normalized()
	var x := (la * la - lb * lb + n * n) / (2.0 * n)
	var e := d * x + pole * sqrt(maxf(la * la - x * x, 0.0))   # khuỷu / gối, tính từ p
	var q1 := Quaternion((yaw * (r1 - r0)).normalized(), e.normalized()) * yaw
	var q2 := Quaternion((yaw * (r2 - r1)).normalized(), (d * n - e).normalized()) * yaw
	sk.set_bone_pose_rotation(b, q.inverse() * q1)
	sk.set_bone_pose_rotation(b + 1, q1.inverse() * q2)
	sk.set_bone_pose_rotation(b + 2, q2.inverse() * shin)
	sk.set_bone_pose_rotation(b + 3, shin.inverse() * hoof)


# ------------------------------------------------------------ dựng lưới

static func _hide() -> ArrayMesh:
	var g := Color("#5b5765")
	var hi := g.lightened(0.16)
	var low := g.darkened(0.18)
	var black := Color("#2b272e")
	var pale := Color("#cfc6c4")
	var snout := Color("#a8989c")
	var h := Hide.new()
	var k := Kit.new(1)
	# thân: hông vuông, bụng phệ, vai gồ, cổ dày; vệt trắng dưới họng
	h.loft([[Vector3(0, 0.430, -0.398), 0.035, 0.040, 0.050, {0: 1.0}],
		[Vector3(0, 0.425, -0.372), 0.088, 0.070, 0.095, {0: 1.0}],
		[Vector3(0, 0.415, -0.315), 0.132, 0.104, 0.140, {0: 1.0}],
		[Vector3(0, 0.400, -0.225), 0.152, 0.130, 0.178, {0: 0.85, 1: 0.15}],
		[Vector3(0, 0.385, -0.130), 0.170, 0.138, 0.190, {0: 0.35, 1: 0.35, 13: 0.30}],
		[Vector3(0, 0.375, -0.030), 0.180, 0.145, 0.193, {1: 0.40, 13: 0.60}],
		[Vector3(0, 0.380, 0.070), 0.170, 0.152, 0.186, {1: 0.35, 13: 0.30, 2: 0.35}],
		[Vector3(0, 0.395, 0.155), 0.150, 0.152, 0.180, {2: 1.0}],
		[Vector3(0, 0.405, 0.225), 0.126, 0.134, 0.166, {2: 0.80, 3: 0.20}],
		[Vector3(0, 0.413, 0.285), 0.100, 0.110, 0.136, {2: 0.30, 3: 0.70}],
		[Vector3(0, 0.418, 0.345), 0.084, 0.092, 0.110, {3: 0.65, 4: 0.35}],
		[Vector3(0, 0.422, 0.405), 0.074, 0.079, 0.092, {4: 0.90, 5: 0.10}],
		[Vector3(0, 0.425, 0.455), 0.068, 0.066, 0.076, {4: 0.45, 5: 0.55}],
		[Vector3(0, 0.425, 0.490), 0.045, 0.045, 0.045, {5: 1.0}]], 14, func(up: float, t: float) -> Color:
			var c := low.lerp(g, smoothstep(-0.7, 0.0, up)).lerp(hi, smoothstep(0.25, 0.95, up))
			return c.lerp(pale, smoothstep(-0.80, -0.95, up) if t > 0.74 and t < 0.80 else 0.0))
	# đầu: trán rộng, mõm bè sáng màu
	h.loft([[Vector3(0, 0.452, 0.418), 0.034, 0.028, 0.030, {5: 1.0}],
		[Vector3(0, 0.448, 0.448), 0.070, 0.052, 0.058, {5: 1.0}],
		[Vector3(0, 0.432, 0.492), 0.078, 0.055, 0.060, {5: 1.0}],
		[Vector3(0, 0.398, 0.545), 0.063, 0.048, 0.046, {5: 1.0}],
		[Vector3(0, 0.358, 0.595), 0.052, 0.042, 0.034, {5: 1.0}],
		[Vector3(0, 0.326, 0.633), 0.053, 0.042, 0.030, {5: 1.0}],
		[Vector3(0, 0.302, 0.662), 0.047, 0.036, 0.026, {5: 1.0}],
		[Vector3(0, 0.290, 0.676), 0.026, 0.020, 0.014, {5: 1.0}]], 10, func(up: float, t: float) -> Color:
			return g.lerp(hi, smoothstep(0.2, 0.9, up)).lerp(snout, smoothstep(0.66, 0.74, t)))
	h.loft([[Vector3(0, 0.392, 0.462), 0.044, 0.020, 0.028, {6: 1.0}], [Vector3(0, 0.370, 0.516), 0.047, 0.020, 0.026, {6: 1.0}],
		[Vector3(0, 0.332, 0.570), 0.042, 0.016, 0.020, {6: 1.0}], [Vector3(0, 0.301, 0.612), 0.040, 0.014, 0.016, {6: 1.0}],
		[Vector3(0, 0.281, 0.636), 0.020, 0.008, 0.008, {6: 1.0}]], 8, func(_up: float, t: float) -> Color: return low.lerp(snout, smoothstep(0.45, 0.8, t)))
	k.bone = 5
	for s in [-1.0, 1.0]:
		k.tube([Vector3(s * 0.045, 0.472, 0.450), Vector3(s * 0.155, 0.500, 0.420), Vector3(s * 0.225, 0.535, 0.352), Vector3(s * 0.212, 0.566, 0.268), Vector3(s * 0.150, 0.580, 0.205)], 0.036, 0.007, Color("#eadfc2"), 7)
		k.ball(Vector3(s * 0.066, 0.432, 0.522), Vector3.ONE * 0.0155, Color("#120d10"), 6)
		k.ball(Vector3(s * 0.024, 0.318, 0.676), Vector3(0.010, 0.009, 0.008), Color("#3a3036"), 5)
		k.bone = 7 if s > 0.0 else 8
		k.ball(Vector3(s * 0.128, 0.443, 0.436), Vector3(0.068, 0.019, 0.034), g.darkened(0.1), 8)
		k.ball(Vector3(s * 0.134, 0.439, 0.445), Vector3(0.050, 0.013, 0.024), g.lightened(0.22), 7)
		k.bone = 5
	# đuôi
	h.loft([[Vector3(0, 0.480, -0.360), 0.030, 0.030, 0.030, {0: 1.0}], [Vector3(0, 0.448, -0.398), 0.025, 0.025, 0.025, {0: 0.35, 9: 0.65}],
		[Vector3(0, 0.375, -0.425), 0.019, 0.019, 0.019, {9: 0.5, 10: 0.5}], [Vector3(0, 0.290, -0.432), 0.015, 0.015, 0.015, {10: 0.5, 11: 0.5}],
		[Vector3(0, 0.210, -0.430), 0.012, 0.012, 0.012, {11: 0.5, 12: 0.5}], [Vector3(0, 0.180, -0.430), 0.010, 0.010, 0.010, {12: 1.0}]], 7,
		func(_u: float, _t2: float) -> Color: return g)
	k.bone = 12
	k.ball(Vector3(0, 0.160, -0.430), Vector3(0.022, 0.050, 0.022), black, 7)
	k.rod(Vector3(0, 0.135, -0.430), Vector3(0, 0.085, -0.428), 0.017, 0.0, black, 6)
	# chân
	for s in [-1.0, 1.0]:
		var x := func(a: float, y: float, z: float) -> Vector3: return Vector3(s * a, y, z)
		var limb := func(_u: float, t: float) -> Color: return g.lerp(g.darkened(0.12), smoothstep(0.4, 0.8, t)).lerp(black, smoothstep(0.90, 1.0, t))
		var f := 15 if s > 0.0 else 20
		h.loft([[x.call(0.050, 0.490, 0.170), 0.020, 0.035, 0.035, {2: 1.0}], [x.call(0.070, 0.455, 0.183), 0.052, 0.070, 0.066, {2: 0.7, f - 1: 0.3}], [x.call(0.090, 0.410, 0.200), 0.056, 0.066, 0.078, {2: 0.4, f - 1: 0.6}],
			[x.call(0.104, 0.350, 0.213), 0.058, 0.064, 0.082, {f - 1: 0.55, f: 0.45}], [x.call(0.112, 0.298, 0.182), 0.049, 0.064, 0.064, {f: 1.0}],
			[x.call(0.108, 0.252, 0.150), 0.042, 0.052, 0.052, {f: 0.45, f + 1: 0.55}], [x.call(0.106, 0.200, 0.153), 0.036, 0.041, 0.041, {f + 1: 1.0}],
			[x.call(0.104, 0.150, 0.161), 0.035, 0.038, 0.036, {f + 1: 0.5, f + 2: 0.5}], [x.call(0.103, 0.100, 0.159), 0.028, 0.029, 0.030, {f + 2: 1.0}],
			[x.call(0.102, 0.056, 0.157), 0.033, 0.034, 0.034, {f + 2: 0.5, f + 3: 0.5}], [x.call(0.102, 0.034, 0.163), 0.034, 0.036, 0.034, {f + 3: 1.0}]], 9, limb)
		_hoof(k, f + 3, Vector3(s * 0.102, 0.0, 0.157), black)
		var q := 24 if s > 0.0 else 28
		h.loft([[x.call(0.050, 0.480, -0.265), 0.020, 0.040, 0.040, {0: 1.0}], [x.call(0.074, 0.438, -0.266), 0.056, 0.092, 0.084, {0: 0.75, q: 0.25}],
			[x.call(0.092, 0.385, -0.258), 0.064, 0.112, 0.100, {0: 0.45, q: 0.55}], [x.call(0.107, 0.325, -0.226), 0.063, 0.096, 0.090, {q: 1.0}], [x.call(0.121, 0.266, -0.190), 0.052, 0.068, 0.072, {q: 0.5, q + 1: 0.5}],
			[x.call(0.116, 0.225, -0.245), 0.042, 0.052, 0.054, {q + 1: 1.0}], [x.call(0.110, 0.188, -0.297), 0.034, 0.039, 0.040, {q + 1: 0.9, q + 2: 0.1}],
			[x.call(0.107, 0.158, -0.325), 0.033, 0.036, 0.038, {q + 1: 0.45, q + 2: 0.55}], [x.call(0.106, 0.104, -0.314), 0.027, 0.029, 0.029, {q + 2: 1.0}],
			[x.call(0.105, 0.056, -0.302), 0.032, 0.033, 0.033, {q + 2: 0.5, q + 3: 0.5}], [x.call(0.105, 0.034, -0.296), 0.033, 0.035, 0.033, {q + 3: 1.0}]], 9, limb)
		_hoof(k, q + 3, Vector3(s * 0.105, 0.0, -0.302), black)
	# cò trắng, chân bám vào sống lưng
	var w := Color("#fbfbf6")
	var up := 0.034
	k.bone = 32
	for z in [-0.015, 0.015]:
		k.rod(Vector3(z, 0.49 + up, -0.10), Vector3(z, 0.58 + up, -0.10), 0.005, 0.005, Color("#3b3a30"), 4)
	k.ball(Vector3(0, 0.61 + up, -0.115), Vector3(0.036, 0.038, 0.070), w, 9)
	k.rod(Vector3(0, 0.605 + up, -0.17), Vector3(0, 0.58 + up, -0.23), 0.026, 0.004, w, 5)
	k.bone = 33
	k.tube([Vector3(0, 0.625 + up, -0.06), Vector3(0, 0.66 + up, -0.03), Vector3(0, 0.70 + up, -0.05), Vector3(0, 0.735 + up, -0.02)], 0.017, 0.012, w, 6)
	k.ball(Vector3(0, 0.742 + up, -0.012), Vector3(0.017, 0.018, 0.024), w, 7)
	k.rod(Vector3(0, 0.740 + up, 0.005), Vector3(0, 0.722 + up, 0.065), 0.007, 0.001, Color("#f0a020"), 4)
	for s in [-1.0, 1.0]:
		k.bone = 34 if s > 0.0 else 35
		k.ball(Vector3(s * 0.034, 0.628 + up * 0.8, -0.125), Vector3(0.007, 0.034, 0.055), w.darkened(0.05), 7)
	return h.mesh(k)


## Móng chẻ đôi.
static func _hoof(k: Kit, bone: int, at: Vector3, col: Color) -> void:
	k.bone = bone
	for s in [-1.0, 1.0]:
		k.rod(at + Vector3(s * 0.015, 0.042, 0.010), at + Vector3(s * 0.019, 0.0, 0.018), 0.024, 0.029, col, 7)
