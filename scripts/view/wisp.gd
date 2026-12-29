extends Node3D
## Ma Trơi: ngọn lửa xanh có mặt, lơ lửng ngang ngực người. Một lưới duy nhất, lay động bằng cách co giãn và nghiêng cả ngọn.

const Kit = preload("res://scripts/view/mesh_kit.gd")
const V = preload("res://scripts/view/view3d.gd")

## Lửa: alpha càng nhỏ càng tự sáng.
const RIM := Color(0.10, 0.62, 0.52, 0.55)
const FLAME := Color(0.22, 0.92, 0.66, 0.30)
const HOT := Color(0.80, 1.0, 0.86, 0.12)
const DARK := Color("#0c2a2c")
const HOVER := 0.62

static var _cache: Mesh
static var _rng := RandomNumberGenerator.new()

var body: MeshInstance3D
var fights := false
var drop := 0.0
var thud := 0.5
var _t := 0.0
var _bite := -1.0
var _hit := 9.0
var _dead := -1.0


func setup(_k: String) -> void:
	if _cache == null:
		var k := Kit.new(5)
		_draw(k)
		_cache = k.mesh(null)
	body = MeshInstance3D.new()
	body.mesh = _cache
	body.material_override = V.living()
	add_child(body)
	_t = _rng.randf() * 9.0
	_pose(0.0)


static func _draw(k: Kit) -> void:
	# thân lửa: bầu dưới, vuốt nhọn lên trên và lệch ra sau
	k.lathe(Vector3.ZERO, [[0.0, -0.34, RIM], [0.15, -0.24, RIM], [0.27, -0.06, FLAME], [0.29, 0.08, FLAME], [0.22, 0.24, FLAME], [0.12, 0.38, RIM], [0.0, 0.50, RIM]], 14)
	for q in [[0.0, 0.62, -0.10, 0.11], [0.17, 0.46, -0.04, 0.09], [-0.18, 0.43, -0.06, 0.09], [0.08, 0.40, -0.20, 0.08], [-0.10, 0.52, -0.16, 0.08]]:
		k.tube([Vector3(q[0] * 0.7, 0.10, q[2] * 0.6), Vector3(q[0] * 1.3, 0.28, q[2]), Vector3(q[0] * 1.1, q[1], q[2] - 0.07)], q[3], 0.006, RIM if q[3] < 0.1 else FLAME, 6)
	# lõi sáng trước ngực
	k.ball(Vector3(0, 0.02, 0.12), Vector3(0.18, 0.21, 0.17), HOT, 11)
	# mặt: hai hốc mắt xếch, miệng há
	for s in [-1.0, 1.0]:
		k.push(Vector3(s * 0.095, 0.075, 0.262), Vector3(-0.15, 0, s * 0.45))
		k.ball(Vector3.ZERO, Vector3(0.062, 0.040, 0.030), DARK, 9)
		k.ball(Vector3(0, 0, 0.022), Vector3(0.020, 0.018, 0.014), Color(1.0, 0.95, 0.55, 0.1), 6)
		k.pop()
		# hai cánh tay lửa
		k.tube([Vector3(s * 0.24, -0.02, 0.05), Vector3(s * 0.40, -0.08, 0.14), Vector3(s * 0.46, 0.02, 0.27)], 0.075, 0.012, FLAME, 6)
	k.ball(Vector3(0, -0.075, 0.272), Vector3(0.058, 0.050, 0.030), DARK, 9)
	# đuôi loãng dần phía dưới
	for q in [[0.05, 0.02], [-0.07, -0.03], [0.0, -0.10]]:
		k.tube([Vector3(q[0], -0.22, q[1]), Vector3(q[0] * 1.8, -0.40, q[1] - 0.05), Vector3(q[0] * 1.2, -0.56, q[1] - 0.12)], 0.075, 0.004, RIM, 6)


func bite() -> void:
	_bite = 0.0


func cast() -> void:
	_hit = 0.0


func hit(_yaw: float, _heavy: bool) -> void:
	_hit = 0.0


## Bị dập: bùng lên rồi tắt ngấm.
func die(_cause := "", _push := 0.0, _heavy := false) -> void:
	if _dead < 0.0:
		_dead = 0.0


func tick(dt: float, speed: float) -> void:
	_t += dt
	_hit += dt
	if _bite >= 0.0:
		_bite += dt
		if _bite > 0.45:
			_bite = -1.0
	if _dead >= 0.0:
		_dead += dt
	_pose(speed)


func _pose(speed: float) -> void:
	var flick := 1.0 + 0.09 * sin(_t * 13.0) + 0.05 * sin(_t * 23.0)
	var jab := sin(clampf(_bite / 0.45, 0.0, 1.0) * PI) if _bite >= 0.0 else 0.0
	var jolt := maxf(0.0, 1.0 - _hit / 0.3)
	var size := Vector3(1.0 + 0.05 * sin(_t * 9.0) + 0.25 * jolt, flick * (1.0 - 0.18 * jolt), 1.0 + 0.05 * cos(_t * 8.0) + 0.25 * jolt)
	var y := HOVER + 0.08 * sin(_t * 2.6)
	if _dead >= 0.0:
		var u := clampf(_dead / 0.45, 0.0, 1.0)
		size *= (1.0 + 0.7 * sin(minf(u * 1.6, 1.0) * PI)) * (1.0 - u * u) + 0.001
		y += 0.35 * u
	transform = Transform3D(Basis.from_euler(Vector3(clampf(speed * 0.13, 0.0, 0.35) + 0.4 * jab, 0.0, 0.10 * sin(_t * 1.7))).scaled_local(size), Vector3(0, y, 0.30 * jab))
