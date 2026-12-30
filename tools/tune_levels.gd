extends SceneTree
## Cho bot chơi thử từng màn bằng vàng thật để tìm độ trâu của quái (hp) hợp với vị trí của màn đó.
##   godot --headless --path . --script res://tools/tune_levels.gd -- 0 1 2 > log.txt      (số thứ tự màn, từ 0)
##   python tools/make_levels.py --hp log.txt                                               (ghi kết quả vào dữ liệu)
## Thêm chữ "xem" để chỉ chơi thử với độ trâu đang có, không chỉnh.
## Bot mang bộ nhà gợi ý của màn. Thêm "bo=archer,mage,spike" để ép đúng bộ đó, "n0" / "n1" để ép nhánh của mọi trụ, "khong_chieu" để bot không mua chiêu trụ.
## Thêm "suc" để in ra quái trâu gấp mấy lần thì bot còn giữ được nửa số mạng (số càng lớn, đội hình càng mạnh); "day": đủ vàng ngay từ đầu, so các nhánh cuối.
## Thêm "xem kho" để thử mức Khó, "xem vo_tan" để xem trụ được tới đợt mấy; hai kiểu này tính là tướng đã nâng gần hết.
## "luat=bat,few 11 17": thử thách ngày với các luật đó ở màn 11, 17. "san 9 17 49": săn trùm khi người chơi đã thắng chừng ấy màn.

const Data = preload("res://scripts/data.gd")
const Levels = preload("res://scripts/levels.gd")
const Heroes = preload("res://scripts/heroes.gd")
const Arts = preload("res://scripts/arts.gd")
const Spells = preload("res://scripts/spells.gd")
const Dare = preload("res://scripts/dare.gd")
const SEEDS := 6

var game
var todo: Array = []
var only_look := false
var mode := ""
var only: Array = []   # bộ nhà ép dùng, rỗng là lấy bộ gợi ý
var arts := true
var limit := false
var rich := false
var force := -1        # ép nhánh
var frame := 0
var laws: Array = []
var hunting := false
var over := {}   # số thử của săn trùm và thử thách: hp, hp_step, gold, gap đè lên của màn; x nhân thêm độ trâu


func _initialize() -> void:
	load("res://scripts/save.gd").enabled = false
	for a in OS.get_cmdline_user_args():
		if a == "xem":
			only_look = true
		elif a.begins_with("bo="):
			only = Array(a.substr(3).split(","))
		elif a == "khong_chieu":
			arts = false
		elif a == "n0" or a == "n1":
			force = int(a[1])
		elif a.begins_with("luat="):
			laws = Array(a.substr(5).split(",")) if a != "luat=het" else Dare.RULES.keys()
		elif a.contains("=") and a.get_slice("=", 0) in ["hp", "hp_step", "gold", "gap"]:
			over[a.get_slice("=", 0)] = float(a.get_slice("=", 1))
		elif a == "san":
			hunting = true
		elif a == "suc":
			limit = true
		elif a == "day":
			rich = true
		elif a == "kho" or a == "vo_tan":
			mode = "hard" if a == "kho" else "endless"
		else:
			todo.append(int(a))
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)


func _process(_d: float) -> bool:
	if game.menus == null or game.loading:
		return false
	frame += 1
	if frame == 1:
		if todo.is_empty():
			quit(0)
			return true
		game.start_level(todo[0] if not hunting else Levels.index_of(Dare.ARENA))
	elif frame == 4:
		_tune(todo.pop_front())
		frame = 0
	return false


## Bot nên còn bao nhiêu phần mạng: màn đầu gần như trọn vẹn, càng về sau càng sát.
func _goal(i: int) -> float:
	return lerpf(0.97, 0.6, minf(i / 29.0, 1.0))


func _tune(i: int) -> void:
	if hunting or not laws.is_empty():
		_odd(i)
		return
	var m: Dictionary = Levels.get_level(i)
	game.kit = Levels.kit(m, {"towers": only} if not only.is_empty() else null)
	# người chơi tới màn này thường có khoảng 2,5 sao mỗi màn trước đó: một phần tư cho chiêu, còn lại chia đều cho hai tướng
	var points := roundi(i * 2.5) if mode == "" else 80
	game.save.stars = {"__thu": points}
	game.save.spells = Spells.spread(game.kit.spells, points / 4)
	game.save.ranks = Heroes.spread(game.save.heroes, points - points / 4)
	game.mode = mode
	if mode == "endless":
		var far := []
		for sd in SEEDS:
			_play(sd)
			far.append(game.wave)
		print("XEM %s man=%d vo_tan co_san=%d tru_toi=%s" % [m.id, i + 1, m.waves.size(), far])
		return
	if limit:
		var base: float = m.hp
		var a := 0.6
		var b := 3.0 if not rich else 12.0
		for k in 5:
			m.hp = base * sqrt(a * b)
			if _score(10, 4).left >= 0.5:
				a = sqrt(a * b)
			else:
				b = sqrt(a * b)
		m.hp = base
		print("SUC %s man=%d x%.2f" % [m.id, i + 1, sqrt(a * b)])
		return
	if only_look:
		var r := _score(10)
		print("XEM %s man=%d hp=%.2f thang=%d/%d mang=%.0f%% guc=%.1f" % [m.id, i + 1, m.hp, r.wins, SEEDS, r.left * 100.0, r.falls])
		return
	# màn sinh sẵn có trần độ trâu (make_levels.py cũng cắt ở đúng chỗ này), vượt trần thì khỏi thử
	var top: float = snappedf(1.3 + 0.07 * i, 0.01) if m.made < 0 else 9.0
	var lo := 0.45
	var hi := minf(maxf(2.6, m.hp * 1.6), top)
	var best := {}
	for k in 6:
		m.hp = snappedf((lo + hi) / 2.0 if k > 0 else m.hp, 0.01)
		var r := _score(0)
		r.hp = m.hp
		r.off = absf(r.left - _goal(i)) + (1.0 if r.wins < SEEDS else 0.0)
		if best.is_empty() or r.off < best.off:
			best = r
		var easy: bool = r.left > _goal(i) and r.wins == SEEDS
		if r.off < 0.05 or hi - lo < 0.06 or (easy and m.hp >= top - 0.01):
			break
		if easy:
			lo = m.hp
			if k == 0:   # màn đang quá dễ: thử luôn mức trần
				hi = minf(hi, m.hp * 1.6)
		else:
			hi = m.hp
	# màn vẽ tay: tự chép số vào scripts/levels.gd, make_levels.py chỉ ghi màn sinh sẵn
	print(("HP" if m.made < 0 else "TAY") + " %s %.2f man=%d thang=%d/%d mang=%.0f%% dich=%.0f%% guc=%.1f" % [m.id, best.hp, i + 1, best.wins, SEEDS, best.left * 100.0, _goal(i) * 100.0, best.falls])


## Thử thách ngày, săn trùm: người chơi đã thắng tới màn i, mang bộ nhà gợi ý.
func _odd(i: int) -> void:
	var points := roundi(i * 2.5)
	for law in (["san"] if hunting else [""] + laws):
		game.save.stars = {}
		for k in i:
			game.save.stars[Levels.get_level(k).id] = 3
		game.mode = "hunt" if hunting else ("daily" if law != "" else "")
		game.dare = Dare.hunt(game.save) if hunting else {"day": "2026-01-01", "id": Levels.get_level(i).id, "rule": law, "far": 0}
		game.kit = Levels.kit(game.base())
		game.save.spells = Spells.spread(game.kit.spells, points / 4)
		game.save.ranks = Heroes.spread(game.save.heroes, points - points / 4)
		if hunting:
			var got := []
			var time := 0.0
			for sd in SEEDS:
				_play(sd)
				got.append(game.felled)
				time += game.t / SEEDS
			print("SAN da_thang=%d nha=%s ha=%s tb %.0f giay" % [i, game.kit.towers, got, time])
		elif limit:   # quái trâu gấp mấy lần nữa thì bot còn giữ được nửa số mạng
			var a := 0.5
			var b := 4.5
			for k in 5:
				over.x = sqrt(a * b)
				if _score(10, 3).left >= 0.5:
					a = over.x
				else:
					b = over.x
			over.erase("x")
			print("SUC %-6s man=%d x%.2f" % [law if law != "" else "goc", i + 1, sqrt(a * b)])
		else:
			var r := _score(10, 4)
			print("LUAT %-6s man=%d thang=%d/4 mang=%.0f%% guc=%.1f" % [law if law != "" else "goc", i + 1, r.wins, r.left * 100.0, r.falls])


func _score(from: int, n := SEEDS) -> Dictionary:
	var r := {"wins": 0, "left": 0.0, "falls": 0.0}
	for sd in n:
		var q := _play(from + sd)
		r.wins += int(q.win)
		r.left += q.left / n
		r.falls += float(q.falls) / n
	return r


func _play(sd: int) -> Dictionary:
	var g = game
	g.new_game()
	for k in over:
		if k == "x":
			g.map = g.map.duplicate()
			g.map.hp *= over.x
		elif k == "gold":
			g.gold = int(over.gold)
		else:
			g.map[k] = over[k]
	seed(sd)
	var order: Array = g.slots.duplicate()
	var cov := {}
	for q in order:
		var c := 0.0
		for w in g.paths:
			for k in range(0, int(w.total), 20):
				c += 1.0 if w.pos_at(k).distance_to(q.p) < 130.0 else 0.0
		cov[q.p] = c
	order.sort_custom(func(a, b): return cov[a.p] > cov[b.p])
	var usable := func(k): return g.map.towers.has(k)
	var kinds := ["archer", "mage", "barracks", "archer", "artillery", "mage", "archer", "barracks", "mage", "artillery", "archer", "mage"].filter(usable)
	for q in [["poison", 3], ["spike", 1], ["kite", 2], ["wheel", 2], ["mirror", 3]]:
		if usable.call(q[0]):
			for i in [q[1], q[1] + 5]:
				kinds.insert(mini(i, kinds.size()), q[0])
	if usable.call("drum"):   # trống đặt ở ô có nhiều ô khác quanh nó, xây sau khi đã có bốn trụ
		var near := func(q): return order.filter(func(s): return s != q and s.p.distance_to(q.p) < 135.0).size()
		var best = order[4]
		for q in order.slice(4):
			if near.call(q) > near.call(best):
				best = q
		order.erase(best)
		order.insert(4, best)
		kinds.insert(mini(4, kinds.size()), "drum")
	if rich:
		g.gold = 99999
		for i in order.size() * 5:
			_spend(order, kinds)
		g.gold = 0
	var was := false
	var falls := 0
	var n := 0
	while not g.win and not g.over and n < 60000:
		if n % 30 == 0:
			_spend(order, kinds)
		if g.wave == 0 and n > 60:
			g.start_wave()
		if n % 15 == 0:
			_cast()
		if not g.luck.is_empty():
			g.take_luck(g.luck[randi() % g.luck.size()])
		g.step(1.0 / 30.0)
		n += 1
		var down: bool = g.heroes.any(func(h): return h.dead)
		falls += int(down and not was)
		was = down
	return {"win": g.win, "left": float(g.lives) / g.map.lives, "falls": falls}


func _cast() -> void:
	var g = game
	var best = null
	for e in g.enemies:
		if e.dead or e.d < 60.0:
			continue
		if best == null or e.boss or (not best.boss and e.left() < best.left()):
			best = e
	if best == null:
		return
	for id in g.spells():
		if g.cd[id] > 0.0:
			continue
		var at: Vector2 = best.position
		match id:
			"reinf":
				at = best.path.pos_at(best.d + 30.0)
			"horn":
				if g.enemies.size() < 6 and not best.boss:
					continue
			"herbs":
				var hurt: Array = g.units.filter(func(u): return not u.dead and u.hp < u.max_hp * 0.5)
				if hurt.size() < 2:
					continue
				at = hurt[0].position
		g.cast_ability(id, at)


func _spend(order: Array, kinds: Array) -> void:
	var g = game
	var built := 0
	for s in order:
		built += int(s.tower != null)
	if built < 4 or (built < order.size() and randf() < 0.3):
		for i in order.size():
			if order[i].tower == null:
				g.build(order[i], kinds[i % kinds.size()])
				return
	for s in order:
		if s.tower != null and s.tower.branch < 0:
			if s.tower.level < 2:
				g.upgrade(s.tower)
			elif force >= 0:
				g.upgrade(s.tower, force)
			else:
				g.upgrade(s.tower, 0 if s.tower.kind in ["barracks", "drum", "spike", "kite", "mirror"] else 1)
			return
	if not arts:
		return
	# hết trụ để nâng thì mua chiêu, trụ nào ít chiêu mua trước
	var pick = null
	for s in order:
		if s.tower != null and s.tower.arts.min() < Arts.MAX and (pick == null or _sum(s.tower) < _sum(pick)):
			pick = s.tower
	if pick != null:
		g.learn(pick, pick.arts.find(pick.arts.min()))


static func _sum(tw) -> int:
	return tw.arts.reduce(func(a, b): return a + b, 0)
