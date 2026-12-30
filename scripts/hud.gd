extends Node2D
## Giao diện trong trận: thanh trạng thái, thanh máu, nút kỹ năng, vòng nút xây tháp, xem trước đợt quái.
## Chỉ vẽ; bấm chuột do game.click() xử lý theo cùng toạ độ. Các màn menu nằm ở menus.gd.

const Lang = preload("res://scripts/lang.gd")
const Painter = preload("res://scripts/painter.gd")
const Data = preload("res://scripts/data.gd")
const Waves = preload("res://scripts/waves.gd")
const Sprites = preload("res://scripts/sprites.gd")
const Dare = preload("res://scripts/dare.gd")
const Luck = preload("res://scripts/luck.gd")
const Heroes = preload("res://scripts/heroes.gd")
const Arts = preload("res://scripts/arts.gd")
const Spells = preload("res://scripts/spells.gd")
const Emblems = preload("res://scripts/view/emblems3d.gd")
const Woodcut = preload("res://scripts/woodcut.gd")
const Ink = preload("res://scripts/ink.gd")
const View3D = preload("res://scripts/view/view3d.gd")

const GOLD := Color("#d9b25a")
const CREAM := Color("#f0e4c8")
const YELLOW := Color("#ffe7a0")
const GREEN := Color("#5fd35f")
const ELITE := Color("#ffc93a")
const GRAVE := Color("#8ef0a0")
const DEALT := Color("#ffcf8a")
const PANEL_W := 300.0

var game
## Ván gỗ sẫm viền mực cho các bảng, sơn đỏ cho thông báo lớn, giấy dó cho lời nói.
var panel_sb: Woodcut
var bubble_sb: Woodcut
var paper_sb: Woodcut
var draw_count := 0
var _shown_gold := 0.0
var _pips: Layer      # chấm cấp dưới chân trụ
var _world: Layer     # thanh máu, chữ nổi
var _panel: Layer     # bảng mạng vàng, nút góc phải
var _skills: Layer    # hàng nút tướng và chiêu
var _front: Layer     # bảng, lời thoại, vòng nút xây trụ


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	panel_sb = Woodcut.make(Color(0.31, 0.20, 0.125, 0.97), Woodcut.Wood, 3)
	panel_sb.rough = 0.9
	panel_sb.inner = 3.5
	panel_sb.trim = Color(GOLD, 0.75)
	bubble_sb = panel_sb.but({"fill": Woodcut.RED, "trim": Color(Woodcut.CREAM, 0.7)})
	paper_sb = Woodcut.make(Woodcut.SHEET, Woodcut.Paper, 6)
	paper_sb.pen = 1.8
	paper_sb.shadow = 0.0
	process_priority = 100   # sau máy quay, để chấm cấp không trễ một khung lúc kéo bản đồ
	_pips = _layer(_draw_pips)
	_world = _layer(_draw_world)
	_panel = _layer(_draw_panel)
	_skills = _layer(func(P): _abilities(P, game.font))
	_front = _layer(_draw_front)


## Vẽ lại cả giao diện mỗi khung hình tốn hơn cả tính dáng nhân vật, nên chia làm nhiều lớp:
## lớp nào ít đổi thì chỉ vẽ lại khi những thứ nó hiện (khóa của nó) khác lần trước.
class Layer extends Node2D:
	var paint: Callable
	var key := []

	func _draw() -> void:
		paint.call(Painter.new(self))

	func want(k: Array) -> void:
		if k != key:
			key = k
			queue_redraw()


func _layer(paint: Callable) -> Layer:
	var l := Layer.new()
	l.paint = paint
	add_child(l)
	return l


func _process(delta: float) -> void:
	_shown_gold = lerpf(_shown_gold, game.gold, 1.0 - exp(-delta * 12.0))
	if absf(_shown_gold - game.gold) < 1.0:
		_shown_gold = game.gold
	var g = game
	var on: bool = not g.loading and g.screen == "play" and g.view != null
	for l in [_pips, _world, _panel, _skills, _front]:
		l.visible = on
	if not on:
		return
	draw_count += 1
	var room := [g.edge, g.ui, get_viewport_rect().size, get_viewport().get_oversampling(), Lang.now]
	_pips.want([room, g.view.cam.global_transform, g.view.cam.fov, g.towers.map(func(tw): return [tw.position, tw.level, tw.branch])])
	_pips.position = -g.view.slid * get_viewport_rect().size   # rung màn hình thì chỉ dời lớp này, khỏi vẽ lại
	_world.queue_redraw()
	_panel.want([room, g.lives, int(_shown_gold), g.wave, g.total_waves(), g.mode, _tag(), g.lucky, g.speed, g.paused, g.save.mute])
	_skills.want([room, _skills_key()])
	_front.queue_redraw()


func _draw_world(P) -> void:
	_bars(P)
	_floaters(P, game.font)


## Dòng dưới bảng số: đang chơi kiểu gì.
func _tag() -> String:
	var g = game
	match g.mode:
		"hard":
			return Lang.t("Mức Khó")
		"endless":
			return Lang.t("Vô tận, kỷ lục đợt %d") % g.save.best_of(g.level)
		"daily":
			return Lang.t(Dare.RULES[g.dare.rule].name)
		"hunt":
			return Lang.t("Đã hạ %d/%d trùm") % [g.felled, Dare.bosses()]
	return ""


func _draw_panel(P) -> void:
	var g = game
	var f: Font = g.font
	var o: Vector2 = g.edge.position
	P.push()
	P.zoom(o, g.ui)
	if not Sprites.draw(P.ci, "ui_panel", 0, P.xf * Transform2D(0.0, o + Vector2(8, 7))):
		P.box(panel_sb, Rect2(o + Vector2(10, 10), Vector2(PANEL_W, 40)))
	_heart(P, o + Vector2(32, 30))
	P.text(f, str(g.lives), o + Vector2(46, 30), 17, Color("#ff9a8a") if g.lives <= 5 else Color.WHITE)
	_coin(P, o + Vector2(98, 30), 8.0)
	P.text(f, str(int(_shown_gold)), o + Vector2(112, 30), 17, Color("#ffe07a"))
	_skull(P, o + Vector2(184, 30), 0.9)
	P.text(f, Lang.t("Đợt %d ∞") % g.wave if g.mode == "endless" else Lang.t("Đợt %d/%d") % [g.wave, g.total_waves()], o + Vector2(198, 30), 17, Color.WHITE)
	P.pop()

	P.push()
	P.zoom(Vector2(g.edge.end.x, o.y), g.ui)
	var top := Vector2(g.edge.end.x - Data.W, o.y)   # spot() đã nhân cỡ, trong khối phóng thì dùng toạ độ gốc
	_round_btn(P, top + Data.BTN_SOUND, 20.0, false)
	_speaker(P, top + Data.BTN_SOUND, not g.save.mute)
	_round_btn(P, top + Data.BTN_SPEED, 20.0, g.speed == 2)
	P.text(f, "x%d" % g.speed, top + Data.BTN_SPEED, 15, Color.WHITE, "center")
	var bp: Vector2 = top + Data.BTN_PAUSE
	_round_btn(P, bp, 20.0, g.paused)
	P.rect(Rect2(bp.x - 6, bp.y - 7, 4, 14), Color.WHITE)
	P.rect(Rect2(bp.x + 2, bp.y - 7, 4, 14), Color.WHITE)
	P.pop()

	if g.mode != "":
		var s := _tag()
		var r := Rect2(o.x + 10, o.y + 55, f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 24.0, 24)
		P.push()
		P.zoom(o, g.ui)
		P.box(panel_sb, r)
		P.text(f, s, r.get_center(), 15, Color("#ffb08a"), "center")
		_lucky(P, f, o + Vector2(24, 95))
		P.pop()


## Vô tận: những lộc đang có tác dụng, một hàng đĩa nhỏ; hái mấy lần thì ghi số.
func _lucky(P, f: Font, at: Vector2) -> void:
	for k in Luck.LIST:
		var n: int = game.lucky.get(k, 0)
		if n == 0 or Luck.LIST[k].most == 0:   # vàng và mạng thì nhận một lần là xong
			continue
		_disc(P, at, 12.0, Color(Luck.LIST[k].col))
		game.icons.draw(P.ci, Luck.LIST[k].icon, at, 11.0, Color.WHITE, P.xf)
		if n > 1:
			P.circle(at + Vector2(9, 8), 6.5, Color("#1d140c"))
			P.text(f, str(n), at + Vector2(9, 8), 12, YELLOW, "center")
		at.x += 30.0


## Những thứ luôn đổi hoặc chỉ hiện khi cần.
func _draw_front(P) -> void:
	var g = game
	var f: Font = g.font
	var now := Time.get_ticks_msec() / 1000.0
	_boss_bar(P, f)
	if g.over or g.win or g.paused:
		return
	_notice(P, f)
	_wave_buttons(P, f, now)
	for sp in g.speech:
		var at: Vector2 = sp.who.position
		_bubble(P, f, g.scr(at, sp.up), sp.text, clampf(sp.life / 0.3, 0.0, 1.0))
	_guide(P, f)
	_menu(P, f)
	_guide_ring(P, now)
	_hint(P, f)


# ---------------------------------------------------------------- bám theo cảnh 3D

## Tướng nằm ngất: vòng đếm giờ tỉnh lại và mấy ngôi sao quay quanh đầu.
func _faint(P, h) -> void:
	var c: Vector2 = game.scr(h.position, 0.8)
	var k: float = game.px_at(h.position)
	var head: Vector3 = game.stage.heads.get(h.get_instance_id(), Vector3.INF)
	var hc: Vector2 = game.view.on_screen(head + Vector3(0, 0.28, 0)) if head.is_finite() else game.scr(h.position, 0.42)
	for i in 3:
		var a: float = game.t * 3.2 + i * TAU / 3.0
		var q: Vector2 = hc + Vector2(cos(a) * 17.0, sin(a) * 5.5) * k
		var pts := PackedVector2Array()
		for j in 10:
			pts.append(q + Vector2.from_angle(-PI / 2 + j * PI / 5.0) * (4.6 if j % 2 == 0 else 2.0) * k)
		P.poly(pts, Color("#ffe066"))
	P.push()
	P.zoom(c, game.ui)
	P.circle(c, 12.0, Color(0.08, 0.05, 0.03, 0.78))
	P.ring(c, 12.0, Color("#ffd24a"), 2.6, -PI / 2, -PI / 2 + TAU * clampf(1.0 - h.respawn / h.HERO_DOWN, 0.01, 1.0))
	P.text(game.font, str(ceili(h.respawn)), c, 15, Color.WHITE, "center")
	P.pop()


const BAR_EDGE := Color("#1c120b")
const BAR_BACK := Color("#5a1717")
const BAR_LOW := Color("#ef6a3a")
const ALLY := Color("#6fb8ff")
const HERO := Color("#ffd24a")
const WARD := Color("#8fdcff")
const DIAMOND := Color("#2a1a08")

# máy quay lúc đang vẽ, để tính cỡ thanh máu mà không phải chiếu thêm hai điểm cho mỗi con
var _eye: Vector3
var _fwd: Vector3
var _unit := 0.0


func _aim_eye() -> void:
	var cam: Camera3D = game.view.cam
	_eye = cam.global_position
	_fwd = -cam.global_basis.z
	var side := cam.global_basis.x * View3D.PX * 5.0
	_unit = cam.unproject_position(_eye + _fwd * 10.0 + side).distance_to(cam.unproject_position(_eye + _fwd * 10.0 - side))


## Một đơn vị logic quanh điểm v dài bao nhiêu điểm trên màn hình, như game.px_at.
func _px(v: Vector3) -> float:
	return _unit / (v - _eye).dot(_fwd)


## Thanh máu trên đầu nhân vật đứng ở p, cao up mét. w: bề ngang theo đơn vị logic. Trả về [tâm, bề ngang trên màn hình].
func _bar(P, p: Vector2, up: float, w: float, left: float, col: Color) -> Array:
	var v: Vector3 = game.view.at(p)
	w *= _px(v)
	v.y += up
	var c: Vector2 = game.view.on_screen(v)
	left = clampf(left, 0.0, 1.0)
	if left <= 0.35:
		col = BAR_LOW
	var ci: CanvasItem = P.ci
	var x := c.x - w / 2
	ci.draw_rect(Rect2(x - 1.2, c.y - 1.2, w + 2.4, 5.6), BAR_EDGE)
	ci.draw_rect(Rect2(x, c.y, w, 3.2), BAR_BACK)
	ci.draw_rect(Rect2(x, c.y, w * left, 3.2), col)
	ci.draw_rect(Rect2(x, c.y, w * left, 1.1), col.lightened(0.45))
	return [c, w]


func _foe_bar(P, p: Vector2, up: float, flying: bool, big: bool, left: float, elite := false) -> void:
	var b := _bar(P, p, up * (2.3 if elite else 1.9) + (0.25 if not flying else -0.6), (46.0 if big else 24.0) * (1.4 if elite else 1.0), left, ELITE if elite else GREEN)
	if elite:   # viên thoi vàng đầu thanh máu
		var q: Vector2 = b[0] - Vector2(b[1] / 2 + 5.0, 0)
		P.poly(PackedVector2Array([q + Vector2(0, -7), q + Vector2(6, 0), q + Vector2(0, 7), q + Vector2(-6, 0)]), DIAMOND)
		P.poly(PackedVector2Array([q + Vector2(0, -5), q + Vector2(4, 0), q + Vector2(0, 5), q + Vector2(-4, 0)]), ELITE)


func _ally_bar(P, p: Vector2, hero: bool, left: float) -> void:
	_bar(P, p, 1.2 if hero else 0.92, 30.0 if hero else 18.0, left, HERO if hero else ALLY)


func _bars(P) -> void:
	var g = game
	_aim_eye()
	for q in g.graves:
		if q.hp > 0.0 and q.hp < g.GRAVE.hp:
			_bar(P, q.p, 1.05, 26.0, q.hp / g.GRAVE.hp, GRAVE)
	for e in g.enemies:
		if e.ward > 0.0 and e.ward < e.ward_max:
			_bar(P, e.position, e.up() * 1.9 + 0.42, 24.0, e.ward / e.ward_max, WARD)
		if e.dead or e.boss or e.under:
			continue
		var hp: float = e.hp_seen()
		if hp >= e.max_hp and not e.elite:
			continue
		_foe_bar(P, e.position, e.up(), e.flying, e.def.get("big", false), hp / e.max_hp, e.elite)
	for u in g.units:
		if u.dead:
			continue
		var hp: float = u.hp_seen()
		if hp < u.max_hp:
			_ally_bar(P, u.position, u.kind == "hero", hp / u.max_hp)
	for r in g.stage.lingering:
		var left := clampf(r.hp / r.max_hp, 0.02, 1.0)
		if not r.enemy:
			_ally_bar(P, r.last, r.hero, left)
		elif not r.boss:
			_foe_bar(P, r.last, r.up, r.flying, r.big, left, r.elite)
	for h in g.heroes:
		# hết máu nhưng đòn chưa chạm thì trên hình vẫn đang đứng
		if h.dead and h.respawn < 1000.0 and g.stage.now >= h.end.get("when", 0.0):
			_faint(P, h)
	for tw in g.towers:
		if tw.frozen_t > 0.0:   # còn bao lâu thì bắn lại được
			var top: Vector2 = g.scr(tw.position, 2.7)
			P.ring(top, 8.0, Color(0.05, 0.10, 0.18, 0.45), 4.0, 0.0, TAU)
			P.ring(top, 8.0, Color.WHITE if tw.frozen_by == "ice" else Color("#ff9a4a"), 3.0, -PI / 2, -PI / 2 + TAU * clampf(tw.frozen_t / tw.frozen_full, 0.01, 1.0))


## Số cấp dưới chân trụ.
func _draw_pips(P) -> void:
	var g = game
	for tw in g.towers:
		var n: int = tw.level + 1 if tw.branch < 0 else 4
		var k: float = g.px_at(tw.position)
		var c: Vector2 = g.scr(tw.position + Vector2(0, 30))
		for i in n:
			P.circle_o(c + Vector2((i - (n - 1) / 2.0) * 8.0 * k, 0), 2.4 * k, Color("#ffd84a") if tw.branch < 0 else Color("#ff8a4a"), 1.4)


func _floaters(P, f: Font) -> void:
	for q in game.fx.texts:
		var c: Vector2 = game.scr(q.p, q.up)
		var a := clampf(q.life * 2.0, 0.0, 1.0)
		P.push()
		P.zoom(c, game.ui)
		P.text(f, q.s, c, 16, Color(q.col, a), "center")
		P.pop()


func _boss_bar(P, f: Font) -> void:
	for r in game.stage.lingering:
		if r.boss:
			_boss_hp(P, f, Lang.t(r.name), r.hp / r.max_hp, true)
			return
	for e in game.enemies:
		if e.boss and not e.dead:
			_boss_hp(P, f, Lang.t(e.def.name), e.hp_seen() / e.max_hp, e.rage != null and e.rage.on)
			return


## Tên trùm vừa vào sân, hiện to đúng chỗ sẽ là thanh máu của nó: dải trên cùng không có ô xây nào.
const BANNER := Rect2(330, 6, 470, 50)
const BOSS_W := 330.0

## Khung thanh máu trùm: giữa bảng mạng vàng và ba nút góc phải, chật thì nhỏ lại.
func boss_rect() -> Rect2:
	var room: Vector2 = game.top_room()
	var w: float = minf(BOSS_W * game.ui, room.y - room.x)
	return Rect2(clampf(510.0 - w / 2.0, room.x, room.y - w), game.edge.position.y + 6.0, w, 50.0 * w / BOSS_W)


func _banner(P, f: Font) -> bool:
	var q: Dictionary = game.banner
	if q.is_empty():
		return false
	var a := clampf(q.life / 0.3, 0.0, 1.0) * clampf((q.T - q.life) / 0.2, 0.0, 1.0)
	var at := boss_rect()
	var c: Vector2 = at.position + Vector2(at.size.x / 2.0, 25.0)
	P.push()
	P.zoom(Vector2(c.x, at.position.y), at.size.x / BOSS_W)
	var w: float = (300.0 if q.big else 200.0) * (0.6 + 0.4 * ease(clampf((q.T - q.life) / 0.35, 0.0, 1.0), 0.3))
	var h := 46.0 if q.big else 30.0
	P.lit = false
	for i in 2:   # dải đỏ sẫm nhạt dần ra hai đầu
		var x := c.x - w / 2.0 if i == 0 else c.x
		var side := Color(0.42, 0.05, 0.04, 0.0)
		var mid := Color(0.42, 0.05, 0.04, 0.92 * a)
		for y in [0, 1]:
			P.grad_quad(PackedVector2Array([Vector2(x, c.y - h / 2.0 + y * h / 2.0), Vector2(x + w / 2.0, c.y - h / 2.0 + y * h / 2.0), Vector2(x + w / 2.0, c.y + y * h / 2.0), Vector2(x, c.y + y * h / 2.0)]),
				PackedColorArray([side, mid, mid, side] if i == 0 else [mid, side, side, mid]))
	P.lit = true
	P.text(f, q.text, c, 27 if q.big else 17, Color(1.0, 0.88, 0.55, a), "center")
	P.pop()
	return true


func _boss_hp(P, f: Font, title: String, left: float, angry := false) -> void:
	if _banner(P, f):
		return
	var w := 300.0
	var at := boss_rect()
	P.push()
	P.zoom(at.position, at.size.x / BOSS_W)
	var r := Rect2(at.position + Vector2(15, 28), Vector2(w, 12))
	P.box(panel_sb, r.grow_individual(12, 26, 12, 8))
	P.text(f, title, Vector2(r.position.x + w / 2, r.position.y - 13), 16, Color("#ffb0a0"), "center")
	P.lit = false
	P.rect(r, Color("#2b120e"))
	P.rect(Rect2(r.position, Vector2(w * clampf(left, 0.0, 1.0), r.size.y)), Color("#ff7a1f") if angry else Color("#d8402f"))
	P.rect(Rect2(r.position + Vector2(w / 2 - 1, 0), Vector2(2, r.size.y)), Color("#ffe0a0"))   # mốc đổi giai đoạn
	P.lit = true
	P.pop()


## Thông báo lớn: nước dâng, núi lửa phun.
func _notice(P, f: Font) -> void:
	var q: Dictionary = game.notice
	if q.is_empty():
		return
	var a := clampf(q.life / 0.4, 0.0, 1.0)
	var w := f.get_string_size(q.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 44.0
	var r := Rect2(Data.W / 2 - w / 2, 84 + game.edge.position.y, w, 40)
	P.push()
	P.zoom(Vector2(Data.W / 2, game.edge.position.y), minf(game.ui, game.edge.size.x / (w + 16.0)))
	bubble_sb.fill = Color(Woodcut.RED, a)
	bubble_sb.ink = Color(Woodcut.INK, a)
	P.box(bubble_sb, r)
	P.text(f, q.text, r.get_center(), 18, Color(1.0, 0.95, 0.8, a), "center")
	P.pop()


# ---------------------------------------------------------------- khối giao diện

## Nút gọi đợt đang được rê vào (null: không có), bảng xem trước hiện cạnh nút đó.
var preview = null

func _wave_buttons(P, f: Font, now: float) -> void:
	var g = game
	var list: Array = g.wave_buttons()
	var over = null
	for c in list:
		var pulse := 1.0 + sin(now * 5.0) * 0.06
		P.push()
		P.translate(c)
		P.scale(Vector2(pulse, pulse) * g.ui)
		P.circle(Vector2(1, 3), 23.0, Color(0, 0, 0, 0.35))
		P.circle(Vector2.ZERO, 22.0, Color("#8a1d1d"))
		P.ring(Vector2.ZERO, 22.0, Color("#ffcf5a"), 3.0)
		if g.countdown > 0.05:
			P.ring(Vector2.ZERO, 26.0, Color("#ffef9a"), 4.0, -PI / 2, -PI / 2 + TAU * minf(g.countdown / g.map.gap, 1.0))
		_skull(P, Vector2.ZERO, 1.15)
		P.pop()
		if g.on_wave(g.mouse, c):
			over = c
	# chỉ hiện khi rê vào nút, kẻo che mất ô xây
	preview = over
	if over != null:
		_wave_preview(P, f, over)


## Đợt tới có những quái gì, đặc điểm ra sao.
func _wave_preview(P, f: Font, c: Vector2) -> void:
	var g = game
	var rows: Array = Waves.summary(g.map, g.wave)
	var wet: bool = not g.detour(g.wave).is_empty()
	var tide := Lang.t("Nước ngập %s, quái đi %s") % [Lang.t(g.map.flood.name), Lang.t(g.map.flood.alt)] if wet else ""
	var foot := Lang.t("Gọi sớm +%d vàng, chiêu hồi thêm %d giây") % [Waves.early(g.countdown, g.wave), ceili(g.countdown)] if g.countdown > 0.0 else (Lang.t("Bấm lần nữa để gọi quái") if g.touch else Lang.t("Bấm để gọi quái"))
	var wide := func(s: String, fs: int) -> float: return f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var top: Array = Waves.elites(g.map.waves, g.wave) if g.mode == "hard" else []
	var elite := Lang.t("Tinh nhuệ: %d %s") % [top[1], Lang.t(Data.ENEMIES[top[0]].name)] if not top.is_empty() else ""
	var dug: int = g.graves_open(g.wave)
	var grave := Lang.t("%d mồ mở, mỗi mồ %d quái") % [dug, g.map.graves.who.size()] if dug > 0 else ""
	var w := maxf(maxf(wide.call(foot, 14), wide.call(grave, 14)), maxf(wide.call(tide, 14), wide.call(elite, 14))) + 28.0
	for q in rows:
		w = maxf(w, maxf(wide.call(Lang.t("%d %s") % [q[1], Lang.t(Data.ENEMIES[q[0]].name)], 15), wide.call(Lang.t(Data.ENEMIES[q[0]].desc), 13)) + 68.0)
	var h := 40.0 + rows.size() * 34.0 + 24.0 + (20.0 if wet else 0.0) + (20.0 if elite != "" else 0.0) + (20.0 if dug > 0 else 0.0)
	var k: float = minf(g.ui, (Data.H - 118.0) / h)
	var x := clampf(c.x + 34.0 * g.ui, g.edge.position.x + 8.0, g.edge.end.x - w * k - 8.0)
	if x < c.x + 28.0 * g.ui and c.x > Data.W / 2:
		x = c.x - w * k - 34.0 * g.ui
	var y := clampf(c.y - 30.0 * k, 58.0, Data.H - h * k - 60.0)
	P.push()
	P.zoom(Vector2(x, y), k)
	P.box(panel_sb, Rect2(x, y, w, h))
	P.text(f, Lang.t("Đợt %d") % (g.wave + 1), Vector2(x + 14, y + 20), 16, YELLOW)
	for i in rows.size():
		var d: Dictionary = Data.ENEMIES[rows[i][0]]
		var yy := y + 54.0 + i * 34.0
		g.icons.draw(P.ci, rows[i][0], Vector2(x + 30, yy), 19.0, Color.WHITE, P.xf)
		P.text(f, Lang.t("%d %s") % [rows[i][1], Lang.t(d.name)], Vector2(x + 54, yy - 7), 15, Color("#ffb0a0") if d.get("boss", false) else Color.WHITE)
		P.text(f, Lang.t(d.desc), Vector2(x + 54, yy + 9), 13, CREAM)
	if wet:
		P.text(f, tide, Vector2(x + 14, y + h - 35), 14, Color("#9fe0ff"))
	if elite != "":
		P.text(f, elite, Vector2(x + 14, y + h - (55 if wet else 35)), 14, ELITE)
	if dug > 0:
		P.text(f, grave, Vector2(x + 14, y + h - 35 - 20 * (int(wet) + int(elite != ""))), 14, GRAVE)
	P.text(f, foot, Vector2(x + 14, y + h - 15), 14, YELLOW)
	P.pop()


## Mọi thứ _abilities hiện ra. Vòng hồi chiêu chia 240 nấc, thanh máu chia theo điểm ảnh, đủ mịn mà không phải vẽ lại mỗi khung.
func _skills_key() -> Array:
	var g = game
	var out := [g.touch, g.icons.tex]
	for b in g.action_buttons():
		var h = b.h
		var left: float = _wait(b)
		out.append_array([b.p, _picked(b), ceili(left), int(left / _full(b) * 240.0), g.mouse.distance_to(b.p) < 27.0 * g.ui])
		if h == null:
			out.append_array([g.spell_up.get(b.id, []).hash()])
		if h != null:
			out.append_array([h.hid, h.dead, h.level, int(clampf(h.hp_seen() / h.max_hp, 0.0, 1.0) * 84.0), int(h.skill_cd / h.hdef.skills[0].cd * 60.0)])
	return out


## Nút đang được chọn không.
func _picked(b: Dictionary) -> bool:
	return game.hero_sel == b.h if b.id == "hero" else game.ability == b.id


## Còn bao nhiêu giây nữa nút này dùng lại được, và cả lượt chờ dài bao nhiêu.
func _wait(b: Dictionary) -> float:
	if b.id == "hero":
		return b.h.respawn if b.h.dead else 0.0
	return game.cd[b.id]


func _full(b: Dictionary) -> float:
	return b.h.HERO_DOWN if b.id == "hero" else Data.ABIL[b.id].cd


func _abilities(P, f: Font) -> void:
	var g = game
	var tip := ""
	var tip_x := 0.0
	var list: Array = g.action_buttons()
	for i in list.size():
		var b: Dictionary = list[i]
		var id: String = b.id
		var h = b.h
		var c: Vector2 = b.p
		P.push()
		P.zoom(c, g.ui)
		_round_btn(P, c, 27.0, _picked(b))
		if id == "hero":
			g.icons.draw(P.ci, h.suit(), c + Vector2(0, -1), 21.0, Color.WHITE, P.xf)
		else:
			_disc(P, c, 20.8, Color(Data.ABIL[id].col))
			g.icons.draw(P.ci, "reinf_call" if id == "reinf" else id, c, 20.0, Color.WHITE, P.xf)
		var left := _wait(b)
		var frac := left / _full(b)
		if frac > 0.02:
			var pts := PackedVector2Array([c])
			pts.append_array(Painter.arc_pts(c, 22.0, -PI / 2, -PI / 2 + TAU * minf(frac, 0.99), 24))
			P.poly(pts, Color(0, 0, 0, 0.62))
			P.text(f, "%ds" % ceili(left), c, 15, Color.WHITE, "center")
		if id == "hero":
			# chiêu của tướng tự ra: vòng xanh quanh chân dung đầy lại là sắp ra chiêu
			if not h.dead:
				var full: float = 1.0 - h.skill_cd / h.hdef.skills[0].cd
				P.ring(c, 23.0, Color("#6fe0ff") if full < 1.0 else Color("#fff2a8"), 2.4, -PI / 2, -PI / 2 + TAU * clampf(full, 0.01, 1.0))
			P.hp_bar(c + Vector2(0, 31), 42.0, clampf(h.hp_seen() / h.max_hp, 0.0, 1.0), Color("#ffd24a"))
			P.circle(c + Vector2(20, -19), 9.0, Color("#123247"))
			P.text(f, str(h.level), c + Vector2(20, -19), 14, Color("#bfe8ff"), "center")
		else:
			_spell_pips(P, c, id)
		P.pop()
		if g.mouse.distance_to(c) < 27.0 * g.ui:
			tip_x = c.x
			if id == "hero":
				var s: Dictionary = h.hdef.skills[0]
				tip = Lang.t("%s (đang ngất)") % Lang.t(h.hdef.name) if h.dead else Lang.t("%s, tự ra chiêu %s") % [Lang.t(h.hdef.name), Lang.t(s.name)]
			else:
				tip = "%s: %s" % [Lang.t(Data.ABIL[id].name), _spell_text(id)]
			if not g.touch:
				tip += " [%d]" % (i + 1)
	if tip != "":
		var at := Vector2(maxf(g.edge.position.x + 14.0, tip_x - 28.0 * g.ui), g.low(Vector2(0, 530)).y)
		P.push()
		P.zoom(at, g.ui)
		_tip(P, f, at, tip)
		P.pop()


## Chiêu id đang làm được gì: đã nâng thì ghi nhánh đang theo.
func _spell_text(id: String) -> String:
	var q: Dictionary = game.boon(id)
	return Lang.t(Data.ABIL[id].desc) if q.is_empty() else "%s, %s" % [Lang.t(q.name), Spells.info(q, q.i + 1)]


## Ba chấm bậc dưới đáy nút chiêu đã nâng.
func _spell_pips(P, c: Vector2, id: String) -> void:
	if not game.spell_up.has(id):
		return
	for i in Spells.MAX:
		P.circle(c + Vector2((i - 1) * 9.0, 25.0), 4.0, Color("#1d140c"))
		P.circle(c + Vector2((i - 1) * 9.0, 25.0), 2.8, Color("#ffd24a") if i < game.spell_up[id][1] else Color("#6b5a40"))


## Dòng hướng dẫn ở đáy màn hình, chỉ hiện khi cần.
func _hint(P, f: Font) -> void:
	var g = game
	var s := ""
	if g.hero_sel != null:
		s = Lang.t("%s: bấm chỗ trên đường, hoặc bấm quái cần đánh") % Lang.t(g.hero_sel.hdef.name)
	elif g.ability != "":
		s = Lang.t("Chọn chỗ dùng %s, chuột phải để hủy") % Lang.t(Data.ABIL[g.ability].name)
	elif g.rally_tower != null:
		s = Lang.t("Chọn chỗ trên đường gần trại lính")
	elif g.wave == 0 and g.towers.is_empty() and g.menu.is_empty() and not g.guide.active():
		s = Lang.t("Bấm ô đá để xây trụ, bấm đầu lâu để gọi quái")
	if s != "":
		if g.touch:   # không có chuột phải: bấm lại chính nút đó để hủy
			s = s.replace(Lang.t(", chuột phải để hủy"), "")
		var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 28.0
		var x0: float = g.low(Vector2(388, 0)).x   # bên phải hàng nút
		var x1: float = g.edge.end.x - 8.0
		var k: float = minf(g.ui, (x1 - x0) / w)
		var at := Vector2(clampf(600 - w * k / 2, x0, x1 - w * k), g.low(Vector2(0, 592)).y)
		var r := Rect2(at, Vector2(w, 32))
		P.push()
		P.zoom(at, k)
		P.box(panel_sb, r)
		P.text(f, s, r.get_center(), 15, YELLOW, "center")
		P.pop()


## Vòng sáng quanh chỗ cần bấm ở bước đang dạy, nằm trên cả vòng nút tháp.
func _guide_ring(P, now: float) -> void:
	var q = game.guide
	if not q.active() or q.step() < 0:
		return
	var at: Vector2 = q.target()
	if at.is_finite():
		var k := fmod(now, 1.1) / 1.1
		P.push()
		P.zoom(at, game.ui)
		P.ring(at, 30.0 + 14.0 * k, Color(1.0, 0.92, 0.45, 1.0 - k), 4.0)
		P.ring(at, 30.0, Color("#ffe96a"), 3.0)
		P.pop()


## Khung dạy từng bước ở màn 1.
func _guide(P, f: Font) -> void:
	var q = game.guide
	if not q.active() or q.step() < 0:
		return
	var k: float = q.zoom()
	var r: Rect2 = q.box()
	var sk: Rect2 = q.skip_rect()
	var hot := sk.has_point(game.mouse)
	P.push()
	P.zoom(r.position, k)
	sk = Rect2(r.position + (sk.position - r.position) / k, sk.size / k)
	r.size /= k
	P.box(panel_sb, r)
	P.text(f, Lang.t("Hướng dẫn %d/%d") % [q.step() + 1, q.TEXT.size()], r.position + Vector2(14, 20), 15, Color("#9fe0ff"))
	P.rect(sk, Color("#4a3722") if hot else Color("#2c1f12"))
	P.rect_line(sk, GOLD, 1.0)
	P.text(f, Lang.t("Bỏ qua"), sk.get_center(), 15, Color.WHITE if hot else CREAM, "center")
	var lines := Painter.wrap(f, _no_keys(Lang.t(q.TEXT[q.step()])), 15, r.size.x - 28.0)
	for i in lines.size():
		P.text(f, lines[i], r.position + Vector2(14, 45 + i * 20), 15, YELLOW)
	P.pop()


## Màn cảm ứng không có phím: bỏ số phím "[1]" trong câu.
func _no_keys(s: String) -> String:
	if game.touch:
		for i in range(1, 6):
			s = s.replace(" [%d]" % i, "")
	return s


func _menu(P, f: Font) -> void:
	var g = game
	if g.menu.is_empty():
		return
	var mc: Vector2 = g.menu_center()
	P.ring(mc, (66.0 if g.menu.kind != "build" else 70.0) * g.ui, Color(1.0, 0.9, 0.6, 0.55), 2.0)
	var hb = g.hovered_button(g.mouse)
	for b in g.menu_buttons():
		var c: Vector2 = b.p
		var icon: String = b.icon
		var hot: bool = hb != null and hb.p == c
		var r := 26.0 if hot and b.ok else 24.0
		P.push()
		P.zoom(c, g.ui)
		_round_btn(P, c, r, hot and b.ok)
		if Data.TOWERS.has(icon):
			g.icons.draw(P.ci, "%s_%d" % [icon, b.look], c + Vector2(0, -5), 25.0, Color.WHITE if b.ok else Color(0.45, 0.42, 0.42), P.xf)
		elif icon.begins_with("art_"):
			_disc(P, c, 20.0, Color(Emblems.DISC[g.menu.tw.kind]))
			g.icons.draw(P.ci, icon, c + Vector2(0, -3), 17.0, Color.WHITE if b.ok or b.rank > 0 else Color(0.62, 0.58, 0.56), P.xf)
			for i in Arts.MAX:   # chấm vàng: đã mua mấy bậc
				P.circle(c + Vector2((i - 1) * 8.0, -19.0), 3.4, Color("#1d140c"))
				P.circle(c + Vector2((i - 1) * 8.0, -19.0), 2.3, Color("#ffd24a") if i < b.rank else Color("#6b5a40"))
		else:
			g.icons.draw(P.ci, "aim_" + b.aim if icon == "aim" else icon, c + Vector2(0, -3 if b.cost >= 0 else 0), 17.0, Color.WHITE if b.ok else Color(0.45, 0.42, 0.42), P.xf)
		if b.cost >= 0:
			P.lit = false
			var rr := Rect2(c.x - 20, c.y + 15, 40, 17)
			P.rect(rr, Color("#1d140c"))
			P.rect_line(rr, GOLD, 1.0)
			P.lit = true
			P.text(f, ("+%d" if icon == "sell" else "%d") % b.cost, Vector2(c.x, c.y + 23), 14, Color("#ffd84a") if b.ok else Color("#ff9a8a"), "center")
		P.pop()
	var title := ""
	var line1 := ""
	var line2 := ""
	var line3 := ""
	var col2 := Color("#ffb0a0")
	if hb != null:
		title = hb.title
		line1 = hb.info
		if hb.get("full", false):
			line2 = Lang.t("Tối đa")
			col2 = GREEN
		elif hb.cost > 0 and not hb.ok:
			line2 = Lang.t("Thiếu %d vàng") % (hb.cost - g.gold)
		elif g.touch and hb.ok and hb.icon != "rally" and not hb.get("keep", false):
			line2 = Lang.t("Bấm lần nữa để chọn")
			col2 = GREEN
	elif g.menu.kind == "tower":
		var tw = g.menu.tw
		title = Lang.t(tw.title()) + ("" if tw.branch >= 0 else Lang.t(" cấp %d") % (tw.level + 1))
		var dm: Array = tw.shown_dmg() if tw.kind != "poison" else []
		if tw.kind == "drum":
			line1 = Lang.t("Trụ bắn nhanh +%d%%") % roundi(tw.haste() * 100)
			if tw.might() > 0.0:
				line1 += Lang.t(", sát thương +%d%%") % roundi(tw.might() * 100)
			line2 = Lang.t("Sát thương %d-%d, nhịp %s giây") % [dm[0], dm[1], Lang.num(tw.pace(), 1)]
			col2 = CREAM
		elif tw.kind == "poison":
			line1 = Lang.t("Độc %d mỗi giây, tốc độ %s giây") % [roundi(tw.venom()), Lang.num(tw.pace(), 1)]
			line2 = Lang.t("Ưu tiên %s") % Lang.t(tw.AIMS[tw.aim][1])
			col2 = Color("#9fe0ff")
		elif tw.kind == "mirror":
			line1 = Lang.t("Mỗi giây %d máu, bám đủ %d giây thì %d") % [dm[0], int(Data.WARM), dm[1]]
			line2 = Lang.t("Ưu tiên %s") % Lang.t(tw.AIMS[tw.aim][1])
			col2 = Color("#9fe0ff")
		elif tw.kind == "barracks":
			line1 = Lang.t("3 lính, máu %d, sát thương %d-%d") % [tw.stat("hp"), dm[0], dm[1]]
		else:
			line1 = Lang.t("Sát thương %d-%d, tốc độ %s giây") % [dm[0], dm[1], Lang.num(tw.pace(), 1)]
			line2 = Lang.t("Ưu tiên %s") % Lang.t(tw.AIMS[tw.aim][1])
			col2 = Color("#9fe0ff")
		line3 = Lang.t("Đã gây %d sát thương") % roundi(g.stats.of(tw).dmg)
		if line2 == "":
			line2 = line3
			line3 = ""
			col2 = DEALT
	if title == "":
		return
	var w := 236.0
	for q in [[title, 16], [line1, 14], [line2, 14], [line3, 14]]:
		w = maxf(w, f.get_string_size(q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, q[1]).x + 24.0)
	var h := 50.0 if line2 == "" else (68.0 if line3 == "" else 86.0)
	var x := clampf(mc.x - w * g.ui / 2, g.edge.position.x + 8.0, g.edge.end.x - w * g.ui - 8.0)
	var y: float = mc.y - (106.0 + h) * g.ui
	if y < 56.0 * g.ui:
		y = mc.y + (102.0 if g.menu.kind != "build" else 112.0) * g.ui
	P.push()
	P.zoom(Vector2(x, y), g.ui)
	P.box(panel_sb, Rect2(x, y, w, h))
	P.text(f, title, Vector2(x + 12, y + 16), 16, YELLOW)
	P.text(f, line1, Vector2(x + 12, y + 35), 14, CREAM)
	if line2 != "":
		P.text(f, line2, Vector2(x + 12, y + 53), 14, col2)
	if line3 != "":
		P.text(f, line3, Vector2(x + 12, y + 71), 14, DEALT)
	P.pop()


# ---------------------------------------------------------------- icon

## Bong bóng lời thoại có đuôi chỉ xuống người nói.
func _bubble(P, f: Font, anchor: Vector2, text: String, a: float) -> void:
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 24.0
	var h := 28.0
	var u: float = game.ui
	var at := Vector2(clampf(anchor.x - w * u / 2, 6.0, Data.W - w * u - 6.0), clampf(anchor.y - h * u, 56.0 * u, Data.H - (h + 70.0) * u))
	var x := at.x
	var y := at.y
	P.push()
	P.zoom(at, u)
	anchor = at + (anchor - at) / u
	var paper := Color(Woodcut.SHEET, a)
	paper_sb.fill = paper
	paper_sb.ink = Color(Woodcut.INK, a)
	var tx := clampf(anchor.x, x + 14.0, x + w - 14.0)
	P.box(paper_sb, Rect2(x, y, w, h))
	P.lit = false
	P.poly(PackedVector2Array([Vector2(tx - 6, y + h - 2), Vector2(tx + 6, y + h - 2), Vector2(tx, y + h + 8)]), paper)
	P.polyline(PackedVector2Array([Vector2(tx - 6, y + h - 1), Vector2(tx, y + h + 8), Vector2(tx + 6, y + h - 1)]), Color(Woodcut.INK, a), 1.8)
	P.lit = true
	P._apply()
	Ink.write(P.ci, f, text, Vector2(x + w / 2, y + h / 2), 15, Color(Woodcut.INK, a), "center", P.sharp())
	P.pop()


## Cái loa: đang bật thì có hai vòng sóng, đang tắt thì có dấu gạch đỏ.
func _speaker(P, c: Vector2, on: bool) -> void:
	var col := Color.WHITE if on else Color(0.72, 0.68, 0.62)
	P.rect(Rect2(c.x - 9, c.y - 3.5, 5, 7), col)
	P.poly(PackedVector2Array([c + Vector2(-5, -3.5), c + Vector2(1, -8), c + Vector2(1, 8), c + Vector2(-5, 3.5)]), col)
	if on:
		P.ring(c + Vector2(1, 0), 5.0, col, 1.8, -PI / 3.4, PI / 3.4)
		P.ring(c + Vector2(1, 0), 9.0, col, 1.8, -PI / 3.4, PI / 3.4)
	else:
		P.line(c + Vector2(-9, 9), c + Vector2(9, -9), Color("#ff5a45"), 3.0)


func _tip(P, f: Font, pos: Vector2, label: String) -> void:
	var w := f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 18.0
	P.box(panel_sb, Rect2(pos, Vector2(w, 26)))
	P.text(f, label, pos + Vector2(9, 13), 14, YELLOW)


## Mảng tròn màu lót dưới biểu tượng chiêu, phía trên sáng hơn cho nổi khối.
func _disc(P, c: Vector2, r: float, col: Color) -> void:
	P.lit = false
	P.circle(c, r, col.darkened(0.45))
	P.circle(c + Vector2(0, -0.6), r - 1.4, col)
	P.circle(c + Vector2(-1.5, -4.5), r - 6.5, Color(col.lightened(0.22), 0.55))
	P.lit = true


func _round_btn(P, c: Vector2, r: float, active: bool) -> void:
	if active:
		P.circle(c, r + 5.0, Color(1.0, 0.9, 0.45, 0.35))
	if not Sprites.draw(P.ci, "ui_btn", 1 if active else 0, P.xf * Transform2D(0.0, Vector2(r, r) / 25.0, 0.0, c)):
		_btn_art(P, active)


## Nút tròn: vành vàng chạm khắc, lòng gỗ. Vẽ ở gốc toạ độ, bán kính 25.
static func _btn_art(P, active: bool) -> void:
	P.circle(Vector2(1.5, 3.5), 26.0, Color(0, 0, 0, 0.3))
	P.circle_o(Vector2.ZERO, 25.0, Color("#ffd76a") if active else Color("#c4933d"), 1.2)
	for i in 24:
		var d := Vector2.from_angle(TAU * i / 24.0)
		P.line(d * 21.8, d * 24.4, Color(0.3, 0.16, 0.03, 0.5), 0.8)
	P.ring(Vector2.ZERO, 24.2, Color(1, 0.95, 0.7, 0.6), 0.7, PI, PI * 1.6)
	P.circle_o(Vector2.ZERO, 20.6, Color("#5b3b21"), 1.2)
	P.lit = false
	for i in 9:
		var y := -17.0 + i * 4.2
		var w := sqrt(maxf(0.0, 19.6 * 19.6 - y * y))
		P.line(Vector2(-w, y), Vector2(w, y + P.rnd(-0.8, 0.8)), Color(0.14, 0.06, 0.02, 0.4), 0.7)
	P.lit = true
	P.ring(Vector2.ZERO, 19.4, Color(0, 0, 0, 0.35), 2.0, PI, TAU)


## Bảng trạng thái: tấm gỗ ghép, nẹp vàng, đinh tán ở góc.
static func _panel_art(P) -> void:
	P.rect(Rect2(3, 5, PANEL_W + 2.0, 42), Color(0, 0, 0, 0.3))
	for i in 3:
		P.wood(Rect2(2, 2 + i * 14, PANEL_W, 14), P.jitter(Color("#4f321c"), 0.12))
	P.rect(Rect2(6, 6, PANEL_W - 8.0, 34), Color(0.05, 0.02, 0.01, 0.35))
	P.rect_line(Rect2(2, 2, PANEL_W, 42), Color("#d9a94b"), 2.4)
	P.rect_line(Rect2(4.4, 4.4, PANEL_W - 4.8, 37.2), Color(0.2, 0.1, 0.02, 0.7), 0.9)
	for x in [6.0, PANEL_W - 2.0]:
		for y in [6.0, 40.0]:
			P.poly_o(PackedVector2Array([Vector2(x - 5, y), Vector2(x, y - 5), Vector2(x + 5, y), Vector2(x, y + 5)]), Color("#e8bd5a"), 0.9)
			P.circle(Vector2(x, y), 1.8, Color("#c5362a"))


static func register(sprites) -> void:
	sprites.add("ui_btn", Vector2(64, 66), Vector2(32, 32), 2, func(P, i): _btn_art(P, i == 1), 0.6)
	sprites.add("ui_panel", Vector2(PANEL_W + 10.0, 52), Vector2.ZERO, 1, func(P, _i): _panel_art(P), 0.6)


func _heart(P, c: Vector2) -> void:
	var left := Painter.cubic_pts(Vector2(0, 7), Vector2(-12, -2), Vector2(-7, -11), Vector2(0, -5))
	var right := Painter.cubic_pts(Vector2(0, -5), Vector2(7, -11), Vector2(12, -2), Vector2(0, 7))
	var pts := PackedVector2Array()
	for i in left.size():
		pts.append(c + left[i])
	for i in range(1, right.size() - 1):
		pts.append(c + right[i])
	P.poly(pts, Color("#e8394a"))


func _coin(P, c: Vector2, r: float) -> void:
	P.circle(c + Vector2(0, 1), r, Color("#b8860b"))
	P.circle(c, r, Color("#ffd24a"))
	P.circle(c + Vector2(-2, -2), r * 0.35, Color("#fff3b0"))


func _skull(P, c: Vector2, s: float) -> void:
	P.push()
	P.translate(c)
	P.scale(Vector2(s, s))
	var bone := Color("#f2eee4")
	var dark := Color("#2a1a10")
	P.circle(Vector2(0, -2), 8.0, bone)
	P.rect(Rect2(-5, 3, 10, 6), bone)
	P.circle(Vector2(-3, -2), 2.4, dark)
	P.circle(Vector2(3, -2), 2.4, dark)
	P.rect(Rect2(-3, 6, 1.5, 3), dark)
	P.rect(Rect2(1.5, 6, 1.5, 3), dark)
	P.pop()
