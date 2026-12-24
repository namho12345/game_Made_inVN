extends SceneTree
## Cho bot chơi thử từng màn bằng vàng thật để tìm độ trâu của quái (hp) hợp với vị trí của màn đó.
##   godot --headless --path . --script res://tools/tune_levels.gd -- 0 1 2 > log.txt      (số thứ tự màn, từ 0)
##   python tools/make_levels.py --hp log.txt                                               (ghi kết quả vào dữ liệu)
## Thêm chữ "xem" để chỉ chơi thử với độ trâu đang có, không chỉnh.
## Thêm "tru" để dồn hết điểm vào trụ thay vì tướng, "chia" để chia đôi: ba kiểu phải ngang sức nhau.
## Thêm "cu" để bot chỉ dùng bốn loại trụ đầu, "trong" / "doc" để thêm đúng một loại trụ mới, "n0" / "n1" để ép nhánh của trụ mới:
## có trụ mới phải ngang hoặc hơn nhẹ so với "cu".
## Thêm "suc" để in ra quái trâu gấp mấy lần thì bot còn giữ được nửa số mạng (số càng lớn, đội hình càng mạnh); "day": đủ vàng ngay từ đầu, so các nhánh cuối.
## Thêm "xem kho" để thử mức Khó, "xem vo_tan" để xem trụ được tới đợt mấy; hai kiểu này tính là tướng đã nâng gần hết.

const Data = preload("res://scripts/data.gd")
const Levels = preload("res://scripts/levels.gd")
const Heroes = preload("res://scripts/heroes.gd")
const SEEDS := 6

var game
var todo: Array = []
var only_look := false
var mode := ""
var split := 0.0   # phần điểm dành cho trụ
var skip: Array = []   # loại trụ bot không được xây
var limit := false
var rich := false
var force := -1        # ép nhánh của trụ mới
var frame := 0


func _initialize() -> void:
	load("res://scripts/save.gd").enabled = false
	for a in OS.get_cmdline_user_args():
		if a == "xem":
			only_look = true
		elif a == "tru" or a == "chia":
			split = 1.0 if a == "tru" else 0.5
		elif a == "cu" or a == "trong" or a == "doc":
			skip = {"cu": ["drum", "poison"], "trong": ["poison"], "doc": ["drum"]}[a]
		elif a == "n0" or a == "n1":
			force = int(a[1])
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
		game.start_level(todo[0])
	elif frame == 4:
		_tune(todo.pop_front())
		frame = 0
	return false


## Bot nên còn bao nhiêu phần mạng: màn đầu gần như trọn vẹn, càng về sau càng sát.
func _goal(i: int) -> float:
	return lerpf(0.97, 0.6, minf(i / 29.0, 1.0))


func _tune(i: int) -> void:
	var m: Dictionary = game.map
	# người chơi tới màn này thường có khoảng 2,5 sao mỗi màn trước đó, chia đều cho hai tướng
	var points := roundi(i * 2.5) if mode == "" else 80
	game.save.stars = {"__thu": points}
	var tower_points := int(points * split)
	game.save.perks = _spread_perks(m.towers, tower_points)
	game.save.ranks = Heroes.spread(game.save.heroes, points - tower_points)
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
		for k in 7:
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
	var lo := 0.45
	var hi := maxf(2.6, m.hp * 1.5)
	var best := {}
	for k in 7:
		m.hp = snappedf((lo + hi) / 2.0 if k > 0 else m.hp, 0.01)
		var r := _score(0)
		r.hp = m.hp
		r.off = absf(r.left - _goal(i)) + (1.0 if r.wins < SEEDS else 0.0)
		if best.is_empty() or r.off < best.off:
			best = r
		if r.off < 0.03:
			break
		if r.left > _goal(i) and r.wins == SEEDS:
			lo = m.hp
		else:
			hi = m.hp
	# màn vẽ tay: tự chép số vào scripts/levels.gd, make_levels.py chỉ ghi màn sinh sẵn
	print(("HP" if m.made < 0 else "TAY") + " %s %.2f man=%d thang=%d/%d mang=%.0f%% dich=%.0f%% guc=%.1f" % [m.id, best.hp, i + 1, best.wins, SEEDS, best.left * 100.0, _goal(i) * 100.0, best.falls])


## Nâng đều các loại trụ của màn, bậc rẻ nhất trước.
func _spread_perks(kinds: Array, points: int) -> Dictionary:
	var out := {}
	for k in kinds:
		out[k] = [0, 0, 0]
	for r in range(1, Data.PERK_MAX + 1):
		for i in 3:
			for k in kinds:
				if points < r:
					return out
				points -= r
				out[k][i] = r
	return out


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
	var usable := func(k): return g.map.towers.has(k) and not skip.has(k)
	var kinds := ["archer", "mage", "barracks", "archer", "artillery", "mage", "archer", "barracks", "mage", "artillery", "archer", "mage"].filter(usable)
	if usable.call("poison"):
		for i in [3, 8]:
			kinds.insert(i, "poison")
	if usable.call("drum"):   # trống đặt ở ô có nhiều ô khác quanh nó, xây sau khi đã có bốn trụ
		var near := func(q): return order.filter(func(s): return s != q and s.p.distance_to(q.p) < 135.0).size()
		var best = order[4]
		for q in order.slice(4):
			if near.call(q) > near.call(best):
				best = q
		order.erase(best)
		order.insert(4, best)
		kinds.insert(4, "drum")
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
		if e.dead or e.flying or e.d < 60.0:
			continue
		if best == null or e.boss or (not best.boss and e.left() < best.left()):
			best = e
	if best == null:
		return
	for h in g.heroes:
		if not h.can_cast():
			continue
		var s: Dictionary = h.hdef.skills[0]
		if s.aim > 0.0:
			h.cast(best.position)
		elif g.enemies.filter(func(e): return not e.dead and not e.flying and e.position.distance_to(h.position) < s.r).size() >= 2:
			h.cast(h.position)
	if g.cd.meteor <= 0.0:
		g.cast_ability("meteor", best.position)
	if g.cd.reinf <= 0.0:
		g.cast_ability("reinf", best.path.pos_at(best.d + 30.0))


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
			else:
				var aid: bool = s.tower.kind == "drum" or s.tower.kind == "poison"
				g.upgrade(s.tower, force if aid and force >= 0 else (0 if s.tower.kind == "barracks" or s.tower.kind == "drum" else 1))
			return
