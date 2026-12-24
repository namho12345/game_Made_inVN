extends Node2D
## Quái (luật chơi): đi dọc đường, bị lính chặn thì đứng lại đánh. Hình 3D do view/stage.gd dựng.

const Data = preload("res://scripts/data.gd")
const Moves = preload("res://scripts/view/moves.gd")

const HEAL_CD := 4.0
const HEAL_RADIUS := 70.0
const ATTACK_SFX := {"goblin": "atk_stab", "shaman": "atk_stab", "orc": "atk_axe", "wolf": "atk_bite", "ogre": "atk_smash"}

var game
var path
var kind := ""
var def: Dictionary
## Bộ tiếng kêu dùng chung với loại quái nào.
var snd := ""
var hp := 1.0
var max_hp := 1.0
var spd := 40.0
var armor := 0.0
var mres := 0.0
var gold := 0
var life := 1
var r := 9.0
var flying := false
var boss := false
var atk: Array = [0, 0]
var col := Color.WHITE
var d := 0.0
var off := 0.0
var dead := false
var escaped := false
var blocker = null
var stopped := false
var atk_cd := 0.6
var heal_cd := HEAL_CD
var skill_cd := 5.0
var stomp_t := 0.0
# trạng thái xấu / tốt
var slow_t := 0.0
var slow_k := 0.0
var burn_t := 0.0
var burn_dps := 0.0
var stun_t := 0.0
var haste_t := 0.0
# bộ đếm để phần hình biết vừa đánh / vừa trúng đòn / vừa dùng chiêu
var atk_n := 0
var hit_n := 0
var skill_n := 0

## ---- Sổ ghi cho phần hình: luật chơi chỉ ghi, không bao giờ đọc lại.
## Mỗi đòn trúng: {cause, from, when, amt, heavy}. cause: "blade" · "arrow" · "blast" · "magic" · "ice" · "shock" · "burn" · "".
## from: chỗ đòn bay tới (Vector2.INF nếu không rõ). when: giờ ván chơi lúc đòn CHẠM trên hình. heavy: đòn nặng.
var hits: Array = []
## Đòn kết liễu (như trên, thêm frozen: đang đông cứng).
var end := {}
## Kiểu đánh vừa chọn (xem moves.gd) và số giây từ lúc vung tới lúc chạm.
var atk_move := 0
var atk_lag := 0.0


func setup(g, k: String, hp_mul: float, path_idx := 0) -> void:
	game = g
	kind = k
	path = g.paths[path_idx]
	def = Data.ENEMIES[k]
	snd = def.get("snd", k)
	max_hp = roundf(def.hp * hp_mul)
	hp = max_hp
	spd = def.spd * randf_range(0.94, 1.06)
	armor = def.armor
	mres = def.mres
	gold = def.gold
	life = def.life
	r = def.r
	flying = def.get("flying", false)
	boss = def.get("boss", false)
	atk = def.atk
	col = Color(def.col)
	d = -randf_range(0.0, 15.0)
	off = 0.0 if boss else randf_range(-21.0, 21.0)
	_place()


## Quãng đường còn lại tới thành.
func left() -> float:
	return path.total - d


## Tên ngoại hình (khoá trong Cast.CAST, Moves.MOVES hoặc Beast.KINDS).
func look() -> String:
	return def.get("look", kind)


## Độ cao điểm bị ngắm (mét).
func up() -> float:
	return 1.1 if flying else float(def.get("up", 0.45)) * 0.75


func is_stopped() -> bool:
	return stopped or stun_t > 0.0


func speed() -> float:
	if stun_t > 0.0:
		return 0.0
	return spd * (1.0 - slow_k if slow_t > 0.0 else 1.0) * (1.4 if haste_t > 0.0 else 1.0) * (0.5 if not flying and not def.get("wade", false) and game.in_flood(position) else 1.0)


## how: {cause, from, lag, heavy} cho phần hình, xem `hits`.
func hurt(amount: float, dtype: String, pierce := 0.0, how := {}) -> void:
	if dead:
		return
	var m := 1.0
	if dtype == "phys":
		if randf() < def.get("dodge", 0.0):
			skill_n += 1
			game.fx.text(position, "Né!", Color("#cfd2ff"), up() + 0.5)
			return
		m = 1.0 - armor * (1.0 - pierce)
	elif dtype == "magic":
		m = 1.0 - mres
	hp -= amount * m
	if dtype != "burn":
		hit_n += 1
		_log_hit(amount * m, how)
	elif hp <= 0.0:
		_log_hit(amount * m, {"cause": "burn"})
	if hp <= 0.0:
		dead = true
		game.on_enemy_killed(self)
		if def.has("burst"):
			game.imp_burst(self)


func _log_hit(amt: float, how: Dictionary) -> void:
	var q := {"cause": how.get("cause", ""), "from": how.get("from", Vector2.INF), "when": game.t + how.get("lag", 0.0), "amt": amt, "heavy": how.get("heavy", false)}
	if hp <= 0.0:
		end = q.merged({"frozen": how.get("cause") == "ice" or (slow_t > 0.0 and stun_t > 0.0)})
	if hits.size() >= 12:
		hits.pop_front()
	hits.append(q)


## Máu hiện trên thanh máu: đòn chưa chạm thì chưa tụt.
func hp_seen() -> float:
	var x := maxf(hp, 0.0)
	var now: float = maxf(game.t, game.stage.now)   # hết ván thì game.t đứng, chỉ giờ của hình còn chạy
	for q in hits:
		if q.when > now:
			x += q.amt
	return minf(x, max_hp)


func slow(k: float, sec: float) -> void:
	slow_k = k * (0.5 if boss else 1.0)
	slow_t = maxf(slow_t, sec)


func burn(dps: float, sec: float) -> void:
	if def.get("fireproof", false):
		return
	burn_dps = maxf(dps, burn_dps if burn_t > 0.0 else 0.0)
	burn_t = sec


func stun(sec: float) -> void:
	stun_t = maxf(stun_t, sec * (0.25 if boss else 1.0))


func update(dt: float) -> void:
	slow_t -= dt
	stun_t -= dt
	haste_t -= dt
	if burn_t > 0.0:
		burn_t -= dt
		hurt(burn_dps * dt, "burn")
		if dead:
			return
	if blocker != null and (not is_instance_valid(blocker) or blocker.dead or not blocker.holds(self)):
		blocker = null
	stopped = blocker != null and not flying and position.distance_to(blocker.position) < r + blocker.r + 8.0
	if stopped and stun_t <= 0.0:
		atk_cd -= dt
		if atk_cd <= 0.0:
			atk_cd = 1.1 if not def.get("big", false) else 1.7
			atk_n += 1
			atk_move = Moves.pick(look(), atk_move)
			atk_lag = Moves.lag(look(), atk_move)
			var fx = game.fx
			var sfx = game.sfx
			var cry: String = ATTACK_SFX.get(snd, "atk_stab")
			fx.after(atk_lag, func(): sfx.play(cry, 0.08, 0.1, -4.0))
			if snd == "goblin" or snd == "orc" or snd == "shaman":
				var ring: String = "shield_block" if randf() < 0.6 else "clash"
				fx.after(atk_lag, func(): sfx.play(ring, 0.06, 0.1, -4.0))
			blocker.hurt(randi_range(atk[0], atk[1]), self, {"cause": "blade", "from": position, "lag": atk_lag, "heavy": def.get("big", false)})
			if dead:
				return
	if not stopped:
		d += speed() * dt
		if snd == "ogre" and stun_t <= 0.0:
			stomp_t -= dt
			if stomp_t <= 0.0:
				stomp_t = 0.75
				game.sfx.play("stomp", 0.3, 0.05, -3.0)
				game.shake = maxf(game.shake, 1.2)
				game.fx.dust(position, 5)
	if def.has("regen"):
		hp = minf(max_hp, hp + float(def.regen) * dt)
	if def.has("heal"):
		_try_heal(dt)
	if d > 40.0 and stun_t <= 0.0 and (def.has("summon") or def.has("stomp")):
		skill_cd -= dt
		if skill_cd <= 0.0:
			_skill()
	_place()
	if d >= path.total:
		dead = true
		escaped = true
		game.on_enemy_escaped(self)


## Pháp sư quái: định kỳ hồi máu cho đồng bọn bị thương ở gần.
func _try_heal(dt: float) -> void:
	heal_cd -= dt
	if heal_cd > 0.0:
		return
	var healed := false
	for e in game.enemies:
		if e.dead or e == self or e.hp >= e.max_hp:
			continue
		if e.position.distance_to(position) <= HEAL_RADIUS:
			e.hp = minf(e.max_hp, e.hp + def.heal)
			game.fx.text(e.position, "+", Color("#8dff8d"), e.up() + 0.4)
			healed = true
	heal_cd = HEAL_CD if healed else 0.5
	if healed:
		skill_n += 1
		game.fx.ring(position, HEAL_RADIUS, Color("#8dff8d"), 0.5)
		game.sfx.play("heal", 0.3)


## Chiêu riêng: gọi thêm quân, tru lên, giậm đất.
func _skill() -> void:
	skill_n += 1
	if def.has("summon"):
		var s: Array = def.summon
		skill_cd = s[2]
		for i in s[1]:
			game.summon(self, s[0], d - 14.0 - i * 13.0)
		game.sfx.play("summon", 0.3)
	if def.get("howl", false):
		game.sfx.play("howl", 1.0, 0.03)
		game.fx.ring(position, 170.0, Color("#ff6a5a"), 0.8)
		for e in game.enemies:
			if not e.dead and e != self and e.position.distance_to(position) < 170.0:
				e.haste_t = 4.0
	if def.has("stomp"):
		skill_cd = def.stomp
		var g = game
		var at := position
		var lag := Moves._lag(Moves.STOMP) if Moves.MOVES.has(look()) else Moves.BITE
		g.fx.after(lag, func():
			g.sfx.play("meteor_boom", 0.3, 0.05, -5.0)
			g.fx.ring(at, 85.0, Color("#ffcf8a"), 0.5)
			g.fx.dust(at, 22, 60.0)
			g.shake = maxf(g.shake, 6.0))
		for u in game.units:
			if not u.dead and u.position.distance_to(position) < 85.0:
				u.stun_t = 1.6
				u.hurt(15.0, null, {"cause": "blast", "from": position, "lag": lag, "heavy": true})


func _place() -> void:
	var dir: Vector2 = path.dir_at(d)
	# dàn hàng ngang trên đường, tới gần cổng thì dồn lại cho lọt cửa
	position = path.pos_at(d) + Vector2(-dir.y, dir.x) * off * clampf((left() - 90.0) / 90.0, 0.45, 1.0)
