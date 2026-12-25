extends SceneTree
## Soát mọi màn chơi: dữ liệu hợp lệ, ô nào cũng bấm được, nút gọi đợt nằm trong khung hình, file lưu cũ vẫn đọc đúng.
##   godot --headless --path . --script res://tests/levels_check.gd

const Data = preload("res://scripts/data.gd")
const Levels = preload("res://scripts/levels.gd")
const Waves = preload("res://scripts/waves.gd")
const Save = preload("res://scripts/save.gd")
const SAVE_FILE := "user://levels_check.cfg"

var game
var frame := 0
var lv := 0
var fails := 0
var errors := preload("res://tests/error_count.gd").new()


func _initialize() -> void:
	OS.add_logger(errors)
	Save.enabled = false
	load("res://scripts/lang.gd").machine = "vi"
	_saves()
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)


func _check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		print("HỎNG: ", what)


func _process(_d: float) -> bool:
	if game.menus == null or game.loading:
		# lỗi ngay lúc dựng thì game không bao giờ sẵn sàng: báo hỏng luôn, đừng treo
		if frame == 0 and Time.get_ticks_msec() > (10000 if errors.n > 0 else 60000):
			print("HỎNG: game không dựng xong, có %d lỗi" % errors.n)
			quit(1)
			return true
		return false
	frame += 1
	if frame == 1:
		if lv == Levels.count():
			_unlocks()
			_screens()
			_check(errors.n == 0, "có %d lỗi script" % errors.n)
			print("LEVELS_DONE so_man=%d fails=%d" % [lv, fails])
			quit(1 if fails > 0 else 0)
			return true
		game.start_level(lv)
	elif frame == 4:
		_level()
		lv += 1
		frame = 0
	return false


func _level() -> void:
	var g = game
	var m: Dictionary = g.map
	var who := "màn %d (%s): " % [lv + 1, m.name]
	_check(g.level == lv and g.screen == "play", who + "vào đúng màn")
	var pace: float = Waves.calm(m, "wolf", "")
	_check(pace == Waves.calm(m, "bat", "") and pace >= 0.7 and pace <= 1.0 and (lv >= 10 or pace < 0.75) and (lv < 15 or pace == 1.0), who + "sói với dơi chỉ chậm lại ở mấy màn đầu, đang là %.2f" % pace)
	_check(Waves.calm(m, "goblin", "") == 1.0 and Waves.calm(m, "wolf", "hard") == 1.0, who + "quái khác và mức Khó thì giữ nguyên tốc độ")
	_check(m.paths.size() >= 1 and m.waves.size() >= 5 and m.gold >= 200 and m.hp > 0.0 and m.lives > 0 and not m.towers.is_empty(), who + "thiếu dữ liệu")
	# giới hạn của shader địa hình
	var segs := {}
	for p in m.paths:
		for i in p.size() - 1:
			segs[[p[i], p[i + 1]]] = true
	_check(segs.size() <= 40 and m.water.size() <= 8 and m.slots.size() <= 20, who + "vượt giới hạn địa hình")
	for p in m.paths:
		_check(p[-1] == m.paths[0][-1], who + "các ngả phải về cùng một cổng")
		var a: Vector2 = p[0]
		_check(a.x < 0 or a.x > 960 or a.y < 0 or a.y > 640, who + "quái phải vào từ ngoài khung hình")
	for w in m.waves.size():
		for q in m.waves[w]:
			_check(Data.ENEMIES.has(q.t) and q.n > 0, who + "đợt %d có quái lạ" % (w + 1))
			for k in Waves.lanes(q, m.paths.size()):
				_check(k >= 0 and k < m.paths.size(), who + "đợt %d đi vào ngả không có thật" % (w + 1))
			if Data.ENEMIES[q.t].get("flying", false):
				_check(m.towers.has("archer") or m.towers.has("mage"), who + "có quái bay mà không tháp nào bắn được")
	for w in m.waves.size():
		g.wave = w
		for c in g.wave_buttons():
			_check(Rect2(30, 60, 900, 480).has_point(c), who + "nút gọi đợt lọt ra ngoài")
	g.wave = 0
	var note: Rect2 = g.toast.place(Vector2(330, 30))
	_check(g.toast.overlap(note) == 0.0 and g.edge.encloses(note), who + "thông báo thành tựu che ô xây hoặc nút (%s)" % note)
	for i in g.slots.size():
		var p: Vector2 = g.slots[i].p
		_check(g.near_path(p).dist > 58.0, who + "ô %d nằm sát đường" % i)
		g.menu = {}
		g.click(g.scr(p))
		_check(not g.menu.is_empty() and g.menu.p == p, who + "bấm ô %d phải mở đúng ô đó" % i)
		for b in g.menu_buttons():
			_check(Rect2(24, 24, Data.W - 48, Data.H - 48).has_point(b.p), who + "nút ô %d lọt ra ngoài màn hình" % i)
			for q in [Data.BTN_SOUND, Data.BTN_SPEED, Data.BTN_PAUSE]:
				_check(b.p.distance_to(g.spot(q)) > 44.0, who + "nút ô %d đè nút góc phải" % i)
	g.menu = {}
	g.gold = 99999
	for k in Data.TOWERS:
		g.build(g.slots[0], k)
		_check((g.slots[0].tower != null) == m.towers.has(k), who + "tháp bị cấm phải không xây được, tháp được phép phải xây được (%s)" % k)
		if g.slots[0].tower != null:
			g.sell(g.slots[0].tower)
	g.menu = {"kind": "build", "slot": g.slots[0], "p": g.slots[0].p}
	for b in g.menu_buttons():
		_check((b.lock != "") == b.banned, who + "tháp khoá phải ghi rõ lý do (%s)" % b.icon)
	g.menu = {}


## Trụ nào mở từ màn nào; chữ "Khóa ..." chỉ kể trụ bị cấm riêng ở màn đó, trụ chưa tới lượt mở thì không kể.
func _unlocks() -> void:
	_check(Levels.opens_at("drum") == 10 and Levels.opens_at("poison") == 20, "Trống Trận mở ở màn 11, Lò Thuốc Độc ở màn 21: %d %d" % [Levels.opens_at("drum"), Levels.opens_at("poison")])
	_check(Levels.get_level(0).towers.size() < 4 and Levels.get_level(12).towers.size() == 5 and Levels.get_level(22).towers.size() == 6, "màn không ghi trụ thì được dùng mọi trụ đã mở tới vùng đó")
	for i in Levels.count():
		var m: Dictionary = Levels.get_level(i)
		var said: Array = Levels.rules(m).filter(func(s): return s.begins_with("Khóa "))
		var want: Array = Data.TOWERS.keys().filter(func(k): return not m.towers.has(k) and Levels.opens_at(k) < i)
		_check(said.size() == mini(want.size(), 1) and want.all(func(k): return said[0].contains(Data.TOWERS[k].name)), "màn %d: chữ khóa trụ sai: %s" % [i + 1, said])


## Mở từng vùng ở màn chọn, với đủ kiểu tiến trình.
func _screens() -> void:
	game.save.stars = {}
	_check(game.lock_text("mage") == "Chưa mở khóa" and game.lock_text("artillery") == "Chưa mở khóa", "người mới: tháp chưa tới màn phải báo chưa mở khóa")
	game.save.stars = {Levels.get_level(3).id: 1}
	_check(game.lock_text("mage") == "Bị khóa ở màn này" and game.lock_text("artillery") == "Bị khóa ở màn này", "đã tới màn mở rồi thì không được báo chưa mở khoá")
	for n in [0, 9, Levels.count()]:
		game.save.stars = {}
		for i in n:
			game.save.stars[Levels.get_level(i).id] = 1 + i % 3
		for r in Levels.regions().size():
			game.menus._region = r
			game.go_screen("levels")
			for i in Levels.regions()[r].levels:
				game.menus._describe(i)
		game.go_screen("heroes")
	_check(game.save.open_count() == Levels.count(), "thắng hết thì mở hết")
	game.start_level(0)


func _saves() -> void:
	_check(Levels.count() == 40 and Levels.regions().size() == 5, "phải có 40 màn, 5 vùng")
	var ids := {}
	for i in Levels.count():
		ids[Levels.get_level(i).id] = true
	_check(ids.size() == Levels.count(), "mã màn bị trùng")
	# file lưu cũ: ba bản đồ, đã thắng hai
	var old := ConfigFile.new()
	old.set_value("tien_trinh", "sao", [3, 2, 0])
	old.set_value("tien_trinh", "ban_do_gan_nhat", 1)
	old.save(SAVE_FILE)
	Save.enabled = true
	Save.path = SAVE_FILE
	var s = Save.new()
	_check(s.stars_of(9) == 3 and s.stars_of(19) == 2 and s.stars_of(29) == 0, "file lưu cũ phải giữ được sao")
	_check(s.open_count() == 21, "file lưu cũ phải mở tới màn 21")
	_check(s.heroes == ["phong", "nguyet"] and s.total_stars() == 5, "file lưu cũ chưa có tướng thì dùng hai tướng đầu")
	_check(s.taught and s.hard.is_empty() and s.best_of(9) == 0 and s.modes_open(9) and not s.modes_open(29), "file lưu cũ: khỏi dạy lại, màn đã thắng thì mở mức Khó")
	s.win_hard(9)
	s.add_best(9, 14)
	s.add_best(9, 12)
	s.meet("orc")
	s.full = true
	s.heroes = ["nguyet", "phong"]
	s.last_level = 4
	s.add_stars(4, 2)
	s.add_stars(4, 1)
	var again = Save.new()
	_check(again.stars_of(4) == 2 and again.stars_of(9) == 3 and again.last_level == 4 and again.heroes == ["nguyet", "phong"], "lưu rồi đọc lại phải y nguyên")
	_check(again.hard_won(9) and not again.hard_won(4) and again.best_of(9) == 14 and again.seen.has("orc") and again.full, "mức Khó, kỷ lục, sổ tay phải được lưu")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_FILE))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_FILE + ".truoc"))
	Save.enabled = false
	_check(Save.new().open_count() == 1 and not Save.new().taught, "người chơi mới chỉ mở màn 1 và được dạy")
