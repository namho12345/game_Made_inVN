extends SceneTree
## Đo từng phần của khung hình tốn bao nhiêu trên cấu hình điện thoại: tắt thử từng thứ, xem thời gian GPU, số lệnh vẽ và số tam giác giảm bao nhiêu.
##   godot --path . --resolution 2400x1080 --script res://tests/cost.gd -- [màn 0–39] [số quái=25] [ban: mô hình và lớp phủ của máy bàn] [muc=0–3: mức đồ hoạ] [anh=tệp.png]
## GPU máy bàn chỉ cho biết phần nào nặng hơn phần nào, không cho biết điện thoại chạy bao nhiêu hình/giây.

const N := 90

var game
var frame := 0
var lv := 13
var many := 25
var cases := []
var at := -1
var k := 0
var gpu := []
var cpu := []
var code := []
var last := 0
var base := 0.0
var sun: DirectionalLight3D
var env: Environment


func _initialize() -> void:
	load("res://scripts/save.gd").enabled = false
	load("res://scripts/lang.gd").machine = "vi"
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: lv = int(a[0])
	if a.size() > 1: many = int(a[1])
	game = load("res://scenes/main.tscn").instantiate()
	game.phone = not "ban" in OS.get_cmdline_user_args()
	root.add_child(game)


func _process(_d: float) -> bool:
	if game.menus == null or game.loading or game.icons.tex == null:
		return false
	Engine.max_fps = 0
	frame += 1
	var g = game
	if frame == 2:
		g.save.gfx = 1
		for a in OS.get_cmdline_user_args():
			if a.begins_with("muc="):
				g.save.gfx = int(a.get_slice("=", 1))
		g.use_gfx()
		g.start_level(lv)
	if frame == 6:
		_fill()
	if frame < 60:
		return false
	if frame == 60:
		g.phone = false   # đã dựng xong theo cấu hình điện thoại; bỏ giới hạn số hình, kẻo card đồ hoạ hạ xung thì số đo loạn
		for a in OS.get_cmdline_user_args():
			if a.begins_with("anh="):
				root.get_texture().get_image().save_png(a.substr(4))
				quit(0)
				return true
	for e in g.enemies:
		e.hp = e.max_hp
		if e.left() < 150.0:
			e.d = 60.0
	var vp := root.get_viewport_rid()
	k += 1
	if at >= 0 and k > 30:
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(vp))
		code.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
	if at < 0 or k >= N:
		if at >= 0:
			_say(vp)
			if cases[at][1] != null:
				cases[at][1].call(false)
		at += 1
		k = 0
		gpu = []
		cpu = []
		code = []
		if at >= cases.size():
			quit(0)
			return true
		if cases[at][1] != null:
			cases[at][1].call(true)
	return false


func _fill() -> void:
	var g = game
	seed(5)
	g.gold = 99999
	g.lives = 99999
	var kinds: Array = g.map.towers
	for i in g.slots.size():
		g.build(g.slots[i], kinds[i % kinds.size()])
		for q in i % 3:
			g.upgrade(g.slots[i].tower)
	var types := ["goblin", "orc", "wolf", "shield", "shaman", "assassin", "bat"]
	for i in many:
		var pi: int = i % g.paths.size()
		var e = g.spawn_enemy(types[i % types.size()], 0, pi)
		e.max_hp = 1e7
		e.hp = 1e7
		e.d = 60.0 + (g.paths[pi].total - 260.0) * i / many
	g.countdown = -2.0
	g.spawn_queue.append({"t": 1e9, "type": "goblin", "wave": 0, "path": 0})
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	sun = g.view.find_children("*", "DirectionalLight3D", true, false)[0]
	env = g.view.find_children("*", "WorldEnvironment", true, false)[0].environment
	var vp := root.get_viewport()
	if not g.View3D.lite:   # bản đủ nhưng vẽ cùng số dòng với điện thoại, để so được với nhau
		vp.scaling_3d_scale = minf(1.0, g.Gfx.PHONE[g.gfx].res / float(mini(root.size.x, root.size.y)))
	var scale0: float = vp.scaling_3d_scale
	var aa: int = vp.msaa_3d
	var many_mesh: Array = g.view.find_children("*", "MultiMeshInstance3D", true, false)
	var lone: Array = g.view.get_children().filter(func(c): return c is MeshInstance3D)
	var near: Array = [g.view.get_children().filter(func(c): return c is MeshInstance3D and c.layers == 2), [g.view._water]]
	var show := func(list: Array, on: bool): for c in list: c.visible = on
	print("COST màn %d, khung %s, 3D %.0f%%, %s, %d cụm cây, %d vật lẻ" % [lv, root.size, scale0 * 100, "MSAA %d" % aa, many_mesh.size(), lone.size()])
	cases = [["đủ cả", null], ["đủ cả", null],
		["vẽ lại cảnh tĩnh", func(on):
			g.View3D.keep_still = not on and not g.Gfx.PHONE[g.gfx].sway],
		["bỏ làm nét", func(on): g._glass.visible = not on],
		["bỏ hào quang", func(on): env.glow_enabled = not on],
		["bỏ chỉnh màu", func(on): env.adjustment_enabled = not on],
		["bỏ sương", func(on): env.fog_enabled = not on],
		["bỏ bóng đổ", func(on): sun.shadow_enabled = not on],
		["bỏ khử răng cưa", func(on): vp.msaa_3d = 0 if on else aa],
		["3D 540 dòng", func(on): vp.scaling_3d_scale = scale0 * 0.75 if on else scale0],
		["bỏ cụm cây", func(on): show.call(many_mesh, not on)],
		["bỏ vật lẻ", func(on): show.call(lone.filter(func(c): return c.layers != 2 and c != g.view._water), not on)],
		["bỏ mặt đất", func(on): show.call(near[0], not on)],
		["bỏ nước", func(on): show.call(near[1], not on)],
		["bỏ nhân vật, trụ", func(on): g.stage.visible = not on],
		["bỏ giao diện", func(on): g.hud.visible = not on],
		["bỏ hết 3D", func(on): vp.disable_3d = on],
		["đủ cả", null]]


func _say(vp: RID) -> void:
	gpu.sort()
	cpu.sort()
	code.sort()
	var m: float = gpu[gpu.size() / 2]
	if at <= 1:
		base = m
	var R := RenderingServer
	var inf := func(t, i): return R.viewport_get_render_info(vp, t, i)
	print("  %-18s GPU %.2f ms (%+.0f%%)  CPU vẽ %.2f  code %.1f  | hiện: %d lệnh %dk tam giác | bóng: %d lệnh %dk | 2D: %d lệnh" % [cases[at][0], m, (m / base - 1.0) * 100, cpu[cpu.size() / 2], code[code.size() / 2],
		inf.call(R.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, R.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), inf.call(R.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, R.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000,
		inf.call(R.VIEWPORT_RENDER_INFO_TYPE_SHADOW, R.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), inf.call(R.VIEWPORT_RENDER_INFO_TYPE_SHADOW, R.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000,
		inf.call(R.VIEWPORT_RENDER_INFO_TYPE_CANVAS, R.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)])
