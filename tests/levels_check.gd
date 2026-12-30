extends SceneTree
## Soát mọi màn chơi: dữ liệu hợp lệ, ô nào cũng bấm được, nút gọi đợt nằm trong khung hình, file lưu cũ vẫn đọc đúng.
##   godot --headless --path . --script res://tests/levels_check.gd

const Data = preload("res://scripts/data.gd")
const Levels = preload("res://scripts/levels.gd")
const Waves = preload("res://scripts/waves.gd")
const Save = preload("res://scripts/save.gd")
const Keep = preload("res://scripts/keep.gd")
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
	_check(Waves.calm(m, "bat", "") == 1.0 and pace >= 0.7 and pace <= 1.0 and (lv >= 10 or pace < 0.75) and (lv < 15 or pace == 1.0), who + "chỉ sói chậm lại, và chỉ ở mấy màn đầu, đang là %.2f" % pace)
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
	_check(m.waves.any(func(w): return w.any(func(q): return Data.ENEMIES[q.t].get("flying", false))) == m.night, who + "dơi phải ra ban đêm, và chỉ ban đêm")
	_check(not m.storm or (m.night and not m.theme in [2, 4]), who + "mưa giông chỉ ở màn đêm, không ở vùng tuyết và núi lửa")
	if m.night:
		_graves(who)
	else:
		_check(g.graves.is_empty() and g.graves_open(2) == 0, who + "ban ngày thì không có mồ")
	g.menu = {"kind": "build", "slot": g.slots[0], "p": g.slots[0].p}
	_check(g.menu_buttons().map(func(b): return b.icon) == m.towers, who + "vòng nút xây phải đúng các nhà của màn")
	g.menu = {}


## Mồ hoang ở màn đêm: chỗ đặt hợp lệ, tới đợt thì quái chui lên đúng chỗ, phá rồi thì thôi, lưu ván giữ được mồ đã nứt.
func _graves(who: String) -> void:
	var g = game
	var q: Dictionary = g.map.graves
	_check(q.at.size() >= 2 and q.waves.all(func(w): return w >= 1 and w <= g.map.waves.size()) and q.who.all(func(k): return Data.ENEMIES.has(k)), who + "dữ liệu mồ hoang sai")
	for p in q.at:
		var n: Dictionary = g.near_path(p)
		_check(n.dist > 45.0 and n.dist < 60.0 and n.d < g.paths[n.path].total * 0.75, who + "mồ %s phải nằm sát mép đường, xa thành" % p)
		_check(g.slots.all(func(s): return s.p.distance_to(p) > 50.0), who + "mồ %s đè ô xây" % p)
	var idx: int = q.waves[0] - 1
	for broken in 2:
		g.new_game()
		_check(g.graves.size() == q.at.size() and g.graves_open(idx) == q.at.size() and g.graves_open(0) == 0, who + "đợt %d mồ phải mở" % (idx + 1))
		if broken == 1:   # thả thiên thạch đúng mồ đầu là vỡ, được vàng
			var had: int = g.gold
			g.cast_ability("meteor", q.at[0])
			for i in 60:
				g._update_projectiles(1.0 / 30.0)
			_check(g.graves[0].hp <= 0.0 and g.gold == had + g.GRAVE.gold, who + "một lần thiên thạch phải phá được mồ (còn %.0f máu)" % g.graves[0].hp)
		g.wave = idx
		g.start_wave()
		g.spawn_queue = g.spawn_queue.filter(func(s): return s.has("grave"))
		var up := {}
		for i in 600:
			var before: Array = g.enemies.duplicate()
			g.step(1.0 / 30.0)
			for e in g.enemies:
				if not before.has(e):
					for k in q.at.size():
						if e.position.distance_to(q.at[k]) < 62.0:
							up[k] = up.get(k, 0) + 1
							break
			if g.spawn_queue.is_empty():
				break
		var alive: int = q.at.size() - broken
		_check(up.size() == alive and up.values().all(func(n): return n == q.who.size()) and up.has(0) == (broken == 0), who + "quái chui lên sai mồ hoặc sai số con: %s" % up)
	g.new_game()
	g.graves[1].hp = 77.0
	var kept: Dictionary = Keep.pack(g)
	g.new_game()
	Keep.unpack(g, kept)
	_check(g.graves.size() == q.at.size() and g.graves[1].hp == 77.0 and g.graves[1].p == q.at[1], who + "mở lại ván thì mồ phải y như lúc rời đi")
	kept.game.erase("graves")
	g.new_game()
	Keep.unpack(g, kept)
	_check(g.graves.size() == q.at.size(), who + "ván lưu từ bản cũ chưa có mồ vẫn phải mở được")
	g.mode = "endless"
	g.new_game()
	var n0: int = Levels.get_level(g.level).waves.size()
	_check(range(n0, n0 + 9).filter(func(w): return g.graves_open(w) > 0).size() == 3, who + "Vô tận: cứ ba đợt mồ mở một lần")
	g.mode = ""
	g.new_game()
	g.gold = 99999


## Trụ nào mở từ màn nào; chữ "Khóa ..." chỉ kể trụ bị cấm riêng ở màn đó, trụ chưa tới lượt mở thì không kể.
func _unlocks() -> void:
	_check(Levels.opens_at("drum") == 10 and Levels.opens_at("poison") == 20, "Trống Trận mở ở màn 11, Lò Thuốc Độc ở màn 21: %d %d" % [Levels.opens_at("drum"), Levels.opens_at("poison")])
	_check(Levels.get_level(0).towers.size() < 4 and Levels.get_level(12).towers.size() == 7 and Levels.get_level(22).towers.size() == 9 and Levels.get_level(32).towers.size() == 10, "màn không ghi trụ thì được dùng mọi trụ đã mở tới vùng đó")
	for i in Levels.count():
		var m: Dictionary = Levels.get_level(i)
		var said: Array = Levels.rules(m).filter(func(s): return s.begins_with("Khóa "))
		var want: Array = Data.TOWERS.keys().filter(func(k): return not m.towers.has(k) and Levels.opens_at(k) < i)
		_check(said.size() == mini(want.size(), 1) and want.all(func(k): return said[0].contains(Data.TOWERS[k].name)), "màn %d: chữ khóa trụ sai: %s" % [i + 1, said])


## Mở từng vùng ở màn chọn, với đủ kiểu tiến trình.
func _screens() -> void:
	game.save.stars = {}
	for i in Levels.count():
		game.menus._start(i)
		_check(game.menus.page == "kit", "màn %d: phải có trang chọn nhà" % (i + 1))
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
	_check(Levels.count() == 50 and Levels.regions().size() == 6, "phải có 50 màn, 6 vùng")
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
