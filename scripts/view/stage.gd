extends Node3D
## Lớp hình của ván chơi: nhân vật, tháp, đạn, vòng trên đất. Chỉ đọc trạng thái từ game, không đổi luật chơi.

const V = preload("res://scripts/view/view3d.gd")
const Actor = preload("res://scripts/view/actor.gd")
const Towers = preload("res://scripts/view/towers3d.gd")
const Data = preload("res://scripts/data.gd")

const DECALS := 24

var game
var trails: Array = []
var _actors := {}     # id thực thể → {a, last, atk, hit, skill, sp}
var _dying: Array = []
var _towers := {}     # id tháp → {n, look, parts, crew, atk, born}
var _shots := {}      # đạn → nút 3D
var _headless := DisplayServer.get_name() == "headless"
var _t := 0.0
var _flag: Node3D
## Chỗ đầu từng tướng khi nằm ngất: id thực thể → vị trí 3D.
var heads := {}


func clear() -> void:
	for id in _actors:
		_actors[id].a.queue_free()
	for a in _dying:
		a.queue_free()
	for id in _towers:
		_towers[id].n.queue_free()
	for k in _shots:
		_shots[k].queue_free()
	_actors.clear()
	_dying.clear()
	_towers.clear()
	_shots.clear()
	trails.clear()
	heads.clear()


## Đạn đã nổ / trúng đích: bỏ hình.
func drop(p: Dictionary) -> void:
	var n = p.get("node")
	if n != null:
		_shots.erase(n.get_instance_id())
		n.queue_free()
		p.erase("node")


func sync(dt: float) -> void:
	if _headless:
		return
	_t += dt
	Actor.thrift = _actors.size() > 40
	_sync_actors(dt)
	_sync_towers(dt)
	_sync_shots(dt)
	_sync_ground()


# ---------------------------------------------------------------- nhân vật

static func yaw_of(d: Vector2) -> float:
	return atan2(d.x, d.y)


func _unit_key(u) -> String:
	return "soldier_%d" % u.tower.look() if u.kind == "soldier" else (u.hdef.look if u.kind == "hero" else u.kind)


func _spawn(id: int, key: String, at: Vector2, face: float, size: float) -> Dictionary:
	var a = Actor.new()
	add_child(a)
	a.setup(key, game.view.at(at), face)
	a.scl *= size
	var r := {"a": a, "last": at, "atk": 0, "hit": 0, "skill": 0, "sp": 0.0, "face": face, "h": game.view.ground(at)}
	_actors[id] = r
	return r


func _sync_actors(dt: float) -> void:
	var seen := {}
	for e in game.enemies:
		if e.dead or e.d < -14.0:
			continue
		var id: int = e.get_instance_id()
		seen[id] = true
		var r = _actors.get(id)
		if r == null:
			r = _spawn(id, e.def.get("look", e.kind), e.position, yaw_of(e.path.dir_at(e.d)), e.def.get("size", 1.0))
			r.enemy = true
			r.skill = e.skill_n
		var face: float = yaw_of(e.path.dir_at(e.d))
		if e.stopped and game.alive(e.blocker):
			face = yaw_of(e.blocker.position - e.position)
		_move(r, e, dt, face, 1.15 + sin(_t * 3.4 + e.off) * 0.10 if e.flying else 0.0, e.speed() if not e.stopped else 0.0)
		if r.skill != e.skill_n:
			r.skill = e.skill_n
			r.a.act("dodge" if e.def.has("dodge") else ("cast" if e.def.has("heal") or e.def.has("summon") else "chop2"), 1.5)
		var tint := Color.WHITE
		if e.stun_t > 0.0:
			tint = Color(1.25, 1.2, 0.8)
		elif e.slow_t > 0.0:
			tint = Color(0.62, 0.85, 1.5)
		elif e.burn_t > 0.0:
			tint = Color(1.5, 0.85, 0.6)
			if randf() < dt * 9.0:
				game.fx._add("glow", game.view.at(e.position, randf_range(0.2, e.up() * 1.6)), Vector3(0, 0.9, 0), 0.17, 0.35, Color("#ff9a3a"), 0.0, -0.4)
		elif e.haste_t > 0.0:
			tint = Color(1.45, 0.75, 0.75)
		r.a.body.set_instance_shader_parameter("tint", tint)
	for u in game.units:
		var id: int = u.get_instance_id()
		var r = _actors.get(id)
		if u.dead:
			if u.kind == "hero" and r != null:
				seen[id] = true
				if dt > 0.0:
					r.a.tick_fainted(dt)
				heads[id] = r.a.head_at()
			continue
		seen[id] = true
		var key := _unit_key(u)
		if r != null and r.a.fainted:
			r.hit = u.hit_n
			r.a.wake()
		if r == null:
			r = _spawn(id, key, u.position, 0.35, 1.0)
			r.atk = u.atk_n
			r.hit = u.hit_n
		elif r.a.key != key:
			r.a.change(key)
			r.a._born = 0.35
		var face: float = r.face
		if game.alive(u.target):
			face = yaw_of(u.target.position - u.position)
		_move(r, u, dt, face, 0.0, -1.0)
		if u.kind == "hero" and r.skill != u.skill_n:
			r.skill = u.skill_n
			r.a.act(Actor.MOVES[r.a.key].skill, 1.6)
	for id in _actors.keys():
		if not seen.has(id):
			var o: Dictionary = _actors[id]
			_actors.erase(id)
			# Biến mất vì hết giờ / bán trại / vào tới cổng thì thu nhỏ, bị hạ thì diễn cảnh gục
			var ent = instance_from_id(id)
			var gone: bool = ent == null or ent.get("expired") == true or ent.get("escaped") == true
			if gone and not o.has("enemy"):
				o.a.queue_free()
			elif ent != null and ent.get("escaped") == true:
				o.a.queue_free()
			else:
				o.a.die()
				_dying.append(o.a)
	for i in range(_dying.size() - 1, -1, -1):
		if dt > 0.0 and _dying[i].tick_dying(dt):
			_dying[i].queue_free()
			_dying.remove_at(i)


func _move(r: Dictionary, o, dt: float, face: float, up: float, spd: float) -> void:
	if dt <= 0.0:
		return
	var d: Vector2 = o.position - r.last
	r.last = o.position
	var v: float = d.length() / dt if spd < 0.0 else spd
	if spd < 0.0 and d.length() > 0.15:
		face = yaw_of(d)
	r.face = face
	# lên xuống bậc đất cho êm, không giật
	r.h = lerpf(r.h, maxf(game.view.ground(o.position), -0.12), 1.0 - exp(-dt * 16.0))
	r.a.tick(dt, V.flat(o.position, r.h + up), v * V.PX, face)
	if r.atk != o.atk_n:
		r.atk = o.atk_n
		var hero: bool = o.get("kind") == "hero"
		r.a.swing(hero and o.atk_n % 4 == 0)
		if (hero and o.range_a <= 0.0) or r.a.key == "soldier_4" or r.a.key == "king":
			game.fx.slash(r.a.position + Vector3(0, 0.45 * r.a.scl / 0.6, 0), face, 0.95 * r.a.scl / 0.6, Color(o.hdef.col) if hero else Color(1.0, 0.85, 0.8))
	if r.hit != o.hit_n:
		r.hit = o.hit_n
		r.a.flash()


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
				old = 0.55
				r.n.queue_free()
			r = _make_tower(tw)
			r.born = old
			_towers[id] = r
		r.born = minf(1.0, r.born + dt * 2.6)
		var k: float = r.born
		# dựng tháp: bật lên rồi nảy nhẹ
		var s := 1.0 + sin(k * PI * 2.5) * (1.0 - k) * 0.35 - pow(1.0 - k, 3.0)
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
	var r := {"n": n, "look": L, "parts": n.get_meta("parts"), "crew": [], "yaw": PI / 2.0, "shot": tw.shot_at}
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


func _animate(tw, r: Dictionary, dt: float) -> void:
	var since: float = game.t - tw.shot_at
	var fired: bool = r.shot != tw.shot_at
	r.shot = tw.shot_at
	var P: Dictionary = r.parts
	r.yaw = lerp_angle(r.yaw, tw.angle, 1.0 - exp(-dt * 12.0))
	match tw.kind:
		"archer":
			for a in r.crew:
				a.tick(dt, a.position, 0.0, PI / 2.0 - tw.angle)
				if fired:
					a.swing()
		"mage":
			var burst := maxf(0.0, 1.0 - since * 3.0)
			P.crystal.position.y = Towers.CRYSTAL[r.look] + sin(_t * 2.0 + tw.position.x) * 0.05
			P.crystal.rotation.y += dt * (0.9 + burst * 9.0)
			P.crystal.scale = Vector3.ONE * (1.0 + burst * 0.25)
			P.orbit.rotation.y -= dt * (1.5 + burst * 6.0)
			P.lamp.light_energy = 0.8 + 0.15 * sin(_t * 3.0) + burst * 2.6
		"artillery":
			P.turn.rotation.y = -r.yaw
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
			at.y = a0 + lerpf(p.h0, p.h1, p.k01) + arc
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
