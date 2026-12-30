extends RefCounted
## Danh sách màn chơi. Phần lớn do tools/make_levels.py sinh sẵn vào data/levels.json;
## sáu màn trùm vẽ tay nằm trong MAPS ở dưới (đợt quái của chúng ở waves.gd). Toạ độ theo mặt phẳng logic 960×640.

const Lang = preload("res://scripts/lang.gd")
const Data = preload("res://scripts/data.gd")
const Waves = preload("res://scripts/waves.gd")
const FILE := "res://data/levels.json"
const ALL_TOWERS := ["archer", "barracks", "mage", "artillery", "drum", "poison", "spike", "kite", "wheel", "mirror"]

static var _list: Array = []
static var _regions: Array = []


static func count() -> int:
	_read()
	return _list.size()


## Các vùng: {"name", "theme", "levels": [số thứ tự màn]}.
static func regions() -> Array:
	_read()
	return _regions


## Mọi thứ về một màn: đường, ô tháp, đợt quái, vàng, độ trâu và luật riêng.
static func get_level(i: int) -> Dictionary:
	_read()
	return _list[i]


static func index_of(id: String) -> int:
	_read()
	for i in _list.size():
		if _list[i].id == id:
			return i
	return -1


## Luật riêng của màn, viết thành chữ. Rỗng nếu là màn bình thường.
static func rules(m: Dictionary) -> Array:
	var out := []
	if m.night:
		out.append(Lang.t("Ban đêm"))
	if m.storm:
		out.append(Lang.t("Mưa giông, sét đánh quái"))
	if m.has("graves"):
		out.append(Lang.t("%d mồ hoang") % m.graves.at.size())
	if m.has("flood"):
		out.append(Lang.t("Nước ngập %s") % Lang.t(m.flood.name))
	if m.has("erupt"):
		out.append(Lang.t("Núi lửa phun"))
	if m.fog:
		out.append(Lang.t("Sương mù, trụ nhìn gần hơn %d%%") % roundi((1.0 - Data.FOG) * 100))
	if m.gap < Data.WAVE_GAP:
		out.append(Lang.t("Nghỉ %d giây giữa các đợt") % int(m.gap))
	if m.lives < Data.START_LIVES:
		out.append(Lang.t("%d mạng") % m.lives)
	if m.poor:
		out.append(Lang.t("Ít vàng"))
	var off := banned(m)
	if not off.is_empty():
		out.append(Lang.t("Khóa %s") % ", ".join(off.map(func(k): return Lang.t(Data.TOWERS[k].name))))
	return out


## Trụ bị cấm riêng ở màn này: màn trước đó đã cho dùng rồi mà màn này lại không.
static func banned(m: Dictionary) -> Array:
	if m.has("dare"):   # thử thách tự nói luật của nó
		return []
	return ALL_TOWERS.filter(func(k): return not m.towers.has(k) and opens_at(k) < m.num - 1)


## Màn đầu tiên (từ 0) cho dùng loại trụ này.
static func opens_at(kind: String) -> int:
	_read()
	for i in _list.size():
		if _list[i].towers.has(kind):
			return i
	return _list.size()


## Các loại trụ có tới vùng r (từ 0): màn không ghi "towers" thì được dùng chừng này.
static func towers_in(r: int) -> Array:
	return ALL_TOWERS.filter(func(k): return Data.TOWERS[k].get("from", 0) <= r)


## Chiêu dùng được ở màn m.
static func spells_in(m: Dictionary) -> Array:
	if m.get("bare", false):
		return []
	return Data.ABIL.keys().filter(func(k): return Data.ABIL[k].from <= m.num)


## Các loại quái sẽ ra ở màn m và số con, kể cả con chui từ mồ: {loại: số con}. Con được gọi thêm, tách ra thì số con là 0.
static func foes(m: Dictionary) -> Dictionary:
	var out := {}
	for w in m.waves:
		for g in w:
			out[g.t] = out.get(g.t, 0) + int(g.n)
	if m.has("graves"):
		for k in m.graves.who:
			out[k] = out.get(k, 0) + m.graves.at.size() * m.graves.waves.size()
	for k in out.keys():
		var d: Dictionary = Data.ENEMIES[k]
		for q in [d.get("summon", []), d.get("split", [])]:
			if not q.is_empty() and not out.has(q[0]):
				out[q[0]] = 0
	return out


## Loại nhà kind có khắc loại quái foe không, suy thẳng từ chỉ số.
static func counters(kind: String, foe: String) -> bool:
	var d: Dictionary = Data.ENEMIES[foe]
	var air: bool = d.get("flying", false)
	match kind:
		"archer":
			return air or d.mres >= 0.5
		"barracks":
			return not air and (d.spd >= 60.0 or d.has("ward"))
		"mage":
			return d.armor >= 0.4 or d.has("dodge")
		"artillery":
			return not air and (d.has("ward") or (d.hp <= 40.0 and d.armor < 0.4) or d.has("split"))
		"poison":
			return d.has("regen") or d.has("heal") or (not air and d.hp >= 250.0 and not d.get("boss", false))
		"spike":
			return d.has("dig") or d.has("split") or (not air and d.has("summon") and not d.get("boss", false)) or (not air and d.spd >= 55.0 and d.hp <= 100.0 and not d.has("dodge"))
		"kite":
			return air
		"wheel":
			return d.get("fireproof", false) or d.has("ram")
		"mirror":
			return d.get("boss", false) or d.has("ward") or d.hp >= 400.0
	return false


## Loại quái này đáng lo chừng nào: vừa đông vừa trâu thì càng đáng lo.
static func _threat(foe: String, n: int) -> float:
	return sqrt(maxf(n, 1.0) * minf(Data.ENEMIES[foe].hp, 600.0))


## Nhà khắc được loại quái foe trong các nhà dùng được: những loại chưa mang theo trước, mang đủ rồi thì chính những loại đang mang. [danh sách, đã mang chưa]
static func answer(foe: String, all: Array, had: Array) -> Array:
	var good := all.filter(func(k): return counters(k, foe))
	var new := good.filter(func(k): return not had.has(k))
	return [new, false] if not new.is_empty() else [good, true]


## Bộ nhà nên mang vào màn m: nhà nào khắc được nhiều quái của màn thì lấy trước.
static func advise(m: Dictionary) -> Array:
	var foe := foes(m)
	var all := 0.0
	for e in foe:
		all += _threat(e, foe[e])
	var score := {}
	for k in m.towers:
		score[k] = {"archer": 0.4, "barracks": 0.5, "mage": 0.42, "artillery": 0.2, "drum": 0.1, "poison": 0.08}.get(k, 0.0)
		for e in foe:
			if counters(k, e):
				score[k] += _threat(e, foe[e]) / all
		if k == "mirror" and m.boss:   # trùm đứng lâu trong tầm, tia nắng kịp mạnh hết cỡ
			score[k] += 0.5
		if k == "kite":   # chỉ đáng mang khi quái bay kéo tới cả đàn
			for e in foe:
				if Data.ENEMIES[e].get("flying", false):
					score[k] += foe[e] / 75.0
	var out: Array = m.towers.duplicate()
	out.sort_custom(func(a, b): return score[a] > score[b])
	out = out.slice(0, Data.MAX_HOUSES)
	return m.towers.filter(func(k): return out.has(k))


## Bộ đồ hợp lệ cho màn m từ bộ người chơi từng chọn; chưa chọn bao giờ hoặc thứ đó không còn dùng được thì lấy bộ gợi ý.
static func kit(m: Dictionary, was = null) -> Dictionary:
	var can := spells_in(m)
	var out := {"towers": advise(m), "spells": can.slice(0, Data.MAX_SPELLS)}
	if was is Dictionary:
		for q in [["towers", m.towers, Data.MAX_HOUSES], ["spells", can, Data.MAX_SPELLS]]:
			var got = was.get(q[0])
			if got is Array:
				var ok: Array = q[1].filter(func(k): return got.has(k)).slice(0, q[2])
				if not ok.is_empty():
					out[q[0]] = ok
	return out


static func _v(q) -> Vector2:
	return Vector2(q[0], q[1])


static func _read() -> void:
	if not _list.is_empty():
		return
	var d: Dictionary = load(FILE).data
	for r in d.regions:
		_regions.append({"name": r.name, "theme": int(r.theme), "levels": []})
	for q in d.levels:
		var r: int = int(q.region)
		var m: Dictionary
		if q.has("made"):
			var k := int(q.made)
			m = MAPS[k].duplicate()
			m.merge({"made": k, "waves": Waves.WAVES[k], "gold": Waves.START_GOLD[k], "hp": Waves.HP_MUL[k], "hp_step": Waves.HP_STEP[k]})
		else:
			m = _from_json(q)
		m.merge({"night": false, "storm": false, "gap": Data.WAVE_GAP, "lives": Data.START_LIVES, "towers": towers_in(r), "poor": false, "fog": false})
		m.boss = m.waves.any(func(w): return w.any(func(g): return Data.ENEMIES[g.t].get("boss", false)))
		m.id = q.id
		m.region = r
		m.theme = _regions[r].theme
		_regions[r].levels.append(_list.size())
		m.num = _list.size() + 1
		_list.append(m)


## JSON chỉ có số thực và mảng: đổi về Vector2 và số nguyên cho đúng kiểu game cần.
static func _from_json(q: Dictionary) -> Dictionary:
	var m := {"made": -1, "name": q.name, "desc": q.desc, "gold": int(q.gold), "hp": float(q.hp), "hp_step": 0.05,
		"paths": q.paths.map(func(p): return p.map(_v)), "slots": q.slots.map(_v), "hero": _v(q.hero),
		"water": q.water.map(func(w): return [_v(w[0]), _v(w[1]), float(w[2])]),
		"gate": [_v(q.gate[0]), float(q.gate[1])], "bridges": q.bridges.map(_v)}
	m.waves = q.waves.map(func(w): return w.map(func(g):
		var o := {"t": g.t, "n": int(g.n), "i": float(g.i), "d": float(g.d)}
		var p = g.get("p", 0)
		o.p = p.map(func(x): return int(x)) if p is Array else int(p)
		return o))
	if q.has("night"):
		m.night = true
	if q.has("storm"):
		m.storm = true
	if q.has("graves"):
		m.graves = {"at": q.graves.at.map(_v), "waves": q.graves.waves.map(func(w): return int(w)), "who": q.graves.who}
	if q.has("gap"):
		m.gap = float(q.gap)
	if q.has("lives"):
		m.lives = int(q.lives)
	if q.has("towers"):
		m.towers = q.towers
	if q.has("poor"):
		m.poor = true
	if q.has("fog"):
		m.fog = true
	if q.has("flood"):
		m.ford = q.ford.map(_v)
		m.flood = {"lane": int(q.flood.lane), "to": int(q.flood.to), "waves": q.flood.waves.map(func(w): return int(w)), "name": q.flood.name, "alt": q.flood.alt}
	if q.has("erupt"):
		m.erupt = q.erupt.duplicate()
		m.erupt.n = int(m.erupt.n)
	return m


const MAPS := [
	{
		"name": "Ruộng Bậc Thang", "theme": 0,
		"desc": "Thung lũng lúa chín, bốn ngả đường làng đổ về một cổng.",
		"paths": [[
			Vector2(-40, 150), Vector2(180, 150), Vector2(260, 230), Vector2(260, 380),
			Vector2(340, 460), Vector2(520, 460), Vector2(600, 380), Vector2(600, 230),
			Vector2(680, 150), Vector2(820, 150), Vector2(880, 210), Vector2(880, 665)],
			# từ phía tây nam, nhập vào đường chính ở khúc dưới
			[Vector2(-40, 500), Vector2(200, 500), Vector2(340, 460), Vector2(520, 460), Vector2(600, 380), Vector2(600, 230), Vector2(680, 150), Vector2(820, 150), Vector2(880, 210), Vector2(880, 665)],
			# từ núi phía bắc xuống
			[Vector2(560, -210), Vector2(560, 30), Vector2(680, 150), Vector2(820, 150), Vector2(880, 210), Vector2(880, 665)],
			# lối tắt men theo ruộng phía nam
			[Vector2(-40, 500), Vector2(200, 500), Vector2(340, 460), Vector2(520, 460), Vector2(600, 555), Vector2(880, 555), Vector2(880, 665)]],
		"slots": [
			Vector2(120, 88), Vector2(120, 215), Vector2(190, 330), Vector2(330, 300),
			Vector2(430, 392), Vector2(430, 530), Vector2(530, 300), Vector2(670, 300),
			Vector2(750, 88), Vector2(750, 222), Vector2(800, 340), Vector2(800, 480),
			Vector2(110, 425), Vector2(240, 565), Vector2(690, 480), Vector2(480, 80)],
		"hero": Vector2(365, 462),
		# sông hồ: mỗi đoạn nối hai điểm, bán kính r
		"water": [[Vector2(405, 195), Vector2(450, 200), 42.0]],
		"gate": [Vector2(880, 600), 0.0], "bridges": [],
	},
	{
		"name": "Rừng Tre Sông Vắng", "theme": 1,
		"night": true, "graves": {"at": [Vector2(519, 134), Vector2(616, 555), Vector2(266, 129)], "waves": [3, 6, 9, 12], "who": ["goblin", "goblin", "goblin"]},
		"desc": "Sông cắt ngang rừng tre, giặc qua hai cây cầu và tràn từ núi xuống.",
		"paths": [[
			Vector2(-40, 480), Vector2(150, 480), Vector2(230, 400), Vector2(230, 240),
			Vector2(310, 160), Vector2(470, 160), Vector2(550, 240), Vector2(550, 400),
			Vector2(630, 480), Vector2(740, 480), Vector2(810, 410), Vector2(810, 330),
			Vector2(850, 290), Vector2(1000, 290)],
			# rẽ xuống cầu dưới
			[Vector2(-40, 480), Vector2(150, 480), Vector2(230, 545), Vector2(540, 545), Vector2(630, 480), Vector2(740, 480), Vector2(810, 410), Vector2(810, 330), Vector2(850, 290), Vector2(1000, 290)],
			# từ núi phía bắc, bên này sông
			[Vector2(650, -210), Vector2(650, 80), Vector2(550, 240), Vector2(550, 400), Vector2(630, 480), Vector2(740, 480), Vector2(810, 410), Vector2(810, 330), Vector2(850, 290), Vector2(1000, 290)]],
		"slots": [
			Vector2(128, 410), Vector2(100, 545), Vector2(168, 300), Vector2(300, 335),
			Vector2(308, 253), Vector2(466, 250), Vector2(480, 92), Vector2(612, 330),
			Vector2(484, 350), Vector2(700, 412), Vector2(690, 560), Vector2(742, 330), Vector2(880, 380),
			Vector2(310, 470), Vector2(505, 470), Vector2(730, 110), Vector2(665, 205)],
		"hero": Vector2(300, 175),
		"water": [[Vector2(430, -420), Vector2(400, 20), 30.0], [Vector2(400, 20), Vector2(390, 200), 30.0],
			[Vector2(390, 200), Vector2(402, 420), 31.0], [Vector2(402, 420), Vector2(440, 620), 34.0], [Vector2(440, 620), Vector2(400, 920), 40.0]],
		"gate": [Vector2(925, 290), 1.0], "bridges": [Vector2(391, 160), Vector2(424, 545)],
	},
	{
		"name": "Đỉnh Sương Tuyết", "theme": 2,
		"night": true, "graves": {"at": [Vector2(368, 357), Vector2(423, 172), Vector2(528, 463)], "waves": [3, 6, 9, 12], "who": ["goblin", "goblin", "orc"]},
		"desc": "Bốn ngả đường núi nhập làm một. Phải giữ mọi phía.",
		"paths": [[
			Vector2(-40, 140), Vector2(160, 140), Vector2(240, 220), Vector2(240, 330),
			Vector2(320, 410), Vector2(480, 410), Vector2(600, 410), Vector2(660, 470),
			Vector2(760, 470), Vector2(830, 400), Vector2(830, 300), Vector2(890, 240), Vector2(1000, 240)],
			[Vector2(700, -210), Vector2(700, 110), Vector2(640, 170), Vector2(500, 170),
			Vector2(440, 230), Vector2(440, 350), Vector2(500, 410), Vector2(600, 410), Vector2(660, 470),
			Vector2(760, 470), Vector2(830, 400), Vector2(830, 300), Vector2(890, 240), Vector2(1000, 240)],
			# từ thung lũng phía nam lên
			[Vector2(330, 850), Vector2(330, 500), Vector2(320, 410), Vector2(480, 410), Vector2(600, 410), Vector2(660, 470), Vector2(760, 470), Vector2(830, 400), Vector2(830, 300), Vector2(890, 240), Vector2(1000, 240)],
			# đèo tây bắc, nhập vào ngả thứ nhất
			[Vector2(330, -210), Vector2(330, 110), Vector2(240, 220), Vector2(240, 330), Vector2(320, 410), Vector2(480, 410), Vector2(600, 410), Vector2(660, 470), Vector2(760, 470), Vector2(830, 400), Vector2(830, 300), Vector2(890, 240), Vector2(1000, 240)]],
		"slots": [
			Vector2(110, 205), Vector2(168, 292), Vector2(315, 318), Vector2(370, 245),
			Vector2(250, 442), Vector2(400, 477), Vector2(520, 250), Vector2(555, 102),
			Vector2(530, 340), Vector2(762, 110), Vector2(645, 345), Vector2(580, 482),
			Vector2(752, 385), Vector2(905, 352), Vector2(766, 296),
			Vector2(412, 570), Vector2(405, 108), Vector2(245, 108)],
		"hero": Vector2(430, 412),
		"water": [[Vector2(110, 540), Vector2(170, 560), 46.0]],
		"gate": [Vector2(925, 240), 1.0], "bridges": [],
	},
	{
		"name": "Đầm Lầy U Minh", "theme": 3,
		"desc": "Nước dâng rồi rút. Lúc ngập, quái bỏ lối tắt mà đi vòng.",
		"paths": [
			# ngả bắc, luôn khô
			[Vector2(-40, 150), Vector2(150, 150), Vector2(240, 85), Vector2(480, 85), Vector2(590, 150), Vector2(660, 215), Vector2(740, 260), Vector2(830, 260), Vector2(880, 320), Vector2(1000, 320)],
			# lối giữa, lội qua bùn giữa hai đầm
			[Vector2(-40, 150), Vector2(150, 150), Vector2(230, 230), Vector2(330, 300), Vector2(500, 300), Vector2(640, 330), Vector2(740, 260), Vector2(830, 260), Vector2(880, 320), Vector2(1000, 320)],
			# ngả tây nam
			[Vector2(-40, 470), Vector2(150, 470), Vector2(240, 545), Vector2(470, 545), Vector2(570, 480), Vector2(640, 400), Vector2(640, 330), Vector2(740, 260), Vector2(830, 260), Vector2(880, 320), Vector2(1000, 320)],
			# từ rừng đước phía nam lên
			[Vector2(770, 850), Vector2(770, 560), Vector2(740, 470), Vector2(640, 400), Vector2(640, 330), Vector2(740, 260), Vector2(830, 260), Vector2(880, 320), Vector2(1000, 320)]],
		"slots": [
			Vector2(130, 88), Vector2(130, 220), Vector2(190, 295), Vector2(285, 184), Vector2(235, 444), Vector2(145, 548),
			Vector2(305, 484), Vector2(450, 484), Vector2(535, 236), Vector2(575, 380), Vector2(618, 262), Vector2(650, 488),
			Vector2(685, 566), Vector2(690, 156), Vector2(765, 188), Vector2(765, 344), Vector2(835, 388), Vector2(870, 200)],
		"hero": Vector2(640, 345),
		"water": [[Vector2(370, 212), Vector2(455, 212), 36.0], [Vector2(375, 395), Vector2(470, 392), 44.0], [Vector2(80, 330), Vector2(130, 345), 40.0],
			[Vector2(900, 520), Vector2(960, 560), 46.0], [Vector2(850, 60), Vector2(960, 20), 50.0]],
		"gate": [Vector2(925, 320), 1.0], "bridges": [],
		# ford: đoạn đường thấp. flood: ngả nào ngập, quái đổi sang ngả nào, ngập ở những đợt nào.
		"ford": [Vector2(345, 300), Vector2(480, 300)],
		"flood": {"lane": 1, "to": 0, "waves": [3, 4, 7, 8, 11, 12, 14], "name": "lối giữa", "alt": "ngả phía bắc"},
	},
	{
		"name": "Hoả Diệm Sơn", "theme": 4,
		"desc": "Núi lửa phun đá xuống đường. Quái trúng đau, lính cũng đau.",
		"paths": [
			[Vector2(1000, 140), Vector2(800, 140), Vector2(720, 210), Vector2(720, 330), Vector2(630, 400), Vector2(470, 400), Vector2(390, 330), Vector2(390, 220), Vector2(300, 150), Vector2(190, 150), Vector2(120, 215), Vector2(80, 300), Vector2(-40, 300)],
			# từ đông nam
			[Vector2(1000, 510), Vector2(780, 510), Vector2(630, 400), Vector2(470, 400), Vector2(390, 330), Vector2(390, 220), Vector2(300, 150), Vector2(190, 150), Vector2(120, 215), Vector2(80, 300), Vector2(-40, 300)],
			# từ khe núi phía nam
			[Vector2(440, 850), Vector2(440, 560), Vector2(340, 500), Vector2(220, 500), Vector2(150, 420), Vector2(80, 300), Vector2(-40, 300)],
			# lối tắt từ miệng núi xuống
			[Vector2(500, -210), Vector2(500, 60), Vector2(390, 220), Vector2(300, 150), Vector2(190, 150), Vector2(120, 215), Vector2(80, 300), Vector2(-40, 300)]],
		"slots": [
			Vector2(75, 172), Vector2(75, 420), Vector2(120, 104), Vector2(170, 256), Vector2(200, 88), Vector2(265, 232),
			Vector2(290, 88), Vector2(345, 400), Vector2(380, 118), Vector2(415, 440), Vector2(460, 304), Vector2(465, 220),
			Vector2(495, 468), Vector2(600, 464), Vector2(615, 336), Vector2(670, 508), Vector2(735, 400), Vector2(830, 224)],
		"hero": Vector2(390, 300),
		"water": [[Vector2(640, -420), Vector2(620, 60), 26.0], [Vector2(620, 60), Vector2(560, 240), 30.0], [Vector2(560, 240), Vector2(545, 275), 44.0],
			[Vector2(880, 320), Vector2(930, 340), 46.0], [Vector2(250, 330), Vector2(265, 345), 42.0]],
		"gate": [Vector2(35, 300), -1.0], "bridges": [],
		# every: bao nhiêu giây phun một lần, n: số tảng đá, warn: báo trước mấy giây
		"erupt": {"every": 26.0, "n": 5, "warn": 2.6, "r": 52.0, "dmg": [70, 9], "ally": 38.0},
	},
	{
		"name": "Cây Đa Ngàn Năm", "theme": 5, "fog": true,
		"night": true, "graves": {"at": [Vector2(496, 97), Vector2(277, 248), Vector2(782, 453)], "waves": [3, 6, 9, 12], "who": ["corpse", "goblin", "corpse"]},
		"desc": "Bốn lối vòng quanh gốc đa khổng lồ. Mộc Tinh ở ngay trong đó.",
		"paths": [
			# vòng phía bắc gốc đa
			[Vector2(-40, 150), Vector2(590, 150), Vector2(640, 200), Vector2(640, 390), Vector2(590, 440), Vector2(530, 440), Vector2(480, 490), Vector2(480, 665)],
			# vòng phía tây
			[Vector2(-40, 150), Vector2(280, 150), Vector2(330, 200), Vector2(330, 390), Vector2(380, 440), Vector2(430, 440), Vector2(480, 490), Vector2(480, 665)],
			# từ rừng phía đông
			[Vector2(1000, 180), Vector2(860, 180), Vector2(790, 250), Vector2(790, 370), Vector2(720, 440), Vector2(590, 440), Vector2(530, 440), Vector2(480, 490), Vector2(480, 665)],
			# từ đèo phía bắc xuống
			[Vector2(760, -210), Vector2(760, 70), Vector2(640, 200), Vector2(640, 390), Vector2(590, 440), Vector2(530, 440), Vector2(480, 490), Vector2(480, 665)]],
		"slots": [
			Vector2(228, 218), Vector2(704, 344), Vector2(739, 197), Vector2(123, 218), Vector2(431, 372), Vector2(585, 505),
			Vector2(641, 92), Vector2(858, 288), Vector2(571, 365), Vector2(375, 505), Vector2(837, 113), Vector2(697, 505),
			Vector2(270, 428), Vector2(830, 421), Vector2(396, 225), Vector2(571, 225)],
		"hero": Vector2(420, 440),
		"water": [[Vector2(165, 330), Vector2(215, 345), 44.0], [Vector2(905, 500), Vector2(950, 540), 44.0]],
		"gate": [Vector2(480, 600), 0.0], "bridges": [],
	},
]
