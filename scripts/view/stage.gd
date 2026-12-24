extends Node3D
## Lớp hình của ván chơi: nhân vật, tháp, đạn, vòng trên đất. Chỉ đọc trạng thái từ game, không đổi luật chơi.

const V = preload("res://scripts/view/view3d.gd")
const Actor = preload("res://scripts/view/actor.gd")
const Towers = preload("res://scripts/view/towers3d.gd")
const Data = preload("res://scripts/data.gd")
const Moves = preload("res://scripts/view/moves.gd")

const DECALS := 24
## Vệt chém hiện sớm hơn lúc chạm từng này giây, để lưỡi vừa quét tới nơi thì chớp trắng.
const SLASH_LEAD := 0.05
## Khựng hình: dài bao lâu, và cách nhau ít nhất bao lâu (dày hơn thì thành giật cục).
const STOP := 0.06
const STOP_GAP := 0.25
## Quái đi ngả nào cũng ra từ mép; vừa thấy lần đầu mà đã đi quá từng này là quái được gọi lên.
const SUMMONED_D := 20.0
## Hướng quay mặt ra phía người chơi.
const TO_CAMERA := 0.35


## Phần hình của một nhân vật: đã diễn tới đâu so với sổ ghi của luật chơi.
class Rec:
	var a
	var enemy := false
	var hero := false
	## Quái to, trùm, tướng: vẫn diễn đủ khi trận đông.
	var major := false
	var big := false
	var boss := false
	var flying := false
	## Đã có bụi riêng theo nhịp giậm chân trong luật chơi (Quỷ Núi, Vua Xương, Hoả Thần).
	var stomper := false
	var up := 0.0
	var name := ""
	var last := Vector2.ZERO
	var face := 0.0
	var h := 0.0
	var atk := 0
	var hit := 0
	var skill := 0
	var step := 0
	var tint := Color.WHITE
	var slash_at := INF
	## Đòn đã trúng theo luật nhưng trên hình chưa chạm (trỏ thẳng vào mục trong `hits`, không chép).
	var wait: Array = []
	var hp := 0.0
	var max_hp := 1.0
	## Đòn kết liễu, giữ lại vì thực thể bị giải phóng ngay cuối khung hình.
	var end := {}
	var lingering := false
	var smoke := 0.0
	## Lúc bắt đầu ăn mừng / trêu ngươi: -1 chưa hẹn, INF đã làm.
	var mood := -1.0
	var frame := 0

var game
var trails: Array = []
var _actors := {}     # id thực thể → Rec
var _dying: Array = []   # Rec
## Đã hết máu nhưng lưỡi đao chưa chạm tới trên hình: còn đứng đó (hud vẫn vẽ thanh máu).
var lingering: Array = []   # Rec
## Giờ của phần hình: bằng game.t, nhưng vẫn chạy tiếp sau khi thắng / thua để diễn nốt.
var now := 0.0
var _frame := 0
var _stop_t := -1.0
## Chiêu giậm đất của tướng vừa ra: chỗ đứng và lúc hết hiệu lực, để phân biệt với đạn nổ.
var _skill_from := Vector2.INF
var _skill_end := -1.0
var _towers := {}     # id tháp → {n, look, parts, crew, atk, born}
var _shots := {}      # đạn → nút 3D
var _lost := {}       # tên bay tới con quái đã chết từ khung trước (sẽ cắm đất) → k01 lúc mất đích
var _headless := DisplayServer.get_name() == "headless"
var _t := 0.0
var _flag: Node3D
## Chỗ đầu từng tướng khi nằm ngất: id thực thể → vị trí 3D.
var heads := {}


func clear() -> void:
	for id in _actors:
		_actors[id].a.queue_free()
	for r in _dying + lingering:
		r.a.queue_free()
	for id in _towers:
		_towers[id].n.queue_free()
	for k in _shots:
		_shots[k].queue_free()
	_actors.clear()
	_dying.clear()
	lingering.clear()
	_stop_t = -1.0
	_skill_end = -1.0
	_towers.clear()
	_shots.clear()
	_lost.clear()
	trails.clear()
	heads.clear()


## Đạn đã nổ / trúng đích: bỏ hình.
func drop(p: Dictionary) -> void:
	var n = p.get("node")
	if n != null:
		_shots.erase(n.get_instance_id())
		# Game trừ máu xong mới gọi tới đây nên không hỏi con quái còn sống không: chính mũi này có thể vừa giết nó.
		if _lost.erase(n.get_instance_id()) or p.k == "rain":
			game.fx.stick_arrow(p.to if p.k == "rain" else p.lp, yaw_of(Vector2(n.basis.z.x, n.basis.z.z)), p.k == "heavy")
		n.queue_free()
		p.erase("node")


func sync(dt: float) -> void:
	if _headless:
		return
	_t += dt
	if game.screen == "play" and not game.over and not game.win:
		now = game.t
	else:
		now += dt
	Actor.thrift = _actors.size() > 40
	_sync_actors(dt)
	_sync_towers(dt)
	_sync_shots(dt)
	_sync_ground()


# ---------------------------------------------------------------- nhân vật

static func yaw_of(d: Vector2) -> float:
	return atan2(d.x, d.y)


func _spawn(id: int, o, at: Vector2, face: float, size: float, how: String) -> Rec:
	var a = Actor.new()
	add_child(a)
	a.setup(o.look(), game.view.at(at), face)
	a.floor_at = game.view.ground
	a.scl *= size
	a.appear(how)
	var r := Rec.new()
	r.a = a
	r.last = at
	r.face = face
	r.h = game.view.ground(at)
	r.atk = o.atk_n
	r.hit = o.hit_n
	r.skill = o.skill_n if "skill_n" in o else 0
	r.step = a.step_n
	r.hp = o.hp
	r.max_hp = o.max_hp
	_actors[id] = r
	return r


func _spawn_enemy(id: int, e) -> Rec:
	var how := "rise" if e.d > SUMMONED_D and not e.flying and e.snd != "wolf" else "run"
	var r := _spawn(id, e, e.position, yaw_of(e.path.dir_at(e.d)), e.def.get("size", 1.0), how)
	r.enemy = true
	r.big = e.def.get("big", false)
	r.major = r.big
	r.boss = e.boss
	r.flying = e.flying
	r.stomper = e.snd == "ogre"
	r.up = e.up()
	r.name = e.def.name
	return r


func _sync_actors(dt: float) -> void:
	_frame += 1
	var live := 0
	for e in game.enemies:
		if e.dead or e.d < -14.0:
			continue
		live += 1
		var id: int = e.get_instance_id()
		var r: Rec = _actors.get(id)
		if r == null:
			r = _spawn_enemy(id, e)
		r.frame = _frame
		if dt <= 0.0:
			continue
		var fights: bool = e.stopped and game.alive(e.blocker)
		var face: float = yaw_of(e.blocker.position - e.position if fights else e.path.dir_at(e.d))
		if r.mood >= 0.0:
			face = TO_CAMERA
		r.a.look_at_yaw(face if fights and (r.major or not Actor.thrift) else NAN)
		var iced: bool = e.stun_t > 0.0 and e.slow_t > 0.0
		if iced and r.a._come == "":
			r.a.freeze(dt)
		# thua rồi thì luật chơi đứng yên, đừng để quái giậm chân tại chỗ
		_move(r, e, dt, face, 1.15 + sin(_t * 3.4 + e.off) * 0.10 if e.flying else 0.0, 0.0 if e.stopped or game.over else e.speed())
		if r.skill != e.skill_n:
			r.skill = e.skill_n
			if e.def.has("dodge"):
				r.a.dodge()
			else:
				r.a.act(Moves.STOMP[0] if e.def.has("stomp") else "cast", Moves.STOMP[2])
		var tint := Color.WHITE
		if iced:
			tint = Color(0.8, 1.15, 1.75)   # đông cứng: xanh băng, không phải vàng choáng
		elif e.stun_t > 0.0:
			tint = Color(1.25, 1.2, 0.8)
		elif e.slow_t > 0.0:
			tint = Color(0.62, 0.85, 1.5)
		elif e.burn_t > 0.0:
			tint = Color(1.5, 0.85, 0.6)
			var rng: RandomNumberGenerator = game.fx.rng
			if rng.randf() < dt * 9.0:
				game.fx._add("glow", game.view.at(e.position, rng.randf_range(0.2, e.up() * 1.6)), Vector3(0, 0.9, 0), 0.17, 0.35, Color("#ff9a3a"), 0.0, -0.4)
		elif e.haste_t > 0.0:
			tint = Color(1.45, 0.75, 0.75)
		if r.tint != tint:
			r.tint = tint
			r.a.body.set_instance_shader_parameter("tint", tint)
		if game.over:
			_mood(r)
	for u in game.units:
		var id: int = u.get_instance_id()
		var r: Rec = _actors.get(id)
		if u.dead:
			if u.kind == "hero" and r != null:
				live += 1
				r.frame = _frame
				if dt > 0.0:
					if not r.a.fainted and not r.lingering:
						_linger(r, u)
					elif not r.lingering:
						r.a.tick_fainted(dt)
						heads[id] = r.a.head_at()
			continue
		live += 1
		var key: String = u.look()
		if r == null:
			# lính ra từ cửa trại, dân quân nhảy xuống, tướng đã đứng sẵn
			r = _spawn(id, u, u.position, TO_CAMERA, 1.0, {"soldier": "run", "reinf": "land"}.get(u.kind, ""))
			r.hero = u.kind == "hero"
			r.major = r.hero
			r.up = 1.2 if r.hero else 0.92
		elif r.a.key != key:
			r.a.change(key)
			r.a._born = 0.35
		r.frame = _frame
		if r.a.fainted:
			r.hit = u.hit_n
			r.atk = u.atk_n
			r.skill = u.skill_n   # chiêu vừa bấm thì gục: tỉnh dậy đừng diễn lại
			heads.erase(id)
			r.a.wake()
		if dt <= 0.0:
			continue
		var fights: bool = game.alive(u.target)
		var face: float = yaw_of(u.target.position - u.position) if fights else r.face
		if r.mood >= 0.0:
			face = TO_CAMERA
		r.a.look_at_yaw(face if fights and (r.major or not Actor.thrift) else NAN)
		_move(r, u, dt, face, 0.0, -1.0)
		if r.hero and r.skill != u.skill_n:
			r.skill = u.skill_n
			r.a.cast()
			_skill_from = u.position
			_skill_end = now + Moves.skill_lag(key) + 0.15
		if game.win:
			_mood(r)
	if live != _actors.size():
		for id in _actors.keys():
			var r: Rec = _actors[id]
			if r.frame != _frame:
				_actors.erase(id)
				_leave(r, instance_from_id(id))
	if dt <= 0.0:
		return
	for i in range(lingering.size() - 1, -1, -1):
		var r: Rec = lingering[i]
		_land(r)
		if now < r.end.get("when", 0.0):
			# không lấy r.a.position: chỗ đó đã cộng độ lệch của cú xô, cộng lại mỗi khung thì người trôi đi
			r.a.tick(dt, V.flat(r.last, r.h + r.a.air), 0.0, r.face)
		else:
			lingering.remove_at(i)
			_fall(r)
	for i in range(_dying.size() - 1, -1, -1):
		var r: Rec = _dying[i]
		if r.smoke > 0.0:
			# chết cháy: người đen còn bốc khói một lúc, mỗi 0,1 giây một cụm
			if int(r.smoke * 10.0) != int((r.smoke - dt) * 10.0):
				game.fx.char_smoke(_chest(r))
			r.smoke -= dt
		if r.a.tick_dying(dt):
			r.a.queue_free()
			_dying.remove_at(i)


func _move(r: Rec, o, dt: float, face: float, up: float, spd: float) -> void:
	var d: Vector2 = o.position - r.last
	r.last = o.position
	var v: float = d.length() / dt if spd < 0.0 else spd
	if spd < 0.0 and d.length() > 0.15:
		face = yaw_of(d)
	r.face = face
	# lên xuống bậc đất cho êm, không giật
	var g0: float = game.view.ground(o.position)
	r.h = lerpf(r.h, maxf(g0, -0.12), 1.0 - exp(-dt * 16.0))
	if r.flying:
		r.a.air = up   # để lúc gục rơi đúng xuống mặt đất
	r.a.tick(dt, V.flat(o.position, r.h + up), v * V.PX, face)
	if r.atk != o.atk_n:
		r.atk = o.atk_n
		r.a.swing(o.atk_move, o.atk_lag)
		if (r.hero and o.range_a <= 0.0) or r.a.key == "soldier_4" or r.a.key == "king":
			r.slash_at = now + o.atk_lag - SLASH_LEAD
	if r.slash_at <= now:
		r.slash_at = INF
		game.fx.slash(r.a.position + Vector3(0, 0.45 * r.a.scl / 0.6, 0), face, 0.95 * r.a.scl / 0.6, Color(o.hdef.col) if r.hero else Color(1.0, 0.85, 0.8))
	if r.hit != o.hit_n:
		_collect(r, o)
	if not r.wait.is_empty():
		_land(r)
	r.hp = o.hp
	r.max_hp = o.max_hp
	if r.step != r.a.step_n:
		r.step = r.a.step_n
		if r.major or not Actor.thrift:
			_footstep(r, o.position, g0)


func _footstep(r: Rec, p: Vector2, g0: float) -> void:
	var theme: int = game.map.theme
	var on := "snow" if theme == 2 else ("ash" if theme == 4 else "dust")
	if theme != 4 and (game.in_flood(p) or (game.view._water != null and g0 < game.view._water.position.y)):
		on = "water"
	if r.stomper and on == "dust":
		return
	game.fx.footstep(p, r.a.yaw, r.a.step_side, on, r.big)


# ---------------------------------------------------------------- trúng đòn, gục

## Ngực nhân vật ngoài cảnh.
func _chest(r: Rec) -> Vector3:
	return r.a.position + Vector3(0, (0.45 if r.a.beast else 0.85) * r.a.scl, 0)


## Hướng đòn đẩy người trúng đi; không rõ đòn từ đâu thì bật ngửa ra sau.
func _push(r: Rec, q: Dictionary) -> float:
	var from: Vector2 = q.get("from", Vector2.INF)
	if from.is_finite() and from.distance_squared_to(r.last) > 0.01:
		return yaw_of(r.last - from)
	return r.a.yaw + PI


## Nhận các đòn mới từ sổ ghi. Sổ chỉ giữ 12 đòn cuối nên đếm theo hit_n chứ không theo vị trí trong mảng.
func _collect(r: Rec, o) -> void:
	var n := mini(o.hit_n - r.hit, o.hits.size())
	r.hit = o.hit_n
	for i in range(o.hits.size() - n, o.hits.size()):
		r.wait.append(o.hits[i])


## Diễn những đòn vừa chạm trên hình; nhiều đòn cùng lúc thì chỉ diễn đòn đáng kể nhất.
func _land(r: Rec) -> void:
	var best = null
	for i in range(r.wait.size() - 1, -1, -1):
		var q: Dictionary = r.wait[i]
		if q.when > now:
			continue
		r.wait.remove_at(i)
		r.hp -= q.amt
		if best == null or (q.heavy and not best.heavy) or (q.heavy == best.heavy and q.cause == "blade" and best.cause != "blade"):
			best = q
	if best == null:
		return
	var push := _push(r, best)
	r.a.flash()
	if r.major or not Actor.thrift:
		r.a.hit(push, best.heavy)
	if best.cause == "blade" and (best.heavy or r.major or not Actor.thrift):
		# tia lửa toé ở mặt trước, chỗ lưỡi vừa chạm
		game.fx.spark(_chest(r) - Vector3(sin(push), 0, cos(push)) * 0.3 * r.a.scl, push, best.heavy)
	if best.heavy:
		_hit_stop(r, best)


## Đòn nặng bằng vũ khí hoặc chiêu của tướng: người trúng và người đánh cùng khựng một thoáng.
func _hit_stop(r: Rec, q: Dictionary) -> void:
	var cast: bool = r.enemy and (q.cause == "ice" or (q.cause == "blast" and now <= _skill_end and q.from.distance_to(_skill_from) < 8.0))
	if not game.save.shake or not (q.cause == "blade" or cast):
		return
	# cả đám trúng cùng một khung hình thì cùng khựng
	if now != _stop_t and now - _stop_t < STOP_GAP:
		return
	_stop_t = now
	r.a.freeze(STOP)
	if q.cause == "ice":
		return   # phép từ xa, người ra chiêu không chạm vào ai
	var by = null
	var near := 45.0
	for o in (game.heroes if r.enemy else game.enemies):
		if o.dead or (not r.enemy and not o.def.get("big", false)):
			continue
		var dd: float = o.position.distance_to(q.from)
		if dd < near:
			near = dd
			by = _actors.get(o.get_instance_id())
	if by != null:
		by.a.freeze(STOP)


## Thực thể vừa rời ván. Tới cổng, hết giờ, bán trại thì biến luôn; bị hạ thì diễn cảnh gục.
func _leave(r: Rec, ent) -> void:
	if ent == null and r.enemy:
		_fall(r)
	elif ent == null or ent.get("expired") == true or ent.get("escaped") == true:
		r.a.queue_free()
	else:
		_linger(r, ent)


## Hết máu: đứng thêm tới lúc đòn kết liễu chạm. Gọi ngay trong khung hình nó chết, lúc `o` chưa bị giải phóng.
func _linger(r: Rec, o) -> void:
	for q in r.wait:   # thanh máu giữ mức người chơi đang thấy, đòn nào chạm mới trừ đòn đó
		r.hp += q.amt
	r.end = o.end
	if r.end.get("cause", "") != "burn":
		_collect(r, o)
	r.lingering = true
	r.a.look_at_yaw(NAN)
	lingering.append(r)


func _fall(r: Rec) -> void:
	r.lingering = false
	r.wait.clear()
	r.slash_at = INF
	if r.hero:
		r.a.tick_fainted(0.0)
		return
	var frozen: bool = r.end.get("frozen", false)
	var cause: String = r.end.get("cause", "")
	var yaw := _push(r, r.end)
	r.a.die(cause, yaw, r.end.get("heavy", false), frozen)
	if frozen:
		game.fx.shatter(_chest(r), r.a.scl / 0.35)   # 1.0 = cỡ người thường
	elif cause == "burn":
		r.smoke = 1.0
	if not frozen:
		# bụi bốc lên đúng lúc thân chạm đất, không phải lúc trúng đòn
		var at: Vector2 = r.last + Vector2(sin(yaw), cos(yaw)) * 12.0 * r.a.scl / 0.35
		var big := 1.8 if r.major else 1.0
		game.fx.after(r.a.thud, func(): game.fx.thump(at, big))
	_dying.append(r)


## Hết trận: đợi con cuối cùng gục hẳn rồi mỗi người vào nhịp lệch nhau một chút.
func _mood(r: Rec) -> void:
	if r.mood < 0.0:
		if lingering.is_empty():
			r.mood = now + game.fx.rng.randf() * 0.4
	elif r.mood <= now:
		r.mood = INF
		if r.enemy:
			r.a.taunt()
		else:
			r.a.cheer()


# ---------------------------------------------------------------- tháp

func _sync_towers(dt: float) -> void:
	var seen := {}
	for tw in game.towers:
		var id: int = tw.get_instance_id()
		seen[id] = true
		var r = _towers.get(id)
		if r == null or r.look != tw.look():
			var old := 0.0
			if r != null:
				old = 0.2
				r.n.queue_free()
			game.fx.debris(tw.position, tw.kind != "mage" and tw.look() < 2, 8 if r == null else 16)
			r = _make_tower(tw)
			r.born = old
			_towers[id] = r
		r.born = minf(1.0, r.born + dt * 2.6)
		var k: float = r.born
		# dựng tháp: bật lên rồi nảy nhẹ
		var s := maxf(0.05, 1.0 + 2.7 * pow(k - 1.0, 3.0) + 1.7 * pow(k - 1.0, 2.0))
		if tw.kind == "mage":
			s -= _sway(game.t - tw.shot_at) * 0.11
		r.n.scale = Vector3(lerpf(1.0, 2.0 - s, 0.4), s, lerpf(1.0, 2.0 - s, 0.4)) * 1.0
		_animate(tw, r, dt)
	for id in _towers.keys():
		if not seen.has(id):
			_towers[id].n.queue_free()
			_towers.erase(id)


func _make_tower(tw) -> Dictionary:
	var L: int = tw.look()
	var n := Towers.build(tw.kind, L)
	add_child(n)
	n.position = game.view.at(tw.position, 0.03)
	var r := {"n": n, "look": L, "parts": n.get_meta("parts"), "crew": [], "yaw": PI / 2.0, "shot": tw.shot_at, "men": 0, "out": -10.0}
	if tw.kind == "archer":
		var spots: Array = [[Vector2(0, 0)], [Vector2(-0.2, 0.05), Vector2(0.2, -0.05)], [Vector2(-0.2, 0.06), Vector2(0.2, -0.06)],
			[Vector2(-0.25, 0.16), Vector2(0.25, 0.16), Vector2(0, -0.12)], [Vector2(0, 0)]][L]
		for s in spots:
			var a = Actor.new()
			n.add_child(a)
			a.setup("bowman", Vector3(s.x, r.parts.deck + 0.04, s.y), 0.0)
			a._born = 1.0
			a.scl *= 1.6 if L == 4 else 1.2   # người gác chòi giữ dáng to hơn lính dưới đất một chút cho dễ nhìn
			r.crew.append(a)
	return r


## Cú giật lúc bắn: vọt ra ngay rồi hồi về đúng chỗ sau 0,3 giây.
static func _kick(since: float) -> float:
	return clampf(since / 0.03, 0.0, 1.0) * pow(1.0 - minf(since / 0.3, 1.0), 2.0)


## Lắc qua lắc lại, tắt hẳn sau 0,3 giây.
static func _sway(since: float) -> float:
	return sin(since * TAU / 0.2) * pow(1.0 - minf(since / 0.3, 1.0), 2.0)


func _animate(tw, r: Dictionary, dt: float) -> void:
	var since: float = game.t - tw.shot_at
	var fired: bool = r.shot != tw.shot_at
	r.shot = tw.shot_at
	var P: Dictionary = r.parts
	if fired:   # đạn rời tháp ngay lúc này, nòng phải gần đúng hướng rồi mới giật
		r.yaw = lerp_angle(r.yaw, tw.angle, 0.7)
	r.yaw = lerp_angle(r.yaw, tw.angle, 1.0 - exp(-dt * 12.0))
	match tw.kind:
		"archer":
			# cả chòi ngả ngược hướng bắn; xạ thủ là con của chòi nên vẫn đứng yên trên sàn
			var d := Vector2.from_angle(tw.angle) * _sway(since) * (0.085 if r.look == 4 else 0.07)
			r.n.rotation = Vector3(-d.y, 0.0, d.x)
			var face: float = PI / 2.0 - tw.angle
			for a in r.crew:
				if fired:
					# tên rời nỏ ngay lúc này: xoay gần tới nơi rồi mới bắn, kẻo quay lưng lại mũi tên
					a.yaw = lerp_angle(a.yaw, face, 0.7)
					a.swing(0, 0.0)
				a.look_at_yaw(face if since < 0.6 else NAN)
				a.tick(dt, a.position, 0.0, face)
		"barracks":
			var men := 0
			for u in tw.soldiers:
				men += 0 if u.dead else 1
			if men > r.men:
				r.out = game.t
			r.men = men
			# lính chạy ra: cờ trên nóc phất mạnh một lúc
			var q: float = minf(1.0, (game.t - r.out) / 0.9)
			P.flag.rotation.y = sin(q * TAU * 2.0) * (1.0 - q) * 0.9
		"mage":
			var burst := maxf(0.0, 1.0 - since * 3.0)
			P.crystal.position.y = Towers.CRYSTAL[r.look] + sin(_t * 2.0 + tw.position.x) * 0.05
			P.crystal.rotation.y += dt * (0.9 + burst * 9.0)
			P.crystal.scale = Vector3.ONE * (1.0 + burst * 0.25)
			P.orbit.rotation.y -= dt * (1.5 + burst * 6.0)
			P.lamp.light_energy = 0.8 + 0.15 * sin(_t * 3.0) + burst * 2.6
		"artillery":
			P.turn.rotation.y = -r.yaw
			var back := Vector2.from_angle(tw.angle) * _kick(since) * (-0.20 if P.has("gun") else -0.13)
			P.turn.position = Vector3(back.x, P.turn.position.y, back.y)
			P.turn.rotation.z = _kick(since) * 0.09
			if P.has("arm"):
				# vung cần thật nhanh, rồi kéo xuống nạp đá chậm rãi
				var a := 0.42
				if since < 0.16:
					a = lerpf(0.42, -1.75, ease(since / 0.16, 2.0))
				elif since < 1.5:
					a = lerpf(-1.75, 0.42, smoothstep(0.35, 1.5, since))
				P.arm.rotation.z = a
				P.ball.visible = since < 0.10 or since > 1.6
			elif P.has("gun"):
				var kick := maxf(0.0, 1.0 - since * 2.2)
				P.gun.position.x = -0.24 * kick
				P.gun.rotation.z = 0.10 + kick * 0.18


# ---------------------------------------------------------------- đạn

func _shot_mesh(k: String) -> Mesh:
	match k:
		"arrow", "heavy", "rain":
			var big := k == "heavy"
			return V.model("shot_" + k, func(m):
				var c := Color("#c8954e") if not big else Color("#7a2018")
				var s := 1.7 if big else 1.0
				m.rod(Vector3(0, 0, -0.22) * s, Vector3(0, 0, 0.18) * s, 0.014 * s, 0.014 * s, c, 6)
				m.rod(Vector3(0, 0, 0.18) * s, Vector3(0, 0, 0.30) * s, 0.036 * s, 0.0, Color("#eef3f8"), 6)
				for a in 3:
					m.push(Vector3.ZERO, Vector3(0, 0, TAU * a / 3.0))
					m.quad(Vector3(0, 0, -0.12) * s, Vector3(0, 0.05, -0.17) * s, Vector3(0, 0.05, -0.25) * s, Vector3(0, 0, -0.21) * s, Color("#e0483a") if not big else Color("#f0c04a"))
					m.pop())
		"bolt", "ice":
			var c := Color(0.45, 0.88, 1.0, 0.25) if k == "bolt" else Color(0.86, 0.97, 1.0, 0.3)
			return V.model("shot_" + k, func(m):
				m.push(Vector3.ZERO, Vector3(PI / 2.0, 0, 0))
				m.lathe(Vector3.ZERO, [[0.0, -0.22, c], [0.075, -0.02, c], [0.0, 0.20, Color(1, 1, 1, 0.2)]], 6, true)
				m.pop())
		"shell":
			return V.model("shot_shell", func(m): m.ball(Vector3.ZERO, Vector3.ONE * 0.15, Color("#77726a"), 9, 0.09, Color("#b3ada2"), true))
		"ball":
			return V.model("shot_ball", func(m): m.ball(Vector3.ZERO, Vector3.ONE * 0.13, Color("#2c2a30"), 10))
		"fire":
			return V.model("shot_fire", func(m): m.ball(Vector3.ZERO, Vector3.ONE * 0.17, Color(1.0, 0.45, 0.1, 0.1), 9, 0.1, Color(1.0, 0.85, 0.35, 0.05), true))
	return V.model("shot_meteor", func(m): m.ball(Vector3.ZERO, Vector3.ONE * 0.36, Color(0.55, 0.16, 0.05, 0.45), 10, 0.12, Color(1.0, 0.6, 0.2, 0.1), true))


func _sync_shots(dt: float) -> void:
	trails.clear()
	for p in game.projectiles:
		if (p.k == "meteor" or p.k == "rain" or p.k == "lava") and p.t <= 0.0:
			continue
		var n = p.get("node")
		var fresh: bool = n == null
		if fresh:
			n = MeshInstance3D.new()
			n.mesh = _shot_mesh(p.k)
			add_child(n)
			p.node = n
			_shots[n.get_instance_id()] = n
		var at: Vector3
		if p.has("tgt"):
			var arc: float = sin(p.k01 * PI) * (0.35 if p.k == "arrow" else 0.0)
			at = game.view.at(p.p, 0.0)
			var a0: float = game.view.ground(p.p)
			var h1: float = p.h1
			if p.k == "arrow" or p.k == "heavy":
				if not _lost.has(n.get_instance_id()) and not game.alive(p.tgt):
					_lost[n.get_instance_id()] = p.k01
				if _lost.has(n.get_instance_id()):   # chúi dần xuống đất, không tắt ngang giữa trời
					var k0: float = _lost[n.get_instance_id()]
					h1 *= 1.0 - clampf((p.k01 - k0) / maxf(1.0 - k0, 0.01), 0.0, 1.0)
			at.y = a0 + lerpf(p.h0, h1, p.k01) + arc
		elif p.k == "meteor" or p.k == "lava":
			at = game.meteor_at(p)
		elif p.k == "rain":
			at = game.view.at(p.to, 0.1) + Vector3(-1.2, 6.0, 0.8) * (1.0 - clampf(p.t / p.T, 0.0, 1.0))
			n.basis = Basis.looking_at(Vector3(-1.2, 6.0, 0.8).normalized())
			n.position = at
			trails.append([at, at + Vector3(-0.2, 1.0, 0.13), 0.03, Color(0.8, 0.85, 1.0, 0.7)])
			continue
		else:
			at = game.shell_at(p)
		var mv: Vector3 = at - n.position
		n.position = at
		if p.has("tgt"):
			if fresh:
				var to: Vector3 = game.view.at(p.lp, p.h1)
				mv = to - at
			if mv.length() > 0.001 and absf(mv.normalized().y) < 0.99:
				n.basis = Basis.looking_at(-mv.normalized())
			if not fresh and (p.k == "arrow" or p.k == "heavy"):
				trails.append([at - n.basis.z * 0.1, at - n.basis.z * (0.7 if p.k == "arrow" else 1.5), 0.022 if p.k == "arrow" else 0.05, Color(1.0, 0.95, 0.8, 0.5) if p.k == "arrow" else Color(1.0, 0.8, 0.4, 0.8)])
		else:
			n.rotation += Vector3(5.0, 1.5, 3.0) * dt


# ---------------------------------------------------------------- vòng tròn trên đất

## Gửi các vòng cho shader địa hình: seg = (x, y, bán kính, kiểu) — 0 viền + nền nhạt, 1 vết cháy, 2 viền đứt chạy vòng.
func _sync_ground() -> void:
	var v := PackedVector4Array()
	var c := PackedVector4Array()
	var add := func(p: Vector2, r: float, mode: float, col: Color):
		if v.size() < DECALS:
			v.append(Vector4(p.x, p.y, r, mode))
			c.append(Vector4(col.r, col.g, col.b, col.a))
	for q in game.fx.scorches:
		add.call(q.p, q.R, 1.0, Color(0.05, 0.03, 0.02, q.a * clampf(q.life / 2.0, 0.0, 1.0)))
	var blue := Color(0.55, 0.8, 1.0, 0.95)
	var warm := Color(1.0, 0.93, 0.62, 0.95)
	var flag_at := Vector2.INF
	if game.screen == "play":
		var m: Dictionary = game.menu
		if not m.is_empty():
			if m.kind == "tower" and is_instance_valid(m.tw):
				if m.tw.kind == "barracks":
					add.call(m.tw.rally, 65.0, 0.0, blue)
					flag_at = m.tw.rally
				else:
					add.call(m.tw.position, m.tw.range_r(), 0.0, warm)
			elif m.kind == "build":
				add.call(m.p, 27.0, 2.0, warm)
			var hb = game.hovered_button(game.mouse)
			if hb != null and Data.TOWERS.has(hb.icon):
				if hb.icon == "barracks":
					if m.kind == "build":
						add.call(game.near_path(m.p).pos, 65.0, 0.0, blue)
				else:
					var d: Dictionary = Data.TOWERS[hb.icon]
					var R: float = d.range[0] if hb.look < 3 else d.branch[hb.look - 3].range
					add.call(m.p, R, 0.0, Color(0.6, 1.0, 0.65, 0.95))
		var rt = game.rally_tower
		if rt != null and is_instance_valid(rt):
			add.call(rt.position, Data.RALLY_RANGE, 0.0, blue)
			add.call(game.mouse_ground, 16.0, 2.0, blue)
			flag_at = rt.rally
		if game.ability != "":
			var R: float = game.caster.hdef.skills[0].aim if game.ability == "skill" else Data.ABIL[game.ability].r
			add.call(game.mouse_ground, R, 2.0, Color(1.0, 0.55, 0.2, 1.0) if game.ability == "meteor" else blue)
		elif game.hero_sel != null:
			add.call(game.mouse_ground, 14.0, 2.0, warm)
		var h = game.hero_sel if game.hero_sel != null else game.skill_panel
		if h != null and not h.dead:
			add.call(h.position, 21.0, 2.0, Color(1.0, 0.85, 0.3, 1.0))
			if h.range_a > 0.0:
				add.call(h.position, h.range_a, 0.0, warm)
		elif game.menu.is_empty() and game.ability == "" and rt == null:
			var s = game.slot_at(game.mouse)
			if s != null:
				add.call(s.p, 29.0, 0.0, warm)
	for q in game.projectiles:
		if q.k == "lava" and q.t <= 0.0:
			add.call(q.to, q.R, 0.0, Color(1.0, 0.22, 0.1, 0.65 + 0.35 * sin(_t * 10.0)))
		if (q.k == "meteor" or q.k == "lava") and q.t > 0.0:
			add.call(q.to, 12.0 + 26.0 * q.t / q.T, 1.0, Color(0.1, 0.02, 0.0, 0.75 * q.t / q.T))
	for q in game.fx.rings:
		var a: float = q.life / q.ttl
		var r: float = q.R * (1.0 - a * a) if not q.has("in") else q.R * (0.5 + a)
		add.call(q.p, maxf(r, 2.0), 3.0, Color(q.col, a))
	game.view.set_decals(v, c)
	if _flag == null:
		_flag = Node3D.new()
		add_child(_flag)
		Towers._flag(_flag, Vector3.ZERO, 0.85, Color("#2f6fd6"))
	_flag.visible = flag_at != Vector2.INF
	if _flag.visible:
		_flag.position = game.view.at(flag_at)
