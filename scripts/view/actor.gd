extends Node3D
## Một nhân vật trên cảnh 3D: xoay người mượt, chuyển động tác hoà nhau, chớp trắng và giật khi trúng đòn, ngã theo nguyên nhân rồi chìm dần.
## Người dùng khung xương KayKit (models/cast/rig.scn); thú có xương riêng: sói wolf.gd, dơi bat.gd, thuồng luồng serpent.gd.

const Cast = preload("res://scripts/view/cast.gd")
const Beast = preload("res://scripts/view/beast.gd")
const Serpent = preload("res://scripts/view/serpent.gd")
const Wisp = preload("res://scripts/view/wisp.gd")
const Wolf = preload("res://scripts/view/wolf.gd")
const Bat = preload("res://scripts/view/bat.gd")
const V = preload("res://scripts/view/view3d.gd")
const Moves = preload("res://scripts/view/moves.gd")
const MOVES = Moves.MOVES

## Cỡ chung của mọi nhân vật ngoài trận.
const SIZE := 0.72
## To xác: đòn thường không xô nổi, vụ nổ chỉ hất nhẹ.
const BIG := ["king", "ogre", "chief", "golem", "treant"]
const BIG_FALLS := {"king": ["fall_apart", "fall_apart2", "fall_knees", "fall_knees2", "death_s"],
	"ogre": ["fall_timber", "fall_timber2", "fall_sit", "fall_sit2", "fall_stagger"],
	"chief": ["fall_timber", "fall_timber2", "fall_sit", "fall_sit2", "fall_stagger"],
	"golem": ["fall_timber", "fall_timber2", "fall_knees", "fall_drop", "fall_drop2"], "treant": ["fall_timber", "fall_timber2", "fall_stagger"]}
## Tướng ngất: ngã kiểu nào cũng phải nằm ngửa hoặc nghiêng để còn chống tay ngồi dậy được.
const FAINTS := {"hero": ["fall_stagger", "fall_back", "fall_twist"], "hero_nguyet": ["fall_twist2", "fall_drop", "fall_stagger2"],
	"hero_son": ["fall_sit", "fall_stagger", "fall_thrown"], "hero_van": ["fall_sit2", "fall_drop2", "fall_back"], "hero_hac": ["fall_thrown2", "fall_twist", "fall_back2"]}
## Giây trong động tác đứng dậy: bỏ đoạn nằm im đầu.
const GETUP_FROM := 0.12
## Tay cầm khiên thì đỡ đòn thay vì giật người.
const SHIELD := ["orc", "shield", "soldier_1", "soldier_2", "soldier_3", "hero_son"]
## Phần của một vòng chân lúc bàn chân trái đặt hẳn xuống đất; chân phải lệch đúng nửa vòng.
const PLANT := {"walk": 0.05, "walk_c": 0.05, "walk_s": 0.10, "run": 0.17}
## Tốc độ bàn chân trụ lùi về sau khi động tác chạy ở nhịp 1 (đo trên rig.scn, tính cho người cỡ 1): sai số này là trượt chân.
const PACE := {"walk": 0.92 * Cast.LEG, "walk_c": 0.60 * Cast.LEG, "walk_s": 0.72 * Cast.LEG, "run": 4.4 * Cast.LEG}
## Đi bộ nhanh tới mức này (cỡ người mỗi giây) thì phải chạy, chậm hơn mức kia mới đi bộ lại.
const RUN_AT := 3.6
const WALK_AT := 3.2
## Chui khỏi đất: động tác gốc từ giây nào, nhanh mấy lần, giây hai chân chạm đất, giây thôi.
const RISE_FROM := 0.60
const RISE_RATE := 1.45
const RISE_FEET := 1.34
const RISE_END := 1.95
## Nhảy xuống: rơi từ độ cao này trong ngần này giây.
const DROP := 1.5
const FALL := 0.32
## Thú gục xong hẳn sau ngần này giây, từ đó chỉ còn chìm xuống đất.
const BEAST_STILL := 2.1
## Đầu vũ khí luôn cách mặt đất ít nhất từng này mét.
const CLEAR := 0.03
## Cầm nỏ chạy thì mũi nỏ phải chúc lên hẳn, sát đất quá trông như kéo lê.
const CLEAR_BOW := 0.14
## Độ gắt của cú xô người (lò xo tắt dần tới hạn).
const SPRING := 13.0

static var _rig: PackedScene
## Ngẫu nhiên riêng của phần hình, không đụng tới bộ chung của luật chơi.
static var rng := RandomNumberGenerator.new()
static var _last_death := ""
var _last_faint := ""
static var _head_i := -1
static var _spine_i := -1
static var _slots: Array[int] = []
static var _tips := {}     # khoá ngoại hình → [[xương tay cầm, các điểm nhô ra nhất của món đồ, tầm với], ...]

var key := ""
## Bộ đồ đang mặc, tức tên lưới trong models/cast. Khác `key` khi là tướng cấp cao: "hero_2", "hero_3".
var suit := ""
var yaw := 0.0
var scl := 1.0
var beast = null
var body: MeshInstance3D
var anim: AnimationPlayer
var mv: Dictionary
var dying := -1.0
## Đang nằm ngất (tướng): còn tỉnh lại nên không chìm xuống đất.
var fainted := false
## Đếm bàn chân chạm đất; step_side: -1 chân trái, +1 chân phải.
var step_n := 0
var step_side := 1.0
## Con bay đang cách mặt đất bao nhiêu mét (stage đặt), để chết thì rơi vừa tới đất.
var air := 0.0
## Tuỳ chọn: hàm (toạ độ logic) → độ cao mặt đất, để xác văng lên bờ dốc vẫn nằm đúng mặt đất.
var floor_at := Callable()
var _busy := 0.0
## Khi quá đông, dáng người chỉ tính lại mỗi hai khung hình (vị trí vẫn mượt từng khung).
static var thrift := false
## Màn hình chạy trên 60 hình mỗi giây: dáng người cũng tính hai khung một lần, tức vẫn 45 tới 60 lần mỗi giây, chip đỡ một nửa việc.
static var swift := false
var _lag := 0.0
var _odd := rng.randi() % 2 == 0
var _walk := 0.0
var _flash := 0.0
var _born := 0.0
var _sk: Skeleton3D
var _big := false
var _hero := false
var _still := 0.0          # khựng hình
var _foot := -1
var _gait := "walk"        # kiểu bước đang dùng
var _walk_len := 1.0
var _rate := 0.0
# trúng đòn
var _push := Vector2.ZERO  # độ lệch hình đang có (mét, trục thế giới x-z)
var _push_v := Vector2.ZERO
var _hit_cd := 0.0
var _hit_b := false
var _guard := 0.0          # còn đang vung, chưa chạm: không gì được cắt ngang
var _skill := 0.0          # đang ra chiêu tướng: đòn thường không được cắt
var _flinch := false       # đang diễn động tác giật cả người
var _lean := Vector2.ZERO  # thân trên đang ngả theo cú xô (x: trái, y: trước)
# dáng
var _look := NAN
var _head := 0.0
var _roll := 0.0
# lúc rảnh
var _rest := ""
var _rest_t := 0.0
var _glance := -1.0
var _fight := 0.0
var _mood := ""
# xuất hiện
var _come := ""
var _come_t := 0.0
var _anchor := Vector3.ZERO
# gục
var _cause := ""
var _sink := 1.2
## Giây từ lúc gục tới lúc thân chạm đất (stage.gd cho bụi bốc đúng lúc đó).
var thud := 0.5
var _dir := Vector3.ZERO
var _turn := Vector2.ZERO  # xoay từ hướng x tới hướng y
var _fly := {}
var _ice := false
## Hai tay đang bê đồ trước ngực, và đang quay tời (góc quay, < 0 là không): chỉ người trong tháp dùng, xem crew.gd.
var carry := false
var crank := -1.0
## Đánh trống: đầu dùi tay phải (x) và tay trái (y) đang cao bao nhiêu, 0 = chạm mặt trống, 1 = giơ hết tay, < 0 là buông tay.
var beat := Vector2(-1, -1)
## Giã chày: hai tay nắm cây sào dọc, 0 = chạm, 1 = nhấc hết cỡ, < 0 là thôi.
var pound := -1.0
## Món đồ tay nào (0 phải, 1 trái) phải dựng thẳng đứng trong lúc hai tay bận: chày, muôi khuấy. -1 là không.
var upright := -1
var _hold := 0.0
static var _arms := {}     # xương tay → góc lúc bê đồ
## Vải, tóc (toon.gdshader, uniform sway): x = góc văng khi quay, y = dạt ra sau, mỗi trục một lò xo.
var _cloth := false
var _sw := Vector2.ZERO
var _sw_v := Vector2.ZERO
var _sw_ph := rng.randf() * TAU
var _sw_yaw := NAN


func setup(wear: String, at: Vector3, face: float) -> void:
	var k := Cast.base(wear)
	key = k
	suit = wear
	if not V.fine:
		add_to_group("nguoi")
	position = at
	yaw = face
	rotation.y = yaw
	_big = BIG.has(k)
	_hero = k.begins_with("hero")
	if Beast.KINDS.has(k):
		beast = Wolf.new() if k.begins_with("wolf") else {"bat": Bat, "serpent": Serpent, "wisp": Wisp}[k].new()
		add_child(beast)
		beast.setup(k)
		body = beast.body
		scl = Beast.KINDS[k].scale * SIZE
	else:
		if _rig == null:
			_rig = load("res://models/cast/rig.scn")
		var r: Node3D = _rig.instantiate()
		add_child(r)
		body = r.get_node("Rig/Skeleton3D/Body")
		body.mesh = _mesh(suit)
		body.material_override = V.living()
		anim = r.get_node("Anim")
		_sk = body.get_parent()
		if _head_i < 0:
			_head_i = _sk.find_bone("head")
			_spine_i = _sk.find_bone("spine")
			_slots.assign([_sk.find_bone("handslot.r"), _sk.find_bone("handslot.l")])
		scl = Cast.CAST[k].scale * SIZE
		_wear(k)
		_rest = mv.idle
		_rest_t = rng.randf_range(0.5, 6.0)
		anim.play(mv.idle)
		anim.advance(rng.randf() * 2.0)
	body.custom_aabb = AABB(Vector3(-1.6, -0.4, -1.6), Vector3(3.2, 3.6, 3.2))
	scale = Vector3.ONE * scl * 0.6


func _wear(k: String) -> void:
	mv = MOVES[k]
	_gait = mv.walk
	_walk_len = anim.get_animation(_gait).length
	_foot = -1
	_cloth = _mesh(suit).has_meta("cloth")
	if (_big or _hero) and not _tips.has(suit):
		_tips[suit] = _find_tips(_mesh(suit))


static var _meshes := {}
static func _mesh(k: String) -> Mesh:
	var at := ("nhe/" if V.thin and not V.fine else "") + k
	if not _meshes.has(at):
		_meshes[at] = load("res://models/cast/%s.res" % at)
	return _meshes[at]


## Các điểm nhô ra nhất của món đồ cầm trên mỗi tay, theo trục của xương tay cầm.
func _find_tips(m: Mesh) -> Array:
	var ar := m.surface_get_arrays(0)
	var vs: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
	var bn: PackedInt32Array = ar[Mesh.ARRAY_BONES]
	var per := bn.size() / vs.size()
	var out := []
	for slot in _slots:
		var to := _sk.get_bone_rest(slot)   # get_bone_global_rest() cũng làm cứng chuỗi xương, xem _bone_at
		var b := _sk.get_bone_parent(slot)
		while b >= 0:
			to = _sk.get_bone_rest(b) * to
			b = _sk.get_bone_parent(b)
		to = to.affine_inverse()
		var pts := PackedVector3Array()
		for i in vs.size():
			if bn[i * per] == slot:
				pts.append(to * vs[i])
		if pts.is_empty():
			continue
		var tips := []
		var far := 0.0
		for x in [-1, 0, 1]:
			for y in [-1, 0, 1]:
				for z in [-1, 0, 1]:
					var d := Vector3(x, y, z)
					var best := pts[0]
					for p in pts:
						if p.dot(d) > best.dot(d):
							best = p
					if not tips.has(best):
						tips.append(best)
						far = maxf(far, best.length())
		out.append([slot, tips, far])
	return out


## Người chơi vừa bật tắt "nhân vật chi tiết".
func remesh() -> void:
	if beast == null:
		body.mesh = _mesh(suit)


## Đổi ngoại hình khi lính lên cấp.
func change(k: String) -> void:
	if k == key:
		return
	key = k
	suit = k
	_wear(k)
	scl = Cast.CAST[k].scale * SIZE
	body.mesh = _mesh(k)


## Cách bước vào trận: "rise" trồi từ dưới đất, "land" nhảy xuống, "run" có mặt sẵn, "" hiện nhanh.
func appear(kind: String) -> void:
	if kind == "":
		_born = 0.0
		return
	_born = 1.0
	_come = "" if kind == "run" else kind
	_come_t = 0.0
	_anchor = position
	if beast or _come == "":
		return
	_flinch = false
	if _come == "rise":
		anim.play("rise", 0.0, RISE_RATE)
		anim.seek(RISE_FROM, true)
		_busy = (RISE_END - RISE_FROM) / RISE_RATE
		position.y += _buried(RISE_FROM)
	else:
		anim.play("land", 0.0, 1.0)
		anim.seek(0.0, true)
		_busy = FALL + 0.44
		position.y += DROP


## Độ lệch của hình trong lúc xuất hiện. moving: luật chơi đã cho nó đi rồi.
func _coming(g: float, at: Vector3, moving: bool) -> Vector3:
	_come_t += g
	if _come == "land" or _come == "fall":
		var u := _come_t / FALL
		if u < 1.0:
			return Vector3(0, DROP * (1.0 - u * u), 0)
		if _come == "fall":
			_come = ""
		elif beast or _come_t > FALL + 0.44 or (moving and _come_t > FALL + 0.14):
			_come = ""
			_busy = 0.0
		return Vector3.ZERO
	if beast:
		var u := minf(_come_t / 0.45, 1.0)
		if u >= 1.0:
			_come = ""
		return Vector3(0, -0.8 * scl * (1.0 - u) * (1.0 - u), 0)
	# Nằm dưới đất thì người còn ở chỗ cũ, cú bật dậy mới đuổi kịp vị trí thật: không lê mình trên đất.
	var t := RISE_FROM + _come_t * RISE_RATE
	if t >= RISE_END or (moving and t >= RISE_FEET):
		_come = ""
		_busy = 0.0
		return Vector3.ZERO
	var k := 1.0 - smoothstep(0.85, RISE_FEET, t)
	return ((_anchor - at) * Vector3(1, 0, 1)).limit_length(0.7) * k + Vector3(0, _buried(t), 0)


## Nằm lút dưới đất rồi trồi dần lên trước khi bật dậy.
func _buried(t: float) -> float:
	return -0.55 * scl * (1.0 - smoothstep(RISE_FROM, 1.08, t))


## speed: tốc độ di chuyển (mét/giây); face: hướng nhìn muốn quay tới.
func tick(dt: float, at: Vector3, speed: float, face: float) -> void:
	var g := dt   # phần thời gian dáng người được chạy; lúc khựng hình thì không
	if _still > 0.0:
		g = maxf(0.0, dt - _still)
		_still = maxf(0.0, _still - dt)
	var was := yaw
	yaw = lerp_angle(yaw, face, 1.0 - exp(-dt * 11.0))
	_walk = lerpf(_walk, speed, 1.0 - exp(-dt * 14.0))
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - dt * 7.0)
		body.set_instance_shader_parameter("flash", _flash)
	var size := scl
	if _born < 1.0:
		_born = minf(1.0, _born + dt * 5.0)
		size *= lerpf(0.6, 1.0, _born) * (1.0 + sin(_born * PI) * 0.12)
	var pos := at
	if _come != "":
		pos += _coming(g, at, speed > 0.08)
	# chúi tới theo tốc độ, nghiêng vào phía đang rẽ; xoay quanh gốc bàn chân nên góc phải nhỏ
	var pitch := 0.0
	if not beast:
		if _walk > 0.5:
			pitch = minf((_walk - 0.5) * 0.075, 0.12)
		if dt > 0.0:
			var bend := clampf(wrapf(yaw - was, -PI, PI) / dt * _walk * -0.045, -0.16, 0.16)
			_roll = lerpf(_roll, bend, 1.0 - exp(-dt * 9.0))
	var roll := _roll
	if _push != Vector2.ZERO or _push_v != Vector2.ZERO:
		_spring(g)
		pos += Vector3(_push.x, 0, _push.y)
		var lp := _push.rotated(yaw)   # về trục của người: x = trái, y = trước mặt
		pitch += lp.y * 1.1
		roll -= lp.x * 1.1
	transform = Transform3D(Basis.from_euler(Vector3(clampf(pitch, -0.2, 0.2), yaw, clampf(roll, -0.2, 0.2))).scaled_local(Vector3.ONE * size), pos)
	if beast:
		if g > 0.0:
			beast.fights = not is_nan(_look)
			beast.tick(g, _walk / scl)
		return
	_hit_cd -= g
	_guard -= g
	_skill -= g
	_busy = maxf(0.0, _busy - g)
	_lag += g
	_odd = not _odd
	if ((thrift or swift) and _odd) or _lag <= 0.0:
		return
	var step_g := _lag
	if _busy <= 0.0:
		_flinch = false
		if _walk > 0.08:
			var from := -1.0
			if speed > 0.08 and _pick_gait(speed / scl) and PACE.has(anim.current_animation):
				from = anim.current_animation_position / anim.current_animation_length   # đổi đi bộ sang chạy thì giữ nguyên chân đang bước
			var rate := clampf(_walk / (float(PACE[_gait]) * scl), 0.42, 2.8)
			# gọi play() mỗi khung thì mỗi lần lại chồng thêm một lượt hoà, tốn gấp đôi
			if anim.current_animation != _gait or absf(rate - _rate) > 0.04:
				_rate = rate
				anim.play(_gait, 0.18, rate)
				if from >= 0.0:
					anim.seek(from * _walk_len, false)
			_glance = -1.0
			if _walk > 0.25:
				_count_steps()
		else:
			_foot = -1
			_stand(step_g)
	elif _come == "land" and _come_t < FALL:
		step_g = 0.0   # còn trên không: giữ dáng co chân
	_sway(step_g)
	_pose(step_g)
	_lag = 0.0


## Kéo người về chỗ cũ sau cú xô. Dùng nghiệm đúng nên khung hình dài cũng không văng lung tung.
func _spring(g: float) -> void:
	var e := exp(-SPRING * g)
	var k := (_push_v + _push * SPRING) * g
	_push = (_push + k) * e
	_push_v = (_push_v - k * SPRING) * e
	if _push_v.length_squared() < 1e-4 and _push.length_squared() < 1e-6:
		_push = Vector2.ZERO
		_push_v = Vector2.ZERO


## Áo choàng, dải khăn đuổi theo người: chạy thì dạt ra sau, quay thì văng ngược lại rồi lắc tắt dần.
func _sway(dt: float) -> void:
	if not _cloth or dt <= 0.0:
		return
	var h := minf(dt, 0.05)   # khung quá dài thì lò xo nổ tung
	var turn := 0.0 if is_nan(_sw_yaw) else angle_difference(_sw_yaw, yaw) / dt
	_sw_yaw = yaw
	var run := 0.5 * (1.0 - exp(-0.45 * _walk / scl))
	var to := Vector2(clampf(turn * 0.12, -1.3, 1.3), -run)
	_sw_v += ((to - _sw) * 110.0 - _sw_v * 11.0) * h
	_sw += _sw_v * h
	_sw.y = minf(_sw.y, 0.05)   # dừng gấp: vải chỉ được đập nhẹ vào lưng, không xuyên ra trước
	_sw_ph = fposmod(_sw_ph + h * (2.4 + run * 22.0), TAU * 2.0)
	body.set_instance_shader_parameter("sway", Vector4(_sw.x, _sw.y, 0.035 + run * 0.13, _sw_ph))


## Chọn kiểu bước hợp với tốc độ (v tính theo cỡ người): người nhỏ mà đi nhanh thì đi bộ không kịp, chân sẽ trượt. Trả về true nếu vừa đổi.
func _pick_gait(v: float) -> bool:
	var g: String = mv.walk
	var ease := 0.7 if mv.walk == "run" else 0.0   # loài vốn quen chạy thì chạy sớm hơn
	if v > (WALK_AT if _gait == "run" else RUN_AT) - ease:
		g = "run"
	elif g == "run" or v > float(PACE[g]) * 2.6:
		g = "walk"
	if g == _gait:
		return false
	_gait = g
	_walk_len = anim.get_animation(g).length
	return true


func _count_steps() -> void:
	if anim.current_animation != _gait:
		return
	var half := int(fposmod(anim.current_animation_position / _walk_len - float(PLANT[_gait]), 1.0) * 2.0)
	if half == _foot:
		return
	if _foot >= 0:
		step_n += 1
		step_side = -1.0 if half == 0 else 1.0
	_foot = half


## Đứng yên: ăn mừng / trêu, thủ thế ngay sau trận, còn không thì lâu lâu đổi dáng hoặc ngó quanh.
func _stand(g: float) -> void:
	var fade := 0.3
	if _mood != "":
		_rest_t -= g
		if _rest_t <= 0.0:   # mỗi con bắt đầu trễ một chút cho khỏi nhảy đều như múa
			if anim.current_animation != _mood:
				anim.play(_mood, 0.2, 1.25 if _mood == "cheer" else 1.0)
			return
	elif _fight > 0.0:
		_fight -= g
		_rest_t = 1.0 + rng.randf() * 3.0
		if mv.idle != "aim":
			_rest = "idle_c" if mv.idle == "idle" else "ready"
		fade = 0.18
	else:
		_rest_t -= g
		if _rest_t <= 0.0:
			_rest_t = rng.randf_range(3.5, 8.0)
			var r := rng.randf()
			if r < 0.35:
				_glance = 0.0
			if mv.idle != "aim":
				_rest = mv.idle if r < 0.6 else ("idle_b" if r < 0.82 else ("idle" if mv.idle == "ready" else "idle_c"))
	if _glance >= 0.0:
		_glance += g / 2.4
		if _glance >= 1.0:
			_glance = -1.0
	if anim.current_animation != _rest:
		anim.play(_rest, fade)
		anim.seek(rng.randf() * anim.get_animation(_rest).length, false)


## Tính dáng, rồi chỉnh thêm đầu và sống lưng. Động tác nào cũng ghi lại hai xương này nên góc thêm không bị cộng dồn.
func _pose(d: float) -> void:
	anim.advance(d)
	var want := 0.0
	var plain := thrift and not _big and not _hero
	if not plain and _come == "":
		if not is_nan(_look):
			var a := wrapf(_look - yaw, -PI, PI)
			want = clampf(a, -1.13, 1.13) if absf(a) < 2.3 else 0.0   # sau lưng hẳn thì thôi, khỏi vặn cổ
		elif _glance >= 0.0:
			want = sin(_glance * TAU) * 0.75
	# đang đi hoặc đang vung mà trúng đòn: chỉ giật thân trên, chân vẫn theo động tác
	var lean := (_push.rotated(yaw) * 6.5).limit_length(0.6) if not plain and not _flinch else Vector2.ZERO
	var held := carry or crank >= 0.0 or beat.x >= 0.0 or pound >= 0.0
	if held or _hold > 0.0:
		_hold = move_toward(_hold, 1.0 if held else 0.0, d * 7.0)
		_hold_arms()
		if beat.x >= 0.0:
			lean = Vector2((beat.y - beat.x) * 0.10, 0.16 - 0.24 * minf(beat.x, beat.y))
		elif pound >= 0.0:
			lean = Vector2(0, 0.20 - 0.26 * pound)
		if crank >= 0.0:
			lean = Vector2(0, 0.22 + 0.20 * sin(crank))
	_bend(d, want, lean)


## Ép hai tay ra trước ngực để bê đá hoặc nắm tay quay, chân và thân vẫn theo động tác đang diễn.
func _hold_arms() -> void:
	if _arms.is_empty():
		for side in [["l", 1.0], ["r", -1.0]]:
			var up := _sk.find_bone("upperarm." + side[0])
			var low := _sk.find_bone("lowerarm." + side[0])
			_arms[up] = [Vector3(0.30 * side[1], -0.62, 0.72), low, side[1], true]
			_arms[low] = [Vector3(-0.42 * side[1], 0.12, 0.90), _sk.find_bone("hand." + side[0]), side[1], false]
	var chest := _bone_at(_sk.find_bone("chest")).basis.orthonormalized()
	for b in _arms:
		# quay xương sao cho đoạn tay chỉ đúng hướng cần (tính theo trục của ngực)
		var s: float = _arms[b][2]
		var way: Vector3 = _arms[b][0]
		if beat.x >= 0.0:
			var h := beat.x if s < 0.0 else beat.y
			way = Vector3(0.30 * s, -0.80, 0.52).slerp(Vector3(0.62 * s, 0.10, 0.78), h) if _arms[b][3] else Vector3(-0.04 * s, -0.42, 0.90).slerp(Vector3(-0.05 * s, 0.95, 0.25), h)
		elif pound >= 0.0:
			way = Vector3(0.22 * s, -0.86, 0.46).slerp(Vector3(0.24 * s, 0.40, 0.88), pound) if _arms[b][3] else Vector3(-0.48 * s, 0.05, 0.86)
		var dir: Vector3 = chest * way
		if crank >= 0.0:
			dir += Vector3(0, 0.45 * cos(crank), 0.25 * sin(crank))
		var now := _bone_at(b)
		var kid := _arms[b][1] as int
		var tip := _bone_at(kid).origin - now.origin
		var q := Quaternion(tip.normalized(), dir.normalized())
		var pa := _bone_at(_sk.get_bone_parent(b)).basis.get_rotation_quaternion()
		var to := pa.inverse() * q * pa * _sk.get_bone_pose_rotation(b)
		_sk.set_bone_pose_rotation(b, _sk.get_bone_pose_rotation(b).slerp(to, _hold))
	if upright >= 0:
		var b := _slots[upright]
		var stand := _bone_at(_sk.get_bone_parent(b)).basis.get_rotation_quaternion().inverse()
		_sk.set_bone_pose_rotation(b, _sk.get_bone_rest(b).basis.get_rotation_quaternion().slerp(stand, _hold))


## Quay đầu, ngả thân trên dần tới góc muốn có; đổi ngay (giữa hai động tác, lúc gục) thì đầu nhảy cóc.
func _bend(d: float, head: float, lean: Vector2) -> void:
	_head = lerpf(_head, head, 1.0 - exp(-d * 9.0))
	if absf(_head) > 0.01:
		_sk.set_bone_pose_rotation(_head_i, Quaternion(Vector3.UP, _head) * _sk.get_bone_pose_rotation(_head_i))
	_lean = _lean.lerp(lean, 1.0 - exp(-d * 28.0))
	var n := _lean.length()
	if n > 0.01:
		_sk.set_bone_pose_rotation(_spine_i, Quaternion(Vector3(_lean.y, 0, -_lean.x) / n, n) * _sk.get_bone_pose_rotation(_spine_i))
	_lift_weapon()


## Vị trí một xương theo trục của người. Phải tự nhân dồn: get_bone_global_pose() của Godot 4.8 giữ mãi kết quả lần gọi đầu,
## và cả chuỗi xương đó đứng cứng luôn trên hình.
func _bone_at(i: int) -> Transform3D:
	var x := _sk.get_bone_pose(i)
	i = _sk.get_bone_parent(i)
	while i >= 0:
		x = _sk.get_bone_pose(i) * x
		i = _sk.get_bone_parent(i)
	return x


## Vũ khí dài mà bổ xuống hay buông tay thì đầu lút xuống đất: xoay nó trong bàn tay cho vừa chạm mặt đất.
## Đang dựng gần thẳng đứng thì xoay bên nào cũng được, dễ lật qua lật lại, nên chỉ kéo cán lên.
func _lift_weapon() -> void:
	if not _tips.has(suit) or _come != "":
		return
	var up := Vector3(basis.x.y, basis.y.y, basis.z.y) / scale.y   # hướng lên trời theo trục của người đang chúi
	var gap := (lerpf(CLEAR, CLEAR_BOW, minf(_walk, 1.0)) if key == "hero_nguyet" else CLEAR) / scale.y
	for q in _tips[suit]:
		var pa := _bone_at(_sk.get_bone_parent(q[0]))
		var g := pa * _sk.get_bone_pose(q[0])
		var o := up.dot(g.origin) - gap   # tay cầm cao hơn mức thấp nhất cho phép bao nhiêu
		if o >= q[2]:
			continue
		var turned := false
		for n in 3:   # nâng đầu này có thể dìm đầu kia, nên soi lại; lượt cuối chỉ kéo lên phần còn thiếu
			var dir := g.basis.inverse() * up
			var low := INF
			var tip := Vector3.ZERO
			for p in q[1]:
				var h: float = dir.dot(p)
				if h < low:
					low = h
					tip = p
			if o + low >= -0.001:
				break
			turned = true
			if n == 2:
				g.origin -= up * (o + low)
				break
			var arm := g.basis * tip
			var l := arm.length()
			var flat := arm.cross(up).length() / l   # 0 = chĩa thẳng xuống
			if flat > 0.15:
				var a := asin(clampf(-o / l, -1.0, 1.0)) - asin(clampf(low / l, -1.0, 1.0))
				g.basis = Basis(arm.cross(up).normalized(), a * smoothstep(0.15, 0.75, flat)) * g.basis
		if turned:
			g = pa.affine_inverse() * g
			_sk.set_bone_pose_position(q[0], g.origin)
			_sk.set_bone_pose_rotation(q[0], g.basis.get_rotation_quaternion())


## i: kiểu đánh do luật chơi đã chọn (Moves.pick). lag: còn bao lâu thì chạm; 0 = vào thẳng lúc chạm.
func swing(i := 0, lag := -1.0) -> void:
	if beast:
		beast.bite()
		return
	if _skill > 0.0:
		return
	var s: Array = Moves.entry(key, i)
	var from: float = s[1]
	var rate: float = s[2]
	var touch: float = Moves.CONTACT[s[0]]
	if lag >= 0.0:
		from = touch - maxf(lag, 0.02) * rate
		if from < 0.0:   # luật cho lấy đà lâu hơn cả động tác: vung chậm lại cho vừa
			from = 0.0
			rate = touch / maxf(lag, 0.02)
	_mood = ""
	_fight = 2.5
	_act(s[0], from, rate, 0.0, clampf((touch - from) / rate * 0.5, 0.07, 0.11))   # còn nhiều đà thì vào thế êm hơn
	_guard = maxf(0.0, (touch - from) / rate) + 0.1


func _act(name: String, from: float, rate: float, hold := 0.0, fade := 0.07) -> void:
	anim.play(name, fade, rate)
	anim.seek(from, false)
	_lag = 0.0   # khung bị bỏ lúc đông là của động tác cũ
	_flinch = false
	# chưa chạm đất đã phải đánh: vừa rơi nốt vừa vung
	_come = "fall" if (_come == "land" or _come == "fall") and _come_t < FALL else ""
	_busy = hold if hold > 0.0 else (anim.get_animation(name).length - from) / rate - 0.12
	_guard = _busy


func act(name: String, rate := 1.0, hold := 0.0) -> void:
	if beast:
		beast.cast()
	elif dying < 0.0:
		_act(name, 0.0, rate, hold)


## Né đòn. Đang vung mà chưa chạm thì thôi: cắt ngang thì người kia trúng đòn trong khi lưỡi dao chưa hề chém tới.
func dodge() -> void:
	if _guard <= 0.0 and _come != "rise":
		act("dodge", 1.5)


## Ra chiêu của tướng.
func cast() -> void:
	_mood = ""
	_fight = 2.5
	_act(mv.skill[0], mv.skill[1], mv.skill[2])
	_skill = minf(Moves.skill_lag(key) + 0.25, _busy)


func flash() -> void:
	_flash = 0.85


## Trúng đòn. from_yaw: hướng đòn đẩy tới (NAN = không rõ, coi như đánh từ trước mặt).
func hit(from_yaw: float, heavy: bool) -> void:
	if dying >= 0.0 or fainted or (_big and not heavy):
		return
	if is_nan(from_yaw):
		from_yaw = yaw + PI
	var small := not _big and not _hero
	if beast:   # thú tự lo cú xô và nhịp giật
		if beast.has_method("hit") and not thrift:
			beast.hit(wrapf(from_yaw - yaw, -PI, PI), heavy)
		return
	var far := (0.06 if _big else 0.11) if heavy else 0.07
	_push_v = (_push_v + Vector2(sin(from_yaw), cos(from_yaw)) * far * SPRING * 2.718).limit_length(0.13 * SPRING * 2.718)
	if _hit_cd > 0.0 or (thrift and small) or _walk > 0.12 or _mood != "" or _come == "rise":
		return   # đang đi mà diễn cả người thì trượt chân: để _pose giật thân trên
	if _busy > 0.0 and not (heavy and _guard <= 0.0):
		return
	if cos(from_yaw - yaw) > 0.35:
		return   # các động tác giật đều ngửa ra sau, bị đánh từ sau lưng thì chỉ chúi theo cú xô
	_hit_cd = rng.randf_range(0.5, 0.7)
	if SHIELD.has(key):
		_act("block", 0.0, 1.35, 0.55)
	else:
		_hit_b = not _hit_b
		if _hit_b:
			_act("hit_b", 0.0, 1.5 if not _big else 1.1)
		else:
			_act("hit", 0.0, 1.25 if not _big else 0.95)
	_guard = 0.0
	_flinch = true
	_fight = maxf(_fight, 1.5)


## Khựng hình: dáng đứng im sec giây, vị trí vẫn theo luật chơi.
func freeze(sec: float) -> void:
	_still = maxf(_still, sec)


## Đầu quay về hướng này (yaw thế giới); NAN = thôi nhìn.
func look_at_yaw(to: float) -> void:
	_look = to


func cheer() -> void:
	_feel("cheer")


func taunt() -> void:
	_feel("taunt")


func _feel(m: String) -> void:
	if _mood == m or beast:
		return
	_mood = m
	_rest_t = rng.randf() * 0.5
	_glance = -1.0


# ---------------------------------------------------------------- gục

## cause: loại đòn kết liễu; push_yaw: hướng đòn đẩy tới (NAN = không rõ); frozen: đang đóng băng thì vỡ (mảnh vỡ do fx lo).
func die(cause := "", push_yaw := 0.0, heavy := false, frozen := false) -> void:
	dying = 0.0
	_flash = 0.0
	_mood = ""
	_come = ""
	_cause = cause
	_push = Vector2.ZERO
	_push_v = Vector2.ZERO
	body.set_instance_shader_parameter("flash", 0.0)
	if frozen:
		_ice = true
		body.set_instance_shader_parameter("tint", Color(0.5, 0.85, 1.7))
		return
	body.set_instance_shader_parameter("tint", Color(0.8, 0.8, 0.82) if cause != "poison" else Color(0.62, 0.86, 0.42))
	body.custom_aabb = AABB(Vector3(-3.2, -3.0, -3.2), Vector3(6.4, 7.0, 6.4))
	var known := not is_nan(push_yaw) and cause != "" and cause != "burn" and cause != "poison"
	if fainted:   # đang nằm sẵn rồi thì nằm luôn, không đứng lên ngã lại
		_turn = Vector2(yaw, yaw)
		_dir = Vector3.ZERO
		thud = 0.0
		_sink = 0.7
		return
	if beast:   # thú tự văng, tự rơi; ở đây chỉ còn đổi màu và chìm xuống đất
		if beast.get_method_argument_count("die") < 3:
			beast.die()
			return
		if air > 0.0:
			beast.drop = air
		beast.die(cause, wrapf(push_yaw - yaw, -PI, PI) if known else 0.0, heavy)
		_sink = 2.3 if key == "wolfking" or key == "serpent" else 1.7
		thud = beast.thud if "thud" in beast else 0.6
		return
	var back := not known or cos(push_yaw - yaw) < 0.2   # đòn từ trước mặt thì ngửa, từ sau lưng thì sấp
	if known:
		_dir = Vector3(sin(push_yaw), 0, cos(push_yaw))
	if cause == "blast" and known:
		_launch(push_yaw, heavy, back)
		return
	var how := _death(back, heavy)
	var pace := rng.randf_range(1.0, 1.2)
	var from := 0.0
	var lie := 1.05   # giây nằm hẳn xuống
	if how.begins_with("fall_front"):
		back = false
	elif how.begins_with("fall_"):
		back = true
	if _big:
		pace *= 0.8
	match how:
		"death_a":
			lie = 0.53
		"death_s":
			lie = 0.85
		"death_b":   # lảo đảo rồi đổ sấp: động tác gốc dài, bỏ bớt đoạn đầu
			from = 0.25 if cause == "burn" else 0.75
			pace *= 1.5
			lie = 1.78
	anim.play(how, 0.1, pace)
	anim.seek(from, false)
	thud = _thud_of(how, pace, lie * 0.9, from)
	_sink = maxf(1.4, maxf(thud, (lie - from) / pace) + 0.7)
	# xoay bớt về phía đòn đánh để ngã đúng chiều, và để cả đám không nằm song song
	var to := yaw + rng.randf_range(-0.35, 0.35)
	if known:
		to += clampf(wrapf(push_yaw + (PI if back else 0.0) - yaw, -PI, PI), -0.8, 0.8)
		_dir *= 0.05 if _big else (0.28 if heavy else 0.14)
	_turn = Vector2(yaw, to)


## Chọn kiểu ngã theo loại đòn, không lặp lại kiểu của con vừa gục. Các kiểu fall_* tính bằng vật lý trong tools/falls.gd.
func _death(back: bool, heavy: bool) -> String:
	var pool: Array
	if _big:   # to xác thì đổ chậm và nặng, mỗi trùm một nhóm kiểu riêng
		pool = BIG_FALLS[key].duplicate()
	elif _cause == "burn":
		pool = ["fall_curl", "fall_knees", "fall_drop", "death_b"]
	elif _cause == "poison":
		pool = ["fall_curl", "fall_knees", "fall_knees2", "fall_drop2"]
	elif _cause == "magic" or _cause == "shock":
		pool = ["fall_plank", "fall_drop", "fall_drop2", "fall_knees2"]
	elif heavy:
		pool = ["fall_thrown", "fall_thrown2"] if back else ["fall_front", "fall_front2"]
	elif not back:
		pool = ["fall_front", "fall_front2", "fall_knees", "fall_knees2"]
	elif _cause == "arrow":
		pool = ["fall_back", "fall_back2", "fall_knees", "fall_knees2", "fall_drop", "fall_drop2"]
	else:
		pool = ["fall_twist", "fall_twist2", "fall_back", "fall_back2", "fall_knees", "fall_drop", "fall_stagger", "fall_stagger2", "fall_sit"]
	if not _big and _cause != "burn" and _cause != "poison" and str(Cast.CAST[key].base).begins_with("Skeleton") and rng.randf() < 0.4:
		pool = ["fall_apart", "fall_apart2"]   # rã xương: chỉ bộ xương mới diễn được
	pool.erase(_last_death)
	_last_death = pool[rng.randi() % pool.size()]
	return _last_death


## Bị nổ hất: bay theo đường ném, lộn người trên không rồi nằm xuống.
func _launch(push_yaw: float, heavy: bool, back: bool) -> void:
	var T := 0.38 if _big else rng.randf_range(0.60, 0.70) + (0.08 if heavy else 0.0)
	var far := 0.35 if _big else rng.randf_range(0.8, 1.2) * (1.3 if heavy else 1.0)
	var y1 := position.y
	if floor_at.is_valid():
		var q := position + _dir * far
		y1 = maxf(floor_at.call(Vector2(q.x, q.z) / V.PX + V.CENTER), -0.12)
	_fly = {"T": T, "far": far, "up": 0.22 if _big else rng.randf_range(0.8, 1.05) * (1.2 if heavy else 1.0), "y0": position.y, "y1": y1, "at": position,
		"spin": (0.12 if _big else (TAU if rng.randf() < 0.5 else rng.randf_range(0.7, 1.1))) * (-1.0 if back else 1.0), "mid": -0.6 if back else 0.45}
	_turn = Vector2(yaw, yaw + wrapf(push_yaw + (PI if back else 0.0) - yaw, -PI, PI) + (0.0 if _big else rng.randf_range(-0.6, 0.6)))
	if not _big:   # đường bay, cú lộn, cú nảy đều nằm sẵn trong động tác; ở đây chỉ còn đổi độ cao mặt đất
		_fly.merge({"far": 0.0, "up": 0.0, "spin": 0.0, "hop": 0.0}, true)
		var pool := ["fall_blast", "fall_blast2", "fall_blast4"] if back else ["fall_blast3"]
		if pool.size() > 1:
			pool.erase(_last_death)
		_last_death = pool[rng.randi() % pool.size()]
		anim.play(_last_death, 0.06, rng.randf_range(1.0, 1.15) if heavy else rng.randf_range(1.12, 1.25))
		thud = _thud_of(_last_death, anim.get_playing_speed(), 0.7)
		_sink = 1.75
		return
	if back:   # cú nhấc khỏi đất nằm sẵn trong động tác
		_fly.merge({"up": 0.0, "spin": 0.0, "hop": 0.0}, true)
		var pool := ["fall_hop", "fall_hop2", "fall_sit", "fall_stagger", "fall_stagger2"]
		pool.erase(_last_death)
		_last_death = pool[rng.randi() % pool.size()]
		anim.play(_last_death, 0.08, 0.85)
	else:
		_fly.merge({"up": 0.05, "spin": 0.0, "hop": 0.0}, true)
		_last_death = "fall_front" if _last_death != "fall_front" else "fall_front2"
		anim.play(_last_death, 0.08, 0.85)
	thud = _thud_of(_last_death, 0.85, 0.6)
	_sink = 2.1


## Động tác gốc của KayKit không ghi sẵn giờ chạm đất thì dùng số other.
func _thud_of(how: String, pace: float, other: float, from := 0.0) -> float:
	return maxf(0.0, float(anim.get_animation(how).get_meta("thud", other)) - from) / pace


## Tướng ngất: ngã xuống rồi nằm yên tại chỗ.
func tick_fainted(dt: float) -> void:
	if not fainted:
		fainted = true
		_flash = 0.0
		_mood = ""
		_come = ""
		_push = Vector2.ZERO
		_push_v = Vector2.ZERO
		_roll = 0.0
		_skill = 0.0
		transform = Transform3D(Basis(Vector3.UP, yaw).scaled_local(Vector3.ONE * scl), position)
		body.set_instance_shader_parameter("flash", 0.0)
		body.set_instance_shader_parameter("tint", Color(0.72, 0.72, 0.78))
		var pool: Array = FAINTS.get(key, ["fall_stagger", "fall_twist", "fall_back"]).duplicate()
		pool.erase(_last_faint)
		_last_faint = pool[rng.randi() % pool.size()]
		anim.play(_last_faint, 0.1, 1.15)
	_walk = 0.0
	_sway(dt)
	anim.advance(dt)
	_bend(dt, 0.0, Vector2.ZERO)
	_lift_weapon()


## Vị trí đầu ngoài cảnh (để vẽ sao quay lúc ngất).
func head_at() -> Vector3:
	return _sk.global_transform * _bone_at(_head_i).origin


## Giữa hai bàn tay, ngoài cảnh (để đặt hòn đá đang bê).
func hands() -> Vector3:
	return _sk.global_transform * ((_bone_at(_slots[0]).origin + _bone_at(_slots[1]).origin) / 2.0)


## Một điểm trên món đồ cầm tay phải (theo trục của xương tay cầm), ngoài cảnh.
func slot_at(p: Vector3) -> Vector3:
	return _sk.global_transform * (_bone_at(_slots[0]) * p)


## Tỉnh lại: chống tay ngồi dậy rồi đứng lên.
func wake() -> void:
	fainted = false
	_walk = 0.0
	body.set_instance_shader_parameter("tint", Color.WHITE)
	anim.play("getup", 0.28, 1.9)
	anim.seek(GETUP_FROM, false)
	_busy = (anim.get_animation("getup").length - GETUP_FROM) / 1.9 - 0.1
	_guard = _busy


## Trả về true khi đã diễn xong cảnh gục.
func tick_dying(dt: float) -> bool:
	var g := maxf(0.0, dt - _still)
	_still = maxf(0.0, _still - dt)
	if g <= 0.0:
		return false
	var was := dying
	dying += g
	if _ice:
		body.visible = dying < 0.08
		return dying >= 0.08
	if _cause == "burn" and was < 0.6:
		body.set_instance_shader_parameter("tint", Color(0.8, 0.8, 0.82).lerp(Color(0.10, 0.085, 0.08), minf(dying / 0.5, 1.0)))
	if beast:
		if was < BEAST_STILL:
			beast.tick(g, 0.0)
	else:
		_walk = 0.0
		_sway(g)
		if anim.is_playing():   # hết động tác là nằm yên: thôi tính dáng, trận đông có cả chục xác cùng lúc
			anim.advance(g)
			_bend(g, 0.0, Vector2.ZERO)
			if _big:
				_lift_weapon()
		if not _fly.is_empty():
			_tumble()
		elif was < 0.4:
			# lùi theo đòn một đoạn ngắn rồi ghì lại, xoay dần về chiều ngã
			position += _dir * (_ease_out(dying / 0.4) - _ease_out(was / 0.4))
			yaw = lerpf(_turn.x, _turn.y, _ease_out(dying / 0.4))
			transform.basis = Basis(Vector3.UP, yaw).scaled_local(Vector3.ONE * scl)
	if dying > _sink:
		position.y -= g * 0.55 * maxf(1.0, scl * 1.6)
	return dying > _sink + 1.3


static func _ease_out(u: float) -> float:
	u = 1.0 - clampf(u, 0.0, 1.0)
	return 1.0 - u * u


func _tumble() -> void:
	if dying > _sink:
		return   # đã nằm yên, để phần chìm đất lo độ cao
	var T: float = _fly.T
	var u := minf(dying / T, 1.0)
	var hop := clampf((dying - T) / 0.2, 0.0, 1.0)   # chạm đất nảy nhẹ một cái
	var y := lerpf(_fly.y0, _fly.y1, u) + 4.0 * float(_fly.up) * u * (1.0 - u) + float(_fly.get("hop", 0.03)) * 4.0 * hop * (1.0 - hop)
	var spin: float = _fly.spin
	# lộn trọn vòng thì quay đều; không thì ngả quá đà rồi trở lại, lúc chạm đất luôn khớp dáng nằm
	spin *= u if absf(spin) > 6.0 else sin(u * PI)
	yaw = lerpf(_turn.x, _turn.y, _ease_out(u))
	var turn := Basis(Vector3.UP, yaw)
	var b := turn * Basis(Vector3.RIGHT, spin)
	var mid := Vector3(0, 0.5, float(_fly.mid) * u) * scl
	var at: Vector3 = _fly.at + _dir * float(_fly.far) * (u * 0.88 + _ease_out((dying - T) / 0.35) * 0.12)
	transform = Transform3D(b.scaled_local(Vector3.ONE * scl), Vector3(at.x, y, at.z) + turn * mid - b * mid)
