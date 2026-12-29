extends Node2D
## Tháp phòng thủ (luật chơi): chọn mục tiêu sắp tới thành nhất trong tầm và bắn. Hình 3D do view/stage.gd dựng.

const Data = preload("res://scripts/data.gd")
const Arts = preload("res://scripts/arts.gd")

## Ưu tiên bắn: [mã, tên]. Trụ chỉ đánh mặt đất thì không có kiểu cuối.
const AIMS := [["first", "quái gần thành"], ["strong", "quái máu cao"], ["weak", "quái máu thấp"], ["air", "quái bay"]]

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
## Bậc ba chiêu đã mua và hồi chiêu (xem arts.gd), số lần đã ra chiêu (cho phần hình).
var arts := [0, 0, 0]
var art_cd := [0.0, 0.0, 0.0]
var art_n := 0
## Trống Giục: còn mấy giây, thúc thêm bao nhiêu phần.
var rush_t := 0.0
var rush_k := 0.0
## > 0: đang không hoạt động được. frozen_by: "ice" bị đóng băng, "ash" bị tro nóng phủ, "root" bị rễ trói. thaw_t: chưa bị lại được.
var frozen_t := 0.0
var frozen_full := 1.0
var frozen_by := ""
## Gương Đồng: các tia đang bám, [{"e": con quái, "t": đã bám mấy giây}].
var beams: Array = []
var thaw_t := 0.0
## Thoát ra rồi thì ít nhất từng này giây sau mới bị lại.
const THAW := 7.0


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


## Sát thương một phát, đã tính Trống Thúc Quân.
func roll() -> float:
	var d: Array = stat("dmg")
	return randi_range(d[0], d[1]) * (1.0 + game.might_at(position))


## Độc (hoặc tia gương lúc mới bám) làm mất bao nhiêu máu mỗi giây.
func venom() -> float:
	return stat("dps") * (1.0 + game.might_at(position))


## Trống: trụ trong tầm bắn nhanh hơn bao nhiêu phần, và (Trống Thúc Quân) trụ, quân trong tầm đánh mạnh hơn bao nhiêu phần.
func haste() -> float:
	return stat("haste") + (rush_k if rush_t > 0.0 else 0.0)


func might() -> float:
	return stat("might")


## Giây giữa hai phát, đã tính trống thúc.
func pace() -> float:
	return stat("rate") / (1.0 + game.haste_of(self) + game.horn())


## Sát thương để ghi lên bảng.
func shown_dmg() -> Array:
	if kind == "mirror":   # mất máu mỗi giây: tia mới bám và tia mạnh hết cỡ
		return [roundi(venom()), roundi(venom() * stat("ramp"))]
	return stat("dmg")


## Ngoại hình: 0–2 theo cấp, 3–4 theo nhánh.
func look() -> int:
	return level if branch < 0 else 3 + branch


func title() -> String:
	return def.name if branch < 0 else def.branch[branch].name


func range_r() -> float:
	return stat("range") * game.sight()


## Tia đã bám `sec` giây thì mạnh gấp mấy lần lúc đầu. Đang Dồn Nắng thì mạnh hết cỡ ngay.
func warmth(sec: float) -> float:
	return lerpf(1.0, stat("ramp"), 1.0 if rush_t > 0.0 else clampf(sec / Data.WARM, 0.0, 1.0))


func next_aim() -> int:
	return (aim + 1) % (AIMS.size() - (1 if def.get("ground", false) else 0))


## Còn đủ độc của trụ này hoặc trụ mạnh hơn thì để dành bình cho con khác.
func _sick(e) -> bool:
	return e.poison_t > 1.0 and e.poison_dps >= stat("dps") * 0.9


## a có đáng bắn trước b không, theo kiểu ưu tiên đang chọn; ngang nhau thì con sắp tới thành trước.
func _before(a, b) -> bool:
	if kind == "poison" and branch != 0 and _sick(a) != _sick(b):
		return _sick(b)
	if kind == "kite" and a.flying != b.flying:
		return a.flying
	if kind == "mirror" and a.boss != b.boss:   # tia bám lâu mới đáng, nên trùm trước
		return a.boss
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
	var R2 := range_r()
	R2 *= R2
	var skip_air: bool = def.get("ground", false)
	if n == 1:
		var best = null
		for e in game.enemies:
			if e.dead or e.d < 0.0 or e.under or (skip_air and e.flying):
				continue
			if position.distance_squared_to(e.position) <= R2 and (best == null or _before(e, best)):
				best = e
		return [] if best == null else [best]
	var out := []
	for e in game.enemies:
		if e.dead or e.d < 0.0 or e.under or (skip_air and e.flying):
			continue
		if position.distance_squared_to(e.position) <= R2:
			out.append(e)
	out.sort_custom(_before)
	return out.slice(0, n)


## Gương: con đang bị chiếu còn trong tầm thì giữ nguyên, thiếu tia nào mới tìm con khác.
func _hold(n: int) -> Array:
	var r2 := range_r() * range_r()
	beams = beams.filter(func(q): return game.alive(q.e) and not q.e.under and position.distance_squared_to(q.e.position) <= r2)
	if beams.size() < n:
		for e in targets(n * 2):
			if beams.size() < n and not beams.any(func(q): return q.e == e):
				beams.append({"e": e, "t": 0.0})
	return beams.map(func(q): return q.e)


## Một ụ chông ném tới chỗ `to`, bay sau `wait` giây nữa.
func caltrop(to: Vector2, wait := 0.0) -> Dictionary:
	return {"k": "spikes", "s": position, "to": to, "t": -wait, "T": 0.6, "arc": 1.5, "by": self,
		"trap": {"k": "spike" if branch != 1 else "venom", "R": stat("splash"), "life": stat("life"), "dmg": stat("dmg").map(func(x): return x * (1.0 + game.might_at(position))),
			"slow": stat("slow"), "dps": stat("dps"), "sec": stat("sec")}}


func can_freeze() -> bool:
	return thaw_t <= 0.0


## Ngừng hoạt động sec giây. false: vừa bị xong, chưa bị lại được.
func freeze(sec: float, by: String) -> bool:
	if not can_freeze():
		return false
	frozen_t = sec
	frozen_full = sec
	frozen_by = by
	beams.clear()
	thaw_t = sec + THAW
	return true


func update(dt: float) -> void:
	thaw_t -= dt
	if frozen_t > 0.0:   # chỗ kiểm tra duy nhất: loại trụ nào cũng dừng ở đây
		frozen_t -= dt
		return
	rush_t -= dt
	Arts.update(self, dt)
	if kind == "barracks":
		return
	cd -= dt
	if cd > 0.0:
		return
	var tg := targets(int(stat("shots", 1)) if kind != "drum" else 999) if kind != "mirror" else _hold(int(stat("shots", 1)))
	if tg.is_empty():
		cd = 0.06
		return
	cd = pace()
	shot_at = game.t
	game.fire(self, tg)
