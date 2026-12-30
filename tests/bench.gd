extends SceneTree
## Đo thời gian mỗi khung hình lúc quái đông nhất (mở cửa sổ, tắt đồng bộ màn hình):
##   godot --path . --fixed-fps 60 --script res://tests/bench.gd -- [màn 0–39] [số quái=70] [số khung=600] [song|chet] [tệp csv]
## song: quái không chết. chet: quái gục liên tục đủ kiểu, thỉnh thoảng cả đám nổ một lúc; con mới ra bù cho đủ quân số.
## Có --fixed-fps thì lượt nào cũng diễn ra y hệt nhau: chạy vài lượt rồi lấy số NHỎ NHẤT của từng khung là lọc được nhiễu của máy.
## Tệp csv: mỗi khung một dòng (ms): cả khung, luật chơi, nhân vật, tháp + đạn + mặt đất, dựng hình phía CPU, GPU.

const WARM := 100

var game
var frame := 0
var lv := 9
var many := 70
var total := 600
var dying := false
var csv := ""
var last := 0
var kills := 0
var part := [0, 0, 0]
var types := ["goblin", "orc", "wolf", "shield", "shaman", "assassin", "bat"]
var rows: Array[PackedFloat32Array] = []


func _initialize() -> void:
	load("res://scripts/save.gd").enabled = false
	load("res://scripts/lang.gd").machine = "vi"
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	Engine.max_fps = 0
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: lv = int(a[0])
	if a.size() > 1: many = int(a[1])
	if a.size() > 2: total = int(a[2])
	if a.size() > 3: dying = a[3] == "chet"
	if a.size() > 4: csv = a[4]
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)


func _process(delta: float) -> bool:
	if game.menus == null or game.loading or game.icons.tex == null:
		return false
	var now := Time.get_ticks_usec()
	var took := (now - last) / 1000.0
	last = now
	frame += 1
	var g = game
	var vp := root.get_viewport_rid()
	if frame > WARM:   # số của khung vừa xong
		rows.append(PackedFloat32Array([took, part[0] / 1000.0, part[1] / 1000.0, part[2] / 1000.0, RenderingServer.viewport_get_measured_render_time_cpu(vp), RenderingServer.viewport_get_measured_render_time_gpu(vp)]))
		if rows.size() % 150 == 0 and rows.size() < total:   # trên máy test thuê, phiên có thể bị cắt trước khi đo xong
			print("BENCH_TAM %d khung:%s" % [rows.size(), _summary()])
	if frame >= WARM + total:
		_report()
		return true
	if frame == 2:
		g.start_level(lv)
	if frame == 6:
		seed(5)
		g.gold = 99999
		g.lives = 99999
		var kinds: Array = g.map.towers
		for i in g.slots.size():
			g.build(g.slots[i], kinds[i % kinds.size()])
			g.upgrade(g.slots[i].tower)
		for i in many:
			var pi: int = i % g.paths.size()
			var e = g.spawn_enemy(types[i % types.size()], 0, pi)
			e.d = 60.0 + (g.paths[pi].total - 260.0) * i / many
			e.max_hp = 1e7
			e.hp = 1e7
			e._place()
		g.countdown = -2.0
		g.spawn_queue.append({"t": 1e9, "type": "goblin", "wave": 0, "path": 0})
		RenderingServer.viewport_set_measure_render_time(vp, true)
		g.set_process(false)   # từ đây tự gọi từng phần để đo riêng
		print("BENCH_VAO_TRAN sau %.1f giây, mức đồ hoạ %d, chip %s" % [Time.get_ticks_msec() / 1000.0, g.gfx, RenderingServer.get_video_adapter_name()])
	if frame > 6:
		for e in g.enemies:   # giữ quân số không đổi suốt lúc đo
			if e.left() < 120.0:
				e.d = 60.0
		if dying and frame > WARM / 2:
			_kill()
		_drive(delta)
	return false


## Như game._process, chỉ thêm đồng hồ.
func _drive(dt: float) -> void:
	var g = game
	var s = g.stage
	var t0 := Time.get_ticks_usec()
	g.step(dt)
	g.view.shake = g.shake if g.save.shake else 0.0
	g.view.drift = false
	var t1 := Time.get_ticks_usec()
	s._t += dt
	if "now" in s:
		s.now = g.t
	s.Actor.thrift = s._actors.size() > 40
	s._sync_actors(dt)
	var t2 := Time.get_ticks_usec()
	s._sync_towers(dt)
	s._sync_shots(dt)
	s._sync_ground()
	part = [t1 - t0, t2 - t1, Time.get_ticks_usec() - t2]


## 10 con gục mỗi giây, mỗi giây rưỡi thêm một phát thiên thạch giữa chỗ đông.
func _kill() -> void:
	var g = game
	if frame % 90 == 0:
		var mid = g.enemies[g.enemies.size() / 2]
		g.explode(mid.position, {"k": "meteor", "hub": mid.position, "wide": 80.0, "R": 80.0, "dmg": 1e9, "dtype": "true"})
	elif frame % 6 == 0:
		var e = g.enemies[(kills * 7) % g.enemies.size()]
		var how: Array = [{"cause": "blade", "from": e.position + Vector2(20, 0)}, {"cause": "arrow", "from": e.position + Vector2(0, 90)}, {"cause": "burn"}, {"cause": "ice", "from": e.position}, {"cause": "blast", "from": e.position + Vector2(-20, 5), "heavy": true}]
		kills += 1
		if e.has_method("look"):
			e.hurt(1e9, "burn" if kills % 5 == 2 else "true", 0.0, how[kills % 5])
		else:
			e.hurt(1e9, "burn" if kills % 5 == 2 else "true")
	for i in 4:
		if g.enemies.size() >= many:
			break
		var e = g.spawn_enemy(types[(frame + i) % types.size()], 0, (frame + i) % g.paths.size())
		e.max_hp = 1e7
		e.hp = 1e7


func _report() -> void:
	if csv != "":
		var f := FileAccess.open(csv, FileAccess.WRITE)
		for r in rows:
			f.store_line(",".join(Array(r).map(func(x): return "%.3f" % x)))
	print("BENCH màn=%d quái=%d %s (giữa/p95/chậm nhất, ms)%s  lệnh vẽ=%d" % [lv, game.enemies.size(), "chết" if dying else "sống", _summary(), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	quit(0)


func _summary() -> String:
	var out := ""
	var names := ["khung", "luật", "nhân vật", "tháp", "vẽ cpu", "gpu"]
	for c in names.size():
		var v := []
		for r in rows:
			v.append(r[c])
		v.sort()
		out += "  %s %.2f/%.2f" % [names[c], v[v.size() / 2], v[int(v.size() * 0.95)]]
		if c == 0:
			out += "/%.2f" % v[-1]
	return out
