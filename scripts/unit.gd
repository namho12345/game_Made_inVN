extends Node2D
## Lính doanh trại, tướng và dân quân tiếp viện – dùng chung luật chặn đường. Hình 3D do view/stage.gd dựng.
## Chỉ số và chiêu của từng tướng ở heroes.gd.
## kind: "soldier" | "hero" | "reinf"

const Lang = preload("res://scripts/lang.gd")
const Data = preload("res://scripts/data.gd")
const Heroes = preload("res://scripts/heroes.gd")
const Moves = preload("res://scripts/view/moves.gd")

## Tướng hết máu thì ngất tại chỗ, từng này giây sau mới tỉnh.
const HERO_DOWN := 20.0
## Tướng chỉ hồi máu khi đã yên thân từng này giây.
const HERO_REST := 4.0
const HERO_REGEN := 6.0
## Mấy giây một lần ngó lại xem có con nào đáng chặn hơn không.
const LOOK := 0.2
## Đánh xong đứng thủ thêm chừng này giây rồi mới quay về, khỏi chạy tới chạy lui.
const STAY := 0.6
## Người cùng phe đứng cách nhau ít nhất chừng này khi đánh.
const ELBOW := 13.0

var game
var kind := "soldier"
var tower = null
var idx := 0
var home := Vector2.ZERO
var hp := 50.0
var max_hp := 50.0
var dmg: Array = [2, 4]
var armor := 0.0
var spd := 80.0
var reach_range := 65.0
var r := 8.0
var atk_cd := 0.0
var target = null
## Quái đang vây tướng ngoài con đang bị đánh.
var mob: Array = []
var dead := false
var respawn := 0.0
var life := 0.0
## Hết giờ tiếp viện (rút lui) chứ không phải bị hạ.
var expired := false
var stun_t := 0.0
## Bộ đếm để phần hình biết vừa đánh / vừa trúng đòn.
var atk_n := 0
var hit_n := 0
## Số giây từ lần trúng đòn gần nhất.
var calm := 0.0
var moving := false
var level := 1
# ---- riêng cho tướng
var hid := ""
var hdef: Dictionary
## Bậc của ba kỹ năng (0 = chưa học), nâng ở ngoài trận.
var ranks := [1, 0, 0]
var skill_cd := 0.0
## Bộ đếm để phần hình biết vừa ra chiêu.
var skill_n := 0
var rate := 1.0
## > 0: đánh xa.
var range_a := 0.0
var hold := 1
var crit := 0.0
var crit_x := 2.0
var dodge := 0.0
var _heal_t := 0.0
## Khiên Mây của trại lính: còn mấy giây, bớt bao nhiêu phần sát thương.
var guard_t := 0.0
var guard_k := 0.0
## Con quái người chơi chỉ định: đuổi theo và đánh nó trước, tới khi nó gục hoặc có lệnh khác.
var focus = null
## Các điểm còn phải đi qua để tới `home`, vì tướng chỉ đi trên đường.
var _route: Array = []
var _plan_t := 0.0
## Chiêu đã sẵn sàng mà còn chờ quái tụ lại được mấy giây.
var _itch := 0.0
var _think_t := 0.0
var _look_t := 0.0
var _stay_t := 0.0
## Quái còn phải lướt qua trong chiêu Lướt Bóng.
var _dash: Array = []
var _dash_t := 0.0


## ---- Sổ ghi cho phần hình: luật chơi chỉ ghi, không bao giờ đọc lại.
## Mỗi đòn trúng: {cause, from, when, amt, heavy}. cause: "blade" · "arrow" · "blast" · "magic" · "ice" · "shock" · "burn" · "".
## from: chỗ đòn bay tới (Vector2.INF nếu không rõ). when: giờ ván chơi lúc đòn CHẠM trên hình. heavy: đòn nặng.
var hits: Array = []
var _hit_end := 0.0   # lúc đòn cuối cùng trong sổ chạm tới nơi
## Đòn kết liễu (như trên, thêm frozen: đang đông cứng).
var end := {}
## Kiểu đánh vừa chọn (xem moves.gd) và số giây từ lúc vung tới lúc chạm.
var atk_move := 0
var atk_lag := 0.0


func setup_soldier(g, tw, i: int) -> void:
	game = g
	kind = "soldier"
	tower = tw
	idx = i
	position = tw.position + Vector2(0, 6)
	apply_level()
	hp = max_hp
	update_home()


func setup_hero(g, id: String, p: Vector2) -> void:
	game = g
	kind = "hero"
	hid = id
	hdef = Heroes.HEROES[id]
	ranks = g.save.ranks_of(id)
	level = Heroes.level(ranks)
	position = p
	home = p
	r = 12.0
	spd = hdef.spd
	reach_range = hdef.reach
	_apply_hero_stats()
	hp = max_hp


func setup_reinf(g, p: Vector2) -> void:
	game = g
	kind = "reinf"
	position = p + Vector2(0, -6)
	home = p
	max_hp = 45.0
	hp = max_hp
	dmg = [2, 5]
	armor = 0.1
	spd = 75.0
	reach_range = 60.0
	life = 15.0


## Dân quân đã nâng nhánh Dày Dạn.
func toughen(k: float, sec: float) -> void:
	max_hp *= k
	hp = max_hp
	dmg = dmg.map(func(x): return roundi(x * k))
	life = sec


## Đang ngất thì tỉnh lại ngay tại chỗ với chừng này phần máu.
func rouse(part: float) -> void:
	dead = false
	respawn = 0.0
	hp = max_hp * part
	calm = 0.0
	game.fx.burst(position, Color("#ffe07a"), 14, 100.0, 0.5)
	game.sfx.play("hero_respawn" if kind == "hero" else "respawn", 0.2, 0.0)


func apply_level() -> void:
	max_hp = tower.stat("hp")
	dmg = tower.stat("dmg")
	armor = tower.stat("armor")
	if not dead:
		hp = max_hp


## Bậc hiện tại của chiêu `id`, và giá trị ứng với bậc đó (0 nếu chưa học).
func rank(id: String) -> int:
	if hid == "":
		return 0
	for i in 3:
		if hdef.skills[i].id == id:
			return ranks[i]
	return 0


func val(id: String, key := "val") -> float:
	return 0.0 if hid == "" else Heroes.value(hid, ranks, id, key)


func _apply_hero_stats() -> void:
	var q := Heroes.stats(hid, ranks)
	max_hp = q.hp
	dmg = q.dmg
	armor = q.armor
	rate = q.rate
	range_a = q.range
	hold = hdef.hold + int(val("wall", "hold"))
	crit = (val("eagle") + val("crit")) / 100.0
	crit_x = 2.5 if hid == "hac" else 2.0
	dodge = val("evade") / 100.0


# ---------------------------------------------------------------- chiêu của tướng

func can_cast() -> bool:
	return kind == "hero" and not dead and skill_cd <= 0.0 and stun_t <= 0.0


## Tên ngoại hình (khoá trong Cast.CAST và Moves.MOVES).
func look() -> String:
	return "soldier_%d" % tower.look() if kind == "soldier" else (hdef.look if kind == "hero" else kind)


## Tên lưới để vẽ: tướng cấp cao mặc giáp khác, còn lại như look().
func suit() -> String:
	return Heroes.suit(hid, ranks) if kind == "hero" else look()


## Bắt đầu một nhát đánh: đếm, chọn kiểu, tính giây tới lúc chạm. snap: chạm ngay (lướt chém).
func _swing(snap := false) -> void:
	atk_n += 1
	atk_move = Moves.pick(look(), atk_move, kind == "hero" and atk_n % 4 == 0)
	atk_lag = 0.0 if snap else Moves.lag(look(), atk_move)


## Mọi đòn của người này đi qua đây để tính công hạ quái.
func strike(e, amount: float, dtype: String, pierce := 0.0, how := {}) -> void:
	if not game.alive(e):
		return
	e.hurt(amount * _luck(), dtype, pierce, how.merged({"by": self}))


## Lộc tướng khỏe (luck.gd) nhân sức đánh của tướng lên mấy lần.
func _luck() -> float:
	return 1.0 + game.lot("hero") if kind == "hero" else 1.0


## Sát thương một đòn thường, đã tính chí mạng.
func _roll(at: Vector2) -> float:
	var x: float = randi_range(dmg[0], dmg[1]) * (1.0 + game.might_at(position))
	if crit > 0.0 and randf() < crit:
		x *= crit_x
		game.fx.text(at, Lang.t("Chí mạng!"), Color("#ffb35a"), 1.3)
	return x


## Quái còn sống trong bán kính R quanh p; air: tính cả quái bay.
func _around(p: Vector2, R: float, air := false) -> Array:
	var r2 := R * R
	var out := []
	for e in game.enemies:
		if not e.dead and not e.under and e.d > 0.0 and (air or not e.flying) and e.position.distance_squared_to(p) <= r2:
			out.append(e)
	return out


## Ra chiêu chủ động. p chỉ dùng cho chiêu phải chọn chỗ.
func cast(p: Vector2) -> bool:
	if not can_cast():
		return false
	var s: Dictionary = hdef.skills[0]
	var fx = game.fx
	var g = game
	var at := position
	var lag := Moves.skill_lag(look())
	var how := {"cause": "blade", "from": position, "lag": lag, "heavy": true}
	match s.id:
		"whirl":
			fx.after(lag, func():
				g.fx.ring(at, s.r, Color("#9ff5ee"), 0.45)
				g.fx.dust(at, 14, 40.0)
				g.sfx.play("clash_heavy", 0.0, 0.04))
			for e in _around(position, s.r):
				strike(e, val("whirl"), "phys", 0.3, how)
		"rain":
			for i in 20:
				var to := p + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * float(s.aim)
				game.projectiles.append({"k": "rain", "to": to, "t": -i * 0.07, "T": 0.45, "dmg": val("rain"), "R": 26.0, "dtype": "phys", "by": self, "pierce": val("pierce") / 100.0})
			fx.ring(p, s.aim, Color("#b9c4ff"), 0.7)
		"quake":
			how.cause = "blast"
			fx.after(lag, func():
				g.fx.ring(at, s.r, Color("#ffcf8a"), 0.5)
				g.fx.explosion(at, float(s.r) * 0.55, false)
				g.sfx.play("boom", 0.0)
				g.shake = maxf(g.shake, 6.0))
			for e in _around(position, s.r):
				strike(e, val("quake"), "phys", 0.3, how)
				if not e.dead:
					e.stun(val("quake", "stun"))
		"frost":
			fx.ring(p, s.aim, Color("#cfefff"), 0.7)
			fx.burst(p, Color("#dff6ff"), 26, 120.0, 0.5)
			for e in _around(p, s.aim, true):
				strike(e, val("frost"), "magic", 0.0, {"cause": "ice", "from": p, "heavy": true})
				if not e.dead:
					e.stun(val("frost", "stun"))
					e.slow(0.5, val("frost", "stun") + 2.5)
					fx.burst(e.position, Color("#bfeaff"), 5, 60.0, e.up())
			game.sfx.play("ice", 0.0)
		"dash":
			var list := _around(position, s.r)
			if list.is_empty():
				fx.text(position, Lang.t("Không có quái ở gần"), Color("#ff9a8a"), 1.4)
				game.sfx.play("denied", 0.15, 0.0)
				return false
			list.sort_custom(func(a, b): return a.position.distance_to(position) < b.position.distance_to(position))
			_dash = list.slice(0, int(val("dash", "hits")))
			_dash_t = 0.0
			release()
	skill_cd = s.cd
	skill_n += 1
	moving = moving and _dash.is_empty()
	game.sfx.play("hero_slash", 0.0, 0.08)
	game.say(hdef.voice + "_skill", self)
	return true


## Lướt tới từng con quái đã nhắm, mỗi 0,11 giây một con.
func _step_dash(dt: float) -> void:
	_dash_t -= dt
	if _dash_t > 0.0:
		return
	_dash_t = 0.11
	var e = _dash.pop_front()
	if not game.alive(e):
		return
	var from := position
	position = e.position + (e.position - position).normalized() * 9.0
	game.fx.streak(from, position, Color("#ff8a7a"))
	_swing(true)
	strike(e, val("dash"), "true", 0.0, {"cause": "blade", "from": from, "heavy": true})
	game.sfx.play("clash_heavy", 0.0, 0.1, -3.0)
	calm = 0.0


## Chiêu tự chạy: hồi máu cho đồng đội, hồi máu giữa trận.
func _passives(dt: float) -> void:
	if rank("wall") > 0 and calm <= HERO_REST:
		hp = minf(max_hp, hp + val("wall") * dt)
	if rank("spring") > 0:
		_heal_t -= dt
		if _heal_t <= 0.0:
			var any := false
			const SPRING_R2 := 115.0 * 115.0
			for u in game.units:
				if not u.dead and u.hp < u.max_hp and u.position.distance_squared_to(position) < SPRING_R2:
					u.hp = minf(u.max_hp, u.hp + val("spring"))
					game.fx.text(u.position, "+%d" % val("spring"), Color("#8dff8d"), 1.2)
					any = true
			_heal_t = 3.0 if any else 0.5
			if any:
				game.fx.ring(position, 115.0, Color("#8dffc0"), 0.6)
				game.sfx.play("heal", 0.3, 0.05, -4.0)


## Bắn một phát vào quái e (tướng đánh xa).
func _shoot(e) -> void:
	_swing()
	var magic: bool = hdef.dtype == "magic"
	game.sfx.play("mage_cast" if magic else "arrow", 0.06, 0.12, -4.0)
	game.projectiles.append({"k": "bolt" if magic else "arrow", "p": position, "lp": e.position, "h0": 0.62, "h1": e.up(), "tgt": e,
		"spd": 380.0 if magic else 560.0, "dmg": _roll(e.position) * _luck(), "dtype": hdef.dtype, "gone": 0.0, "k01": 0.0,
		"pierce": val("pierce") / 100.0, "by": self, "jump": int(val("arc")), "keep": val("arc", "keep") / 100.0})


## Mục tiêu của tướng đánh xa: con đang áp sát mình trước, rồi tới con gần thành nhất.
func _aim():
	var r2 := range_a * range_a
	if game.alive(focus) and not focus.under and focus.position.distance_squared_to(position) <= r2:
		return focus
	var best = null
	for e in game.enemies:
		if e.dead or e.under or e.d < 0.0 or e.position.distance_squared_to(position) > r2:
			continue
		if e.blocker == self:
			return e
		if best == null or e.left() < best.left():
			best = e
	return best


## Tiếng đòn đánh: quái cầm vũ khí thì phần lớn là kim loại chạm nhau, sói/dơi thì trúng thịt.
func _hit_sound(e, lag: float) -> void:
	var g = game
	var cry := ["hit_flesh", 0.06, 0.12, -5.0]
	if e.snd == "wolf" or e.snd == "bat":
		pass
	elif kind == "hero":
		cry = ["clash_heavy", 0.06, 0.06, -2.0]
	elif randf() < 0.15:
		cry = ["scrape", 0.2, 0.08, -4.0]
	elif randf() < 0.75:
		cry = ["clash", 0.045, 0.1, -3.0]
	g.fx.after(lag, func(): g.sfx.play(cry[0], cry[1], cry[2], cry[3]))


func update_home() -> void:
	# trại khác đã cắm cờ sát bên thì đứng xoay lệch đi, vòng ngoài hơn, để không ai đứng chồng lên ai
	var near := 0
	for q in game.towers:
		if q != tower and q.kind == "barracks" and q.rally.distance_to(tower.rally) < 24.0:
			near += 1
	home = tower.rally + Data.SOLDIER_OFF[idx].rotated(near * PI / 3.0) * (1.0 + near / 2 * 0.8)
	_stay_t = 0.0


func order_move(p: Vector2) -> void:
	focus = null
	_head(p)


## Lên đường tới chỗ đứng được gần p nhất.
func _head(p: Vector2) -> void:
	home = game.road.snap(p)
	_route = game.road.route(position, home)
	moving = true
	release()


## Người chơi chỉ định con quái phải đánh trước. false: tướng này không đánh tới được.
func order_focus(e) -> bool:
	if e.flying and range_a <= 0.0:
		game.fx.text(e.position, Lang.t("Không với tới quái bay"), Color("#ff9a8a"), e.up() + 0.4)
		game.sfx.play("denied", 0.15, 0.0)
		return false
	focus = e
	_plan_t = 0.0
	game.fx.ring(e.position, e.r + 14.0, Color("#ff6a4a"), 0.5)
	game.say(hdef.voice + "_move", self)
	return true


## Đuổi theo con được chỉ định cho tới lúc đánh tới nơi.
func _chase(dt: float) -> void:
	if not game.alive(focus):
		focus = null
		moving = false
		home = game.road.snap(position)
		return
	if focus.under:
		return
	var gap: float = position.distance_to(focus.position)
	if gap <= (range_a * 0.92 if range_a > 0.0 else focus.r + r + 30.0):
		if moving:
			moving = false
			_route.clear()
		if range_a <= 0.0:
			home = game.road.snap(focus.position)
			if target != focus:
				release()
				target = focus
		elif home.distance_to(position) > 1.0:
			home = game.road.snap(position)
		return
	_plan_t -= dt
	if _plan_t <= 0.0 or not moving:
		_plan_t = 0.35
		var lead: float = 0.0 if focus.is_stopped() else minf(gap / spd * focus.speed() * 0.5, 120.0)
		_head(focus.path.pos_at(minf(focus.d + lead, focus.path.total)))


## Đi tiếp theo _route. true: tới nơi.
func _walk(dt: float) -> bool:
	while not _route.is_empty():
		var gap := position.distance_to(_route[0])
		if gap < 9.0 and _route.size() > 1:   # gần tới là hướng sang điểm kế, cho khỏi gãy khúc
			_route.pop_front()
			continue
		if not move_to(_route[0], dt):
			return false
		_route.pop_front()
		dt = maxf(0.0, dt - gap / spd)
	return move_to(home, dt)


## Hết quái thì về chỗ đứng; tướng bị kéo đi xa thì cũng phải về bằng đường.
func _return(dt: float) -> void:
	if kind != "hero" or position.distance_to(home) < 40.0:
		move_to(home, dt)
		return
	if _route.is_empty():
		_route = game.road.route(position, home)
	_walk(dt)


## Tự ra chiêu: đợi quái tụ đông, đợi lâu thì bớt kén dần; trùm, quái to, tinh nhuệ được tính bằng mấy con thường.
func _auto_cast(dt: float) -> void:
	if skill_cd > 0.0:
		_itch = 0.0
		return
	_think_t -= dt
	if _think_t > 0.0:
		return
	_think_t = 0.25
	var s: Dictionary = hdef.skills[0]
	var at := position
	var best := 0
	if s.aim <= 0.0:
		best = _worth(position, s.r, false)
	else:
		for e in game.enemies:
			if e.dead or e.under or e.d < 0.0 or e.position.distance_to(position) > range_a + 30.0:
				continue
			# mưa tên rơi hơn một giây, nên phải đón đầu
			var p: Vector2 = e.position if s.id != "rain" or e.is_stopped() else e.path.pos_at(e.d + e.speed())
			var n := _worth(p, s.aim, true)
			if n > best:
				best = n
				at = p
	if best > 0:
		_itch += 0.25
	if best >= (4 if _itch < 2.0 else (3 if _itch < 4.0 else 2)):
		cast(at)


## Quái quanh p đáng ra chiêu tới đâu.
func _worth(p: Vector2, R: float, air: bool) -> int:
	var n := 0
	for e in _around(p, R, air):
		n += 3 if e.boss else (2 if e.elite or e.def.get("big", false) else 1)
		n += int(e == focus) + int(e.left() < 140.0)
	return n


func release() -> void:
	if is_instance_valid(target) and target.blocker == self:
		target.blocker = null
	target = null
	for e in mob:
		if is_instance_valid(e) and e.blocker == self:
			e.blocker = null
	mob.clear()


## Con quái e có đang bị người này giữ chân không.
func holds(e) -> bool:
	return target == e or mob.has(e)


## Quái đi sát tướng thì dừng lại vây đánh, tới khi đủ `hold` con.
func _gather() -> void:
	for i in range(mob.size() - 1, -1, -1):
		var e = mob[i]
		if not game.alive(e) or e.under or e.blocker != self or position.distance_to(e.position) > e.r + r + 12.0:
			if is_instance_valid(e) and e.blocker == self:
				e.blocker = null
			mob.remove_at(i)
	for e in game.enemies:
		if mob.size() >= hold - (0 if range_a > 0.0 else 1):
			return
		if e != target and not e.dead and not e.under and not e.flying and e.blocker == null and position.distance_to(e.position) < e.r + r + 8.0:
			e.blocker = self
			mob.append(e)


## by: con quái gây ra đòn này (nếu có), để dội lại sát thương. how: xem `hits`.
func hurt(amount: float, by = null, how := {}) -> void:
	if dead or not _dash.is_empty():
		return
	if dodge > 0.0 and by != null and randf() < dodge:
		game.fx.text(position, Lang.t("Né!"), Color("#cfd2ff"), 1.3)
		return
	if by != null and kind == "hero" and rank("thorns") > 0:
		strike(by, val("thorns"), "true", 0.0, {"cause": "blade", "from": position, "lag": how.get("lag", 0.0)})
	if guard_t > 0.0:
		amount *= 1.0 - guard_k
	hp -= amount * (1.0 - armor)
	hit_n += 1
	_log_hit(amount * (1.0 - armor), how)
	calm = 0.0
	if hp <= 0.0:
		dead = true
		respawn = HERO_DOWN if kind == "hero" else 10.0
		release()
		moving = false
		focus = null
		_route.clear()
		var g = game
		var at := position
		var cry := "hero_die" if kind == "hero" else "soldier_die"
		g.fx.after(how.get("lag", 0.0), func():
			g.fx.burst(at, Color("#cfd6e0"), 8, 90.0, 0.4)
			g.sfx.play(cry, 0.5 if cry == "hero_die" else 0.15, 0.0 if cry == "hero_die" else 0.1, 0.0 if cry == "hero_die" else -2.0)
			if cry == "hero_die":
				g.fx.text(at, Lang.t("Ngất!"), Color("#ffb0a0"), 1.5))
		if kind == "hero":
			game.stats.faints += 1
			_dash.clear()
			if game.hero_sel == self:
				game.hero_sel = null


func _log_hit(amt: float, how: Dictionary) -> void:
	var q := {"cause": how.get("cause", ""), "from": how.get("from", Vector2.INF), "when": game.t + how.get("lag", 0.0), "amt": amt, "heavy": how.get("heavy", false)}
	if hp <= 0.0:
		end = q.merged({"frozen": false})
	if hits.size() >= 12:
		hits.pop_front()
	hits.append(q)
	_hit_end = maxf(_hit_end, q.when)


## Máu hiện trên thanh máu: đòn chưa chạm thì chưa tụt.
func hp_seen() -> float:
	var x := maxf(hp, 0.0)
	var now: float = maxf(game.t, game.stage.now)   # hết ván thì game.t đứng, chỉ giờ của hình còn chạy
	if _hit_end > now:
		for q in hits:
			if q.when > now:
				x += q.amt
	return minf(x, max_hp)


func move_to(p: Vector2, dt: float) -> bool:
	var to := p - position
	var dist := to.length()
	if dist < 1.0:
		return true
	var s := minf(dist, spd * dt)
	position += to / dist * s
	return s >= dist


## Con đáng đánh nhất quanh chỗ đứng. Con chưa ai chặn được chọn trước; free: chỉ xét những con đó.
func _pick(free := false):
	var best = null
	var bs := INF
	for e in game.enemies:
		if e.dead or e.flying or e.under or e.d < 0.0:
			continue
		var taken: bool = e.blocker != null and e.blocker != self
		if free and (taken or e.blocker == self):
			continue
		var far: float = e.position.distance_to(home)
		if far > reach_range:
			continue
		var sc: float = far * 0.4 + e.position.distance_to(position) * 0.6 + (150.0 if taken else 0.0)
		if sc < bs:
			bs = sc
			best = e
	return best


## Chỗ đón đầu con quái đang đi, thay vì chạy tới chỗ nó vừa đứng.
func _meet(e) -> Vector2:
	if e.stopped or e.is_stopped():
		return e.position
	var at: Vector2 = e.position
	for k in 2:
		var sec := minf(position.distance_to(at) / spd, 1.5)
		at = e.position + e.path.pos_at(minf(e.d + e.speed() * sec, e.path.total)) - e.path.pos_at(e.d)
	return at


## Tới gần con đang nhắm. Tướng ở xa thì đi theo đường, không băng qua ruộng.
func _close_in(e, reach: float, dt: float) -> void:
	var gap := position.distance_to(e.position)
	if gap < reach + 22.0:
		_route.clear()
		move_to(e.position + (position - e.position).normalized() * reach * 0.9, dt)
	elif kind != "hero":
		move_to(_meet(e), dt)
	else:
		_plan_t -= dt
		if _plan_t <= 0.0 or _route.is_empty():
			_plan_t = 0.3
			_route = game.road.route(position, game.road.snap(_meet(e)))
		while _route.size() > 1 and position.distance_to(_route[0]) < 9.0:
			_route.pop_front()
		if move_to(_route[0], dt):
			_route.pop_front()


## Đang đánh mà có người cùng phe đứng sát quá thì bước vòng quanh con quái cho thoáng.
func _give_room(e, dt: float) -> void:
	var side := 0.0
	for u in game.units:
		if u != self and not u.dead and u.position.distance_squared_to(position) < ELBOW * ELBOW:
			var turn: float = (u.position - e.position).angle_to(position - e.position)
			side += signf(turn) if absf(turn) > 0.02 else (1.0 if u.get_instance_id() < get_instance_id() else -1.0)
	if side != 0.0:
		var arm: Vector2 = position - e.position
		position = e.position + arm.rotated(signf(side) * minf(36.0 * dt / maxf(arm.length(), 6.0), 0.2))


func update(dt: float) -> void:
	stun_t -= dt
	guard_t -= dt
	calm += dt
	skill_cd = maxf(0.0, skill_cd - dt * (1.0 + game.lot("calm")))
	if dead:
		if kind == "reinf":
			return
		if kind == "soldier" and tower.frozen_t > 0.0:
			return   # trại đang đóng băng thì chưa có lính ra thay
		respawn -= dt
		if respawn <= 0.0:
			dead = false
			hp = max_hp
			if kind == "hero":
				game.fx.burst(position, Color("#ffe07a"), 14, 100.0, 0.5)
				game.sfx.play("hero_respawn", 0.5, 0.0)
				game.say(hdef.voice + "_respawn", self)
			else:
				position = tower.position + Vector2(0, 6)
				game.sfx.play("respawn", 0.2, 0.05, -6.0)
		return
	if kind == "reinf":
		life -= dt
		if life <= 0.0:
			dead = true
			expired = true
			release()
			game.fx.smoke(position, 1.0)
			game.sfx.play("poof", 0.2)
			return
	if kind == "hero":
		_passives(dt)
		if not _dash.is_empty():
			_step_dash(dt)
			return
	if stun_t > 0.0:
		return
	if kind == "hero":
		if focus != null:
			_chase(dt)
		if moving:
			if _walk(dt):
				moving = false
			return
		_auto_cast(dt)
		if not _dash.is_empty():
			return
	if range_a > 0.0:
		_gather()
		target = _aim()
		atk_cd -= dt * (1.0 + game.horn())
		if target != null and atk_cd <= 0.0:
			atk_cd = rate
			_shoot(target)
		if target == null:
			_return(dt)
		if calm > HERO_REST:
			hp = minf(max_hp, hp + HERO_REGEN * dt)
		return
	if target != null and (not game.alive(target) or target.under):
		target = null
	elif target != null and target.position.distance_to(home) > reach_range + 25.0:
		release()
	if kind == "hero":
		_gather()
	_look_t -= dt
	if _look_t <= 0.0:
		_look_t = LOOK
		# chỉ đang đánh phụ người khác: có con chưa ai chặn đi vào tầm thì bỏ sang chặn nó
		if target != null and target != focus and target.blocker != null and target.blocker != self:
			var loose = _pick(true)
			if loose != null:
				target = loose
				_route.clear()
	if target == null:
		target = _pick()
		if target != null:
			mob.erase(target)
			_route.clear()
	if target != null:
		_stay_t = STAY
		var e = target
		if e.blocker == null:
			e.blocker = self
		var reach: float = (e.r + r) * 0.8 + 2.0
		var dd := position.distance_to(e.position)
		if dd > reach:
			_close_in(e, reach, dt)
		else:
			_give_room(e, dt)
			atk_cd -= dt * (1.0 + game.horn())
			if atk_cd <= 0.0:
				atk_cd = rate
				_swing()
				var g = game
				var at := position
				var whoosh := "hero_slash" if kind == "hero" else "swing"
				g.fx.after(atk_lag - 0.08, func(): g.sfx.play(whoosh, 0.08, 0.1, -6.0))
				_hit_sound(e, atk_lag)
				var how := {"cause": "blade", "from": position, "lag": atk_lag, "heavy": kind == "hero" and atk_n % 4 == 0}
				var x := _roll(e.position)
				strike(e, x, "phys", 0.0, how)
				if rank("cleave") > 0 and atk_n % 4 == 0:
					g.fx.after(atk_lag, func(): g.fx.ring(at, 52.0, Color("#9ff5ee"), 0.3))
					for q in _around(position, 52.0):
						if q != e:
							strike(q, x * val("cleave") / 100.0, "phys", 0.0, how)
	else:
		_stay_t -= dt
		if _stay_t <= 0.0:
			_return(dt)
		if kind != "hero":
			hp = minf(max_hp, hp + 4.0 * dt)
		elif calm > HERO_REST:
			hp = minf(max_hp, hp + HERO_REGEN * dt)
