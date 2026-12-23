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

var kind := ""
var body: MeshInstance3D
var sk: Skeleton3D
var ph := 0.0
var _bite := 0.0
var _dead := -1.0
var _t := 0.0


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
	ph = randf() * TAU
	_t = randf() * 9.0


func bite() -> void:
	_bite = 1.0


func die() -> void:
	_dead = 0.0


func _rot(i: int, x := 0.0, y := 0.0, z := 0.0) -> void:
	sk.set_bone_pose_rotation(i, Quaternion.from_euler(Vector3(x, y, z)))


func tick(dt: float, speed: float) -> void:
	_t += dt
	_bite = maxf(0.0, _bite - dt * 3.2)
	if kind == "bat":
		_tick_bat(dt)
		return
	if kind == "serpent":
		_tick_serpent(dt, speed)
		return
	if _dead >= 0.0:
		_dead = minf(1.0, _dead + dt * 3.4)
		var k := ease(_dead, 0.5)
		rotation.z = k * 1.45
		position.y = sin(k * PI) * 0.16 + k * 0.10
		for i in [6, 8, 10, 12]:
			_rot(i, 0.5 * k * (1.0 if i < 10 else -1.0))
		_rot(2, 0.35 * k)
		return
	var run := clampf(speed / 1.4, 0.0, 1.0)
	ph = fposmod(ph + dt * maxf(speed * 4.6, 0.0), TAU)
	var s := sin(ph)
	var c := cos(ph)
	var br := sin(_t * 2.6) * 0.02 * (1.0 - run)
	# phi nước đại: lưng gập duỗi, hai chân trước và hai chân sau lệch nhịp
	position.y = absf(sin(ph)) * 0.10 * run + br
	var lunge := sin(_bite * PI) * 0.5
	position.z = lunge * 0.22
	_rot(0, c * 0.14 * run - lunge * 0.10)
	_rot(1, -c * 0.24 * run + br)
	_rot(2, c * 0.14 * run + sin(_t * 1.3) * 0.05 * (1.0 - run) - lunge * 0.25, sin(_t * 0.8) * 0.14 * (1.0 - run))
	_rot(3, 0.10 + 0.55 * lunge + 0.10 * run)
	_rot(4, -0.25 + s * 0.22 * run, sin(_t * 3.0) * 0.25)
	_rot(5, -0.15 + c * 0.25 * run, sin(_t * 3.0 - 0.7) * 0.3)
	var off := [[6, 0.0], [8, 0.55], [10, 2.7], [12, 3.25]]
	for o in off:
		var a: float = ph + o[1]
		_rot(o[0], -sin(a) * 0.85 * run)
		_rot(o[0] + 1, maxf(0.0, cos(a)) * 1.05 * run * (1.0 if o[0] < 10 else 0.9))


## Trườn: sóng chạy dọc đuôi, cổ vươn cao đung đưa, đớp thì bổ đầu xuống.
func _tick_serpent(dt: float, speed: float) -> void:
	if _dead >= 0.0:
		_dead = minf(1.0, _dead + dt * 1.1)
		var k := ease(_dead, 2.2)
		_rot(1, 0.55 * k, 0.0, 0.5 * k)
		_rot(2, 0.75 * k, 0.0, 0.5 * k)
		_rot(3, 0.25 * k, 0.4 * k)
		_rot(4, 0.6 * k)
		return
	ph = fposmod(ph + dt * (1.5 + speed * 3.2), TAU)
	var lunge := sin(_bite * PI)
	_rot(0, 0.0, sin(ph) * 0.12)
	_rot(1, 0.30 * lunge - 0.05, sin(ph + 0.9) * 0.12)
	_rot(2, 0.75 * lunge - 0.06 + sin(_t * 1.7) * 0.05, sin(ph + 1.7) * 0.10)
	_rot(3, -0.30 * lunge + sin(_t * 1.1) * 0.06, sin(_t * 0.9) * 0.16)
	_rot(4, 0.12 + 0.6 * lunge + 0.06 * sin(_t * 2.3))
	for i in 7:
		_rot(5 + i, 0.0, sin(ph - i * 0.85) * (0.26 + i * 0.03))


func _tick_bat(dt: float) -> void:
	if _dead >= 0.0:
		_dead = minf(1.0, _dead + dt * 1.6)
		rotation.z = _dead * 2.4
		rotation.x = _dead * 1.2
		_rot(1, 0, 0, 0.9)
		_rot(3, 0, 0, -0.9)
		_rot(2, 0, 0, -1.6)
		_rot(4, 0, 0, 1.6)
		return
	ph = fposmod(ph + dt * 13.0, TAU)
	var f := sin(ph)
	position.y = -f * 0.05
	_rot(0, 0.22)
	_rot(1, 0, 0, 0.15 + f * 0.70)
	_rot(2, 0, 0, -0.10 + sin(ph - 0.9) * 0.62)
	_rot(3, 0, 0, -0.15 - f * 0.70)
	_rot(4, 0, 0, 0.10 - sin(ph - 0.9) * 0.62)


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
