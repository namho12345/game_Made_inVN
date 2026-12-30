extends RefCounted
## Thành tựu: điều kiện, tiến độ và điểm thưởng. Tiến độ luôn tính từ số liệu trong save.gd nên save cũ mở ra là tính lại được.

const Data = preload("res://scripts/data.gd")
const Levels = preload("res://scripts/levels.gd")
const Heroes = preload("res://scripts/heroes.gd")
const Bond = preload("res://scripts/bond.gd")

## [mã, tên, mốc (0: tính theo dữ liệu game, xem _goal), điểm nâng cấp được thưởng]
const LIST := [
	["win5", "Thắng 5 màn", 5, 0],
	["win15", "Thắng 15 màn", 15, 0],
	["win_all", "Thắng tất cả các màn", 0, 1],
	["star10", "Đạt 3 sao ở 10 màn", 10, 1],
	["star_all", "Đạt 3 sao ở tất cả các màn", 0, 1],
	["hard5", "Thắng 5 màn mức Khó", 5, 0],
	["hard20", "Thắng 20 màn mức Khó", 20, 1],
	["kill100", "Giết 100 quái", 100, 0],
	["kill1000", "Giết 1000 quái", 1000, 0],
	["kill5000", "Giết 5000 quái", 5000, 1],
	["boss_all", "Giết đủ các loại trùm", 0, 1],
	["boss25", "Giết 25 trùm", 25, 0],
	["clean1", "Thắng 1 màn không mất mạng", 1, 0],
	["clean10", "Thắng 10 màn không mất mạng", 10, 1],
	["wave20", "Tới đợt 20 ở Vô tận", 20, 0],
	["wave35", "Tới đợt 35 ở Vô tận", 35, 1],
	["heroes", "Thắng với cả 5 tướng", 0, 0],
	["awake", "Thắng màn trùm, không tướng nào ngất", 1, 0],
	["forms", "Xây đủ các nhánh cuối của trụ", 0, 1],
	["one", "Thắng màn 10 trở lên, chỉ xây 1 loại trụ", 1, 1],
	["dare1", "Thắng 1 thử thách ngày", 1, 0],
	["dare7", "Thắng 7 thử thách ngày", 7, 1],
	["hunt3", "Săn trùm: hạ liền 3 con", 3, 1],
	["hunt6", "Săn trùm: hạ đủ 6 con", 6, 2],
	["no_spell", "Thắng màn trùm, không dùng chiêu nào của mình", 1, 0],
	["bonds", "Dùng đủ các kiểu ăn ý của nhà", 0, 0],
]


static func points_of(id: String) -> int:
	for q in LIST:
		if q[0] == id:
			return q[3]
	return 0


## Tổng điểm thưởng của các thành tựu trong `got`.
static func bonus(got: Dictionary) -> int:
	return LIST.reduce(func(a, q): return a + (q[3] if got.has(q[0]) else 0), 0)


static func bosses() -> Array:
	return Data.ENEMIES.keys().filter(func(k): return Data.ENEMIES[k].get("boss", false))


static func _goal(id: String) -> int:
	match id:
		"win_all", "star_all":
			return Levels.count()
		"boss_all":
			return bosses().size()
		"heroes":
			return Heroes.ORDER.size()
		"forms":
			return Data.TOWERS.size() * 2
		"bonds":
			return Bond.LIST.size()
	return 1


## Số màn thỏa điều kiện ok(i).
static func _levels(ok: Callable) -> int:
	return range(Levels.count()).filter(ok).size()


## Tiến độ [đang có, cần có] của thành tựu q (một dòng trong LIST).
static func progress(sv, q: Array) -> Array:
	var goal: int = q[2] if q[2] > 0 else _goal(q[0])
	var have := 0
	match q[0]:
		"win5", "win15", "win_all":
			have = _levels(func(i): return sv.stars_of(i) > 0)
		"star10", "star_all":
			have = _levels(func(i): return sv.stars_of(i) >= 3)
		"hard5", "hard20":
			have = _levels(sv.hard_won)
		"kill100", "kill1000", "kill5000":
			have = sv.kills
		"boss_all":
			have = bosses().filter(func(k): return sv.bosses.has(k)).size()
		"boss25":
			have = sv.bosses.values().reduce(func(a, n): return a + n, 0)
		"clean1", "clean10":
			have = sv.clean.size()
		"wave20", "wave35":
			have = range(Levels.count()).reduce(func(a, i): return maxi(a, sv.best_of(i)), 0)
		"dare1", "dare7":
			have = sv.dares.size()
		"hunt3", "hunt6":
			have = sv.hunt.n
		"heroes":
			have = Heroes.ORDER.filter(func(id): return sv.won_with.has(id)).size()
		"forms":
			for k in Data.TOWERS:
				for b in 2:
					have += 1 if sv.forms.has("%s_%d" % [k, b]) else 0
		"bonds":
			have = Bond.LIST.keys().filter(func(id): return sv.deeds.has("an_y_" + id)).size()
		_:
			have = 1 if sv.deeds.has(q[0]) else 0
	if sv.feats.has(q[0]):   # đã đạt thì giữ, kể cả khi sau này game thêm màn
		have = goal
	return [mini(have, goal), goal]


## Ghi nhận những thành tựu vừa đủ điều kiện, trả về các dòng mới đạt.
static func sweep(sv) -> Array:
	var out := []
	for q in LIST:
		if sv.feats.has(q[0]):
			continue
		var p := progress(sv, q)
		if p[0] >= p[1]:
			out.append(q)
	for q in out:
		sv.feats[q[0]] = true
	if not out.is_empty():
		sv.store()
	return out


## Ván vừa thắng: ghi những thứ chỉ biết được lúc này.
static func won(g) -> void:
	var sv = g.save
	var m: Dictionary = g.map
	for h in g.heroes:
		sv.won_with[h.hid] = true
	if g.retried:   # thua rồi đánh lại từ giữa trận thì không tính các thành tựu đòi thắng gọn một mạch
		sv.store()
		return
	if g.lives == m.lives:
		sv.clean[m.id] = true
	if m.num >= 10 and g.stats.built.size() == 1:
		sv.deeds.one = true
	if m.boss and g.stats.faints == 0:
		sv.deeds.awake = true
	if m.boss and g.stats.spells == 0:
		sv.deeds.no_spell = true
	sv.store()


## Mở tệp lưu có từ trước khi có thành tựu: suy ra số quái và trùm chắc chắn đã giết từ số sao của từng màn, rồi ghi nhận luôn.
## Màn thắng n sao thì còn ít nhất star_lives(n) mạng, nên số quái lọt thành không thể quá số mạng đã mất.
static func catch_up(sv) -> void:
	if sv.kills < 0:
		sv.kills = 0
		for i in Levels.count():
			var n: int = sv.stars_of(i)
			if n == 0:
				continue
			var m: Dictionary = Levels.get_level(i)
			var spare: int = m.lives - star_lives(m.lives, n)
			var all := -spare
			for w in m.waves:
				for q in w:
					all += q.n
					var d: Dictionary = Data.ENEMIES[q.t]
					if d.get("boss", false) and d.life > spare:
						sv.bosses[q.t] = int(sv.bosses.get(q.t, 0)) + q.n
			sv.kills += maxi(0, all)
	sweep(sv)


## Phải giữ được ít nhất bao nhiêu mạng để có n sao.
static func star_lives(lives: int, n: int) -> int:
	return 1 if n <= 1 else ceili(lives * (0.9 if n == 3 else 0.5))
