extends Node2D
## Quái (luật chơi): đi dọc đường, bị lính chặn thì đứng lại đánh. Hình 3D do view/stage.gd dựng.

const Lang = preload("res://scripts/lang.gd")
const Data = preload("res://scripts/data.gd")
const Moves = preload("res://scripts/view/moves.gd")
const Rage = preload("res://scripts/rage.gd")
const Waves = preload("res://scripts/waves.gd")
const Bond = preload("res://scripts/bond.gd")

const HEAL_CD := 4.0
const HEAL_RADIUS := 70.0
## Chui dưới đất: nhanh hơn từng này lần, lâu nhất từng này giây, còn cách thành chừng này thì phải trồi lên.
const DIG_SPEED := 1.3
const DIG_MAX := 5.0
const DIG_END := 130.0
## Tinh nhuệ (mức Khó): máu gấp mấy lần, to hơn mấy lần, vàng gấp mấy lần; đồng bọn cách nó chừng này thì chạy nhanh thêm bấy nhiêu.
const ELITE := {"hp": 2.2, "size": 1.28, "gold": 3, "r": 85.0, "lead": 0.2}
## Trâu Điên: chạy lấy đà bao lâu, lao bao lâu, nhanh cỡ nào.
const RAM := {"wind": 0.55, "run": 0.75, "spd": 190.0}
## Ma Trơi còn cách thành chừng này thì thôi vụt.
const BLINK_END := 150.0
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
var burn_by = null   # ai đốt, xem stats.gd
var stun_t := 0.0
var haste_t := 0.0
## Đứng yên tại chỗ (trùm đang gầm hoặc lấy đà).
var root_t := 0.0
## Đang ở dưới đất: không ai nhắm, chặn hay đánh trúng được.
var under := false
var dig_t := 0.0
var freeze_cd := 2.0
## Máu còn lại của khiên băng.
var ward := 0.0
var ward_max := 0.0
## Do Vua Xương dựng dậy, gục nữa là hết.
var raised := false
var elite := false
## Còn bấy nhiêu giây được tinh nhuệ dẫn đường (chạy nhanh hơn).
var led_t := 0.0
## Giai đoạn hai của trùm (xem rage.gd), null nếu không phải trùm.
var rage = null
## Trúng độc: còn mấy giây, mất máu mỗi giây, trụ nào gây ra, lúc chết lây sang mấy con. Đang có độc thì không hồi máu được.
var poison_t := 0.0
var poison_dps := 0.0
var poison_by = null
var poison_src = null   # dòng thống kê, xem stats.gd
var poison_spread := 0
## Còn bấy nhiêu giây chưa choáng vì trống được nữa.
var deaf_t := 0.0
## Ướt: còn mấy giây, chịu thêm bao nhiêu phần sát thương. brace_t: chưa bị nước đẩy lại được. hush_t: chưa dùng phép, chưa hồi máu được.
var wet_t := 0.0
var wet_k := 0.0
var brace_t := 0.0
var hush_t := 0.0
## Còn dính băng bấy nhiêu giây, và còn bấy nhiêu giây nữa mới dính ăn ý lại được (xem bond.gd).
var chill_t := 0.0
var bond_t := 0.0
## Quỷ Nhập Tràng: đang nằm chờ bật dậy còn mấy giây, đã dậy lần nào chưa.
var down_t := 0.0
var risen := false
## Ma Trơi: bao lâu nữa vụt được. Trâu Điên: bao lâu nữa húc được, đang lấy đà, đang lao còn mấy giây, đã húc trúng ai.
var blink_cd := 2.0
var ram_cd := 1.0
var ram_wind := 0.0
var ram_t := 0.0
var bumped: Array = []
## Đang bị phá giáp: còn mấy giây, mất bao nhiêu phần giáp và kháng phép.
var sunder_t := 0.0
var sunder_k := 0.0
# bộ đếm để phần hình biết vừa đánh / vừa trúng đòn / vừa dùng chiêu
var atk_n := 0
var hit_n := 0
var skill_n := 0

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


func setup(g, k: String, hp_mul: float, path_idx := 0) -> void:
	game = g
	kind = k
	path = g.paths[path_idx]
	def = Data.ENEMIES[k]
	snd = def.get("snd", k)
	max_hp = roundf(def.hp * hp_mul)
	hp = max_hp
	spd = def.spd * randf_range(0.94, 1.06) * Waves.calm(g.map, k, g.mode) * g.map.get("haste", 1.0)
	armor = def.armor
	mres = def.mres
	gold = def.gold
	life = def.life
	r = def.r
	flying = def.get("flying", false)
	boss = def.get("boss", false)
	atk = def.atk
	col = Color(def.col)
	if def.has("ward"):
		ward_max = roundf(def.ward[2] * hp_mul)
		ward = ward_max
	if def.has("rage"):
		rage = Rage.new(self)
	d = -randf_range(0.0, 15.0)
	off = 0.0 if boss else randf_range(-21.0, 21.0)
	_place()


## Thành tinh nhuệ. Gọi ngay sau setup.
func promote() -> void:
	elite = true
	max_hp = roundf(max_hp * float(game.Waves.ELITE_HP.get(game.map.id, ELITE.hp)))
	hp = max_hp
	gold *= ELITE.gold


## Phóng to mấy lần so với mẫu.
func size() -> float:
	return def.get("size", 1.0) * (ELITE.size if elite else 1.0)


## Quãng đường còn lại tới thành.
func left() -> float:
	return path.total - d


## Tên ngoại hình (khoá trong Cast.CAST, Moves.MOVES hoặc Beast.KINDS).
func look() -> String:
	return "warder_bare" if ward_max > 0.0 and ward <= 0.0 else def.get("look", kind)


## Độ cao điểm bị ngắm (mét).
func up() -> float:
	return 1.1 if flying else float(def.get("up", 0.45)) * 0.75


func is_stopped() -> bool:
	return stopped or stun_t > 0.0 or root_t > 0.0 or down_t > 0.0


func speed() -> float:
	if rage != null and rage.run > 0.0:
		return Rage.CHARGE_SPD
	if stun_t > 0.0 or root_t > 0.0 or down_t > 0.0:
		return 0.0
	if ram_t > 0.0:
		return RAM.spd
	return spd * (DIG_SPEED if under else 1.0) * (1.0 - slow_k if slow_t > 0.0 else 1.0) * (1.4 if haste_t > 0.0 else (1.0 + ELITE.lead if led_t > 0.0 else 1.0)) * (0.5 if not flying and not def.get("wade", false) and game.in_flood(position) else 1.0) * (1.0 - game.lot("slow"))


## how: {cause, from, lag, heavy} cho phần hình, xem `hits`; by: nguồn sát thương, xem stats.gd; deep: trúng cả con đang chui đất.
func hurt(amount: float, dtype: String, pierce := 0.0, how := {}) -> void:
	if dead or (under and not how.get("deep", false)):
		return
	var m := 1.0
	var soft := 1.0 - (sunder_k if sunder_t > 0.0 else 0.0)
	if dtype == "phys":
		if randf() < def.get("dodge", 0.0):
			skill_n += 1
			game.fx.text(position, Lang.t("Né!"), Color("#cfd2ff"), up() + 0.5)
			return
		m = 1.0 - armor * soft * (1.0 - pierce)
	elif dtype == "magic":
		m = 1.0 - mres * soft
	elif dtype == "poison":
		m = 1.0 - mres * soft * Data.POISON_RES
	elif dtype == "sun":
		m = 1.0 - mres * soft
	elif dtype == "water":   # nước dội vào quái lửa thì đau gấp đôi
		m = (1.0 - mres * soft) * (2.0 if def.get("fireproof", false) else 1.0)
	elif dtype == "burn" and def.get("dry", false):
		m = Data.DRY
	if wet_t > 0.0:
		m *= 1.0 + wet_k
	if bond_t <= 0.0 and (wet_t > 0.0 or chill_t > 0.0):
		m *= _bond(how)
	if how.get("cause", "") == "ice":
		chill_t = Bond.CHILL
	if boss:
		m *= 1.0 + game.lot("boss")
	if dtype != "burn" and dtype != "poison" and how.get("cause", "") != "blade":
		m *= _walled(amount * m, how.get("cause", "") == "blast" or dtype == "sun")
	game.stats.add(burn_by if dtype == "burn" else how.get("by"), minf(amount * m, hp))
	hp -= amount * m
	var gentle := dtype == "burn" or dtype == "poison" or dtype == "sun"   # rỉ máu đều đều, không giật người
	var falls: bool = hp <= 0.0 and def.has("rise") and not risen and burn_t <= 0.0 and dtype != "burn"
	if falls:
		hp = 1.0
	if not gentle:
		hit_n += 1
		_log_hit(amount * m, how)
	elif hp <= 0.0:
		_log_hit(amount * m, {"cause": dtype if dtype != "sun" else "burn"})
	if falls:
		_drop()
	elif hp <= 0.0:
		dead = true
		game.on_enemy_killed(self)
		if def.has("burst"):
			game.imp_burst(self)
		if def.has("split"):
			game.split(self)
	elif rage != null:
		rage.check()


## Đòn này có gặp ăn ý không: trả về đau gấp mấy lần.
func _bond(how: Dictionary) -> float:
	var id := ""
	match how.get("cause", ""):
		"shock":
			id = "shock" if wet_t > 0.0 else ""
		"ice":
			id = "freeze" if wet_t > 0.0 else ""
		"blast":
			id = "shatter" if chill_t > 0.0 else ""
	if id == "":
		return 1.0
	var q: Dictionary = Bond.LIST[id]
	bond_t = q.rest
	if id == "shatter":
		chill_t = 0.0
	stun(q.stun)
	game.bonded(id, self)
	return q.k


## Vừa trúng độc vừa bốc cháy: nổ, lây sang mấy con gần nhất. Con bị lây thì khỏi nổ tiếp, kẻo cả đám nổ dây chuyền.
func _flare(by) -> void:
	if dead or bond_t > 0.0 or poison_t <= 0.0 or burn_t <= 0.0:
		return
	var q: Dictionary = Bond.LIST.toxic
	var r2: float = q.r * q.r
	var near: Array = game.enemies.filter(func(e): return e != self and not e.dead and not e.under and e.d > 0.0 and e.position.distance_squared_to(position) <= r2)
	near.sort_custom(func(a, b): return a.position.distance_squared_to(position) < b.position.distance_squared_to(position))
	var dmg: float = poison_dps * q.k
	var src: Dictionary = game.stats.of(by)
	bond_t = q.rest
	game.bonded("toxic", self)
	for e in near.slice(0, q.n):
		e.bond_t = maxf(e.bond_t, q.rest)
		e.hurt(dmg * q.near, "poison", 0.0, {"by": src})
	hurt(dmg, "poison", 0.0, {"by": src})


## Quỷ Nhập Tràng gục lần đầu: nằm im một lúc rồi bật dậy. Đang nằm thì chỉ đòn trúng cả dưới đất mới đụng tới được.
func _drop() -> void:
	risen = true
	under = true
	down_t = def.rise[0]
	hp = maxf(1.0, max_hp * def.rise[1])
	poison_t = 0.0
	slow_t = 0.0
	stun_t = 0.0
	if blocker != null and is_instance_valid(blocker):
		blocker.release()
	blocker = null
	stopped = false
	game.sfx.play("die_" + snd, 0.05, 0.1, -3.0)


func _get_up() -> void:
	under = false
	root_t = 0.6
	skill_n += 1
	game.fx.ring(position, 26.0, Color("#8fffc8"), 0.6)
	game.fx.dust(position, 8, 16.0)
	game.sfx.play("summon", 0.3, 0.1, -4.0)


## Khiên băng của con đi trước (hoặc của chính nó) đỡ bớt đòn bắn tới. Trả về phần sát thương còn lọt qua.
## Đánh giáp lá cà thì vòng qua được khiên; đạn nổ làm khiên mẻ nhanh gấp đôi.
func _walled(x: float, blast: bool) -> float:
	for e in game.enemies:
		if e.ward <= 0.0 or e.dead or e.left() > left():
			continue
		var wr: float = e.def.ward[0]
		if e.position.distance_squared_to(position) > wr * wr:
			continue
		var off := minf(x * e.def.ward[1], e.ward)
		e.ward -= off * (2.0 if blast else 1.0)
		game.fx.burst(e.position, Color("#bfeaff"), 2, 60.0, 0.6)
		if e.ward <= 0.0:
			game.fx.ring(e.position, 34.0, Color("#bfeaff"), 0.4)
			game.fx.shatter(game.view.at(e.position, 0.5), 1.8)
			game.sfx.play("ice", 0.05, 0.05, 2.0)
		return 1.0 - off / maxf(x, 0.001)
	return 1.0


func _log_hit(amt: float, how: Dictionary) -> void:
	var q := {"cause": how.get("cause", ""), "from": how.get("from", Vector2.INF), "when": game.t + how.get("lag", 0.0), "amt": amt, "heavy": how.get("heavy", false)}
	if hp <= 0.0:
		end = q.merged({"frozen": how.get("cause") == "ice" or (slow_t > 0.0 and stun_t > 0.0)})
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


## Làm chậm không cộng dồn: đang dính cái mạnh hơn thì cái yếu không được thay, cũng không kéo dài.
func slow(k: float, sec: float) -> void:
	k *= 0.5 if boss else 1.0
	if under or slow_t > 0.0 and k < slow_k:
		return
	slow_k = k
	slow_t = maxf(slow_t, sec)


func burn(dps: float, sec: float, by = null) -> void:
	if under or def.get("fireproof", false):
		return
	if burn_t <= 0.0 or dps >= burn_dps:
		burn_by = game.stats.of(by)
	burn_dps = maxf(dps, burn_dps if burn_t > 0.0 else 0.0)
	burn_t = sec
	_flare(by)


## Độc không cộng dồn: liều mạnh hơn thì thay liều cũ, bằng hoặc yếu hơn thì chỉ kéo dài thời gian nếu cùng cỡ.
## src: dòng thống kê của trụ gây ra, để trụ bán rồi vẫn tính đúng chỗ.
func poison(dps: float, sec: float, by = null, spread := 0, src = null) -> void:
	if under or poison_t > 0.0 and dps < poison_dps * 0.9:
		return
	poison_dps = dps if poison_t <= 0.0 else maxf(dps, poison_dps)
	poison_t = maxf(poison_t, sec)
	poison_by = by
	poison_src = src if src != null else game.stats.of(by)
	poison_spread = spread
	_flare(poison_src)


func sunder(k: float, sec: float) -> void:
	if sunder_t <= 0.0 or k >= sunder_k:
		sunder_k = k
	sunder_t = maxf(sunder_t, sec)


## Dính nước. Cũng như làm chậm: cái yếu không kéo dài cái mạnh.
func soak(k: float, sec: float) -> void:
	if under or wet_t > 0.0 and k < wet_k:
		return
	wet_k = k
	wet_t = maxf(wet_t, sec)


## Bị phép khóa: trong sec giây không hồi máu, không gọi quân, không dùng phép. Trùm chỉ chịu một nửa.
func hush(sec: float) -> void:
	hush_t = maxf(hush_t, sec * (0.5 if boss else 1.0))


## Bị nước đẩy: trùm đứng vững, quái to chỉ lùi nửa đường. Trả về false nếu không nhúc nhích.
func wash(back: float, brace: float) -> bool:
	if boss or under or brace_t > 0.0 or d < 40.0:
		return false
	brace_t = brace
	shove(back * (0.5 if def.get("big", false) or r >= 15.0 else 1.0))
	return true


## Bị thổi lùi lại một quãng trên đường.
func shove(back: float) -> void:
	d = maxf(20.0, d - back)
	if blocker != null and is_instance_valid(blocker):
		blocker.release()
	blocker = null
	_place()


func stun(sec: float) -> void:
	if under:
		return
	stun_t = maxf(stun_t, sec * (0.25 if boss else 1.0))


func update(dt: float) -> void:
	slow_t -= dt
	stun_t -= dt
	haste_t -= dt
	led_t -= dt
	root_t -= dt
	deaf_t -= dt
	sunder_t -= dt
	wet_t -= dt
	brace_t -= dt
	hush_t -= dt
	chill_t -= dt
	bond_t -= dt
	if down_t > 0.0:
		down_t -= dt
		if down_t <= 0.0:
			_get_up()
		return
	if poison_t > 0.0:
		poison_t -= dt
		if not is_instance_valid(poison_by):   # trụ đã bán
			poison_by = null
		hurt(poison_dps * dt, "poison", 0.0, {"by": poison_src})
		if dead:
			return
	if burn_t > 0.0:
		burn_t -= dt
		hurt(burn_dps * dt, "burn")
		if dead:
			return
	if rage != null:
		rage.update(dt)
		if rage.run > 0.0:
			return
	if def.has("dig"):
		_dig(dt)
	if def.has("blink"):
		_blink(dt)
	if def.has("ram") and _ram(dt):
		return
	if elite and not under:
		const ELITE_R2 := ELITE.r * ELITE.r
		for e in game.enemies:
			if e != self and not e.elite and not e.boss and e.position.distance_squared_to(position) <= ELITE_R2:
				e.led_t = 0.3
	if blocker != null and (not is_instance_valid(blocker) or blocker.dead or not blocker.holds(self)):
		blocker = null
	if blocker != null and not flying:
		var stop_r: float = r + blocker.r + 8.0
		stopped = position.distance_squared_to(blocker.position) < stop_r * stop_r
	else:
		stopped = false
	if stopped and stun_t <= 0.0 and root_t <= 0.0:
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
		if snd == "ogre" and speed() > 0.0:
			stomp_t -= dt
			if stomp_t <= 0.0:
				stomp_t = 0.75
				game.sfx.play("stomp", 0.3, 0.05, -3.0)
				game.shake = maxf(game.shake, 1.2)
				game.fx.dust(position, 5)
	if def.has("regen") and poison_t <= 0.0 and hush_t <= 0.0:
		hp = minf(max_hp, hp + float(def.regen) * dt)
	if def.has("heal") and hush_t <= 0.0:
		_try_heal(dt)
	if def.has("freeze") and hush_t <= 0.0:
		_try_freeze(dt)
	if d > 40.0 and hush_t <= 0.0 and stun_t <= 0.0 and root_t <= 0.0 and (def.has("summon") or def.has("stomp")):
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
		if e.dead or e == self or e.down_t > 0.0 or e.hp >= e.max_hp or e.poison_t > 0.0:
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


## Đóng băng trụ gần nhất trong tầm. Trại lính để sau cùng: đóng băng thì lính gục chưa ra thay được.
func _try_freeze(dt: float) -> void:
	freeze_cd -= dt
	if freeze_cd > 0.0 or d < 40.0 or stun_t > 0.0:
		return
	freeze_cd = 0.5
	var best = null
	var bs: float = def.freeze[0]
	for tw in game.towers:
		var dd: float = tw.position.distance_to(position)
		if dd > def.freeze[0] or not tw.can_freeze():
			continue
		dd = dd * 0.1 + (def.freeze[0] * 0.5 if tw.kind == "barracks" else 0.0)
		if dd < bs:
			bs = dd
			best = tw
	if best == null:
		return
	freeze_cd = def.freeze[2]
	skill_n += 1
	best.freeze(def.freeze[1], "ice")
	game.fx.streak(position, best.position, Color("#9fe4ff"))
	game.fx.ring(best.position, 46.0, Color("#9fe4ff"), 0.6)
	game.fx.burst(best.position, Color("#dff6ff"), 18, 90.0, 0.8)
	game.sfx.play("ice", 0.1, 0.05)


## Tê Tê Tinh: thấy lính, tướng chắn trước mặt thì chui xuống, qua khỏi họ rồi mới trồi lên.
func _dig(dt: float) -> void:
	dig_t -= dt
	var near := func(R: float) -> bool: return game.units.any(func(u): return not u.dead and u.position.distance_to(position) < R)
	if under:
		if left() < DIG_END or dig_t <= 0.0 or (dig_t < DIG_MAX - 0.8 and not near.call(42.0)):
			under = false
			dig_t = def.dig[1]
			root_t = 0.45   # đang chui lên, chưa đi ngay
			game.fx.dust(position, 14, 24.0)
			game.sfx.play("stomp", 0.1, 0.1, -4.0)
	elif dig_t <= 0.0 and stun_t <= 0.0 and d > 30.0 and left() > DIG_END + 60.0 and near.call(def.dig[0]):
		under = true
		dig_t = DIG_MAX
		burn_t = 0.0
		slow_t = 0.0
		blocker = null
		game.fx.dust(position, 14, 24.0)
		game.sfx.play("stomp", 0.1, 0.1, -4.0)


## Ma Trơi: bị chặn hoặc bị bắn thì tắt phụt, hiện ra một quãng phía trước.
func _blink(dt: float) -> void:
	blink_cd -= dt
	if blink_cd > 0.0 or stun_t > 0.0 or hush_t > 0.0 or d < 40.0 or left() < BLINK_END + def.blink[0] or (blocker == null and hp >= max_hp * 0.85):
		return
	blink_cd = def.blink[1]
	skill_n += 1
	var from := position
	d += def.blink[0]
	if blocker != null and is_instance_valid(blocker):
		blocker.release()
	blocker = null
	stopped = false
	_place()
	game.fx.burst(from, col, 12, 80.0, up())
	game.fx.streak(from, position, col)
	game.fx.ring(position, 24.0, col, 0.45)
	game.sfx.play("poof", 0.1, 0.15, -5.0)


## Trâu Điên: thấy quân chắn trước mặt thì cào đất lấy đà rồi lao, húc văng ai đứng trên đường. Trả về true lúc đang lao.
func _ram(dt: float) -> bool:
	if ram_t > 0.0:
		ram_t -= dt
		if stun_t > 0.0 or root_t > 0.0:
			ram_t = 0.0
			return false
		d += speed() * dt
		_place()
		game.fx.dust(position, 1, 12.0)
		for u in game.units:
			if not u.dead and not bumped.has(u) and u.position.distance_to(position) < r + u.r + 7.0:
				bumped.append(u)
				u.stun_t = maxf(u.stun_t, def.ram[2])
				u.hurt(def.ram[1], null, {"cause": "blast", "from": position, "heavy": true})
				game.sfx.play("clash_heavy", 0.05, 0.1, -3.0)
				game.shake = maxf(game.shake, 3.0)
		if d >= path.total:
			ram_t = 0.0
			return false
		return true
	if ram_wind > 0.0:
		ram_wind -= dt
		root_t = maxf(root_t, dt * 1.5)
		if stun_t > 0.0:
			ram_wind = 0.0
		elif ram_wind <= 0.0:
			root_t = 0.0
			ram_t = RAM.run
			bumped.clear()
			if blocker != null and is_instance_valid(blocker):
				blocker.release()
			blocker = null
			stopped = false
			game.sfx.play("roar", 0.2, 0.15, -8.0)
		return false
	ram_cd -= dt
	if ram_cd > 0.0 or stun_t > 0.0 or d < 40.0 or left() < 170.0:
		return false
	var ahead: Vector2 = path.dir_at(d)
	for u in game.units:
		var to: Vector2 = u.position - position
		if not u.dead and to.length() < def.ram[0] and (to.dot(ahead) > 0.0 or blocker == u):
			ram_cd = def.ram[3]
			ram_wind = RAM.wind
			skill_n += 1
			game.fx.dust(position, 8, 16.0)
			return false
	return false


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
	if def.has("stomp") and not (rage.on and rage.q.k == "melt"):   # nổi giận rồi thì có cú nện báo trước thay thế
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
