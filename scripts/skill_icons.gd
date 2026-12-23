extends RefCounted
## Biểu tượng 15 chiêu của tướng, vẽ bằng nét cho rõ ở cỡ nhỏ. Hình nằm trong vòng tròn bán kính 12 quanh gốc.

const STEEL := Color("#e6eef5")
const GOLD := Color("#ffd24a")
const RED := Color("#ff7a5c")
const ICE := Color("#a8e6ff")
const GREEN := Color("#8df0a0")


static func draw(P, id: String, c: Vector2, s := 1.0) -> void:
	P.push()
	P.translate(c)
	P.scale(Vector2(s, s))
	P.lit = false
	match id:
		"whirl":
			for i in 3:
				var a := i * TAU / 3.0
				P.ring(Vector2.ZERO, 9.5, STEEL, 3.2, a, a + 1.45)
				var t := Vector2.from_angle(a + 1.62) * 9.5
				var d := Vector2.from_angle(a + 1.62 + PI / 2)
				P.tri(t + d * 4.5, t - d * 2.5 + Vector2.from_angle(a + 1.62) * 4.5, t - d * 2.5 - Vector2.from_angle(a + 1.62) * 4.5, STEEL)
			P.circle(Vector2.ZERO, 2.6, GOLD)
		"cleave":
			P.poly(_moon(11.5, 6.5), STEEL)
			P.line(Vector2(-9, 10), Vector2(-3, 4), GOLD, 3.0)
		"vigor", "thorns", "wall":
			var body: Color = {"vigor": Color("#3fae9f"), "thorns": Color("#b0763a"), "wall": Color("#8f98a8")}[id]
			var sh := PackedVector2Array([Vector2(-9, -9), Vector2(0, -11), Vector2(9, -9), Vector2(8, 3), Vector2(0, 11), Vector2(-8, 3)])
			if id == "thorns":
				for a in [-2.6, -1.57, -0.54, 0.45, 2.69]:
					var d := Vector2.from_angle(a)
					P.tri(d * 14.0, d * 7.0 + d.orthogonal() * 3.4, d * 7.0 - d.orthogonal() * 3.4, STEEL)
			P.poly(sh, body)
			if id == "vigor":
				P.line(Vector2(0, -6), Vector2(0, 5), Color.WHITE, 3.0)
				P.line(Vector2(-5.5, -0.5), Vector2(5.5, -0.5), Color.WHITE, 3.0)
			elif id == "wall":
				for y in [-5.0, 0.0, 5.0]:
					P.line(Vector2(-7, y), Vector2(7, y), Color("#4a515e"), 1.5)
				for q in [Vector2(0, -10), Vector2(-3, -5), Vector2(4, -5), Vector2(0, 0)]:
					P.line(q, q + Vector2(0, 5), Color("#4a515e"), 1.5)
		"rain":
			for q in [Vector2(-7, -3), Vector2(0, 2), Vector2(7, -4)]:
				_arrow(P, q + Vector2(3, -8), q + Vector2(-1, 8), STEEL)
		"pierce":
			P.poly(PackedVector2Array([Vector2(1, -10), Vector2(8, -8), Vector2(8, 3), Vector2(1, 10), Vector2(-3, 3), Vector2(-3, -8)]), Color("#8a5b3a"))
			_arrow(P, Vector2(-12, 5), Vector2(12, -4), STEEL)
		"eagle":
			P.poly(PackedVector2Array([Vector2(-12, 0), Vector2(-5, -6.5), Vector2(5, -6.5), Vector2(12, 0), Vector2(5, 6.5), Vector2(-5, 6.5)]), Color.WHITE)
			P.circle(Vector2.ZERO, 5.6, GOLD)
			P.circle(Vector2.ZERO, 2.7, Color("#1d140c"))
		"quake":
			P.poly(PackedVector2Array([Vector2(-7, -11), Vector2(7, -11), Vector2(7, -3), Vector2(-7, -3)]), Color("#b9c2cc"))
			P.line(Vector2(0, -3), Vector2(0, 4), Color("#a8703c"), 3.0)
			for x in [-1.0, 1.0]:
				P.line(Vector2(x * 3, 6), Vector2(x * 7, 10), RED, 2.4)
				P.line(Vector2(x * 7, 10), Vector2(x * 12, 7), RED, 2.4)
		"frost":
			for i in 3:
				var d := Vector2.from_angle(i * PI / 3.0 + PI / 2)
				P.line(-d * 11.0, d * 11.0, ICE, 2.2)
				for e in [-1.0, 1.0]:
					var t: Vector2 = d * 7.0 * e
					P.line(t, t + (d * e).rotated(0.8) * 4.0, ICE, 1.8)
					P.line(t, t + (d * e).rotated(-0.8) * 4.0, ICE, 1.8)
		"spring":
			P.poly(PackedVector2Array([Vector2(0, -12), Vector2(6, -2), Vector2(7.5, 4), Vector2(4, 9.5), Vector2(0, 11), Vector2(-4, 9.5), Vector2(-7.5, 4), Vector2(-6, -2)]), GREEN)
			P.line(Vector2(0, -1), Vector2(0, 7), Color.WHITE, 2.4)
			P.line(Vector2(-4, 3), Vector2(4, 3), Color.WHITE, 2.4)
		"arc":
			P.line(Vector2(-10, 7), Vector2(-1, -7), ICE, 2.6)
			P.line(Vector2(-1, -7), Vector2(9, 3), ICE, 2.6)
			for q in [Vector2(-10, 7), Vector2(-1, -7), Vector2(9, 3)]:
				P.circle(q, 3.6, Color.WHITE)
		"dash":
			for i in 3:
				P.line(Vector2(-12 + i * 2, -5 + i * 5), Vector2(-1 + i * 2, -5 + i * 5), Color(1, 0.6, 0.5, 0.9), 2.0)
			P.tri(Vector2(13, 0), Vector2(1, -8), Vector2(1, 8), STEEL)
		"evade":
			P.ring(Vector2(-3, 0), 8.5, Color(1, 1, 1, 0.4), 2.4)
			P.circle(Vector2(4, 0), 7.5, Color("#d8c4ff"))
		"crit":
			P.ring(Vector2.ZERO, 9.0, RED, 2.4)
			for i in 4:
				var d := Vector2.from_angle(i * PI / 2)
				P.line(d * 5.5, d * 12.5, RED, 2.2)
			P.circle(Vector2.ZERO, 2.8, GOLD)
	P.lit = true
	P.pop()


static func _arrow(P, a: Vector2, b: Vector2, col: Color) -> void:
	var d := (b - a).normalized()
	var o := d.orthogonal()
	P.line(a, b - d * 3.0, Color("#d9a860"), 1.8)
	P.tri(b, b - d * 5.5 + o * 3.0, b - d * 5.5 - o * 3.0, col)


static func _moon(R: float, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 13:
		out.append(Vector2.from_angle(lerpf(-2.5, 0.9, i / 12.0)) * R)
	for i in range(11, 0, -1):
		out.append(Vector2.from_angle(lerpf(-2.5, 0.9, i / 12.0)) * r + Vector2(-2.0, 1.5))
	return out
