extends StyleBox
## Khung kiểu tranh khắc gỗ Đông Hồ: mảng màu có chất giấy dó hoặc vân gỗ, viền mực to nhỏ không đều, màu in hơi lệch khỏi nét.
## Mép cong lệch theo hạt giống `grain` nên mỗi khung một dáng; cùng hạt giống thì các trạng thái của một nút không bị nhảy hình.

const Paper = preload("res://ui/paper.png")
const Wood = preload("res://ui/wood.png")

# Bảng màu của tranh: than lá tre, son, hoa hòe, chàm, lá, điệp
const INK := Color("#2a1b14")
const SOFT := Color("#6b4d36")      # mực loãng, chữ phụ trên giấy
const RED := Color("#b23a26")
const GOLD := Color("#e0a531")
const BLUE := Color("#2f5668")
const GREEN := Color("#55753c")
const CREAM := Color("#f6e9c8")
const SHEET := Color("#f8eac6")
const PLANK := Color("#c89355")
const PLANK_HOT := Color("#e2ae6c")
const PLANK_DARK := Color("#5a3a24")

const STEP := 26.0

var fill := SHEET
var skin: Texture2D = Paper
var ink := INK
## Bề dày viền mực, 0 là không viền.
var pen := 2.2
## Mép lệch tối đa bao nhiêu điểm ảnh.
var rough := 1.3
## Màu in lệch khỏi nét.
var slip := Vector2(1.6, 1.4)
## "" chữ nhật, "left" / "right" biển gỗ có đầu nhọn, "tag" thẻ vát hai góc trên, "ring" chỉ có viền.
var shape := ""
## Nét chỉ mảnh chạy bên trong, cách mép từng này (0: không có), và màu của nó.
var inner := 0.0
var trim := Color(INK, 0.6)
var shadow := 0.22
## Vẽ nở ra ngoài khung từng này (viền chọn).
var swell := 0.0
var grain := 1
var _kept := {}


static func make(col: Color, tex: Texture2D = Paper, seed_value := 1, pad := Vector2(16, 10)) -> StyleBox:
	var s = new()
	s.fill = col
	s.skin = tex
	s.grain = seed_value
	s.content_margin_left = pad.x
	s.content_margin_right = pad.x
	s.content_margin_top = pad.y
	s.content_margin_bottom = pad.y
	return s


## Bản sao đổi vài thuộc tính.
func but(change: Dictionary) -> StyleBox:
	var s = get_script().new()
	for k in ["fill", "skin", "ink", "pen", "rough", "slip", "shape", "inner", "trim", "shadow", "swell", "grain", "content_margin_left", "content_margin_right", "content_margin_top", "content_margin_bottom"]:
		s.set(k, change.get(k, get(k)))
	return s


func _rnd(i: int, k: int) -> float:
	return fposmod(sin((i + 1) * 12.9898 + grain * 78.233 + k * 37.719) * 43758.5453, 1.0) * 2.0 - 1.0


## Các điểm quanh khung, đi theo chiều kim đồng hồ, thụt vào d.
func _edge(size: Vector2, d: float) -> PackedVector2Array:
	var c := minf(4.0, size.y * 0.2)
	var w := size.x - d
	var h := size.y - d
	var tip := minf(size.y * 0.42, 20.0)
	var K := []
	match shape:
		"right":
			K = [Vector2(d + 2, d), Vector2(w - tip, d), Vector2(w, size.y / 2.0), Vector2(w - tip, h), Vector2(d, h - 1), Vector2(d + 4, size.y / 2.0)]
		"left":
			K = [Vector2(w - 2, h), Vector2(d + tip, h), Vector2(d, size.y / 2.0), Vector2(d + tip, d), Vector2(w, d + 1), Vector2(w - 4, size.y / 2.0)]
		"tag":
			K = [Vector2(d + 12, d), Vector2(w - 12, d), Vector2(w, d + 12), Vector2(w, h), Vector2(d, h), Vector2(d, d + 12)]
		_:
			K = [Vector2(d + c, d), Vector2(w - c, d), Vector2(w, d + c), Vector2(w, h - c), Vector2(w - c, h), Vector2(d + c, h), Vector2(d, h - c), Vector2(d, d + c)]
	var out := PackedVector2Array()
	var i := 0
	for k in K.size():
		var a: Vector2 = K[k]
		var b: Vector2 = K[(k + 1) % K.size()]
		var n := maxi(1, int(a.distance_to(b) / STEP))
		var side := (b - a).normalized().orthogonal()
		for j in n:
			out.append(a.lerp(b, float(j) / n) + side * _rnd(i, 0) * rough)
			i += 1
	return out


## Dải viền quanh các điểm pts, rộng w, chỗ đậm chỗ nhạt; hai mép mờ dần cho khỏi răng cưa.
func _stroke(pts: PackedVector2Array, w: float, col: Color, k: int, uneven := 0.35) -> Array:
	var n := pts.size()
	var P := PackedVector2Array()
	var C := PackedColorArray()
	var I := PackedInt32Array()
	var clear := Color(col, 0.0)
	for i in n:
		var a := pts[(i + n - 1) % n]
		var b := pts[(i + 1) % n]
		var u := (pts[i] - a).normalized().orthogonal()
		var v := (b - pts[i]).normalized().orthogonal()
		var m := (u + v).normalized()
		m /= maxf(0.55, m.dot(u))
		var half := w * 0.5 * (1.0 + _rnd(i, k) * uneven)
		for q in [half + 0.55, half - 0.2, -half + 0.2, -half - 0.55]:
			P.append(pts[i] + m * q)
		C.append_array([clear, col, col, clear])
		var s := i * 4
		var t := (i + 1) % n * 4
		for r in 3:
			I.append_array([s + r, s + r + 1, t + r, s + r + 1, t + r + 1, t + r])
	return [P, C, I, PackedVector2Array(), RID()]


## Mảng đặc hình pts (nhìn thấy trọn từ tâm), mép mờ dần, có chất liệu.
func _slab(pts: PackedVector2Array, col: Color, off: Vector2, tex: Texture2D) -> Array:
	var n := pts.size()
	var mid := Vector2.ZERO
	for p in pts:
		mid += p / n
	var P := PackedVector2Array([mid + off])
	var C := PackedColorArray([col])
	var I := PackedInt32Array()
	for i in n:
		var d := (pts[i] - mid).normalized() * 0.6
		P.append(pts[i] + off - d)
		P.append(pts[i] + off + d)
		C.append(col)
		C.append(Color(col, 0.0))
		var s := 1 + i * 2
		var t := 1 + (i + 1) % n * 2
		I.append_array([0, s, t, s, s + 1, t, s + 1, t + 1, t])
	var uv := PackedVector2Array()
	if tex != null:
		var at := Vector2(fposmod(grain * 0.377, 1.0), fposmod(grain * 0.619, 1.0))
		var k := Vector2.ONE * (1.7 if tex == Paper else 2.3) / tex.get_size()
		for p in P:
			uv.append(at + p * k)
	return [P, C, I, uv, tex.get_rid() if tex != null else RID()]


func _build(size: Vector2) -> Array:
	var out := []
	var pts := _edge(size, 0.0)
	if shape == "ring":
		return [_stroke(pts, pen, ink, 1)]
	if shadow > 0.0:
		out.append(_slab(pts, Color(0.10, 0.05, 0.03, shadow * fill.a), Vector2(2.5, 4.5), null))
	if fill.a > 0.0:
		out.append(_slab(pts, fill, slip if pen > 0.0 else Vector2.ZERO, skin))
	if pen > 0.0:
		out.append(_stroke(pts, pen, ink, 1))
	if inner > 0.0:
		out.append(_stroke(_edge(size, inner), 1.0, Color(trim, trim.a * ink.a), 2, 0.6))
	return out


func _draw(ci: RID, rect: Rect2) -> void:
	rect = rect.grow(swell)
	if rect.size.x < 4.0 or rect.size.y < 4.0:
		return
	var key := [rect.size, fill, ink]
	if not _kept.has(key):
		if _kept.size() > 24:
			_kept.clear()
		_kept[key] = _build(rect.size)
	for q in _kept[key]:
		var pts: PackedVector2Array = Transform2D(0.0, rect.position) * (q[0] as PackedVector2Array)
		RenderingServer.canvas_item_add_triangle_array(ci, q[2], pts, q[1], q[3], PackedInt32Array(), PackedFloat32Array(), q[4])


func _get_draw_rect(rect: Rect2) -> Rect2:
	return rect.grow(8.0)
