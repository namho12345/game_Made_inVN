extends RefCounted
## Một lớp da bọc quanh các vòng: mỗi vòng = [tâm, nửa bề ngang, nửa trên, nửa dưới, {xương: tỉ trọng}].
## paint(cao, dọc) trả về màu: cao -1 = bụng, 1 = lưng; dọc 0..1 từ vòng đầu tới vòng cuối.

const V = preload("res://scripts/view/view3d.gd")
const Kit = preload("res://scripts/view/mesh_kit.gd")

var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var b := PackedInt32Array()
var w := PackedFloat32Array()


func loft(rings: Array, seg: int, paint: Callable) -> void:
	var p := []
	var up := []
	for i in rings.size():
		var t: Vector3 = (rings[mini(i + 1, rings.size() - 1)][0] - rings[maxi(i - 1, 0)][0]).normalized()
		var u := t.cross(Vector3.RIGHT).normalized()   # hướng lưng của vòng này
		if (u.dot(up[i - 1]) < 0.0) if i > 0 else (u.y < 0.0 and absf(t.z) > 0.5):   # vòng sau theo chiều vòng trước, kẻo da xoắn
			u = -u
		var row := []
		for s in seg:
			var a := TAU * s / seg
			var k := cos(a)
			row.append(rings[i][0] + Vector3.RIGHT * sin(a) * rings[i][1] + u * k * (rings[i][2] if k > 0.0 else rings[i][3]))
		p.append(row)
		up.append(u)
	var last := rings.size() - 1
	var nm := []
	for i in rings.size():
		var row := []
		for s in seg:
			var along: Vector3 = p[mini(i + 1, last)][s] - p[maxi(i - 1, 0)][s]
			var round: Vector3 = p[i][(s + 1) % seg] - p[i][(s + seg - 1) % seg]
			var q := along.cross(round).normalized()
			row.append(q if q.dot(p[i][s] - rings[i][0]) >= 0.0 else -q)
		nm.append(row)
	for i in last:
		for s in seg:
			var s1 := (s + 1) % seg
			for q in [[i, s], [i, s1], [i + 1, s1], [i, s], [i + 1, s1], [i + 1, s]]:
				_put(p[q[0]][q[1]], nm[q[0]][q[1]], paint.call(cos(TAU * q[1] / seg), float(q[0]) / last), rings[q[0]][4])
	for e in [0, last]:   # bịt hai đầu
		var o: Vector3 = rings[e][0]
		var d: Vector3 = (o - rings[1 if e == 0 else last - 1][0]).normalized()
		for s in seg:
			for q in [[o, 1.0], [p[e][s], cos(TAU * s / seg)], [p[e][(s + 1) % seg], cos(TAU * (s + 1) / seg)]]:
				_put(q[0], d, paint.call(q[1], float(e) / last), rings[e][4])


func _put(at: Vector3, nm: Vector3, col: Color, bones: Dictionary) -> void:
	v.append(at)
	n.append(nm)
	c.append(col)
	var k := 0
	for i in bones:
		b.append(i)
		w.append(bones[i])
		k += 1
	while k < 4:
		b.append(0)
		w.append(0.0)
		k += 1


## Thêm phần cứng (mắt, mũi, răng, lông dựng) làm bằng mesh_kit.
func mesh(kit) -> ArrayMesh:
	var a: Array = kit.arrays(true)
	var uv := PackedVector2Array()
	uv.resize(v.size())
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v + a[Mesh.ARRAY_VERTEX]
	arr[Mesh.ARRAY_NORMAL] = n + a[Mesh.ARRAY_NORMAL]
	arr[Mesh.ARRAY_COLOR] = c + a[Mesh.ARRAY_COLOR]
	arr[Mesh.ARRAY_TEX_UV] = uv + a[Mesh.ARRAY_TEX_UV]
	arr[Mesh.ARRAY_BONES] = b + a[Mesh.ARRAY_BONES]
	arr[Mesh.ARRAY_WEIGHTS] = w + a[Mesh.ARRAY_WEIGHTS]
	Kit.ink(arr)
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.surface_set_material(0, V.living())
	return m
