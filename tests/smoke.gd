extends SceneTree
## Chạy thử tự động (không cần mở editor):
##   godot --headless --path . --script res://tests/smoke.gd -- 9      (số thứ tự màn, từ 0 đến 39)
## Bấm qua đúng các nút như người chơi, chơi hết bản đồ, thử thua, thử mọi nhánh nâng cấp và mọi màn hình.

const Data = preload("res://scripts/data.gd")
const Heroes = preload("res://scripts/heroes.gd")
const Levels = preload("res://scripts/levels.gd")
const Arts = preload("res://scripts/arts.gd")
const TrailMap = preload("res://scripts/trail_map.gd")

var game
var frame := 0
var lv := 0
var fails := 0
var errors := preload("res://tests/error_count.gd").new()


func _initialize() -> void:
	OS.add_logger(errors)
	load("res://scripts/save.gd").enabled = false
	load("res://scripts/lang.gd").machine = "vi"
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
		# lỗi ngay lúc dựng thì game không bao giờ sẵn sàng: báo hỏng luôn, đừng treo
		if frame == 0 and Time.get_ticks_msec() > (10000 if errors.n > 0 else 60000):
			print("HỎNG: game không dựng xong, có %d lỗi" % errors.n)
			quit(1)
			return true
		return false
	frame += 1
	match frame:
		3:
			_check(game.screen == "menu", "mở game phải vào menu")
			game.go_screen("levels")
		5:
			game.go_screen("heroes")
			game.menus._toggle_hero("nguyet")
			game.menus._toggle_hero("hac")
			_check(game.save.heroes == ["phong", "nguyet"], "tướng chưa mở khoá thì không chọn được")
		6:
			game.start_level(lv)
		10:
			_check(game.screen == "play" and game.level == lv, "vào đúng bản đồ")
			_check(game.hud.preview == null and not game.wave_buttons().is_empty(), "chưa rê vào nút gọi đợt thì bảng xem trước không được hiện, kẻo che ô xây")
			_menus_fit()
			_full_run()
		12:
			_lose_run()
		14:
			_branches()
			_kits()
			_wits()
			_spells()
			_boons()
			_traps()
			_arts()
			_wilds()
			_drums()
			_venom()
			_hero_faint()
			_hero_orders()
			_hero_points()
			_tower_page()
			_hero_skills()
			_terrain()
			_aims()
			_modes()
			_odd()
			_storm()
			_new_foes()
			_rages()
			_guide()
			_sources()
			_feats()
			_old_saves()
			_trails()
			_intros()
		16:
			var vols := [game.save.sfx_vol, game.save.music_vol]
			game.click(game.spot(Data.BTN_SOUND))
			_check(game.save.mute and AudioServer.is_bus_mute(0), "nút loa phải tắt hết âm thanh")
			game.click(game.spot(Data.BTN_SOUND))
			_check(not game.save.mute and not AudioServer.is_bus_mute(0) and vols == [game.save.sfx_vol, game.save.music_vol], "bấm lại thì có tiếng, âm lượng giữ nguyên")
			game.toggle_pause()
			_check(game.paused, "tạm dừng")
		18:
			game.menus._settings()
			_check(game.menus.page == "settings" and game.menus.back() and game.menus.page == "pause" and game.paused, "Esc trong cài đặt phải về bảng tạm dừng, không chơi tiếp")
			game.menus.show_screen("privacy")
			_check(game.menus.back() and game.menus.page == "settings" and game.menus.back() and game.menus.page == "pause" and game.paused, "Esc trong Quyền riêng tư phải lùi về cài đặt rồi về bảng tạm dừng")
			game.wave = 1
			_check(not game.menus.back(), "ở bảng tạm dừng thì Esc là chơi tiếp")
		20:
			game.toggle_pause()
			_check(not game.paused, "chơi tiếp")
			game.lost_focus()
			_check(game.paused and game.menus.page == "pause", "chuyển cửa sổ thì phải tự tạm dừng")
			game.lost_focus()
			_check(game.paused, "đang tạm dừng mà chuyển cửa sổ thì vẫn tạm dừng")
			game.toggle_pause()
		22:
			game.menus.show_end(true, 3)
		24:
			game.menus.show_end(false, 0)
		26:
			game.go_screen("foes")
			for k in Data.ENEMIES:
				game.save.seen[k] = true
				game.menus._foe = k
				game.menus._foes()
				_check(game.menus._foe == k, "sổ tay phải mở được trang %s" % k)
		28:
			_check(game.menus.back() and game.screen == "menu", "Esc ở sổ tay phải về menu")
		29:
			for name in game.menus.TABS:
				game.go_screen(name[0])
				_check(game.menus.page == name[0] and game.screen == name[0], "tab %s phải mở được" % name[1])
			_check(game.menus.back() and game.screen == "menu", "Esc ở tab cài đặt phải về trang chính")
			_check(game.save.battle_level() == lv, "rời trận đang đánh thì ván phải được giữ")
			game.save.drop_battle()   # thắng thật thì ván đã được bỏ rồi, ở đây chỉ hiện bảng thắng
			game.menus.show_end(true, 3)
			var next: Array = game.menus._box.find_children("*", "Button", true, false).filter(func(b): return not _dying(b))
			_check(next.size() == 1, "thắng thì chỉ có một nút, đang có %s" % [next.map(func(b): return b.text)])
			if lv + 1 < Levels.count():
				next[0].pressed.emit()
				_check(game.menus.page == "heroes" and _buttons("Đi tiếp").size() == 1, "thắng xong phải ghé trang nâng cấp, ở đó có nút đi tiếp")
				game.go_screen("towers")
				next = _buttons("Đi tiếp")
				_check(next.size() == 1, "sang trang Trụ vẫn phải đi tiếp được")
			var fresh: bool = lv + 1 < Levels.count() and not game.save.been_to(Levels.get_level(lv + 1).region)
			next[0].pressed.emit()
			_check((game.menus.page == "intro") == fresh, "sang vùng mới thì hiện lời mở đầu, cùng vùng thì không")
			if fresh:
				_buttons("Đi tiếp")[0].pressed.emit()
			if lv + 1 < Levels.count():
				_check(game.menus.page == "kit" and _buttons("Vào trận").size() == 1, "trước khi vào màn kế phải được chọn nhà")
				_buttons("Vào trận")[0].pressed.emit()
		40:
			_check(game.level == lv + 1 and game.screen == "play" if lv + 1 < Levels.count() else game.screen == "menu", "chọn nhà xong phải vào đúng màn kế tiếp")
			print("HUD_DRAWS=", game.hud.draw_count)
			_check(errors.n == 0, "có %d lỗi script" % errors.n)
			print("SMOKE_DONE map=%d fails=%d" % [lv, fails])
			quit(1 if fails > 0 else 0)
			return true
	return false


## Các nút đang hiện có chữ `text`.
func _buttons(text: String) -> Array:
	return game.menus._box.find_children("*", "Button", true, false).filter(func(b): return b.text == text and not _dying(b))


func _dying(n: Node) -> bool:
	while n != null and n != game.menus:
		if n.is_queued_for_deletion():
			return true
		n = n.get_parent()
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
		var ring: Array = g.menu_buttons()
		_check(ring.size() == g.map.towers.size(), "vòng nút xây phải đủ %d loại nhà" % g.map.towers.size())
		for a in ring:
			for b in ring:
				_check(a.icon == b.icon or a.p.distance_to(b.p) > 52.0, "nút %s và %s ở ô %d đè nhau" % [a.icon, b.icon, i])
		for b in g.menu_buttons():
			_check(Rect2(24, 24, Data.W - 48, Data.H - 48).has_point(b.p), "nút ô %d lọt ra ngoài màn hình %s" % [i, b.p])
			for q in [Data.BTN_SOUND, Data.BTN_SPEED, Data.BTN_PAUSE]:
				_check(b.p.distance_to(g.spot(q)) > 44.0, "nút ô %d đè nút góc phải" % i)
	g.menu = {}


func _full_run() -> void:
	var g = game
	# tướng chỉ lên cấp ở ngoài trận: cho nâng bằng mỗi màn đã qua một điểm, chưa tới nửa số người chơi thường có
	g.save.ranks = Heroes.spread(g.save.heroes, lv)
	g.new_game()
	seed(1)   # ván nào cũng như nhau, kẻo lâu lâu xui một lần lại báo hỏng oan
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
		for a in Arts.of(s.tower.kind):
			for r in Arts.MAX:
				g.menu = {"kind": "tower", "tw": s.tower, "p": s.p}
				_press("art_" + a.id)
		_check(s.tower.arts == [Arts.MAX, Arts.MAX, Arts.MAX], "nút mua chiêu ô %d" % i)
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
	g.save.ranks = {}
	_check(g.win, "đầy đủ tháp mạnh nhất phải thắng")
	_check(g.stats.kills > 0 and g.stats.lost.dmg == 0.0 and g.stats.total() > 0.0, "cả ván phải biết rõ nguồn sát thương, còn %d không rõ" % g.stats.lost.dmg)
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


## Tướng chỉ đứng và đi trên đường; chỉ con nào thì đuổi đánh con đó; tự ra chiêu khi quái tụ đông.
func _hero_orders() -> void:
	var g = game
	var off := func(p: Vector2) -> float: return g.near_path(p).dist
	for id in ["phong", "nguyet"]:
		g.save.heroes = ["phong", "nguyet"]
		g.new_game()
		g.countdown = -2.0
		g.spawn_queue.append({"t": 1e9, "type": "goblin", "wave": 0, "path": 0})
		var h = g.heroes[0 if id == "phong" else 1]
		g.heroes[1 if id == "phong" else 0].respawn = 1e9
		g.heroes[1 if id == "phong" else 0].dead = true
		_check(off.call(h.position) < 17.0, "%s phải ra trận trên đường" % id)
		for i in g.paths.size():   # bấm ra bãi cỏ cạnh từng ngả
			var w = g.paths[i]
			var spot: Vector2 = w.pos_at(w.total * 0.5) + w.dir_at(w.total * 0.5).orthogonal() * 60.0
			h.order_move(spot)
			var far := 0.0
			for k in 900:
				g.step(1.0 / 30.0)
				far = maxf(far, off.call(h.position))
				if not h.moving:
					break
			_check(not h.moving and h.position.distance_to(h.home) < 2.0, "%s không tới được ngả %d" % [id, i])
			_check(far < 26.0, "%s đi ra ngoài đường %d" % [id, far])
		# hai con quái: chỉ con ở xa thì phải đánh con đó trước
		var near: Dictionary = g.near_path(h.position)
		var foes := []
		for k in 2:
			var e = g.spawn_enemy("orc", 0, near.path)
			e.d = near.d - 30.0 - k * (60.0 if id == "phong" else 200.0)
			e.max_hp = 1e4
			e.hp = 1e4
			e.spd = 0.0
			e._place()
			foes.append(e)
		h.skill_cd = 1e9
		g.hero_sel = h
		g.click(g.scr(foes[1].position, foes[1].up()))
		_check(h.focus == foes[1] and g.hero_sel == null, "%s: bấm vào quái phải hiểu là chỉ định con đó" % id)
		for k in 150:
			h.hp = h.max_hp
			g.step(1.0 / 30.0)
		_check(foes[1].hp < 1e4 - 20.0 and foes[0].hp > foes[1].hp, "%s phải ưu tiên con được chỉ: %d, %d" % [id, foes[0].hp, foes[1].hp])
		foes[1].hurt(1e6, "true")
		var left: float = foes[0].hp
		for k in 200:
			h.hp = h.max_hp
			g.step(1.0 / 30.0)
		_check(h.focus == null and (id == "phong" or foes[0].hp < left), "%s: con được chỉ gục rồi thì đánh con khác" % id)
		if id == "phong":
			var fly = g.spawn_enemy("bat", 0)
			fly.d = 200.0
			_check(not h.order_focus(fly) and h.focus == null, "đánh gần thì không đuổi được quái bay")
			fly.dead = true
		# đông quái thì tự ra chiêu, lẻ một con thường thì để dành
		h.order_move(foes[0].position)
		foes[0].hp = 1e4
		for k in 300:
			h.hp = h.max_hp
			g.step(1.0 / 30.0)
		h.skill_cd = 0.0
		for k in 240:
			h.hp = h.max_hp   # bị vây lâu, đừng để ngất giữa bài
			g.step(1.0 / 30.0)
		_check(h.skill_cd <= 0.0, "%s: một con lẻ thì đừng phí chiêu" % id)
		for k in 4:
			var e = g.spawn_enemy("orc", 0, near.path)
			e.d = foes[0].d - 6.0 * k
			e.max_hp = 1e4
			e.hp = 1e4
			e.spd = 0.0
			e._place()
		for k in 60:
			g.step(1.0 / 30.0)
		_check(h.skill_cd > 0.0, "%s: quái tụ đông thì phải tự ra chiêu" % id)
	g.new_game()
	print("ORDERS ok")


## Từng tướng: cấp theo bậc đã nâng, nâng chiêu qua đúng nút trên bảng, chiêu nào cũng phải có tác dụng.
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
		_check(h.level == Heroes.MAX_LEVEL and g.heroes[1].level == 1, "%s nâng hết thì phải ở cấp tối đa" % id)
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
		h.cast(foes[1].position if h.hdef.skills[0].aim > 0.0 else h.position)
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
	_check(again.ranks == sv.ranks and again.spells == sv.spells and again.points() == sv.points(), "mở lại game phải giữ bậc đã nâng")
	var most: Dictionary = sv.stars
	sv.stars = {Levels.get_level(0).id: 1}
	sv.store()
	again = Save.new()
	_check(again.ranks.is_empty() and again.spells.is_empty() and again.points() == 1, "tệp ghi quá số điểm thì trả lại hết điểm")
	sv.stars = most
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Save.path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Save.path + ".truoc"))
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
	_check(g.heroes[0].level == 3 and Heroes.stats("phong", [1, 2, 0]).hp > Heroes.stats("phong", [1, 1, 0]).hp, "nâng một bậc thì lên một cấp, thêm máu")
	var e = g.spawn_enemy("orc", 0)
	e.d = 100.0
	var tough: float = g.heroes[0].max_hp
	g.heroes[0].strike(e, 1e6, "true")
	_check(e.dead and g.heroes[0].level == 3 and g.heroes[0].max_hp == tough, "trong trận thì không được lên cấp")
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


## Trang Trụ và trang Tướng: số trên bảng khớp với trong trận. Trụ không nâng ở ngoài trận.
func _tower_page() -> void:
	var g = game
	var sv = g.save
	var keep: Dictionary = sv.stars
	sv.stars = {}
	sv.ranks = {}
	_check(not sv.tower_open("artillery") and sv.tower_open("archer"), "mới chơi thì chưa có Máy Bắn Đá")
	g.menus._tower = "artillery"
	g.menus.show_screen("towers")
	for i in Levels.count():
		sv.stars[Levels.get_level(i).id] = 3
	for k in Data.TOWERS:
		g.menus._tower = k
		g.menus.show_screen("towers")
		_check(_buttons("Nâng (1 điểm)").is_empty() and _buttons("Đặt lại").is_empty(), "trang Trụ không được có nút nâng")
		var now := _built(k)
		_check(now.paid == Data.TOWERS[k].cost[0] and now.sell <= now.paid, "%s xây đúng giá, bán không được lời" % k)
		var rows: Array = g.menus._tower_rows(k)
		_check(rows.all(func(q): return q.size() == 6), "bảng chỉ số %s phải đủ cột" % k)
		_check(rows.slice(1, -1).all(func(q): return q.slice(1).all(func(x): return not x.ends_with(".0"))), "bảng chỉ số %s không được có số lẻ thừa: %s" % [k, rows])
		var line: int = 3 if k == "drum" else 2
		_check(rows[1][1] == str(now.paid) and rows[line][1] == now.shown, "bảng chỉ số %s phải khớp trong trận" % k)
	for id in Heroes.ORDER:
		g.menus._look = id
		g.menus._heroes()
		var h: Dictionary = Heroes.stats(id, sv.ranks_of(id))
		sv.heroes = [id, "phong" if id != "phong" else "nguyet"]
		g.new_game()
		_check(is_equal_approx(g.heroes[0].max_hp, h.hp) and is_equal_approx(g.heroes[0].armor, h.armor), "bảng chỉ số %s phải khớp trong trận" % id)
	sv.heroes = ["phong", "nguyet"]
	sv.stars = keep
	sv.ranks = {}
	g.menus.show_screen("play")
	g.new_game()
	print("TOWER_PAGE ok")


## Xây một trụ rồi ghi lại giá, sát thương trung bình thấp nhất, tầm và máu lính.
func _built(k: String) -> Dictionary:
	var g = game
	g.new_game()
	g.gold = 5000
	var allow: Array = g.map.towers
	g.map.towers = [k]   # màn cấm loại trụ này thì vẫn thử được
	g.build(g.slots[0], k)
	g.map.towers = allow
	var tw = g.slots[0].tower
	seed(7)
	var venom: bool = k == "poison" or k == "mirror"
	var out := {"paid": 5000 - g.gold, "sell": g.sell_value(tw), "roll": tw.venom() if venom else tw.roll(),
		"shown": str(roundi(tw.venom())) if k == "poison" else "%d-%d" % tw.shown_dmg(), "reach": tw.stat("range"), "hp": 0.0}
	if k == "barracks":
		out.hp = tw.soldiers[0].max_hp
	return out


## Tháp bắn đúng con theo kiểu ưu tiên đang chọn; nút đổi kiểu không đóng vòng nút.
func _aims() -> void:
	var g = game
	g.new_game()
	g.gold = 99999
	g.countdown = -2.0
	var tw = null
	for s in g.slots:
		var q: Dictionary = g.near_path(s.p)
		if q.dist < 70.0 and q.d > 150.0 and g.paths[q.path].total - q.d > 200.0:
			g.build(s, "archer")
			tw = s.tower
			break
	var at: Dictionary = g.near_path(tw.position)
	var foes := {}
	for q in [["orc", 30.0], ["ogre", 10.0], ["bat", -10.0], ["goblin", -25.0]]:
		var e = g.spawn_enemy(q[0], 0, at.path)
		e.d = at.d + q[1]
		e.off = 0.0
		e._place()
		foes[q[0]] = e
	foes.goblin.hp = 5.0
	for want in ["orc", "ogre", "goblin", "bat"]:
		_check(tw.targets(1) == [foes[want]] and tw.targets(4)[0] == foes[want] and tw.targets(4).size() == 4, "tháp ưu tiên %s phải bắn %s" % [tw.AIMS[tw.aim][1], want])
		g.menu = {"kind": "tower", "tw": tw, "p": tw.position}
		_check(_press("aim") and not g.menu.is_empty(), "bấm nút ưu tiên thì vòng nút vẫn mở")
	_check(tw.aim == 0, "hết vòng thì quay lại kiểu đầu")
	g.menu = {}
	tw.kind = "artillery"
	tw.def = Data.TOWERS.artillery
	tw.aim = 2
	_check(tw.next_aim() == 0, "máy bắn đá không có kiểu quái bay")
	print("AIMS ok")


## Mức Khó và Vô tận: chỉ mở khi đã thắng, đổi đúng máu và vàng, không đụng vào dữ liệu gốc của màn.
func _modes() -> void:
	var g = game
	var m: Dictionary = Levels.get_level(lv)
	var waves: int = m.waves.size()
	var kept: Dictionary = g.save.stars.duplicate()
	g.save.stars.erase(m.id)
	g.mode = "hard"
	g.go_screen("heroes")
	_check(g.menus.mode_for(lv) == "", "chưa thắng màn thì không được chơi mức Khó")
	g.save.stars = kept
	g.save.stars[m.id] = 3
	var hp := {}
	for q in ["", "hard"]:
		g.mode = q
		g.new_game()
		hp[q] = [g.spawn_enemy("orc", 0).max_hp, g.gold]
	_check(absf(hp.hard[0] - hp[""][0] * g.HARD_HP * g.Waves.HARD.get(m.id, 1.0)) <= 1.5 and hp.hard[0] > hp[""][0] and hp.hard[1] < hp[""][1], "mức Khó phải khó hơn: %s" % hp)
	_check(not g.save.hard_won(lv), "chưa thắng mức Khó")
	_elites(waves)
	g.countdown = -3.0
	g.spawn_queue.clear()
	for e in g.enemies:
		e.dead = true
	g.step(1.0 / 30.0)
	_check(g.win and g.save.hard_won(lv), "thắng mức Khó phải được ghi lại")
	g.menus.show_end(true, 3)

	_early()
	g.mode = "endless"
	g.new_game()
	var last := 0.0
	for i in waves + 27:
		_check(g.can_call_wave() or g.countdown == -2.0, "vô tận thì đợt %d vẫn phải gọi được" % (i + 1))
		g.start_wave()
		_check(not g.spawn_queue.is_empty() and g.spawn_queue.size() <= 200, "đợt %d có %d con" % [i + 1, g.spawn_queue.size()])
		g.spawn_queue.clear()
		var e = g.spawn_enemy("goblin", g.wave - 1)
		_check(e.max_hp >= last, "đợt sau quái không được yếu hơn đợt trước")
		last = e.max_hp
		e.dead = true
		g.countdown = 0.5
		g.Waves.summary(g.map, g.wave)
		g.wave_buttons()
	g.step(1.0 / 30.0)
	_check(not g.win and g.save.best_of(lv) == waves + 27, "vô tận: không có thắng, kỷ lục phải là %d (đang %d)" % [waves + 27, g.save.best_of(lv)])
	_check(Levels.get_level(lv).waves.size() == waves, "vô tận không được sửa dữ liệu gốc của màn")
	g.menus.show_end(false, 0)
	_blessings()
	g.save.best = {}
	g.save.hard = {}
	g.mode = ""
	g.go_screen("play")
	g.new_game()
	_check(g.total_waves() == waves, "chơi thường lại đủ số đợt")
	_bonds()
	_retry()
	g.new_game()
	print("MODES ok")


## Ăn ý của các nhà: đúng cặp mới có, đúng số, không dính liền nhau, nổ độc không nổ dây chuyền.
func _bonds() -> void:
	var g = game
	var Bond = g.Bond
	g.save.deeds = {}
	var hit := func(e, dmg: float, cause: String) -> float:
		var was: float = e.hp
		e.hurt(dmg, "true", 0.0, {"cause": cause, "by": "sky"})
		return was - e.hp
	var fresh := func(d := 200.0):
		var e = g.spawn_enemy("orc", 0)
		e.max_hp = 1e6
		e.hp = 1e6
		e.d = d
		e.off = 0.0
		e._place()
		return e
	for q in [["shock", "wet_t"], ["ice", "wet_t"], ["blast", "chill_t"]]:
		g.new_game()
		var e = fresh.call()
		var id: String = {"shock": "shock", "ice": "freeze", "blast": "shatter"}[q[0]]
		_check(is_equal_approx(hit.call(e, 100.0, q[0]), 100.0) and e.stun_t <= 0.0, "%s: chưa ướt, chưa dính băng thì đánh như thường" % id)
		e.chill_t = 0.0
		e.set(q[1], 3.0)
		_check(absf(hit.call(e, 100.0, q[0]) - 100.0 * Bond.LIST[id].k) < 0.2 and is_equal_approx(maxf(e.stun_t, 0.0), Bond.LIST[id].stun), "%s phải có tác dụng" % id)
		e.set(q[1], 3.0)
		_check(is_equal_approx(hit.call(e, 100.0, q[0]), 100.0), "%s không được dính liền hai lần" % id)
		_check(not g.notice.is_empty() and g.save.deeds.size() > 0, "%s: lần đầu phải kể cho người chơi" % id)
		var boss = fresh.call()
		boss.boss = true
		boss.set(q[1], 3.0)
		hit.call(boss, 1.0, q[0])
		_check(boss.stun_t <= Bond.LIST[id].stun * 0.25 + 0.001, "%s: trùm chỉ khựng một phần tư" % id)
	var e = fresh.call()
	hit.call(e, 1.0, "ice")
	_check(e.chill_t > 0.0, "trúng băng thì dính băng")
	# nổ độc: đốt trước hay độc trước đều nổ
	for first in ["burn", "poison"]:
		g.new_game()
		var all := range(7).map(func(i): return fresh.call(300.0 + i * 4.0))
		var far = fresh.call(600.0)
		for x in all:
			x.poison(10.0, 5.0, null, 0, g.stats.of("sky"))
			x.bond_t = 0.0
		if first == "burn":
			all[0].burn(5.0, 3.0, "sky")
		else:
			all[0].poison_t = 0.0
			all[0].burn(5.0, 3.0, "sky")
			_check(all.all(func(x): return x.hp == 1e6), "chưa trúng độc thì đốt không nổ")
			all[0].poison(10.0, 5.0, null, 0, g.stats.of("sky"))
		var sore: Array = all.filter(func(x): return x.hp < 1e6)
		_check(sore.size() == 1 + Bond.LIST.toxic.n and all[0].hp < 1e6 and far.hp == 1e6, "nổ độc phải trúng chính nó và %d con gần: %d" % [Bond.LIST.toxic.n, sore.size()])
		_check(sore.all(func(x): return x == all[0] or 1e6 - x.hp < 1e6 - all[0].hp), "con bị lây đau ít hơn")
		var hp: Array = all.map(func(x): return x.hp)
		for x in sore:
			x.burn(5.0, 3.0, "sky")
		_check(all.map(func(x): return x.hp) == hp, "con vừa bị lây không nổ tiếp ngay")
	_check(g.save.deeds.size() == Bond.LIST.size() and g.Feats.progress(g.save, g.Feats.LIST.filter(func(q): return q[0] == "bonds")[0]) == [4, 4], "đủ bốn kiểu ăn ý: %s" % g.save.deeds)
	_check(g.stats.lost.dmg == 0.0, "ăn ý phải biết rõ nguồn sát thương")
	# danh sách khớp với dữ liệu trụ
	for id in Bond.LIST:
		for q in Bond.LIST[id].a + Bond.LIST[id].b:
			_check(Data.TOWERS.has(q[0]) and q[1] in [-1, 0, 1], "ăn ý %s ghi sai nhà %s" % [id, q])
	_check(Bond.among(["wheel", "mage"]) == ["shock", "freeze"] and Bond.among(["archer", "poison"]).is_empty() and Bond.of("barracks").is_empty() and Bond.of("mage").size() == 3, "bộ nhà ghép được những ăn ý nào")
	# bắn thật: Tháp Sấm bắn con đang ướt, Tháp Băng rồi Máy Bắn Đá
	g.new_game()
	g.save.deeds = {}
	g.gold = 99999
	g.map.towers = Data.TOWERS.keys()
	g.build(g.slots[0], "mage")
	var tw = g.slots[0].tower
	for b in [-1, -1, 1]:
		g.upgrade(tw, b)
	var foe = fresh.call()
	foe.soak(0.1, 3.0)
	g._lightning(tw, foe)
	_check(g.save.deeds.has("an_y_shock"), "Tháp Sấm đánh con đang ướt phải giật nước")
	foe.bond_t = 0.0
	foe.chill_t = 2.0
	g.explode(foe.position, {"k": "shell", "R": 50.0, "dmg": 10.0, "dtype": "phys", "by": "lava"})
	_check(g.save.deeds.has("an_y_shatter"), "đá nổ trúng con dính băng phải vỡ băng")
	g.save.deeds = {}
	print("BONDS ok")


## Thua rồi đánh lại từ giữa trận: đúng đợt, đúng tiền, mạng, trụ; thắng tối đa hai sao; chỉ kiểu chơi thường mới có.
func _retry() -> void:
	var g = game
	g.new_game()
	var most: int = g.map.lives
	var die := func():
		g.lives = 1
		g.on_enemy_escaped(g.spawn_enemy("goblin", 0))
	var next := func():
		g.start_wave()
		g.spawn_queue.clear()
		g.countdown = 1.0
	die.call()
	_check(g.over and not g.can_retry(), "thua ngay từ đợt đầu thì đánh lại cả màn")
	g.retry_wave()
	_check(g.over, "không có gì để quay lại thì thôi")
	g.new_game()
	g.gold = 5000
	g.build(g.slots[0], g.map.towers[0])
	for i in 3:
		next.call()
	g.lives = ceili(most / 2.0)
	g.gold = 777
	next.call()   # đợt 4, còn vừa đúng nửa số mạng
	g.lives = 1
	g.gold = 5
	g.sell(g.slots[0].tower)
	next.call()
	_check(not g.can_retry(), "chưa thua thì chưa được quay lại")
	die.call()
	_check(g.can_retry(), "thua thì được đánh lại")
	g.menus.show_end(false, 0)
	for again in 2:
		g.retry_wave()
		_check(not g.over and g.wave == 3 and g.gold == 777 and g.lives == ceili(most / 2.0) and g.slots[0].tower != null and g.enemies.is_empty(), "phải về đúng lúc sắp vào đợt 4: đợt %d vàng %d mạng %d" % [g.wave, g.gold, g.lives])
		_check(g.countdown == float(g.map.gap) and g.menus.page == "play" and not g.save.battle.is_empty(), "được nghỉ trọn một lượt để xây lại")
		g.gold = 1
		die.call()
	g.retry_wave()
	var kept: Dictionary = g.Keep.pack(g)
	g.new_game()
	_check(not g.retried and g._back.is_empty(), "ván mới thì xóa dấu đánh lại")
	g.Keep.unpack(g, kept)
	_check(g.retried, "thoát ra vào lại vẫn nhớ là đã đánh lại")
	g.lives = most
	g.save.clean = {}
	g.wave = g.total_waves()
	g.countdown = -3.0
	g.step(1.0 / 30.0)
	_check(g.win and g.stars() == g.RETRY_STARS and g.save.clean.is_empty(), "đánh lại mà thắng thì tối đa 2 sao, không tính là không mất mạng")
	g.menus.show_end(true, g.stars())
	for q in ["hard", "endless"]:
		g.mode = q
		g.new_game()
		for i in 4:
			next.call()
		die.call()
		_check(not g.can_retry(), "%s thì không được đánh lại giữa trận" % q)
	g.mode = ""
	print("RETRY ok")


## Hái lộc ở Vô tận: đúng lúc mới bày, chọn xong mới đánh tiếp, lộc nào cũng có tác dụng thật, hái đủ thì thôi. Kiểu chơi khác không có.
func _blessings() -> void:
	var g = game
	var Luck = g.Luck
	g.mode = "endless"
	g.new_game()
	_check(g.luck.is_empty() and g.lucky.is_empty(), "ván mới chưa có lộc")
	for i in 6:
		g.start_wave()
		g.spawn_queue.clear()
		if i < 5:
			g.countdown = 20.0
			var e = g.spawn_enemy("goblin", 0)
			g.step(1.0 / 30.0)
			_check(g.luck.is_empty(), "đợt %d còn quái trên sân thì chưa bày lộc" % (i + 1))
			e.dead = true
	g.spawn_enemy("goblin", 0)
	g.countdown = -2.0
	g._deal_luck()
	_check(g.luck.size() == 3 and g.luck[0] != g.luck[1] and g.luck[1] != g.luck[2] and g.luck[0] != g.luck[2], "sang đợt 6 phải bày ba lộc khác nhau: %s" % [g.luck])
	g._offer_luck()
	_check(g.paused and g.menus.page == "luck", "bày lộc thì trận phải dừng")
	g.toggle_pause()
	_check(g.paused and g.menus.back() and g.menus.page == "luck", "chưa chọn thì không bỏ qua được")
	var offer: Array = g.luck
	var kept: Dictionary = g.Keep.pack(g)
	g.new_game()
	g.Keep.unpack(g, kept)
	_check(g.luck == offer, "mở lại ván phải đúng ba lộc đó")
	g.take_luck("khong co")
	_check(g.luck == offer, "không chọn được lộc không bày ra")
	g.take_luck(offer[0])
	_check(not g.paused and g.menus.page == "play" and g.luck.is_empty() and Luck.taken(g.lucky) == 1, "chọn xong thì đánh tiếp")
	g._deal_luck()
	_check(g.luck.is_empty(), "năm đợt chỉ được một lộc")
	g.new_game()
	g.gold = 99999
	g.build(g.slots[0], "archer")
	var tw = g.slots[0].tower
	var h = g.heroes[0]
	var foe = g.spawn_enemy("goblin", 0)
	var boss = g.spawn_enemy("chief", 0)
	boss.max_hp = 1e6
	var now := func(): return {"might": g.might_at(tw.position), "haste": 1.0 / tw.pace(), "far": tw.range_r(), "slow": -foe.speed(), "hero": h.max_hp * h._luck(), "lives": g.lives, "gold": g.gold}
	for id in Luck.LIST:
		var was: Dictionary = now.call()
		for i in 3:
			g.luck = [id]
			g.take_luck(id)
		var got: Dictionary = now.call()
		if was.has(id):
			_check(got[id] > was[id], "%s phải có tác dụng: %s → %s" % [id, was[id], got[id]])
			for k in was:
				_check(k == id or is_equal_approx(got[k], was[k]), "%s không được đụng tới %s" % [id, k])
	_check(is_equal_approx(h.hp, h.max_hp) and is_equal_approx(h.max_hp, g.Heroes.stats(h.hid, h.ranks).hp * 1.6), "ba Lộc tướng khỏe thì tướng thêm 60%% máu: %s" % h.max_hp)
	boss.hp = 1e6
	boss.hurt(100.0, "true")
	_check(is_equal_approx(1e6 - boss.hp, 160.0), "ba Lộc trị trùm thì trùm đau thêm 60%%: %s" % (1e6 - boss.hp))
	g.cd["meteor"] = 10.0
	h.skill_cd = 10.0
	h.update(1.0)
	_check(is_equal_approx(h.skill_cd, 8.55), "Lộc thư thái: chiêu tướng hồi nhanh hơn: %s" % h.skill_cd)
	var purse: int = g.gold
	foe.gold = 1000
	foe.hurt(1e9, "true")
	_check(g.gold - purse >= 1300 and g.gold - purse <= 1301, "Lộc làm ăn: con 1000 vàng phải được 1300: %d" % (g.gold - purse))
	_check(Luck.deal(g.lucky).all(func(k): return Luck.LIST[k].most == 0) and Luck.deal(g.lucky).size() == 2, "hái đủ rồi thì chỉ còn vàng và mạng")
	g.mode = "hard"
	g.new_game()
	_check(g.lucky.is_empty(), "ván mới thì hết lộc")
	g.wave = 6
	g.countdown = 9.0
	g.step(1.0 / 30.0)
	_check(g.luck.is_empty(), "chỉ Vô tận mới có lộc")
	# quái lọt vào thành: nhớ con nào, chỉ nhà khắc được nó
	for k in ["goblin", "bat", "bat"]:
		g.on_enemy_escaped(g.spawn_enemy(k, 0))
	_check(g.stats.worst() == "bat" and g.stats.leaks.bat == 2 * Data.ENEMIES.bat.life, "con lọt nhiều nhất phải là dơi: %s" % g.stats.leaks)
	_check(Levels.answer("bat", ["archer", "kite", "mage"], ["archer"]) == [["kite"], false] and Levels.answer("bat", ["archer", "mage"], ["archer"]) == [["archer"], true], "nhà khắc dơi")
	g.menus.show_end(false, 0)
	var Dare = g.Dare
	Dare.clock = "2026-03-02"
	_check(Dare.streak({}) == 0 and Dare.streak({"2026-03-01": true, "2026-02-28": true, "2026-02-26": true}) == 2 and Dare.streak({"2026-03-02": true, "2026-03-01": true}) == 2 and Dare.streak({"2026-02-28": true}) == 0, "chuỗi ngày thắng")
	var week: Array = Dare.week({"2026-03-02": true, "2026-02-24": true})
	_check(week.size() == 7 and week[6] == [1, true] and week[0] == [2, true] and week[5] == [0, false], "bảy ngày gần nhất, 2/3/2026 là thứ hai: %s" % [week])
	Dare.clock = ""


## Hết quái, hết đợt: ván phải thắng ngay ở bước kế.
func _finish() -> void:
	var g = game
	g.wave = g.total_waves()
	g.countdown = -3.0
	g.spawn_queue.clear()
	g._summoned.clear()
	for e in g.enemies:
		e.dead = true
	g.step(1.0 / 30.0)


## Thử thách mỗi ngày và săn trùm: chọn đúng luật cho cả ngày, luật có tác dụng, không sửa vào dữ liệu gốc, thưởng một lần, không đụng tới sao.
func _odd() -> void:
	var g = game
	var sv = g.save
	var Dare = g.Dare
	var keep: Dictionary = sv.stars
	var m: Dictionary = Levels.get_level(lv)
	var origin := var_to_str(m).md5_text()
	var few := func(n):
		sv.stars = {}
		for i in n:
			sv.stars[Levels.get_level(i).id] = 3
	few.call(4)
	_check(Dare.daily(sv).is_empty() and not Dare.hunt_open(sv), "mới thắng 4 màn thì chưa có thử thách")
	few.call(12)
	_check(Dare.hunt_open(sv) and Dare.hunt(sv).towers == Levels.ALL_TOWERS.filter(sv.tower_open), "thắng màn 10 thì được đi săn")
	var rules := {}
	for d in 10:
		Dare.clock = "2026-03-%02d" % (d + 1)
		var q: Dictionary = Dare.daily(sv)
		rules[q.rule] = true
		_check(Levels.index_of(q.id) >= Dare.EASIEST and sv.stars_of(Levels.index_of(q.id)) > 0, "thử thách phải ở màn đã thắng")
		few.call(30)
		_check(Dare.daily(sv) == q, "trong ngày thì thử thách không được đổi")
		few.call(12)
	_check(rules.size() == Dare.RULES.size(), "mười ngày liền phải đủ mười luật, đang có %s" % [rules.keys()])
	var n := func(w): return w.reduce(func(a, x): return a + x.reduce(func(b, y): return b + y.n, 0), 0)
	for r in Dare.RULES:
		var pick := {"day": "2026-03-01", "id": m.id, "rule": r, "far": 0}
		g.mode = "daily"
		g.dare = pick
		g.kit = Levels.kit(g.base())
		g.new_game()
		var b: Dictionary = g.map
		_check(b.waves.size() == m.waves.size() and not g.kit.towers.is_empty(), "%s: đủ số đợt, có nhà để mang" % r)
		for w in b.waves:
			for x in w:
				_check(x.n > 0 and x.i > 0.0 and Data.ENEMIES.has(x.t), "%s: nhóm quái hỏng %s" % [r, x])
		match r:
			"bat":
				_check(b.night and Levels.foes(b).keys().all(func(k): return k == "bat" or Data.ENEMIES[k].get("boss", false) or Levels.foes(b)[k] == 0), "đêm dơi chỉ có dơi và trùm")
			"few":
				_check(b.towers.size() == mini(3, m.towers.size()) and (b.towers.has("archer") or b.towers.has("mage")) and b.towers.all(func(k): return m.towers.has(k)), "ba loại nhà: %s" % [b.towers])
			"fast":
				g.save.seen.goblin = true
				_check(g.spawn_enemy("goblin", 0).spd > Data.ENEMIES.goblin.spd * 1.2, "quái phải chạy nhanh hơn")
			"mob":
				_check(n.call(b.waves) > n.call(m.waves) * 1.35, "quái phải đông hơn")
			"giant":
				_check(n.call(b.waves) < n.call(m.waves) * 0.75, "quái phải ít đi")
			"bare":
				_check(g.spells().is_empty() and g.action_buttons().size() == 2, "không được mang chiêu")
			"thin":
				_check(g.lives == 5, "chỉ còn 5 mạng")
			"rich":
				_check(g.gold == m.gold * 2, "vàng gấp đôi")
		g.start_wave()
		for i in 20:
			g.step(1.0 / 30.0)
	_check(var_to_str(Levels.get_level(lv)).md5_text() == origin, "thử thách không được sửa dữ liệu gốc của màn")
	var stars: Dictionary = sv.stars.duplicate()
	for want in [1, 0]:
		g.new_game()
		_finish()
		_check(g.win and g.gained == want and sv.stars == stars, "thắng thử thách: điểm %d, phải là %d, sao giữ nguyên" % [g.gained, want])
		g.menus.show_end(true, 3)
	if lv == Levels.index_of(Dare.ARENA):
		g.mode = "hunt"
		g.dare = Dare.hunt(sv)
		g.kit = Levels.kit(g.base())
		g.new_game()
		_check(g.total_waves() == Dare.bosses() and g.map.storm, "săn trùm: mỗi đợt một con, trời giông")
		var last := 0.0
		for i in Dare.bosses():
			g.start_wave()
			var boss: Array = g.spawn_queue.filter(func(s): return Data.ENEMIES[s.type].get("boss", false))
			_check(boss.size() == 1, "đợt %d phải có đúng một trùm" % (i + 1))
			g.spawn_queue.clear()
			var e = g.spawn_enemy(boss[0].type, i, boss[0].path)
			_check(e.max_hp > last, "con trùm sau phải trâu hơn con trước")
			last = e.max_hp
			e.hurt(1e9, "true")
			g._summoned.clear()
			_check(g.felled == i + 1 and sv.hunt.n == i + 1, "hạ con thứ %d phải được ghi ngay" % (i + 1))
			g.countdown = 0.5
		g.t = 321.0
		_finish()
		_check(g.win and sv.hunt.t >= 321 and sv.hunt.t < 330 and sv.stars == stars, "săn đủ sáu con thì thắng, ghi thời gian: %s" % sv.hunt)
		g.menus.show_end(true, 3)
	Dare.clock = ""
	sv.stars = keep
	sv.dare = {}
	sv.dares = {}
	sv.hunt = {"n": 0, "t": 0}
	g.mode = ""
	g.dare = {}
	g.kit = {}
	g.new_game()
	print("ODD ok")


## Mưa giông: tới giờ là sét đánh trúng một con, không đánh lung tung khi sân trống. Màn khác thì không bao giờ có sét.
func _storm() -> void:
	var g = game
	g.new_game()
	g._flash = 0.0
	g.storm_t = 0.0
	g.countdown = 99.0
	g.step(1.0 / 30.0)
	_check(g._flash == 0.0, "sân trống thì không có sét")
	var hit := []
	for k in ["ogre", "chief"]:
		g.new_game()
		var e = g.spawn_enemy(k, 0)
		e.d = 200.0
		e._place()
		g.countdown = -2.0
		g.spawn_queue.append({"t": 1e9, "type": "goblin", "wave": 0, "path": 0})
		g.storm_t = 0.0
		var hp: float = e.hp
		for h in g.heroes:
			h.dead = true
		g._storm(1.0 / 30.0)
		hit.append((hp - e.hp) / e.max_hp)
	if g.map.storm:
		_check(hit[0] > 0.15 and hit[1] > 0.005 and hit[1] < 0.05 and g.storm_t >= g.STORM.every[0], "sét phải làm quái đau, trùm thì chỉ rát: %s" % [hit])
	else:
		_check(hit == [0.0, 0.0], "trời không giông thì không có sét")
	g._flash = 0.0
	g.new_game()


## Mức Khó: đợt nào cũng phải có đúng số tinh nhuệ như bảng xem trước báo, và nó dẫn đồng bọn chạy nhanh hơn.
func _elites(waves: int) -> void:
	var g = game
	for i in waves:
		var want: Array = g.Waves.elites(g.map.waves, i)
		g.spawn_queue.clear()
		g.countdown = -1.0
		g.start_wave()
		var got: Array = g.spawn_queue.filter(func(s): return s.get("elite", false))
		_check(got.size() == (want[1] if not want.is_empty() else 0) or got.size() == g.spawn_queue.filter(func(s): return s.type == want[0]).size(), "đợt %d phải có %s tinh nhuệ, đang có %d" % [i + 1, want, got.size()])
		_check(got.all(func(s): return s.type == want[0]) and (i > 0 or got.is_empty()), "tinh nhuệ đúng loại, đợt đầu không có")
	g.new_game()
	var plain = g.spawn_enemy("goblin", 0)
	var lead = g.spawn_enemy("goblin", 0)
	lead.promote()
	plain.d = 200.0
	lead.d = 210.0
	var k: float = g.Waves.ELITE_HP.get(g.map.id, lead.ELITE.hp)
	_check(k > 1.0 and lead.max_hp > plain.max_hp and absf(lead.max_hp - plain.max_hp * k) <= 1.0 and lead.gold > plain.gold and lead.size() > plain.size(), "tinh nhuệ phải trâu, to và nhiều vàng hơn")
	g.step(1.0 / 30.0)
	g.step(1.0 / 30.0)
	_check(plain.led_t > 0.0 and lead.led_t <= 0.0 and plain.speed() > plain.spd * 1.15, "đi gần tinh nhuệ thì chạy nhanh hơn")
	lead.dead = true
	for i in 12:
		g.step(1.0 / 30.0)
	_check(plain.led_t <= 0.0, "tinh nhuệ chết thì hết chạy nhanh")
	plain.dead = true


## Gọi sớm: vàng thưởng đúng như bảng xem trước báo, chiêu hồi luôn số giây bỏ qua.
func _early() -> void:
	var g = game
	g.mode = ""
	g.new_game()
	g.start_wave()
	g.spawn_queue.clear()
	g.countdown = 10.0
	g.cd.meteor = 30.0
	g.heroes[0].skill_cd = 4.0
	var had: int = g.gold
	var pay: int = g.Waves.early(10.0, 1)
	g.start_wave()
	_check(g.gold - had == pay + g.Waves.BONUS[0] + g.Waves.BONUS[1] and pay > 10, "thưởng gọi sớm %d vàng" % (g.gold - had))
	_check(is_equal_approx(g.cd.meteor, 20.0) and g.heroes[0].skill_cd == 0.0, "gọi sớm thì chiêu hồi theo")
	g.spawn_queue.clear()
	had = g.gold
	g.countdown = 0.0
	g.cd.meteor = 30.0
	g.start_wave()
	_check(g.gold - had == g.Waves.BONUS[0] + 2 * g.Waves.BONUS[1] and g.cd.meteor == 30.0, "hết giờ mới ra thì không có thưởng gọi sớm")


## Hướng dẫn ở màn 1: làm theo đúng chỗ nó chỉ thì phải đi hết mọi bước.
func _guide() -> void:
	var g = game
	g.save.taught = false
	g.new_game()
	if lv != 0:
		_check(not g.guide.active(), "chỉ màn 1 mới có hướng dẫn")
		return
	g.view.settle()
	var seen := []
	for i in 2400:
		g.guide.update()
		if not g.guide.active():
			break
		if not seen.has(g.guide.step()):
			seen.append(g.guide.step())
		var p: Vector2 = g.guide.target()
		if p.is_finite() and i % 6 == 0:
			g.click(p)
		if g.guide.step() > g.guide.WAVE:
			g.step(1.0 / 30.0)
	_check(seen == range(g.guide.TEXT.size()), "hướng dẫn phải đi đủ các bước theo thứ tự: %s" % [seen])
	_check(g.save.taught, "làm hết thì không dạy lại nữa")
	# bật lại ngay trong ván vừa học xong, qua đúng nút gạt trong Cài đặt
	g.toggle_pause()
	g.menus._settings()
	for c in g.menus.find_children("*", "CheckButton", true, false):
		if c.text.begins_with("Hướng dẫn") and not c.is_queued_for_deletion():
			c.button_pressed = true
	g.guide.update()
	_check(not g.save.taught, "bật lại giữa ván thì không được tự tắt")
	g.win = true
	g.guide.update()
	_check(not g.save.taught, "thắng ván không dạy thì nút bật vẫn phải giữ")
	g.menus._replay()
	_check(g.menus.page == "kit" and _buttons("Vào trận").size() == 1, "chơi lại phải qua trang chọn tướng, nhà, chiêu")
	g.screen = "play"
	g.menus.show_screen("play")
	g.new_game()
	_check(g.guide.active() and g.guide.step() == 0, "bật lại thì ván sau phải dạy lại từ đầu")
	g.click(g.guide.skip_rect().get_center())
	_check(not g.guide.active() and g.save.taught, "nút Bỏ qua phải tắt hướng dẫn")
	g.new_game()
	print("GUIDE ok")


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
				h.skill_cd = 1e9   # kẻo tướng tự ra chiêu lẫn vào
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


## Sát thương phải ghi đúng nguồn, đúng số máu thật sự mất; trụ đã bán vẫn giữ số.
func _sources() -> void:
	var g = game
	for h in Heroes.ORDER:
		g.save.stars["__thu_" + h] = 60
	for k in g.Data.TOWERS:
		for b in 2:
			if k == "barracks" and b == 1:
				continue
			var foes := _arena(k, b)
			var tw = g.towers[0]
			var name: String = tw.title()
			for i in 240:
				g.step(1.0 / 30.0)
			if b == 0:   # bán trong lúc đạn còn bay, quái còn cháy
				g.sell(tw)
				for i in 200:
					g.step(1.0 / 30.0)
			var gone: float = foes.reduce(func(a, e): return a + e.max_hp - e.hp, 0.0)
			var rows: Array = g.stats.top(9)
			_check(gone > 0.0 and rows.size() == 1 and rows[0].name == name and is_equal_approx(rows[0].dmg, gone) and g.stats.lost.dmg == 0.0,
				"%s: quái mất %.1f máu, bảng ghi %s, không rõ nguồn %.1f" % [name, gone, rows, g.stats.lost.dmg])
	for id in Heroes.ORDER:
		g.save.heroes = [id, "phong" if id != "phong" else "nguyet"]
		g.save.ranks = {id: [5, 5, 5]}
		var foes := _arena("", 0)
		g.heroes[0].respawn = 0.0
		for i in 240:
			g.step(1.0 / 30.0)
			if i == 60:
				g.heroes[0].cast(foes[1].position)
		var gone: float = foes.reduce(func(a, e): return a + e.max_hp - e.hp, 0.0)
		_check(gone > 0.0 and is_equal_approx(g.stats.of(g.heroes[0]).dmg, gone), "%s: quái mất %.1f, bảng ghi %s" % [id, gone, g.stats.top(9)])
	g.save.heroes = ["phong", "nguyet"]
	g.save.ranks = {}
	var foes := _arena("", 0)
	g.cast_ability("meteor", foes[1].position)
	for i in 90:
		g.step(1.0 / 30.0)
	_check(g.stats.of("meteor").dmg > 0.0 and g.stats.top(9).size() == 1, "thiên thạch phải ghi riêng: %s" % [g.stats.top(9)])
	# phần dư của đòn kết liễu không tính
	g.stats = g.Stats.new()
	var e = g.spawn_enemy("goblin", 0)
	var hp: float = e.hp
	e.hurt(hp * 0.5, "true", 0.0, {"by": "meteor"})
	e.hurt(1e6, "true", 0.0, {"by": g.heroes[1]})
	_check(is_equal_approx(g.stats.of("meteor").dmg, hp * 0.5) and is_equal_approx(g.stats.of(g.heroes[1]).dmg, hp * 0.5) and g.stats.kills == 1, "đòn kết liễu chỉ tính phần máu còn lại: %s" % [g.stats.top(9)])
	for h in Heroes.ORDER:
		g.save.stars.erase("__thu_" + h)
	g.new_game()
	_check(g.stats.kills == 0 and g.stats.top(9).is_empty(), "ván mới thì thống kê về không")
	print("SOURCES ok")


## Bốn con quái trâu giữa đường và một trụ k nhánh b (k rỗng: không xây); tướng nằm ngất.
func _arena(k: String, b: int) -> Array:
	var g = game
	g.new_game()
	g.storm_t = 1e9
	g.gold = 99999
	for h in g.heroes:
		h.dead = true
		h.respawn = 1e9
	var at: Dictionary = g.near_path(g.heroes[0].position)
	if k != "":
		var slot: Dictionary = g.slots[3]
		for s in g.slots:
			var q: Dictionary = g.near_path(s.p)
			if q.dist < 70.0 and q.d > 150.0 and g.paths[q.path].total - q.d > 420.0:
				slot = s
				break
		var allow: Array = g.map.towers
		g.map.towers = [k]
		g.build(slot, k)
		g.map.towers = allow
		for i in 2:
			g.upgrade(slot.tower)
		g.upgrade(slot.tower, b)
		at = g.near_path(slot.p)
	var foes := []
	for i in 4:
		var e = g.spawn_enemy("goblin", 0, at.path)
		e.d = at.d - 20.0 - i * 9.0
		e.spd = 0.0
		e.max_hp = 1e5
		e.hp = 1e5
		e._place()
		foes.append(e)
	g.countdown = -2.0
	g.spawn_queue.append({"t": 1e9, "type": "goblin", "wave": 0, "path": 0})
	return foes


## Thành tựu: tiến độ đúng, đạt một lần, điểm thưởng cộng đúng chỗ; thắng mức Khó lần đầu được thêm điểm.
func _feats() -> void:
	var g = game
	var sv = g.save
	var Feats = g.Feats
	var keep: Dictionary = sv.stars
	_check(Feats.LIST.reduce(func(a, q): return a + q[3], 0) <= 15, "điểm thưởng của thành tựu tối đa 15")
	for key in ["stars", "hard", "feats", "bosses", "clean", "won_with", "forms", "deeds", "best"]:
		sv.set(key, {})
	sv.kills = 0
	for q in Feats.LIST:
		var p: Array = Feats.progress(sv, q)
		_check(p[0] == 0 and p[1] > 0, "người mới: %s phải là 0, đang %s" % [q[1], p])
	_check(Feats.sweep(sv).is_empty() and sv.points() == 0, "người mới chưa có thành tựu nào")
	for i in 100:
		sv.slay("goblin", false)
	var got: Array = Feats.sweep(sv)
	_check(got.size() == 1 and got[0][0] == "kill100" and Feats.sweep(sv).is_empty(), "giết 100 quái thì đạt đúng một thành tựu, một lần: %s" % [got])
	_check(Feats.progress(sv, ["kill1000", "", 1000, 0]) == [100, 1000], "tiến độ giết quái")
	for i in 10:
		sv.stars[Levels.get_level(i).id] = 3
	got = Feats.sweep(sv)
	_check(got.map(func(q): return q[0]) == ["win5", "star10"] and sv.points() == 31, "10 màn 3 sao: %s, %d điểm" % [got, sv.points()])
	_check(sv.win_hard(2) == 1 and sv.win_hard(2) == 0 and sv.points() == 32, "thắng mức Khó: lần đầu được 1 điểm, lần sau không")
	# thắng thật ở mức Khó: bảng thắng ghi số điểm, thành tựu của ván được ghi
	sv.stars[g.map.id] = 3
	var before: int = sv.points()
	g.mode = "hard"
	g.new_game()
	g.countdown = -3.0
	g.step(1.0 / 30.0)
	_check(g.win and g.gained == (0 if lv == 2 else 1) and sv.points() == before + g.gained, "thắng mức Khó được %d điểm" % g.gained)
	_check(sv.clean.has(g.map.id) and sv.won_with.size() == 2, "ván không mất mạng, hai tướng đã dùng phải được ghi")
	_check(sv.deeds.has("awake") == g.map.boss and sv.deeds.has("no_spell") == g.map.boss and not sv.deeds.has("one"), "không xây trụ nào thì không tính một loại trụ: %s" % sv.deeds)
	g.menus.show_end(true, 3)
	var said: Array = g.menus._box.find_children("*", "Label", true, false).filter(func(l): return not _dying(l) and l.text.contains("điểm nâng cấp"))
	_check(said.size() == g.gained, "bảng thắng phải ghi số điểm vừa nhận")
	for i in Levels.count():
		sv.stars[Levels.get_level(i).id] = 3
		sv.hard[Levels.get_level(i).id] = true
		sv.clean[Levels.get_level(i).id] = true
	sv.kills = 5000
	sv.best = {Levels.get_level(0).id: 35}
	for k in Feats.bosses():
		sv.bosses[k] = 5
	for id in Heroes.ORDER:
		sv.won_with[id] = true
	for k in Data.TOWERS:
		for b in 2:
			sv.forms["%s_%d" % [k, b]] = true
	for k in ["one", "awake", "no_spell"] + g.Bond.LIST.keys().map(func(id): return "an_y_" + id):
		sv.deeds[k] = true
	for i in 7:
		sv.dares["2026-01-0%d" % (i + 1)] = true
	sv.hunt = {"n": 6, "t": 600}
	Feats.sweep(sv)
	_check(sv.feats.size() == Feats.LIST.size(), "làm hết thì đạt hết, còn thiếu %s" % [Feats.LIST.filter(func(q): return not sv.feats.has(q[0]))])
	_check(sv.points() == Levels.count() * 4 + 7 + Feats.bonus(sv.feats), "tổng điểm cả game")
	print("FEATS ok, tối đa %d điểm" % sv.points())
	g.toast.push(Feats.LIST)
	g.toast._process(0.1)
	_check(g.toast._text != "" and g.toast.mouse_filter == Control.MOUSE_FILTER_IGNORE, "thông báo thành tựu không được chặn chuột")
	g.toast._queue.clear()
	for key in ["hard", "feats", "bosses", "clean", "won_with", "forms", "deeds", "best", "dares"]:
		sv.set(key, {})
	sv.hunt = {"n": 0, "t": 0}
	sv.kills = 0
	sv.stars = keep
	g.mode = ""
	g.new_game()


## Bản đồ hành trình: vùng có bao nhiêu màn cũng phải đủ nút, nút không đè nhau, nằm gọn trong khung, đi tới được bằng bàn phím.
func _trails() -> void:
	var g = game
	var sv = g.save
	var keep: Dictionary = sv.stars
	var R: Array = Levels.regions()
	for r in R.size():
		var own: Array = R[r].levels
		for n in [own.size(), 1, 2, 5, 9, 10, 12]:
			R[r].levels = range(own[0], own[0] + n) if own[0] + n <= Levels.count() else range(Levels.count() - n, Levels.count())
			for won in [0, Levels.count()]:
				sv.stars = {}
				for i in won:
					sv.stars[Levels.get_level(i).id] = 3
				g.menus._region = r
				g.go_screen("levels")
				for c in g.menus._box.get_children():   # bỏ hẳn màn hình cũ, kẻo phím mũi tên nhảy sang nút cũ
					if c.is_queued_for_deletion():
						c.free()
				var stops: Array = g.menus._box.find_children("*", "Button", true, false).filter(func(b): return b is TrailMap.Stop and not _dying(b))
				var who := "vùng %d, %d màn: " % [r + 1, n]
				_check(stops.size() == n and range(n).all(func(k): return stops[k].num == R[r].levels[k] + 1), who + "phải có đủ nút, đang có %d" % stops.size())
				var frame := Rect2(Vector2.ZERO, stops[0].get_parent().size)
				for a in stops:
					_check(frame.encloses(Rect2(a.position, a.size)), who + "nút màn %d lọt ra ngoài khung %s" % [a.num, a.position])
					for b in stops:
						_check(a == b or (a.position + a.mid()).distance_to(b.position + b.mid()) > 58.0, who + "nút %d và %d đè nhau" % [a.num, b.num])
				_check(stops.all(func(b): return b.disabled == (not sv.unlocked(b.num - 1))), who + "nút khóa phải đúng tiến trình")
				if won > 0:
					var seen := [stops[0]]
					for a in seen:
						for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
							var b = a.find_valid_focus_neighbor(side)
							if b != null and stops.has(b) and not seen.has(b):
								seen.append(b)
					_check(seen.size() == n, who + "bàn phím chỉ tới được %d nút" % seen.size())
		R[r].levels = own
	# bảng thông tin dài nhất (đã thắng mức Khó, có kỷ lục) vẫn phải vừa khung
	for i in Levels.count():
		var id: String = Levels.get_level(i).id
		sv.hard[id] = true
		sv.best[id] = 30
		g.menus._describe(i)
		var tall: float = g.menus._info.get_parent().get_combined_minimum_size().y
		_check(tall <= TrailMap.TALL, "bảng thông tin màn %d cao %d, tràn khung" % [i + 1, tall])
	sv.hard = {}
	sv.best = {}
	sv.stars = keep
	g.menus._region = -1
	g.mode = ""
	g.go_screen("play")
	g.new_game()
	print("TRAILS ok")


## Lời mở đầu vùng: chỉ hiện lần đầu, đọc xong mới vào trận, Esc thì về trang chính.
func _intros() -> void:
	var g = game
	var keep: Dictionary = g.save.stars
	var home: Dictionary = g.save.visited
	g.save.stars = {}
	g.save.visited = {}
	_check(g.menus.STORY.size() >= Levels.regions().size(), "vùng nào cũng phải có lời mở đầu")
	for r in Levels.regions().size():
		_check(not g.save.been_to(r), "chưa vào vùng %d" % (r + 1))
		g.menus._play(Levels.regions()[r].levels[0])
		_check(g.menus.page == "intro" and _buttons("Đi tiếp").size() == 1 and not g.menus._box.find_children("*", "Button", true, false).any(func(b): return b.text != "Đi tiếp" and not _dying(b)), "vùng %d phải hiện lời mở đầu với đúng một nút" % (r + 1))
		_check(not g.menus.STORY[r].format({"x": ""}).is_empty() and g.menus._box.find_children("*", "Label", true, false).all(func(l): return _dying(l) or not l.text.contains("{")), "lời mở đầu vùng %d còn chỗ chưa điền tên" % (r + 1))
		g.save.visit(r)
		_check(g.save.been_to(r), "xem rồi thì không hiện lại")
	_check(g.menus.back() and g.menus.page == "menu", "Esc ở lời mở đầu phải về trang chính")
	g.save.stars = keep
	g.save.visited = home
	g.go_screen("play")
	g.new_game()
	print("INTROS ok")


## Tệp lưu cũ, tệp đã nhận điểm thưởng, tệp hỏng.
func _old_saves() -> void:
	var Save = load("res://scripts/save.gd")
	var old: String = Save.path
	Save.path = "user://thu_cu_%d.cfg" % OS.get_process_id()
	Save.enabled = true
	# bản cũ: chưa có thành tựu, đã thắng 20 màn 3 sao, hai màn mức Khó, tiêu hết 60 điểm sao
	var c := ConfigFile.new()
	var stars := {}
	for i in 20:
		stars[Levels.get_level(i).id] = 3
	c.set_value("tien_trinh", "sao", stars)
	c.set_value("tien_trinh", "muc_kho", {Levels.get_level(0).id: true, Levels.get_level(1).id: true})
	c.set_value("tien_trinh", "vo_tan", {Levels.get_level(0).id: 21})
	c.set_value("tien_trinh", "ky_nang", {"phong": [5, 5, 5], "nguyet": [4, 2, 2]})
	c.set_value("tien_trinh", "nang_tru", {"archer": [5, 5, 5], "mage": [5, 5, 5]})
	c.save(Save.path)
	var sv = Save.new()   # tệp cũ có ghi bậc nâng trụ (nay đã bỏ): điểm đó phải quay về
	_check(sv.ranks.size() == 2 and sv.points() == 2 + 60 - Heroes.cost([5, 5, 5]) - Heroes.cost([4, 2, 2]), "save cũ: giữ bậc đã nâng, màn đã thắng mức Khó được tính điểm (%d)" % sv.points())
	game.Feats.catch_up(sv)
	for id in ["win15", "star10", "wave20", "kill1000"]:
		_check(sv.feats.has(id), "save cũ phải được tính lại thành tựu %s: %s" % [id, sv.feats.keys()])
	_check(not sv.feats.has("win_all") and sv.kills > 1000 and sv.bosses.size() == 2, "save cũ: đã giết %d quái, trùm %s" % [sv.kills, sv.bosses])
	_check(sv.been_to(0) and sv.been_to(1) and not sv.been_to(2), "vùng đã thắng thì khỏi hiện lời mở đầu")
	# tiêu cả điểm thưởng rồi mở lại: không được coi là tệp hỏng
	while range(3).any(func(i): return sv.raise_skill("nguyet", i)) or range(3).any(func(i): return sv.raise_skill("phong", i)):
		pass
	_check(sv.points() >= 0 and sv.earned() - sv.points() > sv.total_stars(), "phải tiêu được cả điểm thưởng")
	sv.visit(2)
	sv.slay("king", true)
	sv.store()
	var again = Save.new()
	game.Feats.catch_up(again)
	_check(again.ranks == sv.ranks and again.points() == sv.points(), "đã tiêu điểm thưởng thì mở lại vẫn còn nguyên")
	_check(again.feats == sv.feats and again.kills == sv.kills and again.bosses == sv.bosses and again.been_to(2), "thành tựu và số liệu phải được lưu")
	# chỗ đáng lẽ là số hay bảng thì lại là thứ khác
	for key in ["sao", "tuong", "ky_nang", "chieu", "muc_kho", "vo_tan", "da_gap", "thanh_tuu", "so_quai", "so_trum", "khong_mat_mang", "tuong_da_thang", "nhanh_da_xay", "viec_da_lam", "vung_da_vao"]:
		for junk in ["abc", [1, "x", {}], {"phong": ["x", [], 2], "v1_01": [], "king": "nhiều", "meteor": ["x", []], "horn": [7, 99]}, -5]:
			c.load(Save.path)
			c.set_value("tien_trinh", key, junk)
			c.save(Save.path)
			var bad = Save.new()
			game.Feats.catch_up(bad)
			_check(bad.points() >= 0 and bad.kills >= 0, "tệp hỏng ở %s" % key)
			for q in game.Feats.LIST:
				game.Feats.progress(bad, q)
	var f := FileAccess.open(Save.path, FileAccess.WRITE)
	f.store_string("[tien_trinh\nsao={{{ hỏng")
	f.close()
	OS.remove_logger(errors)   # lỗi đọc tệp ở đây là cố ý
	var ruined = Save.new()
	OS.add_logger(errors)
	_check(ruined.open_count() == 1 and ruined.points() == 0, "tệp hỏng hẳn thì chơi lại từ đầu, không được treo")
	_check(FileAccess.file_exists(Save.path + ".hong"), "tệp hỏng phải được giữ lại một bản")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Save.path + ".hong"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Save.path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Save.path + ".truoc"))
	Save.path = old
	Save.enabled = false
	print("SAVES ok")


## Mỗi ván tối đa 5 nhà, 3 chiêu; bộ gợi ý phải trị được quái của màn; nút hiện ra đúng bộ đã chọn.
func _kits() -> void:
	var g = game
	for i in Levels.count():
		var m: Dictionary = Levels.get_level(i)
		var k: Dictionary = Levels.kit(m)
		_check(k.towers.size() == mini(m.towers.size(), Data.MAX_HOUSES) and k.towers.all(func(q): return m.towers.has(q)), "màn %d: bộ nhà gợi ý sai: %s" % [i + 1, k.towers])
		_check(k.spells.size() == mini(Levels.spells_in(m).size(), Data.MAX_SPELLS), "màn %d: bộ chiêu gợi ý sai: %s" % [i + 1, k.spells])
		for e in Levels.foes(m):
			if Data.ENEMIES[e].get("flying", false):
				_check(k.towers.any(func(q): return Levels.counters(q, e) or q == "mage"), "màn %d có quái bay mà bộ gợi ý không bắn được" % (i + 1))
		var big: Dictionary = Levels.kit(m, {"towers": Data.TOWERS.keys(), "spells": Data.ABIL.keys()})
		_check(big.towers.size() <= Data.MAX_HOUSES and big.spells.size() <= Data.MAX_SPELLS, "màn %d: mang quá số cho phép" % (i + 1))
		var odd: Dictionary = Levels.kit(m, {"towers": ["khong_co"], "spells": 3})
		_check(odd == k, "bộ hỏng thì phải lấy bộ gợi ý")
	var all: Array = Levels.get_level(g.level).towers.duplicate()
	if not all.has("mage"):
		g.kit = {}
		return
	g.kit = {"towers": ["archer", "mage"], "spells": ["meteor"]}
	g.new_game()
	_check(g.map.towers == ["archer", "mage"] and g.spells() == ["meteor"], "vào trận phải đúng bộ đã chọn: %s %s" % [g.map.towers, g.spells()])
	_check(Levels.get_level(g.level).towers == all, "chọn nhà không được sửa dữ liệu gốc của màn")
	_open(g.slots[0])
	_check(g.menu_buttons().map(func(b): return b.icon) == ["archer", "mage"], "ô đất chỉ hiện nhà đã mang")
	g.menu = {}
	g.gold = 9999
	g.build(g.slots[0], "barracks")
	_check(g.slots[0].tower == null, "nhà không mang theo thì không xây được")
	_check(g.action_buttons().size() == g.heroes.size() + 1, "hàng nút chỉ còn tướng và chiêu đã mang")
	g.menus._start(g.level)
	_check(g.menus.page == "kit", "bấm chơi phải qua trang chọn nhà")
	_check(g.menus.back() and g.menus.page == "levels", "Esc ở trang chọn nhà là về trang chọn màn")
	g.screen = "play"
	g.menus._start(g.level)
	var most: int = mini(all.size(), Data.MAX_HOUSES)
	for k in all:
		if not g.menus._kit.towers.has(k):
			g.menus._pick("towers", k, most, Levels.get_level(g.level))
			_check(g.menus._kit.towers.has(k) and g.menus._kit.towers.size() <= most, "chọn thêm thì nhà chọn trước nhường chỗ")
	for k in all:
		if g.menus._kit.towers.has(k):
			g.menus._pick("towers", k, most, Levels.get_level(g.level))
	_check(g.menus._kit.towers.size() == 1, "phải luôn còn ít nhất một nhà")
	var stars: Dictionary = g.save.stars
	var pair: Array = g.save.heroes
	g.save.stars = {}
	for i in Levels.count():
		g.save.stars[Levels.get_level(i).id] = 3
	g.save.heroes = ["phong", "nguyet"]
	g.menus._prepare(g.level)
	var name: String = Heroes.HEROES.son.name
	var card: Array = g.menus._box.find_children("*", "Label", true, false).filter(func(l): return l.text == name and not _dying(l))
	_check(card.size() == 1, "trang chọn nhà phải có thẻ tướng")
	card[0].get_parent().pressed.emit()
	_check(g.menus.page == "kit" and g.save.heroes == ["nguyet", "son"], "đổi tướng ngay ở trang chọn nhà: %s" % [g.save.heroes])
	g.save.stars = stars
	g.save.heroes = pair
	g.menus.show_screen("play")
	g.kit = {}
	g.new_game()


## Sân trống có mấy con quái đứng yên quanh giữa đường; trả về các con đó.
func _crowd(kinds: Array) -> Array:
	var g = game
	g.new_game()
	g.gold = 99999
	g.countdown = -2.0
	g.spawn_queue.append({"t": 1e9, "type": "goblin", "wave": 0, "path": 0})
	for h in g.heroes:
		h.dead = true
		h.respawn = 1e9
	var out := []
	for i in kinds.size():
		var e = g.spawn_enemy(kinds[i], 0, 0)
		e.d = _beside(_near_slot().p) + 30.0 - i * 12.0
		e.max_hp = 1e5
		e.hp = 1e5
		e.spd = 0.0
		e.skill_cd = 1e9
		e._place()
		out.append(e)
	return out


## Lính biết chia nhau chặn, không đứng chồng lên nhau; hai trại cắm cờ một chỗ cũng vậy.
func _wits() -> void:
	var g = game
	var foes := _crowd(["orc"])
	var at := _near_slot()
	g.build(at, "barracks")
	var tw = at.tower
	tw.rally = foes[0].position
	for u in tw.soldiers:
		u.update_home()
		u.position = u.home
		u.max_hp = 1e5
		u.hp = 1e5
	for i in 60:
		g.step(1.0 / 30.0)
	_check(tw.soldiers.all(func(u): return u.target == foes[0]), "một con quái thì cả ba lính cùng đánh")
	for u in tw.soldiers:
		for q in tw.soldiers:
			_check(u == q or u.position.distance_to(q.position) > 9.0, "lính cùng đánh một con không được đứng chồng lên nhau")
	var late = g.spawn_enemy("orc", 0, 0)
	late.d = maxf(5.0, foes[0].d - 30.0)
	late.spd = 0.0
	late.max_hp = 1e5
	late.hp = 1e5
	late._place()
	for i in 30:
		g.step(1.0 / 30.0)
	_check(g.alive(late.blocker) and g.alive(foes[0].blocker), "có con thứ hai tới thì phải có lính bỏ sang chặn nó")
	var other = g.slots.filter(func(s): return s.tower == null)[0]
	g.build(other, "barracks")
	other.tower.rally = tw.rally
	for u in other.tower.soldiers:
		u.update_home()
		for q in tw.soldiers:
			_check(u.home.distance_to(q.home) > 9.0, "hai trại cắm cờ một chỗ thì lính vẫn phải đứng riêng")


## Chiêu của người chơi: thiên thạch trúng hết quái trong vòng, bay hay chui đất cũng trúng; ba chiêu phụ trợ có tác dụng thật.
func _spells() -> void:
	var g = game
	var foes := _crowd(["orc", "bat", "goblin", "digger", "bat"])
	foes[3].under = true
	g.cast_ability("meteor", foes[2].position)
	for i in 75:
		foes[3].under = true
		g.step(1.0 / 30.0)
	for e in foes:
		_check(e.hp < e.max_hp, "thiên thạch phải trúng %s%s" % [e.kind, " đang chui đất" if e == foes[3] else ""])
	_check(g.cd.meteor > 0.0, "thả xong thì phải hồi")
	foes = _crowd(["orc", "bat"])
	g.cast_ability("gale", foes[0].position)
	_check(foes.all(func(e): return e.slow_t > 4.0), "gió bấc phải làm chậm cả quái bay")
	g.cast_ability("reinf", foes[0].position)
	var men: Array = g.units.filter(func(u): return u.kind == "reinf")
	for u in men:
		u.hp = u.max_hp * 0.2
	g.cast_ability("herbs", foes[0].position)
	_check(men.size() == 2 and men.all(func(u): return u.hp > u.max_hp * 0.75), "thuốc nam phải hồi máu lính")
	var shots := []
	for blow in [false, true]:
		foes = _crowd(["orc", "orc"])
		var near := _near_slot()
		g.build(near, "archer")
		if blow:
			g.cast_ability("horn", Vector2.ZERO)
			_check(g.horn() > 0.3, "thổi tù và thì phải có tác dụng ngay")
		var n := 0
		var was: float = near.tower.shot_at
		for i in 210:
			g.step(1.0 / 30.0)
			if near.tower.shot_at != was:
				was = near.tower.shot_at
				n += 1
		shots.append(n)
	_check(shots[1] > shots[0] * 1.2, "tù và phải làm trụ bắn nhanh hơn: %s" % [shots])
	for i in 60:
		g.step(1.0 / 30.0)
	_check(g.horn() == 0.0, "hết giờ thì tù và hết tác dụng")


## Hai nhánh nâng của chiêu: nâng ngoài menu bằng điểm như tướng, chọn một thì thôi nhánh kia, và nhánh nào cũng phải có tác dụng.
func _boons() -> void:
	var g = game
	var sv = g.save
	var Spells = load("res://scripts/spells.gd")
	_check(Spells.LIST.keys() == Data.ABIL.keys(), "chiêu nào cũng phải có nhánh nâng")
	var old: Dictionary = g.kit
	var had := [sv.stars, sv.ranks, sv.spells]
	sv.stars = {}
	sv.ranks = {}
	sv.spells = {}
	_check(not sv.train("meteor", 0), "chưa có điểm thì không nâng được chiêu")
	sv.stars = {Levels.get_level(0).id: 3}
	_check(not sv.spell_open("gale") and not sv.train("gale", 0) and sv.train("meteor", 0), "chiêu chưa mở thì không nâng được, mở rồi thì được")
	_check(sv.points() == 2 and not sv.train("meteor", 1) and sv.train("meteor", 0) and sv.points() == 0 and not sv.train("meteor", 0), "bậc 1 tốn 1 điểm, bậc 2 tốn 2 điểm, không theo được cả hai nhánh")
	sv.reset_spell("meteor")
	_check(sv.points() == 3 and sv.spells.is_empty(), "đặt lại chiêu phải hoàn đủ điểm")
	for i in Levels.count():
		sv.stars[Levels.get_level(i).id] = 3
	for id in Spells.LIST:
		_check(Spells.LIST[id].size() == 2, id + " phải có hai nhánh")
		for i in 2:
			var q: Dictionary = Spells.LIST[id][i]
			var was: int = sv.points()
			g.menus._spell = id
			for n in 5:
				g.menus._train(i)
				g.menus._train(1 - i)
			_check(sv.spells[id] == [i, 3] and sv.points() == was - 6, "%s: phải nâng đúng ba bậc của một nhánh: %s, còn %d điểm" % [q.id, sv.spells, sv.points()])
			_check(not Spells.info(q, 3).contains("%s"), q.id + ": lời mô tả")
			g.new_game()
			_check(g.boon(id).id == q.id and g.boon(id).i == 2, q.id + ": vào trận phải mang đúng bậc")
			if i == 0:
				sv.reset_spell(id)
	_check(sv.spells.size() == 5, "nâng được cả năm chiêu")
	_saved_ranks(sv)
	sv.stars = had[0]
	sv.ranks = had[1]
	sv.spells = {}
	g.menus.show_screen("play")
	g.new_game()
	_check(g.spell_up.is_empty(), "chưa nâng thì vào trận chiêu như gốc")
	# thiên thạch
	var foes := _crowd(["orc"])
	_up("meteor", 0)
	g.cast_ability("meteor", foes[0].position)
	_check(g.projectiles.filter(func(p): return p.k == "meteor").size() == 6 and g.spell_r("meteor") > Data.ABIL.meteor.r * 1.29, "Mưa Sao Băng phải thêm đá và rộng vòng")
	foes = _crowd(["orc"])
	_up("meteor", 1)
	g.cast_ability("meteor", foes[0].position)
	_run(2.0)
	_check(g.traps.size() == 1 and foes[0].burn_t > 0.0, "Đất Cháy phải để lại lửa")
	var was: float = foes[0].hp
	_run(3.0)
	_check(foes[0].hp < was - 60.0, "đứng trên đất cháy phải mất máu: %d" % (was - foes[0].hp))
	_run(4.0)
	_check(g.traps.is_empty(), "đất cháy phải tắt")
	# dân quân
	var men := []
	for i in [-1, 0, 1]:
		_crowd([])
		if i >= 0:
			_up("reinf", i)
		g.cast_ability("reinf", g.paths[0].pos_at(300.0))
		men.append(g.units.filter(func(u): return u.kind == "reinf"))
		men[-1] = [men[-1].size(), men[-1][0].max_hp, men[-1][0].dmg[1], men[-1][0].life]
	_check(men[0][0] == 2 and men[1][0] == 5 and men[2][0] == 2, "Đông Quân phải gọi thêm người: %s" % [men])
	_check(men[2][1] > men[0][1] * 2.5 and men[2][2] > men[0][2] * 2.5 and men[2][3] > men[0][3], "Dày Dạn phải khoẻ và ở lâu hơn: %s" % [men])
	# tù và
	_crowd([])
	g.cast_ability("horn", Vector2.ZERO)
	var base: float = g.horn()
	_crowd([])
	_up("horn", 0)
	g.cast_ability("horn", Vector2.ZERO)
	_check(g.horn() > base and g.horn_t > Data.ABIL.horn.sec, "Thúc Dồn phải mạnh và lâu hơn")
	foes = _crowd(["orc", "bat"])
	_up("horn", 1)
	g.cast_ability("horn", Vector2.ZERO)
	_check(foes.all(func(e): return e.slow_t > 5.0) and is_equal_approx(g.horn(), base), "Khiếp Vía phải làm chậm cả sân, tù và vẫn thúc trụ")
	# thuốc nam
	for i in 2:
		foes = _crowd(["orc"])
		_up("herbs", i)
		var at := _near_slot()
		g.build(at, "barracks")
		var u = at.tower.soldiers[0]
		u.hurt(1e6)
		var h = g.heroes[0]
		h.position = u.position
		g.cast_ability("herbs", u.position)
		_check(u.dead == (i == 1) and h.dead == (i == 1), "chỉ Hoàn Hồn mới gọi người ngất dậy")
		if i == 0:
			_check(u.hp > u.max_hp * 0.75 and h.hp > h.max_hp * 0.75, "tỉnh lại phải có 80% máu")
			_run(1.0)
			_check(g.alive(u) and g.alive(h), "tỉnh rồi phải đứng được")
		else:
			var v = at.tower.soldiers[1]
			_check(v.guard_t > 7.0 and v.guard_k > 0.5, "Da Trâu phải che được lính")
	# gió bấc
	foes = _crowd(["orc", "bat"])
	_up("gale", 0)
	g.cast_ability("gale", foes[0].position)
	_check(foes.all(func(e): return e.stun_t > 1.5 and e.slow_t > 5.0), "Đông Cứng phải làm quái đứng im")
	foes = _crowd(["orc", "bat"])
	_up("gale", 1)
	foes[1].boss = true
	var d := foes.map(func(e): return e.d)
	g.cast_ability("gale", foes[0].position)
	_run(1.0)
	_check(foes[0].d < d[0] - 40.0 and foes[1].d >= d[1], "Thổi Ngược phải đẩy lùi quái thường, trừ trùm: %s" % [[d, foes[0].d, foes[1].d]])
	# trong trận không nâng được nữa: bấm chỗ nào trên nút cũng là thả chiêu
	g.kit = {}
	_crowd([])
	g.kit = {"towers": g.map.towers, "spells": ["meteor", "gale", "herbs"]}
	for b in g.action_buttons():
		if b.id != "hero":
			g.click(b.p + Vector2(12, -12) * g.ui)
			_check(g.ability == b.id and g.menu.is_empty(), "bấm góc nút vẫn là thả chiêu " + b.id)
			g.cancel_modes()
	sv.spells = had[2]
	g.kit = old


func _up(id: String, i: int) -> void:
	game.spell_up[id] = [i, 3]


func _run(sec: float) -> void:
	for i in int(sec * 30.0):
		game.step(1.0 / 30.0)


## Chỗ trên đường số 0 gần điểm p nhất, trừ đoạn đầu và đoạn sát cổng.
func _beside(p: Vector2) -> float:
	var way = game.paths[0]
	var best := 200.0
	for d in range(200, int(way.total) - 150, 10):
		if way.pos_at(d).distance_to(p) < way.pos_at(best).distance_to(p):
			best = d
	return best


## Ô đất sát đường số 0 nhất.
func _near_slot() -> Dictionary:
	var off := func(s): return game.paths[0].pos_at(_beside(s.p)).distance_to(s.p)
	return game.slots.reduce(func(a, b): return b if off.call(b) < off.call(a) else a)


## Chông đâm được quái chui đất, không đụng quái bay; hết giờ thì mất.
func _traps() -> void:
	var g = game
	var foes := _crowd(["orc", "digger", "bat"])
	g.traps.append({"k": "spike", "p": foes[1].position, "R": 60.0, "t": 2.0, "life": 2.0, "tick": 0.0, "dmg": [10.0, 10.0], "slow": 0.2, "by": null, "src": null})
	for i in 90:
		foes[1].under = true
		g.step(1.0 / 30.0)
	_check(foes[0].hp < foes[0].max_hp and foes[1].hp < foes[1].max_hp and foes[2].hp == foes[2].max_hp, "chông phải đâm quái dưới đất, chừa quái bay: %s" % [foes.map(func(e): return e.max_hp - e.hp)])
	_check(g.traps.is_empty(), "hết giờ thì ụ chông phải mất")


## Chiêu của trụ: chọn nhánh rồi mới mua được, có ba bậc, tính tiền đúng, trụ tự dùng, chiêu nào cũng dùng được và có tác dụng.
func _arts() -> void:
	var g = game
	for h in Heroes.ORDER:
		g.save.stars["__thu_" + h] = 60
	for k in Data.TOWERS:
		_check(Arts.of(k).size() == 3, "%s phải có 3 chiêu" % k)
		for i in 3:
			var a: Dictionary = Arts.of(k)[i]
			for key in a:
				_check(key == "show" or not a[key] is Array or a[key].size() == Arts.MAX, "%s.%s phải đủ %d bậc" % [a.id, key, Arts.MAX])
			for r in Arts.MAX:
				_check(not Arts.info(a, r + 1).contains("%s"), "%s thiếu số trong lời mô tả" % a.id)
			var who := ["orc", "orc", "shield", "orc", "ogre", "orc"] if k != "kite" else ["bat", "orc", "bat", "orc", "bat", "shield"]
			if k == "wheel":
				who[2] = "shaman"   # có con biết phép thì Rửa Phép mới có việc
			var foes := _crowd(who)
			var s := _near_slot()
			g.map = g.map.duplicate()
			g.map.towers = [k, "archer"]
			g.build(s, k)
			var tw = s.tower
			g.learn(tw, i)
			_check(tw.arts[i] == 0, "chưa chọn nhánh thì chưa mua được chiêu (%s)" % k)
			g.upgrade(tw)
			g.upgrade(tw)
			g.upgrade(tw, 1 if k == "poison" else 0)
			if k == "drum":
				g.build(g.slots.filter(func(q): return q != s).reduce(func(x, y): return y if y.p.distance_to(s.p) < x.p.distance_to(s.p) else x), "archer")
				g.towers[-1].position = tw.position + Vector2(60, 0)   # màn nào ô cũng đủ gần để trống với tới
			var paid := 0
			for r in Arts.MAX + 1:
				var had: int = g.gold
				g.learn(tw, i)
				paid += had - g.gold
			_check(tw.arts[i] == Arts.MAX and paid == a.cost.reduce(func(x, y): return x + y, 0), "%s: mua đủ ba bậc hết %d vàng" % [a.id, paid])
			# ai cũng đang đau, quái áp sát lính: chiêu nào cũng có dịp dùng
			if k == "barracks":
				tw.rally = foes[2].position
				for u in tw.soldiers:
					u.position = foes[2].position + Vector2(8, 0)
					u.home = u.position
			if a.id == "cheer":
				g.cast_ability("reinf", s.p)
			for n in 360:
				for u in g.units:
					if not u.dead and (a.id == "salve" or a.id == "cheer") and n < 3:
						u.hp = u.max_hp * 0.3
				g.step(1.0 / 30.0)
				if tw.art_n > 0:
					break
			_check(tw.art_n > 0, "%s: chiêu %s không bao giờ được dùng" % [k, a.id])
			if a.id == "geyser" or a.id == "glare":
				_check(foes.any(func(e): return e.stun_t > 0.5), "%s phải làm quái choáng" % a.id)
			if a.id == "shower":
				_check(foes.any(func(e): return e.wet_t > 3.5), "Mưa Rào phải làm quái ướt lâu")
			if a.id == "rinse":
				_check(foes[2].hush_t > 0.0, "Rửa Phép phải khóa phép của Thầy Bùa")
			var hp: float = foes.reduce(func(x, e): return x + e.hp, 0.0)
			for n in 60:
				g.step(1.0 / 30.0)
			if a.id in ["hail", "snipe", "flare", "salvo", "oil", "slam", "fog", "field", "lance"]:
				_check(foes.reduce(func(x, e): return x + e.hp, 0.0) < hp, "%s phải làm quái mất máu" % a.id)
	g.new_game()


## Quái rừng già, nước với nắng, sương mù.
func _wilds() -> void:
	var g = game
	var P = g.paths[0]
	var mid: float = P.total * 0.45
	# chậm với ướt: cái yếu không đè cái mạnh, cũng không kéo dài nó; hết cái mạnh rồi thì mới tới lượt
	_bare()
	var o = _put("orc", mid)
	o.slow(0.5, 2.0)
	o.slow(0.2, 9.0)
	o.soak(0.36, 2.0)
	o.soak(0.28, 9.0)
	_check(o.slow_k == 0.5 and o.slow_t == 2.0 and o.wet_k == 0.36 and o.wet_t == 2.0, "chậm hay ướt nhẹ không được đè cái nặng đang có")
	o.slow_t = 0.0
	o.wet_t = 0.0
	o.slow(0.2, 3.0)
	o.soak(0.28, 3.0)
	_check(o.slow_k == 0.2 and o.wet_k == 0.28, "hết cái nặng thì cái nhẹ phải có tác dụng")
	# Cọn Lũ: quái ngả khác đi chung đoạn đường cũng bị cuốn lùi
	for i in range(1, g.paths.size()):
		var Q = g.paths[i]
		if Q.pos_at(Q.total - 110.0).distance_to(P.pos_at(P.total - 110.0)) > 1.0 or Q.pos_at(Q.total - 150.0).distance_to(P.pos_at(P.total - 150.0)) > 1.0:
			continue
		_bare()
		o = g.spawn_enemy("orc", 0, i)
		o.max_hp = 1e5
		o.hp = 1e5
		o.d = Q.total - 130.0
		o._place()
		var p := {"k": "surge", "lane": 0, "d0": P.total - 100.0, "run": 150.0, "t": 0.01, "T": 0.85, "hit": [], "caught": [], "R": 60.0, "wet": 0.2, "wet_t": 2.0, "slow": 0.0, "slow_t": 0.0, "dmg": 1.0, "dtype": "water"}
		for n in 10:
			g._roll_flood(p, 1.0 / 30.0)
			p.t += 1.0 / 30.0
		_check(p.hit.has(o) and o.d < Q.total - 140.0, "Cọn Lũ phải cuốn cả quái ngả %d đi chung đường" % i)
	# Thầy Bùa không hồi máu cho cái xác đang nằm
	_bare()
	var doc = _put("shaman", mid)
	o = _put("corpse", mid + 10.0, 100.0)
	o.hurt(500.0, "true")
	var lay: float = o.hp
	doc.heal_cd = 0.0
	doc._try_heal(0.1)
	_check(o.down_t > 0.0 and o.hp == lay, "xác đang nằm thì không hồi máu được")
	# Quỷ Nhập Tràng: gục một lần rồi dậy với nửa máu, lần hai thì chết; đang cháy thì chết luôn
	_bare()
	var e = _put("corpse", mid, 100.0)
	e.hurt(500.0, "true")
	_check(not e.dead and e.down_t > 0.0 and e.under, "Quỷ Nhập Tràng gục lần đầu thì chưa chết")
	e.hurt(500.0, "true")
	_check(not e.dead, "đang nằm thì đòn thường không trúng")
	var d0: float = e.d
	for i in 60:
		g.step(1.0 / 30.0)
	_check(e.d == d0, "đang nằm thì không đi")
	for i in 30:
		g.step(1.0 / 30.0)
	_check(not e.under and is_equal_approx(e.hp, 50.0), "phải bật dậy với nửa máu, đang còn %.0f" % e.hp)
	e.hurt(500.0, "true")
	_check(e.dead, "gục lần hai là chết hẳn")
	e = _put("corpse", mid, 100.0)
	e.burn(5.0, 3.0)
	e.hurt(500.0, "true")
	_check(e.dead, "đang cháy mà gục thì không dậy được")
	# Ma Trơi: đau thì vụt lên một quãng; không cháy; nước dội đau gấp đôi. Bị rửa phép thì hết vụt
	_bare()
	for hush in [false, true]:
		e = _put("wisp", mid, 1000.0)
		var by: float = e.spd
		e.hp = 500.0
		e.blink_cd = 0.0
		if hush:
			e.hush(5.0)
		d0 = e.d
		g.step(1.0 / 30.0)
		_check((e.d - d0 > 60.0) == (not hush), "Ma Trơi %s: đi %.0f, tốc độ %.0f" % ["bị rửa phép thì thôi vụt" if hush else "phải vụt lên", e.d - d0, by])
	e.burn(50.0, 3.0)
	_check(e.burn_t <= 0.0, "Ma Trơi không bắt lửa")
	var was: float = e.hp
	e.hurt(100.0, "water")
	_check(is_equal_approx(was - e.hp, 200.0 * (1.0 - e.mres)), "nước dội Ma Trơi phải đau gấp đôi")
	# Trâu Điên: húc văng tướng chắn đường rồi chạy qua luôn; choáng lúc lấy đà thì thôi
	for dizzy in [false, true]:
		_bare()
		e = _put("bull", mid)
		e.ram_cd = 0.0
		var h = g.heroes[0]
		h.dead = false
		h.max_hp = 1e6
		h.hp = 1e6
		h.rate = 1e9
		h.position = P.pos_at(mid + 55.0)
		h.home = h.position
		g.step(1.0 / 30.0)
		_check(e.ram_wind > 0.0, "thấy quân chắn thì Trâu Điên phải lấy đà")
		if dizzy:
			e.stun(1.5)
		var hit := false
		for i in 45:
			g.step(1.0 / 30.0)
			hit = hit or h.stun_t > 0.0
		_check(hit != dizzy, "Trâu Điên %s" % ["bị choáng thì đứt đà" if dizzy else "phải húc văng tướng"])
	# nước: ướt thì chịu thêm sát thương, bị đẩy lùi, đẩy liên tiếp thì không ăn thua; trùm đứng vững
	_bare()
	e = _put("orc", mid)
	e.soak(0.28, 3.0)
	was = e.hp
	e.hurt(100.0, "true")
	_check(is_equal_approx(was - e.hp, 128.0), "quái ướt phải chịu thêm sát thương")
	d0 = e.d
	_check(e.wash(14.0, Data.BRACE) and not e.wash(14.0, Data.BRACE), "nước đẩy một cái rồi phải chờ")
	for i in 12:
		g.step(1.0 / 60.0)
	_check(e.d < d0, "nước phải đẩy lùi quái")
	_check(not _put("treant", mid).wash(14.0, Data.BRACE), "trùm không bị nước đẩy")
	# gương: bám càng lâu càng đau; đổi mục tiêu thì tính lại; sương mù thì nhìn gần hơn
	_bare()
	var tw = _post("mirror", _near_slot(), 2)
	var at: Dictionary = g.near_path(tw.position)
	e = _put("orc", at.d)
	e.path = P
	e.position = tw.position + Vector2(40, 0)
	e.spd = 0.0
	e.armor = 0.0
	e.set_process(false)
	var lost := []
	for sec in 6:
		was = e.hp
		for i in 30:
			e.position = tw.position + Vector2(40, 0)
			tw.update(1.0 / 30.0)
		lost.append(was - e.hp)
	_check(lost[0] > 5.0 and lost[5] > lost[0] * 2.0 and absf(lost[5] - tw.venom() * tw.stat("ramp") * (1.0 - e.mres)) < lost[5] * 0.15, "tia nắng phải mạnh dần tới hết cỡ: %s" % [lost])
	var clear: float = tw.range_r() / g.sight()
	g.map = g.map.duplicate()
	g.map.fog = true
	_check(is_equal_approx(tw.range_r(), clear * Data.FOG), "sương mù phải làm tầm ngắn lại")
	g.map = Levels.get_level(g.level)
	g.new_game()
	print("WILDS ok")


## Mỗi nhánh đứng một mình bắn cho tới khi có tác dụng.
func _branches() -> void:
	var g = game
	# ô đầu tiên mà trước và sau nó còn nhiều đường, để quái không kịp ra khỏi cổng
	var si := 3
	for i in range(g.slots.size() - 1, -1, -1):
		var q: Dictionary = g.near_path(g.slots[i].p)
		if q.dist < 70.0 and q.d > 150.0 and g.paths[q.path].total - q.d > 420.0:
			si = i
	for k in Data.TOWERS.keys().filter(func(x): return g.map.towers.has(x)):
		if k == "mirror" and g.map.fog:   # sương làm tầm ngắn lại, tia chưa chắc bám đủ lâu để bén lửa
			continue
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
					if e.poison_t > 0.0: seen["trúng độc"] = true
					if e.wet_t > 0.0: seen["ướt"] = true
				if not g.clouds.is_empty(): seen["dính khói"] = true
			var hurt: int = hit.size()
			_check(hurt > 0, "%s không gây sát thương" % tw.title())
			var need: String = {"mage0": "chậm", "artillery0": "cháy", "artillery1": "choáng", "drum1": "choáng", "poison0": "dính khói", "poison1": "trúng độc", "wheel0": "ướt", "wheel1": "ướt", "mirror0": "cháy", "mirror1": "chậm"}.get(k + str(b), "")
			_check(need == "" or seen.has(need), "%s phải làm quái bị %s" % [tw.title(), need])
			if k == "mage" and b == 1:
				_check(hurt >= 3, "sét phải lan")
	print("BRANCHES ok")


## Sân trống, không đợt nào tự ra, hai tướng đứng ngoài cuộc.
func _bare() -> void:
	var g = game
	g.new_game()
	g.gold = 99999
	g.countdown = -2.0
	g.spawn_queue.append({"t": 1e9, "type": "goblin", "wave": 0, "path": 0})
	for h in g.heroes:
		h.dead = true
		h.respawn = 1e9


func _put(kind: String, d: float, hp := 1e5):
	var e = game.spawn_enemy(kind, 0)
	e.d = d
	e.off = 0.0
	e.max_hp = hp
	e.hp = hp
	e._place()
	return e


## Dựng một trụ ở ô s, kể cả loại màn này không cho; lv: 0–2 = cấp, 3–4 = nhánh.
func _post(k: String, s: Dictionary, look := 0):
	var g = game
	g.gold = 99999
	var allow: Array = g.map.towers
	g.map.towers = [k]
	g.build(s, k)
	g.map.towers = allow
	for i in mini(look, 2):
		g.upgrade(s.tower)
	if look >= 3:
		g.upgrade(s.tower, look - 3)
	_check(s.tower != null and s.tower.look() == look, "dựng %s dáng %d" % [k, look])
	return s.tower


## Sân trống để thử: không tướng, không đợt quái.
func _yard() -> void:
	var g = game
	g.new_game()
	for h in g.heroes:
		h.dead = true
		h.respawn = 1e9
	g.countdown = -2.0
	g.spawn_queue.append({"t": 1e9, "type": "goblin", "wave": 0, "path": 0})


## Con quái trâu đứng im ở chỗ cách đầu đường d.
func _dummy(kind: String, path: int, d: float, hp := 1e5):
	var e = game.spawn_enemy(kind, 0, path)
	e.def = e.def.duplicate()
	e.def.spd = 0.0
	e.spd = 0.0
	e.d = d
	e.off = 0.0
	e.max_hp = hp
	e.hp = hp
	e._place()
	return e


## Bốn loại quái núi tuyết: đào đất, đóng băng trụ, che khiên, tách đôi.
func _new_foes() -> void:
	var g = game
	var P = g.paths[0]
	var mid: float = P.total * 0.5

	# Tê Tê Tinh: gặp dân quân thì chui, dưới đất không ai đụng được, qua khỏi rồi trồi lên và đánh được
	_bare()
	g.cast_ability("reinf", P.pos_at(mid))
	for u in g.units:
		if u.kind == "reinf":
			u.life = 1e9
			u.hp = 1e6
	var e = _put("digger", mid - 110.0)
	var seen := false
	var out := false
	for i in 400:
		g.step(1.0 / 30.0)
		if e.under:
			seen = true
			var hp: float = e.hp
			e.hurt(500.0, "true")
			e.stun(2.0)
			_check(e.hp == hp and e.stun_t <= 0.0 and e.blocker == null and not e.stopped, "Tê Tê Tinh dưới đất thì không trúng đòn, không bị chặn")
			_check(g.units.all(func(u): return u.dead or not u.holds(e)), "lính không được giữ con đang ở dưới đất")
		elif seen:
			out = true
			break
	_check(seen and out and e.d > mid, "Tê Tê Tinh phải chui qua hàng quân rồi trồi lên (chui=%s trồi=%s)" % [seen, out])
	var was: float = e.hp
	e.hurt(500.0, "true")
	_check(e.hp < was, "trồi lên rồi thì phải đánh được")
	_bare()
	var si := 0
	for i in g.slots.size():
		if g.near_path(g.slots[i].p).dist < g.near_path(g.slots[si].p).dist:
			si = i
	g.build(g.slots[si], "archer")
	var tw = g.slots[si].tower
	var at: Dictionary = g.near_path(tw.position)
	e = g.spawn_enemy("digger", 0, at.path)
	e.d = at.d
	e._place()
	_check(tw.targets(1) == [e], "trên mặt đất thì trụ phải nhắm được")
	e.under = true
	_check(tw.targets(1).is_empty(), "dưới đất thì trụ không nhắm được")

	# Ma Tuyết: trụ ngừng bắn vài giây rồi bắn lại, có quãng nghỉ chứ không khoá mãi
	_bare()
	g.build(g.slots[si], "archer")
	tw = g.slots[si].tower
	e = g.spawn_enemy("witch", 0, at.path)
	var dummy = g.spawn_enemy("orc", 0, at.path)
	for q in [e, dummy]:
		q.hp = 1e6
		q.max_hp = 1e6
		q.d = at.d
		q.spd = 0.0
		q._place()
	var iced := 0.0
	var fired := 0
	var last: float = tw.shot_at
	for i in 900:
		g.step(1.0 / 30.0)
		if tw.frozen_t > 0.0:
			iced += 1.0 / 30.0
			_check(tw.shot_at == last, "trụ đóng băng mà vẫn bắn")
		if tw.shot_at != last:
			last = tw.shot_at
			fired += 1
	_check(iced > e.def.freeze[1] and iced < 30.0 * 0.45 and fired >= 12, "30 giây: đóng băng %.1f giây, bắn %d phát" % [iced, fired])
	if g.map.towers.has("barracks"):
		_bare()
		g.build(g.slots[si], "barracks")
		tw = g.slots[si].tower
		var u = tw.soldiers[0]
		u.hurt(1e6)
		u.respawn = 0.2
		tw.freeze(1.0, "ice")
		for i in 15:
			g.step(1.0 / 30.0)
		_check(u.dead and not tw.freeze(1.0, "ice"), "trại đóng băng thì chưa có lính ra thay, và không bị đóng băng chồng")
		for i in 40:
			g.step(1.0 / 30.0)
		_check(not u.dead, "hết đóng băng thì lính ra lại")

	# Quỷ Khiên Băng: che đòn bắn cho con phía sau, không che đòn đánh gần, khiên vỡ thì thôi
	_bare()
	e = _put("warder", mid)
	var back = _put("goblin", mid - 40.0)
	var front = _put("goblin", mid + 40.0)
	for q in [back, front]:
		q.hurt(100.0, "true", 0.0, {"cause": "arrow"})
	_check(is_equal_approx(1e5 - front.hp, 100.0) and (1e5 - back.hp) < 35.0, "khiên chỉ che con phía sau: trước mất %.0f, sau mất %.0f" % [1e5 - front.hp, 1e5 - back.hp])
	was = back.hp
	back.hurt(100.0, "true", 0.0, {"cause": "blade"})
	_check(is_equal_approx(was - back.hp, 100.0), "đánh gần thì khiên không đỡ được")
	_check(e.look() == "warder", "còn khiên thì phải thấy khiên")
	for i in 20:
		back.hurt(100.0, "true", 0.0, {"cause": "blast"})
	was = back.hp
	back.hurt(100.0, "true", 0.0, {"cause": "arrow"})
	_check(e.ward <= 0.0 and e.look() == "warder_bare" and is_equal_approx(was - back.hp, 100.0), "khiên vỡ thì hết che và đổi hình")

	# Quỷ Hai Đầu: tách làm hai, con nhỏ không tách tiếp, không cho nhiều vàng
	_bare()
	var purse: int = g.gold
	_put("yeti", mid).hurt(1e9, "true")
	g.step(1.0 / 30.0)
	var kids: Array = g.enemies.filter(func(q): return q.kind == "yetling")
	_check(kids.size() == 2 and kids.all(func(q): return absf(q.d - mid) < 25.0), "Quỷ Hai Đầu phải tách làm hai tại chỗ, đang có %d" % kids.size())
	for q in kids:
		q.hurt(1e9, "true")
	g.step(1.0 / 30.0)
	g.step(1.0 / 30.0)
	_check(g.enemies.is_empty() and g.gold - purse <= Data.ENEMIES.yeti.gold + 2, "con nhỏ không tách tiếp, không cho thêm nhiều vàng")
	_check(["digger", "witch", "warder", "yeti"].all(func(k): return not g.menus.foe_tips(Data.ENEMIES[k]).is_empty()), "bốn con mới phải có mẹo khắc chế")
	g.new_game()
	print("NEW_FOES ok")


## Sáu trùm: vào sân thì hiện tên, còn nửa máu thì có thêm kiểu đánh riêng và báo trước.
func _rages() -> void:
	var g = game
	var P = g.paths[0]
	var mid: float = P.total * 0.45
	for kind in ["chief", "wolfking", "king", "serpent", "golem", "treant"]:
		g.mode = ""
		_bare()
		var e = _put(kind, mid)
		_check(g.banner.get("text", "") == e.def.name and g.banner.big and g.banner.life <= 2.0, "%s vào sân phải hiện tên" % kind)
		g.spawn_enemy("goblin", 0).dead = true
		e.hurt(e.max_hp * 0.4, "true")
		g.step(1.0 / 30.0)
		_check(not e.rage.on, "%s còn hơn nửa máu thì chưa nổi giận" % kind)
		e.hurt(e.max_hp * 0.2, "true")
		g.step(1.0 / 30.0)
		_check(e.rage.on and e.speed() == 0.0, "%s còn nửa máu thì phải đứng gầm" % kind)
		for i in 40:
			g.step(1.0 / 30.0)
		var h = g.heroes[0]
		h.dead = false
		h.max_hp = 1e6
		h.hp = 1e6
		h.rate = 1e9
		h.position = P.pos_at(e.d + (100.0 if kind == "wolfking" else 60.0))
		h.home = h.position
		match e.rage.q.k:
			"raise":
				var near = _put("orc", e.d - 30.0)
				var far = _put("orc", e.d + 200.0)
				near.hurt(1e9, "true")
				far.hurt(1e9, "true")
				g.step(1.0 / 30.0)
				var up: Array = g.enemies.filter(func(q): return q.raised)
				_check(up.size() == 1 and up[0].kind == e.rage.q.kind, "Vua Xương chỉ dựng dậy con gục gần mình, đang có %d" % up.size())
				up[0].hurt(1e9, "true")
				g.step(1.0 / 30.0)
				_check(g.enemies.filter(func(q): return q.raised).is_empty(), "dựng dậy một lần rồi thôi")
			"rocks", "venom":
				e.rage.cd = 0.0
				g.step(1.0 / 30.0)
				var shots: Array = g.projectiles.filter(func(p): return p.k == "rock" or p.k == "venom")
				_check(not shots.is_empty() and shots[0].t < -1.0 and shots[0].to.distance_to(h.position) < 5.0, "%s phải nhắm vào chỗ có quân và báo trước" % kind)
				var hp: float = h.hp
				for i in 30:
					g.step(1.0 / 30.0)
				_check(h.hp == hp or h.hp > hp - 80.0, "%s: đang báo trước thì chưa trúng" % kind)
				hp = h.hp
				h.hits.clear()
				for i in 120:
					g.step(1.0 / 30.0)
				_check(h.hp < hp - 30.0, "%s: đứng yên trong vòng thì phải trúng, mất %.0f" % [kind, hp - h.hp])
			"charge":
				e.rage.cd = 0.0
				g.step(1.0 / 30.0)
				_check(e.rage.wind > 0.8 and e.rage.warnings().size() > 3 and e.speed() == 0.0, "Sói Tinh phải lấy đà, có vòng báo trước")
				var d0: float = e.d
				var bit := false
				for i in 60:
					g.step(1.0 / 30.0)
					bit = bit or h.stun_t > 0.0
				_check(e.d > d0 + e.rage.q.len * 0.9 and bit, "Sói Tinh phải lao qua tướng chắn đường (đi %.0f)" % (e.d - d0))
			"roots":
				var si := 0
				for i in g.slots.size():
					if g.slots[i].p.distance_to(e.position) < g.slots[si].p.distance_to(e.position):
						si = i
				g.build(g.slots[si], g.map.towers[0])
				var tw = g.slots[si].tower
				var far: bool = tw.position.distance_to(e.position) > e.rage.q.reach
				h.position = e.position + Vector2(24, 0)
				h.home = h.position
				var hp: float = h.hp
				e.rage.cd = 0.0
				g.step(1.0 / 30.0)
				_check(e.rage.wind > 1.0 and not e.rage.warnings().is_empty() and tw.frozen_t <= 0.0, "rễ trồi lên phải báo trước")
				for i in 60:
					g.step(1.0 / 30.0)
				_check(far or tw.frozen_t > 0.0 and tw.frozen_by == "root", "rễ phải trói trụ gần đó")
				_check(h.hp < hp - 5.0, "đứng gần Mộc Tinh thì phải bị rễ quật")
			"melt":
				_check(e.armor < e.def.armor, "Hoả Thần nứt vỏ thì giáp phải giảm")
				var si := 0
				for i in g.slots.size():
					if g.slots[i].p.distance_to(e.position) < g.slots[si].p.distance_to(e.position):
						si = i
				g.build(g.slots[si], g.map.towers[0])
				var tw = g.slots[si].tower
				e.d = g.near_path(tw.position).d if g.near_path(tw.position).path == 0 else e.d
				e._place()
				h.position = e.position + Vector2(20, 0)
				h.home = h.position
				var hp: float = h.hp
				e.rage.cd = 3.0
				for i in 40:
					g.step(1.0 / 30.0)
				_check(h.hp < hp - 5.0, "đứng gần Hoả Thần thì phải nóng rát")
				e.rage.cd = 0.0
				g.step(1.0 / 30.0)
				_check(e.rage.wind > 1.0 and not e.rage.warnings().is_empty() and tw.frozen_t <= 0.0, "cú nện phải báo trước")
				for i in 60:
					g.step(1.0 / 30.0)
				_check(tw.position.distance_to(e.position) > e.rage.q.r or (tw.frozen_t > 0.0 and tw.frozen_by == "ash"), "cú nện phải làm trụ gần đó ngừng bắn")
		_check(g.menus.foe_tips(e.def).any(func(x): return x.begins_with("Còn nửa máu")), "sổ quái phải ghi giai đoạn hai của %s" % kind)
	g.mode = "endless"
	_bare()
	g.spawn_enemy("chief", 0)
	_check(not g.banner.big, "Vô tận thì chỉ hiện tên trùm gọn")
	g.mode = ""
	g.new_game()
	_check(g.banner.is_empty() and g.pools.is_empty(), "ván mới phải dọn tên trùm và vũng độc")
	g.view.settle()
	for q in g.slots:
		_check(not g.hud.BANNER.has_point(g.scr(q.p)), "tên trùm che ô xây %s" % q.p)
	print("RAGES ok")


## Trống Trận: thúc trụ bắn nhanh, nhiều trống lấy cái mạnh nhất, Trống Thúc Quân tăng sức đánh, Trống Đồng choáng rồi phải nghỉ mới choáng lại.
func _drums() -> void:
	var g = game
	_yard()
	var by_dist: Array = g.slots.duplicate()
	var a: Dictionary = g.slots[0]
	by_dist.sort_custom(func(x, y): return x.p.distance_to(a.p) < y.p.distance_to(a.p))
	var bow = _post("archer", a)
	var alone: float = bow.pace()
	_check(is_equal_approx(alone, bow.stat("rate")), "không có trống thì tốc độ như cũ")
	var near = _post("drum", by_dist[1])
	near.position = bow.position + Vector2(60, 0)   # ô xây mỗi màn mỗi khác: kéo trống lại cho chắc là trong tầm
	_check(is_equal_approx(bow.pace(), alone / (1.0 + near.haste())), "trống phải thúc trụ bắn nhanh hơn")
	var two = _post("drum", by_dist[2], 2)
	two.position = bow.position + Vector2(-60, 0)
	_check(two.haste() > near.haste() and is_equal_approx(bow.pace(), alone / (1.0 + two.haste())), "hai trống chỉ lấy cái mạnh nhất")
	_check(is_equal_approx(near.pace(), near.stat("rate")), "trống không thúc trống")
	two.position = bow.position + Vector2(two.range_r() + 5.0, 0)
	_check(is_equal_approx(bow.pace(), alone / (1.0 + near.haste())), "ngoài tầm thì không được thúc")
	g.sell(near)
	_check(is_equal_approx(bow.pace(), alone), "bán trống thì hết tác dụng")

	# Trống Thúc Quân: trụ và quân đứng gần đánh mạnh hơn, đứng ngoài tầm thì không
	var war = _post("drum", by_dist[1], 3)
	war.position = bow.position + Vector2(60, 0)
	seed(5)
	var strong: float = bow.roll()
	war.position = bow.position + Vector2(war.range_r() + 5.0, 0)
	seed(5)
	_check(is_equal_approx(strong, bow.roll() * (1.0 + war.might())) and war.might() > 0.0, "Trống Thúc Quân phải tăng sát thương trụ")
	_check(g.might_at(war.position) > 0.0 and g.might_at(bow.position) == 0.0, "quân đứng ngoài tầm trống thì không mạnh thêm")

	_yard()
	var bronze = _post("drum", g.slots[0], 4)
	var at: Dictionary = g.near_path(bronze.position)
	bronze.position = at.pos
	bronze.cd = 0.0
	var e = _dummy("orc", at.path, at.d)
	g.step(1.0 / 30.0)
	_check(e.hp < 1e5 and e.stun_t > 0.0 and e.slow_t > 0.0, "Trống Đồng phải làm đau, làm chậm và làm choáng")
	_check(e.hits[-1].cause == "drum", "sổ đòn phải ghi là trống")
	var stuns := 0
	var was: float = e.stun_t
	for i in 150:   # 5 giây
		g.step(1.0 / 30.0)
		if e.stun_t > was + 0.2:
			stuns += 1
		was = e.stun_t
	_check(stuns <= 1, "choáng vì trống phải có lúc nghỉ, 5 giây choáng %d lần" % stuns)
	print("DRUMS ok")


## Lò Thuốc Độc: xuyên giáp, ăn một phần kháng phép, không cộng dồn, chặn hồi máu, khói đọng trên đường, chết thì lây.
func _venom() -> void:
	var g = game
	_yard()
	var q: Dictionary = g.near_path(g.slots[0].p)
	var lost := {}
	for k in ["orc", "shield", "wolf"]:
		var e = _dummy(k, q.path, q.d)
		e.armor = 0.8 if k == "shield" else 0.0
		e.mres = 0.6 if k == "wolf" else 0.0
		e.poison(20.0, 2.0)
		for i in 90:
			g.step(1.0 / 30.0)
		_check(e.poison_t <= 0.0, "độc phải tan khi hết giờ")
		lost[k] = 1e5 - e.hp
		e.dead = true
	_check(absf(lost.orc - 40.0) < 2.0 and absf(lost.shield - lost.orc) < 1.0, "độc phải bỏ qua giáp: %s" % lost)
	_check(absf(lost.wolf - lost.orc * (1.0 - 0.6 * Data.POISON_RES)) < 1.0, "kháng phép chỉ đỡ được một phần độc: %s" % lost)

	var e = _dummy("orc", q.path, q.d)
	e.poison(30.0, 4.0, null, 2)
	e.poison(10.0, 9.0)
	_check(e.poison_dps == 30.0 and e.poison_t <= 4.0 and e.poison_spread == 2, "độc yếu không được đè độc mạnh")
	e.dead = true
	_yard()
	e = _dummy("orc", q.path, q.d, 1000.0)
	e.def.regen = 30.0
	e.hp = 500.0
	g.step(0.1)
	_check(e.hp > 500.0, "không có độc thì con này phải tự hồi máu")
	e.hp = 500.0
	e.poison(1.0, 5.0)
	var doc = _dummy("shaman", q.path, q.d - 20.0)
	for i in 120:
		g.step(1.0 / 30.0)
	_check(e.hp < 500.0, "trúng độc thì không hồi máu được, kể cả nhờ Pháp Sư: %s" % e.hp)

	# khói độc: đứng trong mới trúng, tan đúng giờ, bán trụ giữa chừng không được hỏng
	_yard()
	var vat = _post("poison", g.slots[0], 3)
	e = _dummy("orc", q.path, q.d)
	var far = _dummy("orc", q.path, q.d + 300.0 if q.d + 400.0 < g.paths[q.path].total else q.d - 300.0)
	vat.position = q.pos
	vat.cd = 0.0
	for i in 40:
		g.step(1.0 / 30.0)
	_check(g.clouds.size() == 1 and e.poison_t > 0.0 and e.poison_by == vat, "khói độc phải làm quái trúng độc và nhớ trụ gây ra")
	_check(far.position.distance_to(e.position) < 80.0 or far.poison_t <= 0.0, "đứng ngoài khói thì không sao")
	g.sell(vat)
	var hp: float = e.hp
	for i in 30 * 9:
		g.step(1.0 / 30.0)
	_check(g.clouds.is_empty() and e.poison_t <= 0.0 and e.hp < hp, "bán lò rồi thì khói và độc tan dần đúng giờ")

	# Cổ Độc: ném trúng, con chết thì lây sang con gần, độc yếu dần, chỉ lây chừng ấy con
	_yard()
	var hex = _post("poison", g.slots[0], 4)
	hex.position = q.pos
	hex.cd = 0.0
	var first = _dummy("orc", q.path, q.d, 30.0)
	var rest := []
	for i in 5:
		rest.append(_dummy("orc", q.path, q.d - 8.0 - i * 6.0))
	hex.aim = 0
	var n := 0
	while not first.dead and n < 150:
		g.step(1.0 / 30.0)
		n += 1
	_check(first.dead and first.end.cause == "poison", "độc phải giết được quái")
	var sick: Array = rest.filter(func(x): return x.poison_t > 0.0 and is_equal_approx(x.poison_dps, hex.venom() * Data.SPREAD_KEEP))
	_check(sick.size() == int(hex.stat("spread")) and sick.all(func(x): return x.poison_by == hex), "Cổ Độc phải lây sang đúng %d con, đang %d" % [hex.stat("spread"), sick.size()])

	# lò cấp thường: con đã đủ độc thì ném sang con chưa trúng
	_yard()
	var pot = _post("poison", g.slots[0])
	pot.position = q.pos
	var x = _dummy("orc", q.path, q.d)
	var y = _dummy("orc", q.path, q.d - 15.0)
	_check(pot.targets(1) == [x], "chưa con nào trúng thì ném con đi trước")
	x.poison(pot.venom(), 5.0, pot)
	_check(pot.targets(1) == [y], "con đã trúng độc rồi thì ném con khác")
	g.new_game()
	print("VENOM ok")
