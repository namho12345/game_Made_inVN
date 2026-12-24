extends Control
## Các màn hình ngoài trận: menu chính, chọn màn, chọn tướng, tạm dừng, cài đặt, kết trận, chờ dựng bản đồ.
## Dùng nút thật của Godot nên đi được bằng bàn phím và có viền khi chọn.

const Data = preload("res://scripts/data.gd")
const Levels = preload("res://scripts/levels.gd")
const Heroes = preload("res://scripts/heroes.gd")
const Painter = preload("res://scripts/painter.gd")
const SkillIcons = preload("res://scripts/skill_icons.gd")

const GOLD := Color("#d9b25a")
const CREAM := Color("#f0e4c8")
const YELLOW := Color("#ffe7a0")
const DARK := Color("#1c120a")

var game
var _box: Control
var _shade: ColorRect
var _back := "menu"
## Màn sắp vào, và tướng đang xem chi tiết ở màn chọn tướng.
var _next := 0
var _look := ""
## Vừa bấm nâng kỹ năng thứ mấy, để dựng lại màn hình thì viền chọn vẫn nằm ở nút đó.
var _raised := -1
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
		"heroes":
			_heroes()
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
	v.add_child(_button(_upgrade_text(), _open_heroes))
	v.add_child(_button("Cài đặt", _settings))
	v.add_child(_button("Thoát game", func(): get_tree().quit()))
	_focus(play)


func _upgrade_text() -> String:
	return "Nâng cấp tướng" + (" (%d điểm)" % game.save.points() if game.save.points() > 0 else "")


## Mở màn hình tướng khi chưa chọn màn: sẵn sàng cho màn xa nhất đang mở.
func _open_heroes() -> void:
	_pick_heroes(mini(game.save.open_count(), Levels.count()) - 1)


## Chọn màn: hàng trên chọn vùng, dưới là các màn của vùng đó. Vùng chỉ có một màn thì thẻ to ra.
func _levels() -> void:
	_clear(0.68)
	var regions := Levels.regions()
	if _region < 0:
		_region = Levels.get_level(mini(game.save.open_count(), Levels.count()) - 1).region
	_title("Chọn màn chơi", 0.0)
	var sum := _label("Đã có %d/%d sao · mỗi sao là một điểm kỹ năng và giúp mở khoá tướng" % [game.save.total_stars(), Levels.count() * 3], 14, CREAM, 5)
	sum.position = Vector2(0, 40)
	sum.size.x = Data.W
	_box.add_child(sum)
	var tabs := HBoxContainer.new()
	tabs.position = Vector2(24, 63)
	tabs.size = Vector2(Data.W - 48, 46)
	tabs.add_theme_constant_override("separation", 8)
	_box.add_child(tabs)
	for r in regions.size():
		var got := 0
		for i in regions[r].levels:
			got += game.save.stars_of(i)
		var b := _button("%s\n%d/%d sao" % [regions[r].name, got, regions[r].levels.size() * 3], func():
			_region = r
			_levels(), r == _region, 0.0)
		b.add_theme_font_size_override("font_size", 14)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		tabs.add_child(b)
	var grid := GridContainer.new()
	var alone: bool = regions[_region].levels.size() == 1
	grid.columns = 5
	grid.position = Vector2(Data.W / 2 - 230, 134) if alone else Vector2(40, 134)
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
		var b := _card(i, alone)
		grid.add_child(b)
		if not b.disabled:
			pick = b
	var back := _button("Về menu", func(): game.go_screen("menu"), false, 240)
	back.position = Vector2(Data.W / 2 - 250, 578)
	_box.add_child(back)
	var up := _button(_upgrade_text(), _open_heroes, false, 240)
	up.position = Vector2(Data.W / 2 + 10, 578)
	_box.add_child(up)
	if pick == null:
		_info.text = "Thắng màn trùm của vùng trước để mở vùng này"
	_focus(back if pick == null else pick)


func _title(text: String, y: float) -> void:
	var title := _label(text, 34, Color("#ffd84a"), 8)
	title.position = Vector2(0, y)
	title.size = Vector2(Data.W, 48)
	_box.add_child(title)


# ---------------------------------------------------------------- chọn tướng

func _pick_heroes(map_idx: int) -> void:
	_next = map_idx
	_look = ""
	game.go_screen("heroes")


func _heroes() -> void:
	_clear(0.66)
	var sv = game.save
	var stars: int = sv.total_stars()
	sv.heroes = Heroes.clean_pick(sv.heroes, stars)
	if _look == "":
		_look = sv.heroes[0]
	_title("Nâng cấp và chọn %d tướng" % Heroes.PICK, 6.0)
	var sub := _label("Màn %d: %s" % [_next + 1, Levels.get_level(_next).name], 15, CREAM, 5)
	sub.position = Vector2(0, 52)
	sub.size.x = Data.W
	_box.add_child(sub)
	var h := HBoxContainer.new()
	h.position = Vector2(24, 82)
	h.size = Vector2(Data.W - 48, 182)
	h.add_theme_constant_override("separation", 12)
	_box.add_child(h)
	for id in Heroes.ORDER:
		var b := _hero_card(id, stars)
		h.add_child(b)
		if id == _look:
			_focus(b)
	_hero_detail()
	var go := _button("Vào màn %d" % (_next + 1), func(): _start(_next), true, 220)
	go.position = Vector2(Data.W / 2 + 10, 574)
	_box.add_child(go)
	var back := _button("Đổi màn", func(): game.go_screen("levels"), false, 220)
	back.position = Vector2(Data.W / 2 - 230, 574)
	_box.add_child(back)


func _hero_card(id: String, stars: int) -> Button:
	var d: Dictionary = Heroes.HEROES[id]
	var open := Heroes.unlocked(id, stars)
	var on: bool = game.save.heroes.has(id)
	var b := _button("", func(): _toggle_hero(id))
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 182)
	if on:
		b.add_theme_stylebox_override("normal", _sb(Color(0.33, 0.23, 0.10, 0.97), Color("#ffe07a"), 4))
	elif not open:
		b.add_theme_stylebox_override("normal", _sb(Color(0.13, 0.11, 0.1, 0.92), Color("#6a5c44")))
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 8)
	v.mouse_filter = MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 1)
	b.add_child(v)
	var pic := TextureRect.new()
	pic.texture = game.icons.atlas(d.look)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size.y = 90
	pic.mouse_filter = MOUSE_FILTER_IGNORE
	pic.modulate = Color.WHITE if open else Color(0.2, 0.2, 0.24)
	v.add_child(pic)
	v.add_child(_label(d.name, 18, YELLOW if open else Color("#c8bda8")))
	v.add_child(_label(d.role, 14))
	v.add_child(_label("Đã chọn" if on else ("Bấm để chọn" if open else "Cần %d sao" % d.stars), 14, Color("#8df0a0") if on else (CREAM if open else Color("#ffb59a"))))
	return b


## Chọn thêm một tướng; đã đủ thì người chọn trước nhất nhường chỗ. Tướng chưa mở khoá chỉ xem được chiêu.
func _toggle_hero(id: String) -> void:
	var sv = game.save
	_raised = -1
	_look = id
	if Heroes.unlocked(id, sv.total_stars()) and not sv.heroes.has(id):
		sv.heroes.append(id)
		while sv.heroes.size() > Heroes.PICK:
			sv.heroes.pop_front()
		sv.store()
	_heroes()


## Khung dưới: ba kỹ năng của tướng đang xem, nâng bằng điểm nhận được khi thắng màn.
func _hero_detail() -> void:
	var d: Dictionary = Heroes.HEROES[_look]
	var sv = game.save
	var open := Heroes.unlocked(_look, sv.total_stars())
	var pc := PanelContainer.new()
	pc.position = Vector2(24, 276)
	pc.size = Vector2(Data.W - 48, 288)
	pc.add_theme_stylebox_override("panel", _sb(Color(0.1, 0.063, 0.03, 0.95), GOLD, 2, 12))
	_box.add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	pc.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	head.custom_minimum_size.y = 44
	v.add_child(head)
	var who := _label("%s · %s" % [d.name, d.desc], 16, YELLOW)
	who.size_flags_horizontal = SIZE_EXPAND_FILL
	who.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	head.add_child(who)
	head.add_child(_label("Còn %d điểm kỹ năng" % sv.points(), 17, Color("#9fe0ff") if sv.points() > 0 else CREAM))
	if Heroes.cost(sv.ranks_of(_look)) > 0:
		var back := _button("Đặt lại", func():
			sv.reset_skills(_look)
			_heroes(), false, 0.0)
		back.add_theme_font_size_override("font_size", 14)
		back.custom_minimum_size.y = 44
		back.tooltip_text = "Lấy lại %d điểm đã dùng cho %s" % [Heroes.cost(sv.ranks_of(_look)), d.name]
		head.add_child(back)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	row.size_flags_vertical = SIZE_EXPAND_FILL
	v.add_child(row)
	for i in 3:
		row.add_child(_skill_column(i, open))


func _skill_column(i: int, open: bool) -> Control:
	var s: Dictionary = Heroes.HEROES[_look].skills[i]
	var sv = game.save
	var r: int = sv.ranks_of(_look)[i]
	var col := VBoxContainer.new()
	col.size_flags_horizontal = SIZE_EXPAND_FILL
	col.custom_minimum_size.x = 270
	col.add_theme_constant_override("separation", 4)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	col.add_child(top)
	top.add_child(SkillBadge.make(s.id))
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", 0)
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_child(names)
	for q in [[s.name, 16, Color.WHITE], ["Chủ động · hồi %d giây" % s.cd if i == 0 else "Bị động", 13, Color("#ffcf8a") if i == 0 else Color("#a9ecff")]]:
		var l := _label(q[0], q[1], q[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		names.add_child(l)
	var pips := Pips.make(r)
	col.add_child(pips)
	var lines := [["Đang có: " + Heroes.info(s, r) if r > 0 else "Chưa học", CREAM]]
	if r < Heroes.SKILL_MAX:
		lines.append(["Bậc %d: %s" % [r + 1, Heroes.info(s, r + 1)], Color("#a9ecff")])
	for q in lines:
		var t := _label(q[0], 13, q[1])
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.custom_minimum_size.x = 260
		col.add_child(t)
	var gap := Control.new()
	gap.size_flags_vertical = SIZE_EXPAND_FILL
	col.add_child(gap)
	var text := "Nâng bậc %d: %d điểm" % [r + 1, r + 1]
	if not open:
		text = "Cần %d sao để mở tướng" % Heroes.HEROES[_look].stars
	elif r >= Heroes.SKILL_MAX:
		text = "Đã tối đa"
	elif not sv.can_raise(_look, i):
		text = "Bậc %d cần %d điểm" % [r + 1, r + 1]
	var b := _button(text, _raise.bind(i), true, 0.0)
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	b.custom_minimum_size.y = 44
	b.add_theme_font_size_override("font_size", 15)
	b.disabled = not sv.can_raise(_look, i)
	col.add_child(b)
	if _raised == i and not b.disabled:
		_focus(b)
	return col


func _raise(i: int) -> void:
	if game.save.raise_skill(_look, i):
		game.sfx.play("upgrade", 0.1, 0.0)
	_raised = i
	_heroes()
	_raised = -1


func _card(i: int, big := false) -> Button:
	var m := Levels.get_level(i)
	var open: bool = game.save.unlocked(i)
	var b := _button("", func(): _pick_heroes(i))
	b.disabled = not open
	b.custom_minimum_size = Vector2(460, 360) if big else Vector2(168, 178)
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
	pic.custom_minimum_size.y = 270 if big else 98
	pic.modulate = Color.WHITE if open else Color(0.36, 0.36, 0.42)
	v.add_child(pic)
	var name := _label("%d. %s" % [m.num, m.name], 20 if big else 14, YELLOW if open else Color("#b5aa98"))
	name.clip_text = true
	v.add_child(name)
	if open:
		v.add_child(Stars.make(game.save.stars_of(i), 13.0 if big else 9.0))
	else:
		v.add_child(_label("Chưa mở", 14 if big else 12, Color("#b5aa98")))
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
		_label("Lăn chuột: phóng to · Kéo chuột: dời bản đồ\nPhím 1–6: hàng nút góc trái dưới · F: tốc độ", 13)])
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
			sv.mute = false   # kéo âm lượng nghĩa là muốn nghe lại
			game.sfx.set_mute(false)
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
	var net := CheckButton.new()
	net.text = "Đồ hoạ chất lượng cao"
	net.custom_minimum_size.y = 44
	net.button_pressed = sv.sharp
	net.toggled.connect(func(on: bool):
		sv.sharp = on
		game.set_sharp(on))
	items.append(net)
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
		if game.gained > 0:
			items.append(_label("Nhận %d điểm kỹ năng" % game.gained, 18, Color("#9fe0ff")))
		var last: bool = game.level + 1 >= Levels.count()
		if last:
			items.append(_label("Bạn đã giữ vững mọi vùng đất!", 16, YELLOW))
		# còn điểm thì mời nâng tướng ngay; cùng màn hình đó có nút vào màn kế tiếp
		main = _button(_upgrade_text() if game.save.points() > 0 or last else "Sang màn kế tiếp", func(): _pick_heroes(mini(game.level + 1, Levels.count() - 1)), true)
		items.append(main)
		items.append(_button("Chơi lại", _replay))
	else:
		items.append(_label("Thành đã thất thủ", 34, Color("#ff9a8a")))
		items.append(_label("Trụ được tới đợt %d/%d" % [game.wave, game.total_waves()], 17))
		main = _button("Chơi lại", _replay, true)
		items.append(main)
		items.append(_button(_upgrade_text(), func(): _pick_heroes(game.level)))
	items.append(_button("Chọn màn khác", func(): game.go_screen("levels")))
	_panel(items)
	_focus(main)


## Biểu tượng chiêu trong vòng tròn.
class SkillBadge extends Control:
	var id := ""

	static func make(skill: String) -> SkillBadge:
		var s := SkillBadge.new()
		s.id = skill
		s.custom_minimum_size = Vector2(48, 48)
		s.size_flags_horizontal = SIZE_SHRINK_CENTER
		s.mouse_filter = MOUSE_FILTER_IGNORE
		return s

	func _draw() -> void:
		draw_circle(size / 2.0, 23.0, GOLD)
		draw_circle(size / 2.0, 21.0, Color("#3d2814"))
		SkillIcons.draw(Painter.new(self), id, size / 2.0, 1.25)
		draw_set_transform_matrix(Transform2D.IDENTITY)


## Bậc kỹ năng: ô đã đạt tô đầy, ô chưa đạt chỉ có viền, kèm chữ "Bậc 2/5".
class Pips extends Control:
	var n := 0

	static func make(rank: int) -> Pips:
		var c := Pips.new()
		c.n = rank
		c.custom_minimum_size = Vector2(0, 18)
		c.mouse_filter = MOUSE_FILTER_IGNORE
		return c

	func _draw() -> void:
		for i in Heroes.SKILL_MAX:
			var q := Rect2(i * 26.0, 5, 22, 8)
			draw_rect(q, Color("#ffd24a") if i < n else Color("#3a2c1c"))
			draw_rect(q, Color("#fff0b8") if i < n else Color("#a08a60"), false, 1.2)
		draw_string(get_theme_default_font(), Vector2(Heroes.SKILL_MAX * 26.0 + 6, 14), "Bậc %d/%d" % [n, Heroes.SKILL_MAX], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, CREAM)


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
