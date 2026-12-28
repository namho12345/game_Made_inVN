extends RefCounted
## Mô phỏng cơ thể mềm rơi xuống đất: các khớp là chất điểm, xương là thanh nối, cơ bắp là lò xo yếu dần.
## Chỉ chạy lúc đúc (bake_cast.gd, bake_wolf.gd); trong game chỉ phát lại kết quả.

const SUB := 6        # bước con mỗi khung 1/30 giây
const ITER := 12

var x := PackedVector3Array()
var old := PackedVector3Array()
var inv := PackedFloat32Array()   # nghịch đảo khối lượng
var rad := PackedFloat32Array()   # bề dày thịt quanh khớp, để không lún đất
var sticks: Array = []    # [a, b, dài, độ cứng, kiểu: 0 đúng bằng · 1 không ngắn hơn · 2 không dài hơn]
var muscles: Array = []   # [a, b, dài, độ cứng, giây buông]
var hinges: Array = []    # [a, khớp, b, chiều gập (+1 ra trước, -1 ra sau)]
var forward := Callable() # trả về hướng trước mặt của thân
var gravity := 21.0
var grip := 0.55          # ma sát đất: 1 = dính chặt
var bounce := 0.12


func point(p: Vector3, r: float, mass := 1.0) -> int:
	x.append(p)
	old.append(p)
	rad.append(r)
	inv.append(1.0 / mass)
	return x.size() - 1


func stick(a: int, b: int, k := 1.0, kind := 0, scale := 1.0) -> void:
	sticks.append([a, b, x[a].distance_to(x[b]) * scale, k, kind])


## Nối cứng mọi cặp trong nhóm thành một khối.
func block(ids: Array, k := 1.0) -> void:
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			stick(ids[i], ids[j], k)


func muscle(a: int, b: int, k: float, until: float) -> void:
	muscles.append([a, b, x[a].distance_to(x[b]), k, until])


## Vận tốc đầu: trôi v, cộng xoay w quanh điểm c (vận tốc tăng theo khoảng cách).
func shove(ids: Array, v: Vector3, w := Vector3.ZERO, c := Vector3.ZERO) -> void:
	for i in ids:
		old[i] -= (v + w.cross(x[i] - c)) / (30.0 * SUB)


func _pull(a: int, b: int, l: float, k: float, kind: int) -> void:
	var d := x[b] - x[a]
	var n := d.length()
	if n < 1e-5 or (kind == 1 and n >= l) or (kind == 2 and n <= l):
		return
	var m := inv[a] + inv[b]
	var c := d * ((n - l) / n * k / m)
	x[a] += c * inv[a]
	x[b] -= c * inv[b]


## Chạy `sec` giây, trả về vị trí mọi khớp ở từng khung 1/30 giây. events: {giây: hàm} gọi giữa chừng.
func run(sec: float, events := {}) -> Array:
	var out := [x.duplicate()]
	var dt := 1.0 / (30.0 * SUB)
	var t := 0.0
	var todo := events.duplicate()
	for f in int(sec * 30.0):
		for s in SUB:
			t += dt
			for e in todo.keys():
				if t >= e:
					todo[e].call()
					todo.erase(e)
			for i in x.size():
				var v := (x[i] - old[i]) * 0.997
				old[i] = x[i]
				x[i] += v + Vector3(0, -gravity * dt * dt, 0)
			for it in ITER:
				for q in muscles:
					var k: float = q[3] * (1.0 - smoothstep(q[4] - 0.10, q[4] + 0.06, t))
					if k > 0.0:
						_pull(q[0], q[1], q[2], k, 0)
				for q in sticks:
					_pull(q[0], q[1], q[2], q[3], q[4])
				if forward.is_valid():
					var fw: Vector3 = forward.call()
					for q in hinges:   # gối, khuỷu không gập ngược
						var bend: float = (x[q[1]] - (x[q[0]] + x[q[2]]) * 0.5).dot(fw) * q[3]
						if bend < 0.015:
							var c: Vector3 = fw * (q[3] * (0.015 - bend) * 0.35)
							x[q[1]] += c
							x[q[0]] -= c * 0.5
							x[q[2]] -= c * 0.5
				for i in x.size():
					if x[i].y < rad[i]:
						x[i].y = rad[i]
			for i in x.size():
				if x[i].y <= rad[i] + 0.002:   # chạm đất: bết lại, nảy nhẹ
					var v := x[i] - old[i]
					old[i] = Vector3(x[i].x - v.x * (1.0 - grip), x[i].y + minf(v.y, 0.0) * bounce, x[i].z - v.z * (1.0 - grip))
		out.append(x.duplicate())
	return out


## Giây khớp i hạ gần hết tầm: lúc thân chạm đất. Ghi vào động tác bằng set_meta("thud") để game biết lúc nào thì bốc bụi.
static func thud(frames: Array, i: int) -> float:
	var end: float = frames[-1][i].y
	var line: float = end + (frames[0][i].y - end) * 0.10
	for f in frames.size():
		if frames[f][i].y <= line:
			return f / 30.0
	return 0.0


## Khung trục từ hai hướng: x theo a, y gần theo b.
static func frame(a: Vector3, b: Vector3) -> Basis:
	var ax := a.normalized()
	var z := ax.cross(b).normalized()
	return Basis(ax, z.cross(ax), z)


## Phép xoay ngắn nhất đưa hướng a về hướng b.
static func swing(a: Vector3, b: Vector3) -> Quaternion:
	a = a.normalized()
	b = b.normalized()
	if a.dot(b) < -0.9999:
		return Quaternion(a.cross(Vector3(a.y, a.z, a.x)).normalized(), PI)
	return Quaternion(a, b) if a.dot(b) < 0.999999 else Quaternion.IDENTITY
