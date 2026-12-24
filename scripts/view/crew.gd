extends RefCounted
## Người vận hành trong tháp: pháp sư niệm phép trên đài sen, thợ nạp đá và thợ kéo tời của máy bắn đá, pháo thủ châm ngòi thần công.
## Chỉ là phần hình: đọc giờ hồi của tháp để lấy đà trước, không đổi lúc bắn hay sát thương.

const Actor = preload("res://scripts/view/actor.gd")
const Towers = preload("res://scripts/view/towers3d.gd")
const V = preload("res://scripts/view/view3d.gd")

## Chỗ đứng của lính nỏ trên sàn chòi, theo dạng tháp.
const BOW := [[Vector2(0, 0)], [Vector2(-0.2, 0.05), Vector2(0.2, -0.05)], [Vector2(-0.2, 0.06), Vector2(0.2, -0.06)],
	[Vector2(-0.25, 0.16), Vector2(0.25, 0.16), Vector2(0, -0.12)], [Vector2(0, 0)]]
## Lấy đà trước lúc tháp bắn bấy nhiêu giây.
const WIND_MAGE := 0.45
const WIND_GUN := 0.38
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
				if e.dead or e.d < 0.0 or (tw.kind == "artillery" and e.flying):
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


## Phép bay ra từ đầu gậy chứ không từ giữa tháp: lệch hình lúc đầu rồi nhập dần vào đường bay của luật chơi.
static func _from_staff(tw, a) -> void:
	var g = tw.game
	var tip: Vector3 = a.slot_at(TIP)
	var col: Color = Towers._tone(tw.look())
	for i in 6:
		g.fx._add("glow", tip, g.fx._dir() * 0.7, 0.10, 0.28, col, 0.0, -0.3)
	for i in range(g.projectiles.size() - 1, -1, -1):
		var p: Dictionary = g.projectiles[i]
		if (p.k == "bolt" or p.k == "ice") and not p.has("node") and p.has("tgt") and p.p.distance_to(tw.position) < 30.0:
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
	var k: float = CYCLE / float(tw.stat("rate"))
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
