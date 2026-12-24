extends Control
## Màn hình chính chia tab (trang chính, chọn màn, tướng, trụ, quái, thành tựu, cài đặt), và các bảng trong trận: tạm dừng, cài đặt, kết trận, chờ dựng bản đồ.
## Dùng nút thật của Godot nên đi được bằng bàn phím và có viền khi chọn.

const Data = preload("res://scripts/data.gd")
const Levels = preload("res://scripts/levels.gd")
const Heroes = preload("res://scripts/heroes.gd")
const Painter = preload("res://scripts/painter.gd")
const SkillIcons = preload("res://scripts/skill_icons.gd")
const TrailMap = preload("res://scripts/trail_map.gd")
const Feats = preload("res://scripts/feats.gd")
const Toast = preload("res://scripts/toast.gd")
const Stats = preload("res://scripts/stats.gd")

const GOLD := Color("#d9b25a")
const CREAM := Color("#f0e4c8")
const YELLOW := Color("#ffe7a0")
const DARK := Color("#1c120a")
const HARD := Color("#ff7a4a")

var game
var _box: Control
var _shade: ColorRect
## Đang ở màn hình nào: "menu", "levels", "heroes", "towers", "pause", "settings", "confirm", "foes", "feats", "intro", "end", "play", "loading".
var page := "loading"
## Con quái đang xem trong sổ tay.
var _foe := ""
## Tướng đang xem chi tiết ở tab Tướng.
var _look := ""
## Loại trụ đang xem ở tab Trụ.
var _tower := "archer"
## Vừa bấm nâng cột thứ mấy (tab Tướng, tab Trụ), để dựng lại màn hình thì viền chọn vẫn nằm ở nút đó.
var _raised := -1
var _region := -1
var _info: VBoxContainer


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
	_loading("Đang tải...")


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
	t.set_icon("checked", "CheckButton", _switch(true))
	t.set_icon("unchecked", "CheckButton", _switch(false))
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(st, "CheckButton", CREAM)
	for st in ["normal", "hover", "pressed", "hover_pressed"]:
		t.set_stylebox(st, "CheckButton", StyleBoxEmpty.new())
	return t


## Nút gạt: bật thì vàng và núm nằm bên phải, tắt thì xám và núm nằm bên trái.
static func _switch(on: bool) -> ImageTexture:
	const W := 48
	const H := 26
	var im := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	var knob := Vector2(W - H / 2.0 if on else H / 2.0, H / 2.0)
	for y in H:
		for x in W:
			var p := Vector2(x + 0.5, y + 0.5)
			var d := p.distance_to(Vector2(clampf(p.x, H / 2.0, W - H / 2.0), H / 2.0))
			var rim := Color("#fff0b8") if on else Color("#8a7c68")
			var c := rim.lerp(Color("#e0a92e") if on else Color("#3a332b"), clampf(H / 2.0 - 2.0 - d + 0.5, 0.0, 1.0))
			c = c.lerp(Color.WHITE if on else Color("#a89c8a"), clampf(8.5 - p.distance_to(knob), 0.0, 1.0))
			c.a = clampf(H / 2.0 - d, 0.0, 1.0)
			im.set_pixel(x, y, c)
	return ImageTexture.create_from_image(im)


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
	page = "loading"
	_clear(1.0)
	var l := _label(text, 22, YELLOW)
	l.set_anchors_preset(PRESET_FULL_RECT)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_box.add_child(l)


# ---------------------------------------------------------------- màn hình

## Phím Esc ở các màn menu: lùi một bước. Trả về false nếu ở đây Esc không có việc gì.
func back() -> bool:
	match page:
		"settings":
			_leave_settings()
		"confirm":
			show_screen("pause")
		"levels", "heroes", "towers", "foes", "feats", "intro", "end":
			game.go_screen("menu")
		_:
			return false
	return true


func show_screen(name: String) -> void:
	page = name
	match name:
		"menu":
			_main()
		"levels":
			_levels()
		"heroes":
			_heroes()
		"towers":
			_towers()
		"pause":
			_pause()
		"foes":
			_foes()
		"feats":
			_feats()
		"settings":
			_settings()
		_:
			_clear(0.0)


const TABS := [["menu", "Trang chính"], ["levels", "Chọn màn"], ["heroes", "Tướng"], ["towers", "Trụ"], ["foes", "Quái"], ["feats", "Thành tựu"], ["settings", "Cài đặt"]]

## Hàng tab trên cùng của màn hình chính. Còn điểm chưa dùng thì tab Tướng và tab Trụ ghi kèm số điểm.
func _tabs() -> void:
	var row := HBoxContainer.new()
	row.position = Vector2(24, 8)
	row.size = Vector2(Data.W - 48, 44)
	row.add_theme_constant_override("separation", 6)
	_box.add_child(row)
	for q in TABS:
		var text: String = q[1]
		if q[0] in ["heroes", "towers"] and game.save.points() > 0:
			text += " (%d)" % game.save.points()
		var b := _button(text, func():
			game.save.store()
			game.go_screen(q[0]), q[0] == page, 0.0)
		b.custom_minimum_size.y = 44
		b.add_theme_font_size_override("font_size", 16)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(b)


## Màn xa nhất đang mở.
func _newest() -> int:
	return mini(game.save.open_count(), Levels.count()) - 1


func _main() -> void:
	_clear(0.3)
	_tabs()
	var v := VBoxContainer.new()
	v.set_anchors_preset(PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 12)
	_box.add_child(v)
	v.add_child(_label("THÀNH LŨY CUỐI CÙNG", 54, Color("#ffd84a"), 14))
	v.add_child(_spacer(22))
	var play := _button("Chơi màn %d" % (_newest() + 1), func():
		game.mode = ""
		_play(_newest()), true)
	v.add_child(play)
	v.add_child(_button("Thoát game", func(): get_tree().quit()))
	_focus(play)


## Chọn màn: hàng trên chọn vùng, giữa là bản đồ của vùng đó (bấm nút tròn là chơi), bên phải là thông tin màn đang trỏ vào, dưới cùng chọn mức chơi.
func _levels() -> void:
	_clear(0.68)
	var regions := Levels.regions()
	if _region < 0:
		_region = Levels.get_level(_newest()).region
	_tabs()
	var tabs := HBoxContainer.new()
	tabs.position = Vector2(24, 60)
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
	var pc := PanelContainer.new()
	pc.position = Vector2(674, 128)
	pc.size = Vector2(Data.W - 24 - 674, TrailMap.TALL)
	pc.add_theme_stylebox_override("panel", _sb(Color(0.1, 0.063, 0.03, 0.95), GOLD, 2, 10))
	_box.add_child(pc)
	_info = VBoxContainer.new()
	_info.add_theme_constant_override("separation", 6)
	pc.add_child(_info)
	var pick := _trail_map(regions[_region])
	var row := HBoxContainer.new()
	row.position = Vector2(Data.W / 2 - 240, 578)
	row.size = Vector2(480, 46)
	row.add_theme_constant_override("separation", 8)
	_box.add_child(row)
	for q in MODES:
		var b := _button(q[1], func():
			game.mode = q[0]
			_levels(), q[0] == game.mode, 0.0)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.tooltip_text = q[2]
		row.add_child(b)
		if pick == null and q[0] == game.mode:
			_focus(b)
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
	map.position = Vector2(24, 128)
	_box.add_child(map)
	var pick: Button = null
	for k in list.size():
		var i: int = list[k]
		var b = TrailMap.Stop.make(i + 1, Levels.get_level(i).boss, game.font)
		b.disabled = not (game.save.unlocked(i) and mode_for(i) == game.mode)
		b.stars = game.save.stars_of(i)
		b.hard = game.save.hard_won(i)
		b.next = not b.disabled and i == _newest() and b.stars == 0
		b.position = map.spots[k] - b.mid()
		b.pressed.connect(func():
			game.sfx.play("select")
			_play(i))
		b.mouse_entered.connect(func():
			game.sfx.play("hover", 0.03, 0.0, -4.0)
			_describe(i))
		b.focus_entered.connect(_describe.bind(i))
		map.add_child(b)
		if not b.disabled:
			pick = b
	map.link()
	return pick


# ---------------------------------------------------------------- sổ tay quái

func _foes() -> void:
	_clear(0.72)
	var seen: Dictionary = game.save.seen
	var kinds: Array = Data.ENEMIES.keys()
	if _foe == "" or not seen.has(_foe):
		_foe = ""
		for k in kinds:
			if seen.has(k):
				_foe = k
				break
	_tabs()
	var sub := _label("Đã gặp %d/%d" % [kinds.filter(func(k): return seen.has(k)).size(), kinds.size()], 15, CREAM, 5)
	sub.position = Vector2(0, 57)
	sub.size.x = Data.W
	_box.add_child(sub)
	var grid := GridContainer.new()
	grid.columns = 7
	grid.position = Vector2(24, 82)
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	_box.add_child(grid)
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
	var b := _button("", func():
		_foe = k
		_foes(), false, 0.0)
	b.custom_minimum_size = Vector2(123, 90)
	b.disabled = not met
	if k == _foe:
		b.add_theme_stylebox_override("normal", _sb(Color(0.33, 0.23, 0.10, 0.97), Color("#ffe07a"), 4))
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 3)
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = MOUSE_FILTER_IGNORE
	b.add_child(v)
	var pic := TextureRect.new()
	pic.texture = game.icons.atlas(k)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size.y = 63
	pic.mouse_filter = MOUSE_FILTER_IGNORE
	pic.modulate = Color.WHITE if met else Color(0, 0, 0, 0.75)
	v.add_child(pic)
	v.add_child(_label(Data.ENEMIES[k].name if met else "Chưa gặp", 12, Color("#ffb0a0") if met and Data.ENEMIES[k].get("boss", false) else (YELLOW if met else Color("#b5aa98"))))
	return b


func _foe_detail() -> void:
	var pc := PanelContainer.new()
	pc.position = Vector2(24, 374)
	pc.size = Vector2(Data.W - 48, 248)
	pc.add_theme_stylebox_override("panel", _sb(Color(0.1, 0.063, 0.03, 0.95), GOLD, 2, 14))
	_box.add_child(pc)
	if _foe == "":
		pc.add_child(_label("Chưa gặp quái nào", 17, YELLOW))
		return
	var d: Dictionary = Data.ENEMIES[_foe]
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 9)
	pc.add_child(v)
	v.add_child(_label("%s - %s" % [d.name, d.desc], 18, YELLOW))
	var pace: String = "rất nhanh" if d.spd >= 75 else ("nhanh" if d.spd >= 55 else ("trung bình" if d.spd >= 38 else "chậm"))
	var hit: String = "0" if d.atk[1] == 0 else "%d-%d" % d.atk
	v.add_child(_label("Máu %d    Sát thương %s    Giáp %d%%    Kháng phép %d%%    Tốc độ %s" % [d.hp, hit, roundi(d.armor * 100), roundi(d.mres * 100), pace], 15))
	v.add_child(_label("Thưởng %d vàng    Lọt thành -%d mạng" % [d.gold, d.life], 15))
	for s in foe_tips(d):
		var l := _label(s, 14, Color("#a9ecff"))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)


## Kiểu đánh thêm của trùm khi còn nửa máu.
const RAGES := {"rocks": "ném đá vào chỗ đông quân", "charge": "lao thẳng, không chặn được", "raise": "dựng dậy quái chết gần đó",
	"venom": "phun vũng độc", "melt": "giảm giáp, làm bỏng quân đứng gần, nện đất khóa trụ"}


## Mẹo khắc chế, suy thẳng từ chỉ số nên đổi cân bằng thì chữ tự đúng theo.
static func foe_tips(d: Dictionary) -> Array:
	var out := []
	if d.has("dig"):
		out.append("Dưới đất thì không bắn trúng, không chặn được")
	if d.has("freeze"):
		out.append("Đóng băng một trụ %.1f giây, mỗi %d giây một lần" % [d.freeze[1], d.freeze[2]])
	if d.has("ward"):
		out.append("Khiên băng đỡ %d%% đòn bắn, không đỡ được đòn đánh gần" % roundi(d.ward[1] * 100))
		out.append("Đạn nổ phá khiên nhanh gấp đôi")
	if d.has("split"):
		out.append("Tách thành %d %s" % [d.split[1], Data.ENEMIES[d.split[0]].name])
	if d.has("rage"):
		out.append("Còn nửa máu: " + RAGES[d.rage.k])
	if d.get("flying", false):
		out.append("Lính và Máy Bắn Đá không đánh được")
	if d.armor >= 0.4:
		out.append("Nên dùng Tháp Pha Lê, Nỏ Thần")
	if d.mres >= 0.4:
		out.append("Không nên dùng Tháp Pha Lê")
	if d.has("dodge"):
		out.append("Né %d%% sát thương vật lý" % roundi(d.dodge * 100))
	if d.has("heal"):
		out.append("Hồi máu cho quái xung quanh, trừ quái trúng độc")
	if d.has("summon"):
		out.append("%d giây gọi %d %s" % [d.summon[2], d.summon[1], Data.ENEMIES[d.summon[0]].name])
	if d.has("stomp"):
		out.append("Làm choáng lính và tướng xung quanh")
	if d.has("regen"):
		out.append("Hồi %d máu mỗi giây, trúng độc thì không hồi" % d.regen)
	if d.has("burst"):
		out.append("Nổ khi chết")
	if d.get("fireproof", false):
		out.append("Miễn nhiễm cháy")
	return out.slice(0, 4)


# ---------------------------------------------------------------- thành tựu

func _feats() -> void:
	_clear(0.72)
	_tabs()
	var sv = game.save
	var sub := _label("Đã đạt %d/%d" % [Feats.LIST.filter(func(q): return sv.feats.has(q[0])).size(), Feats.LIST.size()], 15, CREAM, 5)
	sub.position = Vector2(0, 57)
	sub.size.x = Data.W
	_box.add_child(sub)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.position = Vector2(24, 86)
	grid.add_theme_constant_override("h_separation", 9)
	grid.add_theme_constant_override("v_separation", 7)
	_box.add_child(grid)
	for q in Feats.LIST:
		var p: Array = Feats.progress(sv, q)
		grid.add_child(FeatCard.make(game.font, q[1], p[0], p[1], q[3], sv.feats.has(q[0])))
	for b in _box.find_children("*", "Button", true, false):   # trang này không có nút nào khác: chọn sẵn tab đang mở
		if b.theme_type_variation == "Primary" and b.text == "Thành tựu":
			_focus(b)


# ---------------------------------------------------------------- chọn tướng

const MODES := [["", "Thường", ""], ["hard", "Khó", "quái nhiều máu hơn, ít vàng hơn, thắng lần đầu được 1 điểm nâng cấp"], ["endless", "Vô tận", "không giới hạn đợt"]]


## Mức chơi dùng được ở màn i: chưa thắng màn đó thì chỉ có mức thường.
func mode_for(i: int) -> String:
	return game.mode if game.save.modes_open(i) else ""


## Vào màn i với hai tướng đang chọn. Lần đầu tới một vùng thì hiện lời mở đầu trước.
func _play(i: int) -> void:
	game.mode = mode_for(i)
	var r: int = Levels.get_level(i).region
	if r < STORY.size() and not game.save.been_to(r):
		_intro(i)
	else:
		_start(i)


func _heroes() -> void:
	_clear(0.66)
	var sv = game.save
	var stars: int = sv.total_stars()
	sv.heroes = Heroes.clean_pick(sv.heroes, stars)
	if _look == "":
		_look = sv.heroes[0]
	_tabs()
	var sub := _label("Chọn %d tướng" % Heroes.PICK, 15, CREAM, 5)
	sub.position = Vector2(0, 57)
	sub.size.x = Data.W
	_box.add_child(sub)
	var h := HBoxContainer.new()
	h.position = Vector2(24, 82)
	h.size = Vector2(Data.W - 48, 152)
	h.add_theme_constant_override("separation", 12)
	_box.add_child(h)
	for id in Heroes.ORDER:
		var b := _hero_card(id, stars)
		h.add_child(b)
		if id == _look:
			_focus(b)
	_hero_detail()


func _hero_card(id: String, stars: int) -> Button:
	var d: Dictionary = Heroes.HEROES[id]
	var open := Heroes.unlocked(id, stars)
	var on: bool = game.save.heroes.has(id)
	var b := _button("", func(): _toggle_hero(id))
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 152)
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
	pic.custom_minimum_size.y = 66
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


## Khung dưới của tab Tướng và tab Trụ: tên, số điểm còn lại, nút lấy lại điểm. Trả về cột để thêm nội dung.
func _detail(y: float, title: String, name: String, spent: int, reset: Callable) -> VBoxContainer:
	var pc := PanelContainer.new()
	pc.position = Vector2(24, y)
	pc.size = Vector2(Data.W - 48, 624 - y)
	pc.add_theme_stylebox_override("panel", _sb(Color(0.1, 0.063, 0.03, 0.95), GOLD, 2, 12))
	_box.add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	pc.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	head.custom_minimum_size.y = 44
	v.add_child(head)
	var who := _label(title, 16, YELLOW)
	who.size_flags_horizontal = SIZE_EXPAND_FILL
	who.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	head.add_child(who)
	var left: int = game.save.points()
	head.add_child(_label("Điểm nâng cấp: %d" % left, 17, Color("#9fe0ff") if left > 0 else CREAM))
	if spent > 0:
		var back := _button("Đặt lại", reset, false, 0.0)
		back.add_theme_font_size_override("font_size", 14)
		back.custom_minimum_size.y = 44
		back.tooltip_text = "Hoàn lại %d điểm của %s" % [spent, name]
		head.add_child(back)
	return v


## Bảng chỉ số: hàng đầu và cột đầu là tên, còn lại là số.
func _table(rows: Array) -> GridContainer:
	var g := GridContainer.new()
	g.columns = rows[0].size()
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 2)
	for y in rows.size():
		for x in rows[y].size():
			var l := _label(rows[y][x], 13, Color("#ffcf8a") if x == 0 or y == 0 else CREAM)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			if x == 0:
				l.custom_minimum_size.x = 96
				l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			else:
				l.size_flags_horizontal = SIZE_EXPAND_FILL
			g.add_child(l)
	return g


## Một thứ nâng được: tên, bậc, tác dụng bậc này và bậc sau, nút nâng. why khác rỗng = đang khoá, ghi lý do lên nút.
func _column(i: int, top: Control, r: int, now: String, next: String, why: String, can: bool, act: Callable) -> Control:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = SIZE_EXPAND_FILL
	col.custom_minimum_size.x = 270
	col.add_theme_constant_override("separation", 4)
	col.add_child(top)
	col.add_child(Pips.make(r))
	var lines := [[now, CREAM]]
	if next != "":
		lines.append(["Bậc %d: %s" % [r + 1, next], Color("#a9ecff")])
	for q in lines:
		var t := _label(q[0], 13, q[1])
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.custom_minimum_size.x = 260
		col.add_child(t)
	var gap := Control.new()
	gap.size_flags_vertical = SIZE_EXPAND_FILL
	col.add_child(gap)
	var text := "Nâng (%d điểm)" % (r + 1)
	if why != "":
		text = why
	elif next == "":
		text = "Tối đa"
	elif not can:
		text = "Cần %d điểm" % (r + 1)
	var b := _button(text, act, true, 0.0)
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	b.custom_minimum_size.y = 44
	b.add_theme_font_size_override("font_size", 15)
	b.disabled = not can
	col.add_child(b)
	if _raised == i and can:
		_focus(b)
	return col


func _columns(v: VBoxContainer) -> HBoxContainer:
	v.add_child(_spacer(4))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	row.size_flags_vertical = SIZE_EXPAND_FILL
	v.add_child(row)
	return row


static func _num(x: float) -> String:
	return String.num(x, 2).trim_suffix(".0").replace(".", ",")


## Khung dưới: chỉ số và ba kỹ năng của tướng đang xem.
func _hero_detail() -> void:
	var d: Dictionary = Heroes.HEROES[_look]
	var sv = game.save
	var ranks: Array = sv.ranks_of(_look)
	var v := _detail(246, "%s - %s" % [d.name, d.desc], d.name, Heroes.cost(ranks), func():
		sv.reset_skills(_look)
		_heroes())
	var rows := [["", "Máu", "Giáp", "Sát thương", "Tốc độ đánh", "Tầm đánh"]]
	for L in [1, Heroes.MAX_LEVEL]:
		var t := Heroes.stats(_look, ranks, L)
		rows.append(["Cấp %d" % L, str(roundi(t.hp)), "%d%%" % roundi(t.armor * 100), "%d-%d" % t.dmg, "%s giây" % _num(t.rate), str(roundi(t.range)) if t.range > 0 else "Cận chiến"])
	v.add_child(_table(rows))
	var why: String = "" if Heroes.unlocked(_look, sv.total_stars()) else "Cần %d sao" % d.stars
	var row := _columns(v)
	for i in 3:
		var s: Dictionary = d.skills[i]
		var r: int = ranks[i]
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 10)
		top.add_child(SkillBadge.make(s.id))
		var names := VBoxContainer.new()
		names.add_theme_constant_override("separation", 0)
		names.alignment = BoxContainer.ALIGNMENT_CENTER
		top.add_child(names)
		for q in [[s.name, 16, Color.WHITE], ["Hồi chiêu %d giây" % s.cd if i == 0 else "Bị động", 13, Color("#ffcf8a") if i == 0 else Color("#a9ecff")]]:
			var l := _label(q[0], q[1], q[2])
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			names.add_child(l)
		row.add_child(_column(i, top, r, Heroes.info(s, r) if r > 0 else "Chưa học",
			Heroes.info(s, r + 1) if r < Heroes.SKILL_MAX else "", why, sv.can_raise(_look, i), _raise.bind(i)))


func _raise(i: int) -> void:
	if game.save.raise_skill(_look, i):
		game.sfx.play("upgrade", 0.1, 0.0)
	_raised = i
	_heroes()
	_raised = -1


# ---------------------------------------------------------------- trụ

func _towers() -> void:
	_clear(0.66)
	_tabs()
	var h := HBoxContainer.new()
	h.position = Vector2(24, 66)
	h.size = Vector2(Data.W - 48, 136)
	h.add_theme_constant_override("separation", 12)
	_box.add_child(h)
	for k in Data.TOWERS:
		var b := _tower_card(k)
		h.add_child(b)
		if k == _tower:
			_focus(b)
	_tower_detail()


func _tower_card(k: String) -> Button:
	var open: bool = game.save.tower_open(k)
	var b := _button("", func():
		_tower = k
		_towers(), false, 0.0)
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 136)
	if k == _tower:
		b.add_theme_stylebox_override("normal", _sb(Color(0.33, 0.23, 0.10, 0.97), Color("#ffe07a"), 4))
	elif not open:
		b.add_theme_stylebox_override("normal", _sb(Color(0.13, 0.11, 0.1, 0.92), Color("#6a5c44")))
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 8)
	v.mouse_filter = MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 1)
	b.add_child(v)
	var pic := TextureRect.new()
	pic.texture = game.icons.atlas(k + "_0")
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size.y = 72
	pic.mouse_filter = MOUSE_FILTER_IGNORE
	pic.modulate = Color.WHITE if open else Color(0.2, 0.2, 0.24)
	v.add_child(pic)
	v.add_child(_label(Data.TOWERS[k].name, 17, YELLOW if open else Color("#c8bda8")))
	v.add_child(_label("%d vàng" % game.price(k, Data.TOWERS[k].cost[0]) if open else "Chưa mở khóa", 14, CREAM if open else Color("#ffb59a")))
	return b


## Chỉ số từng cấp và hai nhánh cuối, đã tính phần nâng. Nhánh thiếu số nào thì để trống.
func _tower_rows(k: String) -> Array:
	var d: Dictionary = Data.TOWERS[k]
	var sv = game.save
	var army := k == "barracks"
	if k == "drum" or k == "poison":
		return _aid_rows(k)
	var forms := []
	for L in 3:
		var f := {"name": "Cấp %d" % (L + 1), "desc": ""}
		for key in ["cost", "dmg", "rate", "range", "hp", "armor"]:
			if d.has(key):
				f[key] = d[key][L]
		forms.append(f)
	forms.append_array(d.branch)
	var rows := [[""], ["Giá"], ["Sát thương"], ["Máu lính" if army else "Tốc độ bắn"], ["Giáp" if army else "Tầm bắn"], ["Đặc tính"]]
	for f in forms:
		rows[0].append(f.name)
		rows[1].append(str(game.price(k, f.cost)))
		rows[2].append("%d-%d" % f.dmg.map(func(x): return roundi(x * (1.0 + sv.perk(k, "dmg")))))
		rows[3].append(str(roundi(f.hp * (1.0 + sv.perk(k, "hp")))) if army else "%s giây" % _num(f.rate))
		rows[4].append("%d%%" % roundi(f.armor * 100) if army else str(roundi(f.range * (1.0 + sv.perk(k, "range")))))
		rows[5].append(f.desc)
	return rows


## Như trên, cho hai loại trụ không đánh theo kiểu thường: trống thúc trụ, lò độc.
func _aid_rows(k: String) -> Array:
	var d: Dictionary = Data.TOWERS[k]
	var up: Array = Data.perks_of(k)
	var more: float = 1.0 + game.save.perk(k, up[0])
	var drum := k == "drum"
	var rows := [[""], ["Giá"], ["Trụ bắn nhanh"] if drum else ["Độc mỗi giây"], ["Sát thương"] if drum else ["Thời gian độc"],
		["Nhịp trống" if drum else "Tốc độ bắn"], ["Tầm trống" if drum else "Tầm bắn"], ["Đặc tính"]]
	for i in 5:
		var at := func(key: String): return d[key][i] if i < 3 else d.branch[i - 3][key]
		rows[0].append("Cấp %d" % (i + 1) if i < 3 else d.branch[i - 3].name)
		rows[1].append(str(game.price(k, at.call("cost"))))
		rows[2].append("+%d%%" % roundi(at.call("haste") * more * 100) if drum else str(roundi(at.call("dps") * more)))
		rows[3].append("%d-%d" % at.call("dmg").map(func(x): return roundi(x * more)) if drum else "%s giây" % _num(at.call("sec")))
		rows[4].append("%s giây" % _num(at.call("rate")))
		rows[5].append(str(roundi(at.call("range") * (1.0 + game.save.perk(k, up[1])))))
		rows[6].append("" if i < 3 else d.branch[i - 3].desc)
	return rows


func _tower_detail() -> void:
	var d: Dictionary = Data.TOWERS[_tower]
	var sv = game.save
	var v := _detail(212, "%s - %s" % [d.name, d.desc], d.name, sv.perk_cost(_tower), func():
		sv.reset_perks(_tower)
		_towers())
	v.add_child(_table(_tower_rows(_tower)))
	var row := _columns(v)
	var ranks: Array = sv.perks_of(_tower)
	for i in 3:
		var p: Dictionary = Data.PERKS[Data.perks_of(_tower)[i]]
		var r: int = ranks[i]
		var top := _label(p.name, 16, Color.WHITE)
		top.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.add_child(_column(i, top, r, p.info % p.val[r - 1] if r > 0 else "Chưa nâng",
			p.info % p.val[r] if r < Data.PERK_MAX else "", "" if sv.tower_open(_tower) else "Chưa mở khóa",
			sv.can_raise_perk(_tower, i), _raise_perk.bind(i)))


func _raise_perk(i: int) -> void:
	if game.save.raise_perk(_tower, i):
		game.sfx.play("upgrade", 0.1, 0.0)
	_raised = i
	_towers()
	_raised = -1


# ---------------------------------------------------------------- chọn màn

## Bảng bên phải bản đồ, đổi theo màn đang trỏ vào.
func _describe(i: int) -> void:
	if not is_instance_valid(_info):
		return
	for c in _info.get_children():
		_info.remove_child(c)
		c.queue_free()
	var m := Levels.get_level(i)
	var open: bool = game.save.unlocked(i)
	var pic: Control = MiniMap.make(m)
	if m.made >= 0:
		var t := TextureRect.new()
		t.texture = load("res://ui/map_%d.png" % m.made)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		t.mouse_filter = MOUSE_FILTER_IGNORE
		pic = t
	pic.custom_minimum_size.y = 136
	pic.modulate = Color.WHITE if open else Color(0.36, 0.36, 0.42)
	_info.add_child(pic)
	var rows := [["%d. %s" % [m.num, m.name], 18, YELLOW if open else Color("#c8bda8")]]
	if not open:
		rows.append(["Chưa mở khóa", 15, Color("#ffb59a")])
	elif mode_for(i) != game.mode:
		rows.append(["Thắng mức Thường để mở", 15, Color("#ffb59a")])
	else:
		rows.append(null)
	if open:
		rows.append(["%d đợt, %d đường, %d ô xây" % [m.waves.size(), m.paths.size(), m.slots.size()], 14, CREAM])
		var more: Array = (["Có trùm"] if m.boss else []) + Levels.rules(m)
		if not more.is_empty():
			rows.append(["\n".join(more), 14, Color("#a9ecff")])
		if game.save.hard_won(i):
			rows.append(["Đã thắng mức Khó", 14, HARD])
		elif game.mode == "hard" and mode_for(i) == "hard":
			rows.append(["Thắng lần đầu: +%d điểm nâng cấp" % game.save.HARD_POINT, 14, Color("#9fe0ff")])
		if game.save.best_of(i) > 0:
			rows.append(["Kỷ lục Vô tận: đợt %d" % game.save.best_of(i), 14, CREAM])
	for q in rows:
		if q == null:
			_info.add_child(Stars.make(game.save.stars_of(i), 12.0, game.save.hard_won(i)))
			continue
		var l := _label(q[0], q[1], q[2])
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 226
		l.size.x = 226   # biết trước bề ngang thì chiều cao đúng ngay, bảng không giật
		_info.add_child(l)
	if open:
		_info.add_child(_who_comes(m))


## Các loại quái có trong màn; loại chưa gặp thì chỉ thấy bóng đen.
func _who_comes(m: Dictionary) -> Control:
	var kinds := Data.ENEMIES.keys().filter(func(k): return m.waves.any(func(w): return w.any(func(g): return g.t == k)))
	var grid := GridContainer.new()
	grid.columns = 7
	grid.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	grid.size_flags_horizontal = SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 2)
	grid.add_theme_constant_override("v_separation", 2)
	for k in kinds:
		var pic := TextureRect.new()
		pic.texture = game.icons.atlas(k)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size = Vector2(28, 31)
		pic.modulate = Color.WHITE if game.save.seen.has(k) else Color(0, 0, 0, 0.75)
		pic.tooltip_text = Data.ENEMIES[k].name if game.save.seen.has(k) else "Chưa gặp"
		grid.add_child(pic)
	var bed := PanelContainer.new()   # nền sáng hơn bảng để còn thấy bóng của loại chưa gặp
	bed.size_flags_vertical = SIZE_EXPAND | SIZE_SHRINK_END
	bed.add_theme_stylebox_override("panel", _sb(Color("#57452f"), GOLD, 0, 4))
	bed.add_child(grid)
	return bed


# ---------------------------------------------------------------- mở đầu vùng

## Lời kể khi lần đầu vào từng vùng, theo thứ tự vùng. {tên quái} lấy từ Data.ENEMIES. Vùng không có lời thì vào thẳng trận.
const STORY := [
	"Quái từ trên núi kéo xuống, đã phá mấy làng phía bắc. Đường vào thành chạy qua vùng ruộng này. Phải chặn chúng ở đây.",
	"Thua ở ruộng, quái vòng qua rừng tre. Trong rừng có thêm {assassin}, chạy nhanh và hay né đòn. Cuối rừng là ổ của {wolfking}.",
	"{king} đóng quân trên đỉnh núi. Đường lên có nhiều {shield} và {necro}.",
	"{king} đã chết, nhưng dưới đầm còn {serpent}. Nước ở đây lên xuống theo đợt. Lúc ngập, quái sẽ đổi đường.",
	"{golem} ở trong núi lửa. Núi hay ném đá xuống đường, trúng cả quái lẫn lính. Đây là vùng cuối cùng.",
]


func _intro(i: int) -> void:
	page = "intro"
	_clear(0.72)
	var m := Levels.get_level(i)
	var region: Dictionary = Levels.regions()[m.region]
	var names := {}
	for k in Data.ENEMIES:
		names[k] = Data.ENEMIES[k].name
	var pic := Control.new()
	pic.custom_minimum_size = Vector2(TrailMap.WIDE, TrailMap.TALL) * 0.8
	pic.mouse_filter = MOUSE_FILTER_IGNORE
	var map = TrailMap.make(region.theme, region.levels.size())
	map.scale = Vector2.ONE * 0.8
	pic.add_child(map)
	var text := _label(STORY[m.region].format(names), 17)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.x = pic.custom_minimum_size.x
	var go := _button("Vào trận", func():
		game.save.visit(m.region)
		_start(i), true)
	_panel([_label(region.name, 26, Color("#ffd84a")), pic, text, go], 0.0)
	_focus(go)


func _start(i: int) -> void:
	var m := Levels.get_level(i)
	var text := "Màn %d: %s\nĐang tải..." % [m.num, m.name]
	if not Levels.rules(m).is_empty():
		text += "\n\n" + ". ".join(Levels.rules(m))
	_region = m.region
	_loading(text)
	await get_tree().process_frame
	await get_tree().process_frame
	game.start_level(i)


func _pause() -> void:
	_clear(0.5)
	var go := _button("Chơi tiếp", game.toggle_pause, true)
	_panel([_label("Tạm dừng", 30, Color("#ffd84a")), go, _button("Chơi lại từ đầu", _ask.bind("Chơi lại từ đầu?", "Chơi lại", _replay)), _button("Cài đặt", _settings),
		_button("Về trang chính", _ask.bind("Thoát màn này?", "Thoát", func(): game.go_screen("menu"))), _spacer(2),
		_label("Lăn chuột: phóng to    Kéo chuột: di chuyển\n1-6: tướng và chiêu    F: tốc độ    F11: toàn màn hình", 13)])
	_focus(go)


## Hỏi lại trước khi bỏ ván đang chơi; chưa xây gì, chưa gọi quái thì khỏi hỏi.
func _ask(text: String, yes: String, act: Callable) -> void:
	if game.wave == 0 and game.towers.is_empty():
		act.call()
		return
	page = "confirm"
	_clear(0.5)
	var no := _button("Hủy", show_screen.bind("pause"), true)
	_panel([_label(text, 28, Color("#ffd84a")), _label("Ván này (đợt %d) sẽ không được lưu" % game.wave, 16), no, _button(yes, act)])
	_focus(no)


func _leave_settings() -> void:
	game.save.store()
	if game.screen == "play":
		show_screen("pause")
	else:
		game.go_screen("menu")


func _replay() -> void:
	game.new_game()
	show_screen("play")


## Mở từ tab ngoài màn hình chính hoặc từ bảng tạm dừng trong trận.
func _settings() -> void:
	page = "settings"
	_clear(0.5)
	var playing: bool = game.screen == "play"
	if not playing:
		_tabs()
	var sv = game.save
	var items := [_label("Cài đặt", 30, Color("#ffd84a"))]
	var first: Control = null
	for q in [["Âm thanh", "sfx_vol"], ["Nhạc nền", "music_vol"]]:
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
	for q in [["Rung màn hình", sv.shake, func(on: bool): sv.shake = on],
			["Đồ hoạ chất lượng cao", sv.sharp, func(on: bool):
				sv.sharp = on
				game.set_sharp(on)],
			["Toàn màn hình (F11)", sv.full, func(on: bool): game.set_full(on)],
			["Hướng dẫn ở màn 1", not sv.taught, func(on: bool): sv.taught = not on]]:
		var c := CheckButton.new()
		c.text = q[0]
		c.custom_minimum_size.y = 44
		c.button_pressed = q[1]
		c.toggled.connect(q[2])
		items.append(c)
	if playing:
		items.append(_button("Lưu", _leave_settings, true))
	_panel(items, 440.0)
	_focus(first)


func show_end(win: bool, stars: int) -> void:
	page = "end"
	_clear(0.55)
	var items := []
	var main: Button
	if win:
		items.append(_label("Chiến thắng", 38, Color("#ffd84a")))
		items.append(Stars.make(stars, 24.0, game.mode == "hard"))
		if game.mode == "hard":
			items.append(_label("Mức Khó", 17, HARD))
		items.append(_label("Còn %d/%d mạng" % [game.lives, game.map.lives] + ("" if stars == 3 else "\nCần %d mạng để được %d sao" % [game.star_lives(stars + 1), stars + 1]), 16))
		if game.gained > 0:
			items.append(_label("+%d điểm nâng cấp" % game.gained, 18, Color("#9fe0ff")))
		_tally(items)
		var last: bool = game.level + 1 >= Levels.count()
		if last:
			items.append(_label("Đã phá đảo", 16, YELLOW))
			main = _button("Về trang chính", func(): game.go_screen("menu"), true)
		else:
			main = _button("Màn tiếp theo", func(): _play(game.level + 1), true)
		items.append(main)
	else:
		items.append(_label("Thất bại", 34, Color("#ff9a8a")))
		if game.mode == "endless":
			var new: bool = game.wave > game.old_best
			items.append(_label("Đợt %d" % game.wave, 20))
			items.append(_label("Kỷ lục mới" if new else "Kỷ lục: đợt %d" % game.old_best, 17, YELLOW if new else CREAM))
		else:
			items.append(_label("Đợt %d/%d" % [game.wave, game.total_waves()], 17))
		_tally(items)
		main = _button("Chơi lại", _replay, true)
		items.append(main)
		items.append(_button("Về trang chính", func(): game.go_screen("menu")))
	_panel(items)
	_focus(main)


## Thống kê ván trong bảng kết trận: số quái, thời gian, vài nguồn sát thương lớn nhất.
func _tally(items: Array) -> void:
	var st = game.stats
	items.append(_label("Đã giết %d quái    Thời gian %s" % [st.kills, Stats.clock(game.t)], 15))
	var rows: Array = st.top(5)
	if not rows.is_empty():
		items.append(DamageBars.make(game, rows))


## Sát thương theo từng nguồn: hình, tên, thanh so với nguồn cao nhất, con số.
class DamageBars extends Control:
	const ROW := 25.0
	var game
	var rows: Array

	static func make(g, list: Array) -> DamageBars:
		var c := DamageBars.new()
		c.game = g
		c.rows = list
		c.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		c.custom_minimum_size = Vector2(380, 22.0 + list.size() * ROW)
		c.mouse_filter = MOUSE_FILTER_IGNORE
		return c

	func _draw() -> void:
		var P = Painter.new(self)
		P.lit = false
		var f: Font = game.font
		P.text(f, "Sát thương", Vector2(0, 9), 13, Color("#ffcf8a"))
		for i in rows.size():
			var q: Dictionary = rows[i]
			var y := 22.0 + (i + 0.5) * ROW
			if q.icon == "meteor" or q.icon == "lava":
				P.flat_circle(Vector2(11, y), 7.0, Color("#ff9a2a"))
				P.flat_circle(Vector2(11, y), 4.5, Color("#7a3a12"))
			else:
				game.icons.draw(self, q.icon, Vector2(11, y), 12.0)
			P.text(f, q.name + (" x%d" % q.n if q.n > 1 else ""), Vector2(28, y), 13, CREAM)
			var r := Rect2(178, y - 5, 140, 10)
			P.rect(r, Color("#2c1f12"))
			P.rect(Rect2(r.position, Vector2(maxf(2.0, r.size.x * q.dmg / rows[0].dmg), r.size.y)), Color("#e0a23c"))
			P.text(f, str(roundi(q.dmg)), Vector2(size.x, y), 13, Color.WHITE, "right")


## Một ô thành tựu: huy chương, tên, thanh tiến độ, điểm thưởng.
class FeatCard extends Control:
	var font: Font
	var title := ""
	var have := 0
	var goal := 1
	var pay := 0
	var got := false

	static func make(f: Font, name: String, n: int, of: int, points: int, done: bool) -> FeatCard:
		var c := FeatCard.new()
		c.font = f
		c.title = name
		c.have = n
		c.goal = of
		c.pay = points
		c.got = done
		c.custom_minimum_size = Vector2(298, 70)
		c.mouse_filter = MOUSE_FILTER_IGNORE
		return c

	func _draw() -> void:
		var P = Painter.new(self)
		P.lit = false
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.25, 0.17, 0.08, 0.96) if got else Color(0.11, 0.08, 0.055, 0.94)
		sb.border_color = Color("#ffe07a") if got else Color("#6a5c44")
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(9)
		P.box(sb, Rect2(Vector2.ZERO, size))
		Toast.medal(P, Vector2(27, 29), 13.0, 1.0, got)
		var lines := Painter.wrap(font, title, 13, size.x - 62.0)
		for i in lines.size():
			P.text(font, lines[i], Vector2(52, (21.0 if lines.size() == 1 else 15.0) + i * 16.0), 13, YELLOW if got else CREAM)
		var y := 53.0
		if got:
			P.text(font, "Đã đạt", Vector2(52, y), 12, Color("#8df0a0"))
		else:
			var r := Rect2(52, y - 4, 96, 8)
			P.rect(r, Color("#2c2118"))
			P.rect(Rect2(r.position, Vector2(r.size.x * have / float(goal), r.size.y)), Color("#e0a23c"))
			P.text(font, "%d/%d" % [have, goal], Vector2(156, y), 12, CREAM)
		if pay > 0:
			P.text(font, "+%d điểm" % pay, Vector2(size.x - 12, y), 12, Color("#9fe0ff"), "right")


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
	const GRASS := [Color("#7f8a48"), Color("#56704a"), Color("#d7e0ec"), Color("#4e6244"), Color("#4a4040")]
	const ROAD := [Color("#cda56c"), Color("#c39a63"), Color("#a9adb8"), Color("#a88a5c"), Color("#8a7a6c")]
	## Nước, vùng tuyết là băng, vùng núi lửa là dung nham.
	const WET := [Color("#4b98a6"), Color("#4b98a6"), Color("#9cc9e6"), Color("#4a7f76"), Color("#e8702a")]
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
		var wet: Color = WET[m.theme].darkened(dark)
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


## Hàng 3 ngôi sao; sao chưa đạt chỉ có viền, màn đã thắng ở mức Khó thì sao màu đỏ cam.
class Stars extends Control:
	var n := 0
	var r := 14.0
	var hard := false

	static func make(count: int, radius: float, red := false) -> Stars:
		var s := Stars.new()
		s.n = count
		s.r = radius
		s.hard = red
		s.custom_minimum_size = Vector2(radius * 8.0, radius * 2.3)
		s.size_flags_horizontal = SIZE_SHRINK_CENTER
		s.mouse_filter = MOUSE_FILTER_IGNORE
		s.tooltip_text = "%d/3 sao" % count
		return s

	func _draw() -> void:
		for i in 3:
			var c := Vector2(size.x / 2.0 + (i - 1) * r * 2.6, size.y / 2.0 + r * 0.1)
			var pts := PackedVector2Array()
			for k in 10:
				pts.append(c + Vector2.from_angle(-PI / 2 + k * PI / 5) * (r * 0.46 if k % 2 else r))
			draw_colored_polygon(pts, (HARD if hard else Color("#ffd24a")) if i < n else Color("#3a2c1c"))
			pts.append(pts[0])
			draw_polyline(pts, Color("#fff0b8") if i < n else Color("#a08a60"), 1.6, true)
