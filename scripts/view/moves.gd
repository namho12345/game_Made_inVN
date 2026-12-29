extends RefCounted
## Bảng động tác từng nhân vật và mốc vũ khí chạm. Luật chơi chỉ hỏi ở đây "bao lâu nữa thì chạm" để hoãn hình và tiếng;
## máu vẫn trừ ngay lúc ra đòn.

## jump_chop phải vào từ lúc còn nhún chân (trước giây 0,15): vào muộn hơn thì người đã ở trên không, thành ra nhảy cóc lên.
## swing = các kiểu đánh, mỗi kiểu [tên động tác, bắt đầu từ giây, tốc độ]. swing2 = đòn mạnh thứ tư của tướng. skill = ra chiêu.
const MOVES := {
	"goblin": {"walk": "walk", "idle": "idle", "swing": [["chop", 0.20, 1.35], ["slice", 0.05, 1.3], ["jump_chop", 0.12, 1.7]]},
	"orc": {"walk": "walk", "idle": "idle", "swing": [["slice", 0.05, 1.2], ["chop", 0.20, 1.25], ["jump_chop", 0.12, 1.6]]},
	"shield": {"walk": "walk", "idle": "idle", "swing": [["stab", 0.12, 1.4], ["chop", 0.20, 1.25], ["slice_h", 0.0, 1.0]]},
	"shaman": {"walk": "walk_c", "idle": "idle", "swing": [["zap", 0.0, 1.1], ["chop", 0.20, 1.3]]},
	"necro": {"walk": "walk_c", "idle": "idle", "swing": [["zap", 0.0, 1.1], ["chop", 0.20, 1.3]]},
	"assassin": {"walk": "run", "idle": "ready", "swing": [["dual", 0.25, 1.45], ["dual_chop", 0.10, 1.45], ["dual_stab", 0.12, 1.45]]},
	"ogre": {"walk": "walk", "idle": "ready", "swing": [["chop2", 0.20, 1.35], ["slice2", 0.0, 0.95], ["jump_chop", 0.12, 1.375]]},
	"chief": {"walk": "walk", "idle": "ready", "swing": [["chop2", 0.20, 1.35], ["slice2", 0.0, 0.95], ["jump_chop", 0.12, 1.375]]},
	"king": {"walk": "walk_s", "idle": "ready", "swing": [["slice2", 0.0, 0.95], ["chop2", 0.20, 1.3], ["spin2", 0.15, 1.4]]},
	"drowned": {"walk": "walk_s", "idle": "idle", "swing": [["slice", 0.05, 1.3], ["chop", 0.20, 1.3], ["slice_h", 0.0, 1.0]]},
	"imp": {"walk": "run", "idle": "ready", "swing": [["chop", 0.20, 1.5], ["slice", 0.05, 1.4], ["jump_chop", 0.12, 1.8]]},
	"golem": {"walk": "walk", "idle": "ready", "swing": [["dual", 0.15, 1.1], ["dual_chop", 0.05, 1.0], ["slice2", 0.0, 0.9]]},
	"digger": {"walk": "walk", "idle": "ready", "swing": [["dual", 0.25, 1.35], ["dual_chop", 0.10, 1.35], ["slice", 0.05, 1.3]]},
	"witch": {"walk": "walk_c", "idle": "idle", "swing": [["zap", 0.0, 1.1], ["chop", 0.20, 1.3]]},
	"warder": {"walk": "walk", "idle": "idle", "swing": [["chop", 0.20, 1.2], ["slice", 0.05, 1.1]]},
	"warder_bare": {"walk": "walk", "idle": "idle", "swing": [["chop", 0.20, 1.2], ["slice", 0.05, 1.1], ["jump_chop", 0.12, 1.5]]},
	"yeti": {"walk": "walk", "idle": "ready", "swing": [["dual_chop", 0.05, 1.1], ["dual", 0.15, 1.2], ["jump_chop", 0.12, 1.4]]},
	"yetling": {"walk": "run", "idle": "ready", "swing": [["dual", 0.25, 1.45], ["slice", 0.05, 1.4], ["jump_chop", 0.12, 1.7]]},
	"corpse": {"walk": "walk_s", "idle": "idle", "swing": [["dual", 0.15, 1.2], ["chop", 0.20, 1.3], ["slice_h", 0.0, 1.0]]},
	"bull": {"walk": "walk", "idle": "ready", "swing": [["dual_chop", 0.05, 1.2], ["dual", 0.15, 1.2], ["jump_chop", 0.12, 1.4]]},
	"treant": {"walk": "walk", "idle": "ready", "swing": [["dual", 0.15, 1.0], ["dual_chop", 0.05, 0.95], ["slice2", 0.0, 0.85]]},
	"soldier_0": {"walk": "run", "idle": "ready", "swing": [["stab", 0.12, 1.5], ["chop", 0.20, 1.4], ["slice_h", 0.0, 1.2]]},
	"soldier_1": {"walk": "run", "idle": "ready", "swing": [["stab", 0.12, 1.5], ["chop", 0.20, 1.4], ["slice_h", 0.0, 1.2]]},
	"soldier_2": {"walk": "run", "idle": "ready", "swing": [["stab", 0.12, 1.5], ["slice_h", 0.0, 1.2], ["chop", 0.20, 1.4]]},
	"soldier_3": {"walk": "run", "idle": "ready", "swing": [["stab", 0.12, 1.5], ["slice_h", 0.0, 1.1], ["chop", 0.20, 1.4]]},
	"soldier_4": {"walk": "run", "idle": "ready", "swing": [["dual", 0.25, 1.5], ["dual_chop", 0.10, 1.5], ["dual_stab", 0.12, 1.5]]},
	"reinf": {"walk": "run", "idle": "ready", "swing": [["chop", 0.20, 1.4], ["slice", 0.05, 1.3], ["jump_chop", 0.12, 1.7]]},
	"hero": {"walk": "run", "idle": "ready", "swing": [["slice2", 0.12, 1.4], ["chop2", 0.45, 1.6], ["stab2", 0.16, 1.8]], "swing2": [["spin2", 0.32, 2.6]], "skill": ["spin2", 0.30, 1.8]},
	"hero_nguyet": {"walk": "run", "idle": "aim", "swing": [["shoot", 0.27, 1.2]], "skill": ["cast", 0.25, 1.8]},
	"hero_son": {"walk": "run", "idle": "ready", "swing": [["chop", 0.15, 1.3], ["slice", 0.05, 1.2]], "swing2": [["jump_chop", 0.12, 1.82]], "skill": ["jump_chop", 0.15, 1.5]},
	"hero_van": {"walk": "run", "idle": "idle", "swing": [["zap", 0.17, 1.3]], "skill": ["cast", 0.25, 1.8]},
	"hero_hac": {"walk": "run", "idle": "ready", "swing": [["dual", 0.35, 2.2], ["dual_chop", 0.25, 2.3], ["slice", 0.15, 1.9]], "swing2": [["jump_chop", 0.50, 2.0]], "skill": ["dual", 0.35, 1.6]},
	"bowman": {"walk": "walk", "idle": "aim", "swing": [["shoot", 0.27, 1.2]]},
	"wizard": {"walk": "walk", "idle": "idle", "swing": [["zap", 0.0, 1.0]]},
	"wizard_gold": {"walk": "walk", "idle": "idle", "swing": [["zap", 0.0, 1.0]]},
	"wizard_ice": {"walk": "walk", "idle": "idle", "swing": [["zap", 0.0, 1.0]]},
	"wizard_storm": {"walk": "walk", "idle": "idle", "swing": [["cast", 0.0, 1.2]]},
	"loader": {"walk": "walk", "idle": "idle", "swing": [["place", 0.0, 1.0]]},
	"winder": {"walk": "walk", "idle": "idle", "swing": [["slice", 0.05, 1.3]]},
	"gunner": {"walk": "walk", "idle": "idle", "swing": [["stab", 0.12, 1.4]]},
	"drummer": {"walk": "walk", "idle": "idle", "swing": [["dual_chop", 0.10, 1.4]]},
	"drummer_war": {"walk": "walk", "idle": "idle", "swing": [["dual_chop", 0.10, 1.4]]},
	"pounder": {"walk": "walk", "idle": "idle", "swing": [["chop2", 0.20, 1.35]]},
	"herbalist": {"walk": "walk", "idle": "idle", "swing": [["throw", 0.0, 1.3]]},
	"poisoner": {"walk": "walk", "idle": "idle", "swing": [["throw", 0.0, 1.3]]},
}

## Giây vũ khí chạm, tính từ đầu động tác gốc: lúc đầu vũ khí quét qua trước mặt (đo trên rig.scn từng 1/60 giây).
## Động tác đánh hai nhát (dual, dual_chop, spin2) lấy nhát ĐẦU. shoot: lúc nỏ giật; trước đó 0,27 giây chỉ là nâng nỏ.
const CONTACT := {"chop": 0.60, "slice": 0.41, "slice_h": 0.27, "stab": 0.43, "chop2": 0.83, "slice2": 0.41, "stab2": 0.43, "spin2": 0.72,
	"dual_chop": 0.49, "dual": 0.62, "dual_stab": 0.43, "kick": 0.35, "jump_chop": 0.75, "shoot": 0.32, "zap": 0.28, "cast": 0.45, "throw": 0.70}
## Trùm giậm đất. stage.gd gọi act("chop2", 1.5) từ giây 0, đổi ở đây thì đổi cả bên đó.
const STOMP := ["chop2", 0.0, 1.5]
## Sói, thuồng luồng đớp: giây từ lúc há miệng tới lúc ngoạm trúng.
const BITE := 0.16

## Riêng của phần hình: chọn kiểu đánh không được làm đổi diễn biến ván chơi.
static var rng := RandomNumberGenerator.new()


## Chọn kiểu đánh khác kiểu vừa dùng. Trả về số thứ tự trong swing; alt: đòn mạnh, trả về -1.
static func pick(key: String, last: int, alt := false) -> int:
	if not MOVES.has(key):
		return 0
	if alt and MOVES[key].has("swing2"):
		return -1
	var n: int = MOVES[key].swing.size()
	if n < 2:
		return 0
	return (maxi(last, 0) + rng.randi_range(1, n - 1)) % n


static func entry(key: String, i: int) -> Array:
	var m: Dictionary = MOVES[key]
	return m.swing2[0] if i < 0 else m.swing[i % m.swing.size()]


## Giây (theo giờ ván chơi) từ lúc ra đòn tới lúc vũ khí chạm.
static func lag(key: String, i: int) -> float:
	return _lag(entry(key, i)) if MOVES.has(key) else BITE


static func skill_lag(key: String) -> float:
	return _lag(MOVES[key].skill) if MOVES.has(key) and MOVES[key].has("skill") else 0.0


static func _lag(e: Array) -> float:
	return maxf(0.0, (CONTACT[e[0]] - e[1]) / e[2])
