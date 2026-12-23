extends Control
## Các màn hình ngoài trận: menu chính, chọn bản đồ, tạm dừng, cài đặt, kết trận, chờ dựng bản đồ.
## Dùng nút thật của Godot nên đi được bằng bàn phím và có viền khi chọn.

const Data = preload("res://scripts/data.gd")
const Levels = preload("res://scripts/levels.gd")

const GOLD := Color("#d9b25a")
const CREAM := Color("#f0e4c8")
const YELLOW := Color("#ffe7a0")
const DARK := Color("#1c120a")

var game
var _box: Control
var _shade: ColorRect
var _back := "menu"
var _region := -1
var _info: Label


func _ready() -> void:
	size = Vector2(Data.W, Data.H)
	mouse_filter = MOUSE_FILTER_IGNORE
	theme = _make_theme()
	_shade = ColorRect.new()
	_shade.set_anchors_preset(PRESET_FULL_RECT)
	_shade.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_shade)
	_box = Control.new()
	_box.set_anchors_preset(PRESET_FULL_RECT)
	_box.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_box)
	_loading("Đang chuẩn bị chiến trường…")


func _sb(bg: Color, border: Color, w := 2, pad := 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(w)
	s.set_corner_radius_all(10)
	s.content_margin_left = pad + 6
	s.content_margin_right = pad + 6
	s.content_margin_top = pad - 2
	s.content_margin_bottom = pad - 2
	return s


func _make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = game.font
	t.default_font_size = 17
	var focus := _sb(Color(0, 0, 0, 0), Color.WHITE, 3)
	focus.draw_center = false
	focus.set_expand_margin_all(3)
	for cls in ["Button", "Primary"]:
		var main: bool = cls == "Primary"
		if main:
			t.add_type(cls)
			t.set_type_variation(cls, "Button")
		t.set_stylebox("normal", cls, _sb(Color("#e0b04a") if main else Color(0.17, 0.11, 0.06, 0.95), Color("#fff0b8") if main else GOLD))
		t.set_stylebox("hover", cls, _sb(Color("#f4cb68") if main else Color(0.29, 0.19, 0.1, 0.97), Color("#fff6d8")))
		t.set_stylebox("pressed", cls, _sb(Color("#c4933d") if main else Color(0.1, 0.06, 0.03, 0.97), GOLD))
		t.set_stylebox("disabled", cls, _sb(Color(0.13, 0.11, 0.1, 0.92), Color("#6a5c44")))
		t.set_stylebox("focus", cls, focus)
		for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			t.set_color(st, cls, DARK if main else CREAM)
		t.set_color("font_disabled_color", cls, Color("#b5aa98"))
	t.set_stylebox("panel", "PanelContainer", _sb(Color(0.1, 0.063, 0.03, 0.95), GOLD, 2, 22))
	t.set_color("font_color", "Label", CREAM)
	t.set_stylebox("focus", "HSlider", focus)
	var track := _sb(Color("#4a3722"), GOLD, 1, 2)
	track.content_margin_top = 5
	track.content_margin_bottom = 5
	t.set_stylebox("slider", "HSlider", track)
	var fill := _sb(Color("#e0b04a"), Color("#e0b04a"), 0, 2)
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	t.set_stylebox("focus", "CheckButton", focus)
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(st, "CheckButton", CREAM)
	for st in ["normal", "hover", "pressed", "hover_pressed"]:
		t.set_stylebox(st, "CheckButton", StyleBoxEmpty.new())
	return t


# ---------------------------------------------------------------- mảnh ghép

func _clear(shade: float) -> void:
	for c in _box.get_children():
		c.queue_free()
	_shade.color = Color(0.05, 0.03, 0.02, shade)
	_shade.mouse_filter = MOUSE_FILTER_STOP if shade > 0.0 else MOUSE_FILTER_IGNORE


func _label(text: String, fs: int, col := CREAM, outline := 0) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	if outline > 0:
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_outline_color", Color("#2a1408"))
	return l


func _button(text: String, act: Callable, main := false, w := 260.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(w, 46)
	b.size_flags_horizontal = SIZE_SHRINK_CENTER
	if main:
		b.theme_type_variation = "Primary"
	b.pressed.connect(func():
		game.sfx.play("select")
		act.call())
	b.mouse_entered.connect(func(): game.sfx.play("hover", 0.03, 0.0, -4.0))
	return b


## Khung giữa màn hình chứa một cột nội dung.
func _panel(items: Array, w := 380.0, gap := 12) -> void:
	var cc := CenterContainer.new()
	cc.set_anchors_preset(PRESET_FULL_RECT)
	cc.mouse_filter = MOUSE_FILTER_IGNORE
	_box.add_child(cc)
	var pc := PanelContainer.new()
	pc.custom_minimum_size.x = w
	cc.add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	pc.add_child(v)
	for i in items:
		v.add_child(i)


func _focus(b: Control) -> void:
	b.call_deferred("grab_focus", true)


func _spacer(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = h
	return c


func _loading(text: String) -> void:
	_clear(1.0)
	var l := _label(text, 22, YELLOW)
	l.set_anchors_preset(PRESET_FULL_RECT)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_box.add_child(l)


# ---------------------------------------------------------------- màn hình

func show_screen(name: String) -> void:
	match name:
		"menu":
			_main()
		"levels":
			_levels()
		"pause":
			_pause()
		_:
			_clear(0.0)


func _main() -> void:
	_back = "menu"
	_clear(0.3)
	var v := VBoxContainer.new()
	v.set_anchors_preset(PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 12)
	_box.add_child(v)
	v.add_child(_label("THÀNH LŨY CUỐI CÙNG", 54, Color("#ffd84a"), 14))
	v.add_child(_label("Giữ cổng thành trước đạo quân xương", 19, Color.WHITE, 8))
	v.add_child(_spacer(22))
	var play := _button("Vào trận", func(): game.go_screen("levels"), true)
	v.add_child(play)
	v.add_child(_button("Cài đặt", _settings))
	v.add_child(_button("Thoát game", func(): get_tree().quit()))
	_focus(play)


## Chọn màn: hàng trên chọn vùng, dưới là 10 màn của vùng đó.
func _levels() -> void:
	_clear(0.68)
	var regions := Levels.regions()
	if _region < 0:
		_region = Levels.get_level(mini(game.save.open_count(), Levels.count()) - 1).region
	var title := _label("Chọn màn chơi", 30, Color("#ffd84a"), 8)
	title.position = Vector2(0, 12)
	title.size = Vector2(Data.W, 42)
	_box.add_child(title)
	var tabs := HBoxContainer.new()
	tabs.position = Vector2(40, 62)
	tabs.size = Vector2(Data.W - 80, 46)
	tabs.add_theme_constant_override("separation", 12)
	_box.add_child(tabs)
	for r in regions.size():
		var got := 0
		for i in regions[r].levels:
			got += game.save.stars_of(i)
		var b := _button("%s   %d/%d ★" % [regions[r].name, got, regions[r].levels.size() * 3], func():
			_region = r
			_levels(), r == _region)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		tabs.add_child(b)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.position = Vector2(40, 120)
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_box.add_child(grid)
	_info = _label("", 14)
	_info.position = Vector2(40, 506)
	_info.size = Vector2(Data.W - 80, 62)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_box.add_child(_info)
	var pick: Button = null
	for i in regions[_region].levels:
		var b := _card(i)
		grid.add_child(b)
		if not b.disabled:
			pick = b
	var back := _button("Về menu", func(): game.go_screen("menu"), false, 180)
	back.position = Vector2(Data.W / 2 - 90, 578)
	_box.add_child(back)
	if pick == null:
		_info.text = "Thắng màn trùm của vùng trước để mở vùng này"
	_focus(back if pick == null else pick)


func _card(i: int) -> Button:
	var m := Levels.get_level(i)
	var open: bool = game.save.unlocked(i)
	var b := _button("", func(): _start(i))
	b.disabled = not open
	b.custom_minimum_size = Vector2(168, 184)
	b.mouse_entered.connect(_describe.bind(i))
	b.focus_entered.connect(_describe.bind(i))
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 9)
	v.mouse_filter = MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 4)
	b.add_child(v)
	var pic: Control = MiniMap.make(m)
	if m.made >= 0:
		var t := TextureRect.new()
		t.texture = load("res://ui/map_%d.png" % m.made)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		t.mouse_filter = MOUSE_FILTER_IGNORE
		pic = t
	pic.custom_minimum_size.y = 100
	pic.modulate = Color.WHITE if open else Color(0.36, 0.36, 0.42)
	v.add_child(pic)
	var name := _label("%d. %s" % [m.num, m.name], 14, YELLOW if open else Color("#b5aa98"))
	name.clip_text = true
	v.add_child(name)
	if open:
		v.add_child(Stars.make(game.save.stars_of(i), 9.0))
	else:
		v.add_child(_label("Chưa mở", 12, Color("#b5aa98")))
	return b


## Dòng mô tả dưới lưới, đổi theo màn đang trỏ vào.
func _describe(i: int) -> void:
	if not is_instance_valid(_info):
		return
	var m := Levels.get_level(i)
	if not game.save.unlocked(i):
		_info.text = "Thắng màn %d để mở" % (m.num - 1)
		return
	var s := "%s\n%d đợt quái · %d ngả đường · %d ô xây tháp" % [m.desc, m.waves.size(), m.paths.size(), m.slots.size()]
	if m.made >= 0:
		s += " · Có trùm"
	if not Levels.rules(m).is_empty():
		s += "\nLuật riêng: " + " · ".join(Levels.rules(m))
	_info.text = s


func _start(i: int) -> void:
	var m := Levels.get_level(i)
	var text := "Màn %d: %s\nĐang dựng cảnh…" % [m.num, m.name]
	if not Levels.rules(m).is_empty():
		text += "\n\nLuật riêng: " + " · ".join(Levels.rules(m))
	_region = m.region
	_loading(text)
	await get_tree().process_frame
	await get_tree().process_frame
	game.start_level(i)


func _pause() -> void:
	_back = "pause"
	_clear(0.5)
	var go := _button("Chơi tiếp", game.toggle_pause, true)
	_panel([_label("Tạm dừng", 30, Color("#ffd84a")), go, _button("Chơi lại từ đầu", _replay), _button("Cài đặt", _settings),
		_button("Chọn màn khác", func(): game.go_screen("levels")), _spacer(2),
		_label("Lăn chuột: phóng to · Kéo chuột: dời bản đồ\nPhím 1 2 3: tướng, thiên thạch, dân quân · F: tốc độ", 13)])
	_focus(go)


func _replay() -> void:
	game.new_game()
	show_screen("play")


func _settings() -> void:
	_clear(0.5)
	var sv = game.save
	var items := [_label("Cài đặt", 30, Color("#ffd84a"))]
	var first: Control = null
	for q in [["Tiếng động", "sfx_vol"], ["Nhạc nền", "music_vol"]]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		var l := _label(q[0], 17)
		l.custom_minimum_size.x = 104
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.add_child(l)
		var s := HSlider.new()
		s.max_value = 1.0
		s.step = 0.05
		s.value = sv.get(q[1])
		s.custom_minimum_size = Vector2(190, 44)
		s.size_flags_vertical = SIZE_SHRINK_CENTER
		s.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(s)
		var n := _label("%d%%" % roundi(s.value * 100), 15)
		n.custom_minimum_size.x = 48
		row.add_child(n)
		s.value_changed.connect(func(x: float):
			sv.set(q[1], x)
			n.text = "%d%%" % roundi(x * 100)
			game.sfx.set_volumes(sv.sfx_vol, sv.music_vol)
			if q[1] == "sfx_vol":
				game.sfx.play("select"))
		items.append(row)
		if first == null:
			first = s
	var c := CheckButton.new()
	c.text = "Rung màn hình khi nổ lớn"
	c.custom_minimum_size.y = 44
	c.button_pressed = sv.shake
	c.toggled.connect(func(on: bool): sv.shake = on)
	items.append(c)
	items.append(_button("Lưu và quay lại", func():
		sv.store()
		show_screen(_back), true))
	_panel(items, 440.0)
	_focus(first)


func show_end(win: bool, stars: int) -> void:
	_clear(0.55)
	var items := []
	var main: Button
	if win:
		items.append(_label("Chiến thắng!", 38, Color("#ffd84a")))
		items.append(Stars.make(stars, 24.0))
		items.append(_label("Còn %d/%d mạng" % [game.lives, game.map.lives] + ("" if stars == 3 else "\nGiữ được từ %d mạng sẽ có %d sao" % [game.star_lives(stars + 1), stars + 1]), 16))
		if game.level + 1 < Levels.count():
			main = _button("Sang màn kế tiếp", func(): _start(game.level + 1), true)
			items.append(main)
			items.append(_button("Chơi lại", _replay))
		else:
			items.append(_label("Bạn đã giữ vững cả ba vùng đất!", 16, YELLOW))
			main = _button("Chơi lại", _replay, true)
			items.append(main)
	else:
		items.append(_label("Thành đã thất thủ", 34, Color("#ff9a8a")))
		items.append(_label("Trụ được tới đợt %d/%d" % [game.wave, game.total_waves()], 17))
		main = _button("Chơi lại", _replay, true)
		items.append(main)
	items.append(_button("Chọn màn khác", func(): game.go_screen("levels")))
	_panel(items)
	_focus(main)


## Bản đồ thu nhỏ vẽ thẳng từ dữ liệu màn chơi, khỏi phải kèm ảnh cho từng màn.
class MiniMap extends Control:
	const GRASS := [Color("#7f8a48"), Color("#56704a"), Color("#d7e0ec")]
	const ROAD := [Color("#cda56c"), Color("#c39a63"), Color("#a9adb8")]
	var m: Dictionary

	static func make(level: Dictionary) -> MiniMap:
		var c := MiniMap.new()
		c.m = level
		c.clip_contents = true
		c.mouse_filter = MOUSE_FILTER_IGNORE
		return c

	func _draw() -> void:
		var dark: float = 0.45 if m.night else 0.0
		var k := size / Vector2(960, 640)
		draw_rect(Rect2(Vector2.ZERO, size), GRASS[m.theme].darkened(dark))
		var wet: Color = (Color("#9cc9e6") if m.theme == 2 else Color("#4b98a6")).darkened(dark)
		for w in m.water:
			_strip([w[0] * k, w[1] * k], w[2] * 2.0 * k.x, wet)
		for pass_no in 2:
			for p in m.paths:
				var pts: Array = p.map(func(q): return q * k)
				_strip(pts, (84.0 if pass_no == 0 else 62.0) * k.x, ROAD[m.theme].darkened(dark + (0.25 if pass_no == 0 else 0.0)))
		for b in m.bridges:
			draw_rect(Rect2((b - Vector2(54, 40)) * k, Vector2(108, 80) * k), Color("#7a4a24").darkened(dark))
		for s in m.slots:
			draw_circle(s * k, 3.0, Color("#3b332b"))
		var g: Vector2 = m.gate[0] * k
		draw_rect(Rect2(g - Vector2(6, 6), Vector2(12, 12)), Color("#ffe7a0"))
		draw_rect(Rect2(g - Vector2(4.5, 4.5), Vector2(9, 9)), Color("#c3281e"))

	func _strip(pts: Array, w: float, col: Color) -> void:
		for i in pts.size() - 1:
			draw_line(pts[i], pts[i + 1], col, w)
		for p in pts:
			draw_circle(p, w / 2.0, col)


## Hàng 3 ngôi sao; sao chưa đạt chỉ có viền.
class Stars extends Control:
	var n := 0
	var r := 14.0

	static func make(count: int, radius: float) -> Stars:
		var s := Stars.new()
		s.n = count
		s.r = radius
		s.custom_minimum_size = Vector2(radius * 8.0, radius * 2.3)
		s.size_flags_horizontal = SIZE_SHRINK_CENTER
		s.mouse_filter = MOUSE_FILTER_IGNORE
		s.tooltip_text = "%d trên 3 sao" % count
		return s

	func _draw() -> void:
		for i in 3:
			var c := Vector2(size.x / 2.0 + (i - 1) * r * 2.6, size.y / 2.0 + r * 0.1)
			var pts := PackedVector2Array()
			for k in 10:
				pts.append(c + Vector2.from_angle(-PI / 2 + k * PI / 5) * (r * 0.46 if k % 2 else r))
			draw_colored_polygon(pts, Color("#ffd24a") if i < n else Color("#3a2c1c"))
			pts.append(pts[0])
			draw_polyline(pts, Color("#fff0b8") if i < n else Color("#a08a60"), 1.6, true)
