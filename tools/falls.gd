extends RefCounted
## Các kiểu ngã của người, tính bằng ragdoll.gd rồi ghi thành động tác. bake_cast.gd gọi lúc đúc rig.

const Rag = preload("res://tools/ragdoll.gd")
const FPS := 30.0
## Trước mặt là +z. Tên → ngã về đâu: "back" ngửa ra sau, "front" chúi tới trước, "side" sang bên (dùng cho cả hai).
const NAMES := ["fall_back", "fall_back2", "fall_twist", "fall_twist2", "fall_knees", "fall_knees2", "fall_front", "fall_front2",
	"fall_drop", "fall_drop2", "fall_plank", "fall_curl", "fall_thrown", "fall_thrown2", "fall_apart", "fall_apart2",
	"fall_blast", "fall_blast2", "fall_blast3", "fall_blast4",
	"fall_stagger", "fall_stagger2", "fall_timber", "fall_timber2", "fall_sit", "fall_sit2", "fall_hop", "fall_hop2"]
## Khớp → xương lấy gốc làm vị trí.
const J := {"hipL": 15, "hipR": 19, "shL": 4, "shR": 9, "sp": 3, "nk": 14, "elL": 5, "wrL": 6, "elR": 10, "wrR": 11,
	"knL": 16, "anL": 17, "toL": 18, "knR": 20, "anR": 21, "toR": 22}
## Xương → [khớp gốc, khớp ngọn] để tính hướng.
const LIMB := [[4, "shL", "elL"], [5, "elL", "wrL"], [9, "shR", "elR"], [10, "elR", "wrR"], [14, "nk", "hd"],
	[15, "hipL", "knL"], [16, "knL", "anL"], [17, "anL", "toL"], [19, "hipR", "knR"], [20, "knR", "anR"], [21, "anR", "toR"]]

var id := {}
var r


func _body(g: Array, loose: bool) -> void:
	r = Rag.new()
	id = {}
	var fat := {"hipL": [0.15, 3.0], "hipR": [0.15, 3.0], "shL": [0.14, 2.2], "shR": [0.14, 2.2], "sp": [0.17, 3.0], "nk": [0.12, 1.5], "elL": [0.08, 0.7], "elR": [0.08, 0.7],
		"wrL": [0.08, 0.7], "wrR": [0.08, 0.7], "knL": [0.09, 1.2], "knR": [0.09, 1.2], "anL": [0.08, 0.8], "anR": [0.08, 0.8], "toL": [0.02, 0.4], "toR": [0.02, 0.4]}
	for n in J:
		id[n] = r.point(g[J[n]].origin, fat[n][0], fat[n][1])
	id.hd = r.point(g[14].origin + g[14].basis.y.normalized() * 0.27, 0.25, 1.6)
	var i := id
	# gốc riêng của đầu và tay chân, trùng với khớp trên thân cho tới khi rã ra
	for n in ["nk", "shL", "shR", "hipL", "hipR"]:
		id["_" + n] = id[n]
		if loose:
			id["_" + n] = r.point(g[J[n]].origin, 0.07, 0.7)
			r.stick(id["_" + n], id[n])
	r.block([i.shL, i.shR, i.sp, i.nk])
	r.block([i.hipL, i.hipR, i.sp])
	for a in [i.shL, i.shR]:   # lưng gập, vặn được một chút
		for b in [i.hipL, i.hipR]:
			r.stick(a, b, 0.10)
			r.stick(a, b, 0.7, 1, 0.80)
	r.stick(i._nk, i.hd)
	for a in [i.shL, i.shR]:
		r.stick(a, i.hd, 0.10)
		r.stick(a, i.hd, 0.8, 1, 0.74)
	for s in ["L", "R"]:
		r.stick(i["_sh" + s], i["el" + s])
		r.stick(i["el" + s], i["wr" + s])
		r.stick(i["_hip" + s], i["kn" + s])
		r.stick(i["kn" + s], i["an" + s])
		r.stick(i["an" + s], i["to" + s])
		r.stick(i["kn" + s], i["to" + s], 0.25)
		r.stick(i["kn" + s], i["to" + s], 0.8, 1, 0.85)
		_least(i["hip" + s], i["an" + s], 0.34)
		_least(i["sh" + s], i["wr" + s], 0.24)
		_least(i["el" + s], i.sp, 0.27)
		_least(i["wr" + s], i.sp, 0.28)
		_least(i["wr" + s], i["hip" + s], 0.24)
		_least(i["kn" + s], i.sp, 0.40)
		r.hinges.append([i["hip" + s], i["kn" + s], i["an" + s], 1.0])
		r.hinges.append([i["sh" + s], i["el" + s], i["wr" + s], -1.0])
	_least(i.knL, i.knR, 0.20)
	_least(i.anL, i.anR, 0.18)
	_least(i.wrL, i.hd, 0.34)
	_least(i.wrR, i.hd, 0.34)
	r.forward = func() -> Vector3: return (r.x[i.hipL] - r.x[i.hipR]).cross(r.x[i.nk] - (r.x[i.hipL] + r.x[i.hipR]) * 0.5).normalized()


func _least(a: int, b: int, l: float) -> void:
	r.sticks.append([a, b, l, 0.8, 1])


## legL, legR, neck, arms: giây buông cơ. Chân nào buông trước thì khuỵu trước.
func _hold(leg_l: float, leg_r: float, neck: float, arms: float) -> void:
	var i := id
	for q in [["L", leg_l], ["R", leg_r]]:
		r.muscle(i["hip" + q[0]], i["an" + q[0]], 0.5, q[1])
		r.muscle(i.nk, i["an" + q[0]], 0.05, q[1])
		r.muscle(i["sh" + q[0]], i["wr" + q[0]], 0.12, arms)
		r.muscle(i["wr" + q[0]], i.sp, 0.06, arms)
	r.muscle(i.hd, i.sp, 0.3, neck)
	r.muscle(i.nk, i.hipL, 0.3, neck)
	r.muscle(i.nk, i.hipR, 0.3, neck)


## Không cho gập đôi người: cổ luôn cách gối ít nhất chừng này so với lúc đứng.
func _open(k: float) -> void:
	for n in ["knL", "knR"]:
		_least(id.nk, id[n], r.x[id.nk].distance_to(r.x[id[n]]) * k)


func _all(names: Array) -> Array:
	return names.map(func(n): return id[n])


func _script(name: String) -> Dictionary:
	var i := id
	var top := _all(["shL", "shR", "nk", "hd", "sp", "elL", "elR", "wrL", "wrR"])
	var all: Array = id.values()
	var s := -1.0 if name.ends_with("2") else 1.0
	var a := "L" if s > 0.0 else "R"
	var b := "R" if s > 0.0 else "L"
	var ev := {}
	match name.trim_suffix("2"):
		"fall_back":   # trúng ngực: thân bật ra sau, một chân hụt
			_hold(0.10 if s > 0.0 else 0.26, 0.26 if s > 0.0 else 0.10, 0.30, 0.12)
			r.shove(top, Vector3(0.5 * s, 0.5, -2.6))
			r.shove([i.hd], Vector3(0, 0, -0.8))
			r.shove(_all(["wrL", "wrR"]), Vector3(0, 1.8, 2.2))
		"fall_twist":   # trúng chém: xoay người rồi đổ sang bên
			_hold(0.16 if s > 0.0 else 0.34, 0.34 if s > 0.0 else 0.16, 0.42, 0.10)
			r.shove(top, Vector3(-1.5 * s, 0.3, -0.9), Vector3(0, 6.0 * s, 0), r.x[i.sp])
			r.shove(_all(["wr" + a]), Vector3(-1.2 * s, 2.4, 0.8))
		"fall_knees":   # khuỵu gối, quỳ một nhịp rồi đổ tới
			_hold(0.02, 0.06, 0.62, 0.45)
			r.shove(_all(["knL", "knR"]), Vector3(0, 0, 1.6))
			ev[0.42] = func(): r.shove(top, Vector3(0.9 * s, 0.0, 1.5), Vector3(0, 0, 0))
		"fall_front":   # bị đánh từ sau lưng: chúi nhủi, tay quờ ra trước
			_hold(0.18 if s > 0.0 else 0.08, 0.08 if s > 0.0 else 0.18, 0.24, 0.10)
			r.shove(top, Vector3(0.4 * s, 0.4, 3.0))
			r.shove(_all(["wrL", "wrR"]), Vector3(0, 2.6, 1.6))
			r.shove([i["an" + a]], Vector3(0, 0.8, -1.0))
		"fall_drop":   # đứt hơi: sụm thẳng xuống rồi lăn sang bên
			_hold(0.0, 0.0, 0.12, 0.0)
			r.shove(top, Vector3(0.7 * s, 0, -0.25))
			r.shove(_all(["kn" + a]), Vector3(0.9 * s, 0, 1.4))
			r.shove(_all(["kn" + b]), Vector3(-0.3 * s, 0, 1.0))
		"fall_plank":   # điện giật, choáng: người cứng đờ đổ như khúc gỗ, chạm đất mới mềm
			_hold(0.85, 0.85, 0.95, 0.80)
			for q in r.muscles:
				q[3] = minf(q[3] * 3.0, 0.9)
			r.shove(top, Vector3(0.5, 0, -1.9))
			r.shove(_all(["wrL", "wrR"]), Vector3(0, 1.0, 0))
		"fall_curl":   # cháy: gập bụng, quỵ xuống, co quắp
			_hold(0.30, 0.22, 0.10, 0.9)
			r.shove(top, Vector3(0.5, 0, 1.0))
			ev[0.45] = func(): r.shove(top, Vector3(1.3, 0, -0.2))
			for q in ["L", "R"]:
				r.muscles.append([i["kn" + q], i.sp, 0.72, 0.012, 1.15])
				r.muscles.append([i["wr" + q], i.sp, 0.34, 0.020, 1.15])
			r.grip = 0.8
		"fall_thrown":   # đòn nặng: cả hai chân rời đất, rơi lưng xuống
			_hold(0.0, 0.0, 0.10, 0.0)
			r.shove(all, Vector3(0.3 * s, 3.1, -2.2))
			r.shove(top, Vector3(0, 0.4, -1.5), Vector3(0, 2.0 * s, 0), r.x[i.sp])
			r.shove(_all(["wrL", "wrR", "anL", "anR"]), Vector3(0, 0.8, 1.6))
		"fall_apart":   # bộ xương: khuỵu xuống, chạm đất thì rã từng khúc
			_hold(0.05, 0.05, 0.2, 0.1)
			r.shove(top, Vector3(0.3 * s, 0.2, -0.9))
			r.bounce = 0.35
			r.grip = 0.25
			ev[0.16] = func(): _break(["_nk", "hd"], Vector3(1.6 * s, 4.6, 2.4))
			ev[0.24] = func(): _break(["_sh" + a, "el" + a, "wr" + a], Vector3(3.4 * s, 3.0, 1.0))
			ev[0.30] = func(): _break(["_hip" + b, "kn" + b, "an" + b, "to" + b], Vector3(-2.6 * s, 2.4, 2.6))
			ev[0.34] = func(): _break(["_sh" + b, "el" + b, "wr" + b], Vector3(-3.2 * s, 2.2, -1.4))
			ev[0.38] = func(): _break(["_hip" + a, "kn" + a, "an" + a, "to" + a], Vector3(2.4 * s, 1.8, 1.8))
		"fall_stagger":   # loạng choạng lùi hai bước, tay quờ giữ thăng bằng, rồi ngửa ra
			_hold(0.78, 0.70, 0.95, 0.60)
			r.grip = 0.75
			r.shove(top, Vector3(0.4 * s, 0.1, -1.5))
			r.shove(_all(["wrL", "wrR"]), Vector3(0, 2.4, 1.2))
			ev[0.06] = func(): r.shove(_all(["an" + a, "to" + a, "kn" + a]), Vector3(0, 1.5, -3.4))
			ev[0.34] = func():
				r.shove(top, Vector3(-0.5 * s, 0, -0.7))
				r.shove(_all(["an" + b, "to" + b, "kn" + b]), Vector3(0, 1.5, -3.6))
				r.shove(_all(["wr" + a]), Vector3(0.8 * s, 2.2, 0.6))
			ev[0.66] = func(): r.shove(top, Vector3(0.3 * s, 0, -1.6))
		"fall_timber":   # to xác: khựng lại, chao một cái rồi đổ như cây sang bên và ra trước
			_hold(0.95, 0.80, 1.05, 0.55)
			for q in r.muscles:
				q[3] = minf(q[3] * 2.4, 0.85)
			r.grip = 0.9
			r.shove(top, Vector3(-0.8 * s, 0, -0.4))
			ev[0.26] = func(): r.shove(top, Vector3(2.4 * s, 0, 1.5))
		"fall_sit":   # hai chân nhũn, ngồi phịch xuống, gục gặc rồi ngả ra
			_hold(0.0, 0.0, 0.80, 0.70)
			_open(0.80)
			r.shove(top, Vector3(0, 0, -0.9))
			r.shove(_all(["knL", "knR"]), Vector3(0, 0.6, 2.2))
			r.shove(_all(["anL", "anR", "toL", "toR"]), Vector3(0, 0.2, 2.6))
			ev[0.30] = func(): r.shove(_all(["anL", "anR"]), Vector3(0, 0.6, 2.4))
			ev[0.72] = func(): r.shove(top, Vector3(1.5 * s, 0, -2.2))
		"fall_hop":   # trùm bị nổ: chỉ nhấc khỏi đất một chút, rơi mông xuống rồi lăn nghiêng
			_hold(0.04, 0.04, 0.45, 0.10)
			_open(0.72)
			r.shove(all, Vector3(0.4 * s, 2.4, -1.9))
			r.shove(top, Vector3(0.6 * s, 0.2, -0.5), Vector3(0, 1.8 * s, 0), r.x[i.sp])
			r.shove(_all(["wrL", "wrR"]), Vector3(0, 2.2, 1.6))
			ev[0.40] = func(): r.shove(_all(["anL", "anR"]), Vector3(-0.8 * s, 1.2, 2.8))
		"fall_blast":   # nổ trước mặt: bay ngửa ra sau, lộn nửa vòng
			_hold(0.0, 0.0, 0.05, 0.0)
			r.shove(all, Vector3(0.5 * s, 4.3, -4.4), Vector3(-2.6, 1.5 * s, 0), r.x[i.sp] * 0.8)
			r.shove(_all(["wrL", "wrR"]), Vector3(0, 1.5, 2.5))
		"fall_blast3":  # nổ sau lưng: hất tới trước, lộn nhào
			_hold(0.0, 0.0, 0.05, 0.0)
			r.shove(all, Vector3(-0.4, 4.6, 4.2), Vector3(5.0, 0.0, 0.8), r.x[i.sp] * 0.8)
			r.shove(_all(["anL", "wrR"]), Vector3(1.2, 1.0, -1.5))
		"fall_blast4":  # nổ sát chân: bay xoay ngang
			_hold(0.0, 0.0, 0.05, 0.0)
			r.shove(all, Vector3(0.6, 4.8, -3.6), Vector3(-1.5, 2.0, 5.0), r.x[i.sp] * 0.8)
	return ev


## Tháo khớp: bỏ thanh nối của những cặp này cùng mọi ràng buộc giữa mảnh rời và phần còn lại, rồi hất mảnh đi.
func _break(part: Array, v: Vector3) -> void:
	var p := _all(part)
	var keep := func(q) -> bool: return p.has(q[0]) == p.has(q[1])
	r.sticks = r.sticks.filter(keep)
	r.muscles = r.muscles.filter(keep)
	r.hinges = r.hinges.filter(func(q): return p.has(q[0]) == p.has(q[1]) and p.has(q[1]) == p.has(q[2]))
	r.shove(p, v)


## start: thế đứng lúc trúng đòn (vị trí từng xương theo toạ độ người, đủ 23 xương). Trả về động tác.
func make(name: String, skel: Skeleton3D, start: Array[Transform3D], bones: int) -> Animation:
	var loose := name.begins_with("fall_apart")
	_body(start, loose)
	var ev := _script(name)
	var frames: Array = r.run(2.0, ev)
	var i := id
	var at := func(p, n: String) -> Vector3: return p[i[n]]
	var hip_f := func(p) -> Basis: return Rag.frame(at.call(p, "hipL") - at.call(p, "hipR"), at.call(p, "sp") - (at.call(p, "hipL") + at.call(p, "hipR")) * 0.5)
	var top_f := func(p) -> Basis: return Rag.frame(at.call(p, "shL") - at.call(p, "shR"), at.call(p, "nk") - at.call(p, "sp"))
	var p0: PackedVector3Array = frames[0]
	var h0: Basis = hip_f.call(p0).inverse()
	var t0: Basis = top_f.call(p0).inverse()
	var limb := {}
	for q in LIMB:
		limb[q[0]] = q
	var rest: Array[Transform3D] = []   # thế lúc đầu, so với xương cha
	for b in bones:
		var pa := skel.get_bone_parent(b)
		rest.append(start[pa].affine_inverse() * start[b] if pa >= 0 else start[b])
	var an := Animation.new()
	an.length = (frames.size() - 1) / FPS
	an.set_meta("thud", Rag.thud(frames, id.sp))
	var rot := {}
	var pos := {}
	for b in range(1, bones):
		rot[b] = an.add_track(Animation.TYPE_ROTATION_3D)
		an.track_set_path(rot[b], "Rig/Skeleton3D:" + skel.get_bone_name(b))
		if b == 1 or (loose and limb.has(b)):
			pos[b] = an.add_track(Animation.TYPE_POSITION_3D)
			an.track_set_path(pos[b], "Rig/Skeleton3D:" + skel.get_bone_name(b))
	for f in frames.size():
		var p: PackedVector3Array = frames[f]
		var g: Array[Transform3D] = []
		var mid: Vector3 = (at.call(p, "hipL") + at.call(p, "hipR")) * 0.5
		var mid0: Vector3 = (at.call(p0, "hipL") + at.call(p0, "hipR")) * 0.5
		var hb: Basis = hip_f.call(p) * h0
		var tb: Basis = top_f.call(p) * t0
		for b in bones:
			var pa := skel.get_bone_parent(b)
			var x := g[pa] * rest[b] if pa >= 0 else rest[b]
			if b == 1:
				x = Transform3D(hb * start[1].basis, mid + hb * (start[1].origin - mid0))
			elif b == 2:
				x.basis = Basis(hb.get_rotation_quaternion().slerp(tb.get_rotation_quaternion(), 0.5)) * start[2].basis
			elif b == 3:
				x.basis = tb * start[3].basis
			elif limb.has(b):
				var q: Array = limb[b]
				var d0: Vector3 = start[pa].basis.inverse() * (at.call(p0, q[2]) - at.call(p0, q[1]))
				var d1: Vector3 = g[pa].basis.inverse() * (at.call(p, q[2]) - at.call(p, "_" + q[1] if id.has("_" + q[1]) else q[1]))
				x.basis = g[pa].basis * Basis(Rag.swing(d0, d1)) * rest[b].basis
				if loose:
					x.origin = at.call(p, "_" + q[1] if id.has("_" + q[1]) else q[1])
			elif b == 7 or b == 12:   # bàn tay buông: vũ khí ngả nằm ngang theo mặt đất
				var w: Vector3 = (x * rest[b + 1]).basis.y.normalized()
				var flat := Vector3(w.x, 0, w.z)
				if flat.length() > 0.02:
					var low := 1.0 - smoothstep(0.25, 0.95, x.origin.y)
					x.basis = Basis(Quaternion.IDENTITY.slerp(Rag.swing(w, flat), low)) * x.basis
			g.append(x)
		for b in rot:
			var l := g[skel.get_bone_parent(b)].affine_inverse() * g[b]
			an.rotation_track_insert_key(rot[b], f / FPS, l.basis.orthonormalized().get_rotation_quaternion())
			if pos.has(b):
				an.position_track_insert_key(pos[b], f / FPS, l.origin)
	return an
