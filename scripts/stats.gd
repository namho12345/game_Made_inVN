extends RefCounted
## Thống kê một ván: số quái đã giết và sát thương của từng nguồn. Chỉ ghi, luật chơi không đọc lại nên không đổi diễn biến ván.
## Nguồn là khóa `by` trong tham số how của enemy.hurt(): trụ, tướng, lính, hoặc tên phép ("meteor"...).

const Tower = preload("res://scripts/tower.gd")

const SPELLS := {"meteor": "Mưa thiên thạch", "reinf": "Dân quân", "lava": "Đá núi lửa", "sky": "Sét trời"}

var kills := 0
## Khóa nguồn -> {"name", "icon", "dmg"}. Trụ bán rồi thì số vẫn nằm lại đây.
var sources := {}
## Sát thương không rõ nguồn: phải luôn là 0, khác 0 nghĩa là có chỗ gọi hurt() quên khóa `by`.
var lost := {"name": "", "icon": "", "dmg": 0.0}
## Các loại trụ đã xây, số lần dùng phép chung, số lần tướng ngất (cho thành tựu).
var built := {}
var spells := 0
var faints := 0
## Loại quái -> số mạng đã mất vì nó lọt vào thành.
var leaks := {}


## Dòng thống kê của một nguồn. Giữ dòng này thay cho trụ thì trụ bán đi, đạn còn bay vẫn tính đúng chỗ.
func of(by) -> Dictionary:
	if by is Dictionary:
		return by
	if by is String:
		return _row(by, SPELLS.get(by, by), by)
	if by == null or not is_instance_valid(by):
		return lost
	if by is Tower:
		return _row("tru%d" % by.get_instance_id(), by.title(), "%s_%d" % [by.kind, by.look()])
	match by.kind:
		"soldier":
			return of(by.tower)
		"hero":
			return _row(by.hid, by.hdef.name, by.suit())
	return of("reinf")


func _row(key: String, name: String, icon: String) -> Dictionary:
	if not sources.has(key):
		sources[key] = {"dmg": 0.0}
	var q: Dictionary = sources[key]
	q.name = name
	q.icon = icon
	return q


func add(by, amount: float) -> void:
	of(by).dmg += amount


## Ghi nguồn vào các viên đạn trụ `tw` vừa bắn ra (từ viên thứ n trở đi).
func sign_shots(shots: Array, n: int, tw) -> void:
	for i in range(n, shots.size()):
		if not shots[i].has("src"):
			shots[i].src = of(tw)


func leak(kind: String, lives: int) -> void:
	leaks[kind] = leaks.get(kind, 0) + lives


## Loại quái làm mất nhiều mạng nhất, rỗng nếu chưa con nào lọt.
func worst() -> String:
	var out := ""
	for k in leaks:
		if out == "" or leaks[k] > leaks[out]:
			out = k
	return out


func total() -> float:
	return sources.values().reduce(func(a, q): return a + q.dmg, 0.0)


## Nguồn gây nhiều sát thương nhất đứng trước, tối đa n dòng: [{"name", "icon", "dmg", "n"}]. Trụ cùng tên gộp làm một, n là số trụ.
func top(n: int) -> Array:
	var by_name := {}
	for q in sources.values():
		if q.dmg < 0.5:
			continue
		if by_name.has(q.name):
			var o: Dictionary = by_name[q.name]
			o.dmg += q.dmg
			o.n += 1
			o.icon = _higher(o.icon, q.icon)
		else:
			by_name[q.name] = {"name": q.name, "icon": q.icon, "dmg": q.dmg, "n": 1}
	var out := by_name.values()
	out.sort_custom(func(a, b): return a.dmg > b.dmg)
	return out.slice(0, n)


## Trụ cùng tên thì lấy hình cấp cao hơn.
static func _higher(a: String, b: String) -> String:
	return a if a.naturalnocasecmp_to(b) >= 0 else b


static func clock(sec: float) -> String:
	return "%d:%02d" % [int(sec) / 60, int(sec) % 60]
