extends Node3D
## Lớp hình của ván chơi: nhân vật, tháp, đạn, vòng trên đất. Chỉ đọc trạng thái từ game, không đổi luật chơi.

const V = preload("res://scripts/view/view3d.gd")
const Actor = preload("res://scripts/view/actor.gd")
const Towers = preload("res://scripts/view/towers3d.gd")
const Data = preload("res://scripts/data.gd")
const Moves = preload("res://scripts/view/moves.gd")
const Crew = preload("res://scripts/view/crew.gd")
const Aid = preload("res://scripts/view/aid_towers3d.gd")
const Field = preload("res://scripts/view/field_towers3d.gd")
const Craft = preload("res://scripts/view/craft_towers3d.gd")
const Props = preload("res://scripts/view/props3d.gd")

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
	var elite := false
	var flying := false
	## Đã có bụi riêng theo nhịp giậm chân trong luật chơi (Quỷ Núi, Vua Xương, Hoả Thần).
	var stomper := false
	var up := 0.0
	var g0 := NAN   # mặt đất dưới chân cao bao nhiêu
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
	## Đã lút xuống đất tới đâu (0 → 1) và ụ đất chạy trên đầu nó.
	var sunk := 0.0
	var mound: Node3D
	## Đã lọt cổng: hướng và tốc độ đi tiếp, còn bao xa thì khuất hẳn.
	var out := Vector2.ZERO
	var out_left := 0.0
	## Con vỡ đôi lúc gục: xác tan thành vụn tuyết chứ không nằm lại.
	var bursts := false
	var rage := 0

	func free_all() -> void:
		a.queue_free()
		if mound != null:
			mound.queue_free()

var game
var trails: Array = []
## Tia của Gương Đồng trong khung hình này: [điểm đầu, điểm cuối, độ nóng 0–1, dáng trụ].
var _beams: Array = []
var _actors := {}     # id thực thể → Rec
var _dying: Array = []   # Rec
## Đã hết máu nhưng lưỡi đao chưa chạm tới trên hình: còn đứng đó (hud vẫn vẽ thanh máu).
var lingering: Array = []   # Rec
## Quái đã lọt cổng, luật chơi tính xong rồi, chỉ còn hình đi nốt ra khỏi màn.
var _leaving: Array = []   # Rec
## Giờ của phần hình: bằng game.t, nhưng vẫn chạy tiếp sau khi thắng / thua để diễn nốt.
var now := 0.0
var _frame := 0
var _stop_t := -1.0
## Chiêu giậm đất của tướng vừa ra: chỗ đứng và lúc hết hiệu lực, để phân biệt với đạn nổ.
var _skill_from := Vector2.INF
var _skill_end := -1.0
var _shells := {}     # id tháp đang bị đóng băng → lớp băng bọc ngoài
var _towers := {}     # id tháp → {n, look, parts, crew, atk, born}
var _shot_mm := {}    # loại đạn → {mm, mi}
var _shot_n := 0
var _lost_n := 0
var _trap_n: Array = []   # hình các ụ chông, theo đúng thứ tự game.traps
var _graves: Array = []   # {n, look}: hình các mồ hoang, theo đúng thứ tự game.graves
var _dec_v := PackedVector4Array()
var _dec_c := PackedVector4Array()
var _headless := DisplayServer.get_name() == "headless"
var _t := 0.0
var _flag: Node3D
## Chỗ đầu từng tướng khi nằm ngất: id thực thể → vị trí 3D.
var heads := {}
## Đang bày lại ván đánh dở: ai cũng đã đứng sẵn, trụ đã xây xong, không diễn cảnh xuất hiện.
var _still := false


func clear() -> void:
	game.view.scars.clear()
	for id in _actors:
		_actors[id].free_all()
	for r in _dying + lingering + _leaving:
		r.free_all()
	for id in _shells:
		_shells[id].queue_free()
	_shells.clear()
	for id in _towers:
		_towers[id].n.queue_free()
	for k in _shot_mm:
		_shot_mm[k].mi.queue_free()
	_shot_mm.clear()
	_shot_n = 0
	_lost_n = 0
	_actors.clear()
	_dying.clear()
	lingering.clear()
	_leaving.clear()
	_stop_t = -1.0
	_skill_end = -1.0
	_towers.clear()
	for q in _graves:
		q.n.queue_free()
	_graves.clear()
	for n in _trap_n:
		n.queue_free()
	_trap_n.clear()
	trails.clear()
	heads.clear()


## Bày hình của ván vừa mở lại (keep.gd).
func restore() -> void:
	if _headless:
		return
	var down: Array = game.heroes.filter(func(h): return h.dead)
	for h in down:   # phải có người đứng đó thì mới cho nằm xuống được
		h.dead = false
	_still = true
	sync(0.0)
	_still = false
	for h in down:
		h.dead = true
		_fall(_actors[h.get_instance_id()])


## Đạn đã nổ / trúng đích: cắm tên nếu bị mất mục tiêu giữa chừng.
func drop(p: Dictionary) -> void:
	if p.has("_pos"):
		# Game trừ máu xong mới gọi tới đây nên không hỏi con quái còn sống không: chính mũi này có thể vừa giết nó.
		if p.erase("_lost"):
			_lost_n = maxi(0, _lost_n - 1)
			var b: Basis = p.get("_basis", Basis.IDENTITY)
			game.fx.stick_arrow(p.lp, yaw_of(Vector2(b.z.x, b.z.z)), p.k == "heavy")
		elif p.k == "rain":
			var b: Basis = p.get("_basis", Basis.IDENTITY)
			game.fx.stick_arrow(p.to, yaw_of(Vector2(b.z.x, b.z.z)), false)
		p.erase("_pos")
		p.erase("_basis")
		p.erase("_rot")


func shot_count() -> int:
	return _shot_n


func lost_count() -> int:
	return _lost_n


func sync(dt: float) -> void:
	if _headless:
		return
	_t += dt
	if game.screen == "play" and not game.over and not game.win:
		now = game.t
	else:
		now += dt
	Actor.thrift = _actors.size() > 40
	Actor.swift = game.phone and Engine.max_fps > 60
	_sync_actors(dt)
	_sync_towers(dt)
	_sync_shells(dt)
	_sync_shots(dt)
	_sync_clouds(dt)
	_sync_traps(dt)
	_sync_graves(dt)
	_sync_ground()
	game.view.scars.follow(game.fx, dt)
	game.view.blobs.follow(self)
	if game.map.night:
		_sync_lamps()


# ---------------------------------------------------------------- nhân vật

static func yaw_of(d: Vector2) -> float:
	return atan2(d.x, d.y)


func _spawn(id: int, o, at: Vector2, face: float, size: float, how: String) -> Rec:
	var a = Actor.new()
	add_child(a)
	a.setup(o.suit() if "ranks" in o else o.look(), game.view.at(at), face)
	a.floor_at = game.view.ground
	a.scl *= size
	a.appear(how if not _still else "")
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
	var how := "land" if e.kind == "yetling" else "rise" if e.d > SUMMONED_D and not e.flying and e.snd != "wolf" else "run"
	var r := _spawn(id, e, e.position, yaw_of(e.path.dir_at(e.d)), e.size(), how)
	r.enemy = true
	r.big = e.def.get("big", false)
	r.elite = e.elite
	r.major = r.big or r.elite
	r.boss = e.boss
	r.flying = e.flying
	r.stomper = e.snd == "ogre"
	r.up = e.up()
	r.name = e.def.name
	r.bursts = e.def.has("split")
	if _still and e.rage != null:
		r.rage = e.rage.n
	return r


func _sync_actors(dt: float) -> void:
	_frame += 1
	var live := 0
	# quái chờ tới lượt đứng nối đuôi ngoài màn hình; màn hình dài thì hiện ra từ xa hơn
	var gate := -14.0 - _beyond()
	for e in game.enemies:
		if e.dead or e.d < gate:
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
		if r.a.key != e.look():
			r.a.change(e.look())
		if e.down_t > 0.0:   # Quỷ Nhập Tràng gục lần đầu: nằm đó chờ bật dậy
			r.hit = e.hit_n
			r.atk = e.atk_n
			r.skill = e.skill_n
			r.hp = e.hp
			r.wait.clear()
			r.a.tick_fainted(dt)
			if game.fx.rng.randf() < dt * (4.0 + 14.0 * float(e.down_t < 0.9)):
				game.fx._add("glow", game.view.at(e.position + Vector2(game.fx.rng.randf_range(-14, 14), game.fx.rng.randf_range(-8, 8)), 0.12), Vector3(0, game.fx.rng.randf_range(0.4, 0.9), 0), 0.10, 0.7, Color(0.45, 1.0, 0.72, 0.8), 0.0, -0.4)
			continue
		if r.a.fainted:
			r.a.wake()
			r.tint = Color.WHITE
		if (e.under and not e.def.has("rise")) or r.sunk > 0.0:
			_burrow(r, e, dt)
		var iced: bool = e.stun_t > 0.0 and e.slow_t > 0.0
		if iced and r.a._come == "":
			r.a.freeze(dt)
		# thua rồi thì luật chơi đứng yên, đừng để quái giậm chân tại chỗ
		_move(r, e, dt, face, 1.15 + sin(_t * 3.4 + e.off) * 0.10 if e.flying else -1.3 * r.sunk * r.sunk, 0.0 if e.stopped or game.over else e.speed())
		if r.skill != e.skill_n:
			r.skill = e.skill_n
			if e.def.has("dodge"):
				r.a.dodge()
			else:
				r.a.act(Moves.STOMP[0] if e.def.has("stomp") else ("taunt" if e.def.has("ram") else "cast"), Moves.STOMP[2])
		if e.rage != null and e.rage.on:
			_furious(r, e, dt)
		if e.elite and not e.under:
			_gilded(e, dt)
		if e.kind == "wisp" and game.fx.rng.randf() < dt * (9.0 if not Actor.thrift else 4.0):   # tàn lửa xanh rơi lại phía sau
			game.fx._add("glow", game.view.at(e.position, game.fx.rng.randf_range(0.15, 0.6)), Vector3(0, game.fx.rng.randf_range(0.2, 0.6), 0), game.fx.rng.randf_range(0.07, 0.14), 0.55, Color(0.35, 1.0, 0.72, 0.8), 0.0, -0.5)
		if e.ram_t > 0.0 and r.a.scl > 0.0:
			game.fx.dust(e.position - e.path.dir_at(e.d) * 12.0, 1, 8.0)
		var tint := Color.WHITE if e.rage == null or not e.rage.on else Color(1.25, 0.86, 0.80).lerp(e.rage.color(), 0.15 + 0.12 * sin(_t * 5.0))
		if iced:
			tint = Color(0.8, 1.15, 1.75)   # đông cứng: xanh băng, không phải vàng choáng
		elif e.stun_t > 0.0:
			tint = Color(1.25, 1.2, 0.8)
		elif e.poison_t > 0.0:
			tint = Color(0.70, 1.18, 0.46)
		elif e.wet_t > 0.0 and e.burn_t <= 0.0:
			tint = Color(0.70, 0.92, 1.22)
		elif e.slow_t > 0.0:
			tint = Color(0.62, 0.85, 1.5)
		elif e.burn_t > 0.0:
			tint = Color(1.5, 0.85, 0.6)
			var rng: RandomNumberGenerator = game.fx.rng
			if rng.randf() < dt * 9.0:
				game.fx._add("glow", game.view.at(e.position, rng.randf_range(0.2, e.up() * 1.6)), Vector3(0, 0.9, 0), 0.17, 0.35, Color("#ff9a3a"), 0.0, -0.4)
		elif e.haste_t > 0.0:
			tint = Color(1.45, 0.75, 0.75)
		if e.poison_t > 0.0 and game.fx.rng.randf() < dt * (7.0 if not Actor.thrift else 3.0):
			game.fx.venom_bubble(e.position, e.up(), r.a.scl)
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
	for i in range(_leaving.size() - 1, -1, -1):
		var r: Rec = _leaving[i]
		r.last += r.out * dt
		r.out_left -= r.out.length() * dt
		r.h = lerpf(r.h, maxf(game.view.ground(r.last), -0.12), 1.0 - exp(-dt * 16.0))
		r.a.tick(dt, V.flat(r.last, r.h + r.a.air), r.out.length() * V.PX, r.face)
		if r.out_left <= 0.0:
			r.a.queue_free()
			_leaving.remove_at(i)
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


## Chui xuống, chạy dưới đất, trồi lên. Người khuất hẳn thì giấu đi, chỉ còn ụ đất vừa chạy vừa hất vụn.
func _burrow(r: Rec, e, dt: float) -> void:
	r.sunk = move_toward(r.sunk, 1.0 if e.under else 0.0, dt * 3.4)
	r.a.visible = r.sunk < 0.95
	if r.sunk <= 0.0:
		if r.mound != null:
			r.mound.queue_free()
			r.mound = null
		return
	if r.mound == null:
		r.mound = MeshInstance3D.new()
		r.mound.mesh = _mound_mesh(game.map.theme)
		add_child(r.mound)
	var up := smoothstep(0.0, 0.6, r.sunk)
	r.mound.position = game.view.at(e.position, 0.03 * sin(_t * 23.0) * up)
	r.mound.rotation.y = yaw_of(e.path.dir_at(e.d))
	r.mound.scale = Vector3(1.0 + 0.05 * sin(_t * 17.0), up * (1.0 + 0.10 * sin(_t * 21.0)), 1.0)
	if e.speed() > 0.0 and game.fx.rng.randf() < dt * 22.0:
		var back: Vector2 = e.position - e.path.dir_at(e.d) * 12.0
		game.fx.dust(back, 1, 7.0)
		game.fx.burst(back, _soil(game.map.theme), 2, 95.0, 0.12)


static func _soil(theme: int) -> Color:
	return Color("#8a6a50") if theme == 2 else (Color("#5a4c4a") if theme == 4 else (Color("#6b523c") if theme == 5 else Color("#9a6f45")))


## Ụ đất: đất đùn lên thành gò, nứt làm nhiều tảng, vệt đất xới kéo ra sau.
func _mound_mesh(theme: int) -> Mesh:
	var c := _soil(theme)
	var dark := c.darkened(0.35)
	var tip := Color("#e2ebf7") if theme == 2 else c.lightened(0.15)   # núi tuyết: đất nâu còn dính tuyết
	return V.model("mound_%d" % theme, func(m):
		m.ball(Vector3(0, 0.0, 0.05), Vector3(0.42, 0.30, 0.46), dark, 10, 0.06, c)
		for i in 9:
			var a := TAU * i / 9.0
			m.boulder(Vector3(sin(a) * 0.36, 0.02, 0.05 + cos(a) * 0.38), Vector3(0.15, 0.20, 0.15), m.jit(c, 0.12), tip, 5)
		for i in 4:
			m.boulder(Vector3(0.10 * (i % 2) - 0.05, 0.20 - 0.02 * i, 0.22 - i * 0.14), Vector3(0.13, 0.17, 0.13), m.jit(c, 0.12), tip, 5)
		for i in 7:
			m.boulder(Vector3((0.13 if i % 2 else -0.13), 0.0, -0.45 - i * 0.13), Vector3(0.12, 0.13 - i * 0.012, 0.12), m.jit(dark.lightened(0.1), 0.12), c, 5))


## Trùm đã nổi giận: gầm lúc đổi giai đoạn, diễn chiêu, người luôn bốc tàn lửa / khí màu riêng.
func _furious(r: Rec, e, dt: float) -> void:
	if r.rage != e.rage.n:
		var first := r.rage == 0
		r.rage = e.rage.n
		if first:
			r.a.act("taunt", 1.2, 1.2)
		elif e.rage.q.k == "melt":
			r.a.act("chop2", Moves.CONTACT.chop2 / e.rage.q.warn)   # giơ tay chậm, nện xuống đúng lúc hết giờ báo trước
		else:
			r.a.act("throw", 1.0)
	var f = game.fx
	if f.rng.randf() < dt * 16.0:
		var o: Vector2 = Vector2(f.rng.randf_range(-1, 1), f.rng.randf_range(-1, 1)) * e.r * 0.9
		f._add("glow", game.view.at(e.position + o, f.rng.randf_range(0.1, e.up() * 1.7)), Vector3(0, f.rng.randf_range(0.7, 1.5), 0), f.rng.randf_range(0.10, 0.20), 0.6, e.rage.color(), 0.0, -0.5)


## Tinh nhuệ: bụi vàng bay lên quanh người.
func _gilded(e, dt: float) -> void:
	var f = game.fx
	if f.rng.randf() < dt * 7.0:
		var o: Vector2 = Vector2(f.rng.randf_range(-1, 1), f.rng.randf_range(-1, 1)) * e.r
		f._add("glow", game.view.at(e.position + o, f.rng.randf_range(0.1, e.up() * 1.7)), Vector3(0, f.rng.randf_range(0.5, 1.0), 0), 0.13, 0.6, Color("#ffc93a"), 0.0, -0.5)


func _move(r: Rec, o, dt: float, face: float, up: float, spd: float) -> void:
	var d: Vector2 = o.position - r.last
	r.last = o.position
	var v: float = d.length() / dt if spd < 0.0 else spd
	if spd < 0.0 and d.length() > 0.15:
		face = yaw_of(d)
	r.face = face
	# lên xuống bậc đất cho êm, không giật
	if d != Vector2.ZERO or is_nan(r.g0):
		r.g0 = game.view.ground(o.position)
	var g0: float = r.g0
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


## Màn hình dài thì đường lộ ra ngoài khung 960×640 bao xa: quái phải hiện ra, khuất đi ngoài chừng đó.
func _beyond() -> float:
	return minf(game.view.RUN - 30.0, maxf(game.pad.x, game.pad.y) * 1.3)


## Thực thể vừa rời ván. Hết giờ, bán trại thì biến luôn; lọt cổng thì đi nốt cho khuất; bị hạ thì diễn cảnh gục.
func _leave(r: Rec, ent) -> void:
	if r.mound != null:
		r.mound.queue_free()
		r.mound = null
	r.a.visible = true
	if ent == null and r.enemy:
		_fall(r)
	elif ent != null and ent.get("escaped") == true:
		var dir: Vector2 = ent.path.dir_at(ent.path.total)
		r.out = dir * maxf(ent.speed(), 20.0)
		r.out_left = _beyond() + 14.0
		r.face = yaw_of(dir)
		r.a.look_at_yaw(NAN)
		_leaving.append(r)
	elif ent == null or ent.get("expired") == true:
		r.a.queue_free()
	else:
		_linger(r, ent)


## Hết máu: đứng thêm tới lúc đòn kết liễu chạm. Gọi ngay trong khung hình nó chết, lúc `o` chưa bị giải phóng.
func _linger(r: Rec, o) -> void:
	for q in r.wait:   # thanh máu giữ mức người chơi đang thấy, đòn nào chạm mới trừ đòn đó
		r.hp += q.amt
	r.end = o.end
	if not r.end.get("cause", "") in ["burn", "poison"]:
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
	var frozen: bool = r.end.get("frozen", false) or r.bursts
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
	if r.boss:
		var thud := maxf(r.a.thud, 0.25)
		game.boss_falls(r.last, thud)
		game.fx.after(thud, _crash.bind(r, r.last))
	_dying.append(r)


## Trùm đổ xuống: đất rung, sóng bụi lan ra, cây xung quanh oằn đi, mỗi trùm bung ra một thứ riêng.
func _crash(r: Rec, at: Vector2) -> void:
	var f = game.fx
	var kind := ""
	if is_instance_valid(r.a):   # bụi bung ở giữa thân đang nằm, không phải chỗ chân đứng lúc nãy
		kind = r.a.key
		var o: Vector3 = V.flat(at)
		if r.a.beast == null:
			o = r.a.head_at()
		elif kind == "wolfking":
			o = r.a.beast.sk.global_transform * r.a.beast.sk.get_bone_global_pose(2).origin
		at = at.lerp(Vector2(o.x, o.z) / V.PX + V.CENTER, 0.55)
	game.shake = maxf(game.shake, 16.0)
	game.buzz(240, 1.0)
	game.sfx.play("boom", 0.1, 0.0, -3.0)
	f.blast_wave(at, 120.0)
	f.ring(at, 105.0, Color("#eedcb0"), 0.55)
	f.dust(at, 16, 46.0)
	f.thump(at, 3.0)
	match kind:
		"golem":
			f.explosion(at, 70.0, true)
			game.view.scars.hit(at, 0.9, false)
			_spill(at, 34, Color(1.0, 0.55, 0.12), Color(1.0, 0.85, 0.30), 2.4, 5.0)
		"king":
			_spill(at, 40, Color(0.66, 0.30, 1.0), Color(0.90, 0.60, 1.0), 2.0, -0.7)
			f.ring(at, 80.0, Color("#b45aff"), 0.8)
		"treant":
			_spill(at, 26, Color("#5f8436"), Color("#86ad4a"), 2.6, 3.2)
			_spill(at, 22, Color("#d8301f"), Color("#ff6a48"), 2.8, 2.6)
		"serpent":
			f.geyser(at)
			f.splash(at, 60.0)
			_spill(at, 14, Color("#d9a53c"), Color("#4f9a86"), 2.2, 4.5)
		"wolfking":
			_spill(at, 26, Color("#b02a2f"), Color("#ff6a3a"), 2.0, 1.2)
		_:
			f.burst(at, Color("#8a6a50"), 22, 150.0, 0.4)
			_spill(at, 14, Color("#ffd84a"), Color("#fff0a8"), 2.4, 4.5)


## Vụn sáng phụt lên quanh chỗ trùm ngã. pull < 0 thì bay luôn lên trời.
func _spill(at: Vector2, n: int, a: Color, b: Color, up: float, pull: float) -> void:
	var f = game.fx
	for i in n:
		var d := Vector2.from_angle(f.rng.randf() * TAU) * sqrt(f.rng.randf())
		f._add("glow", game.view.at(at + d * 24.0, f.rng.randf_range(0.1, 1.0)), Vector3(d.x * 1.5, up * f.rng.randf_range(0.4, 1.0), d.y * 1.5), f.rng.randf_range(0.10, 0.22), f.rng.randf_range(0.7, 1.5), a if i % 2 else b, pull, -0.4)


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
			if not _still:
				game.fx.debris(tw.position, tw.kind != "mage" and tw.look() < 2, 8 if r == null else 16)
			r = _make_tower(tw)
			r.born = old if not _still else 1.0
			_towers[id] = r
		r.born = minf(1.0, r.born + dt * 2.6)
		var k: float = r.born
		# dựng tháp: bật lên rồi nảy nhẹ
		var s := maxf(0.05, 1.0 + 2.7 * pow(k - 1.0, 3.0) + 1.7 * pow(k - 1.0, 2.0))
		if tw.kind == "mage":
			s -= _sway(game.t - tw.shot_at) * 0.11
		r.n.scale = Vector3(lerpf(1.0, 2.0 - s, 0.4), s, lerpf(1.0, 2.0 - s, 0.4)) * 1.0
		if tw.frozen_t <= 0.0:
			_animate(tw, r, dt)
	for id in _towers.keys():
		if not seen.has(id):
			_towers[id].n.queue_free()
			_towers.erase(id)


## Mồ hoang: nứt, vỡ theo máu còn lại; sắp có quái chui lên thì rung và ma trơi bốc dữ hơn.
func _sync_graves(dt: float) -> void:
	for i in game.graves.size():
		var g: Dictionary = game.graves[i]
		var look := 2 if g.hp <= 0.0 else int(g.hp < game.GRAVE.hp * 0.6)
		if i == _graves.size():
			_graves.append({"n": null, "look": -1, "stir": 0.0})
		var q: Dictionary = _graves[i]
		var way: Vector2 = game.paths[g.path].pos_at(g.d) - g.p
		if q.look != look:
			if q.n != null:
				q.n.queue_free()
			q.look = look
			q.n = game.view.place(V.model("grave%d" % look, func(k): Props.grave(k, look), 0.0, 31), g.p, clampf(yaw_of(way), -0.7, 0.7), 1.15)
			q.at = q.n.position
		var due: float = game.spawn_queue.reduce(func(m, s): return minf(m, s.t - game.t) if s.get("grave", -1) == i else m, INF)
		q.stir = move_toward(q.stir, 1.0 if due < game.GRAVE.wait and look < 2 else 0.0, dt * 0.6)
		q.n.position = q.at + Vector3(sin(_t * 47.0) * 0.014, 0, cos(_t * 39.0) * 0.010) * q.stir
		if look == 2 or dt <= 0.0:
			continue
		var rng: RandomNumberGenerator = game.fx.rng
		if rng.randf() < dt * (1.4 + 9.0 * q.stir):
			var o := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(3.0, 15.0)
			game.fx._add("glow", game.view.at(g.p + o, rng.randf_range(0.15, 0.45)), Vector3(rng.randf_range(-0.12, 0.12), rng.randf_range(0.18, 0.40 + 0.7 * q.stir), 0), rng.randf_range(0.09, 0.17) * (1.0 + 0.5 * q.stir), rng.randf_range(0.9, 1.7), Color(0.30, 0.95, 0.55, 0.75), 0.0, -0.3)


## Báo cho view3d.gd biết những gì đang toả sáng trong đêm (xem lamps.gd).
func _sync_lamps() -> void:
	var out := []
	for tw in game.towers:
		var look: int = tw.look()
		var r: float = 118.0 + 9.0 * mini(look, 3)
		var c := Color(0.62, 0.36, 0.14)
		match tw.kind:
			"mage":
				var tone: Color = Towers._tone(look)
				c = Color(tone.r, tone.g, tone.b) * 0.50 * (1.0 + 1.0 * _sway_out(game.t - tw.shot_at))
				r += 12.0
			"poison":
				c = Color(0.26, 0.48, 0.12)
			"mirror":
				c = Color(0.72, 0.52, 0.18) if look < 4 else Color(0.34, 0.46, 0.70)
		if tw.frozen_t > 0.0:
			c = Color(0.16, 0.30, 0.46)
		out.append([tw.position, r, Color(c, 1.0)])
	var steady := out.duplicate()
	for i in _graves.size():
		if _graves[i].look < 2:
			var k: float = 0.15 + 0.05 * sin(_t * 2.1 + i * 2.0) + 0.5 * _graves[i].stir
			out.append([game.graves[i].p, 62.0 + 26.0 * _graves[i].stir, Color(0.10 * k, 0.95 * k, 0.45 * k)])
	for u in game.units:
		if u.kind == "hero" and not u.dead:
			out.append([u.position, 74.0, Color(0.34, 0.25, 0.14)])
	for e in game.enemies:
		if e.dead or e.under:
			continue
		if e.kind == "wisp":
			out.append([e.position, 62.0, Color(0.06, 0.40, 0.26)])
		elif e.burn_t > 0.0 or e.def.get("fireproof", false):
			out.append([e.position, 105.0 if e.boss else 52.0, Color(0.42, 0.17, 0.04)])
	for p in game.projectiles:
		var at := Vector3.INF
		var r := 60.0
		var c := Color(0.55, 0.26, 0.08)
		match p.k:
			"meteor", "lava":
				if p.t > 0.0:
					at = game.meteor_at(p)
					r = 170.0
					c = Color(0.95, 0.42, 0.12)
			"fire":
				if p.t > 0.0:
					at = game.shell_at(p)
					r = 85.0
			"bolt", "ice":
				out.append([p.p, r, Color(0.12, 0.34, 0.5)])
		if at != Vector3.INF:
			out.append([Vector2(at.x, at.z) / V.PX + V.CENTER, r, c])
	var flash: float = game.fx._light.light_energy / 5.0
	if flash > 0.02:
		var at: Vector3 = game.fx._light.position
		out.append([Vector2(at.x, at.z) / V.PX + V.CENTER, 190.0, Color(1.0 * flash, 0.52 * flash, 0.18 * flash)])
	game.view.set_lamps(out, steady)


## 1 ngay lúc vừa bắn, tắt dần trong nửa giây.
static func _sway_out(since: float) -> float:
	return clampf(1.0 - since * 2.0, 0.0, 1.0)


## Trụ bị đóng băng thì bọc trong khối băng, bị tro nóng phủ thì có đá cháy bám quanh; hết giờ thì vỡ ra.
func _sync_shells(dt: float) -> void:
	for tw in game.towers:
		var id: int = tw.get_instance_id()
		var n = _shells.get(id)
		if tw.frozen_t > 0.0:
			if n == null:
				n = _make_shell(tw.frozen_by)
				n.position = game.view.at(tw.position, 0.02)
				n.scale = Vector3(1.0, 0.05 if not _still else 1.0, 1.0)
				_shells[id] = n
			n.scale.y = minf(1.0, n.scale.y + dt * 5.0)
			var left: float = tw.frozen_t
			n.position.x = game.view.at(tw.position).x + (sin(_t * 60.0) * 0.02 if left < 0.6 else 0.0)   # sắp vỡ thì rung
		elif n != null:
			_shells.erase(id)
			n.queue_free()
			if tw.frozen_by == "ice":
				game.fx.shatter(game.view.at(tw.position, 0.8), 2.6)
			else:
				game.fx.debris(tw.position, tw.frozen_by == "root", 14)
			game.sfx.play("ice" if tw.frozen_by == "ice" else "boom", 0.1, 0.1, -6.0)
	for id in _shells.keys():
		if not is_instance_id_valid(id) or not game.towers.has(instance_from_id(id)):
			_shells[id].queue_free()
			_shells.erase(id)


func _make_shell(by: String) -> Node3D:
	var n := MeshInstance3D.new()
	add_child(n)
	if by == "root":   # rễ cây quấn quanh trụ
		n.mesh = V.model("shell_root", func(m):
			for i in 8:
				var a := TAU * i / 8.0
				var bark: Color = m.jit(Color("#5a4632"), 0.14)
				var pts := []
				for j in 7:
					var u := j / 6.0
					var b := a + u * (1.5 if i % 2 else -1.3)
					pts.append(Vector3(sin(b), 0, cos(b)) * (1.05 - 0.38 * u) + Vector3(0, u * (1.15 + 0.35 * (i % 3)), 0))
				m.tube(pts, 0.115, 0.022, bark, 7)
				m.ball(pts[0], Vector3(0.17, 0.10, 0.17), bark.darkened(0.2), 7, 0.1)
				for j in [3, 5]:   # lá non và gai phát sáng
					m.ball(pts[j] + Vector3(0, 0.05, 0), Vector3.ONE * 0.055, Color(0.55, 0.95, 0.30, 0.45), 6))
		return n
	if by != "ice":
		n.mesh = V.model("shell_ash", func(m):
			for i in 11:
				var a := TAU * i / 11.0
				var d := Vector3(sin(a), 0, cos(a)) * 0.92
				m.boulder(d, Vector3(0.26, 0.34 + 0.22 * (i % 3), 0.26), Color("#3a3032"), Color("#6b5a56"), 6)
				m.rod(d * 0.96 + Vector3(0, 0.10, 0), d * 1.02 + Vector3(0, 0.55 + 0.2 * (i % 3), 0), 0.07, 0.0, Color(1.0, 0.45, 0.08, 0.1), 5))
		return n
	n.mesh = V.model("shell_ice", func(m):
		for i in 13:
			var a := TAU * i / 13.0
			var d := Vector3(sin(a), 0, cos(a)) * (0.88 + 0.08 * (i % 2))
			var h: float = [0.75, 1.15, 0.55, 0.95][i % 4]
			m.rod(d, d * 1.12 + Vector3(0, h, 0), 0.17, 0.0, Color(0.55, 0.85, 1.0, 0.75) if i % 2 else Color(0.80, 0.95, 1.0, 0.8), 5))
	# khối băng trong: vẫn nhìn thấy trụ đứng im bên trong
	var clear := MeshInstance3D.new()
	clear.mesh = V.model("shell_clear", func(m):
		m.lathe(Vector3.ZERO, [[0.98, 0.0, Color.WHITE], [0.95, 1.1, Color.WHITE], [0.72, 1.95, Color.WHITE], [0.30, 2.45, Color.WHITE], [0.0, 2.6, Color.WHITE]], 8, true))
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.45, 0.78, 1.0, 0.42)
	mat.emission_enabled = true
	mat.emission = Color(0.25, 0.55, 0.85)
	mat.emission_energy_multiplier = 0.35
	mat.roughness = 0.15
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	clear.material_override = mat
	clear.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(clear)
	return n


## Đầu gậy của pháp sư trong tháp: [toạ độ logic, độ cao so với mặt đất].
func staff_tip(tw) -> Array:
	var r = _towers.get(tw.get_instance_id())
	if r == null or r.crew.is_empty():
		return [tw.position, 2.15]
	var tip: Vector3 = r.crew[0].slot_at(Crew.TIP)
	var p := Vector2(tip.x, tip.z) / V.PX + V.CENTER
	return [p, tip.y - game.view.ground(p)]


func _make_tower(tw) -> Dictionary:
	var L: int = tw.look()
	var n := Towers.build(tw.kind, L)
	add_child(n)
	n.position = game.view.at(tw.position, 0.03)
	var r := {"n": n, "look": L, "parts": n.get_meta("parts"), "crew": [], "yaw": PI / 2.0, "shot": tw.shot_at, "men": 0, "out": -10.0}
	if tw.kind != "barracks":
		Crew.make(tw.kind, L, n, r)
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
			var burst := maxf(maxf(0.0, 1.0 - since * 3.0), Crew.mage(tw, r, dt, fired) * 0.6)
			P.crystal.position.y = Towers.CRYSTAL[r.look] + sin(_t * 2.0 + tw.position.x) * 0.05
			P.crystal.rotation.y += dt * (0.9 + burst * 9.0)
			P.crystal.scale = Vector3.ONE * (1.0 + burst * 0.25)
			P.orbit.rotation.y -= dt * (1.5 + burst * 6.0)
			P.lamp.light_energy = 0.8 + 0.15 * sin(_t * 3.0) + burst * 2.6
		"artillery":
			var s := Crew.gun(tw, r, dt, fired, since)
			P.turn.rotation.y = -r.yaw
			P.rack.rotation.y = -r.yaw
			var back := Vector2.from_angle(r.yaw) * _kick(since) * (-0.20 if P.has("gun") else -0.13)
			P.turn.position = Vector3(back.x, P.turn.position.y, back.y)
			P.turn.rotation.z = _kick(since) * 0.09
			if P.has("arm"):
				# vung cần thật nhanh, thợ quay tời kéo xuống rồi người nạp mới đặt đá vào
				var a := 0.42
				if since < 0.16:
					a = lerpf(0.42, -1.75, ease(since / 0.16, 2.0))
				elif s < 1.25:
					a = lerpf(-1.75, 0.42, smoothstep(0.28, 1.25, s))
					P.winch.rotation.z = smoothstep(0.28, 1.25, s) * TAU * 1.5
				P.arm.rotation.z = a
				P.ball.visible = since < 0.05 or s >= Crew.STEPS.drop
			elif P.has("gun"):
				var kick := maxf(0.0, 1.0 - since * 2.2)
				P.gun.position.x = -0.24 * kick
				P.gun.rotation.z = 0.10 + kick * 0.18
		"drum":
			# mặt trống nảy theo từng dùi, cả bệ rung nhẹ ở hồi lớn
			var s := Crew.drum(tw, r, dt, since)
			P.drum.scale = Vector3(1.0 + s * 0.05, 1.0 - s * 0.10, 1.0 + s * 0.05)
			P.drum.rotation.z = _sway(since) * (0.05 if r.look < 4 else 0.02)
			if fired and dt > 0.0:
				game.fx.drum_top(P.drum.global_transform * Vector3(0, Aid.BODY[r.look] + 0.03, 0), Aid.SKIN[r.look], r.look == 4)
		"poison":
			var s := Crew.brew(tw, r, dt, fired, since)
			P.soup.scale.y = 1.0 + sin(_t * 7.0 + tw.position.x) * 0.35 + s * 1.5
			P.soup.rotation.y = _t * 0.9
			if dt > 0.0 and game.fx.rng.randf() < dt * [4.0, 5.0, 6.0, 11.0, 6.0][r.look]:
				game.fx.boil(P.soup.global_position, Aid.SOUP_R[r.look], r.look)
		"spike":
			Crew.toss(tw, r, dt, fired)
			r.n.rotation.z = _sway(since) * 0.03
		"kite":
			Crew.fly(tw, r, dt, since, _t)
		"wheel":
			Crew.pump(tw, r, dt, fired, since)
		"mirror":
			for q in Crew.shine(tw, r, dt):
				_beams.append(q + [r.look])
				if dt > 0.0:
					game.fx.sunspot(q[1], q[2], r.look == 4)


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
		"jar", "pot":
			return Crew.jar_mesh(k == "pot")
		"fire":
			return V.model("shot_fire", func(m): m.ball(Vector3.ZERO, Vector3.ONE * 0.17, Color(1.0, 0.45, 0.1, 0.1), 9, 0.1, Color(1.0, 0.85, 0.35, 0.05), true))
		"slab":
			return V.model("shot_slab", func(m): m.boulder(Vector3(0, -0.30, 0), Vector3(0.36, 0.62, 0.36), Color("#77726a"), Color("#c4beb2"), 7))
		"spikes":
			return V.model("shot_spikes", func(m): Field.caltrop(m, 7, 0.24, Field.CUT, false))
		"gust":
			return V.model("shot_gust", Field.gust_shot)
		"jet":
			return V.model("shot_jet", Craft.jet_shot)
		"rock":
			return V.model("shot_rock", func(m): m.boulder(Vector3(0, -0.25, 0), Vector3(0.34, 0.5, 0.34), Color("#6f675c"), Color("#a59c8c"), 7))
		"venom":
			return V.model("shot_venom", func(m): m.ball(Vector3.ZERO, Vector3.ONE * 0.24, Color(0.45, 0.85, 0.20, 0.3), 9, 0.12, Color(0.80, 1.0, 0.45, 0.15), true))
	return V.model("shot_meteor", func(m): m.ball(Vector3.ZERO, Vector3.ONE * 0.36, Color(0.55, 0.16, 0.05, 0.45), 10, 0.12, Color(1.0, 0.6, 0.2, 0.1), true))


func _get_shot_mm(k: String) -> MultiMesh:
	var q = _shot_mm.get(k)
	if q == null:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _shot_mesh(k)
		mm.instance_count = 128
		mm.visible_instance_count = 0
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-40, -5, -40), Vector3(80, 40, 80))
		mi.visible = false
		add_child(mi)
		q = {"mm": mm, "mi": mi}
		_shot_mm[k] = q
	return q.mm


## Tia gương: lõi trắng trong quầng màu, càng nóng càng dày và rực, rung nhẹ theo nhịp.
func _draw_beams() -> void:
	for q in _beams:
		var hot: float = q[2]
		var moon: bool = q[3] == 4
		var c := Color(0.62, 0.80, 1.0) if moon else Color(1.0, 0.84 - 0.34 * hot, 0.34 - 0.20 * hot)
		var w: float = (0.045 + 0.085 * hot) * (1.0 + 0.10 * sin(_t * 31.0))
		var d: Vector3 = q[1] - q[0]
		# streak vẽ dải nhọn dần về cuối, nên kéo quá đích một đoạn cho tia còn dày lúc chạm quái
		trails.append([q[0], q[1] + d * 0.12, w * 3.2, Color(c, 0.26 + 0.20 * hot)])
		trails.append([q[0], q[1] + d * 0.12, w * 1.5, Color(c, 0.60 + 0.25 * hot)])
		trails.append([q[0], q[1] + d * 0.05, w * 0.55, Color(1.0, 0.98, 0.92, 0.95)])
	_beams.clear()


func _sync_shots(dt: float) -> void:
	trails.clear()
	_draw_beams()
	var counts := {}
	_shot_n = 0
	for p in game.projectiles:
		if p.k == "surge":   # con nước vẽ bằng hạt, xem fx.surge
			continue
		if (p.k == "meteor" or p.k == "rain" or p.k == "lava" or p.k == "rock" or p.k == "venom") and p.t <= 0.0 or p.get("t", 0.0) < 0.0:
			continue
		var fresh: bool = not p.has("_pos")
		var prev_pos: Vector3 = p.get("_pos", Vector3.ZERO)
		var b: Basis = p.get("_basis", Basis.IDENTITY)
		var at: Vector3
		if p.has("tgt"):
			var arc: float = sin(p.k01 * PI) * float({"arrow": 0.35, "jar": 0.75, "gust": 0.25, "jet": 0.45}.get(p.k, 0.0))
			at = game.view.at(p.p, 0.0)
			var a0: float = game.view.ground(p.p)
			var h1: float = p.h1
			if p.k == "arrow" or p.k == "heavy":
				if not p.has("_lost") and not game.alive(p.tgt):
					p._lost = p.k01
					_lost_n += 1
				if p.has("_lost"):   # chúi dần xuống đất, không tắt ngang giữa trời
					var k0: float = p._lost
					h1 *= 1.0 - clampf((p.k01 - k0) / maxf(1.0 - k0, 0.01), 0.0, 1.0)
			at.y = a0 + lerpf(p.h0, h1, p.k01) + arc
			if p.has("lift"):
				at += p.lift * pow(1.0 - p.k01, 2.0)
		elif p.k == "meteor" or p.k == "lava":
			at = game.meteor_at(p)
		elif p.k == "rain":
			at = game.view.at(p.to, 0.1) + Vector3(-1.2, 6.0, 0.8) * (1.0 - clampf(p.t / p.T, 0.0, 1.0))
			b = Basis.looking_at(Vector3(-1.2, 6.0, 0.8).normalized())
			p._pos = at
			p._basis = b
			trails.append([at, at + Vector3(-0.2, 1.0, 0.13), 0.03, Color(0.8, 0.85, 1.0, 0.7)])
			var mm_r := _get_shot_mm(p.k)
			var idx_r: int = counts.get(p.k, 0)
			if idx_r < mm_r.instance_count:
				mm_r.set_instance_transform(idx_r, Transform3D(b, at))
				counts[p.k] = idx_r + 1
				_shot_n += 1
			continue
		else:
			at = game.shell_at(p)
			if p.has("lift"):
				at += p.lift * pow(1.0 - clampf(p.t / p.T, 0.0, 1.0), 2.0)
		var mv: Vector3 = at - prev_pos
		p._pos = at
		if p.k == "jar" or p.k == "pot":
			var rot: Vector3 = p.get("_rot", Vector3.ZERO) + Vector3(9.0, 2.0, 4.0) * dt
			p._rot = rot
			b = Basis.from_euler(rot)
			game.fx.drip(at)
		elif p.has("tgt"):
			if fresh:
				var to: Vector3 = game.view.at(p.lp, p.h1)
				mv = to - at
			if mv.length() > 0.001 and absf(mv.normalized().y) < 0.99:
				b = Basis.looking_at(-mv.normalized())
			if p.k == "jet":
				if not fresh:
					trails.append([at + b.z * 0.05, at - b.z * 0.85, 0.12, Color(0.72, 0.92, 1.0, 0.65)])
				if dt > 0.0:
					game.fx.droplet(at, Vector3.ZERO)
			elif not fresh and p.k == "gust":
				trails.append([at - b.z * 0.1, at - b.z * 0.9, 0.09, Color(1.0, 0.86, 0.62, 0.55)])
			elif not fresh and (p.k == "arrow" or p.k == "heavy"):
				trails.append([at - b.z * 0.1, at - b.z * (0.7 if p.k == "arrow" else 1.5), 0.022 if p.k == "arrow" else 0.05, Color(1.0, 0.95, 0.8, 0.5) if p.k == "arrow" else Color(1.0, 0.8, 0.4, 0.8)])
		else:
			var rot: Vector3 = p.get("_rot", Vector3.ZERO) + Vector3(5.0, 1.5, 3.0) * dt
			p._rot = rot
			b = Basis.from_euler(rot)
		p._basis = b
		var mm := _get_shot_mm(p.k)
		var idx: int = counts.get(p.k, 0)
		if idx < mm.instance_count:
			mm.set_instance_transform(idx, Transform3D(b, at))
			counts[p.k] = idx + 1
			_shot_n += 1
	for k in _shot_mm:
		var n: int = counts.get(k, 0)
		var q = _shot_mm[k]
		q.mm.visible_instance_count = n
		q.mi.visible = n > 0


## Ụ chông, hố chông, vũng dầu trên đường: mọc lên lúc mới rải, sắp hết giờ thì lún xuống.
func _sync_traps(dt: float) -> void:
	while _trap_n.size() > game.traps.size():
		_trap_n.pop_back().queue_free()
	for i in game.traps.size():
		var q: Dictionary = game.traps[i]
		if i == _trap_n.size():
			var n := MeshInstance3D.new()
			add_child(n)
			_trap_n.append(n)
		var n: MeshInstance3D = _trap_n[i]
		var pit: bool = q.R > 45.0
		var hot: bool = q.k == "oil" or q.k == "fire"
		n.visible = not hot
		if n.visible:
			var key := "trap_%s_%d" % [q.k, int(pit)]
			n.mesh = V.model(key, func(m): Field.caltrop(m, 17 if pit else 12, 0.80 if pit else 0.52, Field.CUT if q.k == "spike" else Color(0.52, 0.86, 0.22, 0.6), pit))
			n.position = game.view.at(q.p, 0.02)
			n.rotation.y = q.p.x
			var k := clampf(minf((q.T - q.t) * 6.0, q.t * 2.5), 0.05, 1.0)
			n.scale = Vector3(1.0, k, 1.0) * (q.R / (50.0 if pit else 34.0))
		elif dt > 0.0 and game.fx.rng.randf() < dt * (26.0 if q.k == "oil" else 60.0):
			var o: Vector2 = Vector2.from_angle(game.fx.rng.randf() * TAU) * q.R * 0.85 * sqrt(game.fx.rng.randf())
			game.fx._add("glow", game.view.at(q.p + o, 0.10), Vector3(0, game.fx.rng.randf_range(0.7, 1.4), 0), game.fx.rng.randf_range(0.14, 0.26), 0.45, Color("#ff9a2a") if game.fx.rng.randf() < 0.6 else Color("#ffd060"), 0.0, -0.4)


## Khói độc còn đọng trên đường: cứ một lúc lại nhả thêm một cụm trong vùng khói.
func _sync_clouds(dt: float) -> void:
	if dt <= 0.0:
		return
	for q in game.clouds:
		if game.fx.rng.randf() < dt * (15.0 if game.clouds.size() < 4 else 8.0) and q.t > 0.5:
			game.fx.fume(q.p, q.R)


# ---------------------------------------------------------------- vòng tròn trên đất

## Khoanh các trụ nghe được trống.
func _mark_heard(p: Vector2, R: float) -> void:
	var r2 := R * R
	for q in game.towers:
		if q.kind != "drum" and q.position.distance_squared_to(p) <= r2:
			_add_decal(q.position, 37.0, 0.0, Color(1.0, 0.72, 0.2, 1.0))


func _add_decal(p: Vector2, r: float, mode: float, col: Color) -> void:
	if _dec_v.size() < DECALS:
		_dec_v.append(Vector4(p.x, p.y, r, mode))
		_dec_c.append(Vector4(col.r, col.g, col.b, col.a))


## Gửi các vòng cho shader địa hình: seg = (x, y, bán kính, kiểu) — 0 viền + nền nhạt, 1 vết cháy, 2 viền đứt chạy vòng.
func _sync_ground() -> void:
	_dec_v.resize(0)
	_dec_c.resize(0)
	for q in game.fx.scorches:
		_add_decal(q.p, q.R, 1.0, Color(0.05, 0.03, 0.02, q.a * clampf(q.life / 2.0, 0.0, 1.0)))
	var blue := Color(0.55, 0.8, 1.0, 0.95)
	var warm := Color(1.0, 0.93, 0.62, 0.95)
	var flag_at := Vector2.INF
	if game.screen == "play":
		var m: Dictionary = game.menu
		if not m.is_empty():
			if m.kind == "tower" and is_instance_valid(m.tw):
				if m.tw.kind == "barracks":
					_add_decal(m.tw.rally, 65.0, 0.0, blue)
					flag_at = m.tw.rally
				else:
					_add_decal(m.tw.position, m.tw.range_r(), 0.0, warm)
					if m.tw.kind == "drum":
						_mark_heard(m.tw.position, m.tw.range_r())
			elif m.kind == "build":
				_add_decal(m.p, 27.0, 2.0, warm)
			var hb = game.hovered_button(game.mouse)
			if hb != null and Data.TOWERS.has(hb.icon):
				if hb.icon == "barracks":
					if m.kind == "build":
						_add_decal(game.near_path(m.p).pos, 65.0, 0.0, blue)
				else:
					var d: Dictionary = Data.TOWERS[hb.icon]
					var R: float = (d.range[0] if hb.look < 3 else d.branch[hb.look - 3].range) * game.sight()
					if hb.icon == "drum":
						_mark_heard(m.p, R)
					_add_decal(m.p, R, 0.0, Color(0.6, 1.0, 0.65, 0.95))
		var rt = game.rally_tower
		if rt != null and is_instance_valid(rt):
			_add_decal(rt.position, Data.RALLY_RANGE, 0.0, blue)
			_add_decal(game.mouse_ground, 16.0, 2.0, blue)
			flag_at = rt.rally
		if game.ability != "":
			var R: float = game.spell_r(game.ability)
			_add_decal(game.mouse_ground, R, 2.0, {"meteor": Color(1.0, 0.55, 0.2, 1.0), "herbs": Color(0.5, 1.0, 0.5, 1.0)}.get(game.ability, blue))
		elif game.hero_sel != null:
			var foe = game.foe_at(game.mouse)
			if foe != null:
				_add_decal(foe.position, foe.r + 12.0, 2.0, Color(1.0, 0.35, 0.2, 1.0))
			else:   # chỉ đúng chỗ trên đường mà tướng sẽ tới
				_add_decal(game.road.snap(game.mouse_ground), 14.0, 2.0, warm)
		var h = game.hero_sel
		if h != null and not h.dead:
			_add_decal(h.position, 21.0, 2.0, Color(1.0, 0.85, 0.3, 1.0))
			if h.range_a > 0.0:
				_add_decal(h.position, h.range_a, 0.0, warm)
		elif game.menu.is_empty() and game.ability == "" and rt == null:
			var s = game.slot_at(game.mouse)
			if s != null:
				_add_decal(s.p, 29.0, 0.0, warm)
	for h in game.heroes:
		if game.alive(h.focus) and not h.focus.under:
			_add_decal(h.focus.position, h.focus.r + 12.0, 0.0, Color(1.0, 0.12, 0.05, 1.0))
	for w in game.pools:
		_add_decal(w.p, w.R, 1.0, Color(0.16, 0.42, 0.05, 0.85 * minf(1.0, w.life)))
		_add_decal(w.p, w.R, 0.0, Color(0.55, 1.0, 0.25, 0.8 * minf(1.0, w.life)))
		if game.fx.rng.randf() < 0.12:
			var o: Vector2 = Vector2.from_angle(game.fx.rng.randf() * TAU) * w.R * game.fx.rng.randf()
			game.fx._add("glow", game.view.at(w.p + o, 0.05), Vector3(0, 0.5, 0), 0.12, 0.5, Color("#a8f060"), 0.0, -0.4)
	for e in game.enemies:
		if e.elite and not e.dead and not e.under:   # quái đứng trong vòng này chạy nhanh hơn
			_add_decal(e.position, e.ELITE.r, 2.0, Color(1.0, 0.79, 0.23, 0.6))
		if e.rage == null or e.dead:
			continue
		if e.rage.aura() > 0.0:
			_add_decal(e.position, e.rage.aura(), 2.0, Color(e.rage.color(), 0.75))
		for q in e.rage.warnings():
			_add_decal(q[0], q[1], 1.0, Color(0.75, 0.06, 0.02, 0.45))
			_add_decal(q[0], q[1], 0.0, Color(1.0, 0.22, 0.1, 0.65 + 0.35 * sin(_t * 10.0)))
	for q in game.clouds:
		_add_decal(q.p, q.R * 1.05, 1.0, Color(0.20, 0.42, 0.05, 0.75 * clampf(q.t, 0.0, 1.0)))
	for q in game.traps:
		if q.k == "oil" or q.k == "fire":
			_add_decal(q.p, q.R * 1.05, 1.0, Color(0.10, 0.05, 0.02, 0.85 * clampf(q.t, 0.0, 1.0)))
	for q in game.projectiles:
		if q.k == "rock" or q.k == "venom":
			_add_decal(q.to, q.R, 1.0, Color(0.75, 0.06, 0.02, 0.45))
			_add_decal(q.to, q.R, 0.0, Color(1.0, 0.22, 0.1, 0.65 + 0.35 * sin(_t * 10.0)))
		if q.k == "lava" and q.t <= 0.0:
			_add_decal(q.to, q.R, 0.0, Color(1.0, 0.22, 0.1, 0.65 + 0.35 * sin(_t * 10.0)))
		if (q.k == "meteor" or q.k == "lava") and q.t > 0.0:
			_add_decal(q.to, 12.0 + 26.0 * q.t / q.T, 1.0, Color(0.1, 0.02, 0.0, 0.75 * q.t / q.T))
	for q in game.fx.rings:
		var a: float = q.life / q.ttl
		var r: float = q.R * (1.0 - a * a) if not q.has("in") else q.R * (0.5 + a)
		_add_decal(q.p, maxf(r, 2.0), 3.0, Color(q.col, a))
	game.view.set_decals(_dec_v, _dec_c)
	if _flag == null:
		_flag = Node3D.new()
		add_child(_flag)
		Towers._flag(_flag, Vector3.ZERO, 0.85, Color("#2f6fd6"))
	_flag.visible = flag_at != Vector2.INF
	if _flag.visible:
		_flag.position = game.view.at(flag_at)
