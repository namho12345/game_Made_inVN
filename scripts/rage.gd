extends RefCounted
## Trùm còn nửa máu (mức Khó: ba phần tư) thì nổi giận: đứng gầm một lúc rồi có thêm một kiểu đánh riêng (khoá "rage" trong data.gd).
## Chiêu nguy hiểm nào cũng báo trước bằng vòng trên đất trong `warn` giây, đủ để kéo tướng hoặc dời lính ra ngoài.
##   rocks   Chúa Quỷ Núi ném đá tảng vào chỗ đông quân
##   charge  Sói Tinh lao dọc đường, không ai chặn được
##   raise   Vua Xương dựng dậy quái vừa gục gần mình
##   venom   Thuồng Luồng phun vũng độc, đứng trong vũng thì mất máu dần
##   melt    Hoả Thần nứt vỏ: giáp giảm, người nóng rát, nện đất làm trụ gần đó ngừng bắn
##   roots   Mộc Tinh cắm rễ xuống đất: rễ trói mấy trụ gần nhất, quất ngã quân đứng quanh

const Data = preload("res://scripts/data.gd")

## Còn từng này phần máu thì nổi giận.
const AT := 0.5
const AT_HARD := 0.75
## Đứng gầm bao lâu lúc đổi giai đoạn.
const ROAR := 1.3
const CHARGE_SPD := 430.0
## Vũng độc, hơi nóng: mỗi nhịp trừ máu một lần.
const TICK := 0.5

var e
var q: Dictionary
var on := false
var cd := 0.0
## Đang lấy đà: số giây còn lại, 0 là không.
var wind := 0.0
var run := 0.0
var _bumped: Array = []
var _tick := 0.0
## Bộ đếm để phần hình biết vừa ra chiêu.
var n := 0


func _init(enemy) -> void:
	e = enemy
	q = enemy.def.rage


## Gọi sau mỗi đòn trúng.
func check() -> void:
	if on or e.hp > e.max_hp * (AT_HARD if e.game.mode == "hard" else AT):
		return
	on = true
	cd = ROAR + 1.0
	e.root_t = ROAR
	e.armor = q.get("armor", e.armor)
	n += 1
	var g = e.game
	g.sfx.play("howl" if e.snd == "wolf" else "roar", 0.3, 0.0, 2.0)
	g.fx.ring(e.position, 150.0, color(), 0.9)
	g.fx.ring(e.position, 90.0, color(), 0.6)
	g.fx.burst(e.position, color(), 26, 150.0, e.up())
	g.fx.dust(e.position, 16, 50.0)
	g.shake = maxf(g.shake, 9.0)


func color() -> Color:
	return Color(q.col)


func update(dt: float) -> void:
	if not on:
		return
	if run > 0.0:
		_charge(dt)
		return
	_auras(dt)
	if e.stun_t > 0.0:
		return
	if wind > 0.0:
		e.root_t = maxf(e.root_t, wind)
		wind -= dt
		if wind <= 0.0:
			_strike()
		return
	if not q.has("every"):
		return
	cd -= dt
	if cd <= 0.0 and e.d > 40.0:
		cd = q.every if _begin() else 1.5


## Bắt đầu một chiêu. false: chưa có ai để đánh, thử lại sau.
func _begin() -> bool:
	var g = e.game
	match q.k:
		"rocks", "venom":
			var at := _marks(q.n)
			if at.is_empty():
				return false
			for i in at.size():
				g.projectiles.append({"k": "rock" if q.k == "rocks" else "venom", "s": e.position, "to": at[i], "t": -q.warn - i * 0.35, "T": 0.8, "arc": 3.2, "R": q.r, "q": q})
			e.root_t = q.warn
		"charge":
			if e.left() < q.len + 90.0:
				return false
			wind = q.warn
			e.root_t = q.warn
			g.sfx.play("howl", 0.3, 0.1, -4.0)
		"melt", "roots":
			wind = q.warn
			e.root_t = q.warn
			g.sfx.play("summon", 0.3)
		_:
			return false
	n += 1
	return true


## Tối đa `most` chỗ có quân đứng trong tầm ném, mỗi chỗ cách nhau một vòng.
func _marks(most: int) -> Array:
	var out := []
	var near: Array = e.game.units.filter(func(u): return not u.dead and u.position.distance_to(e.position) < 230.0)
	near.sort_custom(func(a, b): return a.position.distance_to(e.position) < b.position.distance_to(e.position))
	for u in near:
		if out.size() < most and out.all(func(p): return p.distance_to(u.position) > q.r):
			out.append(u.position)
	return out


## Hết thời gian lấy đà.
func _strike() -> void:
	var g = e.game
	if q.k == "charge":
		run = q.len / CHARGE_SPD
		_bumped.clear()
		if e.blocker != null and is_instance_valid(e.blocker):
			e.blocker.release()
		e.blocker = null
		g.sfx.play("roar", 0.2, 0.1, -2.0)
		return
	hit_units(g, e.position, q.r, q.dmg, q.stun)
	if q.k == "roots":
		_roots()
		return
	for tw in g.towers:
		if tw.position.distance_to(e.position) <= q.r:
			tw.freeze(q.jam, "ash")
	g.fx.explosion(e.position, q.r * 0.7, true)
	g.fx.ring(e.position, q.r, color(), 0.6)
	g.sfx.play("meteor_boom", 0.0, 0.05)
	g.shake = maxf(g.shake, 10.0)


## Rễ mọc lên quanh mình và dưới chân mấy trụ gần nhất chưa bị trói.
func _roots() -> void:
	var g = e.game
	for tw in gripped():
		tw.freeze(q.jam, "root")
		g.fx.streak(e.position, tw.position, color())
		g.fx.ring(tw.position, 46.0, color(), 0.6)
		g.fx.dust(tw.position, 10, 30.0)
	g.fx.ring(e.position, q.r, color(), 0.6)
	g.fx.dust(e.position, 24, q.r * 0.7)
	g.sfx.play("stomp", 0.0, 0.05, 2.0)
	g.shake = maxf(g.shake, 8.0)


## Mấy trụ sắp bị trói.
func gripped() -> Array:
	var near: Array = e.game.towers.filter(func(tw): return tw.can_freeze() and tw.position.distance_to(e.position) <= q.reach)
	near.sort_custom(func(a, b): return a.position.distance_squared_to(e.position) < b.position.distance_squared_to(e.position))
	return near.slice(0, q.n)


func _charge(dt: float) -> void:
	run -= dt
	var g = e.game
	e.d += CHARGE_SPD * dt
	e._place()
	g.fx.dust(e.position, 2, 14.0)
	for u in g.units:
		if not u.dead and not _bumped.has(u) and u.position.distance_to(e.position) < e.r + u.r + 8.0:
			_bumped.append(u)
			u.stun_t = q.stun
			u.hurt(q.dmg, null, {"cause": "blast", "from": e.position, "heavy": true})
			g.sfx.play("clash_heavy", 0.05, 0.1)
			g.shake = maxf(g.shake, 5.0)


func _auras(dt: float) -> void:
	if not q.has("heat"):
		return
	_tick -= dt
	if _tick > 0.0:
		return
	_tick = TICK
	for u in e.game.units:
		if not u.dead and u.position.distance_to(e.position) <= q.heat[0]:
			u.hurt(q.heat[1] * TICK)


## Các vòng báo trước đang phải vẽ trên đất: [[tâm, bán kính], ...].
func warnings() -> Array:
	if wind <= 0.0:
		return []
	if q.k == "melt":
		return [[e.position, q.r]]
	if q.k == "roots":
		return [[e.position, q.r]] + gripped().map(func(tw): return [tw.position, 40.0])
	var out := []
	for i in 6:
		out.append([e.path.pos_at(e.d + q.len * (i + 1) / 6.0), e.r])
	return out


## Vòng luôn đi theo trùm: tầm dựng xác hoặc tầm nóng rát. 0 là không có.
func aura() -> float:
	return 0.0 if not on else float(q.r if q.k == "raise" else (q.heat[0] if q.has("heat") else 0.0))


# ---------------------------------------------------------------- phần dùng chung trong ván

static func hit_units(g, at: Vector2, R: float, dmg: float, stun: float) -> void:
	for u in g.units:
		if not u.dead and u.position.distance_to(at) <= R:
			u.stun_t = maxf(u.stun_t, stun)
			u.hurt(dmg, null, {"cause": "blast", "from": at, "heavy": true})


## Đá tảng hoặc bọc độc rơi xuống đất.
static func land(g, p: Dictionary) -> void:
	if p.k == "rock":
		hit_units(g, p.to, p.R, p.q.dmg, p.q.stun)
		g.fx.explosion(p.to, p.R, false)
		g.sfx.play("boom", 0.05)
		g.shake = maxf(g.shake, 5.0)
	else:
		g.pools.append({"p": p.to, "R": p.R, "life": p.q.last, "dps": p.q.dmg, "tick": 0.0})
		g.fx.burst(p.to, Color(p.q.col), 18, 90.0, 0.2)
		g.sfx.play("poof", 0.05, 0.1)


static func update_pools(g, dt: float) -> void:
	for w in g.pools:
		w.life -= dt
		w.tick -= dt
		if w.tick <= 0.0:
			w.tick += TICK
			for u in g.units:
				if not u.dead and u.position.distance_to(w.p) <= w.R:
					u.hurt(w.dps * TICK)
	g.pools = g.pools.filter(func(w): return w.life > 0.0)


## Con `dead` vừa gục: gần Vua Xương đang nổi giận thì thành Lính Xương đứng dậy. Mỗi con chỉ dậy một lần.
static func raise(g, dead) -> void:
	if dead.boss or dead.flying or dead.raised or dead.def.has("split"):
		return
	for b in g.enemies:
		if b.rage != null and b.rage.on and not b.dead and b.rage.q.k == "raise" and b.position.distance_to(dead.position) <= b.rage.q.r:
			g._summoned.append({"kind": b.rage.q.kind, "d": maxf(5.0, dead.d - 4.0), "path": g.paths.find(dead.path), "off": dead.off, "raised": true})
			g.fx.ring(dead.position, 26.0, b.rage.color(), 0.6)
			g.sfx.play("summon", 0.4, 0.05, -4.0)
			return
