extends SceneTree
## Đúc nhân vật: gộp thân KayKit + vũ khí + đồ Việt thành một lưới, màu lưu theo đỉnh, kèm lưới giảm chi tiết (LOD).
##   godot --headless --path . --script res://tools/bake_cast.gd
## Kết quả: models/cast/<tên>.res, models/cast/rig.scn

const Cast = preload("res://scripts/view/cast.gd")
const Kit = preload("res://scripts/view/mesh_kit.gd")
const DIR := "res://models/cast/"
const KEEP_BONES := 23   # các xương sau số này chỉ là tay nắm điều khiển, không gắn lưới

var _img := {}


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var knight = load("res://models/kaykit/Knight.glb").instantiate()
	var skel: Skeleton3D = knight.find_children("*", "Skeleton3D", true, false)[0]
	var skin := _skin_of(skel)
	# Có thể ghi tên nhân vật sau dấu -- để chỉ đúc vài nhân vật
	var only := OS.get_cmdline_user_args()
	if only.is_empty() or only.has("rig"):
		_save_rig(knight, skel, skin)
	for key in Cast.CAST:
		if not only.is_empty() and not only.has(key):
			continue
		_bake(key, Cast.CAST[key], skel, skin)
	quit()


func _skin_of(skel: Skeleton3D) -> Skin:
	var s := Skin.new()
	for i in skel.get_bone_count():
		s.add_bind(i, skel.get_bone_global_rest(i).affine_inverse())
	return s


func _save_rig(knight: Node, skel: Skeleton3D, skin: Skin) -> void:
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
		sk.set_bone_rest(i, skel.get_bone_rest(i))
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
		var src: String = Cast.ANIMS[n][0]
		var an: Animation = (a1 if a1.has_animation(src) else a2).get_animation(src).duplicate(true)
		for t in range(an.get_track_count() - 1, -1, -1):
			var b := skel.find_bone(String(an.track_get_path(t).get_concatenated_subnames()))
			if b < 0 or b >= KEEP_BONES or an.track_get_type(t) == Animation.TYPE_SCALE_3D:
				an.remove_track(t)
		an.loop_mode = Animation.LOOP_LINEAR if Cast.ANIMS[n][1] else Animation.LOOP_NONE
		lib.add_animation(n, an)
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


func _dye(part: String, c: Color, rules: Array) -> Color:
	for r in rules:
		if r[0] != "" and not part.contains(r[0]):
			continue
		var grey: bool = r[1] < 0
		if grey != (c.s <= 0.22) and r[2] < 1.0 or (not grey and (c.h < r[1] or c.h > r[2])):
			continue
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
var U: PackedVector2Array   # độ ánh kim, xem mesh_kit.gd


func _bake(key: String, spec: Dictionary, skel: Skeleton3D, skin: Skin) -> void:
	V = []; N = []; C = []; B = []; W = []; I = []; U = []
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
	for g in spec.gear:
		var k := Kit.new(3)
		var bone := skel.find_bone(Cast.gear(k, g))
		var to: Transform3D = skel.get_bone_global_rest(bone)
		var base := V.size()
		for i in k.v.size():
			_vert(to * k.v[i], (to.basis * k.n[i]).normalized(), k.c[i], [bone, 0, 0, 0], [1.0, 0.0, 0.0, 0.0], k.sheen[i])
			I.append(base + i)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = V
	arr[Mesh.ARRAY_NORMAL] = N
	arr[Mesh.ARRAY_COLOR] = C
	arr[Mesh.ARRAY_TEX_UV] = U
	arr[Mesh.ARRAY_BONES] = B
	arr[Mesh.ARRAY_WEIGHTS] = W
	arr[Mesh.ARRAY_INDEX] = I
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr)
	im.generate_lods(60.0, 25.0, [])
	var mesh := im.get_mesh()
	print("%s verts=%d tris=%d lods=%d save=%d" % [key, V.size(), I.size() / 3, im.get_surface_lod_count(0), ResourceSaver.save(mesh, DIR + key + ".res", ResourceSaver.FLAG_COMPRESS)])


func _vert(p: Vector3, n: Vector3, c: Color, b: Array, w: Array, shine := Vector2.ZERO) -> void:
	U.append(shine)
	V.append(p)
	N.append(n)
	C.append(c)
	B.append_array(b)
	W.append_array(w)


func _add_part(m: MeshInstance3D, part: String, rules: Array, skel: Skeleton3D, bone_name: String, xf: Transform3D) -> void:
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
			if bone >= 0:
				_vert(to * a[Mesh.ARRAY_VERTEX][i], (to.basis * a[Mesh.ARRAY_NORMAL][i]).normalized(), c, [bone, 0, 0, 0], [1.0, 0.0, 0.0, 0.0])
			else:
				var bi := []
				var bw := []
				for j in 4:
					var q: int = a[Mesh.ARRAY_BONES][i * per + j]
					var bn := m.skin.get_bind_name(q)
					bi.append(skel.find_bone(bn) if bn != &"" else m.skin.get_bind_bone(q))
					bw.append(a[Mesh.ARRAY_WEIGHTS][i * per + j])
				_vert(a[Mesh.ARRAY_VERTEX][i], a[Mesh.ARRAY_NORMAL][i], c, bi, bw)
		for i in a[Mesh.ARRAY_INDEX]:
			I.append(base + i)
