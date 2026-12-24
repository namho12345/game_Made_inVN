extends SceneTree
## Chụp dải động tác: mỗi hàng một nhân vật và một việc, mỗi cột một thời điểm.
##   godot --path . --script res://tests/anim_sheet.gd -- anh.png goblin:swing,orc:die,hero:walk [số cột=10] [tổng giây=1.6] [thu nhỏ=1]
## Việc: idle · walk[=mét mỗi giây] · swing[=số kiểu, -1 là đòn mạnh] · act=<tên động tác> · call=<hàm của actor> · faint=<giây nằm> (rồi tỉnh lại)
##   hit · hit_heavy · hit_back (từ sau lưng) · hit_walk (đang đi) · die[=nguyên nhân] · die_heavy=<nguyên nhân> · die_back=<nguyên nhân> · die_frozen
##   fall=<tên động tác ngã> · appear=<kiểu> · appear_walk=<kiểu> (vừa hiện đã đi) · cheer · taunt · look · lean (chạy rồi rẽ gấp)
##   Thêm /n sau nguyên nhân để xem lượt ngẫu nhiên khác: die=blast/2
## In kèm điểm thấp nhất của lưới ở mỗi cột (mét ngoài trận, 0 = mặt đất) để soi lún đất.
## Vạch xám dưới chân là mặt đất: chân phải chạm vạch, không lún, không lơ lửng.

const Actor = preload("res://scripts/view/actor.gd")
const CELL := Vector2i(150, 170)
const STEP := 1.0 / 60.0

var out := ""
var rows: Array = []
var cols := 10
var span := 1.6
var zoom := 1.0
var lows := {}
var frame := 0
var sv: SubViewport


func _initialize() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	var a := OS.get_cmdline_user_args()
	out = a[0]
	for q in a[1].split(","):
		rows.append(q.split(":"))
	if a.size() > 2:
		cols = int(a[2])
	if a.size() > 3:
		span = float(a[3])
	if a.size() > 4:
		zoom = float(a[4])
	sv = SubViewport.new()
	sv.size = Vector2i(CELL.x * cols, CELL.y * rows.size())
	sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.size = 2.0 * rows.size()
	sv.add_child(cam)
	var e := deg_to_rad(12.0)
	cam.position = Vector3(0, sin(e) * 40.0, cos(e) * 40.0)
	cam.rotation.x = -e
	cam.far = 90.0
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.5, 0)
	sv.add_child(sun)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color("#7f93a5")
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color.WHITE
	we.environment.ambient_light_energy = 0.5
	sv.add_child(we)
	var wide := 2.0 * CELL.x / CELL.y
	for r in rows.size():
		var y := (rows.size() / 2.0 - r - 0.85) * 2.0 / cos(e)
		var bar := MeshInstance3D.new()
		bar.mesh = BoxMesh.new()
		bar.mesh.size = Vector3(wide * cols, 0.02, 0.02)
		bar.position = Vector3(0, y - 0.01, 0)
		sv.add_child(bar)
		for c in cols:
			_cell(rows[r], Vector3((c - (cols - 1) / 2.0) * wide, y, 0), span * c / maxf(cols - 1, 1))


func _cell(q, at: Vector3, sec: float) -> void:
	var a = Actor.new()
	sv.add_child(a)
	var what: String = q[1]
	var arg := what.get_slice("=", 1) if what.contains("=") else ""
	Actor.rng.seed = 3 + int(arg.get_slice("/", 1)) if arg.contains("/") else 3
	arg = arg.get_slice("/", 0)
	seed(3)
	Actor._last_death = ""
	a.setup(q[0], Vector3.ZERO, 0.9)
	a._odd = false
	var fit: float = 0.55 / a.scl * zoom
	var hold := Node3D.new()
	sv.add_child(hold)
	hold.position = at
	hold.scale = Vector3.ONE * fit
	a.reparent(hold, false)
	var verb := what.get_slice("=", 0)
	var walk := (float(arg) if arg != "" else 1.1) if verb == "walk" or verb == "hit_walk" else 0.0
	var face := 0.9
	var air := Vector3(0, 1.15, 0) if q[0] == "bat" else Vector3.ZERO   # con bay thì vẽ đúng độ cao, vạch xám vẫn là mặt đất
	a.air = air.y
	if verb == "lean":
		walk = 1.9
	if verb.begins_with("appear"):
		a.appear(arg)
		walk = 1.1 if verb == "appear_walk" else 0.0
	else:
		for i in 40:
			a.tick(STEP, air, walk, face)
	var push := face + PI + 0.3   # đòn từ trước mặt đẩy ra sau, hơi chéo
	match verb:
		"swing":   # swing, swing=1 (kiểu thứ hai), swing=-1 (đòn mạnh của tướng)
			a.swing(int(arg))
		"hit", "hit_heavy", "hit_walk":
			a.flash()
			a.hit(push, verb == "hit_heavy")
		"hit_back":
			a.flash()
			a.hit(face, true)
		"die", "die_heavy":
			a.die(arg, push, verb == "die_heavy")
		"fall":   # fall=<tên động tác ngã trong rig.scn>
			if a.beast and a.beast.has_method("fall"):   # thuồng luồng rơi theo vật lý, không có động tác đúc sẵn
				a.beast.fall(arg)
			a.die("", push)
			if not a.beast or a.beast.anim:
				(a.beast if a.beast else a).anim.play(arg, 0.08)
		"die_back":
			a.die(arg, face)
		"die_frozen":
			a.die("ice", push, false, true)
		"cheer":
			a.cheer()
		"taunt":
			a.taunt()
		"look":
			a.look_at_yaw(face - 1.6)
		"act":
			a.act(arg)
		"call":
			a.call(arg)
		"faint":   # faint=<giây nằm> rồi tỉnh lại
			for i in int(float(arg) / STEP):
				a.tick_fainted(STEP)
			a.wake()
	var p := air
	for i in int(sec / STEP):
		if a.dying >= 0.0:
			a.tick_dying(STEP)
			continue
		if verb == "appear_walk":   # đi thật để soi trượt chân
			p += Vector3(sin(face), 0, cos(face)) * walk * STEP
		if verb == "lean" and i == int(span * 0.4 / STEP):
			face -= 1.6
		a.tick(STEP, p, walk, face)
	var name := "%s:%s" % [q[0], q[1]]
	lows[name] = lows.get(name, "") + " %.2f" % _low(a)


## Điểm thấp nhất của lưới sau khi khung xương biến dạng.
func _low(a) -> float:
	var sk: Skeleton3D = a.body.get_parent()
	var skin: Skin = a.body.skin
	var ar: Array = a.body.mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
	var bn: PackedInt32Array = ar[Mesh.ARRAY_BONES]
	var n := bn.size() / vs.size()
	var ms := []
	var up: Transform3D = a.transform if not a.beast else a.transform * a.beast.transform
	for i in skin.get_bind_count():
		var b := skin.get_bind_bone(i)
		if b < 0:
			b = sk.find_bone(skin.get_bind_name(i))
		var g := sk.get_bone_pose(b)   # tự nhân dồn: get_bone_global_pose() giữ mãi kết quả cũ (xem actor.gd)
		while sk.get_bone_parent(b) >= 0:
			b = sk.get_bone_parent(b)
			g = sk.get_bone_pose(b) * g
		ms.append(up * g * skin.get_bind_pose(i))
	var lo := 99.0
	for i in vs.size():
		lo = minf(lo, (ms[bn[i * n]] * vs[i]).y)
	return lo


func _process(_d: float) -> bool:
	frame += 1
	if frame < 6:
		return false
	for k in lows:
		print("THAP ", k, lows[k])
	print("SHEET ", out, " luu=", sv.get_texture().get_image().save_png(out))
	quit(0)
	return true
