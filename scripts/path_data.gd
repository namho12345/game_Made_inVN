extends RefCounted
## Đường đi của quái: tra vị trí theo quãng đường, tìm điểm gần nhất.
## Góc cua được bo tròn để quái lượn mượt thay vì rẽ gập.

const CORNER := 30.0

var pts: Array = []
var segs: Array = []
var total := 0.0


func _init(points: Array) -> void:
	pts = [points[0]]
	for i in range(1, points.size() - 1):
		var a: Vector2 = points[i - 1]
		var b: Vector2 = points[i]
		var c: Vector2 = points[i + 1]
		var r := minf(CORNER, minf(a.distance_to(b), b.distance_to(c)) * 0.45)
		var p0 := b + (a - b).normalized() * r
		var p1 := b + (c - b).normalized() * r
		for k in 7:
			var u := k / 6.0
			pts.append(p0.lerp(b, u).lerp(b.lerp(p1, u), u))
	pts.append(points[-1])
	for i in range(pts.size() - 1):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var l := a.distance_to(b)
		if l < 0.01:
			continue
		segs.append({"a": a, "b": b, "l": l, "s": total})
		total += l


## Vị trí sau khi đi được quãng d. d âm thì ngoại suy lùi ra ngoài màn hình.
func pos_at(d: float) -> Vector2:
	if d <= 0.0:
		var s0: Dictionary = segs[0]
		return s0.a + (s0.b - s0.a) / s0.l * d
	for s in segs:
		if d <= s.s + s.l:
			return s.a.lerp(s.b, (d - s.s) / s.l)
	return pts[-1]


## Hướng đi tại quãng d, lấy trung bình quanh điểm đó cho mượt.
func dir_at(d: float) -> Vector2:
	return (pos_at(d + 9.0) - pos_at(d - 9.0)).normalized()


## Trả về {"d": quãng đường tại điểm gần nhất, "dist": khoảng cách tới đường}.
func nearest(p: Vector2) -> Dictionary:
	var best := INF
	var bd := 0.0
	for s in segs:
		var ab: Vector2 = s.b - s.a
		var t := clampf((p - s.a).dot(ab) / (s.l * s.l), 0.0, 1.0)
		var q: Vector2 = s.a + ab * t
		var dd := p.distance_to(q)
		if dd < best:
			best = dd
			bd = s.s + s.l * t
	return {"d": bd, "dist": best}
