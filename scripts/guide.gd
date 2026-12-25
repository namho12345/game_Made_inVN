extends RefCounted
## Hướng dẫn từng bước cho người mới, chỉ có ở màn 1. Không chặn thao tác nào: nhìn trạng thái ván chơi để biết bước nào đã làm.
## hud.gd vẽ khung chữ và vòng sáng chỉ chỗ cần bấm.

const Lang = preload("res://scripts/lang.gd")
const Data = preload("res://scripts/data.gd")

const TOWER := 0
const CAMP := 1
const RALLY := 2
const HERO := 3
const WAVE := 4
const SKILL := 5
const SPELL := 6
const UPGRADE := 7
const TEXT := [
	"Bấm ô đá, chọn Chòi Nỏ Tre.",
	"Xây Trại Lính ở ô khác để chặn quái.",
	"Bấm Trại Lính, bấm lá cờ, chọn chỗ mới trên đường.",
	"Chọn tướng [1], bấm chỗ trên đường hoặc con quái cần đánh.",
	"Bấm đầu lâu để gọi quái.",
	"Tướng tự ra chiêu khi quái tụ đông, cần gấp thì bấm [2].",
	"Thả thiên thạch [5] vào quái, hoặc gọi dân quân [6].",
	"Bấm trụ, bấm mũi tên xanh để nâng cấp.",
]
const BOX := Rect2(412, 510, 540, 74)

var game
var done := []
## Ván này có dạy không: chốt lúc bắt đầu ván, nên bật lại giữa ván thì ván sau mới dạy.
var _on := false
var _home := []   # chỗ đứng ban đầu của hai tướng


func reset() -> void:
	_on = not game.save.taught
	done = []
	done.resize(TEXT.size())
	done.fill(false)
	_home = game.heroes.map(func(h): return h.home)


func active() -> bool:
	return _on and game.level == 0 and game.mode == "" and game.screen == "play" and not game.save.taught and not game.over and not game.win


## Bước đang dạy, -1 nếu đã xong hết.
func step() -> int:
	return done.find(false)


## Khung chữ nằm sát góc phải dưới màn hình.
func box() -> Rect2:
	var k := zoom()
	return Rect2(game.edge.end + (BOX.position - Vector2(Data.W, Data.H)) * k, BOX.size * k)


## Khung chữ to theo cỡ nút, nhưng không được chạm hàng nút góc trái dưới.
func zoom() -> float:
	return minf(game.ui, (game.edge.end.x - 8.0 - game.low(Vector2(388, 0)).x) / BOX.size.x)


func skip_rect() -> Rect2:
	var r := box()
	var k := zoom()
	return Rect2(r.end.x - 92 * k, r.position.y + 8 * k, 82 * k, 26 * k)


func finish() -> void:
	_on = false
	game.save.taught = true
	game.save.store()


func update() -> void:
	if _on and game.win and game.level == 0 and not game.save.taught:
		finish()
	if not active():
		return
	var g = game
	for tw in g.towers:
		if tw.kind == "barracks":
			done[CAMP] = true
			if tw.rally.distance_to(g.near_path(tw.position).pos) > 4.0:
				done[RALLY] = true
		else:
			done[TOWER] = true
		if tw.level > 0:
			done[UPGRADE] = true
	for i in g.heroes.size():
		if g.heroes[i].home.distance_to(_home[i]) > 4.0:
			done[HERO] = true
		if g.heroes[i].skill_cd > 0.0:
			done[SKILL] = true
	if g.cd.meteor > 0.0 or g.cd.reinf > 0.0:
		done[SPELL] = true
	if g.wave > 0:   # đã gọi quái thì thôi nhắc các bước chuẩn bị
		for i in WAVE + 1:
			done[i] = true
	if step() < 0:
		finish()
		g.notice = {"text": Lang.t("Hoàn thành hướng dẫn"), "life": 4.0}


func _button(icon: String) -> Vector2:
	for b in game.menu_buttons():
		if b.icon == icon:
			return b.p
	return Vector2.INF


## Ô trống gần chỗ tướng đứng nhất.
func _free_slot() -> Vector2:
	var at := Vector2.INF
	for s in game.slots:
		if s.tower == null and (at == Vector2.INF or s.p.distance_to(game.map.hero) < at.distance_to(game.map.hero)):
			at = s.p
	return at


func _tower(want: Callable) -> Vector2:
	for tw in game.towers:
		if want.call(tw):
			return game.scr(tw.position, 0.45)
	return Vector2.INF


## Điểm trên khung hình cần bấm lúc này (INF: không chỉ được chỗ nào).
func target() -> Vector2:
	var g = game
	var acts: Array = g.action_buttons()
	match step():
		TOWER, CAMP:
			if not g.menu.is_empty():
				return _button("archer" if step() == TOWER else "barracks")
			var at := _free_slot()
			return at if at == Vector2.INF else g.scr(at)
		RALLY:
			if g.rally_tower != null:
				var n: Dictionary = g.near_path(g.rally_tower.rally)
				return g.scr(g.paths[n.path].pos_at(n.d + 60.0))
			if not g.menu.is_empty():
				return _button("rally")
			return _tower(func(tw): return tw.kind == "barracks")
		HERO:
			if g.hero_sel != null:
				var n: Dictionary = g.near_path(g.hero_sel.position)
				return g.scr(g.paths[n.path].pos_at(n.d - 90.0))
			return acts[0].p
		WAVE:
			var w: Array = g.wave_buttons()
			return w[0] if not w.is_empty() else Vector2.INF
		SKILL:
			return acts[1].p
		SPELL:
			if g.ability == "":
				return acts[4].p
			for e in g.enemies:
				if not e.dead and e.d > 40.0:
					return g.scr(e.position)
		UPGRADE:
			if not g.menu.is_empty():
				return _button("up")
			return _tower(func(tw): return tw.level == 0)
	return Vector2.INF
