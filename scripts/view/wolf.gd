extends Node3D
## Sói Đêm và Sói Tinh: 27 xương, da liền qua các khớp. Lưới dựng bằng code ở đây,
## động tác (đi, chạy kiệu, phi, đớp, tru, các kiểu ngã) đúc sẵn trong models/cast/wolf_moves.res bằng tools/bake_wolf.gd.

const Kit = preload("res://scripts/view/mesh_kit.gd")
const V = preload("res://scripts/view/view3d.gd")
const Beast = preload("res://scripts/view/beast.gd")
const Hide = preload("res://scripts/view/hide.gd")

## [tên, xương cha, vị trí lúc đứng]. z = trước mặt, đơn vị của con vật.
const BONES := [["hips", -1, Vector3(0, 0.575, -0.27)], ["spine", 0, Vector3(0, 0.585, -0.09)], ["chest", 1, Vector3(0, 0.575, 0.11)],
	["neck", 2, Vector3(0, 0.635, 0.27)], ["head", 3, Vector3(0, 0.765, 0.40)], ["jaw", 4, Vector3(0, 0.735, 0.455)],
	["ear.l", 4, Vector3(0.055, 0.845, 0.375)], ["ear.r", 4, Vector3(-0.055, 0.845, 0.375)],
	["tail1", 0, Vector3(0, 0.60, -0.37)], ["tail2", 8, Vector3(0, 0.53, -0.49)], ["tail3", 9, Vector3(0, 0.42, -0.57)],
	["fa.l", 2, Vector3(0.085, 0.54, 0.19)], ["fb.l", 11, Vector3(0.095, 0.365, 0.075)], ["fc.l", 12, Vector3(0.09, 0.175, 0.125)], ["fd.l", 13, Vector3(0.09, 0.05, 0.135)],
	["fa.r", 2, Vector3(-0.085, 0.54, 0.19)], ["fb.r", 15, Vector3(-0.095, 0.365, 0.075)], ["fc.r", 16, Vector3(-0.09, 0.175, 0.125)], ["fd.r", 17, Vector3(-0.09, 0.05, 0.135)],
	["ba.l", 0, Vector3(0.08, 0.545, -0.29)], ["bb.l", 19, Vector3(0.095, 0.365, -0.185)], ["bc.l", 20, Vector3(0.09, 0.215, -0.375)], ["bd.l", 21, Vector3(0.09, 0.05, -0.345)],
	["ba.r", 0, Vector3(-0.08, 0.545, -0.29)], ["bb.r", 23, Vector3(-0.095, 0.365, -0.185)], ["bc.r", 24, Vector3(-0.09, 0.215, -0.375)], ["bd.r", 25, Vector3(-0.09, 0.05, -0.345)]]
const MOVES := "res://models/cast/wolf_moves.res"
## Quãng đường một vòng chân (đơn vị của con vật) và tốc độ bắt đầu chuyển sang kiểu đó. bake_wolf.gd dựng theo đúng số này nên chân không trượt.
const STRIDE := {"walk": 0.62, "trot": 0.90, "run": 1.30}
const TROT_AT := 1.0
const RUN_AT := 2.1
const HIT_LEN := 0.34
const BITE_LEN := 0.46

static var _cache := {}
static var _lib: AnimationLibrary
static var _rng := RandomNumberGenerator.new()
static var _last := ""

var kind := ""
var body: MeshInstance3D
var sk: Skeleton3D
var anim: AnimationPlayer
var drop := 0.0
## Giây từ lúc gục tới lúc thân chạm đất.
var thud := 0.4
## Đang giáp mặt đối thủ (Actor đặt mỗi khung).
var fights := false
var _off := 0.0
var _bite := -1.0
var _cast := -1.0
var _hit := 9.0
var _push := Vector3.ZERO   # hướng đòn đẩy tới, theo trục của con vật
var _force := 1.0
var _dead := -1.0
var _speed := 0.0
var _rate := 0.0
var _yaw := NAN
var _bend := 0.0


func setup(k: String) -> void:
	kind = k
	sk = Skeleton3D.new()
	sk.name = "Skeleton3D"
	bones_into(sk)
	add_child(sk)
	if not _cache.has(k):
		_cache[k] = [_mesh(Beast.KINDS[k]), sk.create_skin_from_rest_transforms()]
	body = MeshInstance3D.new()
	body.mesh = _cache[k][0]
	body.skin = _cache[k][1]
	sk.add_child(body)
	body.skeleton = NodePath("..")
	if _lib == null:
		_lib = load(MOVES)
	anim = AnimationPlayer.new()
	anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	add_child(anim)
	anim.add_animation_library("", _lib)
	anim.play("idle")
	anim.seek(_rng.randf() * 3.0, true)


static func bones_into(s: Skeleton3D) -> void:
	for q in BONES:
		s.add_bone(q[0])
	for i in BONES.size():
		var pa: int = BONES[i][1]
		s.set_bone_parent(i, pa)
		s.set_bone_rest(i, Transform3D(Basis.IDENTITY, BONES[i][2] - (BONES[pa][2] if pa >= 0 else Vector3.ZERO)))
	s.reset_bone_poses()


func bite() -> void:
	_bite = 0.0
	_cast = -1.0
	anim.play("bite", 0.05)
	anim.seek(0.0, false)


## Ngửa cổ tru.
func cast() -> void:
	_cast = 0.0
	_bite = -1.0
	anim.play("howl", 0.15)
	anim.seek(0.0, false)


## from_yaw_local: hướng đòn đẩy tới, so với hướng con vật đang nhìn.
func hit(from_yaw_local: float, heavy: bool) -> void:
	if _dead >= 0.0 or _hit < 0.5 or (_bite >= 0.0 and _bite < Beast.SNAP + 0.08) or (kind == "wolfking" and not heavy):
		return
	_hit = 0.0
	_push = Vector3(sin(from_yaw_local), 0, cos(from_yaw_local))
	_force = 1.35 if heavy else 1.0


## Chọn kiểu ngã theo loại đòn, hướng đòn và đang chạy hay đứng. Số 2 ở cuối tên: ngã sang bên kia.
func die(cause := "", push_local := 0.0, heavy := false) -> void:
	if _dead >= 0.0:
		return
	_dead = 0.0
	var big := kind == "wolfking"
	var push := Vector3(sin(push_local), 0, cos(push_local))
	var pool: Array
	if cause == "blast" and not big:
		pool = ["die_blast", "die_blast2", "die_blast3", "die_blast4"]
	elif cause == "burn":
		pool = ["die_curl", "die_curl2", "die_drop"]
	elif cause == "magic" or cause == "shock":
		pool = ["die_plank", "die_plank2", "die_drop", "die_drop2"]
	elif _speed > 1.2:
		pool = ["die_dive", "die_dive2", "die_skid", "die_skid2"]
	elif cause == "" or absf(push.x) < 0.5:
		pool = ["die_drop", "die_drop2", "die_rear", "die_rear2", "die_side", "die_side2"] if push.z < 0.0 else ["die_skid", "die_skid2", "die_drop"]
	else:
		pool = ["die_side", "die_roll"] if push.x > 0.0 else ["die_side2", "die_roll2"]
		if not heavy:
			pool.append("die_drop")
	if heavy and big:
		pool = ["die_rear", "die_rear2", "die_roll", "die_roll2"]
	pool.erase(_last)
	_last = pool[_rng.randi() % pool.size()]
	if cause == "blast" and not big:   # bay về phía nổ hất: các động tác này đều hất về +x
		rotation.y = push_local - PI / 2.0
	var pace := _rng.randf_range(0.95, 1.1) * (0.72 if big else 1.0)
	anim.play(_last, 0.08, pace)
	thud = float(_lib.get_animation(_last).get_meta("thud", 0.4)) / pace


func _play(n: String, fade: float, rate: float) -> void:
	if anim.current_animation == n and absf(rate - _rate) < 0.05 * maxf(rate, 0.2):
		return
	var from := -1.0
	if STRIDE.has(n) and STRIDE.has(anim.current_animation) and anim.current_animation != n:
		from = anim.current_animation_position / anim.current_animation_length   # đổi dáng chạy thì giữ nguyên nhịp chân
	_rate = rate
	anim.play(n, fade, rate)
	if from >= 0.0:
		anim.seek(from * anim.current_animation_length, false)


func tick(dt: float, speed: float) -> void:
	if _dead >= 0.0:
		_dead += dt
		anim.advance(dt)
		return
	var was := _off
	_off = lerpf(_off, Beast.BACK[kind] if fights else 0.0, 1.0 - exp(-dt * 4.0))
	speed = maxf(speed, absf(_off - was) / dt)   # lùi thì chân cũng phải bước
	_speed = speed
	var lunge := 0.0
	var back := 0.0
	if _bite >= 0.0:
		_bite += dt
		back = sin(clampf(_bite / 0.11, 0.0, 1.0) * PI)
		lunge = pow(clampf((_bite - 0.05) / (Beast.SNAP - 0.05), 0.0, 1.0), 1.6) * (1.0 - smoothstep(Beast.SNAP + 0.04, BITE_LEN, _bite))
		if _bite >= BITE_LEN:
			_bite = -1.0
	elif _cast >= 0.0:
		_cast += dt
		if _cast >= 1.35:
			_cast = -1.0
	elif speed > 0.10:
		var n := "walk"
		var cur := anim.current_animation
		if speed > RUN_AT * (0.88 if cur == "run" else 1.0):
			n = "run"
		elif speed > TROT_AT * (0.88 if cur == "trot" or cur == "run" else 1.0):
			n = "trot"
		_play(n, 0.16, clampf(speed / float(STRIDE[n]), 0.3, 4.0))
	else:
		_play("guard" if fights else "idle", 0.22, 1.0)
	anim.advance(dt)
	_hit += dt
	var jolt := 0.0
	if _hit < HIT_LEN:
		jolt = _force * smoothstep(0.0, 0.05, _hit) * (1.0 - smoothstep(0.08, HIT_LEN, _hit)) * (1.0 - maxf(lunge, back))
	position = Vector3(_push.x * 0.07 * jolt, 0.0, _push.z * 0.07 * jolt + lunge * 0.27 - back * 0.06 - _off)
	rotation = Vector3(0, 0, -_push.x * 0.12 * jolt)
	# rẽ thì uốn cả sống lưng theo, trúng đòn thì cổ và đầu văng ra
	var y: float = get_parent().rotation.y
	var turn := 0.0 if is_nan(_yaw) else clampf(angle_difference(_yaw, y) / dt * 0.10, -0.32, 0.32)
	_yaw = y
	_bend = lerpf(_bend, turn, 1.0 - exp(-dt * 9.0))
	if absf(_bend) > 0.01 or jolt > 0.01:
		_add(1, 0.0, _bend * 0.6, 0.0)
		_add(2, _push.z * 0.12 * jolt, _bend * 0.5 + _push.x * 0.14 * jolt, 0.0)
		_add(3, _push.z * 0.20 * jolt, _bend * 0.8 + _push.x * 0.35 * jolt, 0.0)
		_add(4, (0.18 + _push.z * 0.35) * jolt, _bend * 0.5 + _push.x * 0.45 * jolt, -_push.x * 0.30 * jolt)
		_add(8, 0.0, -_bend * 1.2, 0.0)


func _add(b: int, x: float, y: float, z: float) -> void:
	sk.set_bone_pose_rotation(b, sk.get_bone_pose_rotation(b) * Quaternion.from_euler(Vector3(x, y, z)))


# ------------------------------------------------------------ dựng lưới

static func _mesh(q: Dictionary) -> ArrayMesh:
	var fur: Color = q.fur
	var mane: Color = q.mane
	var king: bool = q.get("king", false)   # Sói Tinh: ngực nở, cổ bạnh, bờm dày, gai xương dọc sống lưng
	var pale := fur.lightened(0.34 if not king else 0.20)
	var dark := fur.darkened(0.22)
	var h := Hide.new()
	var k := Kit.new(5)
	var coat := func(up: float, _t: float) -> Color:
		return pale.lerp(fur, smoothstep(-0.75, -0.15, up)).lerp(mane, smoothstep(0.35, 0.95, up))
	# thân liền một dải từ mông tới gáy: ngực sâu, bụng thót
	h.loft(_beefy([[Vector3(0, 0.60, -0.42), 0.035, 0.035, 0.04, {0: 1.0}],
		[Vector3(0, 0.592, -0.385), 0.075, 0.065, 0.085, {0: 1.0}],
		[Vector3(0, 0.583, -0.31), 0.104, 0.090, 0.115, {0: 1.0}],
		[Vector3(0, 0.582, -0.22), 0.106, 0.090, 0.098, {0: 0.75, 1: 0.25}],
		[Vector3(0, 0.584, -0.13), 0.096, 0.086, 0.078, {0: 0.3, 1: 0.7}],
		[Vector3(0, 0.582, -0.04), 0.100, 0.090, 0.098, {1: 0.85, 2: 0.15}],
		[Vector3(0, 0.578, 0.05), 0.116, 0.104, 0.136, {1: 0.35, 2: 0.65}],
		[Vector3(0, 0.580, 0.14), 0.126, 0.122, 0.160, {2: 1.0}],
		[Vector3(0, 0.600, 0.215), 0.118, 0.122, 0.142, {2: 0.85, 3: 0.15}],
		[Vector3(0, 0.645, 0.275), 0.098, 0.104, 0.112, {2: 0.45, 3: 0.55}],
		[Vector3(0, 0.700, 0.325), 0.082, 0.086, 0.090, {3: 1.0}],
		[Vector3(0, 0.750, 0.368), 0.072, 0.070, 0.072, {3: 0.5, 4: 0.5}],
		[Vector3(0, 0.780, 0.395), 0.055, 0.050, 0.050, {4: 1.0}]], king, [1.0, 1.15, 1.20, 1.18, 1.12, 1.18, 1.34, 1.46, 1.52, 1.50, 1.42, 1.25, 1.0]), 12, coat)
	# sọ rồi thon ra mõm
	h.loft(_beefy([[Vector3(0, 0.780, 0.325), 0.030, 0.030, 0.030, {4: 1.0}],
		[Vector3(0, 0.786, 0.355), 0.078, 0.064, 0.066, {4: 1.0}],
		[Vector3(0, 0.788, 0.405), 0.092, 0.074, 0.074, {4: 1.0}],
		[Vector3(0, 0.782, 0.455), 0.080, 0.062, 0.056, {4: 1.0}],
		[Vector3(0, 0.768, 0.495), 0.052, 0.040, 0.030, {4: 1.0}],
		[Vector3(0, 0.762, 0.555), 0.040, 0.030, 0.022, {4: 1.0}],
		[Vector3(0, 0.758, 0.610), 0.030, 0.024, 0.018, {4: 1.0}],
		[Vector3(0, 0.757, 0.625), 0.016, 0.014, 0.010, {4: 1.0}]], king, [1.0, 1.22, 1.24, 1.18, 1.22, 1.22, 1.20, 1.0]), 10, func(up: float, t: float) -> Color:
			return pale.lerp(fur, smoothstep(-0.4, 0.2, up)).lerp(mane, smoothstep(0.3, 0.9, up) * (1.0 - smoothstep(0.55, 0.9, t) * 0.5)))
	h.loft(_beefy([[Vector3(0, 0.735, 0.440), 0.044, 0.012, 0.022, {5: 1.0}], [Vector3(0, 0.732, 0.500), 0.036, 0.010, 0.018, {5: 1.0}],
		[Vector3(0, 0.733, 0.560), 0.027, 0.008, 0.013, {5: 1.0}], [Vector3(0, 0.736, 0.598), 0.014, 0.005, 0.007, {5: 1.0}]], king, [1.3, 1.3, 1.3, 1.3]), 8,
		func(up: float, _t: float) -> Color: return Color("#a8434c") if up > 0.5 else pale)
	k.bone = 4
	k.ball(Vector3(0, 0.768, 0.628), Vector3(0.021, 0.017, 0.016), Color("#17131a"), 7)
	for s in [-1.0, 1.0]:
		k.bone = 4
		k.ball(Vector3(s * 0.052, 0.803, 0.462), Vector3(0.019, 0.015, 0.014), q.eye, 7)
		k.rod(Vector3(s * 0.024, 0.745, 0.592), Vector3(s * 0.024, 0.712, 0.596), 0.0075, 0.0, Color("#f6efdc"), 4)
		for i in 3:
			_tuft(k, Vector3(s * 0.075, 0.765 - i * 0.022, 0.40 - i * 0.012), Vector3(s * 0.75, -0.45, -0.75), 0.075, 0.032, pale)
		k.bone = 5
		k.rod(Vector3(s * 0.020, 0.738, 0.580), Vector3(s * 0.020, 0.764, 0.584), 0.006, 0.0, Color("#f6efdc"), 4)
		k.bone = 6 if s > 0.0 else 7
		var root := Vector3(s * 0.055, 0.835, 0.375)
		var tip := Vector3(s * 0.082, 0.960, 0.345)
		for e in [[root + Vector3(s * 0.036, -0.012, 0.0), root + Vector3(0, 0, 0.030)], [root + Vector3(-s * 0.034, 0.006, 0.0), root + Vector3(0, 0, 0.030)],
				[root + Vector3(s * 0.036, -0.012, 0.0), root + Vector3(0, 0, -0.026)], [root + Vector3(-s * 0.034, 0.006, 0.0), root + Vector3(0, 0, -0.026)]]:
			var front: bool = e[1].z > root.z
			k.tri(e[0], e[1] if not front else root + Vector3(0, 0, 0.006), tip, mane.lerp(Color("#5a3f48"), 0.6) if front else mane, root + Vector3(0, 0.03, 0.05 if not front else -0.05))
	if king:
		_crown(k, q)
	# bờm: từng chỏm lông xuôi về sau, bám đúng xương dưới nó
	for i in 34:
		var a := k.rnd(-1.15, 1.15)
		var t := k.rnd(0.0, 1.0)
		var c := Vector3(0, 0.592, 0.06).lerp(Vector3(0, 0.735, 0.355), t)
		var r := lerpf(0.105, 0.066, t)
		k.bone = 2 if t < 0.48 else 3
		_tuft(k, c + Vector3(sin(a) * r, cos(a) * r, 0), Vector3(sin(a) * 0.75, cos(a) * 0.5 + 0.1, -0.95), lerpf(0.10, 0.075, t), 0.036, mane)
	for i in 9:
		k.bone = 1 if i < 5 else 0
		_tuft(k, Vector3(k.rnd(-0.03, 0.03), 0.655, 0.02 - i * 0.045), Vector3(0, 0.35, -1), 0.070, 0.028, mane)
	for i in 5:   # lông ức
		k.bone = 2
		_tuft(k, Vector3(k.rnd(-0.05, 0.05), 0.50 + i * 0.022, 0.245 + i * 0.006), Vector3(0, -0.9, 0.25), 0.075, 0.034, pale)
	# đuôi xù ở giữa, chót nhọn
	h.loft([[Vector3(0, 0.605, -0.345), 0.034, 0.034, 0.034, {0: 1.0}], [Vector3(0, 0.595, -0.395), 0.038, 0.038, 0.040, {0: 0.3, 8: 0.7}],
		[Vector3(0, 0.560, -0.455), 0.050, 0.048, 0.054, {8: 1.0}], [Vector3(0, 0.515, -0.505), 0.060, 0.056, 0.064, {8: 0.5, 9: 0.5}],
		[Vector3(0, 0.460, -0.550), 0.064, 0.058, 0.066, {9: 1.0}], [Vector3(0, 0.405, -0.580), 0.056, 0.052, 0.058, {9: 0.5, 10: 0.5}],
		[Vector3(0, 0.345, -0.605), 0.040, 0.038, 0.040, {10: 1.0}], [Vector3(0, 0.270, -0.625), 0.006, 0.006, 0.006, {10: 1.0}]], 8,
		func(up: float, t: float) -> Color: return pale.lerp(fur, smoothstep(-0.7, 0.0, up)).lerp(mane, maxf(smoothstep(0.2, 0.9, up), smoothstep(0.62, 0.9, t))))
	# chân: bắp to ở trên, ống chân mảnh, khớp hơi gồ
	for s in [-1.0, 1.0]:
		var x := func(a: float, y: float, z: float) -> Vector3: return Vector3(s * a, y, z)
		var f := 11 if s > 0.0 else 15
		var limb := func(_u: float, t: float) -> Color: return fur.lerp(pale, smoothstep(0.35, 0.75, t)).lerp(dark, smoothstep(0.90, 1.0, t))
		h.loft(_beefy([[x.call(0.070, 0.640, 0.150), 0.030, 0.050, 0.050, {2: 0.8, f: 0.2}], [x.call(0.082, 0.575, 0.170), 0.046, 0.078, 0.074, {2: 0.4, f: 0.6}],
			[x.call(0.090, 0.500, 0.155), 0.045, 0.068, 0.062, {f: 1.0}], [x.call(0.095, 0.430, 0.115), 0.038, 0.052, 0.048, {f: 0.9, f + 1: 0.1}],
			[x.call(0.095, 0.365, 0.082), 0.031, 0.040, 0.040, {f: 0.45, f + 1: 0.55}], [x.call(0.093, 0.290, 0.095), 0.026, 0.031, 0.030, {f + 1: 1.0}],
			[x.call(0.091, 0.220, 0.112), 0.022, 0.025, 0.025, {f + 1: 0.9, f + 2: 0.1}], [x.call(0.090, 0.175, 0.124), 0.024, 0.027, 0.027, {f + 1: 0.5, f + 2: 0.5}],
			[x.call(0.090, 0.115, 0.130), 0.019, 0.021, 0.021, {f + 2: 1.0}], [x.call(0.090, 0.055, 0.136), 0.023, 0.025, 0.025, {f + 2: 0.45, f + 3: 0.55}],
			[x.call(0.090, 0.030, 0.140), 0.020, 0.022, 0.022, {f + 3: 1.0}]], king, [1.35, 1.40, 1.42, 1.38, 1.36, 1.36, 1.36, 1.30, 1.36, 1.36, 1.36]), 8, limb)
		k.bone = f + 3
		_paw(k, Vector3(s * 0.090, 0.0, 0.160), fur, king)
		var g := 19 if s > 0.0 else 23
		h.loft(_beefy([[x.call(0.055, 0.635, -0.290), 0.035, 0.070, 0.065, {0: 0.9, g: 0.1}], [x.call(0.078, 0.570, -0.285), 0.052, 0.100, 0.086, {0: 0.45, g: 0.55}],
			[x.call(0.090, 0.490, -0.255), 0.051, 0.094, 0.074, {g: 1.0}], [x.call(0.096, 0.420, -0.215), 0.043, 0.068, 0.056, {g: 0.85, g + 1: 0.15}],
			[x.call(0.096, 0.365, -0.195), 0.036, 0.050, 0.046, {g: 0.45, g + 1: 0.55}], [x.call(0.094, 0.310, -0.255), 0.029, 0.038, 0.036, {g + 1: 1.0}],
			[x.call(0.092, 0.255, -0.325), 0.022, 0.026, 0.026, {g + 1: 0.9, g + 2: 0.1}], [x.call(0.090, 0.212, -0.372), 0.023, 0.028, 0.030, {g + 1: 0.45, g + 2: 0.55}],
			[x.call(0.090, 0.130, -0.360), 0.018, 0.021, 0.021, {g + 2: 1.0}], [x.call(0.090, 0.055, -0.346), 0.022, 0.024, 0.024, {g + 2: 0.45, g + 3: 0.55}],
			[x.call(0.090, 0.030, -0.342), 0.020, 0.022, 0.022, {g + 3: 1.0}]], king, [1.10, 1.18, 1.24, 1.26, 1.28, 1.36, 1.36, 1.34, 1.36, 1.36, 1.36]), 8, limb)
		k.bone = g + 3
		_paw(k, Vector3(s * 0.090, 0.0, -0.322), fur, king)
	return h.mesh(k)


static func _paw(k: Kit, at: Vector3, fur: Color, king := false) -> void:
	var z := 1.4 if king else 1.0
	k.ball(at + Vector3(0, 0.026, 0), Vector3(0.034 * z, 0.026, 0.044 * z), fur.darkened(0.18), 7)
	for i in 3:
		var o := at + Vector3((i - 1) * 0.021 * z, 0.017, 0.036 * z)
		k.ball(o, Vector3(0.0135 * z, 0.016, 0.020 * z), fur.darkened(0.30), 6)
		if king:
			k.rod(o + Vector3(0, 0.004, 0.018), o + Vector3((i - 1) * 0.006, -0.012, 0.062), 0.010, 0.0, Color("#e2d3ab"), 5)


## Bộ vòng thân nở ra theo hệ số từng vòng (chỉ dùng cho Sói Tinh).
static func _beefy(rings: Array, on: bool, by: Array) -> Array:
	if on:
		for i in rings.size():
			for j in [1, 2, 3]:
				rings[i][j] *= by[i]
	return rings


## Đồ riêng của Sói Tinh: bờm ba lớp quanh cổ, gai xương, nanh kiếm, sẹo sáng, vòng cổ đồng đeo sọ.
static func _crown(k: Kit, q: Dictionary) -> void:
	var bone := Color("#e2d3ab")
	var glow: Color = q.eye
	for r in 5:   # bờm sư tử, từ má lùi về vai
		var n := 18
		var t := r / 4.0
		var c := Vector3(0, 0.755, 0.345).lerp(Vector3(0, 0.585, 0.130), t)
		var rad := lerpf(0.090, 0.175, t)
		k.bone = 3 if r < 3 else 2
		for i in n:
			var a := TAU * (i + 0.5 * (r % 2)) / n
			var up := cos(a)
			var d := Vector3(sin(a), up, 0.0)
			var col: Color = q.mane if up > -0.2 else (q.fur as Color).darkened(0.25)
			if (i * 7 + r) % 5 == 0:
				col = (q.fur as Color).darkened(0.35)
			elif (i + r) % 4 == 0:
				col = col.lightened(0.16)
			var root := c + Vector3(d.x * rad, d.y * rad * 1.02, 0.0)
			var l := lerpf(0.105, 0.150, t) * k.rnd(0.85, 1.15) * (1.15 if up > 0.3 else 1.0)
			_lock(k, root, Vector3(d.x * 0.85, d.y * 0.75 + 0.05, -0.75), l, 0.036, col)
	# gai xương dọc sống lưng, to nhất ở vai
	for i in 8:
		var z := 0.185 - i * 0.075
		k.bone = 2 if i < 2 else (1 if i < 5 else 0)
		var l := [0.13, 0.165, 0.155, 0.135, 0.115, 0.095, 0.075, 0.055][i] as float
		var y := [0.735, 0.720, 0.700, 0.690, 0.682, 0.680, 0.680, 0.676][i] as float
		k.tube([Vector3(0, y - 0.03, z), Vector3(0, y + l * 0.55, z - l * 0.30), Vector3(0, y + l, z - l * 0.85)], 0.026, 0.003, bone, 7)
	k.bone = 4
	for s: float in [-1.0, 1.0]:
		k.ball(Vector3(s * 0.071, 0.815, 0.458), Vector3(0.026, 0.017, 0.022), glow, 9)
		k.tube([Vector3(s * 0.020, 0.822, 0.500), Vector3(s * 0.062, 0.846, 0.470), Vector3(s * 0.105, 0.880, 0.400)], 0.020, 0.008, (q.fur as Color).darkened(0.35), 6)   # chân mày xếch
		k.tube([Vector3(s * 0.034, 0.750, 0.580), Vector3(s * 0.040, 0.700, 0.592), Vector3(s * 0.036, 0.655, 0.578)], 0.0135, 0.001, bone, 6)   # nanh kiếm
		for i in 4:
			k.rod(Vector3(s * (0.040 + i * 0.006), 0.748, 0.550 - i * 0.026), Vector3(s * (0.041 + i * 0.006), 0.722, 0.552 - i * 0.026), 0.007, 0.0, bone, 4)
		# sừng ngắn cong ra sau
		k.tube([Vector3(s * 0.050, 0.850, 0.420), Vector3(s * 0.085, 0.925, 0.385), Vector3(s * 0.105, 0.975, 0.300), Vector3(s * 0.095, 0.990, 0.220)], 0.026, 0.002, Color("#2e2522"), 8)
		for i in 3:   # sẹo sáng trên vai
			k.bone = 2
			k.rod(Vector3(s * (0.160 + 0.006 * i), 0.640 - i * 0.030, 0.150 - i * 0.012), Vector3(s * 0.172, 0.560 - i * 0.030, 0.085 - i * 0.012), 0.0065, 0.002, glow, 4)
		k.bone = 4
	# chỏm trán đỏ rực như lửa
	for i in 5:
		_lock(k, Vector3((i - 2) * 0.018, 0.860, 0.425 - absf(i - 2) * 0.012), Vector3((i - 2) * 0.16, 0.62, -0.80), 0.115, 0.020, (q.mane as Color).lightened(0.12))
	# vòng cổ đồng, giữa đeo sọ nhỏ
	k.bone = 3
	k.push(Vector3(0, 0.660, 0.300), Vector3(0.72, 0, 0))
	k.lathe(Vector3.ZERO, [[0.150, -0.014, Color("#dc9a40")], [0.166, 0.0, Color("#dc9a40")], [0.150, 0.014, Color("#dc9a40")]], 16)
	k.pop()
	k.ball(Vector3(0, 0.560, 0.395), Vector3(0.036, 0.034, 0.030), bone, 8)
	k.ball(Vector3(0, 0.530, 0.402), Vector3(0.022, 0.018, 0.018), bone, 7)
	for s: float in [-1.0, 1.0]:
		k.ball(Vector3(s * 0.014, 0.560, 0.423), Vector3(0.009, 0.010, 0.006), Color("#17131a"), 5)


## Lọn lông dài hai khúc, cong xuống ở đầu.
static func _lock(k: Kit, at: Vector3, dir: Vector3, l: float, w: float, col: Color) -> void:
	var d := dir.normalized()
	var c := k.jit(col, 0.10)
	k.tube([at - d * l * 0.25, at + d * l * 0.45, at + d * l + Vector3(0, -l * 0.28, -l * 0.10)], w, 0.002, c, 5)


static func _tuft(k: Kit, at: Vector3, dir: Vector3, l: float, w: float, col: Color) -> void:
	k.rod(at - dir.normalized() * l * 0.3, at + dir.normalized() * l, w, 0.0, k.jit(col, 0.14), 5)
