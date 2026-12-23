extends RefCounted
## Năm tướng và mười lăm chiêu. Mỗi ván người chơi mang PICK tướng ra trận.
## Lên một cấp được một điểm kỹ năng; đủ cấp chỉ có 6 điểm cho 8 bậc nên phải chọn chiêu mà nâng.
## Luật của từng chiêu nằm ở unit.gd, ở đây chỉ có con số và lời mô tả.

const PICK := 2
const MAX_LEVEL := 7
const SKILL_MAX := 3
## Kinh nghiệm cần để đạt cấp 1, 2, 3...
const XP := [0, 45, 130, 290, 540, 880, 1300]
## Màn ngắn thì lên cấp nhanh hơn, để ván nào cũng kịp dùng điểm kỹ năng: hệ số = XP_GOAL / tổng vàng của mọi quái trong màn.
const XP_GOAL := 3750.0
const XP_MUL_MAX := 3.0
## Tướng đứng trong tầm này khi quái gục cũng được chia kinh nghiệm.
const XP_NEAR := 190.0

const ORDER := ["phong", "nguyet", "son", "van", "hac"]

## [số đầu, thêm mỗi cấp]: hp, armor. dmg / dmg_up: [thấp, cao]. range > 0 = đánh xa.
## hold: số quái giữ chân cùng lúc. reach: quái vào gần chỗ đứng bao nhiêu thì tướng xông ra.
## skills[0] là chiêu bấm nút (cd = hồi chiêu, aim > 0 = phải chọn chỗ, là bán kính), hai chiêu sau tự có tác dụng.
const HEROES := {
	"phong": {
		"name": "Vân Phong", "role": "Đại đao", "desc": "Cân bằng, chém được cả đám.",
		"look": "hero", "voice": "hero", "col": "#7fe6de", "stars": 0,
		"hp": [140.0, 25.0], "armor": [0.1, 0.03], "dmg": [9, 15], "dmg_up": [3, 4], "dtype": "phys",
		"spd": 110.0, "rate": 0.8, "range": 0.0, "hold": 3, "reach": 75.0,
		"skills": [
			{"id": "whirl", "name": "Xoay Đao", "cd": 18.0, "aim": 0.0, "r": 72.0, "val": [40, 70, 105], "info": "Chém mọi quái đứng quanh, %d sát thương"},
			{"id": "cleave", "name": "Đao Phong", "val": [50, 80, 120], "info": "Nhát thứ tư quét cả đám, mạnh %d%%"},
			{"id": "vigor", "name": "Giáp Rồng", "val": [40, 80, 130], "info": "Thêm %d máu và cứng cáp hơn"},
		],
	},
	"nguyet": {
		"name": "Thu Nguyệt", "role": "Nỏ thủ", "desc": "Bắn xa, trúng cả quái bay. Ít máu.",
		"look": "hero_nguyet", "voice": "nguyet", "col": "#b9c4ff", "stars": 0,
		"hp": [85.0, 14.0], "armor": [0.0, 0.02], "dmg": [8, 13], "dmg_up": [2, 4], "dtype": "phys",
		"spd": 115.0, "rate": 0.9, "range": 165.0, "hold": 1, "reach": 0.0,
		"skills": [
			{"id": "rain", "name": "Mưa Tên", "cd": 20.0, "aim": 62.0, "val": [13, 20, 29], "info": "Trút 20 mũi tên xuống một vùng, mỗi mũi %d sát thương"},
			{"id": "pierce", "name": "Tên Phá Giáp", "val": [35, 65, 95], "info": "Tên bỏ qua %d%% giáp của quái"},
			{"id": "eagle", "name": "Mắt Ưng", "val": [15, 28, 40], "info": "Tầm bắn xa hơn, %d%% cơ hội gây gấp đôi"},
		],
	},
	"son": {
		"name": "Thạch Sơn", "role": "Hộ vệ", "desc": "Rất trâu, giữ chân nhiều quái.",
		"look": "hero_son", "voice": "son", "col": "#ffc978", "stars": 6,
		"hp": [220.0, 36.0], "armor": [0.22, 0.03], "dmg": [8, 12], "dmg_up": [2, 3], "dtype": "phys",
		"spd": 88.0, "rate": 1.1, "range": 0.0, "hold": 4, "reach": 70.0,
		"skills": [
			{"id": "quake", "name": "Nện Đất", "cd": 20.0, "aim": 0.0, "r": 85.0, "val": [25, 45, 70], "stun": [1.2, 1.8, 2.4], "info": "%d sát thương và làm choáng quái xung quanh"},
			{"id": "thorns", "name": "Khiên Gai", "val": [5, 10, 16], "info": "Quái đánh vào bị dội lại %d sát thương"},
			{"id": "wall", "name": "Thành Đồng", "val": [4, 7, 11], "info": "Chặn thêm quái, đang đánh vẫn hồi %d máu mỗi giây"},
		],
	},
	"van": {
		"name": "Bạch Vân", "role": "Pháp sư", "desc": "Phép xuyên giáp, đỡ đần đồng đội.",
		"look": "hero_van", "voice": "van", "col": "#cfefff", "stars": 15,
		"hp": [90.0, 15.0], "armor": [0.0, 0.02], "dmg": [10, 16], "dmg_up": [3, 5], "dtype": "magic",
		"spd": 98.0, "rate": 1.25, "range": 145.0, "hold": 1, "reach": 0.0,
		"skills": [
			{"id": "frost", "name": "Băng Phong", "cd": 22.0, "aim": 75.0, "val": [25, 45, 75], "stun": [1.0, 1.5, 2.0], "info": "Đóng băng một vùng, %d sát thương rồi làm chậm"},
			{"id": "spring", "name": "Suối Lành", "val": [10, 18, 28], "info": "Cứ 3 giây hồi %d máu cho lính và tướng ở gần"},
			{"id": "arc", "name": "Tia Lan", "val": [1, 2, 3], "info": "Tia phép nảy thêm sang %d con quái"},
		],
	},
	"hac": {
		"name": "Hắc Phong", "role": "Thích khách", "desc": "Rất nhanh, đòn chí mạng. Mỏng máu.",
		"look": "hero_hac", "voice": "hac", "col": "#ff9a8a", "stars": 30,
		"hp": [105.0, 16.0], "armor": [0.0, 0.02], "dmg": [7, 11], "dmg_up": [2, 3], "dtype": "phys",
		"spd": 150.0, "rate": 0.45, "range": 0.0, "hold": 1, "reach": 100.0,
		"skills": [
			{"id": "dash", "name": "Lướt Bóng", "cd": 16.0, "aim": 0.0, "r": 170.0, "val": [40, 62, 90], "hits": [4, 6, 8], "info": "Lướt chém từng con quái gần đó, mỗi con %d sát thương"},
			{"id": "evade", "name": "Thân Pháp", "val": [20, 35, 50], "info": "Né %d%% đòn đánh"},
			{"id": "crit", "name": "Tử Huyệt", "val": [15, 25, 36], "info": "%d%% cơ hội gây gấp 2,5 lần"},
		],
	},
}


## Lời mô tả chiêu ở bậc r (1–3).
static func info(s: Dictionary, r: int) -> String:
	return s.info % s.val[clampi(r, 1, SKILL_MAX) - 1]


static func unlocked(id: String, stars: int) -> bool:
	return stars >= HEROES[id].stars


## Dọn danh sách tướng đã chọn: đúng PICK người, không trùng, đều đã mở khoá.
static func clean_pick(list: Array, stars: int) -> Array:
	var out := []
	for id in list + ORDER:
		if HEROES.has(id) and unlocked(id, stars) and not out.has(id) and out.size() < PICK:
			out.append(id)
	return out
