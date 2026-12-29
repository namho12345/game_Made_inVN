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
		for p in ["menu", "levels", "heroes", "spells", "towers", "foes", "feats", "settings", "graphics"]:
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
	m.show_screen("menu")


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
