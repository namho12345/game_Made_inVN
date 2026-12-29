extends SceneTree
## Đúc nhân vật: gộp thân KayKit + vũ khí + đồ Việt thành một lưới, màu lưu theo đỉnh, kèm lưới giảm chi tiết (LOD).
##   godot --headless --path . --script res://tools/bake_cast.gd
## Kết quả: models/cast/<tên>.res, models/cast/rig.scn

const Falls = preload("res://tools/falls.gd")
const Cast = preload("res://scripts/view/cast.gd")
const Kit = preload("res://scripts/view/mesh_kit.gd")
const DIR := "res://models/cast/"
const KEEP_BONES := 23   # các xương sau số này chỉ là tay nắm điều khiển, không gắn lưới

var _img := {}


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var knight = load("res://models/kaykit/Knight.glb").instantiate()
	var skel: Skeleton3D = knight.find_children("*", "Skeleton3D", true, false)[0]
	_measure(skel)
	var skin := _skin_of(skel)
	# Có thể ghi tên nhân vật sau dấu -- để chỉ đúc vài nhân vật
	var only := OS.get_cmdline_user_args()
	# "rig" đúc lại mọi động tác; "rig_them" chỉ thêm động tác chưa có, động tác cũ giữ nguyên từng khung
	if only.is_empty() or only.has("rig") or only.has("rig_them"):
		_save_rig(knight, skel, skin, only.has("rig_them"))
	for key in Cast.CAST:
		if not only.is_empty() and not only.has(key):
			continue
		var spec: Dictionary = Cast.CAST[key]
		if spec.has("more"):   # tướng: ba bộ đồ theo cấp
			for t in [1, 2, 3]:
				_bake(key if t == 1 else "%s_%d" % [key, t], spec, skel, skin, Cast.suit(spec, t))
		else:
			_bake(key, spec, skel, skin, spec.gear)
	quit()


func _skin_of(skel: Skeleton3D) -> Skin:
	var s := Skin.new()
	for i in skel.get_bone_count():
		s.add_bind(i, _new[i].affine_inverse())
	return s


func _save_rig(knight: Node, skel: Skeleton3D, skin: Skin, keep := false) -> void:
	var old: AnimationPlayer = load(DIR + "rig.scn").instantiate().get_node("Anim") if keep else null
	var root := Node3D.new()
	root.name = "Actor"
	var rig := Node3D.new()
	rig.name = "Rig"
	rig.transform = skel.get_parent().transform
	root.add_child(rig)
	var sk := Skeleton3D.new()
	sk.name = "Skeleton3D"
	sk.transform = skel.transform
	for i in skel.get_bone_count():
		sk.add_bone(skel.get_bone_name(i))
	for i in skel.get_bone_count():
		sk.set_bone_parent(i, skel.get_bone_parent(i))
		sk.set_bone_rest(i, _rest[i])
	sk.reset_bone_poses()
	rig.add_child(sk)
	var mi := MeshInstance3D.new()
	mi.name = "Body"
	mi.skin = skin
	mi.skeleton = NodePath("..")
	sk.add_child(mi)
	var lib := AnimationLibrary.new()
	var minion = load("res://models/kaykit/Skeleton_Minion.glb").instantiate()
	var a1: AnimationPlayer = knight.find_children("*", "AnimationPlayer", true, false)[0]
	var a2: AnimationPlayer = minion.find_children("*", "AnimationPlayer", true, false)[0]
	for n in Cast.ANIMS:
		if keep and old.has_animation(n):
			lib.add_animation(n, old.get_animation(n).duplicate(true))
			continue
		var src: String = Cast.ANIMS[n][0]
		var an: Animation = (a1 if a1.has_animation(src) else a2).get_animation(src).duplicate(true)
		for t in range(an.get_track_count() - 1, -1, -1):
			var b := skel.find_bone(String(an.track_get_path(t).get_concatenated_subnames()))
			if b < 0 or b >= KEEP_BONES or an.track_get_type(t) == Animation.TYPE_SCALE_3D:
				an.remove_track(t)
		if Cast.ANIMS[n].size() > 2:
			_trim(an, Cast.ANIMS[n][2])
		_probe = _bones if n in ["death_s", "rise"] else _man
		_refit(an, skel)
		an.loop_mode = Animation.LOOP_LINEAR if Cast.ANIMS[n][1] else Animation.LOOP_NONE
		lib.add_animation(n, an)
	# các kiểu ngã tính bằng vật lý, bắt đầu từ thế đứng "idle"
	var start: Array[Transform3D] = []
	var idle := lib.get_animation("idle")
	for b in KEEP_BONES:
		var l := sk.get_bone_rest(b)
		for t in idle.get_track_count():
			if String(idle.track_get_path(t).get_concatenated_subnames()) == sk.get_bone_name(b):
				if idle.track_get_type(t) == Animation.TYPE_ROTATION_3D:
					l.basis = Basis(idle.rotation_track_interpolate(t, 0.0))
				elif idle.track_get_type(t) == Animation.TYPE_POSITION_3D:
					l.origin = idle.position_track_interpolate(t, 0.0)
		start.append(start[sk.get_bone_parent(b)] * l if b > 0 else l)
	for n in Falls.NAMES:
		lib.add_animation(n, Falls.new().make(n, sk, start, KEEP_BONES))
	var ap := AnimationPlayer.new()
	ap.name = "Anim"
	ap.add_animation_library("", lib)
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	root.add_child(ap)
	for q in [rig, sk, mi, ap]:
		q.owner = root
	var ps := PackedScene.new()
	ps.pack(root)
	print("RIG save=", ResourceSaver.save(ps, DIR + "rig.scn", ResourceSaver.FLAG_COMPRESS), " anims=", lib.get_animation_list_size())
	minion.free()


# ---------------------------------------------------------------- nắn dáng người (Cast.BUILD)

var _old: Array[Transform3D] = []    # thế nghỉ gốc của từng xương, toạ độ người
var _new: Array[Transform3D] = []    # thế nghỉ sau khi nắn
var _rest: Array[Transform3D] = []   # như _new nhưng so với xương cha
var _warp: Array[Transform3D] = []   # đưa đỉnh từ dáng gốc sang dáng mới
var _fat: Array[Transform3D] = []    # đắp to thêm từng xương cho riêng một nhân vật (Cast.CAST[...].bulk)
var _man: Array                      # [xương, điểm] trên da người mẫu, để dò chỗ thấp nhất của một dáng
var _bones: Array                    # như trên nhưng của bộ xương: mảnh hơn nên phải nằm thấp hơn
var _probe: Array


func _measure(skel: Skeleton3D) -> void:
	for i in skel.get_bone_count():
		var pa := skel.get_bone_parent(i)
		var r := skel.get_bone_rest(i)
		if pa >= 0:
			r.origin *= _build(skel, pa)
		_rest.append(r)
		_old.append(skel.get_bone_global_rest(i))
		_new.append(_new[pa] * r if pa >= 0 else r)
	# hông nhấc lên cho bàn chân vẫn đứng đúng mặt đất
	var foot := skel.find_bone("foot.l")
	var hips := skel.find_bone("hips")
	var lift := _old[foot].origin.y - _new[foot].origin.y
	_rest[hips].origin.y += lift
	for i in skel.get_bone_count():
		var pa := skel.get_bone_parent(i)
		_new[i] = _new[pa] * _rest[i] if pa >= 0 else _rest[i]
		_warp.append(_new[i] * Transform3D(Basis.from_scale(_build(skel, i)), Vector3.ZERO) * _old[i].affine_inverse())
	_man = _points(skel, "Rogue")
	_bones = _points(skel, "Skeleton_Minion")


## Lấy thưa các điểm trên da một người mẫu: [xương, điểm].
func _points(skel: Skeleton3D, base: String) -> Array:
	var out := []
	var man = load("res://models/kaykit/%s.glb" % base).instantiate()
	for m in man.find_children("*", "MeshInstance3D", true, false):
		if not m.skin or String(m.name).contains("Cape") or String(m.name).contains("Cloak"):
			continue
		var a: Array = m.mesh.surface_get_arrays(0)
		var per: int = a[Mesh.ARRAY_BONES].size() / a[Mesh.ARRAY_VERTEX].size()
		for i in range(0, a[Mesh.ARRAY_VERTEX].size(), 7):
			var best := 0
			for j in per:
				if a[Mesh.ARRAY_WEIGHTS][i * per + j] > a[Mesh.ARRAY_WEIGHTS][i * per + best]:
					best = j
			var q: int = a[Mesh.ARRAY_BONES][i * per + best]
			var bn: StringName = m.skin.get_bind_name(q)
			out.append([skel.find_bone(bn) if bn != &"" else m.skin.get_bind_bone(q), a[Mesh.ARRAY_VERTEX][i]])
	man.free()
	return out


func _build(skel: Skeleton3D, i: int) -> Vector3:
	return Cast.BUILD.get(String(skel.get_bone_name(i)), Vector3.ONE)


## Đắp to quanh gốc xương, trục ngang-cao-sâu của người đứng dang tay. Xương không đổi nên động tác vẫn dùng chung.
## Tên không ghi bên thì áp cho cả hai bên.
func _fatten(skel: Skeleton3D, bulk: Dictionary) -> void:
	_fat.clear()
	for i in skel.get_bone_count():
		var n := String(skel.get_bone_name(i))
		var by: Vector3 = bulk.get(n, bulk.get(n.get_slice(".", 0), Vector3.ONE))
		var o := _new[i].origin
		_fat.append(Transform3D(Basis.IDENTITY, o) * Transform3D(Basis.from_scale(by), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -o))


## Nắn lưới vừa gom (V, N) sang dáng mới, hoà theo trọng số xương.
func _reshape() -> void:
	for i in V.size():
		var p := Vector3.ZERO
		var n := Vector3.ZERO
		for j in 4:
			var w := W[i * 4 + j]
			if w > 0.0:
				var t := _fat[B[i * 4 + j]] * _warp[B[i * 4 + j]]
				p += t * V[i] * w
				n += t.basis.inverse().transposed() * N[i] * w
		V[i] = p
		N[i] = n.normalized()


## Chân dài ra thì hông phải cao lên, nhưng lúc nằm, lúc nhảy lại khác: từng thời điểm dò điểm thấp nhất
## của người ở dáng gốc rồi đặt hông sao cho dáng mới cũng thấp đúng tới đó.
func _refit(an: Animation, skel: Skeleton3D) -> void:
	var rot := {}
	var pos := {}
	for t in an.get_track_count():
		var b := skel.find_bone(String(an.track_get_path(t).get_concatenated_subnames()))
		(rot if an.track_get_type(t) == Animation.TYPE_ROTATION_3D else pos)[b] = t
	var hips := skel.find_bone("hips")
	var steps := maxi(1, ceili(an.length * 30.0))
	var keys := []
	var bent := {}   # xương gốc tay chân → {thứ tự khung: góc xoay mới}
	for s in steps + 1:
		var time := an.length * s / steps
		var a: Array[Transform3D] = []
		var b: Array[Transform3D] = []
		var hip := Vector3.ZERO
		for i in KEEP_BONES:
			var pa := skel.get_bone_parent(i)
			var r := skel.get_bone_rest(i)
			if rot.has(i):
				r.basis = Basis(an.rotation_track_interpolate(rot[i], time))
			if pos.has(i):
				r.origin = an.position_track_interpolate(pos[i], time)
			var q := r
			if i == hips:
				q.origin *= Vector3(Cast.LEG, 1.0, Cast.LEG)   # bước dài ra bao nhiêu thì hông đưa theo bấy nhiêu, chân trụ mới không trượt
				hip = q.origin
			elif pa >= 0:
				q.origin *= _build(skel, pa)
			a.append(a[pa] * r if pa >= 0 else r)
			b.append(b[pa] * q if pa >= 0 else q)
		var low_a := Vector2.INF   # x: tay chân, y: thân và đầu
		var low_b := Vector2.INF
		for q in _probe:
			var core := 1 if q[0] < 4 or q[0] == 14 else 0
			low_a[core] = minf(low_a[core], (a[q[0]] * (_old[q[0]].affine_inverse() * q[1])).y)
			low_b[core] = minf(low_b[core], (b[q[0]] * (_new[q[0]].affine_inverse() * (_warp[q[0]] * q[1]))).y)
		# thân đã nằm sát đất thì đặt theo thân, nếu không tay chân dài sẽ chống cả cái xác lên
		var stand := smoothstep(0.03, 0.20, low_a.y)
		var want := minf(low_a.x, low_a.y)
		var up := want - lerpf(low_b.y, minf(low_b.x, low_b.y), stand)
		keys.append([time, hip + Vector3(0, up, 0)])
		if stand < 1.0:
			_lay_limbs(b, up, want, 1.0 - stand, skel, bent, s)
	for i in bent:
		var t: int = rot[i]
		var qs := []
		for s in steps + 1:
			var time := an.length * s / steps
			qs.append([time, bent[i].get(s, an.rotation_track_interpolate(t, time))])
		while an.track_get_key_count(t) > 0:
			an.track_remove_key(t, 0)
		for k in qs:
			an.rotation_track_insert_key(t, k[0], k[1])
	for b in pos:
		var t: int = pos[b]
		if b == hips:
			while an.track_get_key_count(t) > 0:
				an.track_remove_key(t, 0)
			for k in keys:
				an.position_track_insert_key(t, k[0], k[1])
		elif skel.get_bone_parent(b) >= 0:
			for i in an.track_get_key_count(t):
				an.track_set_key_value(t, i, an.track_get_key_value(t, i) * _build(skel, skel.get_bone_parent(b)))


## Lúc nằm, tay chân nào thọc xuống đất thì gập lên tại vai hoặc háng cho vừa nằm trên mặt đất.
func _lay_limbs(b: Array[Transform3D], up: float, floor_y: float, k: float, skel: Skeleton3D, bent: Dictionary, s: int) -> void:
	for limb in [[4, 8], [9, 13], [15, 18], [19, 22]]:
		var o: Vector3 = b[limb[0]].origin
		var turn := Basis.IDENTITY
		for n in 4:
			var low := Vector3.INF
			for q in _probe:
				if q[0] < limb[0] or q[0] > limb[1]:
					continue
				var p: Vector3 = o + turn * (b[q[0]] * (_new[q[0]].affine_inverse() * (_warp[q[0]] * q[1])) - o)
				if p.y < low.y:
					low = p
			var arm := low - o
			var axis := arm.cross(Vector3.UP)
			var miss := floor_y - (low.y + up)
			if miss < 0.004 or axis.length() < 0.02:
				break
			var l := arm.length()
			turn = Basis(axis.normalized(), minf(asin(clampf((arm.y + miss) / l, -1.0, 1.0)) - asin(clampf(arm.y / l, -1.0, 1.0)), 0.9)) * turn
		if turn.is_equal_approx(Basis.IDENTITY):
			continue
		var pa := b[skel.get_bone_parent(limb[0])].basis
		var was := (pa.inverse() * b[limb[0]].basis).get_rotation_quaternion()
		var now := (pa.inverse() * turn * b[limb[0]].basis).get_rotation_quaternion()
		if not bent.has(limb[0]):
			bent[limb[0]] = {}
		bent[limb[0]][s] = was.slerp(now, k)


## Cắt bỏ `from` giây đầu của động tác.
func _trim(an: Animation, from: float) -> void:
	for t in an.get_track_count():
		var turn := an.track_get_type(t) == Animation.TYPE_ROTATION_3D
		var first = an.rotation_track_interpolate(t, from) if turn else an.position_track_interpolate(t, from)
		var keys := [[0.0, first]]
		for i in an.track_get_key_count(t):
			if an.track_get_key_time(t, i) > from + 0.001:
				keys.append([an.track_get_key_time(t, i) - from, an.track_get_key_value(t, i)])
		while an.track_get_key_count(t) > 0:
			an.track_remove_key(t, 0)
		for k in keys:
			if turn:
				an.rotation_track_insert_key(t, k[0], k[1])
			else:
				an.position_track_insert_key(t, k[0], k[1])
	an.length -= from


func _sample(mat: Material, uv: Vector2) -> Color:
	var tex: Texture2D = mat.albedo_texture
	if tex == null:
		return mat.albedo_color
	if not _img.has(tex):
		var im: Image = tex.get_image()
		if im.is_compressed():
			im.decompress()
		_img[tex] = im
	var i: Image = _img[tex]
	return i.get_pixel(clampi(int(fposmod(uv.x, 1.0) * i.get_width()), 0, i.get_width() - 1), clampi(int(fposmod(uv.y, 1.0) * i.get_height()), 0, i.get_height() - 1))


var _metal := 0.0   # độ ánh kim của luật vừa dùng


func _dye(part: String, c: Color, rules: Array) -> Color:
	_metal = 0.0
	for r in rules:
		if r[0] != "" and not part.contains(r[0]):
			continue
		var grey: bool = r[1] < 0
		if grey != (c.s <= 0.22) and r[2] < 1.0 or (not grey and (c.h < r[1] or c.h > r[2])):
			continue
		if r[3] == null:   # luật "giữ nguyên": da mặt, da tay
			return c
		if r.size() > 4:
			_metal = r[4]
		var to: Color = r[3]
		var k := clampf(c.v / 0.62, 0.45, 1.45)
		return Color(minf(to.r * k, 1.0), minf(to.g * k, 1.0), minf(to.b * k, 1.0))
	return c


var V: PackedVector3Array
var N: PackedVector3Array
var C: PackedColorArray
var B: PackedInt32Array
var W: PackedFloat32Array
var I: PackedInt32Array
var D: PackedFloat32Array   # khe tối tới mức nào: 1 ở quần áo giáp trụ, ít hơn ở mặt, 0 ở chỗ tự sáng
var U: PackedVector2Array   # x: độ ánh kim, y: độ mềm của vải; xem mesh_kit.gd


func _bake(key: String, spec: Dictionary, skel: Skeleton3D, skin: Skin, gear: Array) -> void:
	V = []; N = []; C = []; B = []; W = []; I = []; U = []; D = []
	var src = load("res://models/kaykit/%s.glb" % spec.base).instantiate()
	for m in src.find_children("*", "MeshInstance3D", true, false):
		var nm := String(m.name)
		if not spec.parts.any(func(q): return nm == q.trim_suffix("$") if q.ends_with("$") else nm.begins_with(q)):
			continue
		_add_part(m, nm, spec.dye, skel, "" if m.skin else String(m.get_parent().bone_name), m.transform)
	src.free()
	for pr in spec.get("props", []):
		var ps = load("res://models/kaykit/%s.gltf" % pr[0]).instantiate()
		for m in ps.find_children("*", "MeshInstance3D", true, false):
			_add_part(m, String(pr[0]), spec.dye, skel, pr[1], m.transform)
		ps.free()
	_deep = 1.0
	var skirts := []   # [đỉnh đầu, đỉnh cuối] của vạt áo quanh hông
	for g in gear:
		var k := Kit.new(3)
		var bone := skel.find_bone(Cast.gear(k, g))
		var to: Transform3D = skel.get_bone_global_rest(bone)
		var base := V.size()
		for i in k.v.size():
			_vert(to * k.v[i], (to.basis * k.n[i]).normalized(), k.c[i], [bone, 0, 0, 0], [1.0, 0.0, 0.0, 0.0], k.sheen[i])
			I.append(base + i)
		if g.begins_with("t_skirt") or g.begins_with("t_tassets"):
			skirts.append([base, V.size()])
	_fatten(skel, spec.get("bulk", {}))
	_reshape()
	for q in skirts:
		_follow_legs(skel, q[0], q[1])
	if spec.has("more"):
		_weld()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = V
	arr[Mesh.ARRAY_NORMAL] = N
	arr[Mesh.ARRAY_COLOR] = C
	arr[Mesh.ARRAY_TEX_UV] = U
	arr[Mesh.ARRAY_BONES] = B
	arr[Mesh.ARRAY_WEIGHTS] = W
	arr[Mesh.ARRAY_INDEX] = I
	Kit.ink(arr)
	_shade(arr)
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr)
	im.generate_lods(60.0, 25.0, [])
	var mesh := im.get_mesh()
	for u in U:
		if u.y > 0.0:
			mesh.set_meta("cloth", true)   # actor.gd chỉ tính lò xo cho người có vải
			break
	print("%s verts=%d tris=%d lods=%d save=%d" % [key, V.size(), I.size() / 3, im.get_surface_lod_count(0), ResourceSaver.save(mesh, DIR + key + ".res", ResourceSaver.FLAG_COMPRESS)])


var _deep := 1.0


## Vạt áo càng xuống thấp càng đi theo đùi, để lúc chạy đầu gối không đâm xuyên vải.
func _follow_legs(skel: Skeleton3D, from: int, to: int) -> void:
	var hips := skel.find_bone("hips")
	var l := skel.find_bone("upperleg.l")
	var r := skel.find_bone("upperleg.r")
	var top := _new[l].origin.y + 0.02
	for i in range(from, to):
		var k := 0.80 * smoothstep(0.0, 0.40, top - V[i].y)
		var s := smoothstep(-0.16, 0.16, V[i].x)
		for j in 4:
			B[i * 4 + j] = [hips, l, r, 0][j]
			W[i * 4 + j] = [1.0 - k, k * s, k * (1.0 - s), 0.0][j]


## Gộp các đỉnh giống hệt nhau: chip đồ hoạ phải tính chuyển động cho từng đỉnh, bớt được là máy mát hơn.
func _weld() -> void:
	var at := {}
	var to := PackedInt32Array()
	var v := V; var n := N; var c := C; var b := B; var w := W; var u := U; var d := D
	V = []; N = []; C = []; B = []; W = []; U = []; D = []
	for i in v.size():
		var key := [v[i].snappedf(0.0002), n[i].snappedf(0.01), c[i], u[i], b.slice(i * 4, i * 4 + 4), d[i]]
		if not at.has(key):
			at[key] = V.size()
			V.append(v[i]); N.append(n[i]); C.append(c[i]); U.append(u[i]); D.append(d[i])
			B.append_array(b.slice(i * 4, i * 4 + 4))
			W.append_array(w.slice(i * 4, i * 4 + 4))
		to.append(at[key])
	for i in I.size():
		I[i] = to[I[i]]


## Tô khe tối vào màu đỉnh: từ mỗi đỉnh bắn tia ra quanh, càng bị che càng sẫm; chân sẫm hơn đầu một chút.
func _shade(arr: Array) -> void:
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var faces := PackedVector3Array()
	var top := 0.1
	for i in idx:
		faces.append(V[i])
	for p in V:
		top = maxf(top, p.y)
	var tm := TriangleMesh.new()
	tm.create_from_faces(faces)
	const RAYS := 28
	const FAR := 0.5
	var col: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	for i in V.size():
		if D[i] <= 0.0:
			continue
		var n := N[i]
		var x := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
		var y := n.cross(x)
		var shut := 0.0
		for r in RAYS:
			var z := sqrt((r + 0.5) / RAYS)   # dày hơn quanh hướng pháp tuyến
			var a := r * 2.39996
			var s := sqrt(1.0 - z * z)
			var dir := x * cos(a) * s + y * sin(a) * s + n * z
			var o := V[i] + n * 0.015 + dir * 0.01
			var hit := tm.intersect_ray(o, dir)
			if hit.is_empty():
				continue
			var t: int = hit.face_index * 3
			if (faces[t + 2] - faces[t]).cross(faces[t + 1] - faces[t]).dot(dir) < 0.0:   # trúng mặt trong nghĩa là đỉnh đang nằm lút trong khối khác
				shut += maxf(0.0, 1.0 - o.distance_to(hit.position) / FAR)
		var k := clampf(shut / RAYS * 1.7, 0.0, 1.0) * D[i]
		var lift := lerpf(0.84, 1.06, smoothstep(0.0, 2.0, V[i].y)) if D[i] > 0.9 else 1.0
		var c := col[i]
		col[i] = Color(minf(c.r * lift * lerpf(1.0, 0.42, k), 1.0), minf(c.g * lift * lerpf(1.0, 0.34, k), 1.0), minf(c.b * lift * lerpf(1.0, 0.42, k), 1.0), c.a)
	arr[Mesh.ARRAY_COLOR] = col


func _vert(p: Vector3, n: Vector3, c: Color, b: Array, w: Array, shine := Vector2.ZERO) -> void:
	U.append(shine)
	D.append(_deep if c.a > 0.9 else 0.0)
	V.append(p)
	N.append(n)
	C.append(c)
	B.append_array(b)
	W.append_array(w)


## Độ mềm của áo choàng: 0 ở vai, 1 ở gấu. Áo trùm xương (Cloak) ngắn và ôm cả ngực nên chỉ mềm ở lưng,
## phía trước gần như cứng để khỏi lún vào sườn.
func _soft(part: String, p: Vector3, box: AABB) -> float:
	var k := clampf(((box.end.y - p.y) / box.size.y - 0.12) / 0.88, 0.0, 1.0)
	return k if part.contains("Cape") else k * lerpf(0.75, 0.2, smoothstep(-0.2, 0.15, p.z))


func _add_part(m: MeshInstance3D, part: String, rules: Array, skel: Skeleton3D, bone_name: String, xf: Transform3D) -> void:
	var cloth := part.contains("Cape") or part.contains("Cloak")
	var box: AABB = m.mesh.get_aabb()
	_deep = 0.45 if part.contains("Head") else 1.0
	for s in m.mesh.get_surface_count():
		var a: Array = m.mesh.surface_get_arrays(s)
		var mat: Material = m.mesh.surface_get_material(s)
		var base := V.size()
		var bone := -1
		var to := Transform3D.IDENTITY
		if bone_name != "":
			bone = skel.find_bone(bone_name)
			to = skel.get_bone_global_rest(bone) * xf
		var per: int = 0 if bone >= 0 else a[Mesh.ARRAY_BONES].size() / a[Mesh.ARRAY_VERTEX].size()
		for i in a[Mesh.ARRAY_VERTEX].size():
			var c := _dye(part, _sample(mat, a[Mesh.ARRAY_TEX_UV][i]), rules)
			c.a = 0.12 if part.ends_with("Eyes") else 1.0
			var shine := Vector2(_metal, _soft(part, a[Mesh.ARRAY_VERTEX][i], box) if cloth else 0.0)
			if bone >= 0:
				_vert(to * a[Mesh.ARRAY_VERTEX][i], (to.basis * a[Mesh.ARRAY_NORMAL][i]).normalized(), c, [bone, 0, 0, 0], [1.0, 0.0, 0.0, 0.0], shine)
			else:
				var bi := []
				var bw := []
				for j in 4:
					var q: int = a[Mesh.ARRAY_BONES][i * per + j]
					var bn := m.skin.get_bind_name(q)
					bi.append(skel.find_bone(bn) if bn != &"" else m.skin.get_bind_bone(q))
					bw.append(a[Mesh.ARRAY_WEIGHTS][i * per + j])
				_vert(a[Mesh.ARRAY_VERTEX][i], a[Mesh.ARRAY_NORMAL][i], c, bi, bw, shine)
		for i in a[Mesh.ARRAY_INDEX]:
			I.append(base + i)
