extends Node3D
## Dơi Đêm: 29 xương, cánh có bắp tay, cẳng tay, cổ tay và ba ngón; màng cánh là da liền căng giữa các ngón, sườn và cổ chân.
## Lưới dựng bằng code ở đây, động tác (bay, lượn, chững, đớp, các kiểu rơi) đúc sẵn trong models/cast/bat_moves.res bằng tools/bake_bat.gd.

const Kit = preload("res://scripts/view/mesh_kit.gd")
const Beast = preload("res://scripts/view/beast.gd")
const Hide = preload("res://scripts/view/hide.gd")

## [tên, xương cha, vị trí lúc xoè cánh]. z = trước mặt, +x = bên trái, đơn vị của con vật.
const BONES := [["hips", -1, Vector3(0, -0.055, -0.10)], ["chest", 0, Vector3(0, 0.0, 0.02)], ["neck", 1, Vector3(0, 0.055, 0.105)], ["head", 2, Vector3(0, 0.085, 0.15)], ["jaw", 3, Vector3(0, 0.058, 0.185)],
	["ear.l", 3, Vector3(0.040, 0.135, 0.150)], ["ear.r", 3, Vector3(-0.040, 0.135, 0.150)],
	["arm.l", 1, Vector3(0.072, 0.045, 0.055)], ["fore.l", 7, Vector3(0.215, 0.055, -0.035)], ["hand.l", 8, Vector3(0.400, 0.075, 0.085)],
	["f3a.l", 9, Vector3(0.400, 0.075, 0.085)], ["f3b.l", 10, Vector3(0.590, 0.075, 0.055)], ["f4a.l", 9, Vector3(0.400, 0.075, 0.085)], ["f4b.l", 12, Vector3(0.530, 0.065, -0.085)],
	["f5a.l", 9, Vector3(0.400, 0.075, 0.085)], ["f5b.l", 14, Vector3(0.410, 0.060, -0.085)], ["leg.l", 0, Vector3(0.042, -0.085, -0.125)], ["foot.l", 16, Vector3(0.080, -0.100, -0.195)],
	["arm.r", 1, Vector3(-0.072, 0.045, 0.055)], ["fore.r", 18, Vector3(-0.215, 0.055, -0.035)], ["hand.r", 19, Vector3(-0.400, 0.075, 0.085)],
	["f3a.r", 20, Vector3(-0.400, 0.075, 0.085)], ["f3b.r", 21, Vector3(-0.590, 0.075, 0.055)], ["f4a.r", 20, Vector3(-0.400, 0.075, 0.085)], ["f4b.r", 23, Vector3(-0.530, 0.065, -0.085)],
	["f5a.r", 20, Vector3(-0.400, 0.075, 0.085)], ["f5b.r", 25, Vector3(-0.410, 0.060, -0.085)], ["leg.r", 0, Vector3(-0.042, -0.085, -0.125)], ["foot.r", 27, Vector3(-0.080, -0.100, -0.195)]]
## Đầu ba ngón cánh và bàn chân bên trái (bên phải đối xứng).
const TIP3 := Vector3(0.775, 0.060, -0.055)
const TIP4 := Vector3(0.620, 0.045, -0.245)
const TIP5 := Vector3(0.405, 0.040, -0.265)
const TOE := Vector3(0.095, -0.120, -0.250)
const MOVES := "res://models/cast/bat_moves.res"
## Các kiểu rơi đúc sẵn cho độ cao này (đơn vị của con vật); rơi cao thấp hơn thì bù dần trong lúc rơi.
const HIGH := 1.68
const HIT_LEN := 0.32
const BITE_LEN := 0.46

static var _cache := {}
static var _lib: AnimationLibrary
static var _rng := RandomNumberGenerator.new()
static var _last := ""

var kind := ""
var body: MeshInstance3D
var sk: Skeleton3D
var anim: AnimationPlayer
## Lúc chết thì cách mặt đất chừng này mét (Actor đặt).
var drop := 1.15
## Giây từ lúc gục tới lúc thân chạm đất.
var thud := 0.6
## Đang giáp mặt đối thủ (Actor đặt mỗi khung).
var fights := false
var _t := 0.0
var _beat := 2.2        # số lần đập cánh mỗi giây, mỗi con một nhịp
var _glide := 2.0       # còn mấy giây nữa thì lượn
var _bite := -1.0
var _hit := 9.0
var _push := Vector3.ZERO   # hướng đòn đẩy tới, theo trục của con vật
var _force := 1.0
var _yaw := NAN
var _bank := 0.0
var _dead := -1.0
var _land := 0.6        # giây chạm đất của kiểu rơi đang diễn
var _rate := 1.0
var _from := Transform3D.IDENTITY


func setup(k: String) -> void:
	kind = k
	sk = Skeleton3D.new()
	sk.name = "Skeleton3D"
	for q in BONES:
		sk.add_bone(q[0])
	for i in BONES.size():
		var pa: int = BONES[i][1]
		sk.set_bone_parent(i, pa)
		sk.set_bone_rest(i, Transform3D(Basis.IDENTITY, BONES[i][2] - (BONES[pa][2] if pa >= 0 else Vector3.ZERO)))
	sk.reset_bone_poses()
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
	_t = _rng.randf() * 9.0
	_beat = _rng.randf_range(2.1, 2.6)
	_glide = _rng.randf_range(0.8, 3.5)
	anim.play("fly", 0.0, _beat)
	anim.seek(_rng.randf(), true)


func bite() -> void:
	_bite = 0.0
	anim.play("bite", 0.05)
	anim.seek(0.0, false)


func cast() -> void:
	bite()


## from_yaw_local: hướng đòn đẩy tới, so với hướng con vật đang nhìn.
func hit(from_yaw_local: float, heavy: bool) -> void:
	if _dead >= 0.0 or _hit < 0.5 or (_bite >= 0.0 and _bite < Beast.SNAP + 0.08):
		return
	_hit = 0.0
	_push = Vector3(sin(from_yaw_local), 0, cos(from_yaw_local))
	_force = 1.35 if heavy else 1.0


## Chọn kiểu rơi theo loại đòn và hướng đòn. Số 2 ở cuối tên: nghiêng sang bên kia.
func die(cause := "", push_local := 0.0, heavy := false) -> void:
	if _dead >= 0.0:
		return
	_dead = 0.0
	var push := Vector3(sin(push_local), 0, cos(push_local))
	var pool: Array
	match cause:
		"blast": pool = ["die_blast", "die_blast2", "die_blast3", "die_blast4"]
		"burn", "poison": pool = ["die_curl", "die_curl2", "die_flutter"]
		"magic", "shock": pool = ["die_stiff", "die_stiff2", "die_fold"]
		"arrow": pool = ["die_dart", "die_flutter", "die_spin", "die_glide"] if push.x > 0.0 else ["die_dart2", "die_flutter2", "die_spin2", "die_glide2"]
		_: pool = ["die_fold", "die_fold2", "die_back", "die_spin", "die_spin2", "die_dart", "die_glide2"]
	if heavy and cause != "blast" and push.z < 0.3:
		pool = ["die_back", "die_back2", "die_spin", "die_spin2"]
	pool.erase(_last)
	_last = pool[_rng.randi() % pool.size()]
	_from = transform
	if cause == "blast":   # các động tác này đều hất về +x, xoay cho đúng phía nổ
		_from = Transform3D(Basis(Vector3.UP, push_local - PI / 2.0), position)
	# rơi từ cao hơn thì lâu hơn
	var h := drop / maxf(get_parent().scale.y, 0.01)
	_rate = _rng.randf_range(0.95, 1.08) * clampf(sqrt(HIGH / maxf(h, 0.2)), 0.7, 1.5)
	_land = anim.get_animation(_last).get_meta("land", 0.6)
	anim.play(_last, 0.08, _rate)
	thud = _land / _rate
	_fall(h)


## Động tác rơi coi mặt đất ở -HIGH. Lúc đầu con dơi vẫn ở chỗ cũ, tới lúc chạm đất thì mốc đó trùng mặt đất thật.
func _fall(h: float) -> void:
	var u := minf(_dead * _rate / _land, 1.0)
	var lean := 1.0 - smoothstep(0.0, 0.35, u)
	transform = Transform3D(Basis(_from.basis.get_rotation_quaternion().slerp(Quaternion(Vector3.UP, _from.basis.get_euler().y), 1.0 - lean)),
		Vector3(_from.origin.x, lerpf(_from.origin.y, HIGH - h, u * u), _from.origin.z))


func tick(dt: float, speed: float) -> void:
	if _dead >= 0.0:
		_dead += dt
		anim.advance(dt)
		_fall(drop / maxf(get_parent().scale.y, 0.01))
		return
	_t += dt
	_hit += dt
	var lunge := 0.0
	var back := 0.0
	if _bite >= 0.0:
		_bite += dt
		back = sin(clampf(_bite / 0.11, 0.0, 1.0) * PI)
		lunge = pow(clampf((_bite - 0.05) / (Beast.SNAP - 0.05), 0.0, 1.0), 1.6) * (1.0 - smoothstep(Beast.SNAP + 0.04, BITE_LEN, _bite))
		if _bite >= BITE_LEN:
			_bite = -1.0
	else:
		var n := "hover" if fights or speed < 0.25 else "fly"
		_glide -= dt
		if n == "fly" and _glide < 0.0 and _hit > 0.6:   # chốc chốc xoè cánh lượn một đoạn
			n = "glide"
			if _glide < -0.55:
				_glide = _rng.randf_range(1.6, 4.5)
		if anim.current_animation != n:
			anim.play(n, 0.16, {"fly": _beat, "hover": _beat * 1.12, "glide": 1.0}[n])
	anim.advance(dt)
	var jolt := 0.0
	if _hit < HIT_LEN:
		jolt = _force * smoothstep(0.0, 0.05, _hit) * (1.0 - smoothstep(0.08, HIT_LEN, _hit)) * (1.0 - maxf(lunge, back))
	# rẽ thì nghiêng cả người vào phía rẽ
	var y: float = get_parent().rotation.y
	var turn := 0.0 if is_nan(_yaw) else clampf(angle_difference(_yaw, y) / dt * 0.16, -0.6, 0.6)
	_yaw = y
	_bank = lerpf(_bank, turn, 1.0 - exp(-dt * 6.0))
	var sway := sin(_t * 1.9)
	# trúng đòn: tụt xuống, chao nghiêng, một cánh khuỵu rồi mới lấy lại thăng bằng
	position = Vector3(sway * 0.06, sin(_t * 2.7) * 0.05 - 0.24 * jolt - 0.10 * lunge, lunge * 0.30 - back * 0.08) + _push * 0.16 * jolt
	rotation = Vector3(_push.z * 0.40 * jolt, 0, -sway * 0.10 - _bank - _push.x * 0.60 * jolt)
	if jolt > 0.01:
		_add(3, 0.35 * jolt, _push.x * 0.5 * jolt, 0.0)
		for s in [1.0, -1.0]:
			var a := 7 if s > 0.0 else 18
			var k: float = jolt * (1.0 + s * _push.x * 0.8)
			_add(a, 0.0, s * 0.30 * k, s * 0.35 * k)
			_add(a + 1, 0.0, -s * 0.50 * k, 0.0)
			_add(a + 2, 0.0, s * 0.60 * k, -s * 0.25 * k)


func _add(b: int, x: float, y: float, z: float) -> void:
	sk.set_bone_pose_rotation(b, sk.get_bone_pose_rotation(b) * Quaternion.from_euler(Vector3(x, y, z)))


# ------------------------------------------------------------ dựng lưới

## Ống da theo hướng bất kỳ: rings = [[tâm, bán kính, {xương: tỉ trọng}]...]
static func _tube(h: Hide, rings: Array, seg: int, col: Color) -> void:
	var p := []
	for i in rings.size():
		var t: Vector3 = (rings[mini(i + 1, rings.size() - 1)][0] - rings[maxi(i - 1, 0)][0]).normalized()
		var u := t.cross(Vector3.UP if absf(t.y) < 0.8 else Vector3.BACK).normalized()
		var v := u.cross(t)
		var row := []
		for s in seg + 1:
			var a := TAU * s / seg
			row.append(u * cos(a) + v * sin(a))
		p.append(row)
	for i in rings.size() - 1:
		for s in seg:
			for q in [[i, s], [i, s + 1], [i + 1, s + 1], [i, s], [i + 1, s + 1], [i + 1, s]]:
				var d: Vector3 = p[q[0]][q[1]]
				h._put(rings[q[0]][0] + d * rings[q[0]][1], d, col.lightened(0.10 * maxf(d.y, 0.0)), rings[q[0]][2])


## Tấm màng căng theo lưới mốc: grid[hàng][cột] = [vị trí, {xương: tỉ trọng}, độ phồng]. Mỗi ô chia nhỏ cho da cong đều.
static func _web(h: Hide, grid: Array, col: Color, edge: Color) -> void:
	const D := 3
	var rows := (grid.size() - 1) * D
	var cols: int = (grid[0].size() - 1) * D
	var p := []
	for r in rows + 1:
		var row := []
		for c in cols + 1:
			var i := mini(r / D, grid.size() - 2)
			var j := mini(c / D, grid[0].size() - 2)
			var u := float(r - i * D) / D
			var v := float(c - j * D) / D
			var at := Vector3.ZERO
			var w := {}
			var puff := 0.0
			for q in [[i, j, (1.0 - u) * (1.0 - v)], [i, j + 1, (1.0 - u) * v], [i + 1, j, u * (1.0 - v)], [i + 1, j + 1, u * v]]:
				var g: Array = grid[q[0]][q[1]]
				at += g[0] * q[2]
				puff += g[2] * q[2]
				for b in g[1]:
					w[b] = w.get(b, 0.0) + g[1][b] * q[2]
			row.append([at + Vector3(0, puff, 0), _four(w), col.lerp(edge, pow(float(r) / rows, 2.0) * 0.8)])
		p.append(row)
	var nm := func(r: int, c: int) -> Vector3:
		var a: Vector3 = p[mini(r + 1, rows)][c][0] - p[maxi(r - 1, 0)][c][0]
		var b: Vector3 = p[r][mini(c + 1, cols)][0] - p[r][maxi(c - 1, 0)][0]
		var n := a.cross(b)
		return Vector3.UP if n.length_squared() < 1e-10 else (n.normalized() if n.y > 0.0 else -n.normalized())
	for r in rows:
		for c in cols:
			var o := [[r, c], [r + 1, c], [r + 1, c + 1], [r, c], [r + 1, c + 1], [r, c + 1]]
			# mặt trước tam giác phải quay lên trên thì sáng tối mới đúng
			var f: Vector3 = (p[r + 1][c][0] - p[r][c][0]).cross(p[r + 1][c + 1][0] - p[r][c][0]) + (p[r + 1][c + 1][0] - p[r][c][0]).cross(p[r][c + 1][0] - p[r][c][0])
			if f.y > 0.0:
				o.reverse()
			for q in o:
				h._put(p[q[0]][q[1]][0], nm.call(q[0], q[1]), p[q[0]][q[1]][2], p[q[0]][q[1]][1])


## Lưới chỉ nhận bốn xương mỗi đỉnh: giữ bốn cái nặng nhất.
static func _four(w: Dictionary) -> Dictionary:
	var ks := w.keys().filter(func(b): return w[b] > 0.001)
	ks.sort_custom(func(a, b): return w[a] > w[b])
	ks = ks.slice(0, 4)
	var sum := 0.0
	for b in ks:
		sum += w[b]
	var out := {}
	for b in ks:
		out[b] = w[b] / sum
	return out


static func _mesh(q: Dictionary) -> ArrayMesh:
	var fur: Color = q.fur
	var skin: Color = q.mane
	var pale := fur.lightened(0.30)
	var h := Hide.new()
	var k := Kit.new(5)
	# mình: hông nhỏ, ngực nở vì cơ cánh, vai gù, thon lên cổ
	h.loft([[Vector3(0, -0.105, -0.185), 0.014, 0.012, 0.012, {0: 1.0}], [Vector3(0, -0.088, -0.155), 0.050, 0.044, 0.040, {0: 1.0}],
		[Vector3(0, -0.062, -0.105), 0.075, 0.068, 0.062, {0: 0.9, 1: 0.1}], [Vector3(0, -0.032, -0.045), 0.090, 0.082, 0.078, {0: 0.45, 1: 0.55}],
		[Vector3(0, 0.0, 0.015), 0.104, 0.092, 0.098, {1: 1.0}], [Vector3(0, 0.028, 0.065), 0.100, 0.084, 0.092, {1: 0.95, 2: 0.05}],
		[Vector3(0, 0.054, 0.105), 0.078, 0.064, 0.068, {1: 0.5, 2: 0.5}], [Vector3(0, 0.074, 0.135), 0.060, 0.050, 0.050, {2: 0.6, 3: 0.4}],
		[Vector3(0, 0.084, 0.155), 0.040, 0.036, 0.036, {3: 1.0}]], 10, func(up: float, _t: float) -> Color:
			return pale.lerp(fur, smoothstep(-0.7, 0.1, up)).lerp(fur.darkened(0.12), smoothstep(0.5, 1.0, up)))
	# sọ tròn nhỏ, mõm ngắn hếch
	h.loft([[Vector3(0, 0.092, 0.098), 0.024, 0.024, 0.022, {3: 1.0}], [Vector3(0, 0.096, 0.120), 0.056, 0.050, 0.046, {3: 1.0}],
		[Vector3(0, 0.098, 0.155), 0.066, 0.058, 0.052, {3: 1.0}], [Vector3(0, 0.092, 0.190), 0.055, 0.044, 0.034, {3: 1.0}],
		[Vector3(0, 0.083, 0.216), 0.036, 0.028, 0.018, {3: 1.0}], [Vector3(0, 0.080, 0.240), 0.028, 0.024, 0.013, {3: 1.0}],
		[Vector3(0, 0.082, 0.252), 0.012, 0.011, 0.008, {3: 1.0}]], 10, func(up: float, t: float) -> Color:
			return pale.lerp(fur, smoothstep(-0.5, 0.2, up)).lerp(skin.darkened(0.15), smoothstep(0.62, 0.85, t)))
	h.loft([[Vector3(0, 0.058, 0.175), 0.036, 0.008, 0.016, {4: 1.0}], [Vector3(0, 0.058, 0.210), 0.026, 0.006, 0.012, {4: 1.0}], [Vector3(0, 0.061, 0.236), 0.012, 0.004, 0.006, {4: 1.0}]], 7,
		func(up: float, _t: float) -> Color: return Color("#b04a5c") if up > 0.5 else pale)
	k.bone = 3
	k.tri(Vector3(-0.016, 0.100, 0.246), Vector3(0.016, 0.100, 0.246), Vector3(0, 0.138, 0.232), skin.lightened(0.1), Vector3(0, 0.1, 0.1))   # lá mũi
	for i in 16:   # lông gáy và vai
		var a := k.rnd(-1.2, 1.2)
		var t := k.rnd(0.0, 1.0)
		k.bone = 1 if t < 0.65 else 2
		var c := Vector3(0, 0.0, 0.0).lerp(Vector3(0, 0.070, 0.115), t)
		var r := lerpf(0.082, 0.050, t)
		_tuft(k, c + Vector3(sin(a) * r, cos(a) * r, 0), Vector3(sin(a) * 0.7, cos(a) * 0.4, -1.0), 0.065, 0.026, fur)
	for i in 7:   # lông ức
		k.bone = 1
		_tuft(k, Vector3(k.rnd(-0.055, 0.055), -0.060 + i * 0.010, 0.030 + i * 0.010), Vector3(0, -0.8, 0.0), 0.055, 0.026, pale)
	for s: float in [1.0, -1.0]:
		var o := 0 if s > 0.0 else 11
		var X := func(p: Vector3) -> Vector3: return Vector3(p.x * s, p.y, p.z)
		k.bone = 3
		k.ball(X.call(Vector3(0.036, 0.108, 0.198)), Vector3(0.017, 0.017, 0.013), q.eye, 7)
		k.rod(X.call(Vector3(0.013, 0.070, 0.234)), X.call(Vector3(0.013, 0.036, 0.236)), 0.006, 0.0, Color("#f8f2e0"), 4)
		# tai to, vểnh, lòng tai màu da
		k.bone = 5 if s > 0.0 else 6
		var e: Vector3 = X.call(Vector3(0.040, 0.130, 0.145))
		var top: Vector3 = X.call(Vector3(0.082, 0.285, 0.120))
		var rim: Array = [e + X.call(Vector3(-0.030, 0.006, 0.012)), e + X.call(Vector3(-0.026, 0.075, 0.018)), top, e + X.call(Vector3(0.052, 0.070, 0.004)), e + X.call(Vector3(0.036, -0.012, 0.004))]
		var cup: Vector3 = e + X.call(Vector3(0.010, 0.030, -0.020))
		for i in 4:
			k.tri(cup, rim[i], rim[i + 1], skin.lightened(0.08), cup + Vector3(0, 0, -1))
			k.tri(cup + Vector3(0, 0, -0.012), rim[i] + Vector3(0, 0, -0.003), rim[i + 1] + Vector3(0, 0, -0.003), fur, cup + Vector3(0, 0, 1))
		# xương cánh
		var P := func(b: int) -> Vector3: return BONES[b + o][2]
		var S: Vector3 = P.call(7)
		var E: Vector3 = P.call(8)
		var W: Vector3 = P.call(9)
		var t3: Vector3 = X.call(TIP3)
		var t4: Vector3 = X.call(TIP4)
		var t5: Vector3 = X.call(TIP5)
		var toe: Vector3 = X.call(TOE)
		var ankle: Vector3 = P.call(17)
		var arm := fur.lerp(skin, 0.25)
		_tube(h, [[S.lerp(Vector3(0, 0.02, 0.04), 0.35), 0.040, {1: 1.0}], [S, 0.036, {1: 0.5, 7 + o: 0.5}], [S.lerp(E, 0.45), 0.030, {7 + o: 1.0}], [E, 0.020, {7 + o: 0.5, 8 + o: 0.5}],
			[E.lerp(W, 0.25), 0.023, {8 + o: 1.0}], [E.lerp(W, 0.75), 0.013, {8 + o: 1.0}], [W, 0.017, {8 + o: 0.5, 9 + o: 0.5}], [W.lerp(t3, 0.05), 0.010, {9 + o: 1.0}]], 7, arm)
		var fing := func(a: int, tip: Vector3, r0: float):
			var kn: Vector3 = P.call(a + 1)
			_tube(h, [[W, r0, {9 + o: 0.5, a + o: 0.5}], [W.lerp(kn, 0.5), r0 * 0.75, {a + o: 1.0}], [kn, r0 * 0.95, {a + o: 0.5, a + 1 + o: 0.5}], [kn.lerp(tip, 0.5), r0 * 0.55, {a + 1 + o: 1.0}], [tip, 0.001, {a + 1 + o: 1.0}]], 5, arm)
		fing.call(10, t3, 0.0125)
		fing.call(12, t4, 0.0095)
		fing.call(14, t5, 0.0095)
		k.bone = 9 + o   # vuốt ngón cái
		k.rod(W + Vector3(0, 0.004, 0.0), W + X.call(Vector3(0.006, 0.028, 0.050)), 0.009, 0.006, arm, 5)
		k.rod(W + X.call(Vector3(0.006, 0.028, 0.050)), W + X.call(Vector3(-0.002, 0.012, 0.082)), 0.007, 0.0, Color("#e8dcc0"), 4)
		# chân sau quắp
		_tube(h, [[P.call(16) + Vector3(0, 0.02, 0.02), 0.030, {0: 1.0}], [P.call(16).lerp(ankle, 0.4), 0.022, {16 + o: 1.0}], [ankle, 0.012, {16 + o: 0.5, 17 + o: 0.5}], [toe, 0.009, {17 + o: 1.0}]], 6, arm)
		k.bone = 17 + o
		for i in 3:
			k.rod(toe, toe + X.call(Vector3((i - 1) * 0.018, -0.020, -0.032)), 0.006, 0.0, Color("#d9ccb0"), 4)
		# màng cánh
		var dim := skin.darkened(0.16)
		var arms := {7 + o: 0.5, 8 + o: 0.5}
		_web(h, [[[S, {1: 0.5, 7 + o: 0.5}, 0.0], [S.lerp(W, 0.5) + Vector3(0, 0, -0.012), arms, 0.0], [W, {8 + o: 1.0}, 0.0]],
			[[S, {7 + o: 1.0}, 0.0], [E, arms, 0.0], [W, {8 + o: 1.0}, 0.0]]], skin, skin)
		var flank: Vector3 = X.call(Vector3(0.080, -0.030, -0.055))
		var b5: Vector3 = P.call(15)
		var b4: Vector3 = P.call(13)
		var b3: Vector3 = P.call(11)
		# giữa sườn, cánh tay và ngón út
		_web(h, [[[X.call(Vector3(0.078, 0.030, 0.040)), {1: 1.0}, 0.0], [E, arms, 0.0], [W, {8 + o: 0.6, 14 + o: 0.4}, 0.0]],
			[[flank, {0: 0.5, 1: 0.5}, 0.0], [flank.lerp(b5, 0.5), {0: 0.2, 7 + o: 0.2, 8 + o: 0.3, 14 + o: 0.3}, 0.030], [b5, {14 + o: 0.5, 15 + o: 0.5}, 0.0]],
			[[ankle, {16 + o: 0.7, 17 + o: 0.3}, 0.0], [ankle.lerp(t5, 0.5) + Vector3(0, 0, 0.060), {16 + o: 0.35, 8 + o: 0.2, 15 + o: 0.45}, 0.012], [t5, {15 + o: 1.0}, 0.0]]], skin, dim)
		# giữa các ngón
		var span := func(a: int, ka: Vector3, ta: Vector3, b: int, kb: Vector3, tb: Vector3):
			var mid := ta.lerp(tb, 0.5)
			_web(h, [[[W, {9 + o: 1.0}, 0.0], [W, {9 + o: 1.0}, 0.0], [W, {9 + o: 1.0}, 0.0]],
				[[ka, {a + o: 0.5, a + 1 + o: 0.5}, 0.0], [ka.lerp(kb, 0.5), {a + o: 0.25, a + 1 + o: 0.25, b + o: 0.25, b + 1 + o: 0.25}, 0.018], [kb, {b + o: 0.5, b + 1 + o: 0.5}, 0.0]],
				[[ta, {a + 1 + o: 1.0}, 0.0], [mid.lerp(W, 0.24), {a + 1 + o: 0.5, b + 1 + o: 0.5}, 0.010], [tb, {b + 1 + o: 1.0}, 0.0]]], skin, dim)
		span.call(14, b5, t5, 12, b4, t4)
		span.call(12, b4, t4, 10, b3, t3)
	return h.mesh(k)


static func _tuft(k: Kit, at: Vector3, dir: Vector3, l: float, w: float, col: Color) -> void:
	k.rod(at - dir.normalized() * l * 0.3, at + dir.normalized() * l, w, 0.0, k.jit(col, 0.14), 5)
