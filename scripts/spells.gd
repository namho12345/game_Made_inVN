extends RefCounted
## Nhánh nâng của chiêu người chơi: mỗi chiêu có hai nhánh, chọn một rồi nâng tới MAX bậc ở trang Chiêu, bằng điểm nâng cấp như tướng, giữ mãi.
## Ở đây chỉ có con số và lời mô tả, luật nằm ở cast_ability() trong game.gd. Đang theo nhánh nào, bậc mấy: save.spells; mang vào trận: game.spell_up.

const Heroes = preload("res://scripts/heroes.gd")

const MAX := 3

## Cách ghi giống arts.gd: mỗi dãy số có MAX giá trị; show: các dãy điền lần lượt vào info.
const LIST := {
	"meteor": [
		{"id": "swarm", "name": "Mưa Sao Băng", "info": "%s tảng đá, vòng rộng thêm %s%%", "n": [4, 5, 6], "val": [10, 20, 30], "show": ["n", "val"]},
		{"id": "scorch", "name": "Đất Cháy", "info": "Mặt đất cháy %s giây, mỗi giây mất %s máu", "sec": [4, 5, 6], "val": [16, 24, 34], "show": ["sec", "val"]},
	],
	"reinf": [
		{"id": "crowd", "name": "Đông Quân", "info": "Mỗi lần gọi %s dân quân", "val": [3, 4, 5]},
		{"id": "vet", "name": "Dày Dạn", "info": "Máu và sức đánh +%s%%, ở lại %s giây", "val": [60, 110, 170], "sec": [18, 21, 25], "show": ["val", "sec"]},
	],
	"horn": [
		{"id": "fury", "name": "Thúc Dồn", "info": "Đánh nhanh thêm %s%% trong %s giây", "val": [50, 60, 70], "sec": [9, 10, 12], "show": ["val", "sec"]},
		{"id": "fear", "name": "Khiếp Vía", "info": "Mọi quái trên sân chậm thêm %s%% trong %s giây", "val": [25, 35, 45], "sec": [4, 5, 6], "show": ["val", "sec"]},
	],
	"herbs": [
		{"id": "wake", "name": "Hoàn Hồn", "info": "Tướng và lính ngất trong vòng tỉnh lại với %s%% máu", "val": [40, 60, 80]},
		{"id": "bark", "name": "Da Trâu", "info": "Người trong vòng bớt %s%% sát thương trong %s giây", "val": [30, 45, 60], "sec": [6, 7, 8], "show": ["val", "sec"]},
	],
	"gale": [
		{"id": "freeze", "name": "Đông Cứng", "info": "Đóng băng quái trong vòng %s giây", "val": [1.0, 1.4, 1.8]},
		{"id": "swirl", "name": "Thổi Ngược", "info": "Thổi lùi quái trong vòng %s bước, trừ trùm", "val": [50, 75, 100]},
	],
}


## Lời mô tả nhánh a ở bậc r (từ 1 tới MAX).
static func info(a: Dictionary, r: int) -> String:
	return Heroes.info(a, clampi(r, 1, MAX))


## Lên bậc r tốn r điểm, giống kỹ năng tướng.
static func cost(r: int) -> int:
	return r * (r + 1) / 2


## Chia points điểm cho các chiêu trong ids, bậc rẻ nhất trước, đều theo nhánh đầu. Dùng cho bot.
static func spread(ids: Array, points: int) -> Dictionary:
	var out := {}
	for r in range(1, MAX + 1):
		for id in ids:
			if points >= r:
				points -= r
				out[id] = [0, r]
	return out
