extends SceneTree
## Đúc mọi động tác của dơi (scripts/view/bat.gd) vào models/cast/bat_moves.res:
##   godot --headless --path . --script res://tools/bake_bat.gd
## Các kiểu rơi tính bằng ragdoll.gd cộng sức cản không khí trên hai cánh, rơi từ độ cao Bat.HIGH xuống mặt đất y = 0.

const Bat = preload("res://scripts/view/bat.gd")
const Rag = preload("res://tools/ragdoll.gd")
const FPS := 30.0
const N := 29
const FALLS := ["spin", "spin2", "dart", "dart2", "fold", "fold2", "back", "back2", "glide", "glide2", "flutter", "flutter2", "curl", "curl2", "stiff", "stiff2",
	"blast", "blast2", "blast3", "blast4"]

var P: Array[Vector3] = []
var lib := AnimationLibrary.new()


func _initialize() -> void:
	for q in Bat.BONES:
		P.append(q[2])
	_anim("fly", 1.0, 24.0, _fly, true)
	_anim("hover", 1.0, 24.0, _hover, true)
	_anim("glide", 1.2, 15.0, _glide, true)
	_anim("bite", Bat.BITE_LEN, 60.0, _bite, false)
	for n in FALLS:
		lib.add_animation("die_" + n, _fall(n))
	print("BAT luu=", ResourceSaver.save(lib, Bat.MOVES, ResourceSaver.FLAG_COMPRESS), " so=", lib.get_animation_list_size())
	quit()


# ------------------------------------------------------------ dáng

## q: tên xương (không đuôi .l .r thì đặt cho cả hai bên, bên phải lấy đối xứng) → góc; "at" = dời cả con.
func _pose(q: Dictionary) -> Array:
	var g: Array[Transform3D] = []
	var rot: Array[Quaternion] = []
	for i in N:
		var n: String = Bat.BONES[i][0]
		var e: Vector3 = q.get(n, q.get(n.get_slice(".", 0), Vector3.ZERO))
		if n.ends_with(".r"):
			e = Vector3(e.x, -e.y, -e.z)
		rot.append(Quaternion.from_euler(e))
		var pa: int = Bat.BONES[i][1]
		g.append(Transform3D(Basis(rot[i]), P[0] + q.get("at", Vector3.ZERO)) if pa < 0 else g[pa] * Transform3D(Basis(rot[i]), P[i] - P[pa]))
	return [g[0].origin, rot, g]


func _anim(name: String, length: float, fps: float, fn: Callable, loop: bool) -> void:
	var an := Animation.new()
	an.length = length
	an.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	_tracks(an)
	for i in int(ceilf(length * fps)) + 1:
		var t := minf(i / fps, length)
		var r := _pose(fn.call(t))
		an.position_track_insert_key(0, t, r[0])
		for b in N:
			an.rotation_track_insert_key(b + 1, t, r[1][b])
	lib.add_animation(name, an)


func _tracks(an: Animation) -> void:
	an.track_set_path(an.add_track(Animation.TYPE_POSITION_3D), "Skeleton3D:hips")
	for b in N:
		an.track_set_path(an.add_track(Animation.TYPE_ROTATION_3D), "Skeleton3D:" + Bat.BONES[b][0])


## Một nhịp cánh. p = 0: cánh cao nhất; tới 0,5: đập xuống, cánh căng hết cỡ; 0,5 tới 1: gập cổ tay kéo cánh lên sát mình.
## amp: biên độ; mid: góc giữa; fold: độ gập lúc kéo lên.
func _stroke(p: float, amp: float, mid: float, fold: float) -> Dictionary:
	var c := cos(TAU * p)
	var s := sin(TAU * p)
	var f := pow(maxf(0.0, sin(TAU * (p - 0.47))), 1.3) * fold
	var late := sin(TAU * p - 0.55)   # đầu cánh trễ nhịp: đang đập xuống thì cong lên, đang kéo lên thì rủ xuống
	var later := sin(TAU * p - 1.0)
	return {
		"arm": Vector3(0.28 * s, 0.10 + 0.50 * f - 0.26 * s, mid + amp * c),
		"fore": Vector3(0.10 * s, -0.75 * f, -0.10 + 0.16 * late - 0.42 * f),
		"hand": Vector3(0.12 * s, 0.95 * f, 0.26 * late - 0.22 * f),
		"f3a": Vector3(0, 0.42 * f, 0.10 * later), "f3b": Vector3(0, 0.16 * f, 0.30 * later),
		"f4a": Vector3(0, 0.12 * f, 0.10 * later), "f4b": Vector3(0.24 * later, 0.0, 0.20 * later),
		"f5a": Vector3(0, -0.14 * f, 0.06 * later), "f5b": Vector3(0.32 * later, 0, 0.10 * later)}


func _fly(p: float) -> Dictionary:
	var q := _stroke(p, 0.72, 0.16, 1.0)
	var b := cos(TAU * (p - 0.10))
	var s := sin(TAU * (p - 0.10))
	q.at = Vector3(0, -0.050 * b, 0.012 * s)
	q.hips = Vector3(0.10 + 0.07 * s, 0, 0)
	q.chest = Vector3(0.05 * s, 0, 0)
	q.neck = Vector3(-0.10 - 0.06 * s, 0, 0)
	q.head = Vector3(0.02 - 0.05 * s, 0, 0)
	q.jaw = Vector3(0.10, 0, 0)
	q.ear = Vector3(-0.25 + 0.08 * b, 0, 0)
	q.leg = Vector3(0.10 + 0.14 * sin(TAU * p - 1.2), 0, 0)
	q.foot = Vector3(-0.10 + 0.20 * sin(TAU * p - 1.8), 0, 0)
	return q


## Chững một chỗ: dựng người lên, quạt cánh rộng ra phía trước, chân thòng xuống.
func _hover(p: float) -> Dictionary:
	var q := _stroke(p, 0.80, 0.12, 1.1)
	var b := cos(TAU * (p - 0.10))
	var s := sin(TAU * (p - 0.10))
	q.arm += Vector3(0.10, -0.16 * s, 0)
	q.at = Vector3(0, -0.045 * b, 0.025 * s)
	q.hips = Vector3(-0.55 + 0.09 * s, 0, 0)
	q.chest = Vector3(0.05 * s, 0, 0)
	q.neck = Vector3(0.28 - 0.06 * s, 0, 0)
	q.head = Vector3(0.24 - 0.05 * s, 0, 0)
	q.jaw = Vector3(0.22 + 0.10 * s, 0, 0)
	q.ear = Vector3(0.10 + 0.08 * b, 0, 0)
	q.leg = Vector3(-0.45 + 0.12 * sin(TAU * p - 1.2), 0, 0)
	q.foot = Vector3(-0.35 + 0.16 * sin(TAU * p - 1.8), 0, 0)
	return q


## Xoè cánh lượn, đầu cánh rung nhẹ.
func _glide(t: float) -> Dictionary:
	var a := TAU * t / 1.2
	return {"at": Vector3(0, 0.02 * sin(a), 0), "hips": Vector3(0.04, 0, 0), "neck": Vector3(-0.05, 0, 0), "head": Vector3(-0.02, 0.06 * sin(a), 0), "jaw": Vector3(0.08, 0, 0),
		"arm": Vector3(0.04, 0.02, 0.24 + 0.03 * sin(a)), "fore": Vector3(0, 0, -0.10), "hand": Vector3(0, 0, -0.05 + 0.03 * sin(a - 0.6)),
		"f3b": Vector3(0, 0.05, 0.14 + 0.05 * sin(a * 3.0)), "f4b": Vector3(0.10 + 0.07 * sin(a * 4.0), 0, 0.05), "f5b": Vector3(0.12 + 0.08 * sin(a * 4.0 - 1.0), 0, 0),
		"leg": Vector3(0.12, 0, 0), "foot": Vector3(-0.05, 0, 0), "ear": Vector3(-0.2, 0, 0)}


## Ngả ra sau giương cánh, bổ tới ngoạm đúng giây Beast.SNAP, quắp chân, rồi quạt một nhịp lùi về.
func _bite(t: float) -> Dictionary:
	var L: float = Bat.BITE_LEN
	var back := sin(clampf(t / 0.12, 0.0, 1.0) * PI)
	var up := smoothstep(0.04, 0.15, t) * (1.0 - smoothstep(0.24, L, t))
	var gape := smoothstep(0.0, 0.09, t) * (1.0 - smoothstep(0.125, 0.165, t))
	var tug := smoothstep(0.17, 0.22, t) * (1.0 - smoothstep(0.30, L, t)) * sin((t - 0.17) * 34.0)
	var p := lerpf(-0.10, 0.55, smoothstep(0.05, 0.20, t)) + 0.45 * smoothstep(0.24, L, t)
	var q := _hover(fposmod(p, 1.0))
	q.arm += Vector3(0, -0.20 * up, 0.25 * back)
	q.at += Vector3(0, 0.05 * back, 0)
	q.hips += Vector3(-0.35 * back + 0.35 * up, 0.12 * tug, 0)
	q.neck += Vector3(-0.35 * back + 0.10 * up, 0.25 * tug, 0)
	q.head += Vector3(-0.30 * back - 0.05 * up, 0.20 * tug, 0.35 * tug)
	q.jaw = Vector3(0.06 + 0.85 * gape, 0, 0)
	q.leg = Vector3(-0.45 - 0.95 * up, 0, 0)
	q.foot = Vector3(-0.35 - 0.45 * up, 0, 0)
	return q


# ------------------------------------------------------------ rơi

func _fall(name: String) -> Animation:
	var q0 := _fly(0.22)
	q0.at += Vector3(0, Bat.HIGH, 0)
	var g0: Array[Transform3D] = _pose(q0)[2]
	var r = Rag.new()
	r.gravity = 12.0
	r.grip = 0.55
	r.bounce = 0.22
	var i := {}
	var put := func(n: String, b: int, rest: Vector3, rad: float, m: float): i[n] = r.point(g0[b] * (rest - P[b]), rad, m)
	put.call("shL", 1, P[7], 0.030, 2.0)
	put.call("shR", 1, P[18], 0.030, 2.0)
	put.call("top", 1, Vector3(0, 0.080, 0.0), 0.050, 1.5)
	put.call("low", 1, Vector3(0, -0.085, 0.035), 0.032, 1.5)
	put.call("pv", 0, Vector3(0, -0.080, -0.135), 0.048, 1.5)
	put.call("hd", 3, Vector3(0, 0.098, 0.155), 0.054, 1.4)
	put.call("nose", 3, Vector3(0, 0.080, 0.240), 0.030, 0.4)
	for q in [["L", 0, 1.0], ["R", 11, -1.0]]:
		var X := func(p: Vector3) -> Vector3: return Vector3(p.x * q[2], p.y, p.z)
		var o: int = q[1]
		put.call("el" + q[0], 7 + o, P[8 + o], 0.034, 0.5)
		put.call("wr" + q[0], 8 + o, P[9 + o], 0.026, 0.4)
		put.call("k3" + q[0], 10 + o, P[11 + o], 0.024, 0.2)
		put.call("t3" + q[0], 11 + o, X.call(Bat.TIP3), 0.008, 0.15)
		put.call("t4" + q[0], 13 + o, X.call(Bat.TIP4), 0.018, 0.15)
		put.call("t5" + q[0], 15 + o, X.call(Bat.TIP5), 0.030, 0.15)
		put.call("an" + q[0], 16 + o, P[17 + o], 0.070, 0.3)
	var trunk := ["shL", "shR", "top", "low", "pv"].map(func(n): return i[n])
	r.block(trunk)
	for n in ["shL", "shR", "top", "low"]:
		r.stick(i[n], i.hd, 0.35)
		r.stick(i[n], i.hd, 0.8, 1, 0.80)
		r.stick(i[n], i.nose, 0.5, 1, 0.70)
	r.stick(i.hd, i.nose)
	for s in ["L", "R"]:
		var sh: int = i["sh" + s]
		var el: int = i["el" + s]
		var wr: int = i["wr" + s]
		r.stick(sh, el)
		r.stick(el, wr)
		r.stick(wr, i["k3" + s])
		r.stick(i["k3" + s], i["t3" + s])
		r.stick(wr, i["t3" + s], 0.6, 1, 0.80)
		r.stick(wr, i["t4" + s])
		r.stick(wr, i["t5" + s])
		r.stick(i.pv, i["an" + s])
		r.stick(i["an" + s], i.low, 0.4, 1, 0.75)
		# khuỷu, cổ tay gập được nhưng không gập đôi; màng giữ các ngón không xoè quá
		r.sticks.append([sh, wr, 0.13, 0.8, 1])
		r.sticks.append([el, i["t5" + s], 0.16, 0.6, 1])
		r.sticks.append([el, i["t3" + s], 0.26, 0.6, 1])
		r.stick(i["t3" + s], i["t4" + s], 0.8, 2, 1.05)
		r.stick(i["t4" + s], i["t5" + s], 0.8, 2, 1.05)
		r.stick(i["t3" + s], i["t4" + s], 0.5, 1, 0.45)
		r.stick(i["t4" + s], i["t5" + s], 0.5, 1, 0.45)
		r.stick(i["t5" + s], i["an" + s], 0.6, 2, 1.25)
		for n in ["el", "wr", "k3", "t3", "t4", "t5"]:   # cánh không chui vào mình
			r.sticks.append([i[n + s], i.low, 0.12 if n == "el" else 0.15, 0.6, 1])
			r.sticks.append([i[n + s], i.pv, 0.10, 0.6, 1])
			r.sticks.append([i[n + s], i.hd, 0.12, 0.6, 1])
	var air := {"L": 1.0, "R": 1.0}   # còn hứng gió bao nhiêu
	var ev := _shove(name, r, i, air)
	# màng cánh hứng gió: mỗi mảnh da bị hãm theo hướng vuông góc với nó
	for f in int(1.6 * 90.0):
		var t := (f + 0.5) / 90.0
		ev[t] = func():
			for s in ["L", "R"]:
				for tri in [["sh", "wr", "t5"], ["sh", "t5", "an"], ["wr", "t3", "t5"]]:
					var a: int = i[tri[0] + s]
					var b: int = i[tri[1] + s]
					var c: int = i[tri[2] + s]
					var n: Vector3 = (r.x[b] - r.x[a]).cross(r.x[c] - r.x[a])
					if n.length() < 1e-4:
						continue
					var area := n.length() * 0.5
					n = n.normalized()
					var v: Vector3 = (r.x[a] - r.old[a] + r.x[b] - r.old[b] + r.x[c] - r.old[c]) / 3.0 * 30.0 * r.SUB
					var k: float = 1.0 - exp(-absf(v.dot(n)) * area * 6.0 * air[s] / 90.0 * 15.0)
					for e in [a, b, c]:
						r.old[e] += n * v.dot(n) * k * minf(r.inv[e], 2.5) / (30.0 * r.SUB) * 0.4
	var fr: Array = r.run(2.0, ev)
	return _write(name, r, i, g0, fr)


func _write(name: String, r, i: Dictionary, g0: Array[Transform3D], fr: Array) -> Animation:
	var x := func(p, n: String) -> Vector3: return p[i[n]]
	var F := func(p) -> Basis: return Rag.frame(x.call(p, "shL") - x.call(p, "shR"), x.call(p, "top") - x.call(p, "low"))
	var F0: Basis = F.call(fr[0]).inverse()
	var limb := {3: "nose"}
	for q in [["L", 0], ["R", 11]]:
		limb[7 + q[1]] = "el" + q[0]
		limb[8 + q[1]] = "wr" + q[0]
		limb[9 + q[1]] = "t4" + q[0]
		limb[10 + q[1]] = "k3" + q[0]
		limb[11 + q[1]] = "t3" + q[0]
		limb[12 + q[1]] = "t4" + q[0]
		limb[14 + q[1]] = "t5" + q[0]
		limb[16 + q[1]] = "an" + q[0]
	limb[2] = "hd"
	var an := Animation.new()
	an.length = (fr.size() - 1) / FPS
	_tracks(an)
	var mid := func(p) -> Vector3: return (x.call(p, "shL") + x.call(p, "shR")) * 0.5
	var off: Vector3 = g0[0].origin - mid.call(fr[0])
	var land := 9.0
	for f in fr.size():
		var p: PackedVector3Array = fr[f]
		for e in p.size():
			if p[e].y <= r.rad[e] + 0.01:
				land = minf(land, f / FPS)
		var g: Array[Transform3D] = []
		var tb: Basis = F.call(p) * F0
		for b in N:
			var pa: int = Bat.BONES[b][1]
			var l := g0[pa].affine_inverse() * g0[b] if pa >= 0 else g0[b]
			var w := g[pa] * l if pa >= 0 else l
			if b == 0:
				w = Transform3D(tb * g0[0].basis, mid.call(p) + tb * off)
			elif limb.has(b):
				var d0: Vector3 = g0[pa].basis.inverse() * (x.call(fr[0], limb[b]) - g0[b].origin)
				var d1: Vector3 = g[pa].basis.inverse() * (x.call(p, limb[b]) - w.origin)
				w.basis = g[pa].basis * Basis(Rag.swing(d0, d1)) * l.basis
			elif b == 4:
				w.basis = w.basis * Basis(Vector3.RIGHT, 0.35 * smoothstep(0.0, 0.3, f / FPS))
			g.append(w)
			var rel := g[pa].basis.inverse() * w.basis if pa >= 0 else w.basis
			an.rotation_track_insert_key(b + 1, f / FPS, rel.orthonormalized().get_rotation_quaternion())
		an.position_track_insert_key(0, f / FPS, g[0].origin - Vector3(0, Bat.HIGH, 0))
	an.set_meta("land", land)
	var body := 9.0
	for f in fr.size():
		if x.call(fr[f], "low").y < 0.12 or x.call(fr[f], "top").y < 0.12:
			body = f / FPS
			break
	print("  %s cham=%.2f than=%.2f cuoi: low=%.2f top=%.2f xa=%.2f" % [name, land, body, x.call(fr[-1], "low").y, x.call(fr[-1], "top").y, Vector2(fr[-1][0].x, fr[-1][0].z).length()])
	return an


func _shove(name: String, r, i: Dictionary, air: Dictionary) -> Dictionary:
	var s := -1.0 if name.ends_with("2") and not name.begins_with("blast") else 1.0
	var a := "L" if s > 0.0 else "R"   # cánh bị thương
	var b := "R" if s > 0.0 else "L"
	var all: Array = i.values()
	var c: Vector3 = r.x[i.low].lerp(r.x[i.top], 0.5)
	var wing := func(e: String) -> Array: return ["el", "wr", "k3", "t3", "t4", "t5"].map(func(n): return i[n + e])
	var tips := func(e: String) -> Array: return ["wr", "k3", "t3", "t4", "t5"].map(func(n): return i[n + e])
	# giữ một cánh xoè tới giây `until`
	var hold := func(e: String, k: float, until: float):
		for n in ["wr", "t3", "t5"]:
			r.muscle(i["sh" + e], i[n + e], k, until)
			r.muscle(i.low, i[n + e], k * 0.6, until)
			r.muscle(i.top, i[n + e], k * 0.6, until)
	var tuck := func(e: String, k: float, until: float):   # co cánh ôm vào mình
		r.muscles.append([i["wr" + e], i.low, 0.17, k, until])
		r.muscles.append([i["t3" + e], i.pv, 0.20, k, until])
		r.muscles.append([i["t5" + e], i.pv, 0.14, k, until])
	var drift := Vector3(0, 0, 0.7)   # đà bay còn lại
	var ev := {}
	match name.trim_suffix("2") if not name.begins_with("blast") else "blast":
		"spin":   # rách một cánh: cánh kia còn xoè nên cả con xoáy tít như chong chóng
			air[a] = 0.05
			hold.call(b, 0.30, 0.95)
			tuck.call(a, 0.02, 0.5)
			r.shove(all, drift + Vector3(0.5 * s, 0.2, 0), Vector3(0.8, 9.0 * s, -1.5 * s), c)
		"dart":   # trúng tim: khép cánh, cắm đầu lao xuống, đập đất rồi lật
			air.L = 0.25
			air.R = 0.25
			tuck.call("L", 0.10, 0.55)
			tuck.call("R", 0.10, 0.55)
			r.shove(all, drift + Vector3(0.3 * s, -0.4, 0.3), Vector3(4.4, 0.6 * s, 0.4 * s), c)
		"fold":   # đứt hơi giữa chừng: thân rơi, hai cánh bị gió thốc ngược lên
			air.L = 0.9
			air.R = 0.6
			r.shove(all, drift * 0.6 + Vector3(0.4 * s, 0.3, 0), Vector3(0.5, 0, 1.6 * s), c)
		"back":   # trúng trước ngực: bật ngửa, rơi lưng xuống đất
			air.L = 0.6
			air.R = 0.6
			r.shove(all, Vector3(0.3 * s, 1.2, -1.5), Vector3(-5.6, 0, 0.8 * s), c)
			r.shove(tips.call("L") + tips.call("R"), Vector3(0, 0.5, 1.6))
		"glide":   # gượng lượn: một cánh sụp dần, chao xuống rồi trượt dài trên đất
			hold.call(b, 0.45, 0.85)
			hold.call(a, 0.35, 0.28)
			air[a] = 0.8
			r.grip = 0.22
			r.shove(all, Vector3(0.7 * s, 0.1, 2.0), Vector3(1.3, 1.0 * s, -0.6 * s), c)
			ev[0.28] = func(): air[a] = 0.15
		"flutter":  # còn vùng vẫy: quạt loạn vài cái, mỗi cái một yếu, rồi rơi xoay
			air[a] = 0.7
			hold.call(b, 0.12, 0.6)
			r.shove(all, drift + Vector3(0, 0.6, 0), Vector3(0, 2.5 * s, -1.0 * s), c)
			for q in [[0.06, -5.5, a], [0.16, 6.0, b], [0.24, 5.5, a], [0.32, -6.0, b], [0.40, -4.5, a], [0.48, 4.5, b], [0.56, 3.5, a], [0.66, -3.0, b], [1.05, 1.6, b], [1.22, 1.1, b]]:
				ev[q[0]] = func(): r.shove(tips.call(q[2]), Vector3(0, q[1], 0))
		"curl":   # cháy: hai cánh quấn lấy mình, vừa rơi vừa quay, nằm co quắp
			air.L = 0.4
			air.R = 0.3
			tuck.call("L", 0.05, 1.7)
			tuck.call("R", 0.05, 1.7)
			r.muscles.append([i.nose, i.low, 0.15, 0.03, 1.7])
			r.shove(all, drift * 0.5 + Vector3(0.2 * s, 0.5, 0), Vector3(1.0, 5.0 * s, 2.0 * s), c)
			r.grip = 0.8
		"stiff":  # điện giật: cánh xoè cứng đơ, rơi lật như tấm ván, nằm giật vài cái
			air.L = 0.35
			air.R = 0.35
			hold.call("L", 0.9, 1.0)
			hold.call("R", 0.9, 1.0)
			r.shove(all, drift * 0.3 + Vector3(0.2 * s, 0.4, 0), Vector3(-1.2, 0.5, 2.6 * s), c)
			for t in [0.95, 1.10, 1.24, 1.36]:
				ev[t] = func():
					r.shove(tips.call("L"), Vector3(0, 1.5 * (1.7 - t), 0.4))
					r.shove(tips.call("R"), Vector3(0, 1.8 * (1.6 - t), -0.4))
		"blast":   # nổ: hất về +x, lộn vòng, cánh quấn loạn
			air.L = 0.25
			air.R = 0.25
			var w: Vector3 = {"blast": Vector3(1.5, 1.0, -9.0), "blast2": Vector3(-5.0, 6.0, -4.0), "blast3": Vector3(8.0, -2.0, -3.0), "blast4": Vector3(1.0, -8.0, -7.0)}[name]
			r.shove(all, Vector3(2.4, 1.9, 0.2), w, c)
	return ev
