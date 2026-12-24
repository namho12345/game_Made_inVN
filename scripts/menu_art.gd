extends RefCounted
## Các mảnh trang trí của những trang ngoài trận: nền, logo, cột chỉ đường, khung tranh, sổ, tranh cuộn, triện. Nét vẽ lấy ở ink.gd.

const Lang = preload("res://scripts/lang.gd")
const Woodcut = preload("res://scripts/woodcut.gd")
const Ink = preload("res://scripts/ink.gd")
const Data = preload("res://scripts/data.gd")

const INK := Woodcut.INK


## Nền trang chính: trời vàng, mặt trời, hai lớp đồi, mây trôi.
class Home extends Control:
	func _ready() -> void:
		size = Vector2(Data.W, Data.H)
		mouse_filter = MOUSE_FILTER_IGNORE
		for q in [[90.0, 318.0, 0.9, 1.0], [905.0, 92.0, 1.15, -1.0], [515.0, 70.0, 0.8, 1.0], [892.0, 330.0, 0.75, -1.0]]:
			add_child(Cloud.make(Vector2(q[0], q[1]), q[2], q[3]))

	func _draw() -> void:
		Ink.paper(self, Ink.room, Color("#f3dca6"))
		Ink.sun(self, Vector2(672, 206), 128.0, Color("#cf4a2c"), Color("#eab85a"))
		Ink.hills(self, 452.0, 92.0, Color("#7e9a94"), 1.1)
		Ink.hills(self, 500.0, 70.0, Color("#93a35a"), 4.0)


## Nền lúc chờ tải: mặt trời mọc sau dãy đồi, chừa phần đồi dưới cho tên màn.
class Dawn extends Control:
	func _ready() -> void:
		size = Vector2(Data.W, Data.H)
		mouse_filter = MOUSE_FILTER_IGNORE

	func _draw() -> void:
		Ink.paper(self, Ink.room, Color("#f3dca6"))
		Ink.sun(self, Vector2(480, 288), 138.0, Color("#cf4a2c"), Color("#eab85a"))
		for q in [[250.0, 190.0, 1.1, 1.0], [742.0, 236.0, 1.0, -1.0], [560.0, 340.0, 0.7, 1.0], [70.0, 330.0, 0.9, 1.0], [900.0, 120.0, 0.8, -1.0]]:
			Ink.cloud(self, Vector2(q[0], q[1]), q[2], Color("#f8ecd0"), q[3])
		Ink.hills(self, 440.0, 92.0, Color("#7e9a94"), 1.1)
		Ink.hills(self, 490.0, 60.0, Color("#a9b56c"), 4.0)


## Áng mây trôi chậm qua lại; chỉ vẽ một lần rồi dời chỗ.
class Cloud extends Control:
	var s := 1.0
	var way := 1.0
	var col := Color("#f8ecd0")
	var home := Vector2.ZERO
	var _t := 0.0

	static func make(at: Vector2, scl: float, dir: float, tint := Color("#f8ecd0")) -> Cloud:
		var c := Cloud.new()
		c.home = at
		c.position = at
		c.s = scl
		c.way = dir
		c.col = tint
		c._t = at.x
		c.mouse_filter = MOUSE_FILTER_IGNORE
		return c

	func _process(delta: float) -> void:
		_t += delta
		position.x = home.x + sin(_t * 0.06) * 26.0 * way

	func _draw() -> void:
		Ink.cloud(self, Vector2.ZERO, s, col, way)


## Tờ giấy màu phủ kín màn hình của các trang trong, góc có mây in chìm.
class Leaf extends Control:
	var col := Color.WHITE
	var kind := 0

	static func make(tint: Color, which: int) -> Leaf:
		var c := Leaf.new()
		c.col = tint
		c.kind = which
		c.size = Vector2(Data.W, Data.H)
		c.mouse_filter = MOUSE_FILTER_IGNORE
		return c

	func _draw() -> void:
		Ink.paper(self, Ink.room, col)
		var ink := Color(col.darkened(0.55), 0.34)
		var pale := col.lightened(0.10)
		var spots: Array = [
			[[560, 34, 1.0, 1.0], [30, 600, 1.3, 1.0], [930, 560, 1.4, -1.0]],
			[[330, 36, 1.0, 1.0], [935, 330, 1.2, -1.0], [15, 420, 1.2, 1.0]],
			[[330, 34, 1.0, -1.0], [20, 630, 1.4, 1.0], [945, 600, 1.2, -1.0]],
			[[640, 34, 1.1, 1.0], [890, 30, 0.8, -1.0], [470, 636, 1.2, 1.0]],
			[[640, 36, 1.1, -1.0], [820, 560, 1.7, -1.0], [600, 590, 1.2, 1.0]],
			[[150, 90, 1.6, 1.0], [820, 540, 1.8, -1.0], [860, 110, 1.0, -1.0]],
		][kind % 6]
		for q in spots:
			Ink.cloud(self, Vector2(q[0], q[1]), q[2], pale, q[3], ink)


## Tên game khắc hai dòng, cuối dòng đóng triện.
class Logo extends Control:
	var big: Font

	static func make(f: Font) -> Logo:
		var c := Logo.new()
		c.big = f
		c.mouse_filter = MOUSE_FILTER_IGNORE
		return c

	func _draw() -> void:
		Ink.carve(self, big, Lang.t("Thành Lũy"), Vector2(4, 96), 86, Woodcut.RED, 3.0)
		var w := Ink.carve(self, big, Lang.t("Cuối Cùng"), Vector2(36, 188), 86, Woodcut.RED, 5.1)
		Ink.seal(self, Vector2(36 + w + 26, 170), 17.0)


## Cột chỉ đường trồng bên trái trang chính.
class Post extends Control:
	func _ready() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var pole = Woodcut.make(Color("#a06c3c"), Woodcut.Wood, 8)
		pole.rough = 0.8
		draw_style_box(pole, Rect2(40, 0, 18, 262))
		var cap = Woodcut.make(Woodcut.RED, Woodcut.Wood, 4)
		cap.shadow = 0.0
		draw_style_box(cap, Rect2(34, -7, 30, 12))
		for q in [[-20, -30.0], [-9, -40.0], [2, -28.0], [14, -34.0], [26, -24.0], [36, -30.0]]:   # cụm cỏ ở chân cột
			var foot := Vector2(49 + q[0] * 0.55, 268)
			var tip := Vector2(49 + q[0] * 1.5, 268 + q[1])
			var side := Vector2(5.0, 0)
			var blade := PackedVector2Array([foot - side, tip, foot + side])
			draw_colored_polygon(blade, Woodcut.GREEN if int(q[0]) % 2 == 0 else Color("#7c9a48"))
			draw_polyline(blade, INK, 1.6, true)


## Khung tranh: hai đường mực, đậm ngoài mảnh trong.
class Frame extends Control:
	func _ready() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var s = Woodcut.make(Woodcut.SHEET, Woodcut.Paper, 17)
		s.shape = "ring"
		s.pen = 5.0
		s.rough = 0.8
		draw_style_box(s, Rect2(Vector2.ZERO, size))
		draw_rect(Rect2(Vector2(6.5, 6.5), size - Vector2(13, 13)), Color(Woodcut.CREAM, 0.75), false, 1.6)


## Cuốn sổ mở: hai trang giấy, gáy ở giữa, mép dưới thấy các tờ sau.
class Book extends Control:
	func _ready() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var half := size.x / 2.0
		var cover = Woodcut.make(Color("#8a3a2a"), Woodcut.Paper, 12)
		draw_style_box(cover, Rect2(Vector2(0, 2), size - Vector2(0, 0)))
		for i in 3:
			var leaf = Woodcut.make(Woodcut.SHEET.darkened(0.12 - i * 0.05), Woodcut.Paper, 20 + i)
			leaf.shadow = 0.0
			leaf.pen = 1.5
			draw_style_box(leaf, Rect2(8 + i, 8, half - 9 - i, size.y - 14 - i * 3))
			draw_style_box(leaf, Rect2(half + 1, 8, half - 9 - i, size.y - 14 - i * 3))
		for i in 14:   # giấy cong tối dần vào gáy
			var a := 0.16 * pow(1.0 - i / 14.0, 1.6)
			draw_rect(Rect2(half - 2 - i * 2.4, 10, 2.4, size.y - 22), Color(0.25, 0.13, 0.05, a))
			draw_rect(Rect2(half + 1 + i * 2.4, 10, 2.4, size.y - 22), Color(0.25, 0.13, 0.05, a))
		draw_line(Vector2(half, 7), Vector2(half, size.y - 9), INK, 2.4, true)


## Mặt trời sau lưng nhân vật.
class Disc extends Control:
	var col := Color.WHITE
	var r := 90.0

	static func make(tint: Color, radius: float) -> Disc:
		var c := Disc.new()
		c.col = tint
		c.r = radius
		c.mouse_filter = MOUSE_FILTER_IGNORE
		return c

	func _draw() -> void:
		draw_circle(Vector2(r + 2, r + 2), r, col.lerp(Woodcut.SHEET, 0.35), true, -1.0, true)
		draw_arc(Vector2(r, r), r, 0, TAU, 64, INK, 2.2, true)


## Đường kẻ mực, đậm giữa nhạt hai đầu.
class Rule extends Control:
	var seed_value := 0

	static func make(w: float, which := 0) -> Rule:
		var c := Rule.new()
		c.seed_value = which
		c.custom_minimum_size = Vector2(w, 5)
		c.mouse_filter = MOUSE_FILTER_IGNORE
		return c

	func _draw() -> void:
		var pts := PackedVector2Array()
		for i in 25:
			pts.append(Vector2(size.x * i / 24.0, size.y / 2.0 + sin(i * 0.9 + seed_value * 2.0) * 0.7))
		Ink.brush(self, pts, 2.0, Color(INK, 0.75))


## Một bức trong bộ tứ bình: trục gỗ trên, giấy, trục gỗ dưới, dây treo.
class Scroll extends Control:
	func _ready() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_polyline(PackedVector2Array([Vector2(46, 12), Vector2(size.x / 2.0, -10), Vector2(size.x - 46, 12)]), INK, 1.6, true)
		var sheet = Woodcut.make(Woodcut.SHEET, Woodcut.Paper, int(position.x) % 83 + 3)
		sheet.rough = 1.0
		draw_style_box(sheet, Rect2(8, 12, size.x - 16, size.y - 22))
		var rod = Woodcut.make(Woodcut.PLANK, Woodcut.Wood, 6)
		rod.rough = 0.6
		var knob = Woodcut.make(Woodcut.RED, Woodcut.Paper, 9)
		knob.shadow = 0.0
		for y in [5.0, size.y - 16.0]:
			draw_style_box(rod, Rect2(4, y, size.x - 8, 13))
			draw_style_box(knob, Rect2(-3, y - 2, 11, 17))
			draw_style_box(knob, Rect2(size.x - 8, y - 2, 11, 17))


## Tranh chân dung tướng: giấy màu riêng, mặt trời, mây, mặt đất.
class Print extends Control:
	var col := Color.WHITE
	var kind := 0

	static func make(tint: Color, which: int) -> Print:
		var c := Print.new()
		c.col = tint
		c.kind = which
		c.clip_contents = false
		c.mouse_filter = MOUSE_FILTER_IGNORE
		return c

	func _draw() -> void:
		var sheet = Woodcut.make(Woodcut.SHEET, Woodcut.Paper, 50 + kind)
		sheet.pen = 2.6
		draw_style_box(sheet, Rect2(Vector2.ZERO, size))
		var r := Rect2(10, 10, size.x - 20, size.y - 104)
		Ink.paper(self, r, col)
		var c := Vector2(r.get_center().x, r.position.y + 140)
		draw_circle(c + Vector2(2, 2), 104.0, Color("#cf4a2c").lerp(col, 0.12), true, -1.0, true)
		draw_arc(c, 104.0, 0, TAU, 72, INK, 2.4, true)
		var ground := PackedVector2Array()
		for i in 21:
			var x := r.position.x + r.size.x * i / 20.0
			ground.append(Vector2(x, r.end.y - 52.0 + 7.0 * sin(i * 0.5 + kind)))
		var body := ground.duplicate()
		body.append(r.end)
		body.append(Vector2(r.position.x, r.end.y))
		draw_colored_polygon(body, Color("#8f9d52"))
		draw_polyline(ground, INK, 2.2, true)
		Ink.cloud(self, Vector2(r.position.x + 84, r.end.y - 86), 0.62, Color("#f8ecd0"), 1.0)
		Ink.cloud(self, Vector2(r.end.x - 70, r.position.y + 62), 0.55, Color("#f8ecd0"), -1.0)
		draw_rect(r, INK, false, 2.2)


## Tên khắc to, canh giữa.
class Name extends Control:
	var big: Font
	var text := ""
	var fs := 40

	static func make(f: Font, s: String, font_size: int) -> Name:
		var c := Name.new()
		c.big = f
		c.text = s
		c.fs = font_size
		c.mouse_filter = MOUSE_FILTER_IGNORE
		return c

	func _draw() -> void:
		var w := big.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + text.length() * fs * 0.012
		Ink.carve(self, big, text, Vector2((size.x - w) / 2.0, size.y * 0.72), fs, Woodcut.RED, text.length())


## Dấu triện chữ nhật có chữ, đóng nghiêng.
class Stamp extends Control:
	var big: Font
	var text := ""
	var fs := 20

	static func make(f: Font, s: String, font_size: int) -> Stamp:
		var c := Stamp.new()
		c.big = f
		c.text = s
		c.fs = font_size
		c.mouse_filter = MOUSE_FILTER_IGNORE
		return c

	func _draw() -> void:
		var w := big.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_set_transform(Vector2(w / 2.0 + 10, 18), 0.09)
		var s = Woodcut.make(Woodcut.RED, Woodcut.Paper, 14)
		s.pen = 0.0
		s.shadow = 0.0
		draw_style_box(s, Rect2(-w / 2.0 - 10, -17, w + 20, 34))
		draw_rect(Rect2(-w / 2.0 - 6.5, -13.5, w + 13, 27), Woodcut.CREAM, false, 1.4)
		draw_string(big, Vector2(-w / 2.0, fs * 0.34), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Woodcut.CREAM)
		draw_set_transform(Vector2.ZERO)
