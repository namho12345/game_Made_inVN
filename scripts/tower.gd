extends Node2D
## Tháp phòng thủ (luật chơi): chọn mục tiêu sắp tới thành nhất trong tầm và bắn. Hình 3D do view/stage.gd dựng.

const Data = preload("res://scripts/data.gd")

var game
var kind := ""
var def: Dictionary
var level := 0
## -1: chưa rẽ nhánh · 0 / 1: đã chọn nhánh nâng cấp cuối
var branch := -1
var slot: Dictionary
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


## Tối đa n mục tiêu trong tầm, con sắp tới thành đứng trước.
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
			if best == null or e.left() < best.left():
				best = e
		return [] if best == null else [best]
	out.sort_custom(func(a, b): return a.left() < b.left())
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
