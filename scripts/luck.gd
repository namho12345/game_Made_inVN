extends RefCounted
## Hái lộc: chơi Vô tận cứ giữ xong EVERY đợt thì được chọn một trong ba lộc, có tác dụng tới hết ván.
## game.luck là ba lộc đang bày ra chờ chọn, game.lucky là những lộc đã hái {id: số lần}. Chỗ nào chịu tác dụng thì hỏi game.lot(id).

const EVERY := 5
const OFFER := 3

## k: mỗi lần hái được thêm bao nhiêu phần · most: hái tối đa mấy lần (0: bao nhiêu cũng được) · icon, col: hình và màu đĩa.
const LIST := {
	"gold": {"name": "Lộc vàng", "about": "Nhận ngay %d vàng", "most": 0, "icon": "sell", "col": "#8a6a1c"},
	"lives": {"name": "Lộc bình an", "about": "Thành thêm %d mạng", "k": 3, "most": 0, "icon": "wall", "col": "#4a5260"},
	"might": {"name": "Lộc sức trâu", "about": "Trụ, tướng và lính đánh mạnh thêm %d%%", "k": 0.10, "most": 3, "icon": "cleave", "col": "#7a4420"},
	"haste": {"name": "Lộc nhanh tay", "about": "Trụ bắn nhanh thêm %d%%", "k": 0.08, "most": 3, "icon": "art_salve", "col": "#7a5418"},
	"far": {"name": "Lộc tinh mắt", "about": "Tầm của trụ xa thêm %d%%", "k": 0.06, "most": 3, "icon": "eagle", "col": "#7a5a1c"},
	"calm": {"name": "Lộc thư thái", "about": "Chiêu của bạn và của tướng hồi nhanh thêm %d%%", "k": 0.15, "most": 3, "icon": "spring", "col": "#256a4c"},
	"hero": {"name": "Lộc tướng khỏe", "about": "Tướng thêm %d%% máu và sức đánh", "k": 0.20, "most": 3, "icon": "vigor", "col": "#2f6b4a"},
	"pay": {"name": "Lộc làm ăn", "about": "Hạ quái được thêm %d%% vàng", "k": 0.10, "most": 3, "icon": "art_swirl", "col": "#5c4630"},
	"slow": {"name": "Lộc chùn chân", "about": "Quái đi chậm lại %d%%", "k": 0.05, "most": 3, "icon": "frost", "col": "#235a80"},
	"boss": {"name": "Lộc trị trùm", "about": "Mọi đòn đánh trùm đau thêm %d%%", "k": 0.20, "most": 3, "icon": "crit", "col": "#7a2020"},
}


## Số vàng của Lộc vàng khi đã giữ được `wave` đợt.
static func purse(wave: int) -> int:
	return 200 + 20 * wave


## Bày ba lộc khác nhau, bỏ những lộc đã hái đủ.
static func deal(had: Dictionary) -> Array:
	var all := LIST.keys().filter(func(k): return LIST[k].most == 0 or had.get(k, 0) < LIST[k].most)
	all.shuffle()
	return all.slice(0, OFFER)


static func taken(had: Dictionary) -> int:
	return had.values().reduce(func(a, b): return a + b, 0)
