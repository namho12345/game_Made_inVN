extends SceneTree
## Kiểm tra bản tiếng Anh: câu nào trong code cũng phải có bản dịch, chỗ điền số phải khớp, ngôn ngữ máy chọn đúng,
## đổi ngôn ngữ thì mọi trang đổi theo ngay và chữ không tràn ra ngoài.
##   godot --headless --path . --script res://tests/lang_check.gd

const Data = preload("res://scripts/data.gd")
const Save = preload("res://scripts/save.gd")
const Lang = preload("res://scripts/lang.gd")
## Dòng chữ tiếng Việt không hiện lên màn hình: mô tả màn chơi, câu hô (có bộ tiếng Anh riêng trong data.gd), lỗi cho người làm game.
const HIDDEN := ["\"desc\": \"", "Chưa có món đồ", "\"Tiếng Việt\""]

var game
var frame := 0
var fails := 0
var errors := preload("res://tests/error_count.gd").new()
var viet := RegEx.create_from_string("[À-ỹđĐ]")
var slots := RegEx.create_from_string("%[ds%]|\\{\\w+\\}|\\\\n|\\n")


func _initialize() -> void:
	OS.add_logger(errors)
	Save.enabled = false
	Lang.machine = "en"
	game = load("res://scenes/main.tscn").instantiate()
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
	if frame == 3 and _sheets():   # mỗi loại nhà phải chờ vài khung cho chữ xuống dòng xong mới đo được
		return false
	frame += 1
	match frame:
		2:
			_check(Lang.now == "en", "máy không dùng tiếng Việt thì game phải là tiếng Anh")
			_book()
			_sources("res://scripts")
			_voices()
		3:
			_pages()
		4:
			_switch()
		5:
			fails += errors.n
			print("LANG_DONE fails=%d" % fails)
			quit(1 if fails > 0 else 0)
			return true
	return false


func _spots(s: String) -> Array:
	return slots.search_all(s).map(func(m): return m.get_string())


func _book() -> void:
	var book: Translation = load(Lang.EN)
	for k in book.get_message_list():
		var v := String(book.get_message(k))
		_check(v != "" and viet.search(v) == null, "bản dịch trống hoặc còn tiếng Việt: %s" % k)
		_check(_spots(k) == _spots(v), "chỗ điền không khớp: %s | %s" % [k, v])


## Dò từng dòng code: chuỗi nào có dấu tiếng Việt mà không có trong lang/en.po thì báo.
func _sources(dir: String) -> void:
	for d in DirAccess.get_directories_at(dir):
		_sources(dir + "/" + d)
	var text := RegEx.create_from_string("\"((?:[^\"\\\\]|\\\\.)*)\"|#.*")
	var book: Translation = load(Lang.EN)
	for f in DirAccess.get_files_at(dir):
		if f.get_extension() != "gd":
			continue
		var n := 0
		var voice := false
		for line in FileAccess.get_file_as_string(dir + "/" + f).split("\n"):
			n += 1
			if line.begins_with("const VOICE"):
				voice = true
			elif voice and line.begins_with("}"):
				voice = false
			if voice or HIDDEN.any(func(h): return line.contains(h)):
				continue
			for m in text.search_all(line):
				var s := m.get_string(1).c_unescape()
				if viet.search(s) != null:
					_check(String(book.get_message(s)) != "", "%s:%d chưa có bản dịch: %s" % [f, n, s])


func _voices() -> void:
	for want in ["vi", "en"]:
		game.set_lang(want)
		for key in game.sfx.voices:
			_check(not game.sfx.voices[key].has(null), "thiếu file giọng %s: %s" % [want, key])


## Mọi nhãn và nút đang hiện: không còn tiếng Việt, không lọt ra ngoài màn hình, chữ không bị cắt.
func _look(c: Node, where: String) -> void:
	if c.is_queued_for_deletion() or c is Control and not c.visible:
		return
	if c is Label or c is Button:
		var s: String = c.atr(c.text)
		if Lang.now == "en":
			_check(viet.search(s) == null or s == "Tiếng Việt", "%s còn tiếng Việt: %s" % [where, s])
		_check(s == "" or game.edge.grow(1.0).encloses(c.get_global_rect()), "%s: chữ lọt ra ngoài: %s %s" % [where, s, c.get_global_rect()])
	for q in c.get_children():
		_look(q, where)


func _pages() -> void:
	var m = game.menus
	var sv = game.save
	for i in game.Levels.count():
		sv.stars[game.Levels.get_level(i).id] = 1 + i % 3
	for k in Data.ENEMIES:
		sv.seen[k] = true
	for want in ["en", "vi"]:
		game.set_lang(want)
		for p in ["menu", "levels", "heroes", "spells", "towers", "foes", "feats", "dares", "settings", "graphics", "privacy"]:
			m.show_screen(p)
			_look(m, "%s/%s" % [want, p])
		for i in game.Levels.count():
			m._region = game.Levels.get_level(i).region
			m.show_screen("levels")
			m._describe(i)
			_look(m, "%s/màn %d" % [want, i + 1])
		for i in game.Levels.count():
			m._intro(i)
			_look(m, "%s/mở đầu %d" % [want, i + 1])
		for k in Data.ENEMIES:
			m._foe = k
			m.show_screen("foes")
			_look(m, "%s/%s" % [want, k])
		for k in Data.TOWERS:
			m._tower = k
			m.show_screen("towers")
			_look(m, "%s/%s" % [want, k])
		for k in game.Heroes.HEROES:
			m._look = k
			m.show_screen("heroes")
			_look(m, "%s/%s" % [want, k])
		for k in Data.ABIL:
			for q in [[], [0, 1], [1, 3]]:
				sv.spells = {k: q} if not q.is_empty() else {}
				m._spell = k
				m.show_screen("spells")
				_look(m, "%s/%s %s" % [want, k, q])
				m._start(9)
				_look(m, "%s/chọn chiêu %s %s" % [want, k, q])
		sv.spells = {}
		_dares(want)
		_luck(want)
	m.show_screen("menu")


## Trang Thử thách lúc còn khoá và với từng luật, trang chuẩn bị và bảng kết trận của chúng.
func _dares(want: String) -> void:
	var m = game.menus
	var sv = game.save
	var all: Dictionary = sv.stars
	sv.stars = {}
	m.show_screen("dares")
	_look(m, want + "/thử thách khoá")
	sv.stars = all
	for r in game.Dare.RULES:
		for won in [false, true]:
			sv.dare = {"day": game.Dare.today(), "id": game.Levels.get_level(49 - randi() % 12).id, "rule": r, "far": 3}
			sv.dares = {game.Dare.today(): true} if won else {}
			if won:
				for d in 12:
					sv.dares[game.Dare._day(game.Dare._day_no(game.Dare.today()) - d)] = true
			sv.hunt = {"n": 6, "t": 754} if won else {"n": 0, "t": 0}
			m.show_screen("dares")
			_look(m, "%s/thử thách %s" % [want, r])
		m._take_dare("daily")
		_look(m, "%s/chuẩn bị %s" % [want, r])
		game.gained = 1
		for win in [true, false]:
			m.show_end(win, 1)
			_look(m, "%s/kết trận %s" % [want, r])
	m._take_dare("hunt")
	_look(m, want + "/chuẩn bị săn trùm")
	for n in 7:
		game.felled = n
		m.show_end(n == 6, 1)
		_look(m, "%s/săn được %d" % [want, n])
	game.mode = ""
	sv.dare = {}
	sv.dares = {}
	sv.hunt = {"n": 0, "t": 0}


## Bảng hái lộc với từng lộc, và trang thua khi từng loại quái lọt vào.
func _luck(want: String) -> void:
	var m = game.menus
	game.mode = "endless"
	var ids: Array = game.Luck.LIST.keys()
	for i in ids.size():
		game.luck = [ids[i], ids[(i + 1) % ids.size()], ids[(i + 2) % ids.size()]]
		game.lucky = {ids[i]: 2, "gold": 1}
		game.wave = 5 + i * 9
		m.show_screen("luck")
		_look(m, "%s/hái lộc %s" % [want, ids[i]])
	game.luck = []
	for q in ["endless", "", "hunt"]:
		game.mode = q
		for k in Data.ENEMIES:
			game.stats.leaks = {k: 12}
			for j in 6:
				game.stats.add(["meteor", "reinf", "lava", "sky"][j % 4], 1234.0 * j + 10.0)
			m.show_end(false, 0)
			_look(m, "%s/thua vì %s %s" % [want, k, q])
			if q == "":
				game.over = true
				game._back = {"game": {"wave": 11, "lives": 20, "gold": 12345}}
				m.show_end(false, 0)
				_look(m, "%s/thua vì %s, đánh lại được" % [want, k])
				game._back = {}
				game.over = false
	game.retried = true
	for n in [1, 2]:
		m.show_end(true, n)
		_look(m, "%s/thắng nhờ đánh lại, %d sao" % [want, n])
	game.retried = false
	m._kit = {"towers": ["wheel", "mage", "artillery", "poison", "mirror"], "spells": ["meteor"]}
	m._prepare(49)
	_look(m, want + "/đủ bốn ăn ý")
	game.stats.leaks = {}
	game.stats.sources = {}
	game.lucky = {}
	game.mode = ""
	game.wave = 0


## Tờ giấy của trang Trụ phải nằm gọn trong màn hình với mọi loại nhà, cả hai thứ tiếng. Trả về false khi đã xem hết.
var _sheet_n := 0

func _sheets() -> bool:
	const WAIT := 3
	var m = game.menus
	var i := _sheet_n / WAIT
	if i >= Data.TOWERS.size() * 2:
		m.show_screen("menu")
		return false
	var k: String = Data.TOWERS.keys()[i % Data.TOWERS.size()]
	var want := "vi" if i < Data.TOWERS.size() else "en"
	if _sheet_n % WAIT == 0:
		game.set_lang(want)
		m._tower = k
		m.show_screen("towers")
	elif _sheet_n % WAIT == WAIT - 1:
		var low := 0.0
		for c in m._box.find_children("*", "PanelContainer", true, false):
			if not c.is_queued_for_deletion():
				low = maxf(low, c.position.y + maxf(c.size.y, c.get_combined_minimum_size().y))
		_check(low > 300.0 and low <= Data.H - 12.0, "%s/trụ %s: tờ giấy cao tới %.0f" % [want, k, low])
	_sheet_n += 1
	return true


func _switch() -> void:
	var m = game.menus
	game.set_lang("vi")
	m._settings()
	_check(Lang.now == "vi" and Lang.t("Tạm dừng") == "Tạm dừng" and Lang.num(1.5) == "1,5", "chọn tiếng Việt")
	game.set_lang("en")
	_check(game.save.lang == "en" and Lang.t("Tạm dừng") == "Paused" and Lang.num(1.5) == "1.5", "chọn tiếng Anh phải có tác dụng ngay và được nhớ")
	for q in [["vi", "vi"], ["en", "en"], ["fr", "en"], ["ja", "en"]]:
		Lang.machine = q[0]
		game.set_lang("")
		_check(Lang.now == q[1], "máy tiếng %s phải ra %s" % q)
