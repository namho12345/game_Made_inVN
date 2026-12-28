extends SceneTree
## Chụp cận cảnh nhân vật, mỗi người một ô lớn, ánh sáng giống trong trận:
##   godot --path . --script res://tests/portrait.gd -- anh.png hero,hero_nguyet[=động tác] [cỡ ô=420] [góc quay=0.45] [số cột=5]

const Actor = preload("res://scripts/view/actor.gd")
const V = preload("res://scripts/view/view3d.gd")
var frame := 0
var sv: SubViewport
var out := ""


func _initialize() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	var a := OS.get_cmdline_user_args()
	out = a[0]
	var who := a[1].split(",")
	var cell := int(a[2]) if a.size() > 2 else 420
	var face := float(a[3]) if a.size() > 3 else 0.45
	var cols := mini(int(a[4]) if a.size() > 4 else 5, who.size())
	var rows := ceili(float(who.size()) / cols)
	sv = SubViewport.new()
	sv.size = Vector2i(cols, rows) * cell
	sv.own_world_3d = true
	sv.msaa_3d = root.msaa_3d
	sv.scaling_3d_scale = root.scaling_3d_scale
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.9 * rows
	sv.add_child(cam)
	var e := deg_to_rad(28.0)
	cam.position = Vector3(0, sin(e), cos(e)) * 40.0
	cam.rotation.x = -e
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.6, 0)
	sun.light_color = Color("#ffedc4")
	sun.light_energy = 1.12
	sun.shadow_enabled = true
	sv.add_child(sun)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#8a9a72")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#a9c8ee")
	env.ambient_light_energy = 0.46
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 1.6
	we.environment = env
	sv.add_child(we)
	for i in who.size():
		var q := who[i].split("=")
		var x := Node3D.new()
		sv.add_child(x)
		var c := Vector2(i % cols - (cols - 1) / 2.0, (rows - 1) / 2.0 - i / cols) * 2.9
		var at := cam.basis * Vector3(c.x, c.y - 1.05, 0.0)
		var act = Actor.new()
		x.add_child(act)
		act.setup(q[0], at, face)
		act.scl = 1.05 if act.beast == null else 1.6
		act._born = 9.0
		for s in 20:
			act.tick(0.02, at, 0.0, face)
		if q.size() > 1:
			act.anim.play(q[1])
			act.anim.seek(0.4, true)


func _process(_d: float) -> bool:
	frame += 1
	if frame < 6:
		return false
	sv.get_texture().get_image().save_png(out)
	return true
