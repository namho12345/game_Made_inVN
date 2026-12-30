extends RefCounted
## Ván đang đánh dở: chụp lại toàn bộ trạng thái thành dữ liệu thuần (pack) và bày lại y như lúc chụp (unpack).
## Mọi biến của trụ, quái, quân đều được chép tự động, nên thêm biến mới cho chúng thì không phải sửa gì ở đây.
## Biến trỏ sang thực thể khác được ghi thành số thứ tự, ví dụ {"@": ["quai", 3]}.

const Data = preload("res://scripts/data.gd")
const Levels = preload("res://scripts/levels.gd")
const Heroes = preload("res://scripts/heroes.gd")
const Tower = preload("res://scripts/tower.gd")
const Enemy = preload("res://scripts/enemy.gd")
const Unit = preload("res://scripts/unit.gd")
const Dare = preload("res://scripts/dare.gd")

## Đổi cách ghi, hoặc đổi luật tới mức ván cũ không đánh tiếp được, thì tăng số này: ván lưu từ bản trước sẽ bị bỏ.
const VERSION := 1
## Biến của ván (game.gd) được chép nguyên.
const GAME := ["gold", "lives", "wave", "t", "countdown", "cd", "speed", "old_best", "erupt_t", "storm_t", "felled", "spawn_queue", "_summoned", "projectiles", "clouds", "traps", "horn_t", "horn_k", "pools", "graves", "luck", "lucky", "retried"]
const STATS := ["kills", "built", "spells", "faints", "leaks"]
## Biến không chép: dựng lại được từ dữ liệu game, hoặc chỉ để vẽ.
const SKIP := ["game", "path", "def", "hdef", "slot", "rage", "hits", "end", "e", "q"]

static var _names := {}   # script -> tên các biến phải chép

var _where := {}   # id thực thể -> [nhóm, số thứ tự]
var _rows := []    # các dòng thống kê: [khóa, dòng]
var _lists := {}   # nhóm -> thực thể, dùng lúc bày lại


static func pack(g) -> Dictionary:
	return new()._pack(g)


static func unpack(g, q: Dictionary) -> void:
	new()._unpack(g, q)


## Dấu nhận dạng của màn: đường đi, ô xây hay các đợt quái đổi thì ván cũ không còn khớp nữa.
static func mark(m: Dictionary) -> String:
	return var_to_str([m.paths, m.slots, m.waves, m.lives] + ([m.graves] if m.has("graves") else [])).md5_text()


## Ván đã lưu có còn chơi tiếp được với bản game này không.
static func usable(q: Dictionary) -> bool:
	if q.get("version") != VERSION or not q.get("mode") in ["", "hard", "endless", "daily", "hunt"]:
		return false
	var i := Levels.index_of(str(q.get("id")))
	return i >= 0 and q.get("mark") == mark(Dare.board(i, q.mode, q.get("dare", {}))) \
		and q.towers.all(func(x): return Data.TOWERS.has(x.kind)) and q.enemies.all(func(x): return Data.ENEMIES.has(x.kind)) \
		and q.units.all(func(x): return x.kind != "hero" or Heroes.HEROES.has(x.hid))


# ---------------------------------------------------------------- chụp

func _pack(g) -> Dictionary:
	# vừa chết thì tiền, điểm đã tính xong rồi, chỉ còn chờ dọn: không ghi nữa
	var foes: Array = g.enemies.filter(func(e): return not e.dead)
	var men: Array = g.units.filter(func(u): return not (u.dead and u.kind == "reinf"))
	_number("quai", foes)
	_number("tru", g.towers)
	_number("quan", men)
	var st = g.stats
	var sold := 0
	for k in st.sources:
		var key: String = k
		if k.begins_with("tru") or k.begins_with("cu"):   # khóa của trụ theo mã thực thể, lần mở game sau mã khác
			var id := int(k.substr(3)) if k.begins_with("tru") else 0
			if _where.has(id):
				key = "@%d" % _where[id][1]
			else:
				key = "cu%d" % sold
				sold += 1
		_rows.append([key, st.sources[k]])
	_rows.append(["", st.lost])
	var m: Dictionary = g.base()
	var q := {"version": VERSION, "id": m.id, "mark": mark(m), "mode": g.mode, "dare": g.dare, "kit": g.kit, "flood": g.view.flood, "game": {}, "stats": {}}
	for k in GAME:
		q.game[k] = _out(g.get(k))
	for k in STATS:
		q.stats[k] = _out(st.get(k))
	q.rows = _rows.map(func(r): return [r[0], r[1].duplicate()])
	q.towers = g.towers.map(func(tw): return _fields(tw).merged({"slot": g.slots.find(tw.slot)}))
	q.enemies = foes.map(func(e):
		var x := _fields(e).merged({"path": g.paths.find(e.path)})
		if e.rage != null:
			x.rage = _fields(e.rage)
		return x)
	q.units = men.map(_fields)
	return q


func _number(group: String, list: Array) -> void:
	for i in list.size():
		_where[list[i].get_instance_id()] = [group, i]


func _fields(o) -> Dictionary:
	var out := {}
	for k in _vars(o):
		out[k] = _out(o.get(k))
	return out


static func _vars(o) -> Array:
	var s = o.get_script()
	if not _names.has(s):
		var list := []
		for p in o.get_property_list():
			if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and not SKIP.has(p.name):
				list.append(p.name)
		if o is Node2D:
			list.append("position")
		_names[s] = list
	return _names[s]


func _out(v):
	match typeof(v):
		TYPE_OBJECT:
			if not is_instance_valid(v) or not _where.has(v.get_instance_id()):
				return null
			return {"@": _where[v.get_instance_id()]}
		TYPE_DICTIONARY:
			if v.has("icon") and v.has("dmg"):   # dòng thống kê: phải trỏ đúng dòng đó chứ không chép ra dòng mới
				for r in _rows:
					if is_same(r[1], v):
						return {"@": ["dong", r[0]]}
			var out := {}
			for k in v:
				if not k is String or k != "node":   # hình 3D của viên đạn
					out[k] = _out(v[k])
			return out
		TYPE_ARRAY:
			var out := []
			for x in v:
				var y = _out(x)
				if y != null or typeof(x) != TYPE_OBJECT:   # con quái trong danh sách đã chết thì bỏ hẳn
					out.append(y)
			return out
	return v


# ---------------------------------------------------------------- bày lại

## Ván mới của đúng màn đó đã bày xong (game.new_game).
func _unpack(g, q: Dictionary) -> void:
	g._clear_entities()
	_lists = {"tru": [], "quai": [], "quan": [], "dong": {}}
	# dựng đủ mọi thực thể trước, rồi mới chép biến, vì chúng trỏ qua lại lẫn nhau
	for x in q.towers:
		var tw = Tower.new()
		tw.setup(g, x.kind, g.slots[x.slot])
		g.slots[x.slot].tower = tw
		g.towers.append(tw)
		g.entities.add_child(tw)
		_lists.tru.append(tw)
	for x in q.enemies:
		var e = Enemy.new()
		e.setup(g, x.kind, 1.0, x.path)
		g.enemies.append(e)
		g.entities.add_child(e)
		_lists.quai.append(e)
	g.heroes = []
	for x in q.units:
		var u = Unit.new()
		match x.kind:
			"soldier":
				u.setup_soldier(g, _in(x.tower), x.idx)
			"hero":
				u.setup_hero(g, x.hid, x.position)
				g.heroes.append(u)
			_:
				u.setup_reinf(g, x.position)
		g.add_unit(u)
		_lists.quan.append(u)
	var st = g.stats
	for r in q.rows:
		var key: String = r[0]
		var row: Dictionary = r[1].duplicate()
		if key == "":
			st.lost = row
		else:
			st.sources["tru%d" % _lists.tru[int(key.substr(1))].get_instance_id() if key.begins_with("@") else key] = row
		_lists.dong[key] = row
	for k in STATS:
		if q.stats.has(k):
			st.set(k, _in(q.stats[k]))
	for k in GAME:
		if q.game.has(k):   # ván lưu từ bản cũ chưa có mồ hoang
			g.set(k, _in(q.game[k]))
	for k in Data.ABIL:   # ván lưu từ bản cũ chưa có chiêu mới
		if not g.cd.has(k):
			g.cd[k] = 0.0
	for i in q.towers.size():
		_fill(_lists.tru[i], q.towers[i])
	for i in q.enemies.size():
		_fill(_lists.quai[i], q.enemies[i])
		if q.enemies[i].has("rage"):
			_fill(_lists.quai[i].rage, q.enemies[i].rage)
	for i in q.units.size():
		_fill(_lists.quan[i], q.units[i])
		if q.units[i].kind == "hero":   # ván lưu từ bản cũ có thể để tướng đứng ngoài đường
			_lists.quan[i].home = g.road.snap(_lists.quan[i].home)
	g._extend_waves()
	g.view.flood = q.flood


func _fill(o, x: Dictionary) -> void:
	for k in _vars(o):
		if x.has(k):
			o.set(k, _in(x[k]))


func _in(v):
	if v is Dictionary:
		if v.size() == 1 and v.has("@"):
			return _lists[v["@"][0]][v["@"][1]]
		var out := {}
		for k in v:
			out[k] = _in(v[k])
		return out
	if v is Array:
		return v.map(_in)
	return v
