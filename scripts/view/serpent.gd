extends Node3D
## Thuồng Luồng: 27 xương, 21 đốt sống từ gáy tới chót đuôi, da liền một mảnh.
## Trườn: từng đốt đi đúng vào vệt mà đốt trước vừa đi qua, nên thân bám đường khi rẽ và không trượt trên đất.
## Gục: cả sống lưng thành một sợi dây có cơ, rơi theo vật lý ngay từ dáng đang có. Trùm chỉ ra từng con một nên tính lúc chơi được.

const Kit = preload("res://scripts/view/mesh_kit.gd")
const Beast = preload("res://scripts/view/beast.gd")
const Hide = preload("res://scripts/view/hide.gd")
const V = preload("res://scripts/view/view3d.gd")

const NECK := 6     # xương 1..6, rồi đầu 7, hàm 8, râu 9..12
const HEAD := 7
const JAW := 8
const TAIL := 13    # xương đuôi đầu tiên
const TAILS := 14
const SEG := 0.125
const TOP := [Vector3(0, 0.17, 0), Vector3(0, 0.195, 0.11), Vector3(0, 0.29, 0.215), Vector3(0, 0.42, 0.285), Vector3(0, 0.56, 0.325), Vector3(0, 0.70, 0.350),
	Vector3(0, 0.83, 0.370), Vector3(0, 0.945, 0.40), Vector3(0, 0.925, 0.50)]
## Bề dày thân ở từng đốt: cổ (tính từ thân lên đầu) và đuôi.
const FAT_NECK := [0.180, 0.180, 0.170, 0.156, 0.143, 0.132, 0.122, 0.112]
const FAT_TAIL := [0.182, 0.186, 0.186, 0.182, 0.175, 0.166, 0.155, 0.143, 0.129, 0.113, 0.095, 0.076, 0.056, 0.037, 0.012]

## Sóng trườn: số vòng trên một đơn vị chiều dài, biên độ, và quãng đường thật ứng với một đốt (thân uốn nên ngắn hơn đốt xương).
const WAVE := 5.2
const SWAY := 0.125
const STEP := SEG / 1.10
const BITE_LEN := 0.52
const HIT_LEN := 0.40
const CAST_LEN := 1.15

static var _cache := {}
static var _rng := RandomNumberGenerator.new()
static var _last := ""

var kind := ""
var body: MeshInstance3D
var sk: Skeleton3D
var anim = null
var drop := 0.0
## Đang giáp mặt đối thủ (Actor đặt mỗi khung).
var fights := false
var _off := 0.0
var _t := 0.0
var _bite := -1.0
var _cast := 9.0
var _hit := 9.0
var _push := Vector3.ZERO
var _force := 1.0
var _run := 0.0
var _war := 0.0
var _yaw := NAN
var _turn := 0.0
var _drag := Vector3.ZERO   # đầu vừa đi đâu, để râu trễ theo sau
var _was_head := Vector3.INF
## Vệt đã đi (mét, trong không gian của lớp hình), mới nhất ở cuối, và quãng đường tới từng điểm.
var _trail := PackedVector3Array()
var _dist := PackedFloat32Array()
var _odo := 0.0

var _dead := -1.0
var _rag: Rag
var _acc := 0.0


func setup(k: String) -> void:
	kind = k
	sk = Skeleton3D.new()
	sk.name = "Skeleton3D"
	var at: Array = TOP.duplicate()
	for s in [1.0, -1.0]:
		at.append(Vector3(s * 0.08, 0.995, 0.71))
		at.append(Vector3(s * 0.24, 1.045, 0.80))
	for i in TAILS:
		at.append(Vector3(0, FAT_TAIL[i] * 0.97, -0.06 - SEG * i))
	var pa := [-1, 0, 1, 2, 3, 4, 5, 6, 7, 7, 9, 7, 11, 0]
	for i in at.size():
		sk.add_bone("b%d" % i)
	for i in at.size():
		var p: int = pa[i] if i < pa.size() else i - 1
		sk.set_bone_parent(i, p)
		sk.set_bone_rest(i, Transform3D(Basis.IDENTITY, at[i] - (at[p] if p >= 0 else Vector3.ZERO)))
	sk.reset_bone_poses()
	add_child(sk)
	if not _cache.has(k):
		_cache[k] = [_mesh(Beast.KINDS[k], at), sk.create_skin_from_rest_transforms()]
	body = MeshInstance3D.new()
	body.mesh = _cache[k][0]
	body.skin = _cache[k][1]
	sk.add_child(body)
	body.skeleton = NodePath("..")
	_t = _rng.randf() * 9.0


func bite() -> void:
	_bite = 0.0


## Quất đuôi: cả thân xoay trọn một vòng, đuôi văng ra theo sau.
func cast() -> void:
	_cast = 0.0
	_bite = -1.0


## from_yaw_local: hướng đòn đẩy tới, so với hướng con vật đang nhìn. Trùm chỉ nao núng vì đòn nặng.
func hit(from_yaw_local: float, heavy: bool) -> void:
	if _dead >= 0.0 or not heavy or _hit < 0.5 or _cast < CAST_LEN or (_bite >= 0.0 and _bite < Beast.SNAP + 0.08):
		return
	_hit = 0.0
	_push = Vector3(sin(from_yaw_local), 0, cos(from_yaw_local))
	_force = 1.35


func tick(dt: float, speed: float) -> void:
	_t += dt
	if _dead >= 0.0:
		_dead += dt
		_acc += dt
		while _acc >= Rag.DT:
			_acc -= Rag.DT
			_rag.step()
		_rag.pose(sk)
		return
	var was := _off
	_off = lerpf(_off, Beast.BACK[kind] if fights else 0.0, 1.0 - exp(-dt * 4.0))
	_run = lerpf(_run, clampf(maxf(speed, absf(_off - was) / dt) / 0.45, 0.0, 1.0), 1.0 - exp(-dt * 6.0))
	_war = lerpf(_war, 1.0 if fights else 0.0, 1.0 - exp(-dt * 4.0))
	var back := 0.0
	var lunge := 0.0
	var gape := 0.0
	if _bite >= 0.0:
		_bite += dt
		back = sin(clampf(_bite / 0.11, 0.0, 1.0) * PI) + 0.35 * sin(clampf((_bite - 0.30) / 0.22, 0.0, 1.0) * PI)
		lunge = pow(clampf((_bite - 0.05) / (Beast.SNAP - 0.05), 0.0, 1.0), 1.6) * (1.0 - smoothstep(Beast.SNAP + 0.05, 0.42, _bite))
		gape = smoothstep(0.0, 0.09, _bite) * (1.0 - smoothstep(Beast.SNAP - 0.035, Beast.SNAP + 0.01, _bite))
		if _bite >= BITE_LEN:
			_bite = -1.0
	_hit += dt
	_cast += dt
	position = _push * 0.06 * _jolt(0.0) + Vector3(0, 0, lunge * 0.16 - back * 0.05 - _off)
	_track()
	_neck(dt, lunge, back, gape)
	_tail()


func _jolt(late: float) -> float:
	var t := _hit - late
	return _force * smoothstep(0.0, 0.06, t) * (1.0 - smoothstep(0.10, HIT_LEN, t)) if t < HIT_LEN else 0.0


## Góc xoay của cú quất ở đốt trễ `late` giây: lấy đà ngược một chút rồi quay trọn vòng.
func _spin(late: float) -> float:
	var t := _cast - late
	if t <= 0.0 or t >= 0.80:
		return 0.0
	return TAU * smoothstep(0.12, 0.80, t) - 0.35 * sin(clampf(t / 0.30, 0.0, 1.0) * PI)


# ------------------------------------------------------------ sống

func _track() -> void:
	var p: Transform3D = get_parent().transform
	var m: float = get_parent().scl   # mét trên một đơn vị của con vật; không lấy ở basis vì lúc mới hiện nó còn đang phồng ra
	var at := p.origin
	var n := _trail.size()
	# độ cao lấy ở mặt đất chứ không ở con vật: lúc mới hiện nó còn đang trồi lên
	if get_parent().floor_at.is_valid():
		at.y = maxf(get_parent().floor_at.call(Vector2(at.x, at.z) / V.PX + V.CENTER), -0.12)
	var d := 0.0
	if n > 0:
		d = Vector2(at.x - _trail[n - 1].x, at.z - _trail[n - 1].z).length() / m
	if n == 0 or d > 1.0:   # vừa ra trận hoặc bị dời chỗ: coi như bò thẳng tới
		_trail = PackedVector3Array([at - p.basis.z.normalized() * 4.0 * m, at])
		_dist = PackedFloat32Array([_odo - 4.0, _odo])
		return
	_odo = _dist[n - 1] + d
	if d > 0.03:
		at.y = lerpf(_trail[n - 1].y, at.y, 0.35)   # qua bậc đất thì lượn lên chứ không gãy góc
		_trail.append(at)
		_dist.append(_odo)
		if n > 220:
			_trail = _trail.slice(90)
			_dist = _dist.slice(90)


func _neck(dt: float, lunge: float, back: float, gape: float) -> void:
	var br := sin(_t * 1.9)
	var y: float = get_parent().rotation.y
	_turn = lerpf(_turn, 0.0 if is_nan(_yaw) or dt <= 0.0 else clampf(angle_difference(_yaw, y) / dt * 0.10, -0.40, 0.40), 1.0 - exp(-dt * 8.0))
	_yaw = y
	var ph := WAVE * _odo
	var whip := _spin(0.0)
	_rot(0, 0.0, whip + sin(ph) * 0.10 * _run)
	var sx := 0.0
	var sy := sin(ph) * 0.10 * _run
	var sz := 0.0
	# dưới: cuộn về sau, trên: gập tới trước, thành chữ S; phóng thì cả cổ duỗi ra
	var coil := [-0.16, -0.36, -0.34, 0.10, 0.42, 0.40]
	var dart := [0.16, 0.34, 0.34, 0.18, 0.02, -0.12]
	var spun := smoothstep(0.0, 0.25, _cast) * (1.0 - smoothstep(0.75, CAST_LEN, _cast))
	for i in NECK:
		var j := _jolt(i * 0.022)
		var x: float = coil[i] * (back + 0.22 * _war + 0.10 * br * (1.0 - _run)) + dart[i] * lunge
		x += [0.10, 0.10, 0.06, 0.0, -0.05, -0.08][i] * _run + (0.10 if i < 4 else 0.0) * spun
		x += -0.25 * j * maxf(-_push.z, 0.35)
		var yy := sin(ph + 0.9 + i * 0.75) * 0.13 * _run + sin(_t * 1.1 + i * 0.8) * 0.055 * (1.0 - _run) + _turn * 0.30 + _push.x * 0.10 * j - 0.10 * spun
		var z := -_push.x * 0.16 * j
		_rot(i + 1, x, yy, z)
		sx += x
		sy += yy
		sz += z
	# đầu tự giữ thăng bằng: cổ đung đưa mà mặt vẫn nhìn về trước
	var h := _jolt(0.13)
	_rot(HEAD, -sx * 0.72 + 0.10 * lunge + 0.10 * back + sin(_t * 1.3) * 0.05 + 0.40 * h, -sy * 0.85 + _turn * 0.8 + sin(_t * 0.7) * 0.16 * (1.0 - _run) + _push.x * 0.45 * h, -sz * 0.6)
	_rot(JAW, 0.06 + 0.80 * gape + 0.04 * sin(_t * 1.9) + 0.45 * h + 0.35 * spun)
	# râu bị kéo ngược chiều đầu vừa đi
	var at: Vector3 = (get_parent().transform * transform * Rag.at_bone(sk, HEAD)).origin
	if _was_head.is_finite() and dt > 0.0:
		var v: Vector3 = get_parent().transform.basis.orthonormalized().inverse() * (at - _was_head) / dt
		_drag = _drag.lerp(v.limit_length(4.0), 1.0 - exp(-dt * 9.0))
	_was_head = at
	for s in [0, 1]:
		var side := 1.0 if s == 0 else -1.0
		var w := sin(_t * 2.1 + s * 1.7)
		_rot(9 + s * 2, _drag.y * 0.16 + w * 0.10, -_drag.x * 0.18 - side * _drag.z * 0.12, side * w * 0.08)
		_rot(10 + s * 2, _drag.y * 0.24 + sin(_t * 2.1 + s * 1.7 - 0.9) * 0.18, -_drag.x * 0.26 - side * _drag.z * 0.18, side * sin(_t * 2.1 - 1.2) * 0.12)


func _tail() -> void:
	var inv: Transform3D = get_parent().transform.affine_inverse()
	var n := _trail.size() - 1
	var from := sk.get_bone_pose(0) * sk.get_bone_rest(TAIL).origin
	from = _unspin(from) + position
	var old_y := 0.0   # hướng của đốt trước quanh trục đứng, 0 = thẳng ra sau
	var old_p := 0.0
	var before := Quaternion.from_euler(Vector3(0, _spin(0.0) + sin(WAVE * _odo) * 0.10 * _run, 0))
	var amp := SWAY * (1.0 + 0.22 * _war)
	var i := n
	for k in TAILS:
		# điểm trên vệt mà khớp sau của đốt này phải nằm vào
		var d := _odo - _off - 0.06 - STEP * (k + 1)
		while i > 1 and _dist[i - 1] > d:
			i -= 1
		var u := (d - _dist[i - 1]) / maxf(_dist[i] - _dist[i - 1], 1e-4)
		var a := inv * _trail[i - 1]
		var b := inv * _trail[i]
		var t := a + (b - a) * u
		var way := Vector2(b.x - a.x, b.z - a.z).normalized()
		var w := amp * smoothstep(0.0, 4.0, k + 1.0) * (1.0 + k * 0.02) * sin(WAVE * d + 0.35 * _war * sin(_t * 1.3 - k * 0.3))
		t += Vector3(way.y * w, FAT_TAIL[k + 1] * 0.97, -way.x * w)
		var v := t - from
		var y := clampf(wrapf(atan2(-v.x, -v.z) - old_y, -PI, PI), -0.62, 0.62)
		var p := clampf(atan2(v.y, Vector2(v.x, v.z).length()), old_p - 0.35, old_p + 0.35)
		old_y += y
		old_p = p
		from += Vector3(-sin(old_y) * cos(p), sin(p), -cos(old_y) * cos(p)) * SEG
		var tip := maxf(0.0, k - 8.0) / 5.0   # chót đuôi ve vẩy
		var yaw := old_y + _spin(k * 0.015) + tip * sin(_t * 2.6 - k * 0.7) * lerpf(0.30, 0.10, _run)
		var q := Quaternion.from_euler(Vector3(p - REST_PITCH[k], yaw, 0.0))
		sk.set_bone_pose_rotation(TAIL + k, before.inverse() * q)
		before = q
	# phập phồng ở bụng
	var e := 1.0 + 0.030 * sin(_t * 1.9) * (1.0 - 0.5 * _run)
	sk.set_bone_pose_scale(TAIL + 1, Vector3(e, e, 1.0))
	sk.set_bone_pose_scale(TAIL + 4, Vector3(1.0 / e, 1.0 / e, 1.0))


## Đuôi lúc dựng hình hơi dốc xuống vì thon dần; phải trừ độ dốc này đi.
static var REST_PITCH := _rest_pitch()


static func _rest_pitch() -> PackedFloat32Array:
	var o := PackedFloat32Array()
	for k in TAILS:
		o.append(atan2((FAT_TAIL[k + 1] - FAT_TAIL[k]) * 0.97, SEG))
	return o


## Bỏ góc xoay của cú quất, để phần bám vệt không phải lo.
func _unspin(p: Vector3) -> Vector3:
	return p.rotated(Vector3.UP, -_spin(0.0))


func _rot(i: int, x := 0.0, y := 0.0, z := 0.0) -> void:
	sk.set_bone_pose_rotation(i, Quaternion.from_euler(Vector3(x, y, z)))


# ------------------------------------------------------------ gục

## Chọn kiểu gục theo loại đòn, không lặp lại kiểu vừa rồi.
func die(cause := "", push_local := 0.0, heavy := false) -> void:
	var pool := ["side", "rear", "writhe", "coil", "sag"]
	if cause == "blast":
		pool = ["blast", "blast_roll"]
	elif cause == "burn":
		pool = ["burn", "writhe"]
	elif cause == "magic" or cause == "shock":
		pool = ["shock", "coil"]
	elif heavy:
		pool = ["side", "rear", "writhe"]
	pool.erase(_last)
	_last = pool[_rng.randi() % pool.size()]
	fall(_last, Vector3(sin(push_local), 0, cos(push_local)) if cause != "" else Vector3(0, 0, -1))


## Gục đúng một kiểu cho trước.
func fall(how: String, push := Vector3(0.3, 0, -0.95)) -> void:
	if _dead >= 0.0:
		return
	_dead = 0.0
	for k in [1, 4]:
		sk.set_bone_pose_scale(TAIL + k, Vector3.ONE)
	var side := signf(push.x) if absf(push.x) > 0.35 else (-1.0 if _rng.randf() < 0.5 else 1.0)
	# đất dưới đuôi có thể cao thấp khác dưới đầu: lấy độ dốc dọc theo vệt vừa bò qua
	var slope := Vector3.ZERO
	if _trail.size() > 1:
		var d: Vector3 = get_parent().transform.affine_inverse() * _trail[maxi(0, _trail.size() - 30)]
		var l := Vector2(d.x, d.z).length()
		if l > 0.4:
			slope = Vector3(d.x, 0, d.z) / l * clampf(d.y / l, -0.5, 0.5)
	_rag = Rag.new(sk, position, slope, how, push, side, _rng.randf_range(0.9, 1.1))


## Sợi dây 23 điểm: mõm, đầu, sáu đốt cổ, thân, mười bốn đốt đuôi. Tính trong không gian của con vật.
class Rag:
	const DT := 1.0 / 120.0
	const N := 23
	const BODY := 8

	var how := ""
	var x := PackedVector3Array()
	var old := PackedVector3Array()
	var fat := PackedFloat32Array()
	var gap := PackedFloat32Array()     # dài đốt i → i+1
	var home := PackedVector3Array()    # cổ lúc trúng đòn, tính từ thân
	var node: Vector3
	var slope: Vector3
	var push: Vector3
	var side := 1.0
	var pace := 1.0
	var t := 0.0
	var up := Vector3.UP
	var off: Array[Basis] = []          # dáng xương so với khung chạy dọc sống lưng lúc đầu
	var jaw := 0.0

	func _init(sk: Skeleton3D, at: Vector3, sl: Vector3, h: String, p: Vector3, s: float, pc: float) -> void:
		how = h
		node = at
		slope = sl
		push = p
		side = s
		pace = pc
		var head := at_bone(sk, HEAD)
		x.append(head * Vector3(0, 0.0, 0.30))
		for i in range(HEAD, -1, -1):
			x.append(at_bone(sk, i).origin)
		for i in TAILS - 1:   # đốt chót chỉ đi theo
			x.append(at_bone(sk, TAIL + 1 + i).origin)
		x.append(at_bone(sk, TAIL + TAILS - 1) * Vector3(0, 0, -SEG))
		fat = PackedFloat32Array([0.075, 0.150])
		for i in range(NECK, -1, -1):
			fat.append(FAT_NECK[i] * 0.95)
		for i in TAILS:
			fat.append(maxf(FAT_TAIL[i + 1] * 0.95, 0.02))
		for i in N:
			x[i] += node
			home.append(x[i])
		for i in N - 1:
			gap.append(x[i].distance_to(x[i + 1]))
		old = x.duplicate()
		var f := _frames()
		for i in N - 1:
			off.append(f[i].inverse() * at_bone(sk, _bone(i)).basis.orthonormalized())
		jaw = sk.get_bone_pose_rotation(JAW).get_euler().x
		_start()

	## Xương điều khiển đoạn i → i+1 (đoạn 0 là đầu, đoạn 7 là khúc nối cổ vào thân).
	func _bone(i: int) -> int:
		return HEAD - i if i < BODY else TAIL + i - BODY

	## Khung chạy dọc sống lưng: z hướng về phía đầu, y là lưng; truyền từ thân ra hai đầu nên không xoắn.
	func _frames() -> Array:
		var out := []
		out.resize(N - 1)
		var f := (x[BODY - 1] - x[BODY]).normalized()
		var u := (up - f * up.dot(f)).normalized()
		out[BODY - 1] = Basis(u.cross(f), u, f)
		var g := f
		var w := u
		for i in range(BODY - 2, -1, -1):
			var d := (x[i] - x[i + 1]).normalized()
			w = _carry(g, d, w)
			g = d
			out[i] = Basis(w.cross(d), w, d)
		g = f
		w = u
		for i in range(BODY, N - 1):
			var d := (x[i] - x[i + 1]).normalized()
			w = _carry(g, d, w)
			g = d
			out[i] = Basis(w.cross(d), w, d)
		return out

	## Vị trí một xương theo trục con vật. Tự nhân dồn vì get_bone_global_pose() của Godot 4.8 giữ mãi kết quả lần gọi đầu (xem actor.gd).
	static func at_bone(s: Skeleton3D, i: int) -> Transform3D:
		var x := s.get_bone_pose(i)
		i = s.get_bone_parent(i)
		while i >= 0:
			x = s.get_bone_pose(i) * x
			i = s.get_bone_parent(i)
		return x

	static func _carry(a: Vector3, b: Vector3, u: Vector3) -> Vector3:
		var c := a.dot(b)
		if c > -0.999:
			var ax := a.cross(b)
			u = u * c + ax.cross(u) + ax * (ax.dot(u) / (1.0 + c))
		return (u - b * u.dot(b)).normalized()

	func _shove(a: int, b: int, v: Vector3) -> void:
		for i in range(a, b + 1):
			old[i] -= v * DT

	func _start() -> void:
		var out := Vector3(side, 0, 0)
		match how:
			"side":
				_shove(0, 5, push * 1.3 + out * 1.0 + Vector3(0, 0.4, 0))
				_shove(0, 2, out * 0.8)
			"rear":
				_shove(0, 6, Vector3(0, 1.6, -1.0))
			"writhe":
				_shove(0, 3, push * 1.4 + Vector3(0, 0.9, 0))
			"coil":
				_shove(0, 4, out * 1.1 + push * 0.4)
			"sag":
				_shove(0, 3, Vector3(0, -0.4, -0.5) + out * 0.25)
			"blast":
				for i in N:
					var k := 1.0 - absf(i - 5.0) / 17.0
					old[i] -= (push * 2.6 * k + Vector3(0, 4.0 * k, 0) + out * 0.5 * sin(i * 0.6)) * DT
			"blast_roll":
				for i in N:
					var k := clampf(1.0 - absf(i - 13.0) / 13.0, 0.0, 1.0)
					old[i] -= (push * 2.0 + Vector3(0, 4.4 * k + 0.6, 0) + out * (i - 9.0) * 0.22) * DT
			"shock", "burn":
				pass

	func step() -> void:
		t += DT * pace
		# cơ: hold = sức giữ cổ đứng, bend = độ cong muốn có ở từng đốt, grip = sức uốn
		var hold := 0.0
		var grip := 0.0
		var lift := Vector3.ZERO
		var rub := 0.93   # đất ghì lại: càng nhỏ càng dính
		match how:
			"side":
				hold = 0.30 * (1.0 - smoothstep(0.0, 0.22, t))
				grip = 0.30 * (1.0 - smoothstep(0.35, 1.0, t))
			"rear":   # gượng ngóc lên rồi đổ sập tới trước
				hold = 0.10 * (1.0 - smoothstep(0.30, 0.50, t))
				lift = Vector3(0, 0.26, -0.12) * smoothstep(0.0, 0.25, t) if t < 0.45 else Vector3.ZERO
				if t >= 0.45 and t - DT * pace < 0.45:
					_shove(0, 5, Vector3(side * 0.6, -0.8, 1.3))
				grip = 0.12 * (1.0 - smoothstep(0.5, 1.0, t))
			"writhe":
				hold = 0.10 * (1.0 - smoothstep(0.05, 0.25, t))
				grip = 0.55 * (1.0 - smoothstep(0.75, 1.20, t))
			"coil":
				hold = 0.16 * (1.0 - smoothstep(0.10, 0.45, t))
				grip = 0.95 * smoothstep(0.05, 0.35, t) * (1.0 - smoothstep(1.35, 1.7, t))
				rub = 0.99 if t < 1.3 else 0.95
			"sag":
				hold = 0.05 * (1.0 - smoothstep(0.0, 0.20, t))
				grip = 0.16 * smoothstep(0.05, 0.25, t) * (1.0 - smoothstep(0.8, 1.2, t))
			"shock":   # cứng đờ, run bần bật, đổ như khúc gỗ rồi mới mềm
				hold = 0.45 * (1.0 - smoothstep(0.32, 0.50, t))
				grip = 0.7 * (1.0 - smoothstep(0.75, 0.95, t))
				lift = Vector3(sin(t * 95.0) * 0.022, 0.05, 0) if t < 0.40 else Vector3.ZERO
			"burn":
				hold = 0.22 * (1.0 - smoothstep(0.20, 0.60, t))
				grip = 0.7 * (1.0 - smoothstep(1.25, 1.6, t))
				rub = 0.98 if t < 1.2 else 0.95
			"blast", "blast_roll":
				grip = 0.10 * (1.0 - smoothstep(0.3, 0.8, t))
		var fall := Vector3(0, -13.0 * DT * DT, 0)
		for i in N:
			var v := (x[i] - old[i]) * 0.996
			old[i] = x[i]
			x[i] += v + fall
		if hold > 0.0:
			var o := x[BODY + 3] - home[BODY + 3]   # neo vào khúc bụng: neo ngay gốc cổ thì cổ kéo cả thân lên trời
			for i in BODY:
				var up_i := (BODY - i) / float(BODY)
				x[i] = x[i].lerp(home[i] + o + lift * up_i, hold)
		if grip > 0.0:
			for i in range(1, N - 1):
				var a := x[i + 1]
				var b := x[i - 1]
				var d := b - a
				var nrm := Vector3(d.z, 0, -d.x)
				var l := nrm.length()
				if l < 0.05:   # đoạn đang dựng đứng: không uốn ngang được
					continue
				nrm /= l
				var e := (_curve(i) * 0.03 - (x[i] - (a + b) * 0.5).dot(nrm)) * grip * minf(l / 0.12, 1.0)
				x[i] += nrm * e * 0.5
				x[i - 1] -= nrm * e * 0.25
				x[i + 1] -= nrm * e * 0.25
		for it in 5:
			for i in N - 1:
				var d := x[i + 1] - x[i]
				var c := d * (0.5 - 0.5 * gap[i] / maxf(d.length(), 1e-4))
				x[i] += c
				x[i + 1] -= c
			for i in N - 2:   # sống lưng không gập quá 45 độ một khớp
				var d := x[i + 2] - x[i]
				var m := (gap[i] + gap[i + 1]) * 0.925
				var l := d.length()
				if l < m and l > 1e-4:
					var c := d * (0.5 - 0.5 * m / l) * 0.7
					x[i] += c
					x[i + 2] -= c
		# khúc này đè khúc kia thì đẩy nhau ra, nhấc lên chứ không xuyên qua
		for i in range(0, N - 5):
			for j in range(i + 5, N):
				var d := x[j] - x[i]
				var m := (fat[i] + fat[j]) * 0.92
				if absf(d.x) < m and absf(d.z) < m and d.length_squared() < m * m:
					var l := maxf(d.length(), 1e-3)
					var c := d * (0.5 - 0.5 * m / l) * 0.5
					x[i] += c
					x[j] -= c
		for i in N:
			var y := fat[i] + x[i].x * slope.x + x[i].z * slope.z if slope != Vector3.ZERO else fat[i]
			if x[i].y < y + 0.002:
				x[i].y = maxf(x[i].y, y)
				var v := x[i] - old[i]
				old[i] = Vector3(x[i].x - v.x * rub, x[i].y + minf(v.y, 0.0) * 0.12, x[i].z - v.z * rub)

	## Độ cong của đốt i lúc này; dương = cong về một bên, đổi dấu dọc thân là uốn chữ S.
	func _curve(i: int) -> float:
		match how:
			"writhe":
				return 1.25 * sin(t * 15.0 - i * 0.85) * side
			"coil":
				return side * smoothstep(0.0, 0.6, t) * lerpf(1.15, 1.55, i / float(N))
			"burn":
				return side * (1.35 * smoothstep(0.05, 0.6, t) * (1.0 if i < 12 else -1.0) + 0.5 * sin(t * 24.0 + i * 1.3))
			"side":
				return 0.6 * sin(t * 9.0 - i * 0.7)
			"sag":   # sụm xuống thành mấy khúc gấp
				return 1.0 * sin(i * 0.95) * side
			"shock":
				return 0.25 * sin(t * 80.0 + i * 2.1)
		return 0.0

	## Nghiêng mình bao nhiêu khi đã nằm: (thân và cổ, đầu, đuôi).
	func _roll() -> Vector3:
		match how:
			"side": return Vector3(1.25, 1.45, 0.75) * smoothstep(0.10, 0.60, t)
			"rear": return Vector3(0.35, 0.55, 0.15) * smoothstep(0.55, 0.85, t)
			"writhe": return Vector3(2.85, 1.70, 2.75) * smoothstep(0.55, 1.15, t)
			"coil": return Vector3(0.45, 1.20, 0.30) * smoothstep(0.30, 1.0, t)
			"sag": return Vector3(0.55, 1.05, 0.0) * smoothstep(0.25, 0.80, t)
			"shock": return Vector3(1.40, 1.45, 1.40) * smoothstep(0.35, 0.75, t)
			"burn": return Vector3(0.9, 1.35, 1.6) * smoothstep(0.50, 1.20, t)
			"blast": return Vector3(1.9, 1.60, 1.1) * smoothstep(0.05, 0.60, t)
			"blast_roll": return Vector3(TAU - 1.2, TAU - 1.4, TAU - 0.6) * smoothstep(0.0, 0.75, t)
		return Vector3.ZERO

	func pose(sk: Skeleton3D) -> void:
		var f := _frames()
		# lưng luôn quay lên trời khi chưa nghiêng: kéo dần về, tránh đột ngột lúc thân dựng đứng
		var ax := (x[BODY - 1] - x[BODY]).normalized()
		var flat := Vector3.UP - ax * ax.y
		if flat.length() > 0.35:
			up = up.lerp(flat.normalized(), 0.12).normalized()
		var r := _roll() * -side
		var g: Array[Basis] = []
		g.resize(N - 1)
		for i in N - 1:
			var a := lerpf(r.x, r.y, clampf((5 - i) / 5.0, 0.0, 1.0)) if i < BODY else lerpf(r.x, r.z, clampf((i - BODY) / 6.0, 0.0, 1.0))
			var b: Basis = f[i]
			g[i] = (Basis(b.z, a) * b * off[i]).orthonormalized()
		sk.set_bone_pose_position(0, x[BODY] - node)
		sk.set_bone_pose_rotation(0, g[BODY - 1].get_rotation_quaternion())
		for i in range(BODY - 2, -1, -1):
			sk.set_bone_pose_rotation(_bone(i), (g[i + 1].inverse() * g[i]).get_rotation_quaternion())
		for i in range(BODY, N - 1):
			sk.set_bone_pose_rotation(_bone(i), (g[i - 1].inverse() * g[i]).get_rotation_quaternion())
		sk.set_bone_pose_rotation(JAW, Quaternion.from_euler(Vector3(lerpf(jaw, 0.42, smoothstep(0.0, 0.25, t)) - 0.20 * smoothstep(0.5, 0.9, t), 0, 0)))
		for s in [0, 1]:   # râu rũ xuống
			var k := smoothstep(0.1, 0.7, t)
			sk.set_bone_pose_rotation(9 + s * 2, sk.get_bone_pose_rotation(9 + s * 2).slerp(Quaternion.IDENTITY, k * 0.2))
			sk.set_bone_pose_rotation(10 + s * 2, sk.get_bone_pose_rotation(10 + s * 2).slerp(Quaternion.IDENTITY, k * 0.2))


# ------------------------------------------------------------ dựng lưới

static func _mesh(q: Dictionary, at: Array) -> ArrayMesh:
	var skin: Color = q.fur
	var gold: Color = q.mane
	var pale := Color("#cfc48f")
	var dark := skin.darkened(0.30)
	var red := Color("#c8321e")
	var horn := Color("#efe2bd")
	var h := Hide.new()
	var k := Kit.new(5)
	# da: đi từ chót đuôi tới gáy, giữa hai khớp có một vòng của riêng đốt, ngay khớp thì chia đôi
	var spine := [[Vector3(0, 0.012, -0.06 - SEG * TAILS), 0.010, TAIL + TAILS - 1]]
	for i in range(TAILS - 1, -1, -1):
		spine.append([at[TAIL + i], FAT_TAIL[i], TAIL + i])
	for i in range(1, HEAD + 1):
		spine.append([at[i], FAT_NECK[i], i])
	var rings := []
	for i in spine.size():
		var o: Vector3 = spine[i][0]
		var r: float = spine[i][1]
		var b: int = spine[i][2]
		var tail := b >= TAIL
		# xương đuôi mọc ngược chiều đi: đoạn trước khớp là của chính nó, đoạn sau là của xương kế về phía thân
		var here := b
		var next: int = (b - 1 if b > TAIL else 0) if tail else b
		var prev: int = b if tail else b - 1
		rings.append([o, r, r * 1.02, r * 0.97, {here: 1.0} if i == 0 else {prev: 0.5, next: 0.5}])
		if i < spine.size() - 1:
			var o1: Vector3 = spine[i + 1][0]
			var r1: float = spine[i + 1][1]
			var m := o.lerp(o1, 0.5)
			var rm := (r + r1) * 0.5
			rings.append([m, rm * 1.015, rm * 1.035, rm * 0.985, {next: 1.0}])
	var last := rings.size() - 1
	h.loft(rings, 16, func(up: float, t: float) -> Color:
		var ring := roundi(t * last)
		var base := skin.darkened(0.10) if ring % 2 == 0 else skin.lightened(0.05)
		var band := dark if (ring / 2) % 3 == 0 else base
		var c := base.lerp(band, smoothstep(0.05, 0.6, up)).lerp(dark, smoothstep(0.80, 1.0, up) * 0.6)
		return (pale if ring % 2 == 0 else pale.darkened(0.16)).lerp(c, smoothstep(-0.62, -0.42, up)))
	# vây lưng: cao ở gáy và giữa lưng, thấp dần về đuôi
	for i in range(1, spine.size() - 1):
		var o: Vector3 = spine[i][0]
		var o1: Vector3 = spine[i + 1][0]
		var d := (o1 - o).normalized()
		var u := d.cross(Vector3.RIGHT).normalized()
		var b: int = spine[i][2]
		k.bone = (b - 1 if b > TAIL else 0) if b >= TAIL else b
		for z in 2:
			var c := o.lerp(o1, 0.25 + z * 0.5)
			var r := lerpf(spine[i][1], spine[i + 1][1], 0.25 + z * 0.5)
			var l := r * (0.95 if z == 0 else 1.35)
			var root := c + u * r * 0.90
			# vây hình lưỡi lửa: gốc đỏ, ngọn vàng
			var mid := root + u * l * 0.55 - d * 0.045
			k.tri(root - d * 0.055, root + d * 0.050, mid, red, c + Vector3(0.4, 0, 0))
			k.tri(root - d * 0.055, mid, root + u * l * 0.52 - d * 0.090, red.lightened(0.10), c + Vector3(0.4, 0, 0))
			k.tri(mid, root + u * l * 0.52 - d * 0.090, root + u * l - d * 0.125, gold, c + Vector3(0.4, 0, 0))
			# vảy xếp lớp hai bên lưng, mỗi vảy vểnh một chút, mép sáng
			for y in 4:
				for s in ([-1.0, 1.0] if y > 0 or z == 0 else [1.0]):
					var a: float = s * (0.24 + y * 0.44 + 0.22 * z)
					var out: Vector3 = (Vector3.RIGHT * sin(a) + u * cos(a)).normalized()
					var side := d.cross(out).normalized() * r * 0.215
					var at0: Vector3 = c + out * r * 1.012
					var tint: Color = k.jit(skin.lightened(0.10 - 0.05 * y) if (i + z) % 3 else dark.lightened(0.04), 0.08)
					var tip := at0 - d * 0.060 + out * 0.012
					var rise := at0 + out * 0.017
					k.tri(at0 + d * 0.030 - side * 0.7, at0 - side, rise, tint, c)
					k.tri(at0 + d * 0.030 + side * 0.7, at0 + side, rise, tint, c)
					k.tri(at0 + d * 0.030 - side * 0.7, at0 + d * 0.030 + side * 0.7, rise, tint, c)
					k.tri(at0 - side, tip, rise, tint.lightened(0.16), c)
					k.tri(at0 + side, tip, rise, tint.lightened(0.16), c)
	# chót đuôi xoè như vây cá
	k.bone = TAIL + TAILS - 1
	var e: Vector3 = at[TAIL + TAILS - 1]
	for s in [-1.0, 1.0]:
		for i in 4:   # chót đuôi là một chùm lửa
			var x: float = s * (0.04 + i * 0.065)
			var l := 0.40 - i * 0.065
			k.tri(e + Vector3(x * 0.3 - s * 0.02, 0.01, -0.02), e + Vector3(x * 0.3 + s * 0.045, 0.01, -0.04), e + Vector3(x, 0.03 + 0.015 * i, -l * 0.62), red, Vector3(0, -1, 0))
			k.tri(e + Vector3(x * 0.3 + s * 0.045, 0.01, -0.04), e + Vector3(x, 0.03 + 0.015 * i, -l * 0.62), e + Vector3(x * 1.25 + s * 0.03, 0.05, -l), gold if i % 2 else gold.lightened(0.12), Vector3(0, -1, 0))
	# đầu: sọ liền ra mõm
	var o := Vector3(0, 0.96, 0.40)
	var mark := func(up: float, t: float) -> Color:
		return skin.lightened(0.06).lerp(skin, smoothstep(-0.3, 0.3, up)).lerp(dark, smoothstep(0.55, 1.0, up) * (1.0 - 0.6 * t))
	h.loft([[o + Vector3(0, 0.02, -0.17), 0.050, 0.050, 0.050, {HEAD: 1.0}], [o + Vector3(0, 0.035, -0.13), 0.125, 0.100, 0.105, {HEAD: 1.0}],
		[o + Vector3(0, 0.05, -0.04), 0.166, 0.128, 0.125, {HEAD: 1.0}], [o + Vector3(0, 0.055, 0.06), 0.165, 0.128, 0.100, {HEAD: 1.0}],
		[o + Vector3(0, 0.050, 0.15), 0.130, 0.088, 0.066, {HEAD: 1.0}], [o + Vector3(0, 0.042, 0.23), 0.102, 0.058, 0.050, {HEAD: 1.0}],
		[o + Vector3(0, 0.040, 0.31), 0.098, 0.056, 0.046, {HEAD: 1.0}], [o + Vector3(0, 0.040, 0.355), 0.070, 0.044, 0.036, {HEAD: 1.0}],
		[o + Vector3(0, 0.038, 0.375), 0.030, 0.020, 0.016, {HEAD: 1.0}]], 12, mark)
	h.loft([[o + Vector3(0, -0.050, 0.02), 0.100, 0.022, 0.045, {JAW: 1.0}], [o + Vector3(0, -0.050, 0.12), 0.092, 0.018, 0.034, {JAW: 1.0}],
		[o + Vector3(0, -0.046, 0.22), 0.078, 0.014, 0.026, {JAW: 1.0}], [o + Vector3(0, -0.042, 0.30), 0.058, 0.012, 0.020, {JAW: 1.0}],
		[o + Vector3(0, -0.038, 0.335), 0.022, 0.008, 0.010, {JAW: 1.0}]], 10, func(up: float, _t: float) -> Color:
			return Color("#b8404a") if up > 0.5 else pale)
	k.bone = HEAD
	k.ball(o + Vector3(0, 0.080, 0.335), Vector3(0.066, 0.038, 0.040), skin.darkened(0.2), 8)
	# mào lửa trên mũi, cuộn ngược lên trán
	for i in 5:
		var l := [0.10, 0.165, 0.21, 0.17, 0.12][i] as float
		var p0 := o + Vector3(0, 0.095 + i * 0.012, 0.345 - i * 0.050)
		k.tube([p0, p0 + Vector3(0, l * 0.60, -l * 0.10), p0 + Vector3(0, l, -l * 0.60)], 0.026, 0.002, red if i % 2 else gold, 6)
	for s in [-1.0, 1.0]:   # ngọc mang ở cổ họng
		k.ball(o + Vector3(s * 0.150, 0.020, 0.020), Vector3(0.022, 0.030, 0.030), Color(0.40, 1.0, 0.80, 0.15), 7)
	for s in [-1.0, 1.0]:
		k.bone = HEAD
		k.ball(o + Vector3(s * 0.112, 0.112, 0.120), Vector3(0.054, 0.046, 0.040), dark.darkened(0.45), 9)
		k.ball(o + Vector3(s * 0.120, 0.116, 0.132), Vector3(0.042, 0.036, 0.034), q.eye, 9)
		k.ball(o + Vector3(s * 0.140, 0.120, 0.156), Vector3(0.008, 0.026, 0.010), Color("#17131a"), 6)
		k.tube([o + Vector3(s * 0.035, 0.125, 0.205), o + Vector3(s * 0.105, 0.172, 0.140), o + Vector3(s * 0.180, 0.205, 0.040), o + Vector3(s * 0.235, 0.265, -0.030)], 0.030, 0.006, gold, 6)   # chân mày lửa
		# sừng nai hai nhánh, gốc bịt đồng
		var hn := [o + Vector3(s * 0.085, 0.14, -0.04), o + Vector3(s * 0.165, 0.29, -0.13), o + Vector3(s * 0.235, 0.41, -0.27), o + Vector3(s * 0.225, 0.52, -0.44)]
		k.tube(hn, 0.044, 0.005, horn, 8)
		k.tube([hn[1], o + Vector3(s * 0.255, 0.375, -0.09), o + Vector3(s * 0.290, 0.470, -0.10)], 0.026, 0.003, horn, 6)
		k.tube([hn[2], o + Vector3(s * 0.315, 0.480, -0.27), o + Vector3(s * 0.345, 0.560, -0.31)], 0.021, 0.003, horn, 6)
		k.rod(hn[0].lerp(hn[1], 0.22), hn[0].lerp(hn[1], 0.42), 0.047, 0.044, Color("#f0c04a"), 9)
		# bờm lửa sau mang: hai hàng lưỡi đỏ vàng xuôi về sau
		for r in 2:
			for i in 6:
				var a := 0.15 + i * 0.42
				var c := o + Vector3(0, 0.035, -0.06 - r * 0.05)
				var d := Vector3(s * sin(a), cos(a), 0)
				var p0 := c + d * 0.115
				var l := (0.25 if r == 0 else 0.33) * (1.0 - 0.07 * i)
				k.tube([p0, p0 + d * l * 0.45 + Vector3(0, 0.01, -l * 0.35), p0 + d * l * 0.62 + Vector3(0, 0.05, -l * 0.95)], 0.036, 0.003, k.jit(gold if (i + r) % 2 else red, 0.08), 5)
		for i in 3:   # râu cằm
			k.bone = JAW
			k.tube([o + Vector3(s * (0.015 + i * 0.022), -0.060, 0.245 - i * 0.055), o + Vector3(s * (0.025 + i * 0.026), -0.130, 0.225 - i * 0.055), o + Vector3(s * (0.020 + i * 0.022), -0.190 + i * 0.02, 0.170 - i * 0.055)], 0.017, 0.002, gold, 5)
		k.bone = HEAD
		for i in 3:
			var z := 0.315 - i * 0.075
			k.rod(o + Vector3(s * (0.062 + i * 0.012), 0.005, z), o + Vector3(s * (0.062 + i * 0.012), -0.070 + i * 0.016, z + 0.008), 0.014 - i * 0.002, 0.0, Color("#fbf6e6"), 5)
		var w := 9 if s > 0.0 else 11
		k.bone = w
		k.tube([o + Vector3(s * 0.08, 0.05, 0.31), o + Vector3(s * 0.165, 0.095, 0.375), o + Vector3(s * 0.24, 0.085, 0.40)], 0.017, 0.011, gold, 5)
		k.bone = w + 1
		k.tube([o + Vector3(s * 0.235, 0.086, 0.40), o + Vector3(s * 0.34, -0.02, 0.34), o + Vector3(s * 0.36, -0.18, 0.24)], 0.011, 0.003, gold, 5)
		k.bone = JAW
		k.rod(o + Vector3(s * 0.045, -0.045, 0.290), o + Vector3(s * 0.045, 0.005, 0.296), 0.011, 0.0, Color("#fbf6e6"), 5)
	return h.mesh(k)
