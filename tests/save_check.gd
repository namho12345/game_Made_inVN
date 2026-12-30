extends SceneTree
## Kiểm tra lưu game: chụp ván đang đánh rồi bày lại phải y nguyên và đánh tiếp ra đúng kết quả như không hề dừng;
## tệp hỏng, tệp ghi dở, tệp của bản cũ không được làm hỏng game hay mất tiến trình; các nút chơi tiếp.
##   godot --headless --path . --script res://tests/save_check.gd

const Data = preload("res://scripts/data.gd")
const Heroes = preload("res://scripts/heroes.gd")
const Levels = preload("res://scripts/levels.gd")
const Keep = preload("res://scripts/keep.gd")
const Dare = preload("res://scripts/dare.gd")
## [màn, mức chơi, đợt bắt đầu, số giây đánh trước khi chụp, loại quái thả thêm]
const CASES := [
	[0, "", 0, 0.0, []],
	[4, "hard", 2, 9.0, ["shaman", "assassin"]],
	[7, "", 3, 14.0, ["wolfking", "wolf"]],
	[15, "", 4, 18.0, ["king", "goblin", "goblin"]],
	[23, "endless", 14, 16.0, ["king", "necro", "shield"]],
	[27, "", 5, 17.0, ["serpent", "bat"]],
	[30, "hard", 6, 20.0, ["serpent", "chief"]],
	[38, "endless", 3, 25.0, ["golem", "imp", "imp"]],
	[39, "", 6, 22.0, ["golem", "golem", "ogre"]],
	[45, "", 7, 16.0, ["corpse", "corpse", "corpse", "wisp", "bull"]],
	[49, "", 8, 20.0, ["treant", "corpse", "corpse", "bull"]],
	[17, "daily", 4, 16.0, ["orc", "goblin"]],
	[9, "hunt", 1, 15.0, ["wolfking"]],
]

var game
var fails := 0
var errors := preload("res://tests/error_count.gd").new()
var Save = load("res://scripts/save.gd")
## Đã gặp những thứ này lúc chụp: bài kiểm tra mà không chụp trúng cái nào thì coi như chưa kiểm tra cái đó.
var met := {}


func _initialize() -> void:
	OS.add_logger(errors)
	Save.enabled = false
	load("res://scripts/lang.gd").machine = "vi"
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	_run()


func _check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		print("HỎNG: ", what)


func _ready_game() -> bool:
	for i in 3000:
		if game.menus != null and not game.loading and game.menus.page != "loading":
			return true
		if errors.n > 0:
			return false
		await process_frame
	return false


func _run() -> void:
	if not await _ready_game():
		_check(false, "game không dựng xong, có %d lỗi" % errors.n)
	else:
		game.set_process(false)   # chỉ đi theo step() của bài kiểm tra
		for i in Levels.count():
			game.save.stars[Levels.get_level(i).id] = 3
		for i in CASES.size():
			await _same(i)
		for k in ["đạn", "đạn nhắm quái", "đá núi lửa", "khói độc", "vũng độc", "trùm nổi giận", "trúng độc", "đang cháy", "lính gục", "tướng ngất", "dân quân", "bị chặn", "trụ đã bán", "hàng chờ", "nước ngập", "trụ đóng băng", "chiêu trụ", "chông", "tù và", "bộ nhà", "chiêu đã nâng", "tia gương", "quái ướt", "quái nằm chờ dậy"]:
			_check(met.has(k), "chưa lần nào chụp trúng lúc có %s" % k)
		game.set_process(true)
		await _buttons()
		_files()
		_progress()
	_check(errors.n == 0, "có %d lỗi script" % errors.n)
	print("SAVE_DONE fails=%d" % fails)
	quit(1 if fails > 0 else 0)


func _play(sec: float) -> void:
	for i in int(sec * 30.0):
		if game.over or game.win:
			return
		game.step(1.0 / 30.0)


func _setup(i: int) -> void:
	var c: Array = CASES[i]
	var g = game
	g.mode = c[1]
	g.dare = {}
	if c[1] == "daily":
		g.dare = {"day": "2026-01-02", "id": Levels.get_level(c[0]).id, "rule": "storm", "far": 2}
	elif c[1] == "hunt":
		g.dare = Dare.hunt(g.save)
		g.felled = 1
	g.save.heroes = [Heroes.ORDER[i % 5], Heroes.ORDER[(i + 2) % 5]]
	for id in Heroes.ORDER:
		g.save.ranks[id] = [3, 3, 3]
	for id in Data.ABIL:
		g.save.spells[id] = [i % 2, 1 + i % 3]
	seed(100 + i)
	g.kit = {} if i % 2 == 0 else Levels.kit(Dare.board(c[0], c[1], g.dare))
	await g.start_level(c[0])
	g.lives = 500
	g.gold = 99999
	var kinds: Array = g.map.towers
	for k in g.slots.size() - 1:   # chừa một ô trống
		g.build(g.slots[k], kinds[(k + i) % kinds.size()])
		for q in k % 4:
			g.upgrade(g.slots[k].tower, -1 if q < 2 else (k / 4 + i) % 2)
		if kinds[(k + i) % kinds.size()] == "poison" and i % 2 == 0:   # Lò Độc Vụ: để lại khói trên đường
			g.slots[k].tower.level = 2
			g.upgrade(g.slots[k].tower, 0)
		g.slots[k].tower.aim = k % 3
		for q in 3:   # trụ đã chọn nhánh thì mua chiêu
			for r in q + 1:
				g.learn(g.slots[k].tower, q)
	g.gold = 321
	if c[1] == "endless":
		g.lucky = {"might": 2, "slow": 1, "calm": 1}
		g.stats.leak("bat", 3)
	g.wave = c[2] if not g.map.has("flood") else g.map.flood.waves[0] - 1
	g._extend_waves()
	if c[3] == 0.0:
		return
	g.start_wave()
	for k in c[4].size():
		var e = g.spawn_enemy(c[4][k], c[2], k % g.paths.size())
		e.d = 150.0 + 40.0 * k
		if e.boss:
			e.hp = e.max_hp * 0.45
			e.hurt(1.0, "true", 0.0, {"by": "lava"})
	_play(c[3] - 1.4)
	g.sell(g.slots[1].tower)
	g.slots[2].tower.freeze(3.5, "ice")
	g.erupt_t = 0.8
	g.storm_t = 6.0
	g.heroes[0].hurt(1e6)
	g.cast_ability("reinf", g.heroes[1].position)
	g.cast_ability("horn", Vector2.ZERO)
	for u in g.units:
		if u.kind == "soldier" and not u.dead:
			u.hurt(1e6)
			break
	g.heroes[1].cast(g.heroes[1].position)
	_play(1.2)
	g.cast_ability("meteor", g.paths[0].pos_at(300.0))
	_play(0.2)
	for tw in g.towers:   # đưa một con tới trước gương cho tia đang bám lúc chụp
		if tw.kind == "mirror" and tw.frozen_t <= 0.0:
			var e = g.spawn_enemy("orc", c[2], g.near_path(tw.position).path)
			e.d = g.near_path(tw.position).d
			e.max_hp = 1e5
			e.hp = 1e5
			_play(0.4)
			break
	for e in g.enemies:   # con đang nằm chờ dậy cũng phải lưu được
		if e.kind == "corpse" and not e.risen and not e.dead:
			e.burn_t = 0.0
			e.hurt(1e6, "true", 0.0, {"by": "lava"})
			break


func _note() -> void:
	var g = game
	var q := {
		"đạn": g.projectiles.any(func(p): return not p.has("tgt")),
		"đạn nhắm quái": g.projectiles.any(func(p): return p.has("tgt") and g.alive(p.tgt)),
		"đá núi lửa": g.projectiles.any(func(p): return p.k == "lava"),
		"khói độc": not g.clouds.is_empty(),
		"vũng độc": not g.pools.is_empty(),
		"trùm nổi giận": g.enemies.any(func(e): return e.rage != null and e.rage.on),
		"trúng độc": g.enemies.any(func(e): return e.poison_t > 0.0 and e.poison_src != null),
		"đang cháy": g.enemies.any(func(e): return e.burn_t > 0.0 and e.burn_by != null),
		"lính gục": g.units.any(func(u): return u.kind == "soldier" and u.dead),
		"tướng ngất": g.heroes.any(func(h): return h.dead),
		"dân quân": g.units.any(func(u): return u.kind == "reinf"),
		"bị chặn": g.enemies.any(func(e): return g.alive(e.blocker)),
		"trụ đã bán": g.stats.sources.size() > g.towers.size(),
		"hàng chờ": not g.spawn_queue.is_empty(),
		"nước ngập": g.view.flood,
		"chiêu trụ": g.towers.any(func(tw): return tw.arts.max() > 0),
		"chông": not g.traps.is_empty(),
		"tù và": g.horn_t > 0.0,
		"bộ nhà": not g.kit.is_empty(),
		"chiêu đã nâng": not g.spell_up.is_empty(),
		"tia gương": g.towers.any(func(tw): return not tw.beams.is_empty()),
		"quái ướt": g.enemies.any(func(e): return e.wet_t > 0.0),
		"quái nằm chờ dậy": g.enemies.any(func(e): return e.down_t > 0.0),
		"trụ đóng băng": g.towers.any(func(tw): return tw.frozen_t > 0.0),
	}
	for k in q:
		if q[k]:
			met[k] = true


func _dice() -> void:
	seed(7)
	load("res://scripts/view/moves.gd").rng.seed = 7   # chọn kiểu vung tay


## Khác nhau ở đâu, để biết đường mà sửa.
func _diff(a, b, at := "") -> String:
	if typeof(a) != typeof(b):
		return "%s: %s / %s" % [at, a, b]
	if a is Dictionary:
		for k in a:
			if not b.has(k):
				return "%s.%s bị mất" % [at, k]
			var d := _diff(a[k], b[k], "%s.%s" % [at, k])
			if d != "":
				return d
		return "" if a.size() == b.size() else at + ": thừa khóa"
	if a is Array:
		if a.size() != b.size():
			return "%s: %d / %d mục" % [at, a.size(), b.size()]
		for i in a.size():
			var d := _diff(a[i], b[i], "%s[%d]" % [at, i])
			if d != "":
				return d
		return ""
	return "" if a == b else "%s: %s / %s" % [at, a, b]


## Đánh một lúc rồi chụp; đánh tiếp 25 giây. Bày lại từ bản chụp (đã qua dạng byte như trong tệp), đánh tiếp 25 giây với cùng số ngẫu nhiên: phải ra y hệt.
func _same(i: int) -> void:
	var g = game
	var who := "màn %d %s: " % [CASES[i][0] + 1, CASES[i][1]]
	await _setup(i)
	_check(not g.over and not g.win, who + "phải còn đang đánh lúc chụp")
	_note()
	var t0 := Time.get_ticks_usec()
	var a := Keep.pack(g)
	var t1 := Time.get_ticks_usec()
	var raw := var_to_bytes(a)
	_check(Keep.usable(a), who + "vừa chụp xong phải dùng được")
	_dice()
	_play(25.0)
	var end1 := Keep.pack(g)
	var life1 := [g.over, g.win, g.lives, g.gold, roundi(g.stats.total())]
	g.save.heroes = ["phong", "nguyet"]   # giữa chừng đổi tướng, đổi bậc: ván cũ vẫn giữ người cũ
	g.save.ranks = {}
	g.go_screen("menu")
	_check(g.towers.is_empty() and g.enemies.is_empty(), who + "về trang chính thì sân phải trống")
	g.save.battle = bytes_to_var(raw)
	await g.resume_level()
	_check(g.screen == "play" and g.level == CASES[i][0] and g.mode == CASES[i][1], who + "phải mở lại đúng màn, đúng mức")
	var again := Keep.pack(g)
	_check(_diff(a, again) == "", who + "bày lại không giống lúc chụp, " + _diff(a, again))
	_check(g.towers.all(func(tw): return tw.slot.tower == tw and g.slots.has(tw.slot)), who + "trụ phải nằm đúng ô")
	_check((g._ready_t > 0.0) == (not g.enemies.is_empty() or not g.spawn_queue.is_empty()), who + "đang có quái thì phải cho mấy giây nhìn lại")
	_dice()
	_play(25.0)
	var end2 := Keep.pack(g)
	var life2 := [g.over, g.win, g.lives, g.gold, roundi(g.stats.total())]
	_check(life1 == life2, who + "đánh tiếp ra khác: %s / %s" % [life1, life2])
	_check(_diff(end1, end2) == "", who + "đánh tiếp ra khác, " + _diff(end1, end2))
	_check(g.stats.lost.dmg == 0.0, who + "mất dấu nguồn sát thương")
	print("SAME màn %d %-7s %d trụ, %d quái, %d quân, %d đạn: chụp %.1f ms, %d KB" % [CASES[i][0] + 1, CASES[i][1], a.towers.size(), a.enemies.size(), a.units.size(), a.game.projectiles.size(), (t1 - t0) / 1000.0, raw.size() / 1024])


# ---------------------------------------------------------------- nút bấm

func _button(text: String):
	for b in game.menus._box.find_children("*", "Button", true, false):
		if b.text == text and not b.is_queued_for_deletion() and not b.get_parent().is_queued_for_deletion() and game.menus._box.is_ancestor_of(b) and _alive(b):
			return b
	_check(false, "không thấy nút “%s” ở trang %s" % [text, game.menus.page])
	return null


func _alive(n: Node) -> bool:
	while n != game.menus._box:
		if n.is_queued_for_deletion():
			return false
		n = n.get_parent()
	return true


func _press(text: String) -> void:
	var b = _button(text)
	if b != null:
		b.pressed.emit()
	await process_frame
	await _ready_game()


## Đi đúng các nút người chơi bấm.
func _buttons() -> void:
	var g = game
	var sv = g.save
	sv.visited = {"0": true, "1": true, "2": true, "3": true, "4": true}
	sv.drop_battle()
	g.mode = ""
	await g.start_level(2)
	g.toggle_pause()
	_check(sv.battle.is_empty(), "chưa làm gì thì không giữ ván")
	g.toggle_pause()
	g.gold = 500
	g.build(g.slots[0], "archer")
	g.start_wave()
	_check(sv.battle_level() == 2, "vào đợt mới phải tự giữ ván")
	_play(4.0)
	var n: int = g.enemies.size()
	var gold: int = g.gold
	g.toggle_pause()
	await _press("Lưu, về trang chính")
	_check(g.screen == "menu" and g.enemies.is_empty() and sv.battle.enemies.size() == n and n > 0, "về trang chính phải giữ ván, còn %d quái" % n)
	await _press("Chơi tiếp màn 3")
	_check(g.screen == "play" and g.level == 2 and g.enemies.size() == n and g.gold == gold and g.slots[0].tower != null and not g.paused, "nút chơi tiếp phải mở lại đúng ván")
	var t: float = g.t
	g._process(0.05)
	_check(g.t == t and not g.notice.is_empty(), "mấy giây đầu quái phải đứng yên và có dòng báo")
	g._ready_t = 0.01
	g._process(0.05)
	g._process(0.05)
	_check(g.t > t, "hết mấy giây đó thì đánh tiếp")
	# còn ván dở mà vào màn khác
	g.go_screen("levels")
	g.menus._play(4)
	_check(g.menus.page == "unfinished" and sv.battle_level() == 2, "còn ván dở thì phải hỏi")
	_check(g.menus.back() and g.menus.page == "levels" and sv.battle_level() == 2, "Esc ở bảng hỏi là về trang chọn màn, ván vẫn còn")
	g.menus._describe(2)
	_check(g.menus._info.get_children().any(func(l): return l is Label and l.text.begins_with("Đang đánh dở")), "trang chọn màn phải ghi ván dở")
	g.menus._play(4)
	await _press("Bỏ ván đó, chơi màn 5")
	_check(g.menus.page == "kit" and sv.battle_level() == 2, "chưa bấm vào trận thì ván cũ vẫn còn")
	await _press("Vào trận")
	_check(g.screen == "play" and g.level == 4 and sv.battle.is_empty(), "bỏ ván cũ thì vào màn mới")
	# thua, thắng, chơi lại từ đầu thì không còn gì để chơi tiếp
	for how in ["thua", "thắng", "chơi lại"]:
		g.new_game()
		g.gold = 500
		g.build(g.slots[0], "archer")
		g.start_wave()
		_check(not sv.battle.is_empty(), "%s: phải có ván trước đã" % how)
		match how:
			"thua":
				g.lives = 1
				g.on_enemy_escaped(g.spawn_enemy("orc", 0))
				_check(g.over, "phải thua")
			"thắng":
				g.spawn_queue.clear()
				g.countdown = -3.0
				g._clear_entities()
				g.step(0.01)
				_check(g.win, "phải thắng")
			_:
				g.toggle_pause()
				await _press("Chơi lại từ đầu")
				_check(g.menus.page == "kit" and not sv.battle.is_empty(), "chưa bấm vào trận thì ván đang đánh vẫn còn")
				await _press("Vào trận")
				_check(g.screen == "play" and g.wave == 0 and g.towers.is_empty() and not g.paused, "chơi lại phải là ván mới")
		_check(sv.battle.is_empty(), "%s xong thì phải bỏ ván đã giữ" % how)
		g.go_screen("menu")
		_check(sv.battle.is_empty(), "%s rồi về trang chính cũng không được giữ lại" % how)
		_button("Chơi màn %d" % Levels.count())
		g.screen = "play"
	g.go_screen("menu")


# ---------------------------------------------------------------- tệp

func _real(p: String) -> String:
	return ProjectSettings.globalize_path(p)


func _write(p: String, raw: PackedByteArray) -> void:
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_buffer(raw)
	f.close()


func _wipe() -> void:
	for p in [Save.path, Save.path + ".truoc", Save.path + ".hong", Save.path + ".tam", Save.battle_path(), Save.battle_path() + ".tam"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(_real(p))


func _files() -> void:
	var g = game
	var old: String = Save.path
	Save.path = "user://thu_van_%d.cfg" % OS.get_process_id()
	_wipe()
	Save.enabled = true
	var sv = Save.new()
	_check(sv.battle.is_empty(), "chưa có tệp thì không có ván")
	g.mode = ""
	g.screen = "play"
	g.new_game()
	g.gold = 500
	g.build(g.slots[0], "archer")
	var q := Keep.pack(g)
	sv.store()
	for i in 3:   # ghi đè nhiều lần
		sv.keep_battle(q)
	_check(_diff(Save.new().battle, q) == "" and not Save.new().battle.is_empty(), "mở lại game phải còn ván: %s" % _diff(q, Save.new().battle))
	_check(not FileAccess.file_exists(Save.battle_path() + ".tam"), "không được để lại tệp tạm")
	var good := FileAccess.get_file_as_bytes(Save.battle_path())
	for n in [0, 7, 16, 40, good.size() / 2, good.size() - 1]:
		_write(Save.battle_path(), good.slice(0, n))
		_check(Save.new().battle.is_empty(), "tệp ván cụt còn %d byte phải bị bỏ" % n)
	var bent := good.duplicate()
	bent[good.size() / 2] = bent[good.size() / 2] ^ 255
	_write(Save.battle_path(), bent)
	_check(Save.new().battle.is_empty(), "tệp ván sai một byte phải bị bỏ")
	for k in [["version", 0], ["mark", "x"], ["id", "khong_co"], ["mode", "la"]]:
		var odd: Dictionary = q.duplicate(true)
		odd[k[0]] = k[1]
		sv.keep_battle(odd)
		_check(Save.new().battle.is_empty(), "ván không khớp %s phải bị bỏ" % k[0])
	sv.keep_battle(q)
	sv.drop_battle()
	_check(not FileAccess.file_exists(Save.battle_path()) and Save.new().battle.is_empty(), "bỏ ván thì xóa tệp")
	Save.enabled = false
	_wipe()
	Save.path = old
	g.go_screen("menu")
	print("FILES ok")


## Tiến trình: tệp hỏng thì lấy lại của lần mở game trước.
func _progress() -> void:
	OS.remove_logger(errors)   # mấy lỗi đọc tệp ở dưới là cố ý
	var old: String = Save.path
	Save.path = "user://thu_van_%d.cfg" % OS.get_process_id()
	_wipe()
	Save.enabled = true
	var sv = Save.new()
	sv.stars = {Levels.get_level(0).id: 3, Levels.get_level(1).id: 2}
	sv.store()
	_check(Save.new().total_stars() == 5, "mở lại phải còn sao")
	var was: int = sv.points()
	_check(sv.win_dare("2026-01-02") == 1 and sv.win_dare("2026-01-02") == 0 and sv.win_dare("2026-01-03") == 1, "mỗi ngày thắng thử thách được điểm một lần")
	sv.add_hunt(4)
	sv.add_hunt(2)
	sv.add_hunt(6, 500)
	sv.add_hunt(6, 700)
	sv.dare = {"day": "2026-01-03", "id": Levels.get_level(6).id, "rule": "bat", "far": 0}
	sv.store()
	var back = Save.new()
	_check(back.points() == was + 2 and back.dares == sv.dares and back.dare == sv.dare and back.hunt == {"n": 6, "t": 500}, "mở lại phải còn thử thách và kỷ lục săn trùm: %s %s" % [back.dares, back.hunt])
	sv.stars[Levels.get_level(2).id] = 1
	sv.store()
	var good := FileAccess.get_file_as_bytes(Save.path)
	_check(not FileAccess.file_exists(Save.path + ".tam"), "không được để lại tệp tạm của tiến trình")
	for raw in [PackedByteArray(), "[tien_trinh]\nsao={ hỏng".to_utf8_buffer(), "linh tinh".to_utf8_buffer()]:
		_write(Save.path, raw)
		_check(Save.new().total_stars() == 5, "tệp tiến trình hỏng (%d byte) phải lấy lại bản trước" % raw.size())
	DirAccess.remove_absolute(_real(Save.path))
	_check(Save.new().total_stars() == 5, "mất tệp tiến trình phải lấy lại bản trước")
	_write(Save.path, good)
	_check(Save.new().total_stars() == 6, "tệp lành thì dùng chính nó")
	for k in [["60_hinh=true", 60], ["60_hinh=false", 30], ["so_hinh=120", 120], ["so_hinh=7", 30], ["so_hinh=60\n60_hinh=false", 60]]:
		_write(Save.path, ("[tien_trinh]\nman_gan_nhat=\"\"\n[cai_dat]\n" + k[0]).to_utf8_buffer())
		sv = Save.new()
		_check(sv.fps == k[1], "tệp ghi %s mà đọc ra %d hình/giây" % [k[0], sv.fps])
		sv.store()
		_check(Save.new().fps == k[1], "lưu lại thì mất số hình %d" % k[1])
	OS.add_logger(errors)
	Save.enabled = false
	_wipe()
	Save.path = old
	print("PROGRESS ok")
