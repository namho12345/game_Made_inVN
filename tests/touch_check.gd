extends SceneTree
## Kiểm tra bản điện thoại, tablet: màn hình đủ tỉ lệ thì nút vẫn nằm trong tầm nhìn và bấm trúng, chạm lần đầu xem lần hai làm,
## hai ngón thu phóng, nút Back, giới hạn số hình mỗi giây cho đỡ nóng máy.
##   godot --headless --path . --script res://tests/touch_check.gd

const Data = preload("res://scripts/data.gd")
## 3:2, 16:9, 20:9, 21:9, 16:10, 4:3, gần vuông (máy gập).
const SIZES := [Vector2i(1440, 960), Vector2i(1920, 1080), Vector2i(2400, 1080), Vector2i(2520, 1080), Vector2i(2560, 1600), Vector2i(2048, 1536), Vector2i(2208, 1840)]
const LEVELS := [0, 9, 34]
## Cỡ nút của từng màn hình trên: điện thoại nhỏ thì nút to nhất, máy gập to vừa, tablet giữ nguyên.
const UI := [1.0, 1.4, 1.4, 1.4, 1.0, 1.0, 1.1]

var game
var frame := 0
var k := 0
var fails := 0
var errors := preload("res://tests/error_count.gd").new()


func _initialize() -> void:
	OS.add_logger(errors)
	load("res://scripts/save.gd").enabled = false
	load("res://scripts/lang.gd").machine = "vi"
	game = load("res://scenes/main.tscn").instantiate()
	game.touch = true
	root.add_child(game)


func _check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		print("HỎNG: ", what)


func _process(_d: float) -> bool:
	if game.menus == null or game.loading:
		if frame == 0 and Time.get_ticks_msec() > (10000 if errors.n > 0 else 60000):
			print("HỎNG: game không dựng xong, có %d lỗi" % errors.n)
			quit(1)
			return true
		return false
	frame += 1
	var n := SIZES.size()
	if frame % 4 == 1 and k < n * LEVELS.size():
		root.size = SIZES[k % n]
		game.ui = UI[k % n]
		game.start_level(LEVELS[k / n])
	elif frame % 4 == 3 and k < n * LEVELS.size():
		_screen(SIZES[k % n], "%s màn %d: " % [SIZES[k % n], LEVELS[k / n] + 1])
		k += 1
	elif k == n * LEVELS.size() and frame % 4 == 1:
		root.size = SIZES[2]
		game.ui = UI[2]
		game.start_level(0)
	elif k == n * LEVELS.size() and frame % 4 == 3:
		_taps()
		_fingers()
		_back()
		_pace()
		_gfx()
		_sizes()
		_boards()
		fails += errors.n
		print("TOUCH_DONE fails=%d" % fails)
		quit(1 if fails > 0 else 0)
		return true
	return false


## Máy bàn chạy theo màn hình; điện thoại 30, chọn được 60 và 120 nhưng không quá sức màn hình, đang tạm dừng thì vẽ thưa hẳn.
func _pace() -> void:
	var g = game
	var was := Engine.max_fps
	g.start_level(0)
	g._process(0.0)
	_check(Engine.max_fps == was, "máy bàn thì không được giới hạn số hình")
	g.phone = true
	for q in [[30, false, 30, 120], [60, false, 60, 120], [120, false, 120, 120], [120, false, 90, 90], [120, false, 60, 60], [120, true, 20, 120], [30, true, 20, 120], [30, false, 30, 120]]:
		g.save.fps = q[0]
		g.fastest = q[3]
		g.paused = q[1]
		g._process(0.0)
		_check(Engine.max_fps == q[2], "điện thoại, chọn %d, tạm dừng %s: phải là %d hình/giây, đang là %d" % [q[0], q[1], q[2], Engine.max_fps])
	g.fastest = 120
	g.phone = false
	Engine.max_fps = was


## Chọn mức đồ hoạ: đoán theo tên chip, giật thì hạ, dư sức thì lên, mức từng giật thì không lên lại; mức tự chọn thì để yên.
func _gfx() -> void:
	var g = game
	var G = g.Gfx
	for q in [["Adreno (TM) 610", 0], ["Adreno (TM) 740", 1], ["Mali-G52 MC2", 0], ["Mali-G715", 1], ["PowerVR Rogue GE8320", 0], ["Chip lạ", 1]]:
		_check(G.guess(true, q[0]) == q[1], "chip %s đoán mức %d" % [q[0], G.guess(true, q[0])])
	_check(G.guess(false, "NVIDIA GeForce RTX 3060") == 3 and G.guess(false, "Intel(R) UHD Graphics 620") == 1, "đoán sai mức máy bàn")
	var run := func(fps, gpu, secs) -> int:
		var m = G.new()
		for i in int(secs * 10):
			var r: int = m.judge(0.1, fps, 30.0, gpu)
			if r != 0:
				return r
		return 0
	_check(run.call(15.0, 60.0, 5) == -1, "giật mà không hạ mức")
	_check(run.call(15.0, 0.0, 5) == -1, "máy không đo được chip đồ hoạ, giật thì cũng phải hạ")
	_check(run.call(15.0, 5.0, 30) == 0, "chip đồ hoạ đang rảnh thì đừng hạ")
	_check(run.call(30.0, 6.0, 30) == 1 and run.call(30.0, 20.0, 60) == 0, "lên mức sai lúc")
	_check(run.call(15.0, 60.0, 2) == 0, "giật thoáng qua thì đừng hạ")
	g.phone = true
	for i in 4:
		g.save.gfx = i
		g.use_gfx()
		_check(g.gfx == i and g.View3D.keep_still != G.PHONE[i].sway, "tự chọn mức %d mà đang là %d" % [i, g.gfx])
	g.save.gfx = 0
	g.use_gfx()
	g.tune("res", 0)   # chỉnh một mục thì mục khác giữ nguyên
	_check(g.save.gfx == G.OWN and g.get_viewport().scaling_3d_scale == 1.0 and not g.look.sway and not g.look.full and g.look.aa == 1, "chỉnh riêng độ nét mà ra %s" % g.look)
	g.tune("sway", true)
	_check(g.look.res == 0 and g.look.sway and not g.View3D.keep_still, "chỉnh thêm mục thứ hai mà mất mục trước: %s" % g.look)
	_check(G.own(true, 1, {"res": 7, "aa": 99, "shadow": "x", "glow": true, "la": 1}) == {"res": 900, "aa": 2, "shadow": 1, "sway": false, "glow": true, "crisp": false, "full": false, "rich": false}, "tệp lưu hỏng mà không chữa được")
	_check(G.heat_of(0, NAN) == 0 and G.heat_of(0, 0.7) == 0 and G.heat_of(1, 0.0) == 0 and G.heat_of(2, 0.0) == 1 and G.heat_of(0, 0.95) == 1 and G.heat_of(3, 0.0) == 2 and G.heat_of(0, 1.1) == 2, "đọc sai độ nóng của máy")
	var m = G.new()
	_check(m.settle(0, 2, 5.0) == 2 and m.settle(2, 0, 60.0) == 2 and m.settle(2, 2, 5.0) == 2 and m.settle(2, 0, 60.0) == 2 and m.settle(2, 0, 35.0) == 0, "nóng phải hạ ngay, nguội hẳn mới trả lại")
	g.hot = 1
	g.save.fps = 120
	g.use_gfx()
	_check(g.View3D.slow_sway and not g.View3D.keep_still and g.View3D.thin != g.look.full and g.pace() == 60, "mới nóng thì chỉ bớt số hình, hình vẫn phải đẹp y nguyên")
	for i in 4:
		_check(G.cooler(G.PHONE[i], 1) == G.PHONE[i], "mới nóng mà mức %d đã bị vẽ xấu đi" % i)
	g.hot = 0
	g._quiet = 9.0
	_check(g.pace() == 60, "không ai chơi mà vẫn vẽ %d hình" % g.pace())
	g._quiet = 0.0
	_check(g.pace() == 120, "đang chạm màn hình mà chỉ vẽ %d hình" % g.pace())
	g.hot = 2   # nét nhất, cây đung đưa: đang nóng thì vẽ nhẹ, nhưng lựa chọn của người chơi vẫn còn
	g.save.fps = 120
	g.use_gfx()
	_check(g.look.res == 0 and g.look.sway and g.View3D.keep_still and g.View3D.thin and g.get_viewport().scaling_3d_scale <= 1.0 and g.pace_picked() > 30 and g.pace() <= 30, "máy nóng mà không vẽ nhẹ bớt")
	for i in 4:
		for k in G.PHONE[i]:
			_check(int(G.cooler(G.PHONE[i], 2)[k]) <= int(G.PHONE[i][k]), "làm nguội mà mục %s lại nặng thêm" % k)
	g.hot = 0
	for q in [30, 60]:
		g.save.fps = q
		g.use_gfx()
		_check(not g.View3D.keep_still and g.View3D.slow_sway, "nguội rồi mà chưa trả lại như cũ, chọn %d hình" % q)
	g.save.fps = 30
	g.use_gfx()
	g.save.gfx_own = {}
	g.save.gfx = -1
	g.save.gfx_auto = 2   # bản cũ có thể đã dò lên Cao
	g.use_gfx()
	_check(g.gfx == G.TOP_PHONE, "Tự động trên điện thoại không được vượt mức Vừa")
	g.save.gfx_auto = 0
	g.use_gfx()
	_check(g.gfx == 0, "Tự động phải lấy mức đã dò")
	g.phone = false
	g.save.gfx_auto = -1
	g.use_gfx()
	for f in DirAccess.get_files_at("res://models/cast"):
		if f.ends_with(".res") and not f.contains("moves"):
			_check(ResourceLoader.exists("res://models/cast/nhe/" + f), "%s chưa có bản nhẹ, chạy tools/thin_cast.gd" % f)


## Điện thoại 6,5 inch thì nút phải to lên, tablet 11 inch thì thôi, máy khai mật độ sai cũng không được quá cỡ.
func _sizes() -> void:
	_check(game.ui_for(1080 / 640.0, 400.0) > 1.3, "điện thoại thì nút phải to lên")
	_check(game.ui_for(1600 / 640.0, 280.0) == 1.0, "tablet thì nút giữ nguyên")
	for dpi in [0.0, -1.0, 9999.0]:
		var u: float = game.ui_for(1.7, dpi)
		_check(u >= 1.0 and u <= game.UI_MAX, "mật độ %s mà nút to %s lần" % [dpi, u])


## Bảng tạm dừng, cài đặt, hết ván phóng to rồi vẫn phải nằm gọn trong màn hình.
func _boards() -> void:
	var g = game
	g.ui = g.UI_MAX
	g.start_level(0)
	var seen: Rect2 = g.edge.grow(1.0)
	for q in [["tạm dừng", g.menus._pause], ["cài đặt", g.menus._settings], ["đồ hoạ", g.menus._graphics], ["thắng", g.menus.show_end.bind(true, 2)], ["thua", g.menus.show_end.bind(false, 0)]]:
		q[1].call()
		var cc: Control = g.menus._box.get_children().filter(func(c): return c is CenterContainer)[-1]
		var need: Vector2 = cc.get_child(0).get_combined_minimum_size() * cc.scale
		_check(cc.scale.x >= 1.0 and seen.encloses(Rect2(Vector2(480, 320) - need / 2.0, need)), "bảng %s ra ngoài màn hình: %s, phóng %.2f" % [q[0], need, cc.scale.x])


func _screen(size: Vector2i, who: String) -> void:
	var g = game
	var see: Vector2 = g.get_viewport().get_visible_rect().size
	_check(absf(see.x / see.y - float(size.x) / size.y) < 0.01 and see.x >= 959.0 and see.y >= 639.0, who + "khung nhìn %s" % see)
	_check(g.edge.size.is_equal_approx(see) and g.edge.get_center().is_equal_approx(Vector2(480, 320)), who + "khung 960×640 phải nằm giữa %s" % g.edge)
	g.view.settle()
	var u: float = g.ui
	var corner := [Data.BTN_SOUND, Data.BTN_SPEED, Data.BTN_PAUSE].map(func(q): return g.spot(q))
	for b in g.action_buttons():
		_check(g.edge.grow(-20.0 * u).has_point(b.p), who + "nút %s ra ngoài" % b.id)
	for q in corner:
		_check(g.edge.grow(-20.0 * u).has_point(q), who + "nút góc phải ra ngoài")
	var boss: Rect2 = g.hud.boss_rect()
	_check(boss.position.x >= g.edge.position.x + 310.0 * u and boss.end.x <= corner[0].x - 20.0 * u, who + "thanh máu trùm đè bảng trên cùng")
	_check(g.guide.box().position.x >= g.action_buttons()[-1].p.x + 27.0 * u and g.edge.encloses(g.guide.box()), who + "khung hướng dẫn đè hàng nút")
	for w in g.wave_buttons():
		_check(g.edge.grow(-10.0).has_point(w), who + "nút gọi đợt ra ngoài %s" % w)
	for i in g.slots.size():
		var s = g.slots[i]
		g.menu = {}
		g.click(g.scr(s.p))
		_check(not g.menu.is_empty() and g.menu.p == s.p, who + "bấm ô %d phải mở đúng ô đó" % i)
		for b in g.menu_buttons():
			_check(g.edge.grow(-24.0 * u).has_point(b.p), who + "nút ô %d ra ngoài" % i)
			for q in corner:
				_check(b.p.distance_to(q) > 44.0 * u, who + "nút ô %d đè nút góc phải" % i)
			_check(g.hovered_button(b.p).p == b.p, who + "nút ô %d bấm nhầm sang nút khác" % i)
	g.menu = {}


func _taps() -> void:
	var g = game
	g.view.settle()
	g.gold = 9999
	var s = g.slots[2]
	g.click(g.scr(s.p))
	var at := Vector2.INF
	for b in g.menu_buttons():
		if b.icon == "archer":
			at = b.p
	g.click(at)
	_check(s.tower == null and not g.menu.is_empty(), "chạm lần đầu chỉ được xem, chưa được xây")
	g.click(at + Vector2(5, 0))
	_check(s.tower != null and g.menu.is_empty(), "chạm lần hai phải xây")
	var w: Vector2 = g.wave_buttons()[0]
	g.click(w)
	_check(g.wave == 0, "chạm đầu lâu lần đầu chưa được gọi quái")
	g.click(g.spot(Data.BTN_SPEED))
	g.click(w)
	_check(g.wave == 0, "chạm chỗ khác thì phải tính lại từ đầu")
	g.click(w)
	_check(g.wave == 1, "chạm lần hai phải gọi quái")
	g.touch = false
	g.click(g.scr(g.slots[4].p))
	for b in g.menu_buttons():
		if b.icon == "archer":
			at = b.p
	g.click(at)
	_check(g.slots[4].tower != null, "dùng chuột thì bấm một lần là xây")
	g.touch = true


func _finger(i: int, at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = at
	e.pressed = down
	game._unhandled_input(e)


func _slide(i: int, at: Vector2, by: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = at + by
	e.relative = by
	game._unhandled_input(e)


func _fingers() -> void:
	var g = game
	var before: float = g.px_at(Vector2(480, 320))
	var mid: Vector2 = g.get_viewport().get_visible_rect().size / 2.0
	_finger(0, mid - Vector2(60, 0), true)
	_finger(1, mid + Vector2(60, 0), true)
	for i in 10:
		_slide(0, mid - Vector2(60 + i * 10, 0), Vector2(-10, 0))
		_slide(1, mid + Vector2(60 + i * 10, 0), Vector2(10, 0))
	g.view.settle()
	_check(g.px_at(Vector2(480, 320)) > before * 1.3, "xoè hai ngón phải phóng to (%.2f, %.2f)" % [before, g.px_at(Vector2(480, 320))])
	for i in 16:
		_slide(0, mid - Vector2(160 - i * 10, 0), Vector2(10, 0))
		_slide(1, mid + Vector2(160 - i * 10, 0), Vector2(-10, 0))
	g.view.settle()
	_check(g.px_at(Vector2(480, 320)) < before * 1.1, "chụm lại phải thu nhỏ")
	_finger(1, mid, false)
	_finger(0, mid, false)
	_check(g._fingers.is_empty(), "nhấc tay thì phải quên ngón cũ")


func _back() -> void:
	var g = game
	g.menu = {"kind": "build", "slot": g.slots[5], "p": g.slots[5].p}
	g.go_back()
	_check(g.menu.is_empty() and not g.paused, "Back phải đóng vòng nút trước")
	g.go_back()
	_check(g.paused, "Back trong trận phải tạm dừng")
	g.go_back()
	_check(not g.paused, "Back ở bảng tạm dừng phải chơi tiếp")
	g.go_screen("heroes")
	g.go_back()
	_check(g.screen == "menu", "Back ở trang con phải về trang chính")
