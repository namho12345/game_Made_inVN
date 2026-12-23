extends RefCounted
## Danh sách màn chơi. Phần lớn do tools/make_levels.py sinh sẵn vào data/levels.json;
## ba màn trùm vẽ tay nằm trong MAPS ở dưới (đợt quái của chúng ở waves.gd). Toạ độ theo mặt phẳng logic 960×640.

const Data = preload("res://scripts/data.gd")
const Waves = preload("res://scripts/waves.gd")
const FILE := "res://data/levels.json"
const ALL_TOWERS := ["archer", "barracks", "mage", "artillery"]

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
		out.append("Đánh đêm")
	if m.gap < Data.WAVE_GAP:
		out.append("Quái tới dồn dập, chỉ nghỉ %d giây" % int(m.gap))
	if m.lives < Data.START_LIVES:
		out.append("Chỉ có %d mạng" % m.lives)
	if m.poor:
		out.append("Ít vàng khởi đầu")
	if m.towers.size() < ALL_TOWERS.size():
		out.append("Chỉ dùng " + ", ".join(m.towers.map(func(k): return Data.TOWERS[k].name)))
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
		m.merge({"night": false, "gap": Data.WAVE_GAP, "lives": Data.START_LIVES, "towers": ALL_TOWERS, "poor": false})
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
	if q.has("gap"):
		m.gap = float(q.gap)
	if q.has("lives"):
		m.lives = int(q.lives)
	if q.has("towers"):
		m.towers = q.towers
	if q.has("poor"):
		m.poor = true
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
]
