extends SceneTree
## Đúc mọi động tác của sói (scripts/view/wolf.gd) vào models/cast/wolf_moves.res:
##   godot --headless --path . --script res://tools/bake_wolf.gd
## Chân tính ngược từ chỗ đặt bàn chân (IK) nên chân trụ đứng yên trên đất; các kiểu ngã tính bằng ragdoll.gd.

const Wolf = preload("res://scripts/view/wolf.gd")
const Rag = preload("res://tools/ragdoll.gd")
const FPS := 30.0
## [xương gốc, khớp giữa gập về đâu (+1 trước, -1 sau)]
const LEGS := [[11, -1.0], [15, -1.0], [19, 1.0], [23, 1.0]]
const N := 24   # số khung một vòng chân
## Lúc từng chân chạm đất (phần của một vòng: trước trái, trước phải, sau trái, sau phải), phần thời gian đứng trên đất, độ nhấc.
const GAIT := {
	"walk": {"at": [0.25, 0.75, 0.0, 0.5], "duty": 0.62, "lift": [0.075, 0.065]},
	"trot": {"at": [0.5, 0.0, 0.0, 0.5], "duty": 0.42, "lift": [0.12, 0.10]},
	"run": {"at": [0.46, 0.60, 0.0, 0.12], "duty": 0.27, "lift": [0.17, 0.15]}}

var P: Array[Vector3] = []   # vị trí khớp lúc đứng
var lib := AnimationLibrary.new()


func _initialize() -> void:
	for q in Wolf.BONES:
		P.append(q[2])
	for g in GAIT:
		_gait(g)
	_loop("idle", 6.0, _idle)
	_loop("guard", 1.6, _guard)
	_once("bite", Wolf.BITE_LEN, 60.0, _bite)
	_once("howl", 1.5, 30.0, _howl)
	for n in ["side", "side2", "roll", "roll2", "drop", "drop2", "rear", "rear2", "dive", "dive2", "skid", "skid2", "curl", "curl2", "plank", "plank2",
			"blast", "blast2", "blast3", "blast4"]:
		lib.add_animation("die_" + n, _fall(n))
	print("WOLF luu=", ResourceSaver.save(lib, Wolf.MOVES, ResourceSaver.FLAG_COMPRESS), " so=", lib.get_animation_list_size())
	quit()


# ------------------------------------------------------------ dáng

## q: các góc và độ dời, thiếu thì bằng 0. Trả về [vị trí hông, góc của 27 xương so với xương cha, thế chung].
## at: dời hông · hips spine chest neck head jaw ear tail1..3: Vector3 góc · foot: bốn [chỗ đặt chân so với lúc đứng, góc cổ chân, góc bàn chân]
func _pose(q: Dictionary) -> Array:
	var g: Array[Transform3D] = []
	var rot: Array[Quaternion] = []
	g.resize(27)
	rot.resize(27)
	rot.fill(Quaternion.IDENTITY)
	var names := ["hips", "spine", "chest", "neck", "head", "jaw", "ear", "ear", "tail1", "tail2", "tail3"]
	for i in 11:
		rot[i] = Quaternion.from_euler(q.get(names[i], Vector3.ZERO))
		var pa: int = Wolf.BONES[i][1]
		if pa < 0:
			g[i] = Transform3D(Basis(rot[i]), P[0] + q.get("at", Vector3.ZERO))
		else:
			g[i] = g[pa] * Transform3D(Basis(rot[i]), P[i] - P[pa])
	for l in 4:
		var a: int = LEGS[l][0]
		var foot: Array = q.foot[l]
		var pa: int = Wolf.BONES[a][1]
		var s: Vector3 = g[pa] * (P[a] - P[pa])
		var paw: Vector3 = P[a + 3] + foot[0]
		var hock: Vector3 = paw + Basis(Vector3.RIGHT, foot[1]) * (P[a + 2] - P[a + 3])
		var l1 := P[a].distance_to(P[a + 1])
		var l2 := P[a + 1].distance_to(P[a + 2])
		var u := (hock - s).normalized()
		var d := clampf(s.distance_to(hock), absf(l1 - l2) + 0.03, (l1 + l2) * 0.992)
		hock = s + u * d
		var bend: Vector3 = (Vector3(0, 0, LEGS[l][1]) - u * u.z * LEGS[l][1]).normalized()
		var ca := (l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d)
		var knee: Vector3 = s + u * ca * l1 + bend * sqrt(maxf(0.0, 1.0 - ca * ca)) * l1
		var w := [Basis(Rag.swing(P[a + 1] - P[a], knee - s)), Basis(Rag.swing(P[a + 2] - P[a + 1], hock - knee)), Basis(Vector3.RIGHT, foot[1]), Basis(Vector3.RIGHT, foot[2])]
		var up := g[pa]
		for i in 4:
			var o: Vector3 = up * (P[a + i] - (P[pa] if i == 0 else P[a + i - 1]))
			g[a + i] = Transform3D(w[i], o)
			rot[a + i] = (up.basis.inverse() * w[i]).get_rotation_quaternion()
			up = g[a + i]
	return [g[0].origin, rot, g]


func _stand() -> Array:
	var out := []
	for i in 4:
		out.append([Vector3.ZERO, 0.0, 0.0])
	return out


func _anim(name: String, length: float, times: Array, fn: Callable, loop: bool) -> void:
	var an := Animation.new()
	an.length = length
	an.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var pt := an.add_track(Animation.TYPE_POSITION_3D)
	an.track_set_path(pt, "Skeleton3D:hips")
	for b in 27:
		an.track_set_path(an.add_track(Animation.TYPE_ROTATION_3D), "Skeleton3D:" + Wolf.BONES[b][0])
	for t in times:
		var r := _pose(fn.call(t))
		an.position_track_insert_key(pt, t, r[0])
		for b in 27:
			an.rotation_track_insert_key(b + 1, t, r[1][b])
	lib.add_animation(name, an)


func _loop(name: String, length: float, fn: Callable) -> void:
	_anim(name, length, range(int(length * 15.0) + 1).map(func(i): return minf(i / 15.0, length)), fn, true)


func _once(name: String, length: float, fps: float, fn: Callable) -> void:
	_anim(name, length, range(int(length * fps) + 1).map(func(i): return i / fps), fn, false)


## Một vòng chân dài đúng 1 giây; trong game phát nhanh chậm theo tốc độ thật.
func _gait(g: String) -> void:
	_anim(g, 1.0, range(N + 1).map(func(i): return float(i) / N), func(p: float): return _step(g, p), true)


func _step(g: String, p: float) -> Dictionary:
	var G: Dictionary = GAIT[g]
	var travel: float = float(Wolf.STRIDE[g]) * float(G.duty)
	var foot := []
	for l in 4:
		var hind := l >= 2
		var f := fposmod(p - float(G.at[l]), 1.0)
		var mid := -0.02 if hind else 0.03
		var z: float
		var y := 0.0
		var ankle: float
		var toe := 0.0
		if f < G.duty:   # đứng: bàn chân lùi đều đúng bằng tốc độ chạy
			var u: float = f / G.duty
			z = lerpf(0.5, -0.5, u) * travel
			ankle = lerpf(-0.22, 0.42, u) * (1.0 if g != "walk" else 0.7)
			toe = 0.0
			y = 0.018 * smoothstep(0.75, 1.0, u)
		else:   # đưa chân: rời đất còn trôi theo đà ra sau, vươn quá tay rồi mới kéo về chạm đất
			var u: float = (f - G.duty) / (1.0 - G.duty)
			var v: float = -travel / G.duty * (1.0 - G.duty)
			var h00 := 2 * u * u * u - 3 * u * u + 1
			var h10 := u * u * u - 2 * u * u + u
			var h01 := -2 * u * u * u + 3 * u * u
			var h11 := u * u * u - u * u
			z = h00 * -0.5 * travel + h10 * v * 0.8 + h01 * 0.5 * travel + h11 * v * 0.8
			y = float(G.lift[1 if hind else 0]) * pow(sin(PI * pow(u, 0.85)), 1.1) + 0.018 * (1.0 - u) * (1.0 - u)
			var fold := sin(PI * minf(u / 0.85, 1.0))
			ankle = lerpf(0.42, -0.22, smoothstep(0.1, 0.95, u)) * (1.0 if g != "walk" else 0.7) + fold * (0.95 if not hind else 0.65) * (1.0 if g == "run" else 0.75)
			toe = fold * 1.15
		foot.append([Vector3(0, y, z + mid), ankle, toe])
	var c1 := cos(TAU * p)
	var s1 := sin(TAU * p)
	var q := {"foot": foot}
	match g:
		"walk":
			q.at = Vector3(0.010 * s1, -0.018 + 0.007 * cos(2 * TAU * p + 0.6), 0)
			q.hips = Vector3(0.015 * sin(2 * TAU * p), 0.07 * c1, 0.05 * s1)
			q.spine = Vector3(0, -0.07 * c1, -0.03 * s1)
			q.chest = Vector3(0, -0.07 * c1, -0.05 * s1)
			q.neck = Vector3(0.16 + 0.05 * sin(2 * TAU * p + 0.8), 0.05 * c1, 0.02 * s1)
			q.head = Vector3(-0.10 - 0.05 * sin(2 * TAU * p + 0.8), 0.03 * c1, 0)
			q.tail1 = Vector3(0.05, 0.12 * s1, 0)
			q.tail2 = Vector3(0.04, 0.16 * sin(TAU * p - 0.8), 0)
			q.tail3 = Vector3(-0.08, 0.20 * sin(TAU * p - 1.5), 0)
		"trot":
			var b := cos(2 * TAU * (p - 0.21))
			q.at = Vector3(0, -0.030 - 0.020 * b, 0)
			q.hips = Vector3(0.02, 0.05 * c1, 0.035 * s1)
			q.spine = Vector3(0.02 * b, -0.05 * c1, -0.02 * s1)
			q.chest = Vector3(-0.02 * b, -0.04 * c1, -0.04 * s1)
			q.neck = Vector3(0.20 + 0.04 * b, 0.02 * c1, 0)
			q.head = Vector3(-0.16 - 0.04 * b, 0.02 * c1, 0)
			q.jaw = Vector3(0.10, 0, 0)
			q.tail1 = Vector3(0.35 + 0.06 * b, 0.05 * s1, 0)
			q.tail2 = Vector3(0.10, 0.10 * sin(TAU * p - 0.8), 0)
			q.tail3 = Vector3(-0.12, 0.14 * sin(TAU * p - 1.5), 0)
		"run":   # phi: lưng cong gom bốn chân vào bụng rồi duỗi thẳng bật tới
			var bend := 0.5 + 0.5 * cos(TAU * (p - 0.93))   # 1 = gom, 0 = duỗi
			var arch := lerpf(-0.13, 0.34, bend)
			var pitch := 0.11 * sin(TAU * (p - 0.42))
			q.at = Vector3(0, -0.050 + 0.034 * cos(2 * TAU * (p - 0.37)), 0.03 * (bend - 0.5))
			q.hips = Vector3(pitch - arch * 0.75, 0.03, 0)
			q.spine = Vector3(arch * 0.85, -0.03, 0)
			q.chest = Vector3(arch * 0.55, -0.02, 0)
			q.neck = Vector3(0.38 - arch * 0.40 - pitch * 0.6, 0, 0)
			q.head = Vector3(-0.30 - arch * 0.20 - pitch * 0.5, 0.02, 0)
			q.jaw = Vector3(0.22 + 0.06 * c1, 0, 0)
			q.ear = Vector3(-0.55, 0, 0)
			q.tail1 = Vector3(0.75 + 0.22 * cos(TAU * (p - 0.15)), 0, 0)
			q.tail2 = Vector3(0.15 + 0.22 * cos(TAU * (p - 0.30)), 0.05 * s1, 0)
			q.tail3 = Vector3(-0.10 + 0.24 * cos(TAU * (p - 0.45)), 0.06 * s1, 0)
	return q


## Một cái giật ngắn quanh giây c.
func _blip(t: float, c: float, w: float) -> float:
	var u := (t - c) / w
	return exp(-u * u)


func _idle(t: float) -> Dictionary:
	var a := TAU * t / 6.0
	var br := sin(a * 3.0)
	var look := 0.55 * (smoothstep(1.0, 1.4, t) - smoothstep(2.6, 3.0, t)) - 0.45 * (smoothstep(3.7, 4.1, t) - smoothstep(5.0, 5.4, t))
	return {"foot": _stand(), "at": Vector3(0.006 * sin(a), -0.012 + 0.004 * br, 0), "spine": Vector3(0.015 * br, 0, 0), "chest": Vector3(-0.02 * br, look * 0.10, 0),
		"neck": Vector3(0.10 + 0.03 * sin(a * 2.0), look * 0.45, 0), "head": Vector3(-0.08 + 0.05 * sin(a * 2.0 + 1.0), look * 0.65, look * 0.12), "jaw": Vector3(0.10 + 0.05 * sin(a * 6.0), 0, 0),
		"ear": Vector3(-0.5 * _blip(t, 0.7, 0.06) - 0.4 * _blip(t, 3.3, 0.06), 0, 0), "tail1": Vector3(0, 0.16 * sin(a * 2.0), 0), "tail2": Vector3(0, 0.20 * sin(a * 2.0 - 0.7), 0), "tail3": Vector3(0, 0.24 * sin(a * 2.0 - 1.4), 0)}


## Thủ thế: hạ thấp vai, cúi đầu gầm gừ, dồn chân này sang chân kia.
func _guard(t: float) -> Dictionary:
	var a := TAU * t / 1.6
	var s := sin(a)
	var foot := _stand()
	for i in 4:
		foot[i][0] = Vector3(0.022 if i % 2 == 0 else -0.022, 0, 0.045 if i < 2 else -0.045)
	return {"foot": foot, "at": Vector3(0.012 * s, -0.052 + 0.006 * sin(a * 2.0), -0.015), "hips": Vector3(0.06, 0.03 * s, 0), "spine": Vector3(0.04, 0, 0), "chest": Vector3(0.05, -0.03 * s, 0),
		"neck": Vector3(0.42 + 0.03 * sin(a * 2.0), 0.05 * s, 0), "head": Vector3(-0.42, 0.05 * s, 0.04 * s), "jaw": Vector3(0.20 + 0.07 * sin(a * 4.0), 0, 0), "ear": Vector3(-0.75, 0, 0),
		"tail1": Vector3(0.45, 0.10 * s, 0), "tail2": Vector3(0.05, 0.14 * sin(a - 0.7), 0), "tail3": Vector3(-0.05, 0.16 * sin(a - 1.4), 0)}


## Nhún hông ra sau, chồm hai chân trước lên, ngoạm đúng giây Beast.SNAP rồi giằng một cái.
func _bite(t: float) -> Dictionary:
	var g := _guard(0.0)
	var L: float = Wolf.BITE_LEN
	var back := sin(clampf(t / 0.12, 0.0, 1.0) * PI)
	var up := smoothstep(0.04, 0.15, t) * (1.0 - smoothstep(0.22, L, t))
	var gape := smoothstep(0.0, 0.09, t) * (1.0 - smoothstep(0.125, 0.165, t))
	var tug := smoothstep(0.17, 0.22, t) * (1.0 - smoothstep(0.30, L, t)) * sin((t - 0.17) * 34.0)
	g.at += Vector3(0, 0.055 * up - 0.03 * back, 0.02 * up - 0.03 * back)
	g.hips += Vector3(-0.20 * up + 0.05 * back, 0, 0)
	g.spine += Vector3(-0.10 * up, 0, 0)
	g.chest += Vector3(-0.08 * up, 0.10 * tug, 0)
	g.neck += Vector3(0.10 * up - 0.35 * back, 0.25 * tug, 0)
	g.head += Vector3(0.25 * up - 0.25 * back, 0.20 * tug, 0.35 * tug)
	g.jaw = Vector3(0.06 + 0.85 * gape, 0, 0) if t > 0.0 else g.jaw
	for i in 2:
		g.foot[i][0] += Vector3(0, 0.13 * up * (1.0 if i == 0 else 0.7), (0.10 if i == 0 else 0.05) * up)
		g.foot[i][1] = 0.9 * up * (1.0 if i == 0 else 0.7)
		g.foot[i][2] = 0.9 * up
	return g


func _howl(t: float) -> Dictionary:
	var k := smoothstep(0.0, 0.28, t) * (1.0 - smoothstep(1.05, 1.45, t))
	var dip := _blip(t, 0.10, 0.08)
	var q := _idle(0.0)
	q.at += Vector3(0, -0.03 * k - 0.03 * dip, -0.02 * k)
	q.hips = Vector3(-0.16 * k + 0.05 * dip, 0, 0)
	q.chest = Vector3(-0.10 * k, 0, 0)
	q.neck = Vector3(0.10 - 0.62 * k + 0.35 * dip, 0, 0)
	q.head = Vector3(-0.08 - 0.72 * k + 0.2 * dip, 0.05 * sin(t * 9.0) * k, 0)
	q.jaw = Vector3(0.10 + (0.42 + 0.06 * sin(t * 22.0)) * k, 0, 0)
	q.ear = Vector3(-0.8 * k, 0, 0)
	q.tail1 = Vector3(-0.15 * k, 0, 0)
	return q


# ------------------------------------------------------------ ngã

func _fall(name: String) -> Animation:
	var running := name.begins_with("dive") or name.begins_with("skid")
	var g0: Array[Transform3D] = _pose(_step("run", 0.44) if running else _guard(0.0))[2]
	var r = Rag.new()
	r.gravity = 11.5
	r.grip = 0.45
	r.bounce = 0.15
	var i := {}
	var put := func(n: String, b: int, rest: Vector3, rad: float, m: float): i[n] = r.point(g0[b] * (rest - P[b]), rad, m)
	# hai khối thân: mông và ngực, nối nhau bằng lưng mềm
	for s in [["L", 1.0, 11, 19], ["R", -1.0, 15, 23]]:
		put.call("sh" + s[0], 2, P[s[2]], 0.045, 2.0)
		put.call("hip" + s[0], 0, P[s[3]], 0.040, 2.0)
		for j in 3:
			put.call("f%s%d" % [s[0], j], s[2] + j, P[s[2] + j + 1], [0.036, 0.028, 0.045][j], [0.6, 0.35, 0.3][j])
			put.call("b%s%d" % [s[0], j], s[3] + j, P[s[3] + j + 1], [0.040, 0.028, 0.045][j], [0.7, 0.35, 0.3][j])
	put.call("top", 2, Vector3(0, 0.690, 0.13), 0.02, 2.0)
	put.call("low", 2, Vector3(0, 0.445, 0.14), 0.02, 2.0)
	put.call("nk", 2, P[3], 0.085, 1.0)
	put.call("rump", 0, Vector3(0, 0.665, -0.27), 0.02, 2.0)
	put.call("belly", 0, Vector3(0, 0.490, -0.25), 0.02, 2.0)
	put.call("tl", 0, P[8], 0.035, 0.5)
	put.call("hd", 3, P[4], 0.072, 1.4)
	put.call("nose", 4, Vector3(0, 0.750, 0.605), 0.032, 0.5)
	put.call("t2", 8, P[9], 0.045, 0.3)
	put.call("t3", 9, P[10], 0.045, 0.25)
	put.call("tip", 10, Vector3(0, 0.290, -0.62), 0.02, 0.15)
	var front := ["shL", "shR", "top", "low", "nk"]
	var rear := ["hipL", "hipR", "rump", "belly", "tl"]
	r.block(front.map(func(n): return i[n]))
	r.block(rear.map(func(n): return i[n]))
	for a in ["shL", "shR", "top", "low"]:
		for b in ["hipL", "hipR", "rump", "belly"]:
			r.stick(i[a], i[b], 0.03)
			r.stick(i[a], i[b], 0.6, 1, 0.84)
			r.stick(i[a], i[b], 0.6, 2, 1.12)
	r.stick(i.nk, i.hd)
	r.stick(i.hd, i.nose)
	for a in ["shL", "shR", "top", "low"]:
		r.stick(i[a], i.hd, 0.7, 1, 0.72)
		r.stick(i[a], i.hd, 0.004)
	r.stick(i.nk, i.nose, 0.7, 1, 0.70)
	r.stick(i.nk, i.nose, 0.006)
	r.stick(i.tl, i.t2)
	r.stick(i.t2, i.t3)
	r.stick(i.t3, i.tip)
	r.stick(i.tl, i.t3, 0.5, 1, 0.75)
	r.stick(i.rump, i.t2, 0.7, 1, 0.75)
	for s in ["L", "R"]:
		for q in [["f", "sh", -1.0], ["b", "hip", 1.0]]:
			var a: int = i[q[1] + s]
			var k: int = i[q[0] + s + "0"]
			var h: int = i[q[0] + s + "1"]
			var p: int = i[q[0] + s + "2"]
			r.stick(a, k)
			r.stick(k, h)
			r.stick(h, p)
			r.sticks.append([a, h, 0.17, 0.7, 1])
			r.sticks.append([k, p, 0.17, 0.7, 1])
			r.hinges.append([a, k, h, q[2]])
			r.hinges.append([k, h, p, -q[2]])
			var other: int = i[q[0] + ("R" if s == "L" else "L") + "2"]
			if s == "L":
				r.sticks.append([p, other, 0.11, 0.6, 1])
				r.sticks.append([k, i[q[0] + "R0"], 0.13, 0.6, 1])
	r.forward = func() -> Vector3: return (r.x[i.nk] - r.x[i.tl]).normalized()
	var ev := _shove(name, r, i)
	var fr: Array = r.run(2.0, ev)
	# đổi vị trí khớp thành góc xương
	var x := func(p, n: String) -> Vector3: return p[i[n]]
	var F := func(p, a: String, b: String, up: String, down: String) -> Basis: return Rag.frame(x.call(p, a) - x.call(p, b), x.call(p, up) - x.call(p, down))
	var hf0: Basis = F.call(fr[0], "hipL", "hipR", "rump", "belly").inverse() * g0[0].basis
	var cf0: Basis = F.call(fr[0], "shL", "shR", "top", "low").inverse() * g0[2].basis
	var limb := {3: ["nk", "hd"], 4: ["hd", "nose"], 8: ["tl", "t2"], 9: ["t2", "t3"], 10: ["t3", "tip"]}
	for q in [[11, "fL", "shL"], [15, "fR", "shR"], [19, "bL", "hipL"], [23, "bR", "hipR"]]:
		limb[q[0]] = [q[2], q[1] + "0"]
		limb[q[0] + 1] = [q[1] + "0", q[1] + "1"]
		limb[q[0] + 2] = [q[1] + "1", q[1] + "2"]
	var an := Animation.new()
	an.length = (fr.size() - 1) / FPS
	an.set_meta("thud", Rag.thud(fr, i["top"]))
	var pt := an.add_track(Animation.TYPE_POSITION_3D)
	an.track_set_path(pt, "Skeleton3D:hips")
	for b in 27:
		an.track_set_path(an.add_track(Animation.TYPE_ROTATION_3D), "Skeleton3D:" + Wolf.BONES[b][0])
	var off: Vector3 = g0[0].basis.inverse() * (g0[0].origin - (x.call(fr[0], "hipL") + x.call(fr[0], "hipR")) * 0.5)
	for f in fr.size():
		var p: PackedVector3Array = fr[f]
		var g: Array[Transform3D] = []
		g.resize(27)
		var hb: Basis = F.call(p, "hipL", "hipR", "rump", "belly") * hf0
		var cb: Basis = F.call(p, "shL", "shR", "top", "low") * cf0
		for b in 27:
			var pa: int = Wolf.BONES[b][1]
			var l := g0[pa].affine_inverse() * g0[b] if pa >= 0 else g0[b]
			var w := g[pa] * l if pa >= 0 else l
			if b == 0:
				w = Transform3D(hb, (x.call(p, "hipL") + x.call(p, "hipR")) * 0.5 + hb * off)
			elif b == 1:
				w.basis = Basis(hb.get_rotation_quaternion().slerp(cb.get_rotation_quaternion(), 0.5))
			elif b == 2:
				w.basis = cb
			elif limb.has(b):
				var q: Array = limb[b]
				var d0: Vector3 = g0[pa].basis.inverse() * (x.call(fr[0], q[1]) - x.call(fr[0], q[0]))
				var d1: Vector3 = g[pa].basis.inverse() * (x.call(p, q[1]) - x.call(p, q[0]))
				w.basis = g[pa].basis * Basis(Rag.swing(d0, d1)) * l.basis
			elif b == 5:
				w.basis = w.basis * Basis(Vector3.RIGHT, 0.30 * smoothstep(0.0, 0.5, f / FPS))
			elif b in [14, 18, 22, 26]:   # bàn chân buông thõng
				w.basis = w.basis * Basis(Vector3.RIGHT, 0.7 * smoothstep(0.0, 0.4, f / FPS))
			g[b] = w
			var rel := g[pa].basis.inverse() * w.basis if pa >= 0 else w.basis
			an.rotation_track_insert_key(b + 1, f / FPS, rel.orthonormalized().get_rotation_quaternion())
		an.position_track_insert_key(pt, f / FPS, g[0].origin)
	return an


## Cơ chân nào buông lúc nào và đòn hất về đâu.
func _shove(name: String, r, i: Dictionary) -> Dictionary:
	var s := -1.0 if name.ends_with("2") else 1.0
	var a := "L" if s > 0.0 else "R"   # bên phía ngã tới (+x là trái)
	var b := "R" if s > 0.0 else "L"
	var all: Array = i.values()
	var fore := ["shL", "shR", "top", "low", "nk", "hd", "nose"].map(func(n): return i[n])
	var hind := ["hipL", "hipR", "rump", "belly", "tl", "t2", "t3", "tip"].map(func(n): return i[n])
	var trunk := fore + hind
	var hold := func(fa: float, fb: float, ba: float, bb: float, neck: float, k := 0.35):
		for q in [["f" + a, "sh" + a, fa], ["f" + b, "sh" + b, fb], ["b" + a, "hip" + a, ba], ["b" + b, "hip" + b, bb]]:
			r.muscle(i[q[1]], i[q[0] + "2"], k, q[2])
			r.muscle(i[q[1]], i[q[0] + "1"], k, q[2])
			r.muscle(i.rump if q[0][0] == "f" else i.top, i[q[0] + "2"], k * 0.25, q[2])
		r.muscle(i.hd, i.top, 0.25, neck)
		r.muscle(i.hd, i.low, 0.25, neck)
	var ev := {}
	match name.rstrip("234"):
		"side":   # trúng bên hông: loạng choạng một bước rồi đổ
			hold.call(0.16, 0.34, 0.08, 0.30, 0.34)
			r.shove(trunk, Vector3(1.5 * s, 0.5, 0), Vector3(0, 0.8 * s, -3.6 * s), r.x[i.low])
			r.shove([i["f" + a + "2"], i["b" + a + "2"], i["f" + a + "1"], i["b" + a + "1"]], Vector3(-1.6 * s, 0.2, 0))
		"roll":   # đòn mạnh: lăn qua lưng
			hold.call(0.0, 0.05, 0.0, 0.05, 0.10)
			r.shove(all, Vector3(1.9 * s, 1.5, 0), Vector3(0, 0, -5.6 * s), r.x[i.belly].lerp(r.x[i.low], 0.5))
		"drop":   # đứt hơi: bốn chân xoạc ra, bụng đập đất, đầu gục sau cùng
			hold.call(0.10, 0.02, 0.06, 0.14, 0.55)
			for q in ["fL", "bL"]:
				r.shove([i[q + "1"], i[q + "2"]], Vector3(1.1, 0, 0.7 if q[0] == "f" else -0.8))
			for q in ["fR", "bR"]:
				r.shove([i[q + "1"], i[q + "2"]], Vector3(-1.1, 0, 0.7 if q[0] == "f" else -0.8))
			ev[0.45] = func(): r.shove([i.hd, i.nose, i.top], Vector3(0.8 * s, 0, 0.2))
		"rear":   # trúng mặt: chồm dựng lên rồi đổ nghiêng ra sau
			hold.call(0.0, 0.0, 0.42, 0.30, 0.20)
			r.shove(fore, Vector3(0.7 * s, 3.2, -1.6))
			r.shove([i["f" + a + "2"], i["f" + b + "2"]], Vector3(0, 2.6, 0.6))
			ev[0.26] = func(): r.shove(fore, Vector3(2.8 * s, 0, -0.5))
			ev[0.50] = func(): r.shove(fore + [i.rump], Vector3(1.6 * s, 0, 0.4))
		"dive":   # đang phi thì sụm hai chân trước: cắm đầu, lộn qua vai
			hold.call(0.0, 0.0, 0.10, 0.16, 0.05)
			r.shove(all, Vector3(0.25 * s, 0.4, 2.7))
			r.shove(hind, Vector3(0.6 * s, 1.7, 0.6))
			r.shove(fore, Vector3(0, -0.9, -0.3))
			r.grip = 0.30
		"skid":   # đang chạy trúng tên: khuỵu một bên, trượt dài trên vai
			hold.call(0.02, 0.20, 0.10, 0.28, 0.40)
			r.shove(all, Vector3(0.35 * s, 0.0, 2.5))
			r.shove(fore, Vector3(0.7 * s, -0.2, 0))
			r.grip = 0.14
		"curl":   # cháy: xoay vòng, quỵ xuống, co chân lại
			hold.call(0.40, 0.26, 0.30, 0.20, 0.10)
			r.shove(trunk, Vector3(0.6 * s, 0.3, 0), Vector3(0, 3.4 * s, 0), r.x[i.belly])
			for q in ["f", "b"]:
				for e in ["L", "R"]:
					r.muscles.append([i[q + e + "2"], i.low if q == "f" else i.belly, 0.20, 0.018, 1.2])
			r.muscles.append([i.nose, i.belly, 0.34, 0.008, 1.2])
		"plank":   # điện giật: bốn chân duỗi cứng, đổ nghiêng như khúc gỗ, co giật vài cái
			hold.call(1.1, 1.1, 1.1, 1.1, 1.1, 0.9)
			for q in ["fL", "fR", "bL", "bR"]:   # cứng cả bốn khớp háng, vai
				for e in ["0", "1", "2"]:
					for n in ["top", "low", "rump", "belly", "shL", "shR", "hipL", "hipR"]:
						r.muscle(i[q + e], i[n], 0.35, 0.62)
			r.shove(trunk, Vector3(1.3 * s, 0.7, 0), Vector3(0, 0, -3.4 * s), r.x[i.low])
			r.shove([i["f" + a + "2"], i["b" + a + "2"]], Vector3(-0.8 * s, 0.0, 0))
			for t in [0.62, 0.78, 0.92]:
				ev[t] = func(): r.shove([i["f" + b + "2"], i["b" + b + "2"], i.nose], Vector3(0, 1.1, 0.5 * s))
		"blast":   # nổ: hất bổng về +x, mỗi kiểu xoay quanh một trục
			hold.call(0.0, 0.0, 0.0, 0.0, 0.0)
			var w: Vector3 = {"blast": Vector3(1.5, 1.0, -6.5), "blast2": Vector3(-3.0, 3.5, -3.0), "blast3": Vector3(5.5, -1.0, -2.0), "blast4": Vector3(0.5, -4.5, -9.0)}[name]
			r.shove(all, Vector3(2.0, 3.0 if name != "blast4" else 3.6, 0.2), w, r.x[i.belly].lerp(r.x[i.low], 0.5))
	return ev
