extends SceneTree
## Chạy thử tự động (không cần mở editor):
##   godot --headless --path . --script res://tests/smoke.gd -- 9      (số thứ tự màn, từ 0 đến 29)
## Bấm qua đúng các nút như người chơi, chơi hết bản đồ, thử thua, thử mọi nhánh nâng cấp và mọi màn hình.

const Data = preload("res://scripts/data.gd")

var game
var frame := 0
var lv := 0
var fails := 0


func _initialize() -> void:
	load("res://scripts/save.gd").enabled = false
	var a := OS.get_cmdline_user_args()
	lv = int(a[0]) if a.size() > 0 else 0
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)


func _check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		print("HỎNG: ", what)


func _process(_delta: float) -> bool:
	if game.menus == null or game.loading:
		return false
	frame += 1
	match frame:
		3:
			_check(game.screen == "menu", "mở game phải vào menu")
			game.go_screen("levels")
		6:
			game.start_level(lv)
		10:
			_check(game.screen == "play" and game.level == lv, "vào đúng bản đồ")
			_menus_fit()
			_full_run()
		12:
			_lose_run()
		14:
			_branches()
			_hero_faint()
		16:
			game.toggle_pause()
			_check(game.paused, "tạm dừng")
		18:
			game.menus._settings()
		20:
			game.menus.show_screen("pause")
			game.toggle_pause()
			_check(not game.paused, "chơi tiếp")
		22:
			game.menus.show_end(true, 3)
		24:
			game.menus.show_end(false, 0)
		26:
			game.go_screen("menu")
		30:
			print("HUD_DRAWS=", game.hud.draw_count)
			print("SMOKE_DONE map=%d fails=%d" % [lv, fails])
			quit(1 if fails > 0 else 0)
			return true
	return false


func _press(icon: String, look := -1) -> bool:
	for b in game.menu_buttons():
		if b.icon == icon and (look < 0 or b.look == look):
			game.click(b.p)
			return true
	return false


func _open(s: Dictionary) -> void:
	game.menu = {}
	game.click(game.scr(s.p))


## Mọi nút của mọi ô phải nằm trọn trong khung hình và không đè lên nút giao diện khác.
func _menus_fit() -> void:
	var g = game
	for i in g.slots.size():
		_open(g.slots[i])
		_check(not g.menu.is_empty() and g.menu.p == g.slots[i].p, "bấm ô %d phải mở đúng ô đó" % i)
		for b in g.menu_buttons():
			_check(Rect2(24, 24, Data.W - 48, Data.H - 48).has_point(b.p), "nút ô %d lọt ra ngoài màn hình %s" % [i, b.p])
			for q in [Data.BTN_SPEED, Data.BTN_PAUSE]:
				_check(b.p.distance_to(q) > 44.0, "nút ô %d đè nút góc phải" % i)
	g.menu = {}


func _full_run() -> void:
	var g = game
	g.gold = 99999
	var kinds: Array = g.map.towers
	var nk := kinds.size()
	for i in g.slots.size():
		var s = g.slots[i]
		_open(s)
		_check(_press(kinds[i % nk]), "nút xây %s" % kinds[i % nk])
		_check(s.tower != null, "không xây được tháp ở ô %d" % i)
		for k in 2:
			g.menu = {"kind": "tower", "tw": s.tower, "p": s.p}
			_press("up")
		_check(s.tower.level == 2, "nâng cấp ô %d" % i)
		g.menu = {"kind": "tower", "tw": s.tower, "p": s.p}
		_check(_press(kinds[i % nk], 3 + i % 2), "nút chọn nhánh")
		_check(s.tower.branch == i % 2, "chọn nhánh ô %d" % i)
	var bt = g.slots[1].tower
	g.menu = {"kind": "tower", "tw": bt, "p": bt.position}
	_press("rally")
	_check(g.rally_tower == bt, "vào chế độ dời lính")
	g.click(g.scr(g.near_path(bt.position).pos))
	_check(g.rally_tower == null and g.near_path(bt.rally).dist < 1.0, "dời lính lên đường")
	g.menu = {"kind": "tower", "tw": g.slots[3].tower, "p": g.slots[3].p}
	_press("sell")
	_check(g.slots[3].tower == null, "bán tháp")
	g.build(g.slots[3], g.map.towers[0])
	g.click(g.wave_buttons()[0])
	_check(g.wave == 1, "nút gọi đợt")
	var n := 0
	while not g.win and not g.over and n < 200000:
		g.step(1.0 / 30.0)
		n += 1
		if g.countdown > 0.0:
			g.start_wave()
		if n == 150:
			g.cast_ability("meteor", g.paths[0].pos_at(300))
			g.cast_ability("reinf", g.paths[0].pos_at(420))
		if n == 300:
			g.click(g.scr(g.hero.position, 0.45))
			_check(g.hero_sel or g.hero.dead, "chọn tướng")
			g.click(g.scr(g.paths[0].pos_at(500)))
	_check(g.win, "đầy đủ tháp mạnh nhất phải thắng")
	print("FULL map=%d win=%s lives=%d wave=%d/%d steps=%d hero_lv=%d stars=%d" % [lv, g.win, g.lives, g.wave, g.total_waves(), n, g.hero.level, g.stars()])


func _lose_run() -> void:
	var g = game
	g.new_game()
	g.gold = 0
	g.start_wave()
	var n := 0
	while not g.over and n < 100000:
		g.step(1.0 / 30.0)
		n += 1
	_check(g.over, "không xây gì thì phải thua")
	print("EMPTY over=%s wave=%d" % [g.over, g.wave])


## Tướng hết máu: ngất tại chỗ, tự bỏ chọn, đủ giờ thì tỉnh lại ngay chỗ đó.
func _hero_faint() -> void:
	var g = game
	g.new_game()
	var h = g.hero
	h.position += Vector2(30, 0)
	var at: Vector2 = h.position
	g.hero_sel = true
	h.hurt(1e5)
	_check(h.dead and not g.hero_sel, "tướng hết máu phải ngất và bị bỏ chọn")
	g._press_ability("hero")
	_check(not g.hero_sel, "đang ngất thì không chọn được tướng")
	for i in int(h.HERO_DOWN * 30.0) - 5:
		g.step(1.0 / 30.0)
	_check(h.dead and h.position == at, "tướng phải nằm yên tới hết giờ")
	for i in 8:
		g.step(1.0 / 30.0)
	_check(not h.dead and h.hp == h.max_hp and h.position.distance_to(at) < 20.0, "hết giờ thì tỉnh lại tại chỗ")
	print("FAINT ok")


## Mỗi nhánh đứng một mình bắn cho tới khi có tác dụng.
func _branches() -> void:
	var g = game
	for k in ["archer", "mage", "artillery", "barracks"].filter(func(x): return g.map.towers.has(x)):
		for b in 2:
			g.new_game()
			g.gold = 99999
			g.hero.dead = true
			g.hero.respawn = 1e9
			g.build(g.slots[3], k)
			var tw = g.slots[3].tower
			g.upgrade(tw)
			g.upgrade(tw)
			g.upgrade(tw, b)
			var at: Dictionary = g.near_path(tw.position)
			for i in 4:
				var e = g.spawn_enemy("orc", 0, at.path)
				e.d = at.d - 40.0 - i * 16.0
				e.max_hp = 1e5
				e.hp = 1e5
			g.countdown = -2.0
			g.spawn_queue.append({"t": 1e9, "type": "goblin", "wave": 0, "path": 0})
			var seen := {}
			var hit := {}   # nhớ cả con đã trúng đòn rồi mới ra khỏi cổng
			for i in 240:
				g.step(1.0 / 30.0)
				for e in g.enemies:
					if e.hp < 1e5: hit[e.get_instance_id()] = true
					if e.slow_t > 0.0: seen["chậm"] = true
					if e.burn_t > 0.0: seen["cháy"] = true
					if e.stun_t > 0.0: seen["choáng"] = true
			var hurt: int = hit.size()
			_check(hurt > 0, "%s không gây sát thương" % tw.title())
			var need: String = {"mage0": "chậm", "artillery0": "cháy", "artillery1": "choáng"}.get(k + str(b), "")
			_check(need == "" or seen.has(need), "%s phải làm quái bị %s" % [tw.title(), need])
			if k == "mage" and b == 1:
				_check(hurt >= 3, "sét phải lan")
	print("BRANCHES ok")
