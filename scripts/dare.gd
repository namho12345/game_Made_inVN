extends RefCounted
## Thử thách mỗi ngày và Săn trùm: lấy một màn có sẵn rồi đổi luật, không phải vẽ màn mới.
## Hai kiểu chơi này là hai giá trị của game.mode; game.dare ghi ván này thuộc ngày nào, màn nào, luật gì (hoặc mang những nhà gì đi săn).

const Data = preload("res://scripts/data.gd")
const Levels = preload("res://scripts/levels.gd")

const MODES := ["daily", "hunt"]
## Thắng tới màn này (đếm từ 1) thì mở.
const DAILY_FROM := 5
const HUNT_FROM := 10
## Thử thách không rơi vào mấy màn đầu: ít nhà quá, luật nào cũng như nhau.
const EASIEST := 3

## Luật của ngày: tên, lời giải thích, và những thứ bị đổi:
## hp độ trâu · haste tốc độ · many số con · pay vàng mỗi con · gold vàng đầu trận · lives · gap · night · storm.
const RULES := {
	"bat": {"name": "Đêm dơi", "about": "Trời tối mịt, chỉ toàn Dơi Quỷ kéo tới.", "hp": 1.45, "night": true},
	"few": {"name": "Ba loại nhà", "about": "Chỉ được xây ba loại nhà cho sẵn.", "hp": 1.1},
	"fast": {"name": "Quái cuồng chân", "about": "Quái chạy nhanh hơn 35%.", "haste": 1.35, "hp": 0.95},
	"mob": {"name": "Kéo cả đàn", "about": "Quái đông gấp rưỡi, mỗi con yếu hơn một chút.", "many": 1.5, "hp": 0.88, "pay": 0.7},
	"giant": {"name": "Ít mà trâu", "about": "Số quái còn một nửa, máu gấp đôi.", "many": 0.5, "hp": 2.0, "pay": 1.9},
	"bare": {"name": "Tay không", "about": "Không được mang chiêu nào.", "hp": 0.85, "gold": 1.2},
	"thin": {"name": "Thành sắp vỡ", "about": "Thành chỉ còn 5 mạng.", "lives": 5},
	"storm": {"name": "Đêm giông", "about": "Mưa trắng trời, sét giáng xuống quái. Bù lại quái trâu hơn.", "night": true, "storm": true, "hp": 1.2},
	"rush": {"name": "Không kịp thở", "about": "Chỉ nghỉ 5 giây giữa hai đợt.", "gap": 5.0, "gold": 1.25, "hp": 1.1},
	"rich": {"name": "Đánh lớn", "about": "Vàng đầu trận gấp đôi, quái trâu hơn hẳn.", "gold": 2.0, "hp": 1.65},
}
## Người chơi đã đi xa hơn màn được chọn bao nhiêu màn thì quái trâu thêm bấy nhiêu lần chừng này.
const FAR := 0.012

## Săn trùm: sáu con trùm nối đuôi nhau trong một đêm giông ở màn này, mỗi đợt một con, con sau trâu hơn con trước.
const ARENA := "v1_10"
const HUNT := [
	[{"t": "bat", "n": 8, "i": 1.0, "d": 0.0, "p": [1, 2]}, {"t": "chief", "n": 1, "i": 1.0, "d": 5.0, "p": 0}],
	[{"t": "wolf", "n": 14, "i": 0.7, "d": 0.0, "p": [0, 1, 2]}, {"t": "wolfking", "n": 1, "i": 1.0, "d": 6.0, "p": 1}],
	[{"t": "orc", "n": 10, "i": 1.2, "d": 0.0, "p": [0, 2]}, {"t": "king", "n": 1, "i": 1.0, "d": 6.0, "p": 0}],
	[{"t": "drowned", "n": 12, "i": 1.1, "d": 0.0, "p": [0, 1, 2]}, {"t": "serpent", "n": 1, "i": 1.0, "d": 6.0, "p": 1}],
	[{"t": "imp", "n": 14, "i": 0.9, "d": 0.0, "p": [0, 1, 2]}, {"t": "golem", "n": 1, "i": 1.0, "d": 6.0, "p": 0}],
	[{"t": "corpse", "n": 12, "i": 1.1, "d": 0.0, "p": [0, 1, 2]}, {"t": "treant", "n": 1, "i": 1.0, "d": 7.0, "p": 0}],
]
const HUNT_GOLD := 1500
const HUNT_HP := 0.58
const HUNT_STEP := 0.12
const HUNT_GAP := 26.0

## Test đặt ngày khác vào đây; rỗng là lấy ngày của máy.
static var clock := ""


static func today() -> String:
	return clock if clock != "" else Time.get_date_string_from_system()


static func _day_no(day: String) -> int:
	return int(Time.get_unix_time_from_datetime_string(day) / 86400)


## Đã thắng mấy ngày liền, tính tới hôm nay; hôm nay chưa đánh thì chuỗi tới hôm qua vẫn còn.
static func streak(won: Dictionary) -> int:
	var n := _day_no(today())
	var i := 0 if won.has(today()) else 1
	var out := 0
	while won.has(_day(n - i)):
		out += 1
		i += 1
	return out


## Bảy ngày gần nhất, hôm nay ở cuối: [[thứ (0 là Chủ nhật), đã thắng]].
static func week(won: Dictionary) -> Array:
	var n := _day_no(today())
	return range(n - 6, n + 1).map(func(d): return [(d + 4) % 7, won.has(_day(d))])


static func _day(n: int) -> String:
	return Time.get_date_string_from_unix_time(n * 86400)


## Hôm nay đánh màn nào với luật nào. Chọn trong các màn đã thắng, một lần cho cả ngày (thắng thêm màn mới cũng không đổi).
## Rỗng nếu chưa mở.
static func daily(sv) -> Dictionary:
	if not daily_open(sv):
		return {}
	var q: Dictionary = sv.dare
	if q.get("day") == today() and RULES.has(q.get("rule")) and Levels.index_of(str(q.get("id"))) >= 0:
		return q
	var n := _day_no(today())
	var rule: String = RULES.keys()[posmod(n * 7 + 3, RULES.size())]   # mười ngày liền không trùng luật
	var rng := RandomNumberGenerator.new()
	rng.seed = n * 7919
	var list := range(EASIEST, Levels.count()).filter(func(i): return sv.stars_of(i) > 0 and _fits(rule, Levels.get_level(i)))
	if list.is_empty():
		list = [EASIEST]
	var i: int = list[rng.randi() % list.size()]
	sv.dare = {"day": today(), "id": Levels.get_level(i).id, "rule": rule, "far": sv.open_count() - 1 - i}
	sv.store()
	return sv.dare


## Mưa giông thì không hợp với tuyết và núi lửa.
static func _fits(rule: String, m: Dictionary) -> bool:
	return rule != "storm" or not m.theme in [2, 4]


static func daily_open(sv) -> bool:
	return sv.open_count() > DAILY_FROM


static func hunt_open(sv) -> bool:
	return sv.open_count() > HUNT_FROM


## Săn trùm được dùng mọi loại nhà, mọi chiêu người chơi đã mở.
static func hunt(sv) -> Dictionary:
	return {"id": ARENA, "num": sv.open_count(), "towers": Levels.ALL_TOWERS.filter(sv.tower_open)}


## Màn i như kiểu chơi mode sẽ thấy: màn gốc, hoặc bản đã đổi luật. Không bao giờ sửa vào dữ liệu gốc.
static func board(i: int, mode: String, pick: Dictionary) -> Dictionary:
	var m := Levels.get_level(i)
	if pick.is_empty() or not mode in MODES:
		return m
	m = m.duplicate()
	m.dare = mode
	return _hunt(m, pick) if mode == "hunt" else _daily(m, pick)


static func _hunt(m: Dictionary, pick: Dictionary) -> Dictionary:
	m.merge({"name": "Săn trùm", "num": pick.num, "waves": HUNT, "gold": HUNT_GOLD, "hp": HUNT_HP, "hp_step": HUNT_STEP, "gap": HUNT_GAP,
		"towers": pick.towers, "night": true, "storm": true, "boss": true}, true)
	return m


static func _daily(m: Dictionary, pick: Dictionary) -> Dictionary:
	var q: Dictionary = RULES[pick.rule]
	m.hp *= q.get("hp", 1.0) * (1.0 + FAR * maxi(0, int(pick.get("far", 0))))
	m.gold = int(m.gold * q.get("gold", 1.0))
	m.haste = q.get("haste", 1.0)
	m.pay = q.get("pay", 1.0)
	for k in ["lives", "gap", "night", "storm"]:
		if q.has(k):
			m[k] = q[k]
	match pick.rule:
		"bat":
			m.erase("graves")
			m.waves = m.waves.map(func(w): return w.map(_bats))
		"few":
			m.towers = _three(m.towers, _day_no(pick.day))
		"bare":
			m.bare = true
	var many: float = q.get("many", 1.0)
	if many != 1.0:
		m.waves = m.waves.map(func(w): return w.map(func(g): return _times(g, many)))
	return m


static func _boss(g: Dictionary) -> bool:
	return Data.ENEMIES[g.t].get("boss", false)


## Nhóm quái đông lên hay bớt đi k lần, vẫn ra trong chừng ấy thời gian. Trùm thì chỉ có một.
static func _times(g: Dictionary, k: float) -> Dictionary:
	if _boss(g):
		return g
	var q := g.duplicate()
	q.n = maxi(1, ceili(g.n * k))
	q.i = g.i * float(g.n) / q.n
	return q


## Nhóm quái thành đàn dơi: nhóm càng trâu thì đàn càng đông.
static func _bats(g: Dictionary) -> Dictionary:
	if _boss(g):
		return g
	var q := g.duplicate()
	q.t = "bat"
	q.n = clampi(roundi(3.0 + sqrt(g.n * Data.ENEMIES[g.t].hp) * 0.42), 5, 22)
	q.i = maxf(0.45, g.i * float(g.n) / q.n)
	return q


## Ba loại nhà của ngày hôm đó: luôn có một loại bắn được cả quái bay, không có Trống Trận (nó không tự đánh được).
static func _three(all: Array, n: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = n * 104729
	var shoot := all.filter(func(k): return k in ["archer", "mage"])
	var got := [shoot[rng.randi() % shoot.size()]]
	var rest := all.filter(func(k): return k != "drum" and not got.has(k))
	while got.size() < 3 and not rest.is_empty():
		got.append(rest.pop_at(rng.randi() % rest.size()))
	return all.filter(func(k): return got.has(k))


## Cảnh vật của màn phụ thuộc vào mấy thứ này: khác đi thì phải dựng lại cảnh.
static func look(m: Dictionary) -> Array:
	return [m.night, m.storm, m.fog]


## Bộ nhà và chiêu chọn cho màn m được nhớ dưới tên này. Thử thách mỗi ngày một khác nên chỉ nhớ trong ngày.
static func kit_key(m: Dictionary, pick: Dictionary) -> String:
	match m.get("dare", ""):
		"daily":
			return "ngay " + str(pick.get("day"))
		"hunt":
			return "san"
	return m.id


## Số trùm trong một lượt săn.
static func bosses() -> int:
	return HUNT.size()
