extends RefCounted
## Mạng đường của một màn, cho tướng: tướng chỉ đứng và đi trên đường, muốn sang ngả khác thì phải vòng qua chỗ các ngả gặp nhau.

const Data = preload("res://scripts/data.gd")

const STEP := 18.0
## Hai ngả gần nhau chừng này thì coi như chung một chỗ.
const JOIN := 24.0
## Được đứng lệch khỏi giữa đường chừng này, để hai tướng khỏi đứng chồng lên nhau.
const HALF := 16.0
const ROOM := Rect2(15, 40, Data.W - 30, Data.H - 55)

var _paths: Array
var _net := AStar2D.new()


func _init(paths: Array) -> void:
	_paths = paths
	var lanes := []
	for w in paths:
		var lane := []
		var last := -1
		for k in int(w.total / STEP) + 1:
			var p: Vector2 = w.pos_at(k * STEP)
			if not ROOM.has_point(p):
				last = -1
				continue
			var id := _net.get_point_count()
			_net.add_point(id, p)
			if last >= 0:
				_net.connect_points(last, id)
			for other in lanes:
				for q in other:
					if _net.get_point_position(q).distance_to(p) <= JOIN:
						_net.connect_points(q, id)
			lane.append(id)
			last = id
		lanes.append(lane)


## Chỗ đứng được gần p nhất.
func snap(p: Vector2) -> Vector2:
	var best := p
	var bd := INF
	for w in _paths:
		var n: Dictionary = w.nearest(p)
		if n.dist < bd:
			bd = n.dist
			best = w.pos_at(n.d)
	if bd > HALF + 0.1:
		p = best + (p - best) / bd * HALF
	if ROOM.has_point(p) or _net.get_point_count() == 0:
		return p
	return _net.get_point_position(_net.get_closest_point(p))


## Các điểm phải đi qua để tới `to` mà không rời đường.
func route(from: Vector2, to: Vector2) -> Array:
	if _net.get_point_count() == 0 or from.distance_to(to) < STEP * 2.0:
		return [to]
	var out := Array(_net.get_point_path(_net.get_closest_point(from), _net.get_closest_point(to)))
	# điểm đầu, điểm cuối có thể nằm quá đà: bỏ đi cho khỏi quay lui
	if out.size() > 1 and from.distance_to(out[1]) < out[0].distance_to(out[1]) + 4.0:
		out.pop_front()
	if out.size() > 1 and to.distance_to(out[-2]) < out[-1].distance_to(out[-2]) + 4.0:
		out.pop_back()
	out.append(to)
	return out
