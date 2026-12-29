extends SceneTree
## Làm bản nhẹ của từng nhân vật cho điện thoại: lấy mức chi tiết 1/4 có sẵn trong lưới rồi bỏ hẳn những đỉnh mức đó không dùng.
## Chip đồ hoạ phải tính chuyển động cho mọi đỉnh của lưới, kể cả đỉnh không được vẽ, nên bớt đỉnh mới nhẹ máy.
## Chạy lại sau mỗi lần đúc nhân vật bằng bake_cast.gd:
##   godot --headless --path . --script res://tools/thin_cast.gd [-- hero hero_2 ...]   (ghi tên thì chỉ làm mấy con đó)

const DIR := "res://models/cast/"


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(DIR + "nhe")
	var only := OS.get_cmdline_user_args()
	for f in DirAccess.get_files_at(DIR):
		if f.ends_with(".res") and (only.is_empty() or only.has(f.get_basename())):
			var m = load(DIR + f)
			if m is ArrayMesh:
				_thin(f, m)
	quit()


func _thin(f: String, m: ArrayMesh) -> void:
	var arr := m.surface_get_arrays(0)
	var n: int = arr[Mesh.ARRAY_VERTEX].size()
	var s := RenderingServer.mesh_get_surface(m.get_rid(), 0)
	var steps := []   # [độ dài cạnh, danh sách đỉnh], chi tiết giảm dần
	for q in s.lods:
		var raw: PackedByteArray = q.index_data
		var ix := PackedInt32Array()
		var w := 2 if n <= 65536 else 4
		for i in raw.size() / w:
			ix.append(raw.decode_u16(i * 2) if w == 2 else raw.decode_u32(i * 4))
		steps.append([q.edge_length, ix])
	var keep := 1 if steps[1][1].size() > 3000 else 0   # con nào sẵn ít tam giác thì lấy mức 1/2
	if f.begins_with("hero") or f.get_basename() in ["chief", "king", "golem", "treant"]:   # mỗi trận chỉ có hai tướng với một trùm, ai cũng nhìn: giữ mức 1/2 cho còn mắt mũi, hoa văn
		keep = 0
	var to := PackedInt32Array()
	to.resize(n)
	to.fill(-1)
	var from := PackedInt32Array()
	for k in range(keep, steps.size()):
		for i in steps[k][1]:
			if to[i] < 0:
				to[i] = from.size()
				from.append(i)
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	for a in Mesh.ARRAY_INDEX:
		if arr[a] == null:
			continue
		var per: int = arr[a].size() / n
		var x = arr[a].duplicate()
		x.resize(from.size() * per)
		for i in from.size():
			for j in per:
				x[i * per + j] = arr[a][from[i] * per + j]
		out[a] = x
	var less := {}
	for k in range(keep, steps.size()):
		var ix := PackedInt32Array()
		for i in steps[k][1]:
			ix.append(to[i])
		if k == keep:
			out[Mesh.ARRAY_INDEX] = ix
		else:
			less[steps[k][0]] = ix
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out, [], less, s.format & ~((1 << Mesh.ARRAY_INDEX << 1) - 1))
	for k in m.get_meta_list():
		mesh.set_meta(k, m.get_meta(k))
	var err := ResourceSaver.save(mesh, DIR + "nhe/" + f, ResourceSaver.FLAG_COMPRESS)
	print("%s %d -> %d đỉnh, %d tam giác, lưu %d" % [f, n, from.size(), out[Mesh.ARRAY_INDEX].size() / 3, err])
