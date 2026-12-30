extends RefCounted
## Ăn ý: hai loại nhà đánh chung một con quái thì có thêm tác dụng. Nhà cứ đánh như thường, trúng đúng lúc là tự có.
## Chỗ xét nằm trong enemy.gd (hurt, burn, poison), chỗ vẽ và ghi nhận nằm ở game.bonded.

## a, b: hai bên ăn ý, mỗi bên là các [loại nhà, nhánh] (-1: dạng nào cũng được), nhà tiêu biểu đứng đầu.
## rest: xong rồi thì mấy giây sau con quái đó mới dính lại được.
const LIST := {
	"shock": {"name": "Giật Nước", "about": "Quái đang ướt mà trúng sét thì đau thêm 35% và khựng lại", "a": [["wheel", -1]], "b": [["mage", 1]], "col": "#9fe4ff", "k": 1.35, "stun": 0.4, "rest": 2.5},
	"freeze": {"name": "Đóng Băng", "about": "Quái đang ướt mà trúng băng thì đông cứng 0,9 giây", "a": [["wheel", -1]], "b": [["mage", 0]], "col": "#dff6ff", "k": 1.0, "stun": 0.9, "rest": 5.0},
	"shatter": {"name": "Vỡ Băng", "about": "Quái đang dính băng mà trúng đá thì đau thêm 45%", "a": [["mage", 0]], "b": [["artillery", -1]], "col": "#bfeaff", "k": 1.45, "stun": 0.0, "rest": 1.5},
	"toxic": {"name": "Nổ Độc", "about": "Quái trúng độc mà bốc cháy thì nổ, lây sang 4 con đứng gần", "a": [["poison", -1], ["spike", 1]], "b": [["artillery", 0], ["mirror", 0]], "col": "#c8f04a", "k": 2.0, "near": 0.5, "n": 4, "r": 62.0, "rest": 4.0},
}
## Trúng đòn băng xong thì còn tính là dính băng bấy nhiêu giây.
const CHILL := 2.5


## Các ăn ý mà nhà k góp mặt: [{"id", "with": các [loại, nhánh] ở phía bên kia, "own": nhánh của chính nó phải theo, -1 là nhánh nào cũng được}].
static func of(k: String) -> Array:
	var out := []
	for id in LIST:
		for side in ["a", "b"]:
			for q in LIST[id][side]:
				if q[0] == k:
					out.append({"id": id, "own": q[1], "with": LIST[id]["b" if side == "a" else "a"]})
	return out


## Bộ nhà này ghép được những ăn ý nào.
static func among(houses: Array) -> Array:
	var has := func(side: Array) -> bool: return side.any(func(q): return houses.has(q[0]))
	return LIST.keys().filter(func(id): return has.call(LIST[id].a) and has.call(LIST[id].b))
