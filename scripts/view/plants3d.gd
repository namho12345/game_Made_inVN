extends RefCounted
## Cây cỏ: thân cành dựng bằng khối, lá là các tấm ảnh trong textures/leaves.png (Kit.leaf, Kit.frond).
## Đơn vị mét, gốc = điểm chạm đất.

const Kit = preload("res://scripts/view/mesh_kit.gd")

## Ô trong tấm lá, xem tools/make_leaves.py.
enum { BROAD, SMALL, PINE, BAMBOO, GRASS, FROND, BANANA, RICE }

const SNOW := Color("#e9f0fb")


## Một cụm lá quanh điểm at. mid = giữa cả tán (để sáng tối theo cả tán chứ không theo từng cụm).
static func _puff(k: Kit, at: Vector3, r: float, mid: Vector3, base: Color, cell: int, n: int, size: float) -> void:
	var sun := Color.from_hsv(base.h - 0.02, base.s, minf(base.v * 1.30, 0.90))
	for i in n:
		var y := 1.0 - (i + 0.5) / n * 1.7
		var rr := sqrt(maxf(0.0, 1.0 - y * y))
		var a := i * 2.39996 + k.rnd(-0.3, 0.3)
		var d := Vector3(cos(a) * rr, y, sin(a) * rr)
		var p := at + d * r * k.rnd(0.42, 0.78)
		var side := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
		var up := side.cross(d).normalized()
		# hai phần ba số tấm quay mặt ra ngoài, còn lại dựng ngang cho mép tán lởm chởm
		var turn := k.rnd(0.0, TAU)
		var u := (side * cos(turn) + up * sin(turn)).normalized()
		u = (u + d * (k.rnd(0.9, 1.6) if i % 3 == 0 else k.rnd(-0.35, 0.45))).normalized()
		var w := u.cross(d + side * k.rnd(-0.4, 0.4)).normalized()
		var s := size * k.rnd(0.82, 1.18)
		var out := (p - mid).normalized()
		var nm := (out + d * 0.55 + Vector3(0, 0.25, 0)).normalized()
		# càng lên cao, càng ra ngoài càng sáng; trong ruột và dưới gầm tối
		var lit := clampf(0.40 + out.y * 0.36 + d.y * 0.32, 0.0, 1.0)
		var c := k.jit(base.darkened(0.55).lerp(sun, lit), 0.09)
		k.leaf(p - u * s * 0.5, u * s, w * s, cell, nm, c, 0.35, 1.0)


## Cành cong từ a tới b, vồng lên một chút, đẻ thêm hai nhánh con ở đầu.
static func _limb(k: Kit, a: Vector3, b: Vector3, ra: float, rb: float, bark: Color) -> void:
	var m := a.lerp(b, 0.5) + Vector3(k.rnd(-0.04, 0.04), -0.05, k.rnd(-0.04, 0.04))
	k.rod(a, m, ra, (ra + rb) * 0.5, k.jit(bark, 0.08), 6)
	k.rod(m, b, (ra + rb) * 0.5, rb, k.jit(bark, 0.08), 5)
	var d := (b - a).normalized()
	for i in 2:
		var e := m.lerp(b, 0.5) + (d + Vector3(k.rnd(-0.9, 0.9), k.rnd(0.0, 0.7), k.rnd(-0.9, 0.9))).normalized() * a.distance_to(b) * 0.45
		k.rod(m.lerp(b, 0.4), e, rb * 0.9, rb * 0.3, bark, 4)


static func _roots(k: Kit, n: int, r: float, bark: Color) -> void:
	for i in n:
		var a := i * TAU / n + k.rnd(-0.3, 0.3)
		var d := Vector3(cos(a), 0, sin(a))
		k.tube([d * r * k.rnd(1.9, 2.8) - Vector3(0, 0.03, 0), d * r * 1.1 + Vector3(0, 0.05, 0), Vector3(0, 0.24, 0) + d * r * 0.45], r * 0.22, r * 0.55, bark.darkened(0.08), 5)


## Cây tán tròn. wide > 1 thì tán xoè ngang; cell chọn kiểu lá.
static func tree(k: Kit, base: Color, cell := BROAD, tall := 1.0, wide := 1.0, fruit := Color(0, 0, 0, 0)) -> void:
	var bark := k.jit(Color("#6f5a43"), 0.1)
	var fork := Vector3(k.rnd(-0.06, 0.06), 0.50 * tall, k.rnd(-0.06, 0.06))
	k.rod(Vector3.ZERO, fork * Vector3(0.4, 0.5, 0.4), 0.095, 0.075, bark, 8)
	k.rod(fork * Vector3(0.4, 0.5, 0.4), fork, 0.075, 0.062, bark, 8)
	_roots(k, 5, 0.10, bark)
	var mid := Vector3(fork.x, 0.90 * tall, fork.z)
	var at := []
	var n := 6
	var spin := k.rnd(0, TAU)
	for i in n:
		var a := spin + TAU * i / n + k.rnd(-0.28, 0.28)
		var far := k.rnd(0.30, 0.44) * wide
		at.append([mid + Vector3(cos(a) * far, k.rnd(-0.12, 0.10), sin(a) * far), k.rnd(0.20, 0.27)])
	for i in 3:
		var a := spin + TAU * i / 3.0 + k.rnd(-0.4, 0.4)
		at.append([mid + Vector3(cos(a) * 0.17 * wide, k.rnd(0.22, 0.34), sin(a) * 0.17 * wide), k.rnd(0.22, 0.28)])
	at.append([mid + Vector3(k.rnd(-0.08, 0.08), 0.08, k.rnd(-0.08, 0.08)), 0.27])
	for i in at.size():
		var q: Array = at[i]
		if i < 9:
			_limb(k, fork, q[0], 0.045, 0.018, bark)
		_puff(k, q[0], q[1], mid - Vector3(0, 0.12, 0), k.jit(base, 0.08), cell, 10 if i < 9 else 6, 0.48 if cell == BROAD else 0.44)
	if fruit.a > 0.0:
		for i in 16:
			var q: Array = at[i % 9]
			var a := k.rnd(0, TAU)
			k.ball(q[0] + Vector3(cos(a), k.rnd(-0.5, 0.5), sin(a)) * q[1] * 0.98, Vector3.ONE * 0.034, k.jit(fruit, 0.08), 6)


## Cây đa: gốc bạnh, rễ phụ thả xuống, tán rộng.
static func banyan(k: Kit, leaf := Color("#4d6a35")) -> void:
	var bark := Color("#6d6152")
	for i in 7:
		var a := TAU * i / 7.0
		var d := Vector3(cos(a), 0, sin(a))
		k.tube([d * 0.36 - Vector3(0, 0.04, 0), d * 0.19 + Vector3(0, 0.12, 0), d * 0.10 + Vector3(0, 0.62, 0)], 0.045, 0.085, k.jit(bark, 0.1), 6)
	k.rod(Vector3(0, 0.1, 0), Vector3(0, 0.75, 0), 0.15, 0.13, bark, 9)
	var mid := Vector3(0, 1.22, 0)
	for i in 9:
		var a := TAU * i / 9.0 + k.rnd(-0.2, 0.2)
		var far := k.rnd(0.58, 0.82) if i % 2 else k.rnd(0.36, 0.52)
		var p := mid + Vector3(cos(a) * far, k.rnd(-0.08, 0.10), sin(a) * far)
		_limb(k, Vector3(0, 0.68, 0), p, 0.075, 0.024, bark)
		_puff(k, p, k.rnd(0.26, 0.33), mid - Vector3(0, 0.2, 0), k.jit(leaf, 0.08), BROAD, 15, 0.44)
		if i % 2:
			var q := p * Vector3(0.72, 0, 0.72)
			k.tube([p - Vector3(0, 0.05, 0), q + Vector3(0.02, 0.5, 0), q - Vector3(0, 0.03, 0)], 0.012, 0.022, bark.lightened(0.08), 4)
	for i in 5:
		var a := TAU * i / 5.0 + 0.5
		_puff(k, mid + Vector3(cos(a) * 0.28, 0.27, sin(a) * 0.28), 0.32, mid - Vector3(0, 0.2, 0), k.jit(leaf.lightened(0.07), 0.08), BROAD, 15, 0.44)


## Thông, sa mộc: từng tầng cành chúc xuống; snow: tuyết đọng trên mặt cành.
static func pine(k: Kit, snow: bool) -> void:
	var bark := Color("#5d4636")
	k.rod(Vector3.ZERO, Vector3(0, 0.8, 0), 0.075, 0.05, bark, 7)
	k.rod(Vector3(0, 0.8, 0), Vector3(0, 1.62, 0), 0.05, 0.008, bark, 6)
	_roots(k, 4, 0.07, bark)
	var rows := 9
	for l in rows:
		var t := float(l) / (rows - 1)
		var y := 0.30 + 1.22 * t
		var r := lerpf(0.66, 0.15, pow(t, 0.9))
		var pts := 8 if l < 6 else 6
		for i in pts:
			var a := TAU * i / pts + l * 0.47 + k.rnd(-0.16, 0.16)
			var len := r * k.rnd(0.86, 1.14)
			var d := Vector3(cos(a), lerpf(-0.42, 0.25, t) + k.rnd(-0.08, 0.08), sin(a)).normalized()
			var w := d.cross(Vector3.UP).normalized() * len * 0.92
			var p := Vector3(0, y + len * 0.22, 0)
			var nm := Vector3(cos(a) * 0.75, 0.75, sin(a) * 0.75).normalized()
			var g := k.jit(Color("#38553f").lerp(Color("#527055"), t), 0.12)
			k.leaf(p, d * len, w, PINE, nm, g, 0.05, 0.7, g.darkened(0.45))
			if snow and (i + l) % 4 != 0:
				var s := k.rnd(0.72, 0.92)
				k.leaf(p + Vector3(0, 0.022, 0) + d * len * 0.08, d * len * s, w * s * 0.86, PINE, nm, k.jit(SNOW, 0.04), 0.05, 0.7)
	for i in 3:
		var a := TAU * i / 3.0
		k.leaf(Vector3(0, 1.42, 0), Vector3(0, 0.34, 0), Vector3(cos(a), 0, sin(a)) * 0.17, PINE, Vector3(0, 1, 0), SNOW if snow else Color("#5a7a5a"), 0.1, 0.6)


## Bụi tre: thân già vàng lẫn thân non xanh, ngọn cong vút xuống.
static func bamboo(k: Kit) -> void:
	for i in 9:
		var a := k.rnd(0, TAU)
		var b := Vector3(cos(a), 0, sin(a)) * k.rnd(0.03, 0.27)
		var h := k.rnd(1.6, 2.5)
		var lean := b.normalized() * k.rnd(0.25, 0.75)
		var col := k.jit(Color("#8ea348") if i % 3 else Color("#b09f58"), 0.12)
		var prev := b
		var n := 9 if not Kit.lite else 5
		for s in n:
			var t := float(s + 1) / n
			var q := b + Vector3(0, h * (t - 0.16 * pow(t, 4.0)), 0) + lean * pow(t, 2.2)
			k.rod(prev, q, 0.030 * (1.0 - t * 0.6), 0.029 * (1.0 - t * 0.65), col, 6)
			if not Kit.lite:
				k.rod(q - Vector3(0, 0.008, 0), q + Vector3(0, 0.008, 0), 0.035 * (1.0 - t * 0.6), 0.035 * (1.0 - t * 0.6), col.lightened(0.25), 6)
			if t > 0.4:
				for z in ((2 if s > 5 else 1) if not Kit.lite else 3):
					var y := k.rnd(0, TAU)
					var d := (Vector3(cos(y), k.rnd(-0.25, 0.5), sin(y)) + lean * 0.6).normalized()
					var w := d.cross(Vector3.UP).normalized().rotated(d, k.rnd(-0.7, 0.7))
					var sz := k.rnd(0.40, 0.58)
					var g := k.jit(Color("#566f34").lerp(Color("#8d9c48"), t * k.rnd(0.3, 1.0)), 0.1)
					k.leaf(q, d * sz, w * sz, BAMBOO, (Vector3(d.x, 0.7, d.z)).normalized(), g, 0.05, 1.0, g.darkened(0.3))
			prev = q


## Tàu lá dài: gốc at, hướng ngang d, dài l, đầu tàu rủ xuống.
static func _plume(k: Kit, at: Vector3, d: Vector3, l: float, rise: float, drop: float, half: float, cell: int, col: Color, sag := 0.35, n := 6) -> void:
	var pts := []
	for i in n + 1:
		var t := float(i) / n
		pts.append(at + d * l * (t - 0.12 * t * t) + Vector3(0, rise * sin(t * PI * 0.62) - drop * t * t * t, 0))
	k.frond(pts, half, cell, sag, col)


static func banana(k: Kit) -> void:
	var top := Vector3(0.03, 0.82, 0)
	k.rod(Vector3.ZERO, top, 0.10, 0.055, Color("#8f8a55"), 9, Color("#8f9f55"))
	for i in 5:   # bẹ khô rủ quanh thân
		var a := TAU * i / 5.0 + k.rnd(-0.3, 0.3)
		var d := Vector3(cos(a), 0, sin(a))
		_plume(k, Vector3(0, k.rnd(0.55, 0.72), 0) + d * 0.05, d, 0.20, 0.03, 0.42, 0.07, BANANA, k.jit(Color("#9a7b48"), 0.12), 0.2, 3)
	for i in 9:
		var a := TAU * i / 9.0 * 2.0 + k.rnd(-0.25, 0.25)
		var young := i / 9.0
		_plume(k, top, Vector3(cos(a), 0, sin(a)), lerpf(0.95, 0.55, young) * k.rnd(0.9, 1.1), lerpf(0.34, 0.62, young), lerpf(0.52, 0.12, young), 0.21, BANANA, k.jit(Color("#5d7a34").lerp(Color("#86a046"), young), 0.08), 0.45)
	k.tube([Vector3(0.03, 0.82, 0.02), Vector3(0.10, 0.80, 0.14), Vector3(0.12, 0.62, 0.19), Vector3(0.12, 0.44, 0.19)], 0.020, 0.013, Color("#7f9a3e"), 6)
	for row in 3:
		for i in 7:
			var a := TAU * i / 7.0 + row * 0.4
			var d := Vector3(cos(a), 0, sin(a))
			var p := Vector3(0.12, 0.72 - row * 0.075, 0.185)
			k.tube([p + d * 0.012, p + d * 0.055 + Vector3(0, 0.012, 0), p + d * 0.068 + Vector3(0, 0.055, 0)], 0.018, 0.008, k.jit(Color("#a9b84a"), 0.1), 5)
	k.lathe(Vector3(0.12, 0.34, 0.19), [[0.0, 0.0, Color("#6e2348")], [0.034, 0.035, Color("#8a2d58")], [0.036, 0.075, Color("#8a2d58")], [0.0, 0.12, Color("#a8487a")]], 8)


## Cây cau: thân mảnh có khoanh, buồng cau dưới ngọn.
static func areca(k: Kit) -> void:
	var top := Vector3(0.05, 1.95, 0.02)
	for i in 13:
		var a := top * (i / 13.0)
		var b := top * ((i + 1) / 13.0)
		k.rod(a, b, 0.040, 0.037, k.jit(Color("#9d968a"), 0.08), 7)
		k.rod(b - Vector3(0, 0.006, 0), b, 0.042, 0.042, Color("#6f685e"), 7)
	k.rod(top, top + Vector3(0, 0.26, 0), 0.044, 0.030, Color("#7d9a4a"), 7)
	for i in 9:
		var a := TAU * i / 9.0 + k.rnd(-0.2, 0.2)
		_plume(k, top + Vector3(0, 0.24, 0), Vector3(cos(a), 0, sin(a)), k.rnd(0.58, 0.72), k.rnd(0.22, 0.42), k.rnd(0.35, 0.55), 0.20, FROND, k.jit(Color("#5f7d38"), 0.1), 0.35)
	for i in 14:
		var a := k.rnd(0, TAU)
		k.ball(top + Vector3(cos(a) * 0.08, k.rnd(-0.17, -0.03), sin(a) * 0.08), Vector3(0.022, 0.028, 0.022), k.jit(Color("#c98a35") if i % 3 == 0 else Color("#7f9a45"), 0.1), 5)


## Dừa nước: tàu lá mọc thẳng từ bùn.
static func nipa(k: Kit) -> void:
	for i in 11:
		var a := TAU * i / 11.0 * 2.0 + k.rnd(-0.2, 0.2)
		var d := Vector3(cos(a), 0, sin(a))
		_plume(k, d * 0.05, d, k.rnd(0.34, 0.62), k.rnd(0.95, 1.25), k.rnd(0.10, 0.30), 0.24, FROND, k.jit(Color("#5c7138").lerp(Color("#8f8b4a"), 0.7 if i % 5 == 0 else 0.0), 0.1), 0.25)
	k.ball(Vector3(0.10, 0.14, 0.12), Vector3.ONE * 0.085, Color("#5a3a26"), 8, 0.2, Color("#7a5232"), true)


## Cây đước: rễ chống xoè trên bùn, tán thấp và rậm.
static func mangrove(k: Kit) -> void:
	var bark := Color("#5d4a37")
	for i in 11:
		var a := TAU * i / 11.0 + k.rnd(-0.2, 0.2)
		var d := Vector3(cos(a), 0, sin(a))
		var r := k.rnd(0.30, 0.54)
		k.tube([d * r - Vector3(0, 0.05, 0), d * r * 0.86 + Vector3(0, 0.22, 0), d * r * 0.42 + Vector3(0, 0.42, 0), Vector3(0, 0.56, 0)], 0.018, 0.040, k.jit(bark, 0.12), 5)
	k.rod(Vector3(0, 0.46, 0), Vector3(0.05, 0.85, 0.02), 0.080, 0.06, bark, 7)
	var mid := Vector3(0.03, 1.10, 0)
	for i in 8:
		var a := TAU * i / 7.0 + k.rnd(-0.2, 0.2)
		var p := mid + (Vector3(cos(a) * 0.40, k.rnd(-0.08, 0.08), sin(a) * 0.40) if i < 7 else Vector3(0, 0.20, 0))
		_limb(k, Vector3(0.05, 0.82, 0.02), p, 0.045, 0.016, bark)
		_puff(k, p, k.rnd(0.22, 0.28), mid - Vector3(0, 0.12, 0), k.jit(Color("#45603a"), 0.09), BROAD, 10, 0.42)


static func bush(k: Kit, base: Color, cell := SMALL) -> void:
	for q in [[0.0, 0.16, 0.0, 0.17], [0.19, 0.11, 0.05, 0.13], [-0.17, 0.11, 0.03, 0.14], [0.02, 0.10, 0.17, 0.12], [-0.03, 0.12, -0.16, 0.13]]:
		_puff(k, Vector3(q[0] + k.rnd(-0.03, 0.03), q[1], q[2]), q[3], Vector3(0, -0.02, 0), k.jit(base, 0.08), cell, 7, 0.27)


## Khóm cỏ; flower: thêm mấy bông hoa.
static func tuft(k: Kit, base: Color, flower := Color(0, 0, 0, 0)) -> void:
	for i in 3:
		var a := PI * i / 3.0 + k.rnd(-0.2, 0.2)
		var w := Vector3(cos(a), 0, sin(a)) * k.rnd(0.24, 0.32)
		var up := Vector3(k.rnd(-0.05, 0.05), k.rnd(0.17, 0.24), k.rnd(-0.05, 0.05))
		k.leaf(Vector3(0, -0.012, 0), up, w, GRASS, Vector3.UP, k.jit(base, 0.08).lightened(0.10), 0.0, 1.0, base.darkened(0.12))
	if flower.a > 0.0:
		for i in 3:
			var p := Vector3(k.rnd(-0.09, 0.09), k.rnd(0.13, 0.2), k.rnd(-0.09, 0.09))
			k.rod(Vector3(p.x * 0.3, 0, p.z * 0.3), p, 0.006, 0.005, base, 3)
			if Kit.lite:
				for z in 5:
					var d := Vector3.RIGHT.rotated(Vector3.UP, TAU * z / 5.0)
					var w := d.rotated(Vector3.UP, 0.62)
					var w2 := d.rotated(Vector3.UP, -0.62)
					k.quad(p, p + w * 0.03, p + d * 0.046, p + w2 * 0.03, k.jit(flower, 0.06), p - Vector3.UP)
				k.quad(p + Vector3(-0.013, 0.012, 0), p + Vector3(0, 0.012, 0.013), p + Vector3(0.013, 0.012, 0), p + Vector3(0, 0.012, -0.013), Color("#f0c04a"), p - Vector3.UP)
				continue
			for z in 5:
				var a := TAU * z / 5.0
				k.ball(p + Vector3(cos(a) * 0.026, 0, sin(a) * 0.026), Vector3(0.02, 0.012, 0.02), k.jit(flower, 0.06), 5)
			k.ball(p + Vector3(0, 0.01, 0), Vector3.ONE * 0.014, Color("#f0c04a"), 5)


## Hoa dại không kèm cỏ, đi với cỏ từng lá.
static func bloom(k: Kit, base: Color, flower: Color) -> void:
	for i in 4:
		var p := Vector3(k.rnd(-0.11, 0.11), k.rnd(0.12, 0.2), k.rnd(-0.11, 0.11))
		k.rod(Vector3(p.x * 0.6, 0, p.z * 0.6), p, 0.006, 0.005, base, 3)
		for z in 5:
			var a := TAU * z / 5.0
			k.ball(p + Vector3(cos(a) * 0.024, 0, sin(a) * 0.024), Vector3(0.02, 0.011, 0.02), k.jit(flower, 0.06), 5)
		k.ball(p + Vector3(0, 0.01, 0), Vector3.ONE * 0.014, Color("#f0c04a"), 5)


static var _blades: ArrayMesh

## Một bụi cỏ gồm 11 lá cong, mỗi lá 3 tam giác. Màu do blade.gdshader lấy từ mặt đất.
static func blades() -> ArrayMesh:
	if _blades != null:
		return _blades
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var v := PackedVector3Array()
	var nm := PackedVector3Array()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	for i in 11:
		var a := i * 2.39996 + rng.randf_range(-0.4, 0.4)
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-out.z, 0, out.x).rotated(Vector3.UP, rng.randf_range(-0.7, 0.7)) * rng.randf_range(0.011, 0.016)
		var from := out * sqrt((i + 0.5) / 11.0) * 0.15
		var h := rng.randf_range(0.12, 0.23)
		var lean := rng.randf_range(0.05, 0.13)
		var mid := from + out * lean * 0.35 + Vector3(0, h * 0.62, 0)
		var top := from + out * lean + Vector3(0, h, 0)
		var b := v.size()
		v.append_array([from - side, from + side, mid - side * 0.72, mid + side * 0.72, top])
		var r := rng.randf()
		for t in [0.0, 0.0, 0.6, 0.6, 1.0]:
			uv.append(Vector2(t, r))
			nm.append(out)
		ix.append_array([b, b + 1, b + 2, b + 1, b + 3, b + 2, b + 2, b + 3, b + 4])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nm
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = ix
	_blades = ArrayMesh.new()
	_blades.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return _blades


static func rice(k: Kit) -> void:
	for i in 3:
		var a := PI * i / 3.0 + k.rnd(-0.2, 0.2)
		k.leaf(Vector3(0, -0.01, 0), Vector3(0, k.rnd(0.25, 0.31), 0), Vector3(cos(a), 0, sin(a)) * 0.30, RICE, Vector3.UP, k.jit(Color("#c9c455"), 0.06), 0.0, 1.0, Color("#8c9a3c"))


## Cụm sậy cao mọc ở mép nước.
static func reed(k: Kit) -> void:
	for i in 4:
		var a := PI * i / 4.0 + k.rnd(-0.2, 0.2)
		k.leaf(Vector3(0, -0.03, 0), Vector3(k.rnd(-0.06, 0.06), k.rnd(0.52, 0.70), k.rnd(-0.06, 0.06)), Vector3(cos(a), 0, sin(a)) * k.rnd(0.40, 0.52), GRASS, Vector3.UP, k.jit(Color("#8a9250"), 0.1), 0.0, 1.0, Color("#5f6a38"))
	for i in 6:
		var a := k.rnd(0, TAU)
		var b := Vector3(cos(a), 0, sin(a)) * k.rnd(0.02, 0.13)
		var t := b * 1.7 + Vector3(0, k.rnd(0.48, 0.74), 0)
		k.rod(b, t, 0.009, 0.005, k.jit(Color("#7d8347"), 0.14), 4)
		k.rod(t - Vector3(0, 0.02, 0), t + Vector3(0, 0.10, 0), 0.020, 0.017, k.jit(Color("#6b4527"), 0.1), 6)


## Cây chết khô; ember: than còn đỏ ở đầu cành.
static func dead_tree(k: Kit, bark: Color, ember := false) -> void:
	var top := Vector3(k.rnd(-0.08, 0.08), 0.86, k.rnd(-0.08, 0.08))
	var mid := top * Vector3(0.5, 0.55, 0.5) + Vector3(k.rnd(-0.05, 0.05), 0, k.rnd(-0.05, 0.05))
	k.rod(Vector3.ZERO, mid, 0.10, 0.072, bark, 8)
	k.rod(mid, top, 0.072, 0.040, bark, 7)
	_roots(k, 5, 0.10, bark)
	for i in 8:
		var a := i * 2.4 + k.rnd(-0.3, 0.3)
		var y := 0.40 + i * 0.068
		var d := Vector3(cos(a), k.rnd(0.3, 0.9), sin(a)).normalized()
		var l := k.rnd(0.34, 0.58)
		var o := mid.lerp(top, clampf((y - mid.y) / (top.y - mid.y), 0.0, 1.0))
		var m := o + d * l * 0.55 + Vector3(k.rnd(-0.05, 0.05), -0.03, k.rnd(-0.05, 0.05))
		var e := o + d * l + Vector3(k.rnd(-0.06, 0.06), k.rnd(0.04, 0.16), k.rnd(-0.06, 0.06))
		k.rod(o, m, 0.036, 0.022, k.jit(bark, 0.1), 5)
		k.rod(m, e, 0.022, 0.003, k.jit(bark, 0.1), 5)
		for z in 3:
			var s := (d + Vector3(k.rnd(-1, 1), k.rnd(-0.1, 0.8), k.rnd(-1, 1))).normalized()
			var from := m.lerp(e, z * 0.3)
			k.rod(from, from + s * l * k.rnd(0.24, 0.42), 0.012, 0.002, bark, 4)
		if ember and i % 2 == 0:
			k.ball(e, Vector3.ONE * 0.022, Color(1.0, 0.45, 0.1, 0.0), 6)
