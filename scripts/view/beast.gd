extends Node3D
## Sói, dơi và thuồng luồng: lưới dựng bằng code, khung xương nhỏ, dáng chạy và vỗ cánh tính bằng công thức.

const Kit = preload("res://scripts/view/mesh_kit.gd")
const V = preload("res://scripts/view/view3d.gd")

const KINDS := {
	"wolf": {"scale": 0.92, "fur": Color("#6f7687"), "mane": Color("#454a5c"), "eye": Color(1.0, 0.75, 0.2, 0.1)},
	"wolfking": {"scale": 1.95, "fur": Color("#4c3f52"), "mane": Color("#8f2430"), "eye": Color(1.0, 0.25, 0.15, 0.1)},
	"serpent": {"scale": 1.55, "fur": Color("#3f7f70"), "mane": Color("#d9a53c"), "eye": Color(1.0, 0.7, 0.15, 0.0)},
	"bat": {"scale": 0.95, "fur": Color("#4c3a63"), "mane": Color("#8a4a78"), "eye": Color(1.0, 0.35, 0.2, 0.1)},
}
## [tên, xương cha, vị trí]
const WOLF := [["body", -1, Vector3(0, 0.44, -0.22)], ["chest", 0, Vector3(0, 0.47, 0.10)], ["head", 1, Vector3(0, 0.58, 0.30)], ["jaw", 2, Vector3(0, 0.55, 0.42)],
	["tail1", 0, Vector3(0, 0.50, -0.36)], ["tail2", 4, Vector3(0, 0.44, -0.54)],
	["fl", 1, Vector3(0.10, 0.42, 0.14)], ["fl2", 6, Vector3(0.10, 0.22, 0.13)], ["fr", 1, Vector3(-0.10, 0.42, 0.14)], ["fr2", 8, Vector3(-0.10, 0.22, 0.13)],
	["bl", 0, Vector3(0.10, 0.42, -0.28)], ["bl2", 10, Vector3(0.10, 0.22, -0.34)], ["br", 0, Vector3(-0.10, 0.42, -0.28)], ["br2", 12, Vector3(-0.10, 0.22, -0.34)]]
const BAT := [["body", -1, Vector3(0, 0, 0)], ["l1", 0, Vector3(0.10, 0.05, 0)], ["l2", 1, Vector3(0.40, 0.09, 0)], ["r1", 0, Vector3(-0.10, 0.05, 0)], ["r2", 3, Vector3(-0.40, 0.09, 0)]]

## Thân (0) → cổ → đầu → hàm, rồi tám đốt đuôi.
const SERPENT := [["body", -1, Vector3(0, 0.17, 0)], ["neck1", 0, Vector3(0, 0.34, 0.24)], ["neck2", 1, Vector3(0, 0.66, 0.36)], ["head", 2, Vector3(0, 0.96, 0.40)], ["jaw", 3, Vector3(0, 0.95, 0.50)],
	["t1", 0, Vector3(0, 0.15, -0.22)], ["t2", 5, Vector3(0, 0.14, -0.44)], ["t3", 6, Vector3(0, 0.13, -0.66)], ["t4", 7, Vector3(0, 0.11, -0.87)], ["t5", 8, Vector3(0, 0.09, -1.06)], ["t6", 9, Vector3(0, 0.07, -1.24)], ["t7", 10, Vector3(0, 0.05, -1.40)]]

static var _cache := {}
## Bộ ngẫu nhiên riêng: phần hình không được đụng vào randf() chung của luật chơi.
static var _rng := RandomNumberGenerator.new()

## Đớp: há miệng chồm tới, ngoạm trúng đúng lúc Moves.BITE rồi rút về (giây).
const SNAP := 0.16
const BITE_LEN := 0.46
const HIT_LEN := 0.32
const HIT_GAP := 0.5
## Mõm dài hơn khoảng cách giao chiến, nên lúc đánh nhau thì lùi lại chừng này (đơn vị của con vật) kẻo đầu chui vào người ta.
const BACK := {"wolf": 0.18, "wolfking": 0.34, "serpent": 0.42, "bat": 0.0}
## Tâm thân sói lúc đứng, và độ cao tâm lúc nằm nghiêng.
const MID := Vector3(0, 0.42, 0)
const LIE := 0.17

var kind := ""
var body: MeshInstance3D
var sk: Skeleton3D
## Dơi chết thì tự rơi chừng này mét (Actor không hạ độ cao giúp).
var drop := 1.15
var ph := 0.0
## Đang giáp mặt đối thủ (Actor đặt mỗi khung).
var fights := false
var _off := 0.0
var _t := 0.0
var _bite := -1.0
var _cast := 9.0
var _hit := 9.0
var _push := Vector3.ZERO   # hướng đòn đẩy tới, theo trục của con vật
var _force := 1.0
var _dead := -1.0
var _way := 0               # biến thể gục: 0 ngã trái, 1 ngã phải, 2 chúi đầu
var _side := 1.0
var _cause := ""
var _heavy := false
var _from: Array[Quaternion] = []
var _from_at := Transform3D.IDENTITY
var _mix := 1.0


func setup(k: String) -> void:
	kind = k
	var bones: Array = {"bat": BAT, "serpent": SERPENT}.get(k, WOLF)
	sk = Skeleton3D.new()
	for q in bones:
		sk.add_bone(q[0])
	for i in bones.size():
		var pa: int = bones[i][1]
		sk.set_bone_parent(i, pa)
		sk.set_bone_rest(i, Transform3D(Basis.IDENTITY, bones[i][2] - (bones[pa][2] if pa >= 0 else Vector3.ZERO)))
	sk.reset_bone_poses()
	add_child(sk)
	if not _cache.has(k):
		var kit := Kit.new(5)
		if k == "bat":
			_bat(kit, KINDS[k])
		elif k == "serpent":
			_serpent(kit, KINDS[k])
		else:
			_wolf(kit, KINDS[k])
		_cache[k] = [kit.mesh(V.toon(), true), sk.create_skin_from_rest_transforms()]
	body = MeshInstance3D.new()
	body.mesh = _cache[k][0]
	body.skin = _cache[k][1]
	sk.add_child(body)
	body.skeleton = NodePath("..")
	ph = _rng.randf() * TAU
	_t = _rng.randf() * 9.0
	_way = _rng.randi() % 3


func bite() -> void:
	_bite = 0.0


## Ra chiêu riêng: Sói Tinh ngửa cổ tru, Thuồng Luồng quất đuôi.
func cast() -> void:
	_cast = 0.0


## from_yaw_local: hướng đòn đẩy tới, so với hướng con vật đang nhìn.
func hit(from_yaw_local: float, heavy: bool) -> void:
	if _dead >= 0.0 or _hit < HIT_GAP or (_bite >= 0.0 and _bite < SNAP + 0.08):
		return
	if not heavy and (kind == "wolfking" or kind == "serpent"):
		return
	_hit = 0.0
	_push = Vector3(sin(from_yaw_local), 0, cos(from_yaw_local))
	_force = 1.35 if heavy else 1.0


func die(cause := "", push_local := 0.0, heavy := false) -> void:
	if _dead >= 0.0:
		return
	_from.clear()
	for i in sk.get_bone_count():
		_from.append(sk.get_bone_pose_rotation(i))
	_from_at = transform
	_dead = 0.0
	_mix = 0.0
	_cause = cause
	_heavy = heavy
	_push = Vector3(sin(push_local), 0, cos(push_local))
	_side = -1.0 if _way == 0 else 1.0
	if absf(_push.x) > 0.35:   # đòn từ bên hông thì ngã theo đòn
		_side = signf(_push.x)


func _rot(i: int, x := 0.0, y := 0.0, z := 0.0) -> void:
	var q := Quaternion.from_euler(Vector3(x, y, z))
	sk.set_bone_pose_rotation(i, q if _mix >= 1.0 else _from[i].slerp(q, _mix))


## Đặt cả con: xoay quanh pivot, pivot nằm ở at.
func _put(b: Basis, at: Vector3, pivot := Vector3.ZERO) -> void:
	var x := Transform3D(b, at - b * pivot - Vector3(0, 0, _off))
	transform = x if _mix >= 1.0 else _from_at.interpolate_with(x, _mix)


## Rơi nhanh dần từ 0 tới 1 rồi nảy nhẹ một cái.
static func _land(u: float, bounce := 0.10) -> float:
	if u < 1.0:
		return maxf(u, 0.0) * maxf(u, 0.0)
	return 1.0 - bounce * sin(minf((u - 1.0) / 0.5, 1.0) * PI)


## Đổi mét ngoài trận ra đơn vị của con vật (Actor phóng to thu nhỏ cả con).
func _unit() -> float:
	return 1.0 / maxf(get_parent().scale.y, 0.01)


func tick(dt: float, speed: float) -> void:
	_t += dt
	if _dead >= 0.0:
		_dead += dt
		_mix = smoothstep(0.0, 0.12, _dead)
		match kind:
			"bat": _die_bat()
			"serpent": _die_serpent()
			_: _die_wolf()
		return
	var was := _off
	_off = lerpf(_off, BACK[kind] if fights else 0.0, 1.0 - exp(-dt * 4.0))
	speed = maxf(speed, absf(_off - was) / dt)   # lùi thì chân cũng phải bước
	# lấy đà ngả ra sau, bổ tới; hàm há to rồi khép lại đúng lúc chạm
	var back := 0.0
	var lunge := 0.0
	var gape := 0.0
	if _bite >= 0.0:
		_bite += dt
		back = sin(clampf(_bite / 0.11, 0.0, 1.0) * PI)
		lunge = pow(clampf((_bite - 0.05) / (SNAP - 0.05), 0.0, 1.0), 1.6) * (1.0 - smoothstep(SNAP + 0.04, BITE_LEN, _bite))
		gape = smoothstep(0.0, 0.09, _bite) * (1.0 - smoothstep(SNAP - 0.035, SNAP + 0.01, _bite))
		if _bite >= BITE_LEN:
			_bite = -1.0
	_hit += dt
	_cast += dt
	var jolt := 0.0
	if _hit < HIT_LEN:
		jolt = _force * smoothstep(0.0, 0.05, _hit) * (1.0 - smoothstep(0.08, HIT_LEN, _hit)) * (1.0 - maxf(lunge, back))
	match kind:
		"bat": _tick_bat(dt, lunge, back, jolt)
		"serpent": _tick_serpent(dt, speed, lunge, back, gape, jolt)
		_: _tick_wolf(dt, speed, lunge, back, gape, jolt)


func _tick_wolf(dt: float, speed: float, lunge: float, back: float, gape: float, jolt: float) -> void:
	var run := clampf(speed / 1.4, 0.0, 1.0)
	var calm := 1.0 - run
	ph = fposmod(ph + dt * maxf(speed * 4.6, 0.0), TAU)
	var s := sin(ph)
	var c := cos(ph)
	var br := sin(_t * 3.4) * calm
	var howl := smoothstep(0.0, 0.22, _cast) * (1.0 - smoothstep(0.95, 1.3, _cast))
	# trúng đòn: khuỵu chân, người dạt và nghiêng theo đòn, cổ rụt, đầu văng theo
	var duck := 0.07 * jolt + 0.03 * back
	position = Vector3(_push.x * 0.08 * jolt, absf(s) * 0.10 * run - duck + absf(_push.x) * 0.022 * jolt, _push.z * 0.08 * jolt + lunge * 0.27 - back * 0.07 - _off)
	rotation = Vector3(0, 0, -_push.x * 0.20 * jolt)
	# phi nước đại: lưng gập duỗi, hai chân trước và hai chân sau lệch nhịp
	_rot(0, c * 0.14 * run - lunge * 0.06)
	_rot(1, -c * 0.24 * run + br * 0.045 - back * 0.12 + lunge * 0.10 + _push.z * 0.14 * jolt - 0.30 * howl, 0.0, br * 0.02)
	_rot(2, c * 0.14 * run + sin(_t * 1.3) * 0.07 * calm - back * 0.30 + lunge * 0.16 + (0.20 + _push.z * 0.45) * jolt - 0.85 * howl,
		sin(_t * 0.8) * 0.18 * calm + _push.x * 0.65 * jolt, -_push.x * 0.30 * jolt)
	_rot(3, 0.08 + 0.75 * gape + 0.10 * run + (0.05 + br * 0.05) * calm + 0.30 * jolt + 0.40 * howl)
	var wag := sin(_t * (3.0 + calm * 2.0))
	_rot(4, -0.25 + s * 0.22 * run + 0.35 * jolt, wag * 0.28)
	_rot(5, -0.15 + c * 0.25 * run, sin(_t * (3.0 + calm * 2.0) - 0.8) * 0.38)
	var bend := sqrt(duck * 10.7)   # gập gối đúng bằng độ khuỵu để bàn chân vẫn trên mặt đất
	var off := [[6, 0.0], [8, 0.55], [10, 2.7], [12, 3.25]]
	for o in off:
		var a: float = ph + o[1]
		var b := bend if o[0] < 10 else bend * 1.35   # đầu gối sau lệch ra sau nên phải gập nhiều hơn
		_rot(o[0], -sin(a) * 0.85 * run - b - lunge * (0.32 if o[0] < 10 else -0.42))
		_rot(o[0] + 1, maxf(0.0, cos(a)) * 1.05 * run * (1.0 if o[0] < 10 else 0.9) + b)


## Trườn: sóng chạy dọc đuôi, cổ vươn cao đung đưa, đớp thì bổ đầu xuống, trúng đòn nặng thì cổ bật ngược.
func _tick_serpent(dt: float, speed: float, lunge: float, back: float, gape: float, jolt: float) -> void:
	ph = fposmod(ph + dt * (1.5 + speed * 3.2), TAU)
	var br := sin(_t * 2.1) * 0.035
	position = _push * 0.07 * jolt - Vector3(0, 0, _off)
	_rot(0, 0.0, sin(ph) * 0.12)
	_rot(1, 0.32 * lunge - 0.05 - 0.14 * back + br - 0.26 * jolt, sin(ph + 0.9) * 0.12, -_push.x * 0.22 * jolt)
	_rot(2, 0.75 * lunge - 0.06 - 0.24 * back + sin(_t * 1.7) * 0.06 - br - 0.42 * jolt, sin(ph + 1.7) * 0.10, -_push.x * 0.25 * jolt)
	_rot(3, -0.35 * lunge + 0.12 * back + sin(_t * 1.1) * 0.07 + 0.25 * jolt, sin(_t * 0.9) * 0.20 + _push.x * 0.35 * jolt)
	_rot(4, 0.10 + 0.75 * gape + 0.06 * sin(_t * 2.3) + 0.45 * jolt)
	var whip := 0.42 * (1.0 - smoothstep(0.35, 0.8, _cast))   # quất một vòng sang hai bên, sóng dồn ra chót đuôi
	for i in 7:
		_rot(5 + i, 0.0, sin(ph - i * 0.85) * (0.26 + i * 0.03) * (1.0 + 0.5 * jolt) + sin(clampf(_cast - i * 0.02, 0.0, 0.8) * TAU / 0.55) * whip)


func _tick_bat(dt: float, lunge: float, back: float, jolt: float) -> void:
	ph = fposmod(ph + dt * (13.0 + 9.0 * jolt), TAU)
	var f := sin(ph)
	var sway := sin(_t * 1.9)
	# trúng đòn: tụt xuống, chao nghiêng, hai cánh lệch nhau rồi mới lấy lại thăng bằng
	position = Vector3(sway * 0.06, -f * 0.05 + sin(_t * 2.7) * 0.05 - 0.24 * jolt - 0.10 * lunge, lunge * 0.30 - back * 0.08) + _push * 0.16 * jolt
	rotation = Vector3(_push.z * 0.40 * jolt, 0, -sway * 0.10 - _push.x * 0.60 * jolt)
	_rot(0, 0.22 + 0.45 * lunge - 0.35 * back)
	var tuck := 0.45 * jolt
	_rot(1, 0, 0, 0.15 + f * 0.70 + tuck * (1.0 + _push.x) + 0.35 * back)
	_rot(2, 0, 0, -0.10 + sin(ph - 0.9) * 0.62 - tuck)
	_rot(3, 0, 0, -0.15 - f * 0.70 - tuck * (1.0 - _push.x) - 0.35 * back)
	_rot(4, 0, 0, 0.10 - sin(ph - 0.9) * 0.62 + tuck)


# ------------------------------------------------------------ gục (xong trong 1,2 giây, sau đó Actor cho chìm)

func _die_wolf() -> void:
	var big := kind == "wolfking"
	var m := _unit()
	if _cause == "blast" and not big:
		_fling(m)
		return
	var t := _dead * (0.7 if big else 1.0)   # con to đổ chậm hơn
	var slide := _push * 0.10 * minf(t / 0.4, 1.0)
	if _cause == "blast":
		var u := minf(t / 0.36, 1.0)
		slide = _push * 0.45 * m * u * (2.0 - u) + Vector3(0, sin(u * PI) * 0.22 * m, 0)
	if _way == 2 and _cause != "blast":
		# chúi đầu: hai chân trước sụm trước, mông đổ theo sau
		var a := _land(t / 0.24, 0.06)
		var b := _land((t - 0.13) / 0.32, 0.14)
		_put(Basis.from_euler(Vector3((a - b) * 0.55, 0, -_side * 0.22 * b)), Vector3(0, 0.42 - (a + b) * 0.105, 0.28 * minf(t / 0.45, 1.0)) + slide, MID)
		_rot(0)
		_rot(1, 0.10 * a)
		_rot(2, 0.42 * a - 0.30 * b, _side * 0.45 * b, -_side * 0.25 * b)
		_rot(3, 0.25 * b)
		_rot(4, 0.35 * (a - b) - 0.10 * b, 0.3 * _side * b)
		_rot(5, 0.10 * b, 0.4 * _side * b)
		for i in [6, 8]:
			_rot(i, -1.25 * a - 0.75 * (a - b), 0.0, 0.25 * a * (1.0 if i == 6 else -1.0))
			_rot(i + 1, -0.15 * a)
		for i in [10, 12]:
			_rot(i, 1.15 * b, 0.0, 0.30 * b * (1.0 if i == 10 else -1.0))
			_rot(i + 1, 0.35 * b)
		return
	var k := _land(t / 0.40, 0.09)
	var r := 1.48 * k
	_put(Basis.from_euler(Vector3(0, _side * 0.30 * k, -_side * r)), Vector3(_side * 0.16 * k, MID.y * cos(r) + LIE * sin(r), 0) + slide, MID)
	_limp(k, t)


## Người mềm oặt khi nằm nghiêng: chân duỗi so le, còn đạp nhẹ vài cái rồi thôi.
func _limp(k: float, t: float) -> void:
	var kick := sin(t * 26.0) * 0.16 * k * (1.0 - smoothstep(0.45, 0.95, t))
	_rot(0, 0.06 * k)
	_rot(1, -0.10 * k)
	_rot(2, 0.30 * k, _side * 0.16 * k)
	_rot(3, 0.35 * k)
	_rot(4, -0.10 - 0.35 * k, _side * 0.12 * k)
	_rot(5, 0.15 * k, _side * 0.10 * k)
	_rot(6, -0.55 * k + kick)
	_rot(7, 0.45 * k)
	_rot(8, -0.15 * k - kick)
	_rot(9, 0.70 * k)
	_rot(10, 0.60 * k - kick)
	_rot(11, 0.30 * k)
	_rot(12, 0.20 * k + kick)
	_rot(13, 0.55 * k)


## Trúng đá, đạn pháo: văng theo hướng nổ, lộn vòng, rơi nằm nghiêng rồi nảy một cái.
func _fling(m: float) -> void:
	var far := (1.05 if _heavy else 0.75) * m
	var high := (0.62 if _heavy else 0.42) * m
	var u := minf(_dead / 0.50, 1.0)
	var v := clampf((_dead - 0.50) / 0.24, 0.0, 1.0)
	var k := smoothstep(0.0, 0.9, u)
	var at := _push * far * (u + 0.20 * v * (2.0 - v))
	at.y = lerpf(MID.y, LIE, u) + 4.0 * high * (u * (1.0 - u) + 0.13 * v * (1.0 - v))
	var spin := TAU * u if _heavy else 0.9 * sin(u * PI)
	var tip := Basis(Vector3.UP.cross(_push).normalized(), spin + 0.18 * sin(v * PI))
	_put(tip * Basis.from_euler(Vector3(0, _side * 0.5 * v, -_side * 1.48 * k)), at, MID)
	_limp(k, _dead)


## Cổ ngóc lên lần cuối rồi đổ vật sang bên; đuôi quẫy yếu dần.
func _die_serpent() -> void:
	var blast := _cause == "blast"
	var up := sin(clampf(_dead / 0.26, 0.0, 1.0) * PI) * (1.6 if blast else 1.0)
	var k := _land((_dead - 0.10) / 0.62, 0.07)
	var u := minf(_dead / 0.45, 1.0)
	var at := _push * (0.35 * _unit() * u * (2.0 - u) if blast else 0.0)
	at.y = sin(u * PI) * 0.12 * _unit() if blast else 0.0
	_put(Basis.IDENTITY, at)
	var z := -_side * k
	_rot(0, 0.0, _side * 0.15 * k)
	_rot(1, 0.95 * k - 0.22 * up, 0.0, 0.40 * z)
	_rot(2, 0.72 * k - 0.30 * up, 0.0, 0.25 * z)
	_rot(3, 0.20 * up - 1.35 * k, _side * 0.30 * k, 0.50 * z)
	_rot(4, 0.55 * k + 0.40 * up)
	var fade := 1.0 - smoothstep(0.25, 1.15, _dead)
	for i in 7:
		_rot(5 + i, 0.0, sin(ph + _dead * 13.0 - i * 0.85) * (0.30 + i * 0.04) * fade * (1.3 if blast else 1.0) + _side * 0.20 * (1.0 - fade))


func _die_bat() -> void:
	var m := _unit()
	var fall := drop * m - 0.14   # thân dừng lại khi vừa chạm đất
	var shot := _cause == "arrow" or _cause == "blast"
	var u := minf(_dead / (0.72 if shot else 0.50), 1.0)
	var v := clampf((_dead - (0.72 if shot else 0.50)) / 0.24, 0.0, 1.0)
	var hop := sin(v * PI) * 0.09 * m
	var flat := smoothstep(0.80, 1.0, u)   # chạm đất thì cánh xoè bẹt ra
	if shot:
		# xoáy như chong chóng: một cánh gập, cánh kia còn đập
		var turn := _side * TAU * 1.75 * u
		var wide := 0.26 * m * sin(u * PI)
		var at := Vector3(sin(turn) * wide, -fall * pow(u, 1.7) + hop, cos(turn) * wide - wide)
		if _cause == "blast":
			at += _push * (0.95 if _heavy else 0.65) * m * (u * (1.6 - 0.6 * u) + 0.12 * v)
			at.y += 0.9 * m * u * (1.0 - u)
		_put(Basis.from_euler(Vector3(lerpf(0.5, -1.35, smoothstep(0.35, 1.0, u)), turn, _side * 0.75 * sin(u * PI))), at)
		var beat := sin(_dead * 38.0) * 0.55
		_wings(1.35 * flat, lerpf(0.95 if _side > 0.0 else beat, 0.06, flat), lerpf(0.95 if _side < 0.0 else -beat, 0.10, flat), lerpf(0.9, 0.05, flat))
		return
	# gục: cánh hất ngược lên, cắm đầu rơi thẳng, nằm sấp
	_put(Basis.from_euler(Vector3(1.25 * smoothstep(0.0, 0.9, u), _side * 0.9 * u, _side * 0.25 * sin(u * PI))), Vector3(0, -fall * u * u + hop, 0) + _push * 0.22 * m * u)
	_wings(-1.25 * flat, lerpf(1.05, 0.10, flat), lerpf(1.05, 0.02, flat), lerpf(0.35, 0.08, flat))


## twist: vặn cánh cho nằm bẹt trên đất dù thân ngửa hay sấp; l, r: độ giơ cánh; fold: gập đầu cánh.
func _wings(twist: float, l: float, r: float, fold: float) -> void:
	_rot(0)
	_rot(1, twist, 0, l)
	_rot(2, 0, 0, -fold)
	_rot(3, twist, 0, -r)
	_rot(4, 0, 0, fold)


# ------------------------------------------------------------ dựng lưới

static func _tuft(k: Kit, at: Vector3, dir: Vector3, l: float, w: float, col: Color) -> void:
	k.rod(at - dir.normalized() * l * 0.3, at + dir.normalized() * l, w, 0.0, k.jit(col, 0.14), 5)


static func _wolf(k: Kit, q: Dictionary) -> void:
	var fur: Color = q.fur
	var mane: Color = q.mane
	var belly := fur.lightened(0.28)
	k.bone = 0
	k.ball(Vector3(0, 0.45, -0.20), Vector3(0.135, 0.145, 0.24), fur, 12, 0.03, mane)
	k.ball(Vector3(0, 0.40, -0.12), Vector3(0.11, 0.10, 0.22), belly, 10)
	k.bone = 1
	k.ball(Vector3(0, 0.46, 0.09), Vector3(0.165, 0.19, 0.22), fur, 12, 0.03, mane)
	k.ball(Vector3(0, 0.40, 0.19), Vector3(0.12, 0.14, 0.13), belly, 10, 0.05)
	for i in 26:
		var a := k.rnd(-1.25, 1.25)
		var z := k.rnd(0.02, 0.28)
		k.bone = 1
		_tuft(k, Vector3(sin(a) * 0.13, 0.47 + cos(a) * 0.14, z), Vector3(sin(a) * 0.8, cos(a) * 0.55 + 0.1, -0.95), 0.12, 0.045, mane)
	k.bone = 0
	for i in 10:
		_tuft(k, Vector3(k.rnd(-0.05, 0.05), 0.565, -0.02 - i * 0.038), Vector3(0, 0.5, -1), 0.085, 0.035, mane)
	# đầu
	k.bone = 2
	k.ball(Vector3(0, 0.60, 0.36), Vector3(0.12, 0.115, 0.135), fur, 11, 0.02, mane)
	k.box(Vector3(0, 0.585, 0.50), Vector3(0.105, 0.075, 0.18), fur.lightened(0.12), 0.03, 0.85)
	k.ball(Vector3(0, 0.612, 0.595), Vector3(0.03, 0.025, 0.025), Color("#17131a"), 7)
	for s in [-1.0, 1.0]:
		k.rod(Vector3(s * 0.07, 0.67, 0.33), Vector3(s * 0.105, 0.83, 0.29), 0.05, 0.0, mane, 5)
		k.ball(Vector3(s * 0.062, 0.635, 0.455), Vector3(0.026, 0.020, 0.018), q.eye, 7)
		_tuft(k, Vector3(s * 0.10, 0.56, 0.34), Vector3(s * 0.8, -0.3, -0.7), 0.10, 0.045, belly)
		k.rod(Vector3(s * 0.035, 0.555, 0.565), Vector3(s * 0.035, 0.515, 0.57), 0.010, 0.0, Color("#f6efdc"), 4)
	k.bone = 3
	k.box(Vector3(0, 0.535, 0.48), Vector3(0.08, 0.030, 0.15), belly, 0.012, 0.9)
	# đuôi
	k.bone = 4
	k.tube([Vector3(0, 0.50, -0.36), Vector3(0, 0.49, -0.46), Vector3(0, 0.44, -0.54)], 0.045, 0.075, fur, 7)
	k.bone = 5
	k.tube([Vector3(0, 0.44, -0.54), Vector3(0, 0.40, -0.66), Vector3(0, 0.39, -0.80)], 0.078, 0.008, mane, 7)
	# chân
	for i in 4:
		var bi := 6 + i * 2
		var top: Vector3 = WOLF[bi][2]
		var knee: Vector3 = WOLF[bi + 1][2]
		var back := i >= 2
		k.bone = bi
		k.rod(top, knee, 0.075 if back else 0.062, 0.036, fur, 8)
		k.ball(top, Vector3(0.07, 0.10, 0.10 if back else 0.075), fur, 8)
		k.bone = bi + 1
		var foot := Vector3(top.x, 0.035, knee.z + (0.06 if back else 0.01))
		k.rod(knee, foot, 0.036, 0.028, fur.darkened(0.12), 7)
		k.ball(foot + Vector3(0, -0.005, 0.025), Vector3(0.042, 0.032, 0.06), fur.darkened(0.25), 7)


static func _serpent(k: Kit, q: Dictionary) -> void:
	var skin: Color = q.fur
	var gold: Color = q.mane
	var belly := Color("#cfc48f")
	var r := [0.185, 0.165, 0.135, 0.0, 0.0, 0.18, 0.168, 0.150, 0.128, 0.100, 0.070, 0.040]
	var link := func(bone: int, a: Vector3, b: Vector3, ra: float, rb: float):
		k.bone = bone
		k.rod(a, b, ra, rb, k.jit(skin, 0.06), 12)
		k.ball(a, Vector3.ONE * ra * 1.01, skin, 11, 0.0, skin.darkened(0.12))
		var mid := a.lerp(b, 0.5)
		var d := (b - a).normalized()
		var up := Vector3(0, 1, 0) if absf(d.y) < 0.75 else Vector3(0, 0, -1)
		var rm := (ra + rb) / 2.0
		# vảy bụng và vây lưng
		k.rod(a - up * ra * 0.30, b - up * rb * 0.30, ra * 0.84, rb * 0.84, belly, 10)
		for z in 2:
			var o: Vector3 = a.lerp(b, 0.25 + z * 0.5) + up * rm * 0.9
			k.tri(o - d * 0.075, o + d * 0.075, o + up * rm * 0.95 + (d * -0.10 if d.z < 0.0 else d * -0.08), gold, mid + Vector3(0.4, 0, 0))
	var P := SERPENT
	link.call(0, P[0][2], P[1][2], r[0], r[1])
	link.call(1, P[1][2], P[2][2], r[1], r[2])
	link.call(2, P[2][2], P[3][2], r[2], 0.12)
	link.call(0, P[0][2], P[5][2], r[0], r[5])
	for i in range(5, 11):
		link.call(i, P[i][2], P[i + 1][2], r[i], r[i + 1])
	k.bone = 11
	k.rod(P[11][2], P[11][2] + Vector3(0, 0.0, -0.18), 0.04, 0.0, skin, 8)
	for s in [-1.0, 1.0]:
		k.tri(P[11][2] + Vector3(0, 0, -0.05), P[11][2] + Vector3(s * 0.17, 0.03, -0.30), P[11][2] + Vector3(0, 0.02, -0.22), gold, Vector3(0, -1, 0))
	# đầu
	var h: Vector3 = P[3][2]
	k.bone = 3
	k.ball(h + Vector3(0, 0.05, 0.02), Vector3(0.165, 0.135, 0.18), skin, 12, 0.02, skin.darkened(0.15))
	k.box(h + Vector3(0, 0.035, 0.21), Vector3(0.20, 0.10, 0.26), skin.lightened(0.05), 0.04, 0.8)
	k.ball(h + Vector3(0, 0.085, 0.33), Vector3(0.075, 0.045, 0.045), skin.darkened(0.2), 8)
	for s in [-1.0, 1.0]:
		k.ball(h + Vector3(s * 0.105, 0.105, 0.13), Vector3(0.042, 0.038, 0.034), q.eye, 8)
		k.tube([h + Vector3(s * 0.09, 0.15, -0.04), h + Vector3(s * 0.17, 0.30, -0.14), h + Vector3(s * 0.16, 0.42, -0.30)], 0.040, 0.006, Color("#efe2bd"), 6)
		k.tube([h + Vector3(s * 0.08, 0.05, 0.32), h + Vector3(s * 0.24, 0.10, 0.40), h + Vector3(s * 0.34, -0.02, 0.34), h + Vector3(s * 0.36, -0.18, 0.24)], 0.016, 0.003, gold, 5)
		for i in 3:
			k.tri(h + Vector3(s * 0.12, 0.10 - i * 0.07, -0.02), h + Vector3(s * 0.12, 0.02 - i * 0.07, 0.0), h + Vector3(s * 0.33, 0.12 - i * 0.10, -0.18), gold.darkened(0.1 * i), h + Vector3(0, 0, 0.5))
		for i in 2:
			k.rod(h + Vector3(s * (0.07 - i * 0.02), 0.0, 0.29 - i * 0.09), h + Vector3(s * (0.07 - i * 0.02), -0.075, 0.30 - i * 0.09), 0.014, 0.0, Color("#fbf6e6"), 5)
	k.bone = 4
	k.box(h + Vector3(0, -0.055, 0.17), Vector3(0.16, 0.045, 0.27), belly, 0.02, 0.95)
	k.box(h + Vector3(0, -0.035, 0.19), Vector3(0.10, 0.02, 0.20), Color("#b8404a"), 0.008)


static func _bat(k: Kit, q: Dictionary) -> void:
	var fur: Color = q.fur
	var skin: Color = q.mane
	k.bone = 0
	k.ball(Vector3(0, 0, 0), Vector3(0.13, 0.15, 0.13), fur, 11, 0.05, fur.lightened(0.15))
	k.ball(Vector3(0, 0.12, 0.09), Vector3(0.115, 0.105, 0.10), fur.lightened(0.08), 11, 0.03)
	k.ball(Vector3(0, -0.02, 0.07), Vector3(0.09, 0.11, 0.08), fur.lightened(0.28), 9, 0.06)
	for s in [-1.0, 1.0]:
		k.rod(Vector3(s * 0.06, 0.19, 0.07), Vector3(s * 0.12, 0.38, 0.03), 0.055, 0.0, fur, 6)
		k.rod(Vector3(s * 0.062, 0.19, 0.095), Vector3(s * 0.112, 0.33, 0.055), 0.032, 0.0, skin, 5)
		k.ball(Vector3(s * 0.045, 0.14, 0.175), Vector3(0.028, 0.030, 0.018), q.eye, 8)
		k.rod(Vector3(s * 0.022, 0.085, 0.18), Vector3(s * 0.022, 0.035, 0.185), 0.011, 0.0, Color("#f8f2e0"), 4)
		k.rod(Vector3(s * 0.05, -0.12, 0.02), Vector3(s * 0.055, -0.20, 0.05), 0.014, 0.006, skin.darkened(0.3), 4)
	for i in 12:
		var a := i * 2.4
		_tuft(k, Vector3(cos(a) * 0.09, -0.02 + (i % 4) * 0.03, sin(a) * 0.09), Vector3(cos(a), -0.7, sin(a)), 0.08, 0.035, fur)
	for s in [-1.0, 1.0]:
		var a := Vector3(s * 0.10, 0.05, 0.02)
		var b := Vector3(s * 0.40, 0.09, 0.08)
		var tip := Vector3(s * 0.74, 0.05, -0.02)
		k.bone = 1 if s > 0.0 else 3
		k.rod(a, b, 0.022, 0.016, fur, 6)
		var m0 := [a, Vector3(s * 0.10, -0.02, -0.16), Vector3(s * 0.22, 0.0, -0.20), Vector3(s * 0.32, 0.03, -0.27), Vector3(s * 0.40, 0.07, -0.18)]
		var up := Vector3(0, 9, 0)
		k.tri(b, m0[0], m0[1], skin, -up)
		k.tri(b, m0[1], m0[2], skin.darkened(0.08), -up)
		k.tri(b, m0[2], m0[3], skin, -up)
		k.tri(b, m0[3], m0[4], skin.darkened(0.08), -up)
		k.bone = 2 if s > 0.0 else 4
		k.rod(b, tip, 0.016, 0.005, fur, 5)
		k.rod(b, b + Vector3(s * 0.01, 0.07, 0.05), 0.014, 0.0, Color("#e8dcc0"), 4)
		var m1 := [Vector3(s * 0.40, 0.07, -0.18), Vector3(s * 0.47, 0.06, -0.30), Vector3(s * 0.55, 0.05, -0.20), Vector3(s * 0.66, 0.04, -0.24), tip]
		for i in 4:
			k.tri(b, m1[i], m1[i + 1], skin.darkened(0.10 * (i % 2)), -up)
		k.rod(b, m1[1], 0.007, 0.003, fur, 3)
		k.rod(b, m1[3], 0.007, 0.003, fur, 3)
