extends Node2D
## Tháp phòng thủ (luật chơi): chọn mục tiêu sắp tới thành nhất trong tầm và bắn. Hình 3D do view/stage.gd dựng.

const Data = preload("res://scripts/data.gd")

## Ưu tiên bắn: [mã, tên]. Máy bắn đá không với tới quái bay nên không có kiểu cuối.
const AIMS := [["first", "con gần thành nhất"], ["strong", "con trâu nhất"], ["weak", "con yếu nhất"], ["air", "quái bay trước"]]

var game
var kind := ""
var def: Dictionary
var level := 0
## -1: chưa rẽ nhánh · 0 / 1: đã chọn nhánh nâng cấp cuối
var branch := -1
var slot: Dictionary
## Đang ưu tiên kiểu nào, số thứ tự trong AIMS.
var aim := 0
var cd := 0.3
var spent := 0
var angle := PI / 2
var shot_at := -10.0
var rally := Vector2.ZERO
var soldiers: Array = []


func setup(g, k: String, s: Dictionary) -> void:
	game = g
	kind = k
	def = Data.TOWERS[k]
	slot = s
	position = s.p
	spent = def.cost[0]


## Chỉ số hiện tại theo cấp hoặc theo nhánh.
func stat(key: String, fallback = 0.0):
	if branch >= 0:
		return def.branch[branch].get(key, fallback)
	return def[key][level] if def.has(key) else fallback


## Ngoại hình: 0–2 theo cấp, 3–4 theo nhánh.
func look() -> int:
	return level if branch < 0 else 3 + branch


func title() -> String:
	return def.name if branch < 0 else def.branch[branch].name


func range_r() -> float:
	return stat("range")


func next_aim() -> int:
	return (aim + 1) % (AIMS.size() - (1 if kind == "artillery" else 0))


## a có đáng bắn trước b không, theo kiểu ưu tiên đang chọn; ngang nhau thì con sắp tới thành trước.
func _before(a, b) -> bool:
	match AIMS[aim][0]:
		"strong":
			if a.hp != b.hp:
				return a.hp > b.hp
		"weak":
			if a.hp != b.hp:
				return a.hp < b.hp
		"air":
			if a.flying != b.flying:
				return a.flying
	return a.left() < b.left()


## Tối đa n mục tiêu trong tầm, con đáng bắn nhất đứng trước.
func targets(n: int) -> Array:
	var R := range_r()
	var out := []
	for e in game.enemies:
		if e.dead or e.d < 0.0 or (kind == "artillery" and e.flying):
			continue
		if position.distance_to(e.position) <= R:
			out.append(e)
	if n == 1:
		var best = null
		for e in out:
			if best == null or _before(e, best):
				best = e
		return [] if best == null else [best]
	out.sort_custom(_before)
	return out.slice(0, n)


func update(dt: float) -> void:
	if kind == "barracks":
		return
	cd -= dt
	if cd > 0.0:
		return
	var tg := targets(int(stat("shots", 1)))
	if tg.is_empty():
		cd = 0.06
		return
	cd = stat("rate")
	shot_at = game.t
	game.fire(self, tg)
