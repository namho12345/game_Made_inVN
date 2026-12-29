extends RefCounted
## Chiêu của trụ: nâng hết cấp, chọn nhánh xong thì mua thêm được, mỗi loại trụ có ba chiêu. Mua rồi trụ tự dùng, không phải bấm.
## Bảng LIST chỉ có con số và lời mô tả, luật từng chiêu nằm ở _use(). Trụ giữ bậc trong tower.arts, hồi chiêu trong tower.art_cd.

const Lang = preload("res://scripts/lang.gd")
const Heroes = preload("res://scripts/heroes.gd")

const MAX := 3
## Chưa có dịp dùng thì bấy nhiêu giây sau xét lại.
const WAIT := 0.3

## Mỗi dãy số có MAX giá trị, mỗi bậc một giá trị. show: các dãy điền lần lượt vào info.
const LIST := {
	"archer": [
		{"id": "hail", "name": "Mưa Tên", "info": "%s mũi tên trút xuống chỗ đông quái, mỗi mũi %s sát thương", "cd": 13.0, "cost": [110, 120, 140], "n": [8, 11, 14], "val": [14, 18, 23], "show": ["n", "val"]},
		{"id": "snipe", "name": "Xuyên Tâm", "info": "Bắn con nhiều máu nhất, %s sát thương, xuyên hết giáp", "cd": 10.0, "cost": [130, 130, 150], "val": [110, 170, 240]},
		{"id": "flare", "name": "Tên Lửa", "info": "Đốt %s quái, mỗi giây mất %s máu trong 4 giây", "cd": 9.0, "cost": [100, 110, 130], "n": [3, 4, 5], "val": [11, 16, 22], "show": ["n", "val"]},
	],
	"barracks": [
		{"id": "salve", "name": "Lá Thuốc", "info": "Lính hồi %s%% máu khi bị thương nặng", "cd": 13.0, "cost": [90, 100, 120], "val": [30, 45, 60]},
		{"id": "net", "name": "Quăng Lưới", "info": "Trói %s quái trong 2 giây, kéo cả quái bay", "cd": 12.0, "cost": [100, 120, 140], "n": [2, 3, 4], "show": ["n"]},
		{"id": "guard", "name": "Khiên Mây", "info": "Lính bớt %s%% sát thương trong 5 giây", "cd": 15.0, "cost": [90, 100, 120], "val": [45, 60, 75]},
	],
	"mage": [
		{"id": "beam", "name": "Tia Pha Lê", "info": "%s sát thương lên con nhiều máu nhất, bỏ qua kháng phép", "cd": 10.0, "cost": [130, 140, 160], "val": [100, 155, 220]},
		{"id": "push", "name": "Gió Đẩy", "info": "Đẩy lùi %s quái gần thành nhất, trừ trùm", "cd": 14.0, "cost": [120, 130, 150], "n": [3, 4, 5], "back": [60, 80, 100], "show": ["n"]},
		{"id": "hex", "name": "Phá Giáp", "info": "Quái quanh mục tiêu mất %s%% giáp và kháng phép trong 5 giây", "cd": 12.0, "cost": [100, 120, 140], "val": [30, 45, 60]},
	],
	"artillery": [
		{"id": "salvo", "name": "Đá Liên Hoàn", "info": "Ném liền %s hòn đá, mỗi hòn %s sát thương", "cd": 14.0, "cost": [130, 140, 160], "n": [3, 4, 5], "val": [34, 42, 50], "show": ["n", "val"]},
		{"id": "oil", "name": "Hũ Dầu", "info": "Vũng dầu cháy 5 giây, làm chậm, mỗi giây mất %s máu", "cd": 13.0, "cost": [110, 120, 140], "val": [12, 18, 26]},
		{"id": "slam", "name": "Đá Tảng", "info": "%s sát thương trong vùng rộng, choáng %s giây", "cd": 16.0, "cost": [130, 140, 160], "val": [55, 85, 120], "stun": [0.8, 1.1, 1.4], "show": ["val", "stun"]},
	],
	"drum": [
		{"id": "rush", "name": "Trống Giục", "info": "Trụ trong tầm bắn nhanh thêm %s%% trong 5 giây", "cd": 15.0, "cost": [110, 130, 150], "val": [20, 30, 42]},
		{"id": "dread", "name": "Trống Dồn", "info": "Quái trong tầm chậm %s%% trong 3 giây", "cd": 14.0, "cost": [110, 120, 140], "val": [35, 45, 55]},
		{"id": "cheer", "name": "Trống Cổ Vũ", "info": "Tướng và lính trong tầm hồi %s máu", "cd": 12.0, "cost": [90, 100, 120], "val": [30, 50, 75]},
	],
	"poison": [
		{"id": "fog", "name": "Sương Độc", "info": "Khói độc đọng 5 giây, mỗi giây mất %s máu", "cd": 14.0, "cost": [120, 130, 150], "val": [16, 24, 34]},
		{"id": "melt", "name": "Ăn Mòn", "info": "%s con nhiều giáp nhất mất 70%% giáp trong 6 giây", "cd": 11.0, "cost": [100, 120, 140], "n": [2, 3, 4], "show": ["n"]},
		{"id": "spill", "name": "Bung Độc", "info": "Mọi quái đang dính độc trong tầm mất %s máu", "cd": 12.0, "cost": [120, 130, 150], "val": [32, 50, 72]},
	],
	"spike": [
		{"id": "field", "name": "Bãi Chông", "info": "Rải liền %s ụ chông dọc đường", "cd": 14.0, "cost": [110, 120, 140], "n": [3, 4, 5], "show": ["n"]},
		{"id": "spring", "name": "Chông Bật", "info": "Chông bật lên dưới chân %s quái, mỗi con %s sát thương", "cd": 11.0, "cost": [120, 130, 150], "n": [4, 6, 8], "val": [34, 50, 70], "show": ["n", "val"]},
		{"id": "snare", "name": "Bẫy Thòng Lọng", "info": "Giữ chân con khỏe nhất %s giây, trừ trùm", "cd": 13.0, "cost": [100, 110, 130], "val": [2.0, 2.8, 3.6]},
	],
	"kite": [
		{"id": "dive", "name": "Bổ Nhào", "info": "%s sát thương, quái bay chịu gấp đôi", "cd": 9.0, "cost": [120, 130, 150], "val": [75, 115, 165]},
		{"id": "gust", "name": "Cuốn Gió", "info": "Thổi lùi %s quái, ưu tiên quái bay, trừ trùm", "cd": 13.0, "cost": [110, 120, 140], "n": [3, 5, 7], "back": [70, 90, 110], "show": ["n"]},
		{"id": "lull", "name": "Sáo Ru", "info": "%s quái ngủ gật 1,6 giây", "cd": 13.0, "cost": [110, 120, 140], "n": [3, 5, 7], "show": ["n"]},
	],
	"wheel": [
		{"id": "geyser", "name": "Vòi Rồng", "info": "Hất tung %s quái, choáng 1,5 giây, mỗi con %s sát thương", "cd": 13.0, "cost": [120, 130, 150], "n": [2, 3, 4], "val": [40, 62, 90], "show": ["n", "val"]},
		{"id": "shower", "name": "Mưa Rào", "info": "Mọi quái trong tầm bị ướt 5 giây, chịu thêm %s%% sát thương", "cd": 14.0, "cost": [110, 130, 150], "val": [20, 28, 36]},
		{"id": "rinse", "name": "Rửa Phép", "info": "Quái trong tầm không hồi máu, không dùng phép trong %s giây", "cd": 12.0, "cost": [100, 110, 130], "val": [4, 5, 6]},
	],
	"mirror": [
		{"id": "glare", "name": "Chói Mắt", "info": "%s quái gần thành nhất bị lóa, choáng %s giây", "cd": 13.0, "cost": [110, 120, 140], "n": [3, 4, 5], "stun": [1.2, 1.5, 1.8], "show": ["n", "stun"]},
		{"id": "lance", "name": "Xuyên Nắng", "info": "Tia nắng xuyên thẳng, mọi quái trên đường tia mất %s máu", "cd": 12.0, "cost": [130, 140, 160], "val": [70, 110, 160]},
		{"id": "focus", "name": "Dồn Nắng", "info": "Tia mạnh hết cỡ ngay trong %s giây", "cd": 14.0, "cost": [120, 130, 150], "val": [4, 5, 6.5]},
	],
}


static func of(kind: String) -> Array:
	return LIST[kind]


## Lời mô tả chiêu ở bậc r (từ 1 tới MAX).
static func info(a: Dictionary, r: int) -> String:
	return Heroes.info(a, clampi(r, 1, MAX))


## Trụ tự dùng các chiêu đã mua, hồi xong chiêu nào thì xét chiêu đó.
static func update(tw, dt: float) -> void:
	for i in tw.arts.size():
		if tw.arts[i] <= 0:
			continue
		tw.art_cd[i] -= dt
		if tw.art_cd[i] > 0.0:
			continue
		var a: Dictionary = LIST[tw.kind][i]
		if not _use(tw.game, tw, a, tw.arts[i] - 1):
			tw.art_cd[i] = WAIT
			continue
		tw.art_cd[i] = a.cd
		tw.art_n += 1
		tw.game.fx.text(tw.position, Lang.t(a.name), Color("#ffe07a"), 2.3)


## Quái trụ này với tới: con sắp vào thành đứng trước. ground: bỏ quái bay. deep: cả con đang chui đất.
static func _near(g, p: Vector2, R: float, ground := false, deep := false) -> Array:
	var r2 := R * R
	var out: Array = g.enemies.filter(func(e): return not e.dead and e.d > 0.0 and (deep or not e.under) and not (ground and e.flying) and e.position.distance_squared_to(p) <= r2)
	out.sort_custom(func(a, b): return a.left() < b.left())
	return out


## Con nhiều máu nhất trong danh sách.
static func _tough(list: Array):
	return list.reduce(func(a, b): return b if a == null or b.hp > a.hp else a, null)


## Con có nhiều đồng bọn đứng quanh nhất, và số con quanh nó (tính cả nó).
static func _crowd(list: Array, R: float) -> Array:
	var best := [null, 0]
	for e in list:
		var n := list.filter(func(q): return q.position.distance_squared_to(e.position) <= R * R).size()
		if n > best[1]:
			best = [e, n]
	return best


## Chỗ con quái sẽ tới sau sec giây.
static func _ahead(e, sec: float) -> Vector2:
	return e.position if e.is_stopped() else e.path.pos_at(e.d + e.speed() * sec)


static func _push(g, e, back: float) -> void:
	var from: Vector2 = e.position
	e.shove(back)
	g.fx.streak(from, e.position, Color("#dff2ff"))
	g.fx.dust(from, 5, 14.0)


## Trả về false nếu lúc này chưa đáng dùng.
static func _use(g, tw, a: Dictionary, r: int) -> bool:
	var at: Vector2 = tw.position
	var R: float = tw.range_r() if tw.kind != "barracks" else 90.0
	var ground: bool = tw.def.get("ground", false)
	var list := _near(g, at if tw.kind != "barracks" else tw.rally, R, ground)
	var k: float = 1.0 + g.might_at(at)
	var val: float = a.val[r] if a.has("val") else 0.0
	var how := {"cause": "magic", "from": at, "heavy": true, "by": tw}
	if list.is_empty() and a.id != "salve" and a.id != "cheer":
		return false
	match a.id:
		"hail":
			var c := _crowd(list, 45.0)
			if c[1] < 2 and not c[0].def.get("big", false):
				return false
			for i in a.n[r]:
				var to := _ahead(c[0], 0.7) + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * 42.0
				g.projectiles.append({"k": "rain", "to": to, "t": -i * 0.06, "T": 0.45, "dmg": val * k, "R": 26.0, "dtype": "phys", "by": tw, "pierce": 0.2})
			g.sfx.play("arrow", 0.0, 0.1)
		"snipe":
			var e = _tough(list)
			if e.hp < 40.0:
				return false
			g.projectiles.append({"k": "heavy", "p": at, "lp": e.position, "h0": 1.75, "h1": e.up(), "tgt": e, "spd": 900.0, "dmg": val * k, "dtype": "phys", "gone": 0.0, "k01": 0.0, "pierce": 1.0})
			g.sfx.play("arrow", 0.0, 0.05, 1.0)
		"flare":
			list = list.filter(func(e): return e.burn_t <= 0.5 and not e.def.get("fireproof", false))
			if list.is_empty():
				return false
			for e in list.slice(0, a.n[r]):
				g.projectiles.append({"k": "arrow", "p": at, "lp": e.position, "h0": 1.75, "h1": e.up(), "tgt": e, "spd": 520.0, "dmg": 4.0 * k, "dtype": "phys", "gone": 0.0, "k01": 0.0, "pierce": 0.0, "burn": val * k})
			g.sfx.play("arrow", 0.0, 0.1)
		"salve":
			var men: Array = tw.soldiers.filter(func(u): return not u.dead)
			if not men.any(func(u): return u.hp < u.max_hp * 0.6):
				return false
			for u in men:
				g.mend(u, u.max_hp * val / 100.0)
			g.sfx.play("heal", 0.2)
		"net":
			for e in list.slice(0, a.n[r]):
				e.stun(2.0)
				g.fx.streak(tw.rally, e.position, Color("#e6d3a0"))
				g.fx.ring(e.position, 24.0, Color("#e6d3a0"), 0.6)
			g.sfx.play("swing", 0.0, 0.1)
		"guard":
			var men: Array = tw.soldiers.filter(func(u): return not u.dead and u.target != null)
			if men.is_empty():
				return false
			for u in tw.soldiers:
				u.guard_t = 5.0
				u.guard_k = val / 100.0
				if not u.dead:
					g.fx.ring(u.position, 22.0, Color("#ffd98a"), 0.6)
			g.sfx.play("shield_block", 0.0, 0.05)
		"beam":
			var e = _tough(list)
			if e.hp < 40.0:
				return false
			var tip: Array = g.stage.staff_tip(tw)
			g.fx.lightning(tip[0], tip[1], e.position, e.up())
			g.fx.burst(e.position, Color("#bff0ff"), 16, 110.0, e.up())
			e.hurt(val * k, "true", 0.0, how)
			g.sfx.play("zap", 0.0, 0.05)
		"push", "gust":
			list = list.filter(func(e): return not e.boss and e.d > 60.0)
			if a.id == "gust":
				list.sort_custom(func(x, y): return x.flying if x.flying != y.flying else x.left() < y.left())
			if list.is_empty():
				return false
			for e in list.slice(0, a.n[r]):
				_push(g, e, a.back[r])
			g.fx.ring(at, R, Color("#dff2ff"), 0.6)
			g.sfx.play("poof", 0.0, 0.1)
		"hex", "melt":
			var hit: Array
			if a.id == "hex":
				var c := _crowd(list, 70.0)
				hit = _near(g, c[0].position, 70.0)
				g.fx.ring(c[0].position, 70.0, Color("#c79bff"), 0.6)
			else:
				hit = list.filter(func(e): return e.armor >= 0.15)
				hit.sort_custom(func(x, y): return x.armor > y.armor)
				hit = hit.slice(0, a.n[r])
			if not hit.any(func(e): return e.armor > 0.05 or e.mres > 0.05):
				return false
			for e in hit:
				e.sunder(val / 100.0 if a.id == "hex" else 0.7, 5.0 if a.id == "hex" else 6.0)
				g.fx.burst(e.position, Color("#c79bff") if a.id == "hex" else Color("#b6f060"), 8, 70.0, e.up())
			g.sfx.play("crystal_hit" if a.id == "hex" else "poof", 0.0, 0.1)
		"salvo":
			for i in a.n[r]:
				var e = list[i % list.size()]
				g.projectiles.append({"k": "shell", "s": at, "to": _ahead(e, 0.95 + i * 0.16) + Vector2.from_angle(randf() * TAU) * 9.0, "t": -i * 0.16, "T": 0.95, "arc": 2.8, "dmg": val * k, "R": 48.0, "dtype": "phys", "burn": 0.0, "stun": 0.0})
			g.sfx.play("catapult", 0.0, 0.1)
		"oil":
			var c := _crowd(list, 50.0)
			g.projectiles.append({"k": "pot", "s": at, "to": _ahead(c[0], 1.3), "t": 0.0, "T": 0.8, "arc": 1.9, "by": tw,
				"trap": {"k": "oil", "R": 52.0, "life": 5.0, "dmg": [0, 0], "burn": val * k, "slow": 0.4}})
			g.sfx.play("swing", 0.0, 0.1)
		"slam":
			var c := _crowd(list, 70.0)
			if c[1] < 2 and not c[0].def.get("big", false):
				return false
			g.projectiles.append({"k": "slab", "s": at, "to": _ahead(c[0], 1.1), "t": 0.0, "T": 1.1, "arc": 3.4, "dmg": val * k, "R": 78.0, "dtype": "phys", "burn": 0.0, "stun": a.stun[r]})
			g.sfx.play("catapult", 0.0, 0.05)
		"rush":
			if not g.towers.any(func(q): return q != tw and q.kind != "drum" and q.kind != "barracks" and q.position.distance_to(at) <= R):
				return false
			tw.rush_t = 5.0
			tw.rush_k = val / 100.0
			g.fx.drum_wave(at, R, false)
			g.sfx.play("stomp", 0.0, 0.05, -2.0)
		"dread":
			if list.size() < 2:
				return false
			for e in list:
				e.slow(val / 100.0, 3.0)
			g.fx.ring(at, R, Color("#9fb4ff"), 0.7)
			g.sfx.play("stomp", 0.0, 0.05, -2.0)
		"cheer":
			var men: Array = g.units.filter(func(u): return not u.dead and u.position.distance_to(at) <= R)
			if men.filter(func(u): return u.hp < u.max_hp * 0.7).is_empty():
				return false
			for u in men:
				g.mend(u, val)
			g.fx.ring(at, R, Color("#8dff8d"), 0.6)
			g.sfx.play("heal", 0.2)
		"fog":
			var c := _crowd(list, 55.0)
			g.projectiles.append({"k": "pot", "s": at, "to": _ahead(c[0], 1.2), "t": 0.0, "T": 0.8, "arc": 1.9, "R": 60.0, "life": 5.0, "dps": val * k, "sec": 1.6, "by": tw})
			g.sfx.play("swing", 0.0, 0.1)
		"spill":
			list = list.filter(func(e): return e.poison_t > 0.0)
			if list.size() < 2 and (list.is_empty() or not list[0].def.get("big", false)):
				return false
			for e in list:
				g.fx.poison_splash(e.position, e.up(), 1.1)
				e.hurt(val * k, "true", 0.0, how)
			g.sfx.play("poof", 0.0, 0.1)
		"field":
			var e = list[0]
			for i in a.n[r]:
				var to: Vector2 = e.path.pos_at(e.d + e.speed() * 0.7 + 26.0 * i)
				g.projectiles.append(tw.caltrop(to, i * 0.08))
			g.sfx.play("swing", 0.0, 0.1)
		"spring":
			list = _near(g, at, R, true, true)
			if list.size() < 2 and not list[0].def.get("big", false):
				return false
			for e in list.slice(0, a.n[r]):
				g.fx.thump(e.position, 1.0)
				g.fx.burst(e.position, Color("#d9c08a"), 7, 90.0, 0.3)
				e.hurt(val * k, "phys", 0.5, {"cause": "blast", "from": e.position, "heavy": true, "by": tw, "deep": true})
			g.sfx.play("stomp", 0.0, 0.05, -3.0)
		"snare":
			var e = _tough(list.filter(func(q): return not q.boss))
			if e == null or e.hp < 50.0:
				return false
			e.stun(val)
			g.fx.ring(e.position, 26.0, Color("#d9a860"), 0.8)
			g.sfx.play("swing", 0.0, 0.1)
		"dive":
			var air := list.filter(func(e): return e.flying)
			var e = _tough(list if air.is_empty() else air)
			g.fx.streak(at, e.position, Color("#ff9a6a"))
			g.fx.burst(e.position, Color("#ffd98a"), 14, 110.0, e.up())
			e.hurt(val * k * (2.0 if e.flying else 1.0), "phys", 0.4, {"cause": "arrow", "from": at, "heavy": true, "by": tw})
			g.sfx.play("arrow", 0.0, 0.05, 1.0)
		"lull":
			list = list.filter(func(e): return e.stun_t <= 0.0)
			if list.size() < 2:
				return false
			for e in list.slice(0, a.n[r]):
				e.stun(1.6)
				g.fx.text(e.position, "z z", Color("#cfd8ff"), e.up() + 0.5)
			g.sfx.play("heal", 0.0, 0.05, -4.0)
		"geyser":
			list = list.filter(func(e): return not e.boss and e.stun_t <= 0.0)
			if list.size() < 2 and (list.is_empty() or list[0].hp < 60.0):
				return false
			for e in list.slice(0, a.n[r]):
				g.fx.geyser(e.position)
				e.soak(0.15, 3.0)
				e.stun(1.5)
				e.hurt(val * k, "water", 0.0, {"cause": "water", "from": e.position, "heavy": true, "by": tw})
			g.sfx.play("splash", 0.0, 0.05)
		"shower":
			if list.size() < 3 and not list[0].def.get("big", false):
				return false
			for e in list:
				e.soak(val / 100.0, 5.0)
			g.fx.shower(at, R)
			g.sfx.play("splash", 0.0, 0.05, -3.0)
		"rinse":
			list = list.filter(func(e): return e.hush_t <= 0.0 and ["heal", "regen", "summon", "freeze", "blink"].any(func(q): return e.def.has(q)))
			if list.is_empty():
				return false
			for e in list:
				e.hush(val)
				g.fx.ring(e.position, e.r + 12.0, Color("#9fe8ff"), 0.6)
				g.fx.splash(e.position, 18.0)
			g.sfx.play("splash", 0.0, 0.1, -4.0)
		"glare":
			list = list.filter(func(e): return e.stun_t <= 0.0)
			if list.size() < 2:
				return false
			for e in list.slice(0, a.n[r]):
				e.stun(a.stun[r])
				g.fx.burst(e.position, Color("#fff2b0"), 10, 80.0, e.up() + 0.3)
			g.fx.ring(at, R, Color("#fff2b0"), 0.5)
			g.sfx.play("zap", 0.0, 0.1, -6.0)
		"lance":
			var way := Vector2.ZERO
			var best := []
			for e in list.slice(0, 8):   # hướng nào xuyên được nhiều con nhất
				var end: Vector2 = at + at.direction_to(e.position) * R * 1.25
				var hit := _near(g, at, R * 1.3, ground).filter(func(q): return Geometry2D.get_closest_point_to_segment(q.position, at, end).distance_to(q.position) < 13.0 + q.r)
				if hit.size() > best.size():
					best = hit
					way = end
			if best.size() < 2 and not best[0].def.get("big", false):
				return false
			g.fx.sunbeam(at, way)
			for e in best:
				e.hurt(val * k, "sun", 0.0, {"cause": "burn", "from": at, "by": tw})
			g.sfx.play("zap", 0.0, 0.05)
		"focus":
			if tw.beams.is_empty() or not tw.beams.any(func(q): return is_instance_valid(q.e) and q.e.hp > 120.0):
				return false
			tw.rush_t = val
			g.fx.burst(at, Color("#ffd95a"), 16, 110.0, 1.7)
			g.sfx.play("mage_cast", 0.0, 0.05)
	return true
