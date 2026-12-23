extends Node3D
## Một nhân vật trên cảnh 3D: xoay người mượt, chuyển động tác hoà nhau, chớp trắng khi trúng đòn, ngã rồi chìm dần.
## Người dùng khung xương KayKit (models/cast/rig.scn); sói và dơi dùng beast.gd.

const Cast = preload("res://scripts/view/cast.gd")
const Beast = preload("res://scripts/view/beast.gd")
const V = preload("res://scripts/view/view3d.gd")

## Động tác theo loại. swing = [tên, bắt đầu từ giây, tốc độ]
const MOVES := {
	"goblin": {"walk": "walk", "stride": 0.95, "idle": "idle", "swing": ["chop", 0.18, 1.5], "death": "death_s"},
	"orc": {"walk": "walk", "stride": 0.95, "idle": "idle", "swing": ["slice", 0.15, 1.35], "death": "death_a"},
	"shield": {"walk": "walk", "stride": 0.95, "idle": "idle", "swing": ["stab", 0.35, 1.4], "death": "death_b"},
	"shaman": {"walk": "walk_c", "stride": 1.0, "idle": "idle", "swing": ["zap", 0.05, 1.3], "death": "death_s"},
	"necro": {"walk": "walk_c", "stride": 1.0, "idle": "idle", "swing": ["zap", 0.05, 1.3], "death": "death_b"},
	"assassin": {"walk": "run", "stride": 1.9, "idle": "ready", "swing": ["dual", 0.15, 1.6], "death": "death_a"},
	"ogre": {"walk": "walk", "stride": 0.95, "idle": "ready", "swing": ["chop", 0.10, 1.05], "death": "death_b"},
	"king": {"walk": "walk_s", "stride": 0.95, "idle": "ready", "swing": ["slice2", 0.12, 1.1], "death": "death_s"},
	"drowned": {"walk": "walk_s", "stride": 0.95, "idle": "idle", "swing": ["slice", 0.15, 1.4], "death": "death_s"},
	"imp": {"walk": "run", "stride": 1.9, "idle": "ready", "swing": ["chop", 0.18, 1.6], "death": "death_a"},
	"golem": {"walk": "walk", "stride": 0.95, "idle": "ready", "swing": ["chop2", 0.12, 1.1], "death": "death_b"},
	"soldier_0": {"walk": "run", "stride": 1.9, "idle": "ready", "swing": ["stab", 0.40, 1.7], "death": "death_a"},
	"soldier_1": {"walk": "run", "stride": 1.9, "idle": "ready", "swing": ["stab", 0.40, 1.7], "death": "death_b"},
	"soldier_2": {"walk": "run", "stride": 1.9, "idle": "ready", "swing": ["stab", 0.40, 1.7], "death": "death_a"},
	"soldier_3": {"walk": "run", "stride": 1.9, "idle": "ready", "swing": ["stab", 0.40, 1.6], "death": "death_a"},
	"soldier_4": {"walk": "run", "stride": 1.9, "idle": "ready", "swing": ["dual", 0.15, 1.7], "death": "death_b"},
	"reinf": {"walk": "run", "stride": 1.9, "idle": "ready", "swing": ["chop", 0.18, 1.6], "death": "death_a"},
	"hero": {"walk": "run", "stride": 1.9, "idle": "ready", "swing": ["slice2", 0.12, 1.5], "swing2": ["spin2", 0.55, 2.2], "death": "death_b", "skill": "spin2"},
	"hero_nguyet": {"walk": "run", "stride": 1.9, "idle": "idle", "swing": ["shoot", 0.0, 1.5], "death": "death_a", "skill": "cast"},
	"hero_son": {"walk": "walk", "stride": 0.95, "idle": "ready", "swing": ["chop", 0.18, 1.35], "swing2": ["slice_h", 0.15, 1.3], "death": "death_b", "skill": "chop2"},
	"hero_van": {"walk": "walk_c", "stride": 1.0, "idle": "idle", "swing": ["zap", 0.05, 1.3], "death": "death_a", "skill": "cast"},
	"hero_hac": {"walk": "run", "stride": 1.9, "idle": "ready", "swing": ["dual", 0.15, 2.4], "swing2": ["slice", 0.15, 2.2], "death": "death_a", "skill": "dual"},
	"bowman": {"walk": "walk", "stride": 0.95, "idle": "aim", "swing": ["shoot", 0.0, 1.5], "death": "death_a"},
}

## Cỡ chung của mọi nhân vật ngoài trận.
const SIZE := 0.72

static var _rig: PackedScene

var key := ""
var yaw := 0.0
var scl := 1.0
var beast = null
var body: MeshInstance3D
var anim: AnimationPlayer
var mv: Dictionary
var dying := -1.0
## Đang nằm ngất (tướng): còn tỉnh lại nên không chìm xuống đất.
var fainted := false
var _busy := 0.0
## Khi quá đông, dáng người chỉ tính lại mỗi hai khung hình (vị trí vẫn mượt từng khung).
static var thrift := false
var _lag := 0.0
var _odd := randi() % 2 == 0
var _walk := 0.0
var _flash := 0.0
var _born := 0.0


func setup(k: String, at: Vector3, face: float) -> void:
	key = k
	position = at
	yaw = face
	rotation.y = yaw
	if Beast.KINDS.has(k):
		beast = Beast.new()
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
		body.mesh = _mesh(k)
		body.material_override = V.toon()
		anim = r.get_node("Anim")
		mv = MOVES[k]
		scl = Cast.CAST[k].scale * SIZE
		anim.play(mv.idle)
		anim.advance(randf() * 2.0)
	body.custom_aabb = AABB(Vector3(-1.6, -0.4, -1.6), Vector3(3.2, 3.6, 3.2))
	scale = Vector3.ONE * scl * 0.01


static var _meshes := {}
static func _mesh(k: String) -> Mesh:
	if not _meshes.has(k):
		_meshes[k] = load("res://models/cast/%s.res" % k)
	return _meshes[k]


## Đổi ngoại hình khi lính lên cấp.
func change(k: String) -> void:
	if k == key:
		return
	key = k
	mv = MOVES[k]
	scl = Cast.CAST[k].scale * SIZE
	body.mesh = _mesh(k)


## speed: tốc độ di chuyển (mét/giây); face: hướng nhìn muốn quay tới.
func tick(dt: float, at: Vector3, speed: float, face: float) -> void:
	_born = minf(1.0, _born + dt * 4.0)
	var pop := 1.0 + sin(_born * PI) * 0.12
	scale = Vector3.ONE * scl * lerpf(0.01, 1.0, _born) * pop
	position = at
	yaw = lerp_angle(yaw, face, 1.0 - exp(-dt * 11.0))
	rotation.y = yaw
	_flash = maxf(0.0, _flash - dt * 7.0)
	body.set_instance_shader_parameter("flash", _flash)
	_walk = lerpf(_walk, speed, 1.0 - exp(-dt * 14.0))
	if beast:
		beast.tick(dt, _walk / scl)
		return
	_busy = maxf(0.0, _busy - dt)
	if _busy <= 0.0:
		if _walk > 0.08:
			var rate := clampf(_walk / (float(mv.stride) * 1.35 * scl), 0.55, 2.4)
			anim.play(mv.walk, 0.18, rate)
		else:
			anim.play(mv.idle, 0.22)
	_lag += dt
	_odd = not _odd
	if thrift and _odd:
		return
	anim.advance(_lag)
	_lag = 0.0


func swing(alt := false) -> void:
	if beast:
		beast.bite()
		return
	var s: Array = mv.swing2 if alt and mv.has("swing2") else mv.swing
	_act(s[0], s[1], s[2])


func _act(name: String, from: float, rate: float, hold := 0.0) -> void:
	anim.play(name, 0.08, rate)
	anim.seek(from, false)
	_busy = hold if hold > 0.0 else (anim.get_animation(name).length - from) / rate - 0.12


func act(name: String, rate := 1.0, hold := 0.0) -> void:
	if not beast and dying < 0.0:
		_act(name, 0.0, rate, hold)


func flash() -> void:
	_flash = 0.85


func die() -> void:
	dying = 0.0
	_flash = 0.0
	body.set_instance_shader_parameter("flash", 0.0)
	body.set_instance_shader_parameter("tint", Color(0.8, 0.8, 0.82))
	if beast:
		beast.die()
	else:
		anim.play(mv.death, 0.1, 1.35 if scl < 0.8 else 1.0)


## Tướng ngất: ngã xuống rồi nằm yên tại chỗ.
func tick_fainted(dt: float) -> void:
	if not fainted:
		fainted = true
		_flash = 0.0
		body.set_instance_shader_parameter("flash", 0.0)
		body.set_instance_shader_parameter("tint", Color(0.72, 0.72, 0.78))
		anim.play(mv.death, 0.1, 1.2)
	anim.advance(dt)


## Vị trí đầu ngoài cảnh (để vẽ sao quay lúc ngất).
func head_at() -> Vector3:
	var sk: Skeleton3D = body.get_parent()
	return sk.global_transform * sk.get_bone_global_pose(sk.find_bone("head")).origin


## Tỉnh lại: chiếu ngược động tác ngã để chống tay đứng lên.
func wake() -> void:
	fainted = false
	_walk = 0.0
	body.set_instance_shader_parameter("tint", Color.WHITE)
	anim.play(mv.death, 0.0, -1.5, true)
	_busy = anim.get_animation(mv.death).length / 1.5


## Trả về true khi đã diễn xong cảnh gục.
func tick_dying(dt: float) -> bool:
	dying += dt
	if beast:
		beast.tick(dt, 0.0)
	else:
		anim.advance(dt)
	if dying > 1.2:
		position.y -= dt * 0.55 * maxf(1.0, scl * 1.6)
	return dying > 2.5
