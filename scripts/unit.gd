extends Node2D
## Lính doanh trại, tướng Vân Phong và dân quân tiếp viện – dùng chung luật chặn đường. Hình 3D do view/stage.gd dựng.
## kind: "soldier" | "hero" | "reinf"

const Data = preload("res://scripts/data.gd")

## Kinh nghiệm cần để lên cấp tiếp theo (tướng tối đa cấp 5).
const HERO_XP := [0, 40, 110, 220, 380]
const HERO_MAX_LEVEL := 5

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
var dead := false
var respawn := 0.0
var life := 0.0
## Hết giờ tiếp viện (rút lui) chứ không phải bị hạ.
var expired := false
var stun_t := 0.0
## Bộ đếm để phần hình biết vừa đánh / vừa trúng đòn.
var atk_n := 0
var hit_n := 0
var moving := false
var level := 1
var xp := 0


func setup_soldier(g, tw, i: int) -> void:
	game = g
	kind = "soldier"
	tower = tw
	idx = i
	position = tw.position + Vector2(0, 6)
	apply_level()
	hp = max_hp
	update_home()


func setup_hero(g, p: Vector2) -> void:
	game = g
	kind = "hero"
	position = p
	home = p
	r = 12.0
	spd = 110.0
	reach_range = 75.0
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


func apply_level() -> void:
	max_hp = tower.stat("hp")
	dmg = tower.stat("dmg")
	armor = tower.stat("armor")
	if not dead:
		hp = max_hp


func _apply_hero_stats() -> void:
	max_hp = 240.0 + (level - 1) * 40.0
	dmg = [9 + (level - 1) * 3, 15 + (level - 1) * 4]
	armor = minf(0.3 + (level - 1) * 0.05, 0.5)


## Tướng nhận kinh nghiệm khi tự tay hạ quái.
func gain_xp(amount: int) -> void:
	if kind != "hero" or level >= HERO_MAX_LEVEL:
		return
	xp += amount
	while level < HERO_MAX_LEVEL and xp >= HERO_XP[level]:
		level += 1
		_apply_hero_stats()
		hp = max_hp
		game.fx.text(position, "LÊN CẤP %d!" % level, Color("#ffe07a"), 1.9)
		game.fx.burst(position, Color("#ffe07a"), 20, 120.0, 0.6)
		game.fx.ring(position, 46.0, Color("#ffe07a"), 0.6)
		game.sfx.play("levelup", 0.2, 0.0)
		game.say("hero_levelup", self)


func xp_progress() -> float:
	if level >= HERO_MAX_LEVEL:
		return 1.0
	var lo: int = HERO_XP[level - 1]
	var hi: int = HERO_XP[level]
	return float(xp - lo) / float(hi - lo)


## Tiếng đòn đánh: quái cầm vũ khí thì phần lớn là kim loại chạm nhau, sói/dơi thì trúng thịt.
func _hit_sound(e) -> void:
	var armed: bool = e.snd != "wolf" and e.snd != "bat"
	if not armed:
		game.sfx.play("hit_flesh", 0.06, 0.12, -5.0)
	elif kind == "hero":
		game.sfx.play("clash_heavy", 0.06, 0.06, -2.0)
	elif randf() < 0.15:
		game.sfx.play("scrape", 0.2, 0.08, -4.0)
	elif randf() < 0.75:
		game.sfx.play("clash", 0.045, 0.1, -3.0)
	else:
		game.sfx.play("hit_flesh", 0.06, 0.12, -5.0)


func update_home() -> void:
	home = tower.rally + Data.SOLDIER_OFF[idx]


func order_move(p: Vector2) -> void:
	home = p
	moving = true
	release()


func release() -> void:
	if is_instance_valid(target) and target.blocker == self:
		target.blocker = null
	target = null


func hurt(amount: float) -> void:
	if dead:
		return
	hp -= amount * (1.0 - armor)
	hit_n += 1
	if hp <= 0.0:
		dead = true
		respawn = 15.0 if kind == "hero" else 10.0
		release()
		moving = false
		game.fx.burst(position, Color("#cfd6e0"), 8, 90.0, 0.4)
		if kind == "hero":
			game.sfx.play("hero_die", 0.5, 0.0)
		else:
			game.sfx.play("soldier_die", 0.15, 0.1, -2.0)


func move_to(p: Vector2, dt: float) -> bool:
	var to := p - position
	var dist := to.length()
	if dist < 1.0:
		return true
	var s := minf(dist, spd * dt)
	position += to / dist * s
	return s >= dist


func update(dt: float) -> void:
	stun_t -= dt
	if dead:
		if kind == "reinf":
			return
		respawn -= dt
		if respawn <= 0.0:
			dead = false
			hp = max_hp
			if kind == "hero":
				position = home
				game.fx.burst(position, Color("#ffe07a"), 14, 100.0, 0.5)
				game.sfx.play("hero_respawn", 0.5, 0.0)
				game.say("hero_respawn", self)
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
	if stun_t > 0.0:
		return
	if kind == "hero" and moving:
		if move_to(home, dt):
			moving = false
		return
	if target != null and (not game.alive(target) or target.position.distance_to(home) > reach_range + 25.0):
		release()
	if target == null:
		var best = null
		var bs := INF
		for e in game.enemies:
			if e.dead or e.flying or e.d < 0.0:
				continue
			var dd: float = e.position.distance_to(home)
			if dd > reach_range:
				continue
			var sc := dd + (150.0 if e.blocker != null else 0.0)
			if sc < bs:
				bs = sc
				best = e
		target = best
	if target != null:
		var e = target
		if e.blocker == null:
			e.blocker = self
		var reach: float = e.r + r + 3.0
		var dd := position.distance_to(e.position)
		if dd > reach:
			var dir: Vector2 = (position - e.position).normalized()
			move_to(e.position + dir * reach * 0.9, dt)
		else:
			atk_cd -= dt
			if atk_cd <= 0.0:
				atk_cd = 0.8 if kind == "hero" else 1.0
				atk_n += 1
				game.sfx.play("hero_slash" if kind == "hero" else "swing", 0.08, 0.1, -6.0)
				_hit_sound(e)
				e.hurt(randi_range(dmg[0], dmg[1]), "phys")
				if e.dead:
					gain_xp(e.gold * 2)
	else:
		move_to(home, dt)
		hp = minf(max_hp, hp + (12.0 if kind == "hero" else 4.0) * dt)
