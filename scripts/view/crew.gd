extends RefCounted
## Người vận hành trong tháp: người đánh trống, thầy thuốc canh nồi độc, pháp sư niệm phép trên đài sen, thợ nạp đá và thợ kéo tời của máy bắn đá, pháo thủ châm ngòi thần công.
## Chỉ là phần hình: đọc giờ hồi của tháp để lấy đà trước, không đổi lúc bắn hay sát thương.

const Actor = preload("res://scripts/view/actor.gd")
const Towers = preload("res://scripts/view/towers3d.gd")
const V = preload("res://scripts/view/view3d.gd")
const Aid = preload("res://scripts/view/aid_towers3d.gd")
const Field = preload("res://scripts/view/field_towers3d.gd")
const Craft = preload("res://scripts/view/craft_towers3d.gd")

## Chỗ đứng của lính nỏ trên sàn chòi, theo dạng tháp.
const BOW := [[Vector2(0, 0)], [Vector2(-0.2, 0.05), Vector2(0.2, -0.05)], [Vector2(-0.2, 0.06), Vector2(0.2, -0.06)],
	[Vector2(-0.25, 0.16), Vector2(0.25, 0.16), Vector2(0, -0.12)], [Vector2(0, 0)]]
## Lấy đà trước lúc tháp bắn bấy nhiêu giây.
const WIND_MAGE := 0.45
const WIND_GUN := 0.38
const WIND_DRUM := 0.36
const WIND_JAR := 0.46
## Giữa hai hồi trống lớn, gõ nhẹ vào những lúc này (phần của một nhịp): tay phải, tay trái.
const TAPS := [[0.26, 0.50, 0.70], [0.38, 0.60]]
const DRUMMER := ["drummer", "drummer", "drummer_war", "drummer_war", "pounder"]
const BREWER := ["herbalist", "herbalist", "herbalist", "poisoner", "poisoner"]
## Máy xoay nhanh nhất bao nhiêu radian mỗi giây; người đi vòng theo máy nên không được xoay giật.
const TURN := 2.4
## Người trong tháp to hơn lính dưới đất một chút cho dễ nhìn.
const SIZE := 1.2
## Một lượt nạp đạn viết theo nhịp 2,3 giây, tháp bắn nhanh chậm thì co giãn theo.
const CYCLE := 2.3
## Đầu gậy phép, theo trục xương tay cầm.
const TIP := Vector3(0, 1.25, 0)
const STEPS := {"pick": 0.12, "grab": 0.50, "carry": 0.90, "place": 1.22, "drop": 1.50, "back": 1.80}


class Man:
	var a
	var off := Vector2.ZERO    # chỗ đứng theo trục của máy (x: hướng bắn)
	var want := Vector2.ZERO
	var look := Vector2.ZERO   # đang quay mặt về điểm này, cũng theo trục của máy
	var last := Vector2.INF


static func _man(n: Node3D, key: String, at: Vector3, face: float):
	var a = Actor.new()
	n.add_child(a)
	a.setup(key, at, face)
	a._born = 1.0
	a.scl *= SIZE
	return a


static func make(kind: String, look: int, n: Node3D, r: Dictionary) -> void:
	if kind == "archer":
		for s in BOW[look]:
			var a = _man(n, "bowman", Vector3(s.x, Towers.DECK[look] + 0.04, s.y), 0.0)
			if look == 4:
				a.scl *= 1.6 / SIZE   # xạ thủ Nỏ Thần to hơn hẳn
			r.crew.append(a)
		return
	r.wind = false
	r.scan = 0.0
	r.foe = null
	r.aim = r.yaw
	r.ph = 99.0
	if kind == "mage":
		r.crew.append(_man(n, Towers.WIZARD[look], Vector3(0, Towers.mage_top(look) + 0.03, 0), 0.0))
		return
	if kind == "drum":
		r.high = Vector2(0.75, 0.2)
		for p in Aid.BEATER[look]:
			var a = _man(n, DRUMMER[look], p + Vector3(0, Aid.FLOOR[look] + 0.015, 0), atan2(-p.x, Aid.DRUM_AT.z - p.z))
			if look == 4:
				a.pound = 0.4
				a.upright = 0
			else:
				a.beat = r.high
			a._hold = 1.0
			r.crew.append(a)
		return
	if kind == "spike":
		var a = _man(n, "loader", Field.MAN[look] + Vector3(0, Field.FLOOR[look] + 0.015, 0), 0.0)
		r.crew.append(a)
		return
	if kind == "kite":
		var a = _man(n, "winder", Vector3(0.02, Field.DECK[look] + 0.03, 0.02), 0.0)
		a.crank = 0.0
		a._hold = 1.0
		r.crew.append(a)
		r.reel = 0.0
		return
	if kind == "wheel":
		var a = _man(n, "winder", Craft.PUMPER + Vector3(0, 0.22 if look < 2 else 0.28, 0), PI / 4.0)
		a.crank = 0.0
		a._hold = 1.0
		r.crew.append(a)
		r.reel = 0.0
		return
	if kind == "mirror":
		r.crew.append(_man(n, "herbalist", Craft.KEEPER + Vector3(0, Craft.FLOOR[look] + 0.015, 0), PI / 4.0))
		return
	if kind == "poison":
		var p: Vector3 = Aid.BREWER[look] + Vector3(0, Aid.HEARTH[look] + 0.015, 0)
		var a = _man(n, BREWER[look], p, atan2(Aid.POT_AT.x - p.x, Aid.POT_AT.z - p.z))
		a.crank = 0.0
		a.upright = 1
		a._hold = 1.0
		r.crew.append(a)
		r.stir = 0.0
		r.jar = MeshInstance3D.new()
		r.jar.mesh = jar_mesh(look == 3)
		r.jar.visible = false
		n.add_child(r.jar)
		return
	r.loader = Man.new()
	r.mate = Man.new()
	var gun := look == 4
	for q in [[r.loader, "loader", Towers.SPOT[gun].stand, Towers.SPOT[gun].pile], [r.mate, "gunner" if look >= 3 else "winder", Towers.SPOT[gun].mate, Towers.SPOT[gun].lever]]:
		var m: Man = q[0]
		m.off = q[2]
		m.want = q[2]
		m.look = q[3]
		var p: Vector2 = m.off.rotated(r.yaw)
		var f: Vector2 = (m.look - m.off).rotated(r.yaw)
		m.a = _man(n, q[1], Vector3(p.x, Towers._pad_h(look) + 0.03, p.y), atan2(f.x, f.y))
		r.crew.append(m.a)
	r.stone = MeshInstance3D.new()
	r.stone.mesh = Towers.stone_mesh(look)
	r.stone.visible = false
	n.add_child(r.stone)


## Con quái sắp bị bắn (hoặc sắp vào tầm) để quay mặt, quay máy trước khi khai hoả.
static func _scan(tw, r: Dictionary, dt: float) -> bool:
	var g = tw.game
	r.scan -= dt
	if r.scan <= 0.0 or not g.alive(r.foe):
		r.scan = 0.12
		var tg: Array = tw.targets(1)
		r.foe = tg[0] if not tg.is_empty() else null
		if r.foe == null:
			var near: float = tw.range_r() * 1.4
			for e in g.enemies:
				if e.dead or e.d < 0.0 or (tw.def.get("ground", false) and e.flying):
					continue
				var dd: float = tw.position.distance_to(e.position)
				if dd < near:
					near = dd
					r.foe = e
	if r.foe == null:
		return false
	r.aim = (r.foe.position - tw.position).angle()
	return tw.position.distance_to(r.foe.position) <= tw.range_r()


## Pháp sư. Trả về mức dồn phép 0–1 để pha lê sáng dần lên theo.
static func mage(tw, r: Dictionary, dt: float, fired: bool) -> float:
	var a = r.crew[0]
	var ready := _scan(tw, r, dt)
	if fired:
		r.aim = tw.angle
	var face: float = PI / 2.0 - r.aim
	if fired:
		if not r.wind:   # quái vừa bước vào tầm là bắn ngay: vào thẳng lúc phóng
			a.yaw = lerp_angle(a.yaw, face, 0.7)
			a.swing(0, 0.0)
		r.wind = false
		_from_staff(tw, a)
	elif ready and not r.wind and dt > 0.0 and tw.cd <= WIND_MAGE:
		a.swing(0, tw.cd)
		r.wind = true
	elif not ready and tw.cd <= 0.0:
		r.wind = false
	a._fight = 0.0   # đánh xong đứng thẳng lại, không khom người thủ thế
	a.look_at_yaw(face if r.foe != null else NAN)
	a.tick(dt, a.position, 0.0, face)
	if not r.wind or dt <= 0.0:
		return 0.0
	# đốm sáng hút dần về đầu gậy
	var tip: Vector3 = a.slot_at(TIP)
	var from: Vector3 = tw.game.fx._dir() * 0.30
	tw.game.fx._add("glow", tip + from, -from / 0.22, 0.055, 0.22, Towers._tone(r.look), 0.0, 0.8)
	return clampf(1.0 - tw.cd / WIND_MAGE, 0.0, 1.0)


static func jar_mesh(pot: bool) -> Mesh:
	return V.model("shot_pot" if pot else "shot_jar", Aid.pot_shot if pot else Aid.jar_shot)


## Dùi đang cao bao nhiêu ở phần `u` của nhịp, gõ nhẹ vào các lúc `taps`.
static func _tap(u: float, taps: Array, sec: float) -> float:
	var h := 0.45
	for t in taps:
		h = minf(h, 0.45 * smoothstep(0.0, 0.10, absf(u - t) * sec))
	return h


## Người đánh trống: nện cả hai dùi đúng lúc hồi trống vang, giữa chừng gõ nhịp nhẹ. Trả về độ rung của mặt trống 0–1.
static func drum(tw, r: Dictionary, dt: float, since: float) -> float:
	var ready := _scan(tw, r, dt)
	var sec: float = tw.pace()
	var u := since / sec
	var to := Vector2(0.12, 0.12)   # không có quái thì hạ dùi chờ
	var shake := pow(maxf(0.0, 1.0 - since / 0.35), 2.0)
	if ready and tw.cd <= WIND_DRUM and since > 0.3:
		var h := smoothstep(0.0, 0.09, tw.cd) if tw.cd < 0.09 else lerpf(0.45, 1.0, smoothstep(WIND_DRUM, 0.12, tw.cd))
		to = Vector2(h, h)
	elif since < 0.18:
		to = Vector2.ONE * 0.5 * smoothstep(0.03, 0.18, since)
	elif r.foe != null and u < 1.0:
		to = Vector2(_tap(u, TAPS[0], sec), _tap(u, TAPS[1], sec))
		for q in TAPS[0] + TAPS[1]:
			var late: float = (u - q) * sec
			if late >= 0.0 and late < 0.12:
				shake = maxf(shake, 0.3 * (1.0 - late / 0.12))
	r.high = r.high.lerp(to, 1.0 - exp(-dt * (45.0 if to.x < r.high.x else 22.0)))
	for i in r.crew.size():
		var a = r.crew[i]
		a._rest_t = 2.0   # đang bận tay: không đổi dáng nghỉ, không ngó quanh
		if a.pound >= 0.0:
			a.pound = r.high.x if i == 0 else r.high.y
		else:
			a.beat = r.high
		a.tick(dt, a.position, 0.0, atan2(-a.position.x, Aid.DRUM_AT.z - a.position.z))
	return shake


## Thầy thuốc: khuấy nồi, tới lúc thì quay ra ném bình. Trả về độ sôi 0–1.
static func brew(tw, r: Dictionary, dt: float, fired: bool, since: float) -> float:
	var g = tw.game
	var a = r.crew[0]
	var ready := _scan(tw, r, dt)
	if fired:
		r.aim = tw.angle
		if not r.wind:
			a.yaw = lerp_angle(a.yaw, PI / 2.0 - r.aim, 0.7)
			a.swing(0, 0.0)
		r.wind = false
		_from_hand(tw, a)
	elif ready and not r.wind and dt > 0.0 and tw.cd <= WIND_JAR:
		a.swing(0, tw.cd)
		r.wind = true
	elif not ready and tw.cd <= 0.0:
		r.wind = false
	var stirs: bool = not r.wind and since > 0.45
	if stirs:
		r.stir = fposmod(r.stir + dt * (5.0 if r.foe != null else 3.0), TAU)
	a.crank = r.stir if stirs else -1.0
	a._rest_t = 2.0
	a._fight = 0.0
	var pot := atan2(Aid.POT_AT.x - a.position.x, Aid.POT_AT.z - a.position.z)
	a.tick(dt, a.position, 0.0, pot if stirs else PI / 2.0 - r.aim)
	r.jar.visible = r.wind
	if r.wind:
		r.jar.position = r.n.global_transform.affine_inverse() * a.slot_at(Vector3(0, 0.12, 0))
	return maxf(0.0, 1.0 - since / 0.5)


## Thợ vót chông: thấy quái thì quay lại, vung tay ném ụ chông ra đường.
static func toss(tw, r: Dictionary, dt: float, fired: bool) -> void:
	var a = r.crew[0]
	var ready := _scan(tw, r, dt)
	if fired:
		r.aim = tw.angle
		if not r.wind:
			a.yaw = lerp_angle(a.yaw, PI / 2.0 - r.aim, 0.7)
			a.act("throw", 1.7)
		r.wind = false
	elif ready and not r.wind and dt > 0.0 and tw.cd <= WIND_JAR:
		a.act("throw", 1.3)
		r.wind = true
	elif not ready and tw.cd <= 0.0:
		r.wind = false
	a._fight = 0.0
	a.tick(dt, a.position, 0.0, PI / 2.0 - r.aim)


## Người thả diều: quay guồng dây, quái tới thì quay mặt theo; con diều liệng phía trên, lúc đánh thì chao mạnh.
static func fly(tw, r: Dictionary, dt: float, since: float, t: float) -> void:
	var a = r.crew[0]
	_scan(tw, r, dt)
	r.reel = fposmod(r.reel + dt * (9.0 if since < 0.5 else 2.5), TAU)
	a.crank = r.reel
	a._rest_t = 2.0
	a._fight = 0.0
	a.tick(dt, a.position, 0.0, PI / 2.0 - r.aim)
	var y: float = Field.DECK[r.look]
	var ph: float = t * 1.1 + tw.position.x
	var dive: float = sin(clampf(since / 0.5, 0.0, 1.0) * PI)
	var d := Vector2.from_angle(r.aim) * (0.34 + 0.45 * dive)
	var at := Vector3(d.x + sin(ph) * 0.26, y + Field.SKY + sin(ph * 1.7) * 0.10 - dive * 0.35, d.y * 0.6 - 0.12 + cos(ph * 0.8) * 0.12)
	var s: Node3D = r.parts.sail
	s.position = s.position.lerp(at, 1.0 - exp(-dt * 7.0)) if dt > 0.0 else at
	s.rotation = Vector3(-0.55 + dive * 0.5, sin(ph * 0.7) * 0.25, -cos(ph) * 0.24 - dive * 0.5 * signf(d.x))
	Towers.string(r.parts.line, Vector3(0.02, y + 0.62, 0.0) + Vector3(sin(a.yaw), 0, cos(a.yaw)) * 0.20, s.position)


## Cọn Nước: bánh xe quay đều, lúc phun thì quay vọt lên; người guồng nước quay tay theo, vòi quay về phía quái.
static func pump(tw, r: Dictionary, dt: float, fired: bool, since: float) -> void:
	var a = r.crew[0]
	_scan(tw, r, dt)
	if fired:
		r.aim = tw.angle
	var rush: float = maxf(0.0, 1.0 - since / 0.8)
	r.parts.wheel.rotation.z -= dt * (0.9 + (0.7 if r.foe != null else 0.0) + 5.0 * rush)
	r.reel = fposmod(r.reel + dt * (3.0 + 5.0 * rush), TAU)
	a.crank = r.reel
	a._rest_t = 2.0
	a._fight = 0.0
	a.tick(dt, a.position, 0.0, atan2(-a.position.x, Craft.WHEEL_Z - a.position.z) if r.foe == null else PI / 2.0 - r.aim)
	if r.parts.has("spout"):
		var s: Node3D = r.parts.spout
		s.rotation.y = lerp_angle(s.rotation.y, PI / 2.0 - r.aim, 1.0 - exp(-dt * (9.0 if since > 0.1 else 40.0)))
	if dt <= 0.0:
		return
	var f = tw.game.fx
	if f.rng.randf() < dt * (5.0 + 26.0 * rush):   # nước rơi từ ống múc
		var R: float = Craft.WHEEL_R[r.look]
		var up: float = f.rng.randf_range(-0.5, 1.6)
		var at: Vector3 = r.n.global_position + Vector3(cos(up) * R, Craft.AXLE[r.look] + sin(up) * R, Craft.WHEEL_Z + 0.16)
		f.droplet(at, Vector3(0.25, 0.1, 0.1))


## Gương Đồng: giá gương xoay theo con đang bị chiếu. Trả về các tia [điểm đầu, điểm cuối, độ nóng 0–1].
static func shine(tw, r: Dictionary, dt: float) -> Array:
	var g = tw.game
	var a = r.crew[0]
	_scan(tw, r, dt)
	var lit: Array = tw.beams.filter(func(q): return g.alive(q.e) and not q.e.under) if tw.frozen_t <= 0.0 and g.t - tw.shot_at < 0.5 else []
	if not lit.is_empty():
		r.aim = (lit[0].e.position - tw.position).angle()
	var face: float = PI / 2.0 - r.aim
	r.parts.turn.rotation.y = lerp_angle(r.parts.turn.rotation.y, face, 1.0 - exp(-dt * 8.0))
	a._fight = 0.0
	a.tick(dt, a.position, 0.0, face if r.foe != null else PI / 4.0)
	var out := []
	for i in lit.size():
		var disc: Node3D = r.parts.discs[i % r.parts.discs.size()]
		var e = lit[i].e
		var hot: float = clampf((tw.warmth(lit[i].t) - 1.0) / maxf(tw.stat("ramp") - 1.0, 0.1), 0.0, 1.0)
		var to: Vector3 = g.view.at(e.position, e.up())
		if i > 0:
			var d := to - disc.global_position
			disc.rotation.y = lerp_angle(disc.rotation.y, atan2(d.x, d.z), 1.0 - exp(-dt * 8.0))
		out.append([disc.global_position + disc.global_basis.z.normalized() * 0.06, to, hot])
	return out


## Bình bay ra từ tay thầy thuốc: lệch hình lúc đầu rồi nhập dần vào đường bay của luật chơi.
static func _from_hand(tw, a) -> void:
	var g = tw.game
	var hand: Vector3 = a.slot_at(Vector3(0, 0.12, 0))
	for i in range(g.projectiles.size() - 1, -1, -1):
		var p: Dictionary = g.projectiles[i]
		if (p.k == "jar" or p.k == "pot") and p.by == tw and not p.has("_pos"):
			p.lift = hand - (g.view.at(tw.position, p.h0) if p.k == "jar" else g.shell_at(p))
			return


## Phép bay ra từ đầu gậy chứ không từ giữa tháp: lệch hình lúc đầu rồi nhập dần vào đường bay của luật chơi.
static func _from_staff(tw, a) -> void:
	var g = tw.game
	var tip: Vector3 = a.slot_at(TIP)
	var col: Color = Towers._tone(tw.look())
	for i in 6:
		g.fx._add("glow", tip, g.fx._dir() * 0.7, 0.10, 0.28, col, 0.0, -0.3)
	for i in range(g.projectiles.size() - 1, -1, -1):
		var p: Dictionary = g.projectiles[i]
		if (p.k == "bolt" or p.k == "ice") and not p.has("_pos") and p.has("tgt") and p.p.distance_to(tw.position) < 30.0:
			p.lift = tip - g.view.at(tw.position, p.h0)
			return


## Máy bắn đá và thần công. Trả về giờ của lượt nạp (theo nhịp CYCLE).
static func gun(tw, r: Dictionary, dt: float, fired: bool, since: float) -> float:
	var g = tw.game
	var ready := _scan(tw, r, dt)
	if fired:
		r.aim = tw.angle
	var miss := angle_difference(r.yaw, r.aim)
	var top: float = TURN * (4.0 if since < 0.25 and since >= 0.0 else 1.0)   # vừa bắn mà nòng chưa tới hướng thì xoay gấp
	r.yaw += clampf(miss * (1.0 - exp(-dt * 7.0)), -top * dt, top * dt)
	var k: float = CYCLE / float(tw.pace())
	var s := since * k
	var is_gun: bool = r.parts.has("gun")
	var P: Dictionary = Towers.SPOT[is_gun]
	var L: Man = r.loader
	var M: Man = r.mate
	if fired:
		if not r.wind:
			M.a.swing(0, 0.0)
		r.wind = false
		r.ph = -1.0
		L.want = P.stand
		L.look = P.pile
	elif ready and not r.wind and dt > 0.0 and tw.cd <= WIND_GUN:
		M.a.swing(0, tw.cd)
		r.wind = true
	elif not ready and tw.cd <= 0.0:
		r.wind = false
	if dt > 0.0:
		for w in STEPS:
			if r.ph < STEPS[w] and s >= STEPS[w]:
				match w:
					"pick": L.a.act("pickup", 1.7 * k)
					"grab": L.a.carry = true
					"carry":
						L.want = P.serve
						L.look = P.mouth
					"place": L.a.act("place", 2.0 * k)
					"drop": L.a.carry = false
					"back":
						L.want = P.stand
						L.look = P.pile
		r.ph = s
	var winding: bool = not is_gun and s > 0.28 and s < 1.27
	M.a.crank = s * 9.0 if winding else -1.0
	for m in [L, M]:
		_step(m, r, dt)
	# hòn đá nằm trong hai tay từ lúc nhấc khỏi sọt tới lúc đặt vào gầu
	r.stone.visible = L.a.carry
	if L.a.carry:
		r.stone.position = r.n.global_transform.affine_inverse() * L.a.hands()
	return s


## Đi tới chỗ cần đứng trong lúc cả bệ xoay theo máy; đứng yên thì nhìn vào việc đang làm.
static func _step(m: Man, r: Dictionary, dt: float) -> void:
	m.off = m.off.move_toward(m.want, dt * 1.15)
	var p := m.off.rotated(r.yaw)
	var v := Vector2.ZERO if m.last == Vector2.INF or dt <= 0.0 else (p - m.last) / dt
	m.last = p
	var to := (m.look - m.off).rotated(r.yaw)
	var face := atan2(to.x, to.y)
	if v.length() > 0.45:
		face = atan2(v.x, v.y)
	m.a._fight = 0.0
	m.a.tick(dt, Vector3(p.x, m.a.position.y, p.y), v.length() if v.length() > 0.12 else 0.0, face)
