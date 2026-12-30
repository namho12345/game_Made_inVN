extends Control
## Các trang ngoài trận (trang chính, chọn màn, tướng, trụ, quái, thành tựu, cài đặt) và các bảng trong trận: tạm dừng, cài đặt, kết trận, chờ dựng bản đồ.
## Kiểu tranh Đông Hồ: khung và nút ở woodcut.gd, nền và trang trí ở menu_art.gd, hình 3D in mộc bản ở showcase.gd.
## Dùng nút thật của Godot nên đi được bằng bàn phím và có viền khi chọn.

const Lang = preload("res://scripts/lang.gd")
const Data = preload("res://scripts/data.gd")
const Levels = preload("res://scripts/levels.gd")
const Heroes = preload("res://scripts/heroes.gd")
const Painter = preload("res://scripts/painter.gd")
const Arts = preload("res://scripts/arts.gd")
const Spells = preload("res://scripts/spells.gd")
const Emblems = preload("res://scripts/view/emblems3d.gd")
const TrailMap = preload("res://scripts/trail_map.gd")
const Feats = preload("res://scripts/feats.gd")
const Toast = preload("res://scripts/toast.gd")
const Stats = preload("res://scripts/stats.gd")
const Woodcut = preload("res://scripts/woodcut.gd")
const Ink = preload("res://scripts/ink.gd")
const Art = preload("res://scripts/menu_art.gd")
const Showcase = preload("res://scripts/showcase.gd")
const Gfx = preload("res://scripts/gfx.gd")
const Dare = preload("res://scripts/dare.gd")
const Luck = preload("res://scripts/luck.gd")
const Bond = preload("res://scripts/bond.gd")

const INK := Woodcut.INK
const SOFT := Woodcut.SOFT
const RED := Woodcut.RED
const GOLD := Woodcut.GOLD
const BLUE := Woodcut.BLUE
const GREEN := Woodcut.GREEN
const CREAM := Woodcut.CREAM
const HARD := Color("#c8442a")

## Kiểu nút: màu nền, màu lúc trỏ vào, chất liệu, màu chữ.
const LOOKS := {
	"plank": [Woodcut.PLANK, Woodcut.PLANK_HOT, true, INK],
	"red": [RED, Color("#cc4c33"), true, CREAM],
	"gold": [GOLD, Color("#efbd52"), false, INK],
	"sheet": [Woodcut.SHEET, Color("#fff6dc"), false, INK],
}
## Màu giấy nền của từng trang.
const TINT := {"levels": Color("#c9b07a"), "heroes": Color("#dca84e"), "towers": Color("#9aa863"), "spells": Color("#c08a5a"), "foes": Color("#5a7280"), "feats": Color("#b9583c"), "intro": Color("#c9b07a"), "kit": Color("#b7a26a"), "dares": Color("#7f8fa0")}

var game
var _box: Control
var _shade: ColorRect
var _show: Showcase
## Đang ở màn hình nào: "menu", "levels", "heroes", "spells", "towers", "pause", "settings", "graphics", "privacy", "foes", "feats", "dares", "intro", "unfinished", "end", "luck", "play", "loading".
var page := "loading"
## Con quái đang xem trong sổ tay.
var _foe := ""
## Tướng đang xem chi tiết ở trang Tướng.
var _look := ""
## Thắng xong thì ghé trang Tướng để nâng cấp: đây là màn kế tiếp, cho nút Đi tiếp. -1 là đang không giữa hai màn.
var _next := -1
## Chiêu đang xem ở trang Chiêu.
var _spell := "meteor"
## Loại trụ đang xem ở trang Trụ, và dạng đang xem hình (0–2: cấp, 3–4: nhánh).
var _tower := "archer"
## Vừa bấm nâng cột thứ mấy (trang Tướng, trang Chiêu), để dựng lại màn hình thì viền chọn vẫn nằm ở nút đó.
var _raised := -1
var _region := -1
## Trang vừa đứng trước khi bị hỏi về ván đang dở: bấm Hủy thì về đó.
var _came := "levels"
## Màn đang hiện ở tờ giấy bên phải bản đồ.
var _tapped := -1
## Vừa từ trang khác sang (chứ không phải dựng lại trang đang mở): chỉ lúc đó biển gỗ mới đung đưa.
var _fresh := true
var _info: VBoxContainer
## Nút vào màn đang xem, chỉ có khi chơi bằng ngón tay.
var _go: Button


func _ready() -> void:
	size = Vector2(Data.W, Data.H)
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_repeat = TEXTURE_REPEAT_ENABLED
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	theme = _make_theme()
	_show = Showcase.new()
	add_child(_show)
	_shade = ColorRect.new()
	_shade.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_shade)
	_box = Control.new()
	_box.set_anchors_preset(PRESET_FULL_RECT)
	_box.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_box)
	_loading(Lang.t("Đang tải..."))


## Viền chọn khi đi bằng bàn phím.
func _focus_ring(shape := "") -> StyleBox:
	var s = Woodcut.make(Color(0, 0, 0, 0))
	s.shape = "ring"
	s.ink = RED if shape == "" else Color("#fff3c9")
	s.pen = 3.4
	s.rough = 0.8
	s.swell = 4.0
	return s


func _make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = game.font
	t.default_font_size = 18
	t.set_color("font_color", "Label", INK)
	t.set_constant("line_spacing", "Label", 0)
	t.set_stylebox("panel", "PanelContainer", Woodcut.make(Woodcut.SHEET, Woodcut.Paper, 5, Vector2(24, 20)))
	var ring := _focus_ring()
	t.set_stylebox("focus", "Button", ring)
	t.set_stylebox("focus", "HSlider", ring)
	t.set_stylebox("focus", "CheckButton", ring)
	var track = Woodcut.make(Color("#d3b98a"), Woodcut.Paper, 3, Vector2(2, 5))
	track.shadow = 0.0
	track.pen = 1.6
	track.rough = 0.6
	t.set_stylebox("slider", "HSlider", track)
	var fill = track.but({"fill": RED, "skin": Woodcut.Wood})
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	t.set_icon("grabber", "HSlider", _knob(false))
	t.set_icon("grabber_highlight", "HSlider", _knob(true))
	t.set_icon("checked", "CheckButton", _tick(true))
	t.set_icon("unchecked", "CheckButton", _tick(false))
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(st, "CheckButton", INK)
	for st in ["normal", "hover", "pressed", "hover_pressed"]:
		t.set_stylebox(st, "CheckButton", StyleBoxEmpty.new())
	var tip = Woodcut.make(Woodcut.SHEET, Woodcut.Paper, 9, Vector2(10, 5))
	tip.pen = 1.6
	t.set_stylebox("panel", "TooltipPanel", tip)
	t.set_color("font_color", "TooltipLabel", INK)
	t.set_font_size("font_size", "TooltipLabel", 15)
	return t


## Vẽ một hình nhỏ thành ảnh: shade(p) trả về màu tại điểm p, lấy trung bình 3×3 cho mịn.
static func _stamp_image(w: int, h: int, shade: Callable) -> ImageTexture:
	var im := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var sum := Vector4.ZERO
			for k in 9:
				var c: Color = shade.call(Vector2(x + (k % 3 + 0.5) / 3.0, y + (k / 3 + 0.5) / 3.0))
				sum += Vector4(c.r * c.a, c.g * c.a, c.b * c.a, c.a) / 9.0
			im.set_pixel(x, y, Color(sum.x / sum.w, sum.y / sum.w, sum.z / sum.w, sum.w) if sum.w > 0.0 else Color(0, 0, 0, 0))
	return ImageTexture.create_from_image(im)


## Ô đánh dấu: khung mực, đã bật thì đóng triện đỏ có dấu tích.
static func _tick(on: bool) -> ImageTexture:
	return _stamp_image(30, 30, func(p: Vector2) -> Color:
		var d := maxf(absf(p.x - 15.0 + sin(p.y * 0.4) * 0.5), absf(p.y - 15.0 + sin(p.x * 0.5) * 0.5))
		if d > 13.0:
			return Color(0, 0, 0, 0)
		if d > 10.6:
			return INK
		if not on:
			return Color("#fbf1d6")
		var a := Geometry2D.get_closest_point_to_segment(p, Vector2(9, 15.5), Vector2(13.4, 20.0)).distance_to(p)
		var b := Geometry2D.get_closest_point_to_segment(p, Vector2(13.4, 20.0), Vector2(21.5, 9.5)).distance_to(p)
		return CREAM if minf(a, b) < 1.9 else RED)


## Núm kéo: đồng tiền có lỗ vuông.
static func _knob(hot: bool) -> ImageTexture:
	return _stamp_image(28, 28, func(p: Vector2) -> Color:
		var q := p - Vector2(14, 14)
		var hole := maxf(absf(q.x), absf(q.y))
		if q.length() > 13.0 or hole < 2.6:
			return Color(0, 0, 0, 0) if q.length() > 13.0 else Color("#7a3a1c")
		return INK if q.length() > 11.0 or hole < 4.4 else (Color("#f3c65c") if hot else GOLD))


# ---------------------------------------------------------------- mảnh ghép

## Cỡ màn hình vừa đổi: dựng lại trang chính (hình 3D to theo màn hình), trang khác chỉ cần vẽ lại nền.
func refit() -> void:
	if page == "menu":
		_fresh = false
		_main()
	elif page == "settings" and game.screen != "play":
		_settings()
	elif page == "graphics" and game.screen != "play":
		_graphics()
	elif page == "privacy" and game.screen != "play":
		_privacy()
	else:
		_shade.position = Ink.room.position
		_shade.size = Ink.room.size
		for c in _box.get_children():
			if c is Art.Leaf or c is Art.Dawn:
				c.queue_redraw()


## Dọn trang cũ. shade: độ tối phủ lên trận đang chơi; < 0 là trang kín, cảnh 3D phía sau khỏi vẽ.
func _clear(shade: float) -> void:
	for c in _box.get_children():
		c.queue_free()
	_show.rest()
	_shade.position = Ink.room.position
	_shade.size = Ink.room.size
	_shade.color = Color(0.07, 0.04, 0.03, maxf(0.0, shade))
	_shade.mouse_filter = MOUSE_FILTER_STOP if shade != 0.0 else MOUSE_FILTER_IGNORE
	if DisplayServer.get_name() != "headless":
		get_viewport().disable_3d = shade < 0.0


func _label(text: String, fs: int, col := INK, big := false) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	if big:
		l.add_theme_font_override("font", game.big)
	return l


## Nhãn canh trái, tự xuống dòng trong bề ngang w (0: một dòng).
func _left(text: String, fs: int, col := INK, big := false, w := 0.0) -> Label:
	var l := _label(text, fs, col, big)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	if w > 0.0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = w
	return l


func _put(c: Control, at: Vector2, area := Vector2.ZERO, into: Control = null) -> Control:
	(into if into != null else _box).add_child(c)
	c.position = at
	if area != Vector2.ZERO:
		c.size = area
	return c


## Mặc áo cho nút: ván gỗ, sơn son, giấy hoa hòe (đang chọn) hoặc giấy dó.
func _dress(b: Button, look: String, shape := "", pad := Vector2(16, 8)) -> void:
	var q: Array = LOOKS[look]
	var base = Woodcut.make(q[0], Woodcut.Wood if q[2] else Woodcut.Paper, absi(hash(b.text + shape)) % 97 + 1, pad)
	base.shape = shape
	b.add_theme_stylebox_override("normal", base)
	b.add_theme_stylebox_override("hover", base.but({"fill": q[1]}))
	b.add_theme_stylebox_override("pressed", base.but({"fill": q[0].darkened(0.14), "shadow": 0.0}))
	b.add_theme_stylebox_override("disabled", base.but({"fill": Color("#c4b28c"), "skin": Woodcut.Paper, "ink": Color(INK, 0.45), "shadow": 0.0}))
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(st, q[3])
	b.add_theme_color_override("font_disabled_color", Color("#6d5c45"))
	if look == "plank":   # mực đen trên vân gỗ sẫm: chừa viền sáng quanh chữ, kẻo thớ gỗ trông như nét gạch
		b.add_theme_color_override("font_outline_color", Color("#dcae72"))
		b.add_theme_constant_override("outline_size", 6)


func _button(text: String, act: Callable, look := "plank", w := 260.0, fs := 21) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(w, 46)
	b.size_flags_horizontal = SIZE_SHRINK_CENTER
	b.add_theme_font_override("font", game.big)
	b.add_theme_font_size_override("font_size", fs)
	_dress(b, look)
	b.pressed.connect(func():
		game.sfx.play("select")
		act.call())
	b.mouse_entered.connect(func(): game.sfx.play("hover", 0.03, 0.0, -4.0))
	return b


## Thẻ bấm được: giấy dó, đang chọn thì giấy vàng viền đậm, chưa mở khóa thì giấy xám.
func _card(act: Callable, on: bool, open: bool, seed_text: String) -> Button:
	var b := _button("", act, "gold" if on else "sheet", 0.0)
	var base = Woodcut.make(GOLD if on else (Woodcut.SHEET if open else Color("#c3b18a")), Woodcut.Paper, absi(hash(seed_text)) % 97 + 1, Vector2(4, 4))
	base.pen = 3.2 if on else 1.9
	b.add_theme_stylebox_override("normal", base)
	b.add_theme_stylebox_override("hover", base.but({"fill": Color("#efbd52") if on else (Color("#fff6dc") if open else Color("#cdbb94"))}))
	b.add_theme_stylebox_override("pressed", base.but({"shadow": 0.0}))
	b.add_theme_stylebox_override("disabled", base.but({"shadow": 0.0, "ink": Color(INK, 0.5)}))
	return b


## Biểu tượng tướng, trụ, quái qua mực in; ghost: chỉ in bóng (chưa gặp, chưa mở khóa).
func _icon(key: String, side: float, ghost := Color(0, 0, 0, 0)) -> TextureRect:
	var pic := TextureRect.new()
	pic.texture = game.icons.atlas(key)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2(side, side)
	pic.mouse_filter = MOUSE_FILTER_IGNORE
	pic.texture_repeat = TEXTURE_REPEAT_DISABLED
	var k := "%d/%d/%s" % [int(side), game.icons.cell(key), ghost]
	if not _mats.has(k):
		_mats[k] = Showcase.print_mat(game.icons.cell(key) / side, 1.5 if side > 50.0 else 1.1, 0.55, ghost)
	pic.material = _mats[k]
	return pic

var _mats := {}


## Hình to đang bày trong khung 3D.
func _print_of(at: Vector2, area: Vector2, px: float, ghost := Color(0, 0, 0, 0)) -> TextureRect:
	var pic := TextureRect.new()
	pic.texture = _show.get_texture()
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_SCALE
	pic.mouse_filter = MOUSE_FILTER_IGNORE
	pic.texture_repeat = TEXTURE_REPEAT_DISABLED
	var k := "to%.1f/%s" % [px, ghost]
	if not _mats.has(k):
		_mats[k] = Showcase.print_mat(px, 2.6, 1.0, ghost)
	pic.material = _mats[k]
	_put(pic, at, area)
	return pic


## Độ mịn của hình 3D: đang để mức đồ hoạ thấp thì vẽ nhỏ lại.
func _px() -> float:
	return 2.0 if game.look.full else (1.0 if game.look.res in [540, 720] else 1.4)


func _sheet(at: Vector2, area: Vector2, seed_value := 5, col := Woodcut.SHEET, pad := Vector2(18, 14)) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.mouse_filter = MOUSE_FILTER_IGNORE
	pc.add_theme_stylebox_override("panel", Woodcut.make(col, Woodcut.Paper, seed_value, pad))
	_put(pc, at, area)
	return pc


func _column_box(gap := 6) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	v.mouse_filter = MOUSE_FILTER_IGNORE
	return v


func _row_box(gap := 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	h.mouse_filter = MOUSE_FILTER_IGNORE
	return h


## Tờ giấy giữa màn hình chứa một cột nội dung; có tên thì đóng biển gỗ đỏ lên mép trên.
func _panel(items: Array, w := 380.0, gap := 12, title := "", board := "red") -> void:
	var cc := CenterContainer.new()
	cc.set_anchors_preset(PRESET_FULL_RECT)
	cc.mouse_filter = MOUSE_FILTER_IGNORE
	_box.add_child(cc)
	var stack := _column_box(-20)
	cc.add_child(stack)
	var pc := PanelContainer.new()
	pc.custom_minimum_size.x = w
	var sb = Woodcut.make(Woodcut.SHEET, Woodcut.Paper, 7, Vector2(30, 24))
	sb.pen = 3.0
	sb.inner = 6.0
	pc.add_theme_stylebox_override("panel", sb)
	if title != "":
		sb.content_margin_top = 40
		var top := PanelContainer.new()
		top.add_theme_stylebox_override("panel", Woodcut.make(LOOKS[board][0], Woodcut.Wood, 11, Vector2(34, 5)))
		top.size_flags_horizontal = SIZE_SHRINK_CENTER
		top.add_child(_label(title, 32, LOOKS[board][3], true))
		top.z_index = 1
		stack.add_child(top)
	stack.add_child(pc)
	var v := _column_box(gap)
	pc.add_child(v)
	for i in items:
		v.add_child(i)
	# điện thoại thì bảng to lên theo cỡ nút, miễn còn nằm gọn trong màn hình
	var need := stack.get_combined_minimum_size()
	var k := clampf(minf((game.edge.size.y - 16.0) / need.y, (game.edge.size.x - 16.0) / need.x), 1.0, game.ui)
	cc.pivot_offset = Vector2(Data.W, Data.H) / 2.0
	cc.scale = Vector2(k, k)


func _focus(b: Control) -> void:
	b.call_deferred("grab_focus", true)


func _spacer(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = h
	c.mouse_filter = MOUSE_FILTER_IGNORE
	return c


func _loading(text: String, more := "") -> void:
	page = "loading"
	_clear(1.0)
	_put(Art.Dawn.new(), Vector2.ZERO)
	var v := _column_box(4)
	_put(v, Vector2(0, 508), Vector2(Data.W, 100))
	v.add_child(_label(text, 44, INK, true))
	if more != "":
		v.add_child(_label(more, 19, INK))


## Trang kín: giấy màu, biển "Về" bên trái, tên trang, và vài biển sang trang khác bên phải.
func _open_page(title: String, links := []) -> void:
	_clear(-1.0)
	var dark: bool = page in ["foes", "feats"]
	_put(Art.Leaf.make(TINT[page], TINT.keys().find(page)), Vector2.ZERO)
	var back_to := _button(Lang.t("Về"), func(): game.go_screen("menu"), "plank", 88.0, 20)
	_put(back_to, Vector2(20, 9), Vector2(88, 42))
	_dress(back_to, "plank", "left", Vector2(14, 4))
	_put(_left(title, 34, CREAM if dark else INK, true), Vector2(124, 5))
	var x: float = Data.W - 20.0
	if _next >= 0:   # đang giữa hai màn: nâng xong thì đi tiếp, khỏi vòng qua trang Chọn màn
		links = links.map(func(q): return ["", Lang.t("Đi tiếp")] if q[0] == "levels" else q)
	for q in links:
		var wide := maxf(92.0, ceilf(game.big.get_string_size(Lang.t(q[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x) + 46.0)
		x -= wide + 8.0
		var look := "red" if q[0] == "" else "plank"
		var b := _button(q[1], func():
			if q[0] == "":
				_play(_next)
			else:
				game.go_screen(q[0]), look, wide, 19)
		_put(b, Vector2(x, 9), Vector2(wide, 42))
		_dress(b, look, "right", Vector2(14, 4))
		if q[0] in ["heroes", "spells"] and page == "levels":
			_count(b)


## Con dấu đỏ ghi số điểm nâng cấp chưa dùng, đóng ở góc nút.
func _count(b: Control) -> void:
	var n: int = game.save.points()
	if n > 0:
		_put(Dot.make(str(n), game.font), Vector2(b.size.x - 26, -8), Vector2(26, 26), b)


## Số điểm còn lại và nút lấy lại điểm, ở góc phải trên của trang Tướng, trang Chiêu.
func _purse(name: String, spent: int, reset: Callable, right: float) -> void:
	var left: int = game.save.points()
	var tag := _sheet(Vector2(right - 178, 11), Vector2(178, 38), 21, GOLD if left > 0 else Woodcut.SHEET, Vector2(8, 4))
	tag.add_child(_label(Lang.t("Điểm nâng cấp: %d") % left, 18))
	if spent > 0:
		var b := _button(Lang.t("Đặt lại"), reset, "sheet", 0.0, 17)
		b.tooltip_text = Lang.t("Hoàn lại %d điểm của %s") % [spent, Lang.t(name)]
		_put(b, Vector2(right - 178 - 98, 11), Vector2(90, 38))


# ---------------------------------------------------------------- màn hình

## Phím Esc ở các màn menu: lùi một bước. Trả về false nếu ở đây Esc không có việc gì.
func back() -> bool:
	match page:
		"settings":
			_leave_settings()
		"graphics":
			_leave_graphics()
		"privacy":
			_settings()
		"unfinished":
			show_screen(_came)
		"luck":
			pass   # phải chọn một lộc, hoặc về trang chính rồi chọn sau
		"kit":
			show_screen("dares" if game.mode in Dare.MODES else "levels")
		"levels", "heroes", "spells", "towers", "foes", "feats", "dares", "intro", "end":
			game.go_screen("menu")
		_:
			return false
	return true


func show_screen(name: String) -> void:
	_fresh = page != name
	page = name
	if not name in ["heroes", "spells", "towers"]:
		_next = -1
	match name:
		"menu":
			_main()
		"levels":
			_levels()
		"heroes":
			_heroes()
		"spells":
			_spells()
		"towers":
			_towers()
		"pause":
			_pause()
		"foes":
			_foes()
		"feats":
			_feats()
		"dares":
			_dares()
		"settings":
			_settings()
		"graphics":
			_graphics()
		"privacy":
			_privacy()
		"luck":
			_luck()
		_:
			_clear(0.0)


## Mọi trang đi tới được từ trang chính; trừ trang đầu, mỗi trang là một biển gỗ trên cột chỉ đường.
const TABS := [["menu", "Trang chính"], ["levels", "Chọn màn"], ["heroes", "Tướng"], ["spells", "Chiêu"], ["towers", "Trụ"], ["foes", "Quái"], ["feats", "Thành tựu"], ["settings", "Cài đặt"], ["dares", "Thử thách"]]
## Chỗ đóng biển: hai bên cột, cao thấp và nghiêng khác nhau.
const BOARDS := [[Rect2(40, 344, 152, 46), -1.6], [Rect2(206, 357, 118, 44), 2.2], [Rect2(74, 400, 118, 44), 1.4], [Rect2(206, 413, 104, 43), -1.8], [Rect2(48, 455, 144, 44), -1.0], [Rect2(206, 468, 124, 43), 1.6], [Rect2(70, 511, 122, 43), 1.2], [Rect2(206, 523, 128, 43), -1.4]]


## Màn xa nhất đang mở.
func _newest() -> int:
	return mini(game.save.open_count(), Levels.count()) - 1


## Cảnh cổng làng với hai tướng đang chọn.
func _village() -> void:
	_put(Art.Home.new(), Vector2.ZERO)
	var area := Ink.room.size
	_show.home(game.save.heroes.map(_suit), area, _px())
	_print_of(Ink.room.position, area, _px())


func _main() -> void:
	_clear(-1.0)
	_village()
	_put(Art.Logo.make(game.big), Vector2(36, 24))
	_put(Art.Post.new(), Vector2(150, 330))
	var play: Button
	if game.save.battle.is_empty():
		play = _button(Lang.t("Chơi màn %d") % (_newest() + 1), func():
			game.mode = ""
			_play(_newest()), "red", 0.0, 30)
		_put(play, Vector2(52, 254), Vector2(262, 66))
	else:
		play = _button(_go_on(), _resume, "red", 0.0, 27)
		for st in ["normal", "hover", "pressed"]:   # chữ dời lên, nhường chỗ cho dòng ghi đợt
			play.get_theme_stylebox(st).content_margin_bottom = 24
		_put(play, Vector2(52, 254), Vector2(262, 66))
		_put(_label(_battle_line(), 16, CREAM), Vector2(0, 38), Vector2(262, 20), play)
	for i in BOARDS.size():
		var q: Array = TABS[i + 1]
		var r: Rect2 = BOARDS[i][0]
		var b := _button(q[1], func(): game.go_screen(q[0]), "plank", 0.0, 21)
		_dress(b, "plank", "left" if i % 2 == 0 else "right", Vector2(14, 4))
		_put(b, r.position, r.size)
		b.pivot_offset = r.size / 2.0
		b.rotation_degrees = BOARDS[i][1]
		if _fresh:   # biển vừa đóng lên còn rung
			b.rotation_degrees += 9.0 if i % 2 == 0 else -9.0
			var tw := b.create_tween()
			tw.tween_property(b, "rotation_degrees", BOARDS[i][1], 0.9 + i * 0.07).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		if q[0] in ["heroes", "spells"]:   # hai trang này tiêu chung điểm
			_count(b)
		if q[0] == "dares" and _waiting():
			_put(Dot.make("!", game.font), Vector2(b.size.x - 22, -8), Vector2(26, 26), b)
	if game.phone:   # điện thoại thoát bằng nút Back hoặc nút Home
		_focus(play)
		return
	var out := _button(Lang.t("Thoát"), func(): get_tree().quit(), "sheet", 0.0, 17)
	_put(out, Vector2(20, 590), Vector2(84, 36))
	_focus(play)


# ---------------------------------------------------------------- chọn màn

const MODES := [["", "Thường", ""], ["hard", "Khó", "có quái tinh nhuệ, trùm nổi giận sớm, ít vàng hơn, thắng lần đầu được 1 điểm nâng cấp"], ["endless", "Vô tận", "không giới hạn đợt, cứ 5 đợt được hái một lộc"]]


## Hàng thẻ trên chọn vùng, dưới là bản đồ của vùng đó (bấm nút tròn là chơi), bên phải là thông tin màn đang trỏ vào, dưới cùng chọn mức chơi.
func _levels() -> void:
	page = "levels"
	if game.mode in Dare.MODES:
		game.mode = ""
	var regions := Levels.regions()
	if _region < 0:
		_region = Levels.get_level(_newest()).region
	_open_page(Lang.t("Chọn màn"), [["towers", Lang.t("Trụ")], ["spells", Lang.t("Chiêu")], ["heroes", Lang.t("Tướng")]])
	var wide := 640.0 / regions.size()
	for r in regions.size():
		var got := 0
		for i in regions[r].levels:
			got += game.save.stars_of(i)
		var on := r == _region
		var b := _button(regions[r].name, func():
			_region = r
			_levels(), "gold" if on else "sheet", 0.0, 16 if regions[r].name.length() < 12 else 13)
		_dress(b, "gold" if on else "sheet", "tag", Vector2(4, 3))
		var y := 62.0 if on else 70.0
		_put(b, Vector2(24 + r * wide + 2, y), Vector2(wide - 4, 128 - y))
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		for st in ["normal", "hover", "pressed"]:
			b.get_theme_stylebox(st).content_margin_bottom = 40
			b.get_theme_stylebox(st).content_margin_top = 0
		var tally := _label(Lang.t("%d/%d sao") % [got, regions[r].levels.size() * 3], 15, INK if on else SOFT)
		_put(tally, Vector2(0, 34 if on else 31), Vector2(wide - 4, 20), b)
		tally.mouse_filter = MOUSE_FILTER_IGNORE
	var pc := _sheet(Vector2(682, 62), Vector2(Data.W - 24 - 682, 500), 31, Woodcut.SHEET, Vector2(14, 14))
	_info = _column_box(6)
	pc.add_child(_info)
	var pick := _trail_map(regions[_region])
	var row := _row_box(8)
	_put(row, Vector2(24, 574), Vector2(640, 48))
	for q in MODES:
		var b := _button(q[1], func():
			game.mode = q[0]
			_levels(), "gold" if q[0] == game.mode else "sheet", 0.0)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.tooltip_text = q[2]
		row.add_child(b)
		if pick == null and q[0] == game.mode:
			_focus(b)
	if game.touch:
		_go = _button("", func(): _play(_tapped), "red", 0.0, 22)
		_put(_go, Vector2(682, 574), Vector2(254, 48))
	if pick == null:
		_describe(regions[_region].levels[0])
	else:
		_describe(pick.num - 1)
		_focus(pick)


## Bản đồ của một vùng cùng các nút màn. Trả về nút nên chọn sẵn: màn đang tới, không có thì màn xa nhất chơi được.
func _trail_map(region: Dictionary) -> Button:
	var list: Array = region.levels
	var at := -1
	for k in list.size():
		if game.save.unlocked(list[k]):
			at = k
	var map = TrailMap.make(region.theme, list.size(), at if at >= 0 else 0)
	_put(map, Vector2(24, 122))
	var pick: Button = null
	for k in list.size():
		var i: int = list[k]
		var b = TrailMap.Stop.make(i + 1, Levels.get_level(i).boss, game.big)
		b.disabled = not (game.save.unlocked(i) and mode_for(i) == game.mode)
		b.stars = game.save.stars_of(i)
		b.hard = game.save.hard_won(i)
		b.next = not b.disabled and i == _newest() and b.stars == 0
		b.position = map.spots[k] - b.mid()
		b.pressed.connect(func():
			game.sfx.play("select")
			if game.touch and _tapped != i:   # ngón tay không trỏ trước để xem được: chạm lần đầu là xem, lần nữa mới vào
				_describe(i)
			else:
				_play(i))
		b.gui_input.connect(func(e):
			if game.touch and b.disabled and e is InputEventMouseButton and e.pressed:
				_describe(i))
		b.mouse_entered.connect(func():
			game.sfx.play("hover", 0.03, 0.0, -4.0)
			_describe(i))
		b.focus_entered.connect(_describe.bind(i))
		map.add_child(b)
		if not b.disabled:
			pick = b
	map.link()
	_put(Art.Frame.new(), Vector2(24, 122), Vector2(TrailMap.WIDE, TrailMap.TALL))
	return pick


## Tờ giấy bên phải bản đồ, đổi theo màn đang trỏ vào.
func _describe(i: int) -> void:
	if not is_instance_valid(_info):
		return
	for c in _info.get_children():
		_info.remove_child(c)
		c.queue_free()
	_tapped = i
	var m := Levels.get_level(i)
	var open: bool = game.save.unlocked(i)
	if is_instance_valid(_go):
		_go.text = Lang.t("Chơi màn %d") % (i + 1)
		_go.disabled = not open or mode_for(i) != game.mode
	var pic: Control = MiniMap.make(m, open)
	pic.custom_minimum_size.y = 148
	_info.add_child(pic)
	var rows := [["%d. %s" % [m.num, Lang.t(m.name)], 23, INK if open else SOFT, true]]
	if not open:
		rows.append([Lang.t("Chưa mở khóa"), 17, RED])
	elif mode_for(i) != game.mode:
		rows.append([Lang.t("Thắng mức Thường để mở"), 17, RED])
	else:
		rows.append(null)
	if open:
		for q in MODES:   # chuột thì rê vào nút mức chơi là thấy, ngón tay thì không
			if game.touch and q[0] == game.mode and q[2] != "":
				rows.append([q[2], 15, SOFT])
		rows.append([Lang.t("%d đợt, %d đường, %d ô xây") % [m.waves.size(), m.paths.size(), m.slots.size()], 16, INK])
		var more: Array = ([Lang.t("Có trùm")] if m.boss else []) + Levels.rules(m)
		if not more.is_empty():
			rows.append(["\n".join(more), 16, BLUE])
		if game.save.hard_won(i):
			rows.append([Lang.t("Đã thắng mức Khó"), 16, HARD])
		elif game.mode == "hard" and mode_for(i) == "hard":
			rows.append([Lang.t("Thắng lần đầu: +%d điểm nâng cấp") % game.save.HARD_POINT, 16, BLUE])
		if game.save.battle_level() == i:
			rows.append([Lang.t("Đang đánh dở: %s") % _battle_line(), 16, RED])
		if game.save.best_of(i) > 0:
			rows.append([Lang.t("Kỷ lục Vô tận: đợt %d") % game.save.best_of(i), 16, INK])
	for q in rows:
		if q == null:
			_info.add_child(Stars.make(game.save.stars_of(i), 13.0, game.save.hard_won(i)))
			continue
		var l := _label(q[0], q[1], q[2], q.size() > 3)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 224
		l.size.x = 224   # biết trước bề ngang thì chiều cao đúng ngay, bảng không giật
		_info.add_child(l)
	if open:
		_info.add_child(_who_comes(m))
	# màn nhiều luật và nhiều loại quái: thu bản đồ nhỏ lại cho cả bảng vừa khung
	var over: float = _info.get_parent().get_combined_minimum_size().y - TrailMap.TALL
	if over > 0.0:
		pic.custom_minimum_size.y -= ceilf(over)


## Các loại quái có trong màn; loại chưa gặp thì chỉ thấy bóng.
func _who_comes(m: Dictionary) -> Control:
	var kinds := Data.ENEMIES.keys().filter(func(k): return m.waves.any(func(w): return w.any(func(g): return g.t == k)))
	var grid := GridContainer.new()
	grid.columns = ceili(kinds.size() / ceilf(kinds.size() / 6.0))
	grid.size_flags_horizontal = SIZE_SHRINK_CENTER
	grid.size_flags_vertical = SIZE_EXPAND | SIZE_SHRINK_END
	grid.add_theme_constant_override("h_separation", 1)
	grid.add_theme_constant_override("v_separation", 0)
	for k in kinds:
		var met: bool = game.save.seen.has(k)
		var pic := _icon(k, 36.0, Color(0, 0, 0, 0) if met else Color("#a08a66"))
		pic.mouse_filter = MOUSE_FILTER_PASS
		pic.tooltip_text = Data.ENEMIES[k].name if met else Lang.t("Chưa gặp")
		grid.add_child(pic)
	return grid


# ---------------------------------------------------------------- sổ tay quái

## Cuốn sổ mở: trang trái là các loại quái, trang phải là con đang xem.
func _foes() -> void:
	page = "foes"
	var seen: Dictionary = game.save.seen
	var kinds: Array = Data.ENEMIES.keys()
	if _foe == "" or not seen.has(_foe):
		_foe = ""
		for k in kinds:
			if seen.has(k):
				_foe = k
				break
	_open_page(Lang.t("Quái"))
	_put(Art.Book.new(), Vector2(18, 62), Vector2(924, 562))
	_put(_label(Lang.t("Đã gặp %d/%d") % [kinds.filter(func(k): return seen.has(k)).size(), kinds.size()], 24, SOFT, true), Vector2(130, 534), Vector2(326, 30))
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	_put(grid, Vector2(42, 82))
	var first: Button = null
	for k in kinds:
		var b := _foe_card(k, seen.has(k))
		grid.add_child(b)
		if k == _foe:
			first = b
	_foe_detail()
	if first != null:
		_focus(first)


func _foe_card(k: String, met: bool) -> Button:
	var b := _card(func():
		_foe = k
		_foes(), k == _foe, met, k)
	b.custom_minimum_size = Vector2(78, 84)
	b.disabled = not met
	var pic := _icon(k, 58.0, Color(0, 0, 0, 0) if met else Color("#8d7854"))
	_put(pic, Vector2(10, 1), Vector2(58, 58), b)
	var boss: bool = Data.ENEMIES[k].get("boss", false)
	var l := _label(Data.ENEMIES[k].name if met else "?", 13 if met else 18, RED if met and boss else (INK if met else SOFT))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_constant_override("line_spacing", -4)
	_put(l, Vector2(1, 55), Vector2(76, 28), b)
	return b


func _foe_detail() -> void:
	if _foe == "":
		_put(_label(Lang.t("Chưa gặp quái nào"), 24, SOFT, true), Vector2(500, 300), Vector2(420, 40))
		return
	var d: Dictionary = Data.ENEMIES[_foe]
	_put(Art.Disc.make(Color("#d98a52") if not d.get("boss", false) else RED, 108.0), Vector2(604, 80))
	var area := Vector2(340, 284)
	_show.person(_foe, area, _px())
	_print_of(Vector2(542, 68), area, _px())
	var v := _column_box(4)
	_put(v, Vector2(508, 346), Vector2(406, 262))
	v.add_child(_label(d.name, 32, RED if d.get("boss", false) else INK, true))
	v.add_child(_label(d.desc, 18, SOFT))
	var pace: String = Lang.t("rất nhanh") if d.spd >= 75 else (Lang.t("nhanh") if d.spd >= 55 else (Lang.t("trung bình") if d.spd >= 38 else Lang.t("chậm")))
	var hit: String = "0" if d.atk[1] == 0 else "%d-%d" % d.atk
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 1)
	v.add_child(grid)
	for q in [[Lang.t("Máu"), "%d" % d.hp], [Lang.t("Giáp"), "%d%%" % roundi(d.armor * 100)], [Lang.t("Sát thương"), hit], [Lang.t("Kháng phép"), "%d%%" % roundi(d.mres * 100)],
			[Lang.t("Tốc độ"), pace], [Lang.t("Thưởng"), Lang.t("%d vàng") % d.gold], [Lang.t("Lọt thành"), Lang.t("-%d mạng") % d.life]]:
		grid.add_child(_left(q[0], 16, SOFT, false, 84))
		grid.add_child(_left(q[1], 17, INK, false, 88))
	v.add_child(Art.Rule.make(406))
	for s in foe_tips(d):
		var l := _left(s, 16, BLUE, false, 400)
		v.add_child(l)


## Kiểu đánh thêm của trùm khi còn nửa máu.
const RAGES := {"rocks": "ném đá vào chỗ đông quân", "charge": "lao thẳng, không chặn được", "raise": "dựng dậy quái chết gần đó",
	"venom": "phun vũng độc", "melt": "giảm giáp, làm bỏng quân đứng gần, nện đất khóa trụ",
	"roots": "rễ trồi lên trói trụ, quật quân đứng gần"}


## Mẹo khắc chế, suy thẳng từ chỉ số nên đổi cân bằng thì chữ tự đúng theo.
static func foe_tips(d: Dictionary) -> Array:
	var out := []
	if d.has("dig"):
		out.append(Lang.t("Dưới đất thì không bắn trúng, không chặn được"))
	if d.has("freeze"):
		out.append(Lang.t("Đóng băng một trụ %s giây, mỗi %d giây một lần") % [Lang.num(d.freeze[1]), d.freeze[2]])
	if d.has("ward"):
		out.append(Lang.t("Khiên băng đỡ %d%% đòn bắn, không đỡ được đòn đánh gần") % roundi(d.ward[1] * 100))
		out.append(Lang.t("Đạn nổ phá khiên nhanh gấp đôi"))
	if d.has("split"):
		out.append(Lang.t("Tách thành %d %s") % [d.split[1], Lang.t(Data.ENEMIES[d.split[0]].name)])
	if d.has("rise"):
		out.append(Lang.t("Gục rồi %s giây sau bật dậy với %d%% máu, đang bỏng thì không") % [Lang.num(d.rise[0]), roundi(d.rise[1] * 100)])
	if d.has("blink"):
		out.append(Lang.t("Mỗi %d giây vụt qua lính chặn") % int(d.blink[1]))
	if d.has("ram"):
		out.append(Lang.t("Lấy đà rồi lao thẳng, bị choáng thì đứt đà"))
	if d.get("dry", false):
		out.append(Lang.t("Sợ lửa: cháy mất máu gấp rưỡi"))
	if d.has("rage"):
		out.append(Lang.t("Còn nửa máu: ") + Lang.t(RAGES[d.rage.k]))
	if d.get("flying", false):
		out.append(Lang.t("Lính và Máy Bắn Đá không đánh được"))
		out.append(Lang.t("Chỉ bay ra ban đêm"))
	if d.armor >= 0.4:
		out.append(Lang.t("Nên dùng Tháp Pha Lê, Nỏ Thần"))
	if d.mres >= 0.4:
		out.append(Lang.t("Không nên dùng Tháp Pha Lê"))
	if d.has("dodge"):
		out.append(Lang.t("Né %d%% sát thương vật lý") % roundi(d.dodge * 100))
	if d.has("heal"):
		out.append(Lang.t("Hồi máu cho quái xung quanh, trừ quái trúng độc"))
	if d.has("summon"):
		out.append(Lang.t("%d giây gọi %d %s") % [d.summon[2], d.summon[1], Lang.t(Data.ENEMIES[d.summon[0]].name)])
	if d.has("stomp"):
		out.append(Lang.t("Làm choáng lính và tướng xung quanh"))
	if d.has("regen"):
		out.append(Lang.t("Hồi %d máu mỗi giây, trúng độc thì không hồi") % d.regen)
	if d.has("burst"):
		out.append(Lang.t("Nổ khi chết"))
	if d.get("fireproof", false):
		out.append(Lang.t("Miễn nhiễm cháy, nước gây gấp đôi sát thương"))
	return out.slice(0, 4)


# ---------------------------------------------------------------- thành tựu

## Bộ tranh bốn bức: tên bức, hình vẽ trên đầu, các thành tựu thuộc bức đó.
const SCROLLS := [
	["Thắng màn", "archer_2", ["win5", "win15", "win_all", "star10", "star_all", "hard5", "hard20"]],
	["Diệt quái", "ogre", ["kill100", "kill1000", "kill5000", "boss_all", "boss25", "hunt3", "hunt6"]],
	["Giữ thành", "hero_son", ["clean1", "clean10", "awake", "wave20", "wave35", "dare1", "dare7"]],
	["Bày trận", "hero_nguyet", ["heroes", "forms", "one", "no_spell", "bonds"]],
]


func _feats() -> void:
	_open_page(Lang.t("Thành tựu"))
	var sv = game.save
	_put(_left(Lang.t("Đã đạt %d/%d") % [Feats.LIST.filter(func(q): return sv.feats.has(q[0])).size(), Feats.LIST.size()], 19, CREAM), Vector2(300, 19))
	var rest: Array = Feats.LIST.filter(func(q): return not SCROLLS.any(func(s): return s[2].has(q[0])))
	for i in SCROLLS.size():
		var s: Array = SCROLLS[i]
		var list: Array = Feats.LIST.filter(func(q): return s[2].has(q[0]))
		if i == SCROLLS.size() - 1:
			list.append_array(rest)   # thành tựu thêm sau này chưa xếp bức nào thì vào bức cuối
		var at := Vector2(22 + i * 232, 64)
		_put(Art.Scroll.new(), at, Vector2(220, 122 + list.size() * 60))
		_put(_icon(s[1], 84.0), at + Vector2(10, 20), Vector2(84, 84))
		_put(_left(s[0], 23, INK, true), at + Vector2(96, 46))
		_put(Art.Rule.make(180, i), at + Vector2(20, 103))
		for k in list.size():
			var q: Array = list[k]
			var p: Array = Feats.progress(sv, q)
			_put(FeatLine.make(game.font, game.big, Lang.t(q[1]), p[0], p[1], q[3], sv.feats.has(q[0])), at + Vector2(16, 110 + k * 60))
	for b in _box.find_children("*", "Button", true, false):   # trang này chỉ có nút Về
		if not b.is_queued_for_deletion():
			_focus(b)


# ---------------------------------------------------------------- thử thách mỗi ngày, săn trùm

## Hôm nay còn thử thách chưa thắng.
func _waiting() -> bool:
	return Dare.daily_open(game.save) and not game.save.dares.has(Dare.today())


## Hai tờ yết thị đặt cạnh nhau: thử thách của hôm nay và săn trùm.
func _dares() -> void:
	_open_page(Lang.t("Thử thách"))
	var a := _notice_board(24.0, Lang.t("Thử thách hôm nay"), 41)
	var b := _notice_board(486.0, Lang.t("Săn trùm"), 53)
	var sv = game.save
	var first: Button = null
	var q := Dare.daily(sv)
	if q.is_empty():
		var shut := MiniMap.make(Levels.get_level(Dare.DAILY_FROM - 1), false)
		shut.custom_minimum_size = Vector2(300, 176)
		shut.size_flags_horizontal = SIZE_SHRINK_CENTER
		a.add_child(shut)
		_locked(a, Dare.DAILY_FROM, Lang.t("Mỗi ngày một màn với một luật lạ. Thắng được điểm nâng cấp."))
	else:
		var i := Levels.index_of(q.id)
		var m := Dare.board(i, "daily", q)
		var pic := MiniMap.make(m)
		pic.custom_minimum_size = Vector2(300, 176)
		pic.size_flags_horizontal = SIZE_SHRINK_CENTER
		a.add_child(pic)
		a.add_child(_label("%d. %s" % [m.num, Lang.t(m.name)], 18, SOFT))
		a.add_child(_label(Lang.t(Dare.RULES[q.rule].name), 30, RED, true))
		a.add_child(_wide(Lang.t(Dare.RULES[q.rule].about), 18))
		if q.rule == "few":
			var row := _row_box(14)
			row.alignment = BoxContainer.ALIGNMENT_CENTER
			for k in m.towers:
				var pot := _icon(k + "_0", 58.0)
				pot.tooltip_text = Lang.t(Data.TOWERS[k].name)
				row.add_child(pot)
			a.add_child(row)
		var done: bool = sv.dares.has(q.day)
		a.add_child(_label(Lang.t("Hôm nay đã thắng. Mai có thử thách khác.") if done else Lang.t("Thắng: +%d điểm nâng cấp") % sv.DARE_POINT, 18, BLUE))
		var row_of := Dare.streak(sv.dares)
		a.add_child(WeekRow.make(game.font, Dare.week(sv.dares)))
		if not sv.dares.is_empty():
			a.add_child(_label(Lang.t("Thắng liền %d ngày, tổng cộng %d ngày") % [row_of, sv.dares.size()] if row_of > 1 else Lang.t("Đã thắng %d ngày") % sv.dares.size(), 16, RED if row_of > 1 else SOFT))
		var over: float = a.get_parent().get_combined_minimum_size().y - 474.0   # chật thì thu hình bản đồ lại
		if over > 0.0:
			pic.custom_minimum_size.y -= ceilf(over)
		first = _button(Lang.t("Chơi lại") if done else Lang.t("Nhận thử thách"), _take_dare.bind("daily"), "sheet" if done else "red", 0.0, 24)
		_put(first, Vector2(24 + 95, 556), Vector2(260, 52))
	b.add_child(HuntRow.make(self, 118.0, sv.hunt.n, 3))
	if not Dare.hunt_open(sv):
		_locked(b, Dare.HUNT_FROM, Lang.t("Sáu con trùm nối đuôi nhau trong một đêm giông, con sau trâu hơn con trước."))
	else:
		b.add_child(_wide(Lang.t("Sáu con trùm nối đuôi nhau trong một đêm giông, con sau trâu hơn con trước."), 18))
		b.add_child(_label(Lang.t("Kỷ lục: %d/%d trùm") % [sv.hunt.n, Dare.bosses()] if sv.hunt.n > 0 else Lang.t("Chưa đi săn lần nào"), 20, INK, true))
		if sv.hunt.t > 0:
			b.add_child(_label(Lang.t("Hạ đủ nhanh nhất: %s") % Stats.clock(sv.hunt.t), 17, BLUE))
		var go := _button(Lang.t("Đi săn"), _take_dare.bind("hunt"), "red", 0.0, 24)
		_put(go, Vector2(486 + 95, 556), Vector2(260, 52))
		if first == null:
			first = go
	if first == null:
		for x in _box.find_children("*", "Button", true, false):
			if not x.is_queued_for_deletion():
				first = x
				break
	_focus(first)


## Tờ yết thị ở mép trái x, trả về cột để xếp chữ vào.
func _notice_board(x: float, title: String, seed_value: int) -> VBoxContainer:
	var pc := _sheet(Vector2(x, 66), Vector2(450, 474), seed_value, Woodcut.SHEET, Vector2(20, 14))
	var v := _column_box(8)
	pc.add_child(v)
	v.add_child(_label(title, 26, INK, true))
	v.add_child(Art.Rule.make(400, seed_value))
	return v


func _wide(text: String, fs: int) -> Label:
	var l := _label(text, fs)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 400
	l.size.x = 400
	return l


func _locked(v: Control, level: int, about: String) -> void:
	v.add_child(_wide(about, 18))
	v.add_child(_label(Lang.t("Thắng màn %d để mở") % level, 20, RED, true))


## Vào thử thách hôm nay hoặc đi săn. Đang có ván dở thì hỏi trước.
func _take_dare(kind: String) -> void:
	var go := func():
		game.mode = kind
		game.dare = (Dare.daily(game.save) if kind == "daily" else Dare.hunt(game.save)).duplicate(true)
		_start(Levels.index_of(game.dare.id))
	if game.save.battle.is_empty():
		go.call()
	else:
		_came = "dares"
		_unfinished(Lang.t("Bỏ ván đó, nhận thử thách") if kind == "daily" else Lang.t("Bỏ ván đó, đi săn trùm"), go)


## Bảy ngày gần nhất: ngày nào thắng thử thách thì đóng dấu, hôm nay viền đậm.
class WeekRow extends Control:
	const DAYS := ["CN", "T2", "T3", "T4", "T5", "T6", "T7"]
	var font: Font
	var days: Array

	static func make(f: Font, list: Array) -> WeekRow:
		var c := WeekRow.new()
		c.font = f
		c.days = list
		c.custom_minimum_size = Vector2(300, 42)
		c.size_flags_horizontal = SIZE_SHRINK_CENTER
		c.mouse_filter = MOUSE_FILTER_IGNORE
		return c

	func _draw() -> void:
		for i in days.size():
			var c := Vector2(size.x * (i + 0.5) / days.size(), 13)
			var now: bool = i == days.size() - 1
			draw_circle(c, 11.0, RED if days[i][1] else Color(INK, 0.10), true, -1.0, true)
			draw_arc(c, 11.0, 0, TAU, 32, INK if now else Color(INK, 0.45), 2.6 if now else 1.4, true)
			if days[i][1]:
				draw_polyline([c + Vector2(-5, 0), c + Vector2(-1.5, 4), c + Vector2(5.5, -4.5)], CREAM, 2.6, true)
			Ink.write(self, font, Lang.t(DAYS[days[i][0]]), Vector2(c.x, 34), 13, INK if now else SOFT, "center")


## Các con trùm theo thứ tự ra trận: con đã hạ thì đóng dấu, con chưa gặp thì chỉ thấy bóng.
class HuntRow extends GridContainer:
	static func make(menus, side: float, felled: int, wide := 6) -> HuntRow:
		var c := HuntRow.new()
		c.columns = wide
		c.size_flags_horizontal = SIZE_SHRINK_CENTER
		c.add_theme_constant_override("h_separation", 6)
		c.add_theme_constant_override("v_separation", 4)
		for i in Dare.bosses():
			var k: String = Dare.HUNT[i][-1].t
			var met: bool = menus.game.save.seen.has(k)
			var pic: TextureRect = menus._icon(k, side, Color(0, 0, 0, 0) if met else Color("#a08a66"))
			pic.mouse_filter = MOUSE_FILTER_PASS
			pic.tooltip_text = Lang.t(Data.ENEMIES[k].name) if met else Lang.t("Chưa gặp")
			c.add_child(pic)
			if i < felled:
				var d := side * 0.34
				menus._put(Tick.new(), Vector2(side - d, side - d), Vector2(d, d), pic)
		return c


# ---------------------------------------------------------------- tướng

## Mức chơi dùng được ở màn i: chưa thắng màn đó thì chỉ có mức thường.
func mode_for(i: int) -> String:
	return game.mode if game.save.modes_open(i) and not game.mode in Dare.MODES else ""


## Vào màn i với hai tướng đang chọn. Lần đầu tới một vùng thì hiện lời mở đầu trước.
func _play(i: int) -> void:
	if not game.save.battle.is_empty():
		_came = "levels"
		_unfinished(Lang.t("Bỏ ván đó, chơi màn %d") % (i + 1), _go_to.bind(i))
	else:
		_go_to(i)


func _go_to(i: int) -> void:
	game.mode = mode_for(i)
	var r: int = Levels.get_level(i).region
	if r < STORY.size() and not game.save.been_to(r):
		_intro(i)
	else:
		_start(i)


## Bên trái là tranh tướng đang xem, bên phải là chỉ số và ba chiêu, dưới cùng là năm tướng để chọn.
func _heroes() -> void:
	page = "heroes"
	var sv = game.save
	var stars: int = sv.total_stars()
	sv.heroes = Heroes.clean_pick(sv.heroes, stars)
	if _look == "":
		_look = sv.heroes[0]
	_open_page(Lang.t("Tướng"), [["levels", Lang.t("Chọn màn")], ["spells", Lang.t("Chiêu")]])
	_hero_print(stars)
	_hero_detail()
	var h := _row_box(10)
	_put(h, Vector2(24, 508), Vector2(Data.W - 48, 112))
	for id in Heroes.ORDER:
		var b := _hero_card(id, stars)
		h.add_child(b)
		if id == _look:
			_focus(b)


## Bộ giáp tướng này đang mặc.
func _suit(id: String) -> String:
	return Heroes.suit(id, game.save.ranks_of(id))

var _dressed := false   # vừa lên cấp được thay giáp


func _hero_print(stars: int) -> void:
	var d: Dictionary = Heroes.HEROES[_look]
	var open := Heroes.unlocked(_look, stars)
	var at := Vector2(24, 64)
	var area := Vector2(290, 430)
	_put(Art.Print.make(Color(d.col).lerp(Color("#e9cf96"), 0.35) if open else Color("#c3b18a"), Heroes.ORDER.find(_look)), at, area)
	var window := area - Vector2(20, 104)
	_show.person(_suit(_look), window, _px(), _dressed)
	_dressed = false
	_print_of(at + Vector2(10, 10), window, _px(), Color(0, 0, 0, 0) if open else Color("#6f5d43"))
	_put(Art.Name.make(game.big, Lang.t(d.name), 44), at + Vector2(0, area.y - 88), Vector2(area.x, 56))
	_put(_label(d.role, 19, INK), at + Vector2(0, area.y - 36), Vector2(area.x, 26))
	if game.save.heroes.has(_look):
		_put(Art.Stamp.make(game.big, Lang.t("Ra trận"), 21), at + Vector2(area.x - 108, 18))


func _hero_card(id: String, stars: int) -> Button:
	var d: Dictionary = Heroes.HEROES[id]
	var open := Heroes.unlocked(id, stars)
	var on: bool = game.save.heroes.has(id)
	var b := _card(func(): _toggle_hero(id), on, open, id)
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 112)
	_put(_icon(_suit(id), 84.0, Color(0, 0, 0, 0) if open else Color("#8d7854")), Vector2(0, 12), Vector2(84, 84), b)
	var v := _column_box(1)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	_put(v, Vector2(86, 6), Vector2(90, 100), b)
	v.add_child(_left(d.name, 17, INK if open else SOFT, true))
	v.add_child(_left(Lang.t("Cấp %d") % Heroes.level(game.save.ranks_of(id)) if open else d.role, 16, SOFT))
	v.add_child(_left(Lang.t("Ra trận") if on else (Lang.t("Bấm để chọn") if open else Lang.t("Cần %d sao") % d.stars), 16, RED if on or not open else BLUE))
	return b


## Chọn thêm một tướng; đã đủ thì người chọn trước nhất nhường chỗ. Tướng chưa mở khoá chỉ xem được chiêu.
func _toggle_hero(id: String) -> void:
	_raised = -1
	_look = id
	_take_hero(id)
	_heroes()


func _take_hero(id: String) -> void:
	var sv = game.save
	if Heroes.unlocked(id, sv.total_stars()) and not sv.heroes.has(id):
		sv.heroes.append(id)
		while sv.heroes.size() > Heroes.PICK:
			sv.heroes.pop_front()
		sv.store()


## Bảng số nhỏ: hàng đầu và cột đầu là tên, còn lại là số. wide: bề ngang cột tên.
func _table(rows: Array, wide := 58.0, fs := 17) -> GridContainer:
	var g := GridContainer.new()
	g.columns = rows[0].size()
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 1)
	for y in rows.size():
		for x in rows[y].size():
			var head: bool = x == 0 or y == 0
			var l := _label(rows[y][x], fs - 1 if head else fs, SOFT if head else INK)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			if x == 0:
				l.custom_minimum_size.x = wide
				l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			else:
				l.size_flags_horizontal = SIZE_EXPAND_FILL
			g.add_child(l)
	return g


## Nút nâng một thứ lên bậc kế. why khác rỗng = đang khoá, ghi lý do lên nút.
func _raise_button(i: int, r: int, top: bool, why: String, can: bool, act: Callable) -> Button:
	var text := Lang.t("Nâng (%d điểm)") % (r + 1)
	if why != "":
		text = why
	elif top:
		text = Lang.t("Tối đa")
	elif not can:
		text = Lang.t("Cần %d điểm") % (r + 1)
	var b := _button(text, act, "red", 128.0, 17)
	b.custom_minimum_size.y = 42
	b.size_flags_vertical = SIZE_SHRINK_CENTER
	b.disabled = not can
	if _raised == i and can:
		_focus(b)
	return b


## Chỉ số và ba chiêu của tướng đang xem.
func _hero_detail() -> void:
	var d: Dictionary = Heroes.HEROES[_look]
	var sv = game.save
	var ranks: Array = sv.ranks_of(_look)
	_purse(d.name, Heroes.cost(ranks), func():
		sv.reset_skills(_look)
		_heroes(), Data.W - 264.0)
	var pc := _sheet(Vector2(326, 64), Vector2(Data.W - 24 - 326, 430), 41, Woodcut.SHEET, Vector2(20, 12))
	var v := _column_box(7)
	pc.add_child(v)
	var top := _row_box(10)
	var say := _left(d.desc, 20, INK, true)
	say.size_flags_horizontal = SIZE_EXPAND_FILL
	top.add_child(say)
	var ahead := Heroes.SUIT_AT.filter(func(at): return at > Heroes.level(ranks))
	top.add_child(_left(Lang.t("Nâng một bậc là lên một cấp") if ahead.is_empty() else Lang.t("Lên cấp %d được thay giáp mới") % ahead[0], 16, SOFT))
	v.add_child(top)
	var rows := [["", Lang.t("Máu"), Lang.t("Giáp"), Lang.t("Sát thương"), Lang.t("Tốc độ đánh"), Lang.t("Tầm đánh")]]
	var lv := Heroes.level(ranks)
	for more in [0, 1] if lv < Heroes.MAX_LEVEL else [0]:
		var t := Heroes.stats(_look, ranks, more)
		rows.append([Lang.t("Cấp %d") % (lv + more), str(roundi(t.hp)), "%d%%" % roundi(t.armor * 100), "%d-%d" % t.dmg, Lang.t("%s giây") % Lang.num(t.rate), str(roundi(t.range)) if t.range > 0 else Lang.t("Cận chiến")])
	v.add_child(_table(rows))
	var why: String = "" if Heroes.unlocked(_look, sv.total_stars()) else Lang.t("Cần %d sao") % d.stars
	for i in 3:
		v.add_child(Art.Rule.make(564, i))
		var s: Dictionary = d.skills[i]
		var r: int = ranks[i]
		var row := _row_box(14)
		row.custom_minimum_size.y = 88
		v.add_child(row)
		row.add_child(SkillBadge.make(s.id, Color(Emblems.DISC[s.id])))
		var mid := _column_box(1)
		mid.size_flags_horizontal = SIZE_EXPAND_FILL
		mid.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(mid)
		var head := _row_box(10)
		mid.add_child(head)
		head.add_child(_left(s.name, 21, INK, true))
		head.add_child(_left(Lang.t("Hồi chiêu %d giây") % s.cd if i == 0 else Lang.t("Bị động"), 16, RED if i == 0 else GREEN))
		mid.add_child(_left(Heroes.info(s, r) if r > 0 else Lang.t("Chưa học"), 17, INK, false, 330))
		if r < Heroes.SKILL_MAX:
			mid.add_child(_left(Lang.t("Bậc %d: %s") % [r + 1, Heroes.info(s, r + 1)], 16, BLUE, false, 330))
		var side := _column_box(6)
		side.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(side)
		side.add_child(Pips.make(r))
		side.add_child(_raise_button(i, r, r >= Heroes.SKILL_MAX, why, sv.can_raise(_look, i), _raise.bind(i)))


func _raise(i: int) -> void:
	var was := _suit(_look)
	if game.save.raise_skill(_look, i):
		_dressed = _suit(_look) != was
		game.sfx.play("levelup", 0.2, 0.0)
		game.sfx.speak(Heroes.HEROES[_look].voice + "_levelup", 0)
	_raised = i
	_heroes()
	_raised = -1


# ---------------------------------------------------------------- chiêu

## Cột trái là năm chiêu; bên phải là một tờ giấy: hai nhánh nâng của chiêu đang xem, nâng bằng điểm như tướng.
func _spells() -> void:
	page = "spells"
	_open_page(Lang.t("Chiêu"), [["levels", Lang.t("Chọn màn")], ["heroes", Lang.t("Tướng")]])
	var v := _column_box(10)
	_put(v, Vector2(24, 64), Vector2(236, 556))
	for k in Data.ABIL:
		var b := _spell_card(k)
		v.add_child(b)
		if k == _spell:
			_focus(b)
	_spell_detail()


func _spell_badge(k: String, side: float) -> Control:
	return SkillBadge.make("reinf_call" if k == "reinf" else k, Color(Data.ABIL[k].col), side)


func _spell_card(k: String) -> Button:
	var sv = game.save
	var open: bool = sv.spell_open(k)
	var b := _card(func():
		_spell = k
		_spells(), k == _spell, open, k)
	b.size_flags_vertical = SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(236, 100)
	var pic := _spell_badge(k, 70.0)
	pic.modulate = Color.WHITE if open else Color(0.62, 0.55, 0.45)
	_put(pic, Vector2(12, 16), Vector2(70, 70), b)
	var t := _column_box(1)
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	_put(t, Vector2(94, 2), Vector2(136, 98), b)
	t.add_child(_left(Data.ABIL[k].name, 19, INK if open else SOFT, true))
	if not open:
		t.add_child(_left(Lang.t("Mở ở màn %d") % Data.ABIL[k].from, 15, RED))
	elif sv.spells.has(k):
		var q: Array = sv.spells[k]
		t.add_child(_left(Lang.t(Spells.LIST[k][q[0]].name) + Lang.t(" bậc %d") % q[1], 15, BLUE))
	else:
		t.add_child(_left(Lang.t("Chưa nâng"), 15, SOFT))
	return b


func _spell_detail() -> void:
	var a: Dictionary = Data.ABIL[_spell]
	var sv = game.save
	var mine: Array = sv.spells.get(_spell, [-1, 0])
	_purse(a.name, Spells.cost(mine[1]), func():
		sv.reset_spell(_spell)
		_spells(), Data.W - 264.0)
	var pc := _sheet(Vector2(276, 64), Vector2(Data.W - 24 - 276, 556), 47, Woodcut.SHEET, Vector2(22, 14))
	var v := _column_box(8)
	pc.add_child(v)
	var head := _row_box(12)
	v.add_child(head)
	head.add_child(_left(a.name, 28, INK, true))
	var wait := _left(Lang.t("Hồi chiêu %d giây") % a.cd, 17, RED)
	wait.size_flags_vertical = SIZE_SHRINK_END
	head.add_child(wait)
	v.add_child(_left(a.desc, 18, INK, false, 600))
	v.add_child(_left(Lang.t("Chọn một trong hai nhánh. Muốn đổi nhánh thì bấm Đặt lại, điểm được hoàn đủ."), 16, SOFT, false, 600))
	for i in 2:
		v.add_child(Art.Rule.make(612, i))
		var q: Dictionary = Spells.LIST[_spell][i]
		var r: int = sv.spell_rank(_spell, i)
		var shut: bool = mine[0] == 1 - i   # đã theo nhánh kia
		var row := _row_box(14)
		row.size_flags_vertical = SIZE_EXPAND_FILL
		row.modulate.a = 0.6 if shut else 1.0
		v.add_child(row)
		var pic := SkillBadge.make("art_" + q.id, Color(a.col), 76.0)
		pic.size_flags_vertical = SIZE_SHRINK_CENTER
		row.add_child(pic)
		var mid := _column_box(3)
		mid.size_flags_horizontal = SIZE_EXPAND_FILL
		mid.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(mid)
		mid.add_child(_left(q.name, 22, INK, true))
		for n in range(1, Spells.MAX + 1):   # bậc đã có màu mực, bậc kế màu xanh, còn xa thì nhạt
			mid.add_child(_left(Lang.t("Bậc %d: %s") % [n, Spells.info(q, n)], 16, INK if n <= r else (BLUE if n == r + 1 and not shut else SOFT), false, 325))
		var side := _column_box(6)
		side.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(side)
		side.add_child(Pips.make(r, Spells.MAX))
		var why := ""
		if not sv.spell_open(_spell):
			why = Lang.t("Mở ở màn %d") % a.from
		elif shut:
			why = Lang.t("Đã theo nhánh kia")
		side.add_child(_raise_button(i, r, r >= Spells.MAX, why, sv.can_train(_spell, i), _train.bind(i)))


func _train(i: int) -> void:
	if game.save.train(_spell, i):
		game.sfx.play("levelup", 0.2, 0.0)
	_raised = i
	_spells()
	_raised = -1


# ---------------------------------------------------------------- trụ

## Cột trái là các loại trụ; bên phải là một tờ giấy: năm dạng của trụ xếp hàng theo thứ tự nâng cấp, chỉ số nằm ngay dưới từng dạng.
func _towers() -> void:
	page = "towers"
	_open_page(Lang.t("Trụ"), [["levels", Lang.t("Chọn màn")], ["heroes", Lang.t("Tướng")]])
	var v := _column_box(5)
	_put(v, Vector2(24, 64), Vector2(204, 556))
	for k in Data.TOWERS:
		var b := _tower_card(k)
		v.add_child(b)
		if k == _tower:
			_focus(b)
	_tower_detail()


func _tower_card(k: String) -> Button:
	var open: bool = game.save.tower_open(k)
	var b := _card(func():
		_tower = k
		_towers(), k == _tower, open, k)
	b.size_flags_vertical = SIZE_EXPAND_FILL
	var tall := minf(64.0, (556.0 + 5.0) / Data.TOWERS.size() - 5.0)   # càng nhiều trụ thẻ càng thấp
	b.custom_minimum_size = Vector2(204, tall)
	_put(_icon(k + "_0", tall - 2.0, Color(0, 0, 0, 0) if open else Color("#8d7854")), Vector2(10, 1), Vector2(62, tall - 2.0), b)
	var t := _column_box(0)
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	if tall < 56.0:
		t.add_theme_constant_override("separation", -4)
	_put(t, Vector2(80, 1), Vector2(122, tall - 2.0), b)
	t.add_child(_left(Data.TOWERS[k].name, 17, INK if open else SOFT, true))
	t.add_child(_left(Lang.t("%d vàng") % Data.TOWERS[k].cost[0] if open else Lang.t("Chưa mở khóa"), 15, SOFT if open else RED))
	return b


## Chỉ số từng cấp và hai nhánh cuối. Nhánh thiếu số nào thì để trống.
func _tower_rows(k: String) -> Array:
	var d: Dictionary = Data.TOWERS[k]
	var army := k == "barracks"
	if k == "drum" or k == "poison":
		return _aid_rows(k)
	var sun := k == "mirror"
	var forms := []
	for L in 3:
		var f := {"name": Lang.t("Cấp %d") % (L + 1), "desc": ""}
		for key in ["cost", "dmg", "rate", "range", "hp", "armor", "dps", "ramp"]:
			if d.has(key):
				f[key] = d[key][L]
		forms.append(f)
	forms.append_array(d.branch)
	var rows := [[""], [Lang.t("Giá")], [Lang.t("Máu mỗi giây") if sun else Lang.t("Sát thương")], [Lang.t("Máu lính") if army else (Lang.t("Số tia") if sun else Lang.t("Tốc độ bắn"))], [Lang.t("Giáp") if army else Lang.t("Tầm bắn")], [Lang.t("Đặc tính")]]
	for f in forms:
		rows[0].append(f.name)
		rows[1].append(str(f.cost))
		rows[2].append("%d-%d" % ([roundi(f.dps), roundi(f.dps * f.ramp)] if sun else f.dmg))
		rows[3].append(str(roundi(f.hp)) if army else str(f.get("shots", 1)) if sun else Lang.t("%s giây") % Lang.num(f.rate))
		rows[4].append("%d%%" % roundi(f.armor * 100) if army else str(roundi(f.range)))
		rows[5].append(f.desc)
	return rows


## Như trên, cho hai loại trụ không đánh theo kiểu thường: trống thúc trụ, lò độc.
func _aid_rows(k: String) -> Array:
	var d: Dictionary = Data.TOWERS[k]
	var drum := k == "drum"
	var rows := [[""], [Lang.t("Giá")], [Lang.t("Trụ bắn nhanh")] if drum else [Lang.t("Độc mỗi giây")], [Lang.t("Sát thương")] if drum else [Lang.t("Thời gian độc")],
		[Lang.t("Nhịp trống") if drum else Lang.t("Tốc độ bắn")], [Lang.t("Tầm trống") if drum else Lang.t("Tầm bắn")], [Lang.t("Đặc tính")]]
	for i in 5:
		var at := func(key: String): return d[key][i] if i < 3 else d.branch[i - 3][key]
		rows[0].append(Lang.t("Cấp %d") % (i + 1) if i < 3 else d.branch[i - 3].name)
		rows[1].append(str(at.call("cost")))
		rows[2].append("+%d%%" % roundi(at.call("haste") * 100) if drum else str(roundi(at.call("dps"))))
		rows[3].append("%d-%d" % at.call("dmg") if drum else Lang.t("%s giây") % Lang.num(at.call("sec")))
		rows[4].append(Lang.t("%s giây") % Lang.num(at.call("rate")))
		rows[5].append(str(roundi(at.call("range"))))
		rows[6].append("" if i < 3 else d.branch[i - 3].desc)
	return rows


func _tower_detail() -> void:
	var d: Dictionary = Data.TOWERS[_tower]
	var open: bool = game.save.tower_open(_tower)
	var pc := _sheet(Vector2(240, 64), Vector2(Data.W - 24 - 240, 556), 43, Woodcut.SHEET, Vector2(20, 12))
	var v := _column_box(3)
	pc.add_child(v)
	var head := _row_box(12)
	v.add_child(head)
	head.add_child(_left(d.name, 28, INK, true))
	var about := _left(d.desc, 18, SOFT)
	about.size_flags_vertical = SIZE_SHRINK_END
	head.add_child(about)
	var line := _row_box(6)
	v.add_child(line)
	var lead := _spacer(0)
	lead.custom_minimum_size.x = 100
	line.add_child(lead)
	var bonds := Bond.of(_tower)
	for i in 5:   # nhiều dòng ăn ý thì hình nhỏ lại, kẻo tờ giấy tràn đáy
		var pic := _icon("%s_%d" % [_tower, i], 88.0 if bonds.size() < 2 else 66.0, Color(0, 0, 0, 0) if open else Color("#8d7854"))
		pic.size_flags_horizontal = SIZE_EXPAND_FILL
		line.add_child(pic)
	v.add_child(_table(_tower_rows(_tower), 100.0, 16))
	for q in bonds:
		v.add_child(_bond_row(q))
	var gap := _spacer(0)
	gap.size_flags_vertical = SIZE_EXPAND_FILL
	v.add_child(gap)
	v.add_child(Art.Rule.make(656, 2))
	v.add_child(_left(Lang.t("Chiêu: vào trận mới mua, bằng vàng, sau khi trụ chọn nhánh cuối"), 17, RED, true))
	for a in Arts.of(_tower):
		var row := _row_box(12)
		v.add_child(row)
		row.add_child(SkillBadge.make("art_" + a.id, Color(Emblems.DISC[_tower]), 52.0))
		var words := _column_box(1)
		words.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(words)
		var top := _row_box(10)
		words.add_child(top)
		top.add_child(_left(a.name, 19, INK, true))
		top.add_child(_left(Lang.t("Hồi chiêu %d giây") % a.cd, 15, SOFT))
		var pay := _left(Lang.t("Giá từng bậc: %d, %d, %d vàng") % a.cost, 15, SOFT)
		pay.size_flags_horizontal = SIZE_EXPAND_FILL
		pay.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		top.add_child(pay)
		words.add_child(_left(Lang.t("Bậc %d: %s") % [1, Arts.info(a, 1)], 15, INK))
		words.add_child(_left(Lang.t("Bậc %d: %s") % [Arts.MAX, Arts.info(a, Arts.MAX)], 15, BLUE))


## Một dòng ăn ý: hình nhà phía bên kia, tên và tác dụng.
func _bond_row(q: Dictionary) -> Control:
	var b: Dictionary = Bond.LIST[q.id]
	var row := _row_box(4)
	row.add_child(_left(Lang.t("Ăn ý với") if q.own < 0 else Lang.t("%s ăn ý với") % _form_name([_tower, q.own]), 15, SOFT))
	for w in q.with:
		var pic := _icon("%s_%d" % [w[0], w[1] + 3 if w[1] >= 0 else 0], 25.0)
		pic.mouse_filter = MOUSE_FILTER_PASS
		pic.tooltip_text = _form_name(w)
		row.add_child(pic)
	row.add_child(_left(Lang.t(b.name) + ":", 16, BLUE, true))
	row.add_child(_left(b.about, 15, INK))
	return row


## Tên nhà [loại, nhánh], ví dụ Tháp Sấm; nhánh -1 thì lấy tên chung.
static func _form_name(w: Array) -> String:
	return Lang.t(Data.TOWERS[w[0]].name if w[1] < 0 else Data.TOWERS[w[0]].branch[w[1]].name)


# ---------------------------------------------------------------- mở đầu vùng

## Lời kể khi lần đầu vào từng vùng, theo thứ tự vùng. {tên quái} lấy từ Data.ENEMIES. Vùng không có lời thì vào thẳng trận.
const STORY := [
	"Quái từ trên núi kéo xuống, đã phá mấy làng phía bắc. Đường vào thành chạy qua vùng ruộng này. Phải chặn chúng ở đây.",
	"Thua ở ruộng, quái vòng qua rừng tre. Trong rừng có thêm {assassin}, chạy nhanh và hay né đòn. Cuối rừng là ổ của {wolfking}.",
	"{king} đóng quân trên đỉnh núi. Đường lên có nhiều {shield} và {necro}.",
	"{king} đã chết, nhưng dưới đầm còn {serpent}. Nước ở đây lên xuống theo đợt. Lúc ngập, quái sẽ đổi đường.",
	"{golem} ở trong núi lửa. Núi hay ném đá xuống đường, trúng cả quái lẫn lính.",
	"{golem} đổ rồi, sau núi là rừng già. Trong đó {corpse} chết đi còn bật dậy, {wisp} vụt qua hàng lính. {treant} ở giữa rừng. Đây là vùng cuối cùng.",
]


func _intro(i: int) -> void:
	page = "intro"
	_clear(-1.0)
	_put(Art.Leaf.make(TINT.intro, 0), Vector2.ZERO)
	var m := Levels.get_level(i)
	var region: Dictionary = Levels.regions()[m.region]
	var names := {}
	for k in Data.ENEMIES:
		names[k] = Lang.t(Data.ENEMIES[k].name)
	var pic := Control.new()
	pic.custom_minimum_size = Vector2(TrailMap.WIDE, TrailMap.TALL) * 0.8
	pic.mouse_filter = MOUSE_FILTER_IGNORE
	var map = TrailMap.make(region.theme, region.levels.size())
	map.scale = Vector2.ONE * 0.8
	pic.add_child(map)
	_put(Art.Frame.new(), Vector2.ZERO, pic.custom_minimum_size, pic)
	var text := _label(Lang.t(STORY[m.region]).format(names), 19)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.x = pic.custom_minimum_size.x
	var go := _button(Lang.t("Đi tiếp"), func():
		game.save.visit(m.region)
		_start(i), "red", 220.0, 24)
	_panel([pic, text, go], 0.0, 12, region.name)
	_focus(go)


## Màn i như kiểu chơi đang chọn sẽ thấy.
func _board(i: int) -> Dictionary:
	return Dare.board(i, game.mode, game.dare)


## Tên màn m ở đầu trang. Thử thách, săn trùm thì không ghi số màn.
static func _name_of(m: Dictionary) -> String:
	return Lang.t(m.name) if m.has("dare") else "%d. %s" % [m.num, Lang.t(m.name)]


## Chữ trên nút đánh tiếp ván đang dở.
func _go_on() -> String:
	match game.save.battle.mode:
		"daily":
			return Lang.t("Chơi tiếp thử thách")
		"hunt":
			return Lang.t("Săn trùm tiếp")
	return Lang.t("Chơi tiếp màn %d") % (game.save.battle_level() + 1)


## Ván đang dở tới đâu, ví dụ "Đợt 3/10, Khó".
func _battle_line() -> String:
	var q: Dictionary = game.save.battle
	var all: int = Dare.board(game.save.battle_level(), q.mode, q.get("dare", {})).waves.size()
	match q.mode:
		"daily":
			return "%s, %s" % [Lang.t("Đợt %d/%d") % [q.game.wave, all], Lang.t(Dare.RULES[q.dare.rule].name)]
		"endless":
			return "%s, %s" % [Lang.t("Đợt %d") % q.game.wave, Lang.t("Vô tận")]
		"hard":
			return "%s, %s" % [Lang.t("Đợt %d/%d") % [q.game.wave, all], Lang.t("Khó")]
	return Lang.t("Đợt %d/%d") % [q.game.wave, all]


## Muốn chơi ván khác mà còn một ván đang dở: chỉ giữ được một ván nên phải chọn. other, act: chữ và việc của nút bỏ ván cũ.
func _unfinished(other: String, act: Callable) -> void:
	page = "unfinished"
	_clear(-1.0)
	_put(Art.Leaf.make(TINT.intro, 0), Vector2.ZERO)
	var go := _button(_go_on(), _resume, "red", 300.0, 24)
	var what := Lang.t("Màn %d đang đánh dở") % (game.save.battle_level() + 1)
	if game.save.battle.mode in Dare.MODES:
		what = Lang.t("Thử thách đang đánh dở") if game.save.battle.mode == "daily" else Lang.t("Săn trùm đang đánh dở")
	_panel([_label(_battle_line(), 19), go, _button(other, act, "plank", 300.0), _button(Lang.t("Hủy"), back, "sheet", 300.0)], 400.0, 12, what)
	_focus(go)


func _resume() -> void:
	game.mode = game.save.battle.mode
	game.dare = game.save.battle.get("dare", {})
	_enter(game.save.battle_level(), game.resume_level)


## Trước trận: xem màn này có quái gì rồi chọn tướng, nhà và chiêu mang theo.
func _start(i: int) -> void:
	var m := _board(i)
	_kit = Levels.kit(m, game.save.kits.get(Dare.kit_key(m, game.dare)))
	_prepare(i)


func _go_in(i: int) -> void:
	game.kit = _kit.duplicate(true)
	var m := _board(i)
	if game.mode == "daily":   # bộ của những ngày trước thì bỏ
		for k in game.save.kits.keys():
			if k.begins_with("ngay "):
				game.save.kits.erase(k)
	game.save.kits[Dare.kit_key(m, game.dare)] = game.kit
	_enter(i, game.start_level.bind(i))


# ---------------------------------------------------------------- chọn tướng, nhà, chiêu

## Bộ đang chọn trên trang này: {"towers", "spells"}.
var _kit := {}


## Trên cùng là quái của màn, bên trái là nhà, bên phải là chiêu, dưới cùng là tướng.
func _prepare(i: int) -> void:
	page = "kit"
	var m := _board(i)
	_open_page(_name_of(m))
	if game.mode == "daily":
		_put(_left(Lang.t(Dare.RULES[game.dare.rule].name), 20, RED, true), Vector2(144 + game.big.get_string_size(_name_of(m), HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x, 17))
	var foes := Levels.foes(m)
	var kinds: Array = Data.ENEMIES.keys().filter(func(k): return foes.has(k))
	var pc := _sheet(Vector2(24, 62), Vector2(Data.W - 48, 142), 17, Woodcut.SHEET, Vector2(14, 8))
	var v := _column_box(2)
	pc.add_child(v)
	v.add_child(_left(Lang.t("Quái ở màn này"), 20, INK, true))
	var row := _row_box(2)
	v.add_child(row)
	var wide := minf(148.0, (Data.W - 48.0 - 28.0 - (kinds.size() - 1) * 2.0) / kinds.size())
	for k in kinds:
		row.add_child(_foe_brief(k, foes[k], wide))
	_kit_houses(m, kinds)
	_kit_spells(m)
	var tip := _button(Lang.t("Lấy bộ gợi ý"), func():
		_kit = Levels.kit(m)
		_prepare(i), "sheet", 0.0, 18)
	_put(tip, Vector2(Data.W - 24 - 170, 10), Vector2(170, 42))
	_kit_heroes(i)
	var go := _button(Lang.t("Vào trận"), _go_in.bind(i), "red", 0.0, 24)
	_put(go, Vector2(Data.W - 24 - 262, 578), Vector2(262, 48))
	_focus(go)


## Một loại quái: hình, tên, số con, vài chữ về chỗ khó của nó.
func _foe_brief(k: String, n: int, wide: float) -> Control:
	var d: Dictionary = Data.ENEMIES[k]
	var v := _column_box(-2)
	v.custom_minimum_size.x = wide
	var pic := _icon(k, minf(66.0, wide - 8.0))
	pic.custom_minimum_size.y = 62
	pic.size_flags_horizontal = SIZE_SHRINK_CENTER
	v.add_child(pic)
	var small := 14 if wide > 88.0 else 12
	for q in [[Lang.t(d.name), RED if d.get("boss", false) else INK], [traits(d), BLUE]]:
		var l := _label(q[0], small, q[1])
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = wide
		l.size.x = wide
		l.add_theme_constant_override("line_spacing", -4)
		v.add_child(l)
	if n > 0:
		_put(_label("x%d" % n, 14, INK), Vector2(pic.custom_minimum_size.x - 20, 0), Vector2.ZERO, pic)
	v.tooltip_text = "%s\n%s" % [Lang.t(d.name), "\n".join(foe_tips(d))]
	v.mouse_filter = MOUSE_FILTER_PASS
	return v


## Đặc điểm cần để ý của một loại quái, viết thật ngắn.
static func traits(d: Dictionary) -> String:
	var out := []
	if d.get("boss", false):
		out.append(Lang.t("trùm"))
	if d.get("flying", false):
		out.append(Lang.t("bay"))
	if d.has("dig"):
		out.append(Lang.t("chui đất"))
	if d.armor >= 0.4:
		out.append(Lang.t("giáp dày"))
	if d.mres >= 0.4:
		out.append(Lang.t("kháng phép"))
	if d.has("dodge"):
		out.append(Lang.t("hay né"))
	if d.has("heal") or d.has("regen"):
		out.append(Lang.t("hồi máu"))
	if d.has("ward"):
		out.append(Lang.t("che khiên"))
	if d.has("freeze"):
		out.append(Lang.t("đóng băng trụ"))
	if d.has("split"):
		out.append(Lang.t("tách đôi"))
	if d.has("burst"):
		out.append(Lang.t("nổ khi chết"))
	if d.has("summon") and not d.get("boss", false):
		out.append(Lang.t("gọi quân"))
	if out.is_empty():
		out.append(Lang.t("chạy nhanh") if d.spd >= 55.0 else (Lang.t("trâu máu") if d.hp >= 200.0 else Lang.t("đi đông")))
	return ", ".join(out.slice(0, 2))


func _kit_heroes(i: int) -> void:
	var sv = game.save
	var stars: int = sv.total_stars()
	sv.heroes = Heroes.clean_pick(sv.heroes, stars)
	_put(_kit_head(Lang.t("Tướng"), sv.heroes.size(), Heroes.PICK), Vector2(38, 548))
	var w := 122.0
	for j in Heroes.ORDER.size():
		var id: String = Heroes.ORDER[j]
		var d: Dictionary = Heroes.HEROES[id]
		var open := Heroes.unlocked(id, stars)
		var on: bool = sv.heroes.has(id)
		var b := _card(func():
			_take_hero(id)
			_prepare(i), on, open, id)
		b.disabled = not open
		b.tooltip_text = "%s\n%s" % [Lang.t(d.role), Lang.t(d.desc)]
		_put(b, Vector2(24 + j * (w + 7.0), 577), Vector2(w, 52))
		_put(_icon(_suit(id), 46.0, Color(0, 0, 0, 0) if open else Color("#8d7854")), Vector2(1, 3), Vector2(46, 46), b)
		_put(_left(d.name, 14, INK if open else SOFT, true), Vector2(48, 7), Vector2(w - 50, 18), b)
		_put(_left(Lang.t("Cấp %d") % Heroes.level(sv.ranks_of(id)) if open else Lang.t("Cần %d sao") % d.stars, 13, SOFT if open else RED), Vector2(48, 26), Vector2(w - 50, 18), b)
		if on:
			_put(Tick.new(), Vector2(w - 24, 26), Vector2(24, 24), b)


func _kit_houses(m: Dictionary, foes: Array) -> void:
	var list: Array = m.towers
	var most := mini(Data.MAX_HOUSES, list.size())
	var pc := _sheet(Vector2(24, 212), Vector2(638, 334), 23, Woodcut.SHEET, Vector2(14, 8))
	var v := _column_box(6)
	pc.add_child(v)
	var head := _kit_head(Lang.t("Nhà"), _kit.towers.size(), most)
	v.add_child(head)
	var bonds := Bond.among(_kit.towers)
	if not bonds.is_empty():   # bộ đang chọn ghép được những ăn ý nào
		var l := _left(Lang.t("Ăn ý: %s") % ", ".join(bonds.map(func(id): return Lang.t(Bond.LIST[id].name))), 16, GREEN)
		l.size_flags_horizontal = SIZE_EXPAND_FILL
		l.size_flags_vertical = SIZE_SHRINK_END
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		l.mouse_filter = MOUSE_FILTER_PASS
		l.tooltip_text = "\n".join(bonds.map(func(id): return "%s: %s" % [Lang.t(Bond.LIST[id].name), Lang.t(Bond.LIST[id].about)]))
		head.add_child(l)
	var grid := GridContainer.new()
	var many := list.size() > 8
	grid.columns = 5 if many else (4 if list.size() > 4 else 2)
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	v.add_child(grid)
	var w := (610.0 - 8.0 * (grid.columns - 1)) / grid.columns
	for k in list:
		var d: Dictionary = Data.TOWERS[k]
		var on: bool = _kit.towers.has(k)
		var b := _card(func(): _pick("towers", k, most, m), on, true, k)
		b.custom_minimum_size = Vector2(w, 138)
		b.tooltip_text = Lang.t(d.desc)
		grid.add_child(b)
		var side := 66.0 if many else 78.0
		_put(_icon(k + "_0", side), Vector2(1 if many else 4, 2 if not many else 10), Vector2(side, side), b)
		_put(_left(Lang.t("%d vàng") % d.cost[0], 13 if many else 15, SOFT), Vector2(side + 1.0, 14 if not many else 18), Vector2(w - side - 4.0, 20), b)
		var good: Array = foes.filter(func(e): return Levels.counters(k, e))
		for j in mini(good.size(), 4):   # quái mà nhà này trị tốt
			_put(_icon(good[j], 26.0 if not many else 23.0), Vector2(side + (j % 2) * (26 if not many else 23), (32 if not many else 36) + (j / 2) * 24 - (0 if not many else j / 2 * 3)), Vector2(26, 26) if not many else Vector2(23, 23), b)
		var name := _label(Lang.t(d.name), 17, INK, true)
		_put(name, Vector2(2, 78), Vector2(w - 4, 22), b)
		var about := _label(Lang.t(d.desc), 13 if not many else 12, SOFT)
		about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		about.add_theme_constant_override("line_spacing", -4)
		_put(about, Vector2(4, 100), Vector2(w - 8, 34), b)
		if on:
			_put(Tick.new(), Vector2(w - 26, -6), Vector2(28, 28), b)


func _kit_spells(m: Dictionary) -> void:
	var list := Levels.spells_in(m)
	var most := mini(Data.MAX_SPELLS, list.size())
	var pc := _sheet(Vector2(674, 212), Vector2(Data.W - 24 - 674, 334), 29, Woodcut.SHEET, Vector2(12, 8))
	var v := _column_box(5)
	pc.add_child(v)
	v.add_child(_kit_head(Lang.t("Chiêu"), _kit.spells.size(), most))
	if list.is_empty():
		var none := _label(Lang.t("Hôm nay không được mang chiêu nào"), 18, SOFT)
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		none.custom_minimum_size.x = 230
		none.size_flags_vertical = SIZE_EXPAND_FILL
		none.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		v.add_child(none)
	for k in list:
		var a: Dictionary = Data.ABIL[k]
		var on: bool = _kit.spells.has(k)
		var b := _card(func(): _pick("spells", k, most, m), on, true, k)
		b.custom_minimum_size = Vector2(238, 52)
		var up: Array = game.save.spells.get(k, [])
		var way: Dictionary = Spells.LIST[k][up[0]] if not up.is_empty() else {}
		b.tooltip_text = Lang.t("Chưa nâng. Nâng ở trang Chiêu ngoài menu.") if up.is_empty() else Lang.t(way.name) + Lang.t(" bậc %d") % up[1]
		v.add_child(b)
		_put(_spell_badge(k, 44.0), Vector2(5, 4), Vector2(44, 44), b)
		_put(_left(Lang.t(a.name), 16, INK, true), Vector2(56, 1), Vector2(120, 20), b)
		_put(_label(Lang.t("%d giây") % a.cd, 13, SOFT), Vector2(176, 3), Vector2(44, 18), b)
		var about := _left(Lang.t(a.desc) if up.is_empty() else "%s: %s" % [Lang.t(way.name), Spells.info(way, up[1])], 12, SOFT, false, 178.0)
		about.add_theme_constant_override("line_spacing", -4)
		_put(about, Vector2(56, 20), Vector2(178, 30), b)
		if on:
			_put(Tick.new(), Vector2(216, -5), Vector2(26, 26), b)


func _kit_head(name: String, n: int, most: int) -> Control:
	var row := _row_box(10)
	row.add_child(_left(name, 20, INK, true))
	var l := _left(Lang.t("đã chọn %d/%d") % [n, most], 16, BLUE if n >= most else RED)
	l.size_flags_vertical = SIZE_SHRINK_END
	row.add_child(l)
	return row


## Bấm để thêm hoặc bỏ. Đã đủ thì thứ chọn trước nhất nhường chỗ; luôn phải còn ít nhất một.
func _pick(what: String, k: String, most: int, m: Dictionary) -> void:
	var list: Array = _kit[what]
	if list.has(k):
		if list.size() > 1:
			list.erase(k)
	else:
		list.append(k)
		while list.size() > most:
			list.pop_front()
	_prepare(Levels.index_of(m.id))


func _enter(i: int, act: Callable) -> void:
	var m := _board(i)
	_region = m.region
	_loading(_name_of(m), Lang.t("Đang tải...") + ("" if Levels.rules(m).is_empty() else "\n\n" + ". ".join(Levels.rules(m))))
	await get_tree().process_frame
	await get_tree().process_frame
	act.call()


## Vô tận: ba tấm lộc bày ra giữa trận, chọn một tấm rồi đánh tiếp.
func _luck() -> void:
	_clear(0.5)
	var row := _row_box(14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var born := Time.get_ticks_msec()
	for id in game.luck:
		var q: Dictionary = Luck.LIST[id]
		var had: int = game.lucky.get(id, 0)
		var b := _card(func():
			if Time.get_ticks_msec() - born > 350:   # đang bấm dở việc khác thì bảng hiện lên, đừng để chọn nhầm
				game.take_luck(id), false, true, id)
		b.custom_minimum_size = Vector2(186, 204)
		_put(SkillBadge.make(q.icon, Color(q.col), 76.0), Vector2(55, 12), Vector2(76, 76), b)
		_put(_label(Lang.t(q.name), 20, RED, true), Vector2(4, 92), Vector2(178, 28), b)
		var about := _label(luck_text(id, game.wave), 16)
		about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		about.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		about.add_theme_constant_override("line_spacing", -3)
		_put(about, Vector2(10, 120), Vector2(166, 56), b)
		if q.most > 0:
			_put(_label(Lang.t("Đã có %d/%d") % [had, q.most], 14, BLUE if had > 0 else SOFT), Vector2(4, 178), Vector2(178, 20), b)
		row.add_child(b)
	_panel([_label(Lang.t("Giữ được %d đợt rồi. Chọn một lộc, có tác dụng tới hết ván.") % (Luck.taken(game.lucky) * Luck.EVERY + Luck.EVERY), 18), row,
		_button(Lang.t("Lưu, về trang chính"), func(): game.go_screen("menu"), "sheet", 220.0, 17)], 640.0, 14, Lang.t("Hái lộc"))
	_focus(row.get_child(0))


static func luck_text(id: String, wave: int) -> String:
	var q: Dictionary = Luck.LIST[id]
	match id:
		"gold":
			return Lang.t(q.about) % Luck.purse(wave)
		"lives":
			return Lang.t(q.about) % q.k
	return Lang.t(q.about) % roundi(q.k * 100)


func _pause() -> void:
	_clear(0.5)
	var go := _button(Lang.t("Chơi tiếp"), game.toggle_pause, "red", 260.0, 24)
	_panel([go, _button(Lang.t("Chơi lại từ đầu"), _replay), _button(Lang.t("Cài đặt"), _settings),
		_button(Lang.t("Lưu, về trang chính"), func(): game.go_screen("menu")), Art.Rule.make(320),
		_label(Lang.t("Chụm hai ngón tay: phóng to    Kéo: di chuyển") if game.touch else Lang.t("Lăn chuột: phóng to    Kéo chuột: di chuyển\n1-5: tướng và chiêu    F: tốc độ    F11: toàn màn hình"), 15, SOFT)], 380.0, 12, Lang.t("Tạm dừng"))
	_focus(go)


## Hỏi lại trước khi bỏ ván đang chơi; chưa xây gì, chưa gọi quái thì khỏi hỏi.
func _leave_settings() -> void:
	game.save.store()
	if game.screen == "play":
		show_screen("pause")
	else:
		game.go_screen("menu")


## Chơi lại màn này: qua trang chuẩn bị để đổi tướng, nhà, chiêu. Ván đang đánh vẫn được giữ cho tới lúc bấm Vào trận.
func _replay() -> void:
	var at: int = game.level
	var odd: bool = game.mode in Dare.MODES
	game.go_screen("dares" if odd else "levels")
	if odd and game.mode == "daily" and game.dare.day != Dare.today():   # đánh qua nửa đêm: hôm nay đã là thử thách khác
		return
	_start(at)


## Mở từ trang chính hoặc từ bảng tạm dừng trong trận.
func _settings() -> void:
	page = "settings"
	var playing: bool = game.screen == "play"
	_clear(0.5 if playing else -1.0)
	if not playing:
		_village()
	var sv = game.save
	var items := []
	var first: Control = null
	for q in [[Lang.t("Âm thanh"), "sfx_vol"], [Lang.t("Nhạc nền"), "music_vol"]]:
		var row := _row_box(14)
		var l := _left(q[0], 20)
		l.custom_minimum_size.x = 92
		row.add_child(l)
		var s := HSlider.new()
		s.step = 5
		s.value = roundi(sv.get(q[1]) * 100)
		s.custom_minimum_size = Vector2(190, 44)
		s.size_flags_vertical = SIZE_SHRINK_CENTER
		s.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(s)
		var n := _label("%d%%" % s.value, 18)
		n.custom_minimum_size.x = 50
		row.add_child(n)
		s.value_changed.connect(func(x: float):
			sv.set(q[1], x / 100.0)
			sv.mute = false   # kéo âm lượng nghĩa là muốn nghe lại
			game.sfx.set_mute(false)
			n.text = "%d%%" % x
			game.sfx.set_volumes(sv.sfx_vol, sv.music_vol)
			if q[1] == "sfx_vol":
				game.sfx.play("select"))
		items.append(row)
		if first == null:
			first = s
	var tongue := _row_box(10)
	var word := _left("Ngôn ngữ", 20)
	word.size_flags_horizontal = SIZE_EXPAND_FILL
	tongue.add_child(word)
	for q in Lang.ALL:
		var b := _button(q[1], func():
			game.set_lang(q[0])
			_settings(), "gold" if q[0] == Lang.now else "sheet", 124.0, 18)
		b.custom_minimum_size.y = 40
		tongue.add_child(b)
	items.append(tongue)
	var look := _row_box(10)
	word = _left(Lang.t("Đồ hoạ"), 20)
	word.size_flags_horizontal = SIZE_EXPAND_FILL
	look.add_child(word)
	var more := _button(_gfx_name() + "...", show_screen.bind("graphics"), "sheet", 258.0, 18)
	more.custom_minimum_size.y = 40
	look.add_child(more)
	items.append(look)
	items.append(Art.Rule.make(380))
	if game.phone:   # máy bàn thì chạy theo màn hình
		var speed := _row_box(8)
		word = _left(Lang.t("Hình/giây (cao thì nóng)"), 20)
		word.size_flags_horizontal = SIZE_EXPAND_FILL
		speed.add_child(word)
		for n in [30, 60, 120] if game.fastest > 66 else [30, 60]:
			var on: bool = mini(n, game.fastest) == game.pace_picked()
			var b := _button(str(mini(n, game.fastest)), func():
				sv.fps = n
				sv.gfx_top = 3   # đổi số hình thì mức vừa sức cũng đổi, để Tự động dò lại
				_settings(), "gold" if on else "sheet", 58.0, 18)
			b.custom_minimum_size.y = 40
			speed.add_child(b)
		items.append(speed)
	for q in [[Lang.t("Rung màn hình"), sv.shake, func(on: bool): sv.shake = on],
			[Lang.t("Rung máy"), sv.buzz, _set_buzz],
			[Lang.t("Toàn màn hình (F11)"), sv.full, func(on: bool): game.set_full(on)],
			[Lang.t("Hướng dẫn ở màn 1"), not sv.taught, func(on: bool): sv.taught = not on]]:
		if not game.phone and q[0] == Lang.t("Rung máy"):
			continue
		if game.phone and q[0] == Lang.t("Toàn màn hình (F11)"):   # điện thoại lúc nào cũng toàn màn hình
			continue
		var c := CheckButton.new()
		c.text = q[0]
		c.add_theme_font_size_override("font_size", 20)
		c.custom_minimum_size.y = 44
		c.button_pressed = q[1]
		c.toggled.connect(q[2])
		items.append(c)
	var last := _row_box(10)
	last.alignment = BoxContainer.ALIGNMENT_CENTER
	last.add_child(_button(Lang.t("Quyền riêng tư"), show_screen.bind("privacy"), "sheet", 170.0, 18))
	last.add_child(_button(Lang.t("Xong"), _leave_settings, "red", 200.0))
	items.append(last)
	_panel(items, 450.0, 8, Lang.t("Cài đặt"))
	_focus(first)


## Game giữ gì, gửi gì. Google Play bắt phải đọc được ngay trong game, kể cả khi không thu thập gì.
func _privacy() -> void:
	page = "privacy"
	var playing: bool = game.screen == "play"
	_clear(0.5 if playing else -1.0)
	if not playing:
		_village()
	var told := [Lang.t("Game không thu thập và không gửi đi thông tin nào về bạn. Không quảng cáo, không cần tài khoản, không cần mạng."),
		Lang.t("Tiến trình chơi và cài đặt chỉ được lưu trên máy bạn.")]
	if game.phone:
		told.append(Lang.t("Nếu bạn bật sao lưu của Android, Google có thể giữ một bản trong tài khoản Google của bạn."))
		told.append(Lang.t("Gỡ game thì dữ liệu trên máy cũng mất theo."))
	var items := []
	for q in told:
		items.append(_left(q, 20, INK, false, 460.0))
	var done := _button(Lang.t("Xong"), _settings, "red")
	items.append(done)
	_panel(items, 520.0, 14, Lang.t("Quyền riêng tư"))
	_focus(done)


## Bật lên thì rung thử một cái cho biết.
func _set_buzz(on: bool) -> void:
	game.save.buzz = on
	game.buzz(60, 0.7)


## Tên mức đồ hoạ đang chọn. Để Tự động thì kèm mức máy đang tự lấy.
func _gfx_name() -> String:
	if game.save.gfx == Gfx.OWN:
		return Lang.t("Tự chỉnh")
	var now := Lang.t(Gfx.NAMES[game.gfx])
	return "%s: %s" % [Lang.t("Tự động"), now] if game.save.gfx < 0 else now


## Chọn mức có sẵn, hoặc chỉnh riêng từng mục.
func _graphics() -> void:
	page = "graphics"
	var playing: bool = game.screen == "play"
	_clear(0.25 if playing else -1.0)   # trong trận thì che nhạt thôi, để thấy ngay hình đổi ra sao
	if not playing:
		_village()
	var sv = game.save
	var now: Dictionary = game.look
	var items := []
	var pick := func(title: String, names: Array, cur: int, act: Callable):
		var row := _row_box(5)
		var word := _left(title, 19)
		word.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(word)
		for i in names.size():
			var b := _button(names[i], func():
				act.call(i)
				_graphics(), "gold" if i == cur else "sheet", 74.0, 16)
			b.custom_minimum_size.y = 38
			row.add_child(b)
		items.append(row)
	pick.call(Lang.t("Mức"), [Lang.t("Tự động")] + Gfx.NAMES.map(func(n): return Lang.t(n)), sv.gfx + 1, func(i):
		sv.gfx = i - 1
		game.use_gfx())
	items.append(Art.Rule.make(480))
	var short := mini(game.get_window().size.x, game.get_window().size.y)
	var res: Array = Gfx.RES_PHONE.filter(func(n): return n < short or n == now.res) if game.phone else Gfx.RES_DESK
	pick.call(Lang.t("Độ nét"), res.map(func(n): return Lang.t("Nét nhất") if n == 0 else (str(n) if game.phone else "%d%%" % n)), res.find(now.res), func(i): game.tune("res", res[i]))
	pick.call(Lang.t("Khử răng cưa"), [Lang.t("Tắt"), "2x", "4x"], now.aa, func(i): game.tune("aa", i))
	pick.call(Lang.t("Bóng đổ"), [Lang.t("Tắt"), Lang.t("Thấp"), Lang.t("Cao")], now.shadow, func(i): game.tune("shadow", i))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 26)
	for q in [["sway", Lang.t("Cây đung đưa")], ["glow", Lang.t("Hào quang")], ["crisp", Lang.t("Làm nét hình")], ["full", Lang.t("Nhân vật chi tiết")], ["rich", Lang.t("Ánh sáng đẹp")]]:
		if q[0] == "rich" and game.phone:
			continue
		var c := CheckButton.new()
		c.text = q[1]
		c.add_theme_font_size_override("font_size", 19)
		c.custom_minimum_size.y = 40
		c.size_flags_horizontal = SIZE_EXPAND_FILL
		c.button_pressed = now[q[0]]
		c.toggled.connect(func(on: bool):
			game.tune(q[0], on)
			_graphics())
		grid.add_child(c)
	items.append(grid)
	items.append(_label(Lang.t("Máy đang nóng, game tạm vẽ nhẹ bớt cho nguội") if game.hot > 1 else Lang.t("Máy giật thì tắt Cây đung đưa trước, rồi mới hạ Độ nét"), 16, RED if game.hot > 1 else SOFT))
	var done := _button(Lang.t("Xong"), _leave_graphics, "red")
	items.append(done)
	_panel(items, 560.0, 8, Lang.t("Đồ hoạ"))
	_focus(done)


func _leave_graphics() -> void:
	game.save.store()
	_settings()


func show_end(win: bool, stars: int) -> void:
	page = "end"
	_clear(0.55)
	var items := []
	var main: Button
	if game.mode in Dare.MODES:
		_end_dare(win, items)
		var told := not win and _lesson(items)
		_tally(items, 3 if told else 5)
		main = _button(Lang.t("Về trang chính") if win else Lang.t("Chơi lại"), (func(): game.go_screen("menu")) if win else _replay, "red", 260.0, 24)
		items.append(main)
		if not win:
			items.append(_button(Lang.t("Về trang chính"), func(): game.go_screen("menu")))
	elif win:
		items.append(Stars.make(stars, 30.0, game.mode == "hard"))
		if game.mode == "hard":
			items.append(_label(Lang.t("Mức Khó"), 22, HARD, true))
		items.append(_label(Lang.t("Còn %d/%d mạng") % [game.lives, game.map.lives] + ("" if stars == 3 or game.retried and stars == game.RETRY_STARS else Lang.t("\nCần %d mạng để được %d sao") % [game.star_lives(stars + 1), stars + 1]), 19))
		if game.retried:
			items.append(_label(Lang.t("Có đánh lại giữa trận nên tối đa %d sao") % game.RETRY_STARS, 16, SOFT))
		if game.gained > 0:
			items.append(_label(Lang.t("+%d điểm nâng cấp") % game.gained, 22, BLUE, true))
		_tally(items)
		var last: bool = game.level + 1 >= Levels.count()
		if last:
			items.append(_label(Lang.t("Đã phá đảo"), 22, RED, true))
			main = _button(Lang.t("Về trang chính"), func(): game.go_screen("menu"), "red", 260.0, 24)
		else:
			main = _button(Lang.t("Đi tiếp"), func():   # ghé trang nâng cấp trước, ở đó có nút sang màn kế
				_next = game.level + 1
				game.go_screen("heroes"), "red", 260.0, 24)
		items.append(main)
	else:
		if game.mode == "endless":
			var new: bool = game.wave > game.old_best
			items.append(_label(Lang.t("Đợt %d") % game.wave, 28, INK, true))
			items.append(_label(Lang.t("Kỷ lục mới") if new else Lang.t("Kỷ lục: đợt %d") % game.old_best, 20, RED if new else SOFT))
		else:
			items.append(_label(Lang.t("Đợt %d/%d") % [game.wave, game.total_waves()], 24, INK, true))
		var again: bool = game.can_retry()
		_tally(items, (4 if _lesson(items) else 5) - (2 if again else 0))
		main = _button(Lang.t("Chơi lại từ đầu") if again else Lang.t("Chơi lại"), _replay, "red" if not again else "plank", 260.0, 24 if not again else 21)
		if again:
			var back_to := _button(Lang.t("Đánh lại từ đợt %d") % (game._back.game.wave + 1), game.retry_wave, "red", 260.0, 24)
			items.append(back_to)
			items.append(_label(Lang.t("Còn %d mạng, %d vàng. Thắng thì tối đa %d sao.") % [game._back.game.lives, game._back.game.gold, game.RETRY_STARS], 15, SOFT))
			items.append(main)
			main = back_to
		else:
			items.append(main)
		items.append(_button(Lang.t("Về trang chính"), func(): game.go_screen("menu")))
	_panel(items, 440.0, 12, Lang.t("Chiến thắng") if win else Lang.t("Thất bại"), "red" if win else "plank")
	_focus(main)


## Bảng kết trận của thử thách và săn trùm: không có sao, thay bằng luật hôm nay hoặc số trùm đã hạ.
func _end_dare(win: bool, items: Array) -> void:
	if game.mode == "daily":
		items.append(_label(Lang.t(Dare.RULES[game.dare.rule].name), 26, INK, true))
		if not win:
			items.append(_label(Lang.t("Đợt %d/%d") % [game.wave, game.total_waves()], 20))
		elif game.gained > 0:
			items.append(_label(Lang.t("+%d điểm nâng cấp") % game.gained, 22, BLUE, true))
			items.append(_label(Lang.t("Mai có thử thách khác"), 17, SOFT))
		return
	items.append(HuntRow.make(self, 46.0, game.felled))
	items.append(_label(Lang.t("Hạ %d/%d trùm") % [game.felled, Dare.bosses()], 26, INK, true))
	if game.felled > game.old_best:
		items.append(_label(Lang.t("Kỷ lục mới"), 20, RED))
	elif not win:
		items.append(_label(Lang.t("Kỷ lục: %d/%d trùm") % [game.old_best, Dare.bosses()], 18, SOFT))


## Thua thì chỉ ra con nào lọt vào thành nhiều nhất và nhà nào khắc được nó. Trả về false nếu không có gì để nói.
func _lesson(items: Array) -> bool:
	var k: String = game.stats.worst()
	if k == "":
		return false
	var d: Dictionary = Data.ENEMIES[k]
	var row := _row_box(12)
	row.add_child(_icon(k, 62.0))
	var v := _column_box(0)
	v.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(v)
	v.add_child(_left(Lang.t("%s lọt vào nhiều nhất, mất %d mạng") % [Lang.t(d.name), game.stats.leaks[k]], 17, RED, false, 300.0))
	var got: Array = Levels.answer(k, game.base().towers, game.map.towers)
	if not got[0].is_empty():
		var tip := _row_box(4)
		var l := _left(Lang.t("Xây thêm:") if got[1] else Lang.t("Lần sau mang theo:"), 16, INK)
		l.size_flags_vertical = SIZE_SHRINK_CENTER
		tip.add_child(l)
		for t in got[0].slice(0, 4):
			var pic := _icon(t + "_0", 36.0)
			pic.mouse_filter = MOUSE_FILTER_PASS
			pic.tooltip_text = Lang.t(Data.TOWERS[t].name)
			tip.add_child(pic)
		v.add_child(tip)
	items.append(row)
	return true


## Thống kê ván trong bảng kết trận: số quái, thời gian, vài nguồn sát thương lớn nhất.
func _tally(items: Array, most := 5) -> void:
	var st = game.stats
	items.append(_label(Lang.t("Đã giết %d quái    Thời gian %s") % [st.kills, Stats.clock(game.t)], 18, SOFT))
	var rows: Array = st.top(most)
	if not rows.is_empty():
		items.append(Art.Rule.make(380))
		items.append(DamageBars.make(game, rows))


## Sát thương theo từng nguồn: hình, tên, thanh so với nguồn cao nhất, con số.
class DamageBars extends Control:
	const ROW := 26.0
	var game
	var rows: Array

	static func make(g, list: Array) -> DamageBars:
		var c := DamageBars.new()
		c.game = g
		c.rows = list
		c.custom_minimum_size = Vector2(380, 24.0 + list.size() * ROW)
		c.mouse_filter = MOUSE_FILTER_IGNORE
		return c

	func _draw() -> void:
		var f: Font = game.font
		Ink.write(self, game.big, Lang.t("Sát thương"), Vector2(0, 9), 18, INK)
		for i in rows.size():
			var q: Dictionary = rows[i]
			var y := 24.0 + (i + 0.5) * ROW
			game.icons.draw(self, q.icon, Vector2(12, y), 14.0)
			Ink.write(self, f, Lang.t(q.name) + (" x%d" % q.n if q.n > 1 else ""), Vector2(32, y), 17, INK)
			Ink.gauge(self, Rect2(188, y - 5, 134, 10), q.dmg / rows[0].dmg, RED if i == 0 else GOLD)
			Ink.write(self, f, str(roundi(q.dmg)), Vector2(size.x, y), 17, INK, "right")


## Một dòng thành tựu: tên, thanh tiến độ, điểm thưởng; đạt rồi thì đóng dấu.
class FeatLine extends Control:
	var font: Font
	var big: Font
	var title := ""
	var have := 0
	var goal := 1
	var pay := 0
	var got := false

	static func make(f: Font, f2: Font, name: String, n: int, of: int, points: int, done: bool) -> FeatLine:
		var c := FeatLine.new()
		c.font = f
		c.big = f2
		c.title = name
		c.have = n
		c.goal = of
		c.pay = points
		c.got = done
		c.custom_minimum_size = Vector2(188, 60)
		c.size = c.custom_minimum_size
		c.mouse_filter = MOUSE_FILTER_IGNORE
		return c

	func _draw() -> void:
		var lines := Painter.wrap(font, title, 16, size.x)
		var y := 11.0 if lines.size() > 1 else 18.0
		for q in lines:
			Ink.write(self, font, q, Vector2(0, y), 16, INK)
			y += 15.0
		y = 45.0
		if got:
			draw_set_transform(Vector2(26, y - 1), -0.07)
			draw_rect(Rect2(-26, -9, 52, 18), RED)
			Ink.write(self, big, Lang.t("Đã đạt"), Vector2(0, 0), 14, CREAM, "center")
			draw_set_transform(Vector2.ZERO)
		else:
			Ink.gauge(self, Rect2(1, y - 4, 62, 8), have / float(goal), RED)
			Ink.write(self, font, "%d/%d" % [have, goal], Vector2(70, y), 15, SOFT)
		if pay > 0:
			Ink.write(self, font, Lang.t("+%d điểm") % pay, Vector2(size.x, y), 15, SOFT if got else BLUE, "right")


## Biểu tượng chiêu trên mảng tròn màu, viền mực.
class SkillBadge extends Control:
	var id := ""
	var disc := Color.BLACK

	static func make(skill: String, col: Color, side := 64.0) -> SkillBadge:
		var s := SkillBadge.new()
		s.id = skill
		s.disc = col
		s.custom_minimum_size = Vector2(side, side)
		s.size_flags_vertical = SIZE_SHRINK_CENTER
		s.mouse_filter = MOUSE_FILTER_IGNORE
		return s

	func _draw() -> void:
		var c := size / 2.0
		var r := size.x / 2.0 - 2.5
		draw_circle(c, r, disc.darkened(0.4), true, -1.0, true)
		draw_circle(c, r * 0.92, disc, true, -1.0, true)
		draw_circle(c + Vector2(-0.06, -0.20) * r, r * 0.66, Color(disc.lightened(0.22), 0.5), true, -1.0, true)
		draw_arc(c, r, 0, TAU, 48, INK, 2.6, true)
		draw_arc(c, r * 0.87, 0, TAU, 48, Color(CREAM, 0.45), 1.0, true)
		var p: Node = get_parent()
		while p != null and not "game" in p:
			p = p.get_parent()
		if p != null:
			p.game.icons.draw(self, id, c, r * 0.92)


## Dấu tích trên thẻ đang chọn.
class Tick extends Control:
	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size / 2.0
		draw_circle(c, size.x * 0.46, INK, true, -1.0, true)
		draw_circle(c, size.x * 0.39, RED, true, -1.0, true)
		draw_polyline(PackedVector2Array([c + Vector2(-5, 0), c + Vector2(-1.5, 4), c + Vector2(5.5, -4.5)]), CREAM, 2.8, true)


## Bậc nâng: năm đồng tiền, đạt bậc nào thì đồng đó có màu, kèm chữ "Bậc 2/5".
class Pips extends Control:
	var n := 0
	var most := 0

	static func make(rank: int, top := Heroes.SKILL_MAX) -> Pips:
		var c := Pips.new()
		c.n = rank
		c.most = top
		c.custom_minimum_size = Vector2(128, 18)
		c.mouse_filter = MOUSE_FILTER_IGNORE
		return c

	func _draw() -> void:
		for i in most:
			var c := Vector2(8.0 + i * 16.0, 9.0)
			draw_circle(c, 6.6, GOLD if i < n else Color("#e6d2a2"), true, -1.0, true)
			draw_arc(c, 6.6, 0, TAU, 20, INK if i < n else Color(INK, 0.45), 1.5, true)
			draw_rect(Rect2(c - Vector2(1.8, 1.8), Vector2(3.6, 3.6)), INK if i < n else Color(INK, 0.4))
		Ink.write(self, get_theme_default_font(), Lang.t("Bậc %d/%d") % [n, most], Vector2(most * 16.0 + 5, 9), 15, SOFT)


## Con số trong dấu tròn đỏ.
class Dot extends Control:
	var text := ""
	var font: Font

	static func make(s: String, f: Font) -> Dot:
		var c := Dot.new()
		c.text = s
		c.font = f
		c.mouse_filter = MOUSE_FILTER_IGNORE
		return c

	func _draw() -> void:
		draw_circle(size / 2.0, 13.0, INK, true, -1.0, true)
		draw_circle(size / 2.0, 11.2, RED, true, -1.0, true)
		Ink.write(self, font, text, size / 2.0, 15 if text.length() < 3 else 12, CREAM, "center")


## Bản đồ thu nhỏ vẽ thẳng từ dữ liệu màn chơi: mảng màu phẳng, viền mực.
class MiniMap extends Control:
	const GRASS := [Color("#a8a653"), Color("#7f9a5c"), Color("#dfe4e4"), Color("#7b8c5e"), Color("#8a6a5a"), Color("#5f7f6a")]
	const ROAD := [Color("#e7c487"), Color("#dfbb80"), Color("#b9bcc0"), Color("#cdb380"), Color("#c0a68c"), Color("#c4ab84")]
	## Nước, vùng tuyết là băng, vùng núi lửa là dung nham.
	const WET := [Color("#4f8a92"), Color("#4f8a92"), Color("#9cc4d8"), Color("#4a7a72"), Color("#d8592a"), Color("#3f7076")]
	var m: Dictionary
	var open := true

	static func make(level: Dictionary, seen := true) -> MiniMap:
		var c := MiniMap.new()
		c.m = level
		c.open = seen
		c.clip_contents = true
		c.mouse_filter = MOUSE_FILTER_IGNORE
		return c

	func _tone(c: Color) -> Color:
		if not open:
			var g := c.get_luminance()
			c = Color(g, g, g).lerp(Color("#b9a67e"), 0.6)
		return c.darkened(0.30).lerp(BLUE, 0.25) if m.night else c

	func _draw() -> void:
		var k := size / Vector2(960, 640)
		draw_texture_rect(Woodcut.Paper, Rect2(Vector2.ZERO, size), true, _tone(GRASS[m.theme]))
		for pass_no in 2:
			for w in m.water:
				_strip([w[0] * k, w[1] * k], w[2] * 2.0 * k.x + (3.4 if pass_no == 0 else 0.0), INK if pass_no == 0 else _tone(WET[m.theme]))
		for pass_no in 2:
			for p in m.paths:
				var pts: Array = p.map(func(q): return q * k)
				_strip(pts, 66.0 * k.x + (3.6 if pass_no == 0 else 0.0), INK if pass_no == 0 else _tone(ROAD[m.theme]))
		for b in m.bridges:
			var r := Rect2((b - Vector2(54, 40)) * k, Vector2(108, 80) * k)
			draw_rect(r, _tone(Color("#a8703c")))
			draw_rect(r, INK, false, 1.4)
		for s in m.slots:
			draw_circle(s * k, 3.8, INK, true, -1.0, true)
			draw_circle(s * k, 2.4, CREAM, true, -1.0, true)
		var g: Vector2 = (m.gate[0] * k).clamp(Vector2(10, 10), size - Vector2(10, 10))
		Ink.seal(self, g, 9.0, 0.0)
		draw_rect(Rect2(Vector2(0.8, 0.8), size - Vector2(1.6, 1.6)), INK, false, 2.0)

	func _strip(pts: Array, w: float, col: Color) -> void:
		for i in pts.size() - 1:
			draw_line(pts[i], pts[i + 1], col, w, true)
		for p in pts:
			draw_circle(p, w / 2.0, col, true, -1.0, true)


## Hàng 3 ngôi sao; sao chưa đạt chỉ có viền, màn đã thắng ở mức Khó thì sao màu son.
class Stars extends Control:
	var n := 0
	var r := 14.0
	var hard := false

	static func make(count: int, radius: float, red := false) -> Stars:
		var s := Stars.new()
		s.n = count
		s.r = radius
		s.hard = red
		s.custom_minimum_size = Vector2(radius * 8.0, radius * 2.4)
		s.size_flags_horizontal = SIZE_SHRINK_CENTER
		s.mouse_filter = MOUSE_FILTER_IGNORE
		s.tooltip_text = Lang.t("%d/%d sao") % [count, 3]
		return s

	func _draw() -> void:
		for i in 3:
			var c := Vector2(size.x / 2.0 + (i - 1) * r * 2.5, size.y / 2.0 + (r * 0.12 if i != 1 else -r * 0.08))
			var pts := PackedVector2Array()
			for k in 10:
				pts.append(c + Vector2.from_angle(-PI / 2 + k * PI / 5 + (i - 1) * 0.12) * (r * 0.50 if k % 2 else r))
			var print_at := PackedVector2Array()
			for p in pts:
				print_at.append(p + Vector2(r, r) * 0.08)
			draw_colored_polygon(print_at if i < n else pts, (HARD if hard else GOLD) if i < n else Color("#e6d2a2"))
			pts.append(pts[0])
			draw_polyline(pts, INK if i < n else Color(INK, 0.45), maxf(1.6, r * 0.13), true)
