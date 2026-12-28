extends Control
## Thông báo nhỏ khi đạt thành tựu. Trong trận thì tự tìm chỗ không che ô xây trụ; không nhận chuột.

const Lang = preload("res://scripts/lang.gd")
const Data = preload("res://scripts/data.gd")
const Painter = preload("res://scripts/painter.gd")
const Woodcut = preload("res://scripts/woodcut.gd")
const Ink = preload("res://scripts/ink.gd")

const SECS := 3.5
const H := 30.0

var game
var _queue: Array = []
var _text := ""
var _more := ""
var _life := 0.0
var _at := Rect2()
var _k := 1.0   # to theo cỡ nút trong trận
var _sb: Woodcut = Woodcut.make(Woodcut.SHEET, Woodcut.Paper, 15)


func _ready() -> void:
	size = Vector2(Data.W, Data.H)
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_repeat = TEXTURE_REPEAT_ENABLED


## rows: các dòng của Feats.LIST vừa đạt.
func push(rows: Array) -> void:
	_queue.append_array(rows)


func _process(delta: float) -> void:
	if _life > 0.0:
		_life -= delta
		queue_redraw()
	elif not _queue.is_empty() and not game.loading:
		var q: Array = _queue.pop_front()
		_text = Lang.t("Thành tựu: %s") % Lang.t(q[1])
		_more = Lang.t("+%d điểm nâng cấp") % q[3] if q[3] > 0 else ""
		_life = SECS
		_k = game.ui if game.screen == "play" else 1.0
		_at = place(Vector2(_wide(_text) + (_wide(_more) + 12.0 if _more != "" else 0.0) + 46.0, H) * _k)
		game.sfx.play("levelup", 0.2, 0.0, -6.0)
		queue_redraw()


func _wide(s: String) -> float:
	return game.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x


## Chỗ đặt thông báo cỡ `want`: trong trận thì chọn chỗ đầu tiên không đụng ô xây, nút gọi đợt và thanh máu trùm.
func place(want: Vector2) -> Rect2:
	var mid := (Data.W - want.x) / 2.0
	if game.screen != "play":
		return Rect2(game.edge.end - want - Vector2(8, 8), want)
	if game.over or game.win:
		return Rect2(Vector2(mid, 8), want)
	var e: Rect2 = game.edge
	var u: float = game.ui
	var best := Rect2()
	var least := INF
	for p in [Vector2(maxf(320, e.position.x + 320 * u), e.position.y + 8), Vector2(e.end.x - want.x - 8, e.position.y + 56 * u), Vector2(e.position.x + 10, e.position.y + 56 * u), Vector2(mid, e.position.y + 56 * u), Vector2(e.end.x - want.x - 8, e.end.y - 84 * u), Vector2(mid, e.end.y - 84 * u), Vector2(e.position.x + 10, e.end.y - 110 * u)]:
		var r := Rect2(p, want)
		var hit := overlap(r)
		if hit < least:
			least = hit
			best = r
		if hit == 0.0:
			break
	return best


## Diện tích mà khung r che mất của các chỗ cần bấm hoặc cần nhìn.
func overlap(r: Rect2) -> float:
	var g = game
	var u: float = g.ui
	var spots := []
	for q in g.slots:
		var k: float = g.px_at(q.p)
		var c: Vector2 = g.scr(q.p)
		var tall := 74.0 if q.tower != null else 24.0
		spots.append(Rect2(c - Vector2(32, tall) * k, Vector2(64, tall + 24.0) * k))
	for c in g.wave_buttons():
		spots.append(Rect2(c - Vector2(26, 26) * u, Vector2(52, 52) * u))
	for b in g.menu_buttons():
		spots.append(Rect2(b.p - Vector2(26, 26) * u, Vector2(52, 58) * u))
	for c in [Data.BTN_SOUND, Data.BTN_SPEED, Data.BTN_PAUSE]:
		spots.append(Rect2(g.spot(c) - Vector2(22, 22) * u, Vector2(44, 44) * u))
	if g.mode != "":
		spots.append(Rect2(g.edge.position + Vector2(10, 55) * u, Vector2(180, 24) * u))
	if g.enemies.any(func(e): return e.boss):
		spots.append(g.hud.boss_rect())
	if g.guide.active():
		spots.append(g.guide.box())
	return spots.reduce(func(a, s): return a + r.intersection(s).get_area(), 0.0)


func _draw() -> void:
	if _life <= 0.0:
		return
	var a := minf(clampf(_life / 0.4, 0.0, 1.0), clampf((SECS - _life) / 0.2, 0.0, 1.0))
	var P = Painter.new(self)
	P.lit = false
	_sb.fill = Color(Woodcut.SHEET, a)
	_sb.ink = Color(Woodcut.INK, a)
	P.zoom(_at.position, _k)
	var r := Rect2(_at.position, _at.size / _k)
	P.box(_sb, r)
	medal(P, r.position + Vector2(20, H / 2.0), 8.0, a)
	P._apply()
	Ink.write(self, game.font, _text, r.position + Vector2(36, H / 2.0), 16, Color(Woodcut.INK, a), "left", P.sharp())
	if _more != "":
		Ink.write(self, game.font, _more, Vector2(r.end.x - 12.0, r.get_center().y), 16, Color(Woodcut.BLUE, a), "right", P.sharp())


## Huy chương: hai dải băng và một đồng tròn có sao.
static func medal(P, c: Vector2, r: float, a := 1.0, on := true) -> void:
	var red := Color("#c5362a") if on else Color("#5a5048")
	var gold := Color("#ffd24a") if on else Color("#7d7264")
	for s in [-1.0, 1.0]:
		P.poly(PackedVector2Array([c + Vector2(s * r * 0.1, r * 0.4), c + Vector2(s * r * 0.95, r * 0.4), c + Vector2(s * r * 1.05, r * 1.65), c + Vector2(s * r * 0.55, r * 1.3), c + Vector2(s * r * 0.15, r * 1.6)]), Color(red, a))
	P.flat_circle(c, r, Color(gold.darkened(0.35), a))
	P.flat_circle(c, r * 0.84, Color(gold, a))
	var pts := PackedVector2Array()
	for k in 10:
		pts.append(c + Vector2.from_angle(-PI / 2 + k * PI / 5) * r * (0.26 if k % 2 else 0.58))
	P.poly(pts, Color(gold.lightened(0.55) if on else Color("#4a423a"), a))
