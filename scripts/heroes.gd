extends RefCounted
## Năm tướng và mười lăm chiêu. Mỗi ván người chơi mang PICK tướng ra trận.
## Kỹ năng nâng ngoài trận: mỗi ngôi sao mới giành được là một điểm, lên bậc n tốn n điểm (xem save.gd).
## Mỗi bậc kỹ năng đã nâng là một cấp tướng, thêm máu, giáp, sát thương. Trong trận tướng không lên cấp.
## Luật của từng chiêu nằm ở unit.gd, ở đây chỉ có con số và lời mô tả.

const Lang = preload("res://scripts/lang.gd")

const PICK := 2
const SKILL_MAX := 5
const MAX_LEVEL := 3 * SKILL_MAX
## Tới các cấp này tướng thay bộ giáp đẹp hơn (chỉ đổi hình, xem regalia.gd).
const SUIT_AT := [5, 10]

const ORDER := ["phong", "nguyet", "son", "van", "hac"]

## [số đầu, thêm mỗi cấp]: hp, armor. dmg / dmg_up: [thấp, cao]. range > 0 = đánh xa.
## hold: số quái giữ chân cùng lúc. reach: quái vào gần chỗ đứng bao nhiêu thì tướng xông ra.
## skills[0] là kỹ năng chủ động (cd = hồi chiêu, aim > 0 = phải chọn chỗ, là bán kính), hai kỹ năng sau là bị động.
## Mỗi dãy số có SKILL_MAX giá trị, mỗi bậc một giá trị. show: các dãy điền lần lượt vào info (không ghi thì chỉ val).
const HEROES := {
	"phong": {
		"name": "Vân Phong", "role": "Đại đao", "desc": "Cận chiến, đánh lan",
		"look": "hero", "voice": "hero", "col": "#7fe6de", "stars": 0,
		"hp": [165.0, 9.0], "armor": [0.13, 0.011], "dmg": [12, 19], "dmg_up": [1.1, 1.5], "dtype": "phys",
		"spd": 110.0, "rate": 0.8, "range": 0.0, "hold": 3, "reach": 130.0,
		"skills": [
			{"id": "whirl", "name": "Xoay Đao", "cd": 18.0, "aim": 0.0, "r": 72.0, "val": [40, 56, 76, 98, 124], "info": "%d sát thương xung quanh"},
			{"id": "cleave", "name": "Đao Phong", "val": [50, 68, 88, 110, 135], "info": "Đòn thứ 4 đánh lan %d%% sát thương"},
			{"id": "vigor", "name": "Giáp Rồng", "val": [40, 65, 95, 125, 160], "armor": [3, 6, 9, 12, 15], "show": ["val", "armor"], "info": "+%s máu, +%s%% giáp"},
		],
	},
	"nguyet": {
		"name": "Thu Nguyệt", "role": "Nỏ thủ", "desc": "Đánh xa, bắn được quái bay, ít máu",
		"look": "hero_nguyet", "voice": "nguyet", "col": "#b9c4ff", "stars": 0,
		"hp": [100.0, 5.0], "armor": [0.02, 0.007], "dmg": [10, 17], "dmg_up": [0.7, 1.5], "dtype": "phys",
		"spd": 115.0, "rate": 0.9, "range": 165.0, "hold": 1, "reach": 0.0,
		"skills": [
			{"id": "rain", "name": "Mưa Tên", "cd": 20.0, "aim": 62.0, "val": [13, 17, 21, 26, 32], "info": "20 mũi tên, mỗi mũi %d sát thương"},
			{"id": "pierce", "name": "Tên Phá Giáp", "val": [30, 47, 63, 78, 92], "info": "Xuyên %d%% giáp"},
			{"id": "eagle", "name": "Mắt Ưng", "val": [14, 20, 27, 34, 42], "reach": [10, 18, 26, 34, 42], "show": ["val", "reach"], "info": "%s%% chí mạng x2, +%s tầm bắn"},
		],
	},
	"son": {
		"name": "Thạch Sơn", "role": "Hộ vệ", "desc": "Nhiều máu, chặn nhiều quái",
		"look": "hero_son", "voice": "son", "col": "#ffc978", "stars": 6,
		"hp": [255.0, 13.5], "armor": [0.25, 0.011], "dmg": [10, 15], "dmg_up": [0.7, 1.1], "dtype": "phys",
		"spd": 88.0, "rate": 1.1, "range": 0.0, "hold": 4, "reach": 125.0,
		"skills": [
			{"id": "quake", "name": "Nện Đất", "cd": 20.0, "aim": 0.0, "r": 85.0, "val": [25, 36, 48, 62, 80], "stun": [1.2, 1.5, 1.8, 2.1, 2.5], "show": ["val", "stun"], "info": "%s sát thương xung quanh, choáng %s giây"},
			{"id": "thorns", "name": "Khiên Gai", "val": [5, 8, 11, 14, 18], "armor": [3, 5, 7, 9, 11], "show": ["val", "armor"], "info": "Phản %s sát thương, +%s%% giáp"},
			{"id": "wall", "name": "Thành Đồng", "val": [4, 5.5, 7, 9, 12], "hold": [1, 1, 2, 2, 3], "show": ["hold", "val"], "info": "Chặn thêm %s quái, hồi %s máu mỗi giây"},
		],
	},
	"van": {
		"name": "Bạch Vân", "role": "Pháp sư", "desc": "Sát thương phép, hồi máu đồng đội",
		"look": "hero_van", "voice": "van", "col": "#cfefff", "stars": 15,
		"hp": [105.0, 5.5], "armor": [0.02, 0.007], "dmg": [13, 21], "dmg_up": [1.1, 1.9], "dtype": "magic",
		"spd": 98.0, "rate": 1.25, "range": 145.0, "hold": 1, "reach": 0.0,
		"skills": [
			{"id": "frost", "name": "Băng Phong", "cd": 22.0, "aim": 75.0, "val": [25, 37, 51, 66, 85], "stun": [1.0, 1.2, 1.5, 1.8, 2.1], "show": ["stun", "val"], "info": "Đóng băng %s giây, %s sát thương, làm chậm"},
			{"id": "spring", "name": "Suối Lành", "val": [10, 14, 19, 24, 31], "info": "Hồi %d máu mỗi 3 giây cho đồng đội ở gần"},
			{"id": "arc", "name": "Tia Lan", "val": [1, 1, 2, 2, 3], "keep": [50, 70, 70, 85, 85], "show": ["val", "keep"], "info": "Nảy thêm %s mục tiêu, %s%% sát thương"},
		],
	},
	"hac": {
		"name": "Hắc Phong", "role": "Thích khách", "desc": "Nhanh, chí mạng cao, ít máu",
		"look": "hero_hac", "voice": "hac", "col": "#ff9a8a", "stars": 30,
		"hp": [120.0, 6.0], "armor": [0.02, 0.007], "dmg": [9, 14], "dmg_up": [0.7, 1.1], "dtype": "phys",
		"spd": 150.0, "rate": 0.45, "range": 0.0, "hold": 1, "reach": 150.0,
		"skills": [
			{"id": "dash", "name": "Lướt Bóng", "cd": 16.0, "aim": 0.0, "r": 170.0, "val": [40, 51, 64, 78, 95], "hits": [4, 5, 6, 7, 8], "show": ["hits", "val"], "info": "Chém %s mục tiêu, mỗi mục tiêu %s sát thương"},
			{"id": "evade", "name": "Thân Pháp", "val": [18, 26, 34, 42, 50], "info": "Né %d%%"},
			{"id": "crit", "name": "Tử Huyệt", "val": [14, 20, 26, 32, 39], "info": "%d%% chí mạng x2,5"},
		],
	},
}


## Lời mô tả kỹ năng ở bậc r (từ 1 tới SKILL_MAX).
static func info(s: Dictionary, r: int) -> String:
	var i := clampi(r, 1, SKILL_MAX) - 1
	var out := []
	for key in s.get("show", ["val"]):
		var x = s[key][i]
		out.append(Lang.num(x) if x is float else str(x))
	return Lang.t(s.info).replace("%d", "%s") % out


## Giá trị của chiêu `skill` theo bậc đã nâng, 0 nếu chưa học hoặc tướng không có.
static func value(id: String, ranks: Array, skill: String, key := "val") -> float:
	var sk: Array = HEROES[id].skills
	for i in 3:
		if sk[i].id == skill and ranks[i] > 0:
			return sk[i][key][ranks[i] - 1]
	return 0.0


## Cấp tướng: mới có thì cấp 1, nâng kỹ năng nào lên một bậc cũng thêm một cấp.
static func level(ranks: Array) -> int:
	return ranks[0] + ranks[1] + ranks[2]


## Bộ đồ tướng đang mặc theo cấp: "hero", "hero_2", "hero_3" (tên lưới trong models/cast).
static func suit(id: String, ranks: Array) -> String:
	var n := 1 + SUIT_AT.filter(func(at): return level(ranks) >= at).size()
	return HEROES[id].look + ("" if n == 1 else "_%d" % n)


## Chỉ số của tướng với các bậc kỹ năng này, đã tính chiêu bị động. more: tính thử khi thêm mấy cấp nữa.
static func stats(id: String, ranks: Array, more := 0) -> Dictionary:
	var d: Dictionary = HEROES[id]
	var L := level(ranks) + more - 1
	return {
		"hp": d.hp[0] + L * d.hp[1] + value(id, ranks, "vigor"),
		"dmg": [roundi(d.dmg[0] + L * d.dmg_up[0]), roundi(d.dmg[1] + L * d.dmg_up[1])],
		"armor": d.armor[0] + L * d.armor[1] + (value(id, ranks, "vigor", "armor") + value(id, ranks, "thorns", "armor")) / 100.0,
		"rate": d.rate,
		"range": d.range + value(id, ranks, "eagle", "reach"),
	}


## Lên bậc r tốn r điểm. Kỹ năng chủ động có sẵn bậc 1 nên không mất điểm cho bậc đó.
static func cost(ranks: Array) -> int:
	var sum := -1
	for r in ranks:
		sum += r * (r + 1) / 2
	return sum


## Chia `points` điểm cho các tướng trong `ids` như người chơi bình thường: luôn nâng bậc rẻ nhất trước. Dùng cho bot và bài thử.
static func spread(ids: Array, points: int) -> Dictionary:
	var out := {}
	for id in ids:
		out[id] = [1, 0, 0]
	while true:
		var best := [SKILL_MAX, "", 0]
		for i in 3:
			for id in ids:
				if out[id][i] < best[0]:
					best = [out[id][i], id, i]
		if best[1] == "" or best[0] + 1 > points:
			return out
		points -= best[0] + 1
		out[best[1]][best[2]] += 1
	return out


static func unlocked(id: String, stars: int) -> bool:
	return stars >= HEROES[id].stars


## Dọn danh sách tướng đã chọn: đúng PICK người, không trùng, đều đã mở khoá.
static func clean_pick(list: Array, stars: int) -> Array:
	var out := []
	for id in list + ORDER:
		if HEROES.has(id) and unlocked(id, stars) and not out.has(id) and out.size() < PICK:
			out.append(id)
	return out
