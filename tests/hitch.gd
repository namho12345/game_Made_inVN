extends SceneTree
## Tìm chỗ khựng lần đầu (nạp lưới, dựng mô hình, biên dịch shader) trong ván:
##   godot --path . --fixed-fps 60 --script res://tests/hitch.gd -- [màn 0–39]
## Cứ 12 khung lại gây một việc mới, in khung chậm nhất trong 6 khung sau đó, làm hai vòng: vòng 1 trừ vòng 2 là phần khựng do lần đầu.
## Muốn thấy cả lúc biên dịch shader thật (máy chưa chơi lần nào) thì đổi application/config/name trong một bản sao để bộ đệm shader trống.

const STEP := 12

var game
var lv := 0
var frame := 0
var last := 0
var step := -1
var worst := 0.0
var jobs: Array = []   # [tên, hàm]
var found := {}        # tên → [vòng 1, vòng 2]


func _initialize() -> void:
	load("res://scripts/save.gd").enabled = false
	load("res://scripts/lang.gd").machine = "vi"
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	Engine.max_fps = 0
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: lv = int(a[0])
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)


func _process(_d: float) -> bool:
	if game.menus == null or game.loading or game.icons.tex == null:
		return false
	var now := Time.get_ticks_usec()
	var took := (now - last) / 1000.0
	last = now
	frame += 1
	if frame == 2:
		game.start_level(lv)
	if frame == 6:
		_plan()
	if frame < 60:
		return false
	var k := (frame - 60) % STEP
	if k < 7:
		worst = maxf(worst, took if k > 0 else 0.0)
	if k == 7 and step >= 0:
		var name: String = jobs[step % jobs.size()][0]
		found[name] = found.get(name, []) + [worst]
	if k == 0:
		step += 1
		worst = 0.0
		if step >= jobs.size() * 2:
			var out := ""
			for name in found:
				out += "\n  %-14s %6.1f → %5.1f ms" % [name, found[name][0], found[name][1]]
			print("KHỰNG màn=%d (lần đầu → lần hai)%s" % [lv, out])
			quit(0)
			return true
		if step == jobs.size():
			game.start_level(lv)   # bày lại ván, không nạp lại màn
			game.gold = 99999
		jobs[step % jobs.size()][1].call()
	return false


func _plan() -> void:
	var g = game
	g.gold = 99999
	g.lives = 99999
	g.countdown = -2.0
	var c: Vector2 = g.paths[0].pos_at(g.paths[0].total * 0.5)
	jobs.append(["không làm gì", func(): pass])
	for k in g.Data.ENEMIES:
		jobs.append([k, func():
			var e = g.spawn_enemy(k, 0, 0)
			e.d = 200.0
			e.max_hp = 1e7
			e.hp = 1e7])
	for i in g.map.towers.size():
		var kind: String = g.map.towers[i]
		jobs.append(["xây " + kind, func(): g.build(g.slots[i], kind)])
		for n in 2:
			jobs.append(["%s cấp %d" % [kind, n + 2], func(): g.upgrade(g.slots[i].tower)])
		jobs.append([kind + " nhánh", func(): g.upgrade(g.slots[i].tower, 0)])
	jobs.append(["nổ đá", func(): g.fx.explosion(c, 40.0, false)])
	jobs.append(["nổ lửa", func(): g.fx.explosion(c, 40.0, true)])
	jobs.append(["khói", func(): g.fx.smoke(c)])
	jobs.append(["sét", func(): g.fx.lightning(c, 2.0, c + Vector2(50, 0), 0.5)])
	jobs.append(["chém", func(): g.fx.slash(g.view.at(c, 0.5), 0.0, 1.0, Color.WHITE)])
	jobs.append(["chữ", func(): g.fx.text(c, "+5", Color.WHITE)])
	jobs.append(["thiên thạch", func(): g.cast_ability("meteor", c)])
	jobs.append(["dân quân", func(): g.cast_ability("reinf", c)])
	if g.fx.has_method("spark"):
		jobs.append(["tia lửa", func(): g.fx.spark(g.view.at(c, 0.5), 0.0, true)])
		jobs.append(["chân nước", func(): g.fx.footstep(c, 0.0, 1.0, "water", true)])
		jobs.append(["băng vỡ", func(): g.fx.shatter(g.view.at(c, 0.5), 1.0)])
		jobs.append(["khói than", func(): g.fx.char_smoke(g.view.at(c, 0.5))])
		jobs.append(["tên cắm", func(): g.fx.stick_arrow(c, 0.0, false)])
		jobs.append(["vụn gỗ", func(): g.fx.debris(c, true, 10)])
