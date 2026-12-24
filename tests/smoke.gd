extends SceneTree
## Chạy thử tự động (không cần mở editor):
##   godot --headless --path . --script res://tests/smoke.gd -- 9      (số thứ tự màn, từ 0 đến 31)
## Bấm qua đúng các nút như người chơi, chơi hết bản đồ, thử thua, thử mọi nhánh nâng cấp và mọi màn hình.

const Data = preload("res://scripts/data.gd")
const Heroes = preload("res://scripts/heroes.gd")
const Levels = preload("res://scripts/levels.gd")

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
		5:
			game.menus._pick_heroes(lv)
			game.menus._toggle_hero("nguyet")
			game.menus._toggle_hero("hac")
			_check(game.save.heroes == ["phong", "nguyet"], "tướng chưa mở khoá thì không chọn được")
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
			_hero_points()
			_hero_skills()
			_terrain()
		16:
			var vols := [game.save.sfx_vol, game.save.music_vol]
			game.click(Data.BTN_SOUND)
			_check(game.save.mute and AudioServer.is_bus_mute(0), "nút loa phải tắt hết âm thanh")
			game.click(Data.BTN_SOUND)
			_check(not game.save.mute and not AudioServer.is_bus_mute(0) and vols == [game.save.sfx_vol, game.save.music_vol], "bấm lại thì có tiếng, âm lượng giữ nguyên")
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
	g.view.settle()
	for i in g.slots.size():
		_open(g.slots[i])
		_check(not g.menu.is_empty() and g.menu.p == g.slots[i].p, "bấm ô %d phải mở đúng ô đó" % i)
		for b in g.menu_buttons():
			_check(Rect2(24, 24, Data.W - 48, Data.H - 48).has_point(b.p), "nút ô %d lọt ra ngoài màn hình %s" % [i, b.p])
			for q in [Data.BTN_SOUND, Data.BTN_SPEED, Data.BTN_PAUSE]:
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
			g.press_action(g.action_buttons()[0])
			_check(g.hero_sel != null or g.heroes[0].dead, "chọn tướng")
			g.click(g.scr(g.paths[0].pos_at(500)))
	_check(g.win, "đầy đủ tháp mạnh nhất phải thắng")
	print("FULL map=%d win=%s lives=%d wave=%d/%d steps=%d hero_lv=%s stars=%d" % [lv, g.win, g.lives, g.wave, g.total_waves(), n, g.heroes.map(func(h): return h.level), g.stars()])


func _lose_run() -> void:
	var g = game
	g.new_game()
	g.gold = 0
	g.start_wave()
	var n := 0
	while not g.over and not g.win and n < 100000:
		g.step(1.0 / 30.0)
		n += 1
	# ba màn đầu để làm quen: hai tướng tự giữ được, nhưng không đủ 3 sao
	_check(g.over if lv > 2 else g.stars() < 3, "không xây gì thì phải thua (màn 1–3: không được 3 sao)")
	print("EMPTY over=%s wave=%d" % [g.over, g.wave])


## Tướng hết máu: ngất tại chỗ, tự bỏ chọn, đủ giờ thì tỉnh lại ngay chỗ đó.
func _hero_faint() -> void:
	var g = game
	g.new_game()
	var h = g.heroes[0]
	h.position += Vector2(30, 0)
	var at: Vector2 = h.position
	g.hero_sel = h
	h.hurt(1e5)
	_check(h.dead and g.hero_sel == null, "tướng hết máu phải ngất và bị bỏ chọn")
	g.press_action(g.action_buttons()[0])
	_check(g.hero_sel == null, "đang ngất thì không chọn được tướng")
	for i in int(h.HERO_DOWN * 30.0) - 5:
		g.step(1.0 / 30.0)
	_check(h.dead and h.position == at, "tướng phải nằm yên tới hết giờ")
	for i in 8:
		g.step(1.0 / 30.0)
	_check(not h.dead and h.hp == h.max_hp and h.position.distance_to(at) < 20.0, "hết giờ thì tỉnh lại tại chỗ")
	print("FAINT ok")


## Từng tướng: lên cấp đủ điểm, nâng chiêu qua đúng nút trên bảng, chiêu nào cũng phải có tác dụng.
func _hero_skills() -> void:
	var g = game
	for i in Levels.count():
		g.save.stars[Levels.get_level(i).id] = 3
	for i in Heroes.ORDER.size():
		var id: String = Heroes.ORDER[i]
		g.save.heroes = [id, Heroes.ORDER[(i + 1) % 5]]
		g.save.ranks = {id: [Heroes.SKILL_MAX, Heroes.SKILL_MAX, Heroes.SKILL_MAX]}
		g.new_game()
		_check(g.heroes.size() == 2 and g.heroes[0].hid == id, "phải ra trận đúng hai tướng đã chọn")
		var h = g.heroes[0]
		var o = g.heroes[1]
		o.dead = true
		o.respawn = 1e9
		h.gain_xp(1e6)
		_check(h.level == Heroes.MAX_LEVEL, "%s lên cấp tối đa" % id)
		_check(h.ranks == [Heroes.SKILL_MAX, Heroes.SKILL_MAX, Heroes.SKILL_MAX], "%s phải ra trận với bậc đã nâng: %s" % [id, h.ranks])
		# bốn con quái trâu đứng sát, cho đánh 12 giây
		var foes := []
		var near: Dictionary = g.near_path(h.position)
		for k in 4:
			var e = g.spawn_enemy("orc", 0, near.path)
			e.d = near.d - 20.0 - k * 9.0
			e.max_hp = 1e5
			e.hp = 1e5
			e._place()
			foes.append(e)
		g.countdown = -2.0
		g.spawn_queue.append({"t": 1e9, "type": "goblin", "wave": 0, "path": 0})
		var hp0: float = foes.reduce(func(a, e): return a + e.hp, 0.0)
		var b: Dictionary = g.action_buttons()[1]
		g.press_action(b)
		if h.hdef.skills[0].aim > 0.0:
			_check(g.ability == "skill", "%s phải chờ chọn chỗ thả chiêu" % id)
			g.cast_ability("skill", foes[1].position)
			g.ability = ""
		_check(h.skill_cd > 0.0, "chiêu của %s phải vào hồi" % id)
		var seen := {}
		for e in foes:
			if e.stun_t > 0.0: seen.stun = true
			if e.slow_t > 0.0: seen.slow = true
		for k in 90:
			g.step(1.0 / 30.0)
		var burst: float = hp0 - foes.reduce(func(a, e): return a + e.hp, 0.0)
		h.hp = h.max_hp * 0.5
		var low: float = h.hp
		var reinf0: int = g.units.size()
		for k in 270:
			g.step(1.0 / 30.0)
			h.calm = 0.0
			if h.hp > low + 0.3: seen.heal = true
			low = h.hp
		var total: float = hp0 - foes.reduce(func(a, e): return a + e.hp, 0.0)
		_check(burst > 150.0, "chiêu %s quá yếu hoặc không trúng: %d" % [h.hdef.skills[0].name, burst])
		_check(not h.hdef.skills[0].has("stun") or seen.has("stun"), "%s phải làm choáng" % id)
		_check(id != "van" or (seen.has("slow") and seen.has("heal")), "Bạch Vân phải làm chậm và hồi máu")
		_check(id != "son" or seen.has("heal"), "Thạch Sơn phải hồi máu giữa trận")
		print("HERO %-7s 3 giây đầu=%d, 12 giây=%d máu còn=%d/%d" % [id, burst, total, h.hp, h.max_hp])
		_check(reinf0 == 2, "không được sinh thêm lính")
	g.save.heroes = ["phong", "nguyet"]
	g.save.ranks = {}
	g.new_game()
	print("HEROES ok")


## Ghi ra tệp tạm rồi đọc lại: bậc kỹ năng phải còn nguyên, tệp ghi quá số điểm thì trả lại hết.
func _saved_ranks(sv) -> void:
	var Save = load("res://scripts/save.gd")
	var old: String = Save.path
	Save.path = "user://thu_luu_%d.cfg" % OS.get_process_id()
	Save.enabled = true
	sv.store()
	var again = Save.new()
	_check(again.ranks == sv.ranks and again.points() == sv.points(), "mở lại game phải giữ bậc kỹ năng")
	var most: Dictionary = sv.stars
	sv.stars = {Levels.get_level(0).id: 1}
	sv.store()
	again = Save.new()
	_check(again.ranks.is_empty() and again.points() == 1, "tệp ghi quá số điểm thì trả lại hết điểm")
	sv.stars = most
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Save.path))
	Save.path = old
	Save.enabled = false


## Điểm kỹ năng: thắng màn mới có, nâng tốn đúng giá, đặt lại thì hoàn đủ, chơi lại màn cũ không được thêm.
func _hero_points() -> void:
	var g = game
	var sv = g.save
	var keep: Dictionary = sv.stars
	sv.stars = {}
	sv.ranks = {}
	_check(sv.points() == 0 and not sv.raise_skill("phong", 1), "chưa có sao thì không nâng được")
	_check(sv.add_stars(0, 2) == 2 and sv.points() == 2, "thắng 2 sao được 2 điểm")
	_check(sv.add_stars(0, 1) == 0 and sv.add_stars(0, 2) == 0 and sv.points() == 2, "chơi lại không hơn sao cũ thì không có điểm")
	_check(sv.add_stars(0, 3) == 1 and sv.points() == 3, "thêm sao thứ ba được 1 điểm")
	g.menus._look = "phong"
	g.menus._raise(1)
	_check(sv.ranks_of("phong") == [1, 1, 0] and sv.points() == 2, "bậc 1 tốn 1 điểm")
	g.menus._raise(1)
	_check(sv.ranks_of("phong") == [1, 2, 0] and sv.points() == 0, "bậc 2 tốn 2 điểm")
	g.menus._raise(0)
	_check(sv.ranks_of("phong") == [1, 2, 0], "hết điểm thì thôi")
	_check(not sv.can_raise("hac", 0), "tướng chưa mở khoá thì không nâng được")
	sv.heroes = ["phong", "nguyet"]
	g.new_game()
	_check(g.heroes[0].ranks == [1, 2, 0], "vào trận phải mang đúng bậc")
	g.heroes[0].gain_xp(1e6)
	_check(g.heroes[0].ranks == [1, 2, 0], "lên cấp trong trận không đổi bậc kỹ năng")
	sv.reset_skills("phong")
	_check(sv.points() == 3 and sv.ranks_of("phong") == [1, 0, 0], "đặt lại phải hoàn đủ điểm")
	for i in Levels.count():
		sv.stars[Levels.get_level(i).id] = 3
	while range(3).any(func(i): return sv.raise_skill("hac", i)):
		pass
	_check(sv.ranks_of("hac") == [5, 5, 5] and sv.points() == Levels.count() * 3 - Heroes.cost([5, 5, 5]), "nâng tối đa đúng giá")
	_saved_ranks(sv)
	for id in Heroes.ORDER:
		for s in Heroes.HEROES[id].skills:
			for key in s:
				_check(key == "show" or not s[key] is Array or s[key].size() == Heroes.SKILL_MAX, "%s.%s phải đủ %d bậc" % [s.id, key, Heroes.SKILL_MAX])
			for r in Heroes.SKILL_MAX:
				_check(not Heroes.info(s, r + 1).contains("%s"), "lời mô tả %s bậc %d" % [s.id, r + 1])
				_check(r == 0 or Heroes.info(s, r) != Heroes.info(s, r + 1), "%s bậc %d phải hơn bậc trước" % [s.id, r + 1])
	sv.stars = keep
	sv.ranks = {}
	g.menus.show_screen("play")
	g.new_game()
	print("POINTS ok")


## Địa hình riêng: nước dâng đổi ngả và làm chậm quái, núi lửa làm đau cả hai phe, Quỷ Lửa nổ khi gục.
func _terrain() -> void:
	var g = game
	g.new_game()
	if g.map.has("flood"):
		var q: Dictionary = g.map.flood
		var wet := 0
		for w in g.total_waves():
			g.new_game()
			g.wave = w
			g.start_wave()
			var turn: bool = q.waves.has(w + 1)
			_check(g.view.flood == turn, "đợt %d: mực nước sai" % (w + 1))
			if turn:
				wet += 1
				_check(g.spawn_queue.all(func(e): return e.path != q.lane), "đợt %d: ngả ngập vẫn có quái ra" % (w + 1))
		_check(wet == q.waves.size(), "đủ số đợt nước dâng")
		g.new_game()
		_check(not g.view.flood, "ván mới thì nước phải rút")
		var mid: Vector2 = g.map.ford[0].lerp(g.map.ford[1], 0.5)
		var run := {}
		for kind in ["orc", "drowned"]:
			for up in [false, true]:
				g.new_game()
				for h in g.heroes:
					h.position = Vector2(900, 60)
				g.view.flood = up
				g.countdown = -2.0
				g.spawn_queue.append({"t": 1e9, "type": "goblin", "wave": 0, "path": 0})
				var e = g.spawn_enemy(kind, 0, q.lane)
				e.spd = e.def.spd
				e.d = g.paths[q.lane].nearest(mid).d
				e._place()
				var d0: float = e.d
				for k in 15:
					g.step(1.0 / 30.0)
				run[kind + str(up)] = e.d - d0
		_check(run.orctrue < run.orcfalse * 0.7, "quái lội nước phải chậm lại: %s" % run)
		_check(run.drownedtrue > run.drownedfalse * 0.95, "Thuỷ Quỷ lội nước không được chậm: %s" % run)
		g.view.flood = false
		print("FLOOD ok %s" % run)
	if g.map.has("erupt"):
		var foe := false
		var ally := false
		var hot := false
		for r in 12:
			g.new_game()
			seed(r)
			g.countdown = -2.0
			g.spawn_queue.append({"t": 1e9, "type": "goblin", "wave": 0, "path": 0})
			for i in 40:
				var e = g.spawn_enemy("imp" if i % 4 == 0 else "orc", 0, i % g.paths.size())
				e.d = 120.0 + i * 15.0
				e.max_hp = 1e5
				e.hp = 1e5
				e.def = e.def.duplicate()
				e.def.spd = 0.0
				e._place()
			for h in g.heroes:
				h.rate = 1e9
			g.erupt_t = 0.0
			g.step(1.0 / 30.0)
			var stones: Array = g.projectiles.filter(func(p): return p.k == "lava")
			_check(stones.size() == g.map.erupt.n, "núi lửa phải ném đủ đá")
			g.heroes[0].position = stones[0].to
			g.heroes[0].home = stones[0].to
			var hp: float = g.heroes[0].hp
			for k in 45:
				g.step(1.0 / 30.0)
			_check(g.enemies.all(func(e): return e.hp > 99000.0) , "đang báo trước")
			for k in 105:
				g.step(1.0 / 30.0)
				if g.heroes[0].hp < hp - 10.0: ally = true
			for e in g.enemies:
				if e.hp < e.max_hp - 60.0:
					if e.def.get("fireproof", false): hot = true
					else: foe = true
		_check(foe, "đá núi lửa phải làm đau quái")
		_check(ally, "đá núi lửa phải làm đau tướng đứng trong vòng")
		_check(not hot, "Quỷ Lửa không sợ lửa")
		print("ERUPT ok")
	g.new_game()
	var h = g.heroes[0]
	var e = g.spawn_enemy("imp", 0)
	e.position = h.position
	var before: float = h.hp
	e.hurt(1e6, "true")
	_check(e.dead and h.hp < before, "Quỷ Lửa gục phải nổ làm bỏng tướng")
	g.new_game()


## Mỗi nhánh đứng một mình bắn cho tới khi có tác dụng.
func _branches() -> void:
	var g = game
	# ô đầu tiên mà trước và sau nó còn nhiều đường, để quái không kịp ra khỏi cổng
	var si := 3
	for i in range(g.slots.size() - 1, -1, -1):
		var q: Dictionary = g.near_path(g.slots[i].p)
		if q.dist < 70.0 and q.d > 150.0 and g.paths[q.path].total - q.d > 420.0:
			si = i
	for k in ["archer", "mage", "artillery", "barracks"].filter(func(x): return g.map.towers.has(x)):
		for b in 2:
			g.new_game()
			g.gold = 99999
			for h in g.heroes:
				h.dead = true
				h.respawn = 1e9
			g.build(g.slots[si], k)
			var tw = g.slots[si].tower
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
