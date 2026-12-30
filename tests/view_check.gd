extends SceneTree
## Kiểm tra phần hình ở những lúc dễ hỏng: đòn đang chờ chạm mà chết, bán trại, tạm dừng, thắng thua, chơi lại, đổi màn...
## Chạy headless thì phần hình thoát sớm nên phải có renderer thật. --fixed-fps cho giờ chạy đều và chạy nhanh hết cỡ:
##   godot --path . --fixed-fps 60 --script res://tests/view_check.gd -- [màn=0] [số giây chơi dài=20]

const V = preload("res://scripts/view/view3d.gd")
const Heroes = preload("res://scripts/heroes.gd")
const DT := 1.0 / 60.0
const TOO_LONG := 100000   # quá ngần này khung hình là có chỗ treo


const ErrorCount = preload("res://tests/error_count.gd")

var game
var fails := 0
var frame := 0
var lv := 0
var soak := 20.0
var errors := ErrorCount.new()


func _initialize() -> void:
	OS.add_logger(errors)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	DisplayServer.window_set_size(Vector2i(480, 320))   # không ai nhìn, vẽ nhỏ cho nhanh
	load("res://scripts/save.gd").enabled = false
	load("res://scripts/lang.gd").machine = "vi"
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: lv = int(a[0])
	if a.size() > 1: soak = float(a[1])
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	_run()


func _process(_d: float) -> bool:
	frame += 1
	if frame > TOO_LONG:
		print("HỎNG: chạy mãi không xong")
		quit(1)
	return false


func _check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		print("HỎNG: ", what)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	while game.menus == null or game.loading or game.icons.tex == null:
		await process_frame
	seed(3)
	if DisplayServer.get_name() == "headless":
		_check(false, "phải chạy có hình, đừng để --headless")
	else:
		for s in Heroes.ORDER.size():
			game.save.stars["__thu%d" % s] = 999
		game.start_level(lv)
		await _ready_level()
		game.save.gfx = 3   # máy chạy test chậm thì Tự động sẽ đổi mức giữa chừng
		game.use_gfx()
		for part in ["_sharp", "_levels", "_meteor", "_boss_down", "_linger", "_hero", "_stomp", "_crowd", "_sell", "_aid", "_new_houses", "_escape", "_pause", "_ending", "_restart", "_menus", "_travel", "_resume", "_dice", "_weather", "_soak"]:
			var t0 := Time.get_ticks_msec()
			var e0 := errors.n
			await call(part)
			_check(errors.n == e0, "%s: có lỗi script" % part)
			print("%s %.1f giây" % [part, (Time.get_ticks_msec() - t0) / 1000.0])
	print("VIEW_DONE màn=%d fails=%d" % [lv, fails])
	quit(1 if fails > 0 else 0)


func _ready_level() -> void:
	while game.loading or not game.view.is_ready:
		await process_frame
	await _frames(3)


# ---------------------------------------------------------------- dựng cảnh

## Ván mới không có quái nào tự ra và không tự thắng.
func _board() -> void:
	game.new_game()
	game.gold = 99999
	_hold_wave()


func _hold_wave() -> void:
	game.countdown = -2.0
	game.spawn_queue.assign([{"t": 1e9, "type": "goblin", "wave": 0, "path": 0}])


## Con quái đứng yên giữa đường, xa tướng.
func _foe(kind: String, d := 200.0):
	var e = game.spawn_enemy(kind, 0)
	e.d = d
	e.spd = 0.0
	e._place()
	return e


func _rec(o):
	return game.stage._actors.get(o.get_instance_id())


func _blow(at: Vector2, lag := 0.0, heavy := false) -> Dictionary:
	return {"cause": "blade", "from": at + Vector2(12, 5), "lag": lag, "heavy": heavy}


## Số hình đang có trong lớp hình, không tính lá cờ tập kết.
func _shown() -> int:
	return game.stage.get_children().filter(func(n): return not n.is_queued_for_deletion() and n != game.stage._flag).size()


# ---------------------------------------------------------------- từng tình huống

## Nhân vật không có viền.
func _sharp() -> void:
	_board()
	for k in game.Data.ENEMIES:
		var a = _rec(await _born(k)).a
		var mesh: Mesh = a.body.mesh
		var mat: Material = a.body.material_override if a.body.material_override != null else mesh.surface_get_material(0)
		_check(mat.next_pass == null, "%s: vẫn còn viền" % k)


## Bốn mức đồ hoạ: khung 3D đúng cỡ; mức nào vẽ sẵn nền thì nền phải chụp được, phóng to thì bỏ, đứng yên thì chụp lại,
## và nhìn phải giống hệt lúc vẽ thẳng.
func _levels() -> void:
	_board()
	game.view.settle()
	for i in 4:
		var q: Dictionary = game.Gfx.DESK[i]
		game.save.gfx = i
		game.use_gfx()
		await _frames(12)
		_check(is_equal_approx(root.scaling_3d_scale, q.res / 100.0) and root.msaa_3d == q.aa, "mức %d: khung 3D sai cỡ" % i)
		_check(game.view.still.on != q.sway, "mức %d: nền vẽ sẵn đang %s" % [i, game.view.still.on])
		_check(game.view.blobs.visible == (q.shadow == 1) and game.view._sun.shadow_enabled == (q.shadow == 2), "mức %d: sai loại bóng" % i)
	game.save.gfx = 0
	game.use_gfx()
	await _frames(2)
	var discs: MultiMesh = game.view.blobs._live.multimesh
	var before: int = discs.visible_instance_count
	await _born("goblin")
	await _frames(2)
	_check(discs.visible_instance_count > maxi(before, 0) and game.view.blobs._fixed.multimesh.visible_instance_count > 20, "bóng tròn: quái mới ra mà không có bóng, hoặc cây cối không có bóng")
	_board()
	game.save.gfx = 1
	game.use_gfx()
	await _frames(12)
	# rung màn hình: chỉ xê khung hình, không được bỏ ảnh nền
	var taken: int = game.view.still.shots
	var kept: bool = game.view.still.on
	var most := 0.0
	game.shake = 12.0
	for i in 40:
		await _frames(1)
		kept = kept and game.view.still.on
		most = maxf(most, game.view.slid.length())
	_check(kept and game.view.still.shots == taken, "rung màn hình làm mất ảnh nền")
	_check(most > 0.0 and most < 0.03, "rung màn hình xê khung %.4f" % most)
	_check(game.view.slid == Vector2.ZERO and game.view.cam.projection == Camera3D.PROJECTION_PERSPECTIVE, "rung xong mà khung hình chưa về chỗ cũ")
	game.stage.visible = false
	await _frames(3)
	var a := _tone()
	game.View3D.keep_still = false
	await _frames(3)
	_check(not game.view.still.on, "tắt nền vẽ sẵn mà vẫn dùng")
	var b := _tone()
	game.View3D.keep_still = true
	game.stage.visible = true
	for k in a.size():
		var d := absf(a[k].r - b[k].r) + absf(a[k].g - b[k].g) + absf(a[k].b - b[k].b)
		_check(d < 0.06, "góc %d: nền vẽ sẵn lệch màu %.3f, %s thay vì %s" % [k, d, a[k], b[k]])
	await _frames(12)
	var had: int = game.view.still.shots
	game.view.set_zoom(1.8)
	await _frames(3)
	_check(not game.view.still.on, "đang phóng bản đồ mà vẫn dùng nền cũ")
	for t in 200:
		if game.view.still.on:
			break
		await _frames(1)
	_check(game.view.still.on and game.view.still.shots > had, "phóng xong không chụp lại nền")
	game.view.set_zoom(1.0)
	game.view.settle()
	game.save.gfx = 3
	game.use_gfx()
	await _frames(3)


## Màu trung bình của 4×3 mảng trên màn hình.
func _tone() -> Array:
	var im := root.get_texture().get_image()
	while im.get_width() >= 8 and im.get_height() >= 6:   # thu đôi từng bước mới ra trung bình thật
		im.resize(im.get_width() / 2, im.get_height() / 2, Image.INTERPOLATE_BILINEAR)
	im.resize(4, 3, Image.INTERPOLATE_BILINEAR)
	var out := []
	for y in 3:
		for x in 4:
			out.append(im.get_pixel(x, y))
	return out


func _born(kind: String):
	var e = _foe(kind)
	await _frames(2)
	return e


## Thiên thạch rơi cạnh cây: phải có hố, cây đổ, cỏ cháy; đợi đủ lâu hoặc bày ván mới thì mọi cây cỏ về đúng chỗ cũ.
func _meteor() -> void:
	_board()
	var S = game.view.scars
	var at := Vector2.INF
	var was := {}
	for q in game.view.plots:
		for i in q.at.size():
			was[[q.mm, i]] = q.mm.get_instance_transform(i)
			if not q.low and at == Vector2.INF and Rect2(150, 150, 660, 340).has_point(q.at[i]) and game.view._water_near(q.at[i] + Vector2(50, 0)) > 20.0:
				at = q.at[i] + Vector2(50, 0)
	_check(at != Vector2.INF, "màn này không có cây nào để thử")
	for again in 2:
		var t0 := Time.get_ticks_usec()
		S.hit(at, 1.0)
		S.hit(at + Vector2(-46, 0), 1.0)
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		_check(ms < 40.0, "một lần rơi mà khựng %.0f ms" % ms)
		_check(S._pits.size() == 2 and not S.logs.is_empty() and game.view.plots.any(func(q): return not q.off.is_empty()), "thiên thạch rơi mà cây cối không sao")
		if again == 1:
			S.follow(game.fx, 3.0)
			S.clear()   # bày ván mới giữa lúc cây còn đổ
		for t in 400 * (1 - again):
			S.follow(game.fx, 0.1)
			if t % 40 == 0:
				await _frames(1)
		_check(S._pits.is_empty() and S.logs.is_empty() and S._grass.is_empty(), "lâu rồi mà hố chưa lành, cây chưa mọc lại")
		for q in game.view.plots:
			_check(q.off.is_empty(), "còn cây bị ẩn")
			for i in q.at.size():
				if not was[[q.mm, i]].is_equal_approx(q.mm.get_instance_transform(i)):
					_check(false, "cây mọc lại sai chỗ")
					break


## Trùm gục: thời gian chậm lại, máy quay dí vào, rồi mọi thứ về đúng như cũ. Hố đạn đá không đụng tới cây.
func _boss_down() -> void:
	var S = game.view.scars
	for q in [["chief", 1, 1.0], ["wolfking", 2, 1.0], ["king", 2, 1.4], ["serpent", 1, 1.0], ["golem", 1, 1.0], ["treant", 2, 1.0]]:
		_board()
		game.speed = q[1]
		game.view.set_zoom(q[2])
		await _frames(30)
		var e = _foe(q[0], 260.0)
		await _frames(20)
		e.hurt(1e7, "true", 0.0, _blow(e.position, 0.0, true))
		var slow := 1.0
		var near := 0.0
		var jolt := 0.0
		var n := 0
		while n < 420 and (n < 60 or game._slow < 1.0 or game.view.gazing()):
			await _frames(1)
			slow = minf(slow, game._slow)
			near = maxf(near, game.view._zoom_now)
			jolt = maxf(jolt, game.shake)
			n += 1
		_check(slow < 0.4 and near > 1.6 and jolt > 13.0, "%s gục mà không có cảnh: chậm %.2f, gần %.2f, rung %.1f" % [q[0], slow, near, jolt])
		_check(n < 300, "%s: cảnh gục dài quá, %d khung" % [q[0], n])
		await _frames(60)
		_check(game._slow == 1.0 and game.view.gaze == Vector2.INF and absf(game.view._zoom_now - game.view.zoom) < 0.01 and is_equal_approx(game.view.zoom, q[2]), "%s gục xong máy quay không về chỗ cũ" % q[0])
	game.speed = 1
	# hai trùm chết cùng lúc, rồi bày ván mới giữa lúc đang quay chậm
	_board()
	var a = _foe("king", 200.0)
	var b = _foe("golem", 320.0)
	await _frames(20)
	for e in [a, b]:
		e.hurt(1e7, "true", 0.0, _blow(e.position, 0.0, true))
	await _frames(20)
	_check(game._slow < 1.0, "hai trùm gục mà không quay chậm")
	game.new_game()
	_check(game._slow == 1.0 and game._drama == 0.0 and game.view.gaze == Vector2.INF, "ván mới còn dính cảnh quay chậm")
	# nền chụp sẵn đứng yên, hoặc tắt rung màn hình: không dí máy quay
	for how in ["keep", "shake"]:
		_board()
		var keep: bool = game.view.keep_still
		game.view.keep_still = how == "keep"
		game.save.shake = how != "shake"
		game.boss_falls(Vector2(480, 320), 0.5)
		_check(game.view.gaze == Vector2.INF and game._drama > 0.0, "%s: máy quay vẫn dí" % how)
		game.view.keep_still = keep
		game.save.shake = true
	_board()
	var rev: int = game.view.rev
	for i in 40:
		S.hit(game.paths[0].pos_at(80.0 + i * 14.0), 0.5, false)
	_check(S._pits.size() > 0 and S._pits.size() <= S.MAX_QUICK, "hố đạn đá: %d cái" % S._pits.size())
	_check(S.logs.is_empty() and S._grass.is_empty() and game.view.rev == rev, "đạn đá làm đổ cây")
	for i in 220:
		S.follow(game.fx, 0.1)
	_check(S._pits.is_empty(), "hố đạn đá không lành")
	game.view.set_zoom(1.0)


## Hết máu nhưng lưỡi chưa chạm: đứng nguyên chỗ tới đúng lúc chạm rồi mới gục, sau đó dọn sạch.
func _linger() -> void:
	for sp in [1, 2]:
		_board()
		game.speed = sp
		var foes := []
		for q in [["goblin", 0.0], ["orc", 0.0], ["ogre", 0.0], ["wolf", 0.0], ["bat", 0.0], ["goblin", 0.5]]:
			foes.append(_foe(q[0], 120.0 + foes.size() * 45.0))
		await _frames(30)
		var late = _foe("orc", 420.0)   # vừa trồi khỏi đất đã trúng đòn chí tử
		await _frames(4)
		foes.append(late)
		var recs := []
		var base := []
		for e in foes:
			var r = _rec(e)
			recs.append(r)
			base.append(V.flat(e.position, r.h + r.a.air))
			e.hurt(1.0, "true", 0.0, _blow(e.position, 0.0, true))
			e.hurt(1e6, "true", 0.0, _blow(e.position, 0.6))
		var due: float = game.t + 0.6
		var far := 0.0
		var low := 0.0
		await _frames(2)
		while game.t < due - 0.05:
			_check(is_equal_approx(game.stage.now, game.t), "x%d: giờ của hình lệch giờ ván" % sp)
			for i in recs.size():
				_check(recs[i].lingering, "x%d: %s gục trước khi lưỡi chạm" % [sp, recs[i].name])
				var off: Vector3 = recs[i].a.position - base[i]
				if i < recs.size() - 1:
					far = maxf(far, off.length())
				low = minf(low, off.y)
			await process_frame
		_check(far < 0.3, "x%d: đứng chờ gục mà trôi đi %.2f m" % [sp, far])
		_check(low > -0.7, "x%d: đang trồi lên mà lún xuống %.2f m" % [sp, low])
		await _frames(10)
		_check(game.stage.lingering.is_empty() and game.stage._dying.size() == recs.size(), "x%d: chạm rồi thì phải gục" % sp)
		await _frames(300)
		_check(game.stage._dying.is_empty() and _shown() == game.heroes.size(), "x%d: xác phải được dọn, còn %d hình" % [sp, _shown()])
	game.speed = 1


## Tướng ngất ngay khung hình vừa bấm chiêu, đang lướt, đang vung; rồi tỉnh lại.
func _hero() -> void:
	for id in Heroes.ORDER:
		game.save.heroes = [id, "phong" if id != "phong" else "nguyet"]
		_board()
		await _frames(5)
		var h = game.heroes[0]
		var near: Dictionary = game.near_path(h.position)
		var foes := []
		for i in 3:
			var e = game.spawn_enemy("orc", 0, near.path)
			e.max_hp = 1e6
			e.hp = 1e6
			e.d = near.d - 10.0 + i * 12.0
			e._place()
			foes.append(e)
		await _frames(50)
		_check(h.cast(foes[1].position), "%s phải ra được chiêu" % id)
		if id == "hac":
			await _frames(40)   # đang lướt thì không ai đánh trúng được
			h.skill_cd = 0.0
			h.cast(foes[1].position)
			h._dash.clear()
		h.hurt(1e6, foes[0] if id != "hac" else null, _blow(h.position, 0.4))
		h.respawn = 1.5
		var r = _rec(h)
		await _frames(12)
		_check(h.dead and r.lingering and not r.a.fainted, "%s: đòn chưa chạm thì còn đứng" % id)
		await _frames(30)
		_check(r.a.fainted and not r.lingering and game.stage.heads.has(h.get_instance_id()), "%s: đòn chạm thì nằm ngất" % id)
		for e in foes:
			e.d = 30.0
			e.blocker = null
			e.spd = 0.0
		while h.dead:
			await process_frame
		await _frames(2)
		_check(_rec(h) == r and not r.a.fainted, "%s: hết giờ thì tỉnh lại" % id)
		_check(r.a.anim.current_animation == "getup", "%s: vừa tỉnh phải chống tay đứng dậy, không diễn lại chiêu cũ (%s)" % [id, r.a.anim.current_animation])
		_check(not game.stage.heads.has(h.get_instance_id()), "%s: tỉnh rồi thì bỏ chỗ vẽ sao" % id)
		await _frames(30)
	game.save.heroes = ["phong", "nguyet"]


## Trùm giậm đất: tiếng nổ, vòng bụi phải tới đúng lúc vũ khí nện xuống, không phải lúc đang giơ tay gọi quân.
func _stomp() -> void:
	const Moves = preload("res://scripts/view/moves.gd")
	for kind in ["chief", "golem"]:
		_board()
		var e = _foe(kind)
		await _frames(5)
		e.skill_cd = 0.0
		while e.skill_n == 0:
			await process_frame
		await _frames(2)
		_check(_rec(e).a.anim.current_animation == Moves.STOMP[0], "%s giậm đất mà lại diễn %s" % [kind, _rec(e).a.anim.current_animation])
		await _frames(30)


## Quá nhiều đòn trong một khung hình, quái chết trước khi kịp thấy, chết cháy, đóng băng, nổ dây chuyền.
func _crowd() -> void:
	_board()
	await _frames(3)
	var e = _foe("orc")
	e.max_hp = 1e5
	e.hp = 1e5
	await _frames(5)
	for i in 40:
		e.hurt(3.0, "true", 0.0, _blow(e.position, 0.02 * (i % 10)))
	await _frames(3)
	var r = _rec(e)
	_check(r.wait.size() <= 12, "đòn chờ dồn lại %d mục" % r.wait.size())
	await _frames(30)
	_check(r.wait.is_empty() and is_equal_approx(e.hp_seen(), e.hp), "đòn chạm hết thì thanh máu phải khớp")
	for kind in ["orc", "imp", "bat", "king"]:   # còn ngoài mép bản đồ, chưa có hình
		var q = game.spawn_enemy(kind, 0)
		q.d = -14.9
		q.spd = 0.0
		q._place()
		q.hurt(1e6, "true", 0.0, _blow(q.position, 0.3))
	for i in 60:
		var q = _foe(["orc", "imp", "wolf", "bat", "goblin", "serpent"][i % 6], 60.0 + i * 5.0)
		q.spd = 20.0
	await _frames(20)
	_check(game.stage.Actor.thrift, "trên 40 con phải vào chế độ tiết kiệm")
	for q in game.enemies.duplicate():
		match q.get_instance_id() % 4:
			0:
				q.burn(1e6, 1.0)
				if q.def.get("fireproof", false):
					q.hurt(1e6, "burn")
			1: q.hurt(1e6, "magic", 0.0, {"cause": "ice", "from": q.position})
			2: q.hurt(1e6, "true", 0.0, {"cause": "blast", "from": q.position, "heavy": true})
			3: q.hurt(1e6, "true", 0.0, _blow(q.position, 0.2))
	await _frames(300)
	_check(game.enemies.is_empty() and _shown() == game.heroes.size(), "cả đám gục thì phải dọn sạch, còn %d hình" % _shown())


## Bán trại đúng lúc lính vừa hết máu, vừa hồi sinh; nâng cấp lúc lính đang đánh.
func _sell() -> void:
	_board()
	var slot: Dictionary = game.slots[1]
	game.build(slot, "barracks")
	await _frames(40)
	var men: Array = slot.tower.soldiers.duplicate()
	men[0].hurt(1e6, null, _blow(men[0].position, 0.4))
	await _frames(2)
	men[1].hurt(1e6, null, _blow(men[1].position, 0.4))
	game.upgrade(slot.tower)
	game.sell(slot.tower)
	await _frames(3)
	_check(game.stage.lingering.size() <= 1, "bán trại rồi thì lính vừa ngã không được đứng lại")
	await _frames(280)
	_check(_shown() == game.heroes.size(), "bán trại xong còn sót %d hình" % _shown())
	game.build(slot, "barracks")
	var u = slot.tower.soldiers[0]
	await _frames(10)
	u.hurt(1e6)
	u.respawn = 0.5
	await _frames(5)
	_check(_rec(u) == null, "lính gục thì hình cũ phải tách ra để diễn cảnh ngã")
	await _frames(40)
	_check(not u.dead and _rec(u) != null and _rec(u).wait.is_empty(), "lính hồi sinh phải có hình mới, không mang đòn cũ")


## Trống Trận và Lò Thuốc Độc: năm dáng đều dựng được, dùi nện đúng lúc trống vang, bình bay từ tay ra, quái dính độc đổi màu, bán đi thì sạch.
func _aid() -> void:
	for k in ["drum", "poison"]:
		for look in 5:
			_board()
			var slot: Dictionary = game.slots[0]
			var allow: Array = game.map.towers
			game.map.towers = [k]
			game.build(slot, k)
			game.map.towers = allow
			var tw = slot.tower
			for i in mini(look, 2):
				game.upgrade(tw)
			if look >= 3:
				game.upgrade(tw, look - 3)
			var at: Dictionary = game.near_path(tw.position)
			var foes := []
			for i in 3:
				var e = game.spawn_enemy("orc", 0, at.path)
				e.d = at.d - i * 14.0
				e.spd = 0.0
				e.max_hp = 1e5
				e.hp = 1e5
				e._place()
				foes.append(e)
			var hit := false
			var flew := false
			var beats := 0
			var was: float = tw.shot_at
			for i in 200:
				await process_frame
				var r = game.stage._towers.get(tw.get_instance_id())
				if tw.shot_at != was:
					was = tw.shot_at
					beats += 1
					if k == "drum" and beats > 1:
						var h: float = r.crew[0].pound if look == 4 else r.crew[0].beat.x
						hit = hit or h < 0.35
				if k == "poison":
					flew = flew or game.projectiles.any(func(p): return p.has("lift") and p.has("_pos"))
			_check(beats > 1, "%s dáng %d phải hoạt động đều" % [k, look])
			_check(hit if k == "drum" else flew, "%s dáng %d: người trong trụ không làm đúng nhịp" % [k, look])
			if k == "poison":
				_check(foes.any(func(e): return e.poison_t > 0.0 and _rec(e).tint.g > 1.1), "quái trúng độc phải đổi màu")
				foes[0].poison(1e8, 1.0, tw)
				await _frames(3)
				_check(foes[0] == null or not is_instance_valid(foes[0]) or foes[0].dead, "độc mạnh phải giết được quái")
			game.sell(tw)
			await _frames(3)
			_check(game.stage._towers.is_empty(), "bán trụ thì hình phải mất")
	_board()


## Lò Chông và Nhà Diều: năm dáng đều dựng được và có đạn bay ra, chông nằm trên đường có hình đúng số ụ. Chiêu của nhà nào cũng phải vẽ được.
func _new_houses() -> void:
	for k in game.Data.TOWERS:
		for look in (5 if k in ["spike", "kite", "wheel"] else 1):
			_board()
			var slot: Dictionary = game.slots[0]
			var allow: Array = game.map.towers
			game.map.towers = [k]
			game.build(slot, k)
			game.map.towers = allow
			var tw = slot.tower
			var full: bool = not k in ["spike", "kite", "wheel"] or look >= 3
			for i in 2 if full else look:
				game.upgrade(tw)
			if full:
				game.upgrade(tw, maxi(look - 3, 0))
				for i in 3:
					for r in 3:
						game.learn(tw, i)
			var at: Dictionary = game.near_path(tw.position)
			for i in 4:
				var e = game.spawn_enemy(["orc", "bat", "shield", "bat"][i] if k == "kite" else ["orc", "digger", "shield", "orc"][i], 0, at.path)
				e.d = at.d - i * 14.0
				e.spd = 0.0
				e.max_hp = 1e5
				e.hp = 1e5
				e._place()
			var flew := false
			var laid := 0
			var beamed := false
			for i in 260:
				await process_frame
				flew = flew or game.projectiles.any(func(p): return p.has("_pos"))
				laid = maxi(laid, game.traps.size())
				beamed = beamed or not tw.beams.is_empty() and not game.stage.trails.is_empty()
				if game.stage._trap_n.size() != game.traps.size():
					_check(absi(game.stage._trap_n.size() - game.traps.size()) <= 2, "%s: hình ụ chông không khớp số ụ" % k)
			if k == "mirror":
				_check(beamed, "gương phải thấy tia nắng")
			if k in ["spike", "kite", "wheel"]:
				_check(flew, "%s dáng %d phải có thứ bay ra" % [k, look])
				_check(k != "spike" or laid > 0, "lò chông dáng %d phải có chông nằm trên đường" % look)
			game.sell(tw)
			await _frames(3)
			_check(game.stage._towers.is_empty(), "bán %s thì hình phải mất" % k)
	_board()
	await _frames(3)
	_check(game.stage._trap_n.is_empty(), "ván mới thì không còn ụ chông nào")


## Quái thoát vào cổng thì đi tiếp ra khỏi màn hình rồi mới biến, kể cả khi vừa dính đòn chưa chạm. Tên đang đuổi theo thì cắm đất.
func _escape() -> void:
	_board()
	game.lives = 100
	var e = _foe("orc", game.paths[0].total - 60.0)
	await _frames(5)
	e.spd = 60.0
	game.projectiles.append({"k": "arrow", "p": e.position + Vector2(-300, 0), "lp": e.position, "h0": 1.7, "h1": 0.4, "tgt": e, "spd": 200.0, "dmg": 1, "dtype": "phys", "gone": 0.0, "k01": 0.0, "pierce": 0.0})
	while is_instance_valid(e) and not e.dead:
		if e.left() < 3.0:
			e.hurt(1.0, "true", 0.0, _blow(e.position, 0.5))
		await process_frame
	await _frames(2)
	_check(game.lives < 100 and game.stage.lingering.is_empty() and game.stage._dying.is_empty(), "vào cổng thì không diễn cảnh gục")
	_check(_shown() == game.heroes.size() + 2 and game.stage._leaving.size() == 1, "chỉ còn tướng, mũi tên và con đang đi khuất")
	var from: Vector2 = game.stage._leaving[0].last
	await _frames(5)
	_check(game.stage._leaving.size() == 1 and game.stage._leaving[0].last.distance_to(from) > 1.0, "qua cổng rồi quái phải đi tiếp")
	await _frames(120)
	_check(game.projectiles.is_empty() and game.stage.lost_count() == 0 and game.fx._stuck.size() == 1, "tên mất đích phải cắm xuống đất")
	for i in 600:
		if game.stage._leaving.is_empty():
			break
		await process_frame
	await _frames(2)
	var left: Array = game.stage.get_children().filter(func(n): return n.is_in_group("nguoi") and not n.is_queued_for_deletion())
	_check(game.stage._leaving.is_empty() and left.size() == game.heroes.size(), "đi khuất rồi thì hình phải được dọn, còn %d người" % left.size())


## Tạm dừng: không gì thuộc ván được nhúc nhích. Chơi tiếp thì việc đang hoãn chạy nốt.
func _pause() -> void:
	_board()
	await _frames(3)
	var e = _foe("orc")
	var live = _foe("goblin", 260.0)
	await _frames(5)
	e.hurt(1e6, "true", 0.0, _blow(e.position, 0.4, true))
	game.fx.explosion(live.position, 40.0, true)
	game.shake = 6.0
	await _frames(4)
	game.toggle_pause()
	await _frames(2)
	var look := func() -> Array:
		return [game.t, game.stage.now, game.fx._now, game.fx._later.size(), game.stage.lingering.size(), _rec(live).a.transform, _rec(live).a.anim.current_animation_position, game.stage.lingering[0].a.transform]
	var was: Array = look.call()
	await _frames(20)
	_check(was == look.call(), "tạm dừng mà ván vẫn nhúc nhích")
	_check(game.view.shake == 0.0, "tạm dừng thì màn hình phải thôi rung")
	_check(not game.fx._later.is_empty(), "việc đang hoãn phải còn nguyên")
	game.toggle_pause()
	await _frames(40)
	_check(game.stage.lingering.is_empty() and game.stage._dying.size() == 1, "chơi tiếp thì đòn phải chạm")
	var body = game.stage._dying[0].a if game.stage._dying.size() > 0 else null
	var late := 0
	while late < 60 and not game.fx._later.is_empty():   # còn đúng một việc: bụi lúc thân chạm đất
		_check(game.fx._later.size() == 1, "ngoài bụi chạm đất không được còn việc nào chờ")
		late += 1
		await process_frame
	_check(body != null and late <= ceili(body.thud * 60.0), "bụi phải bốc đúng lúc thân chạm đất (%d khung)" % late)
	_check(game.fx._later.is_empty(), "chơi tiếp thì việc đang hoãn phải chạy hết")


## Thắng, thua đúng lúc còn đòn đang hoãn.
func _ending() -> void:
	for won in [true, false]:
		_board()
		game.build(game.slots[1], "barracks")
		await _frames(30)
		var u = game.slots[1].tower.soldiers[0]
		var h = game.heroes[1]
		var last = _foe("orc", 200.0)
		var other = null if won else _foe("orc", 260.0)
		await _frames(5)
		u.hurt(20.0, null, _blow(u.position, 0.5))
		h.hurt(1e6, null, _blow(h.position, 0.5))
		if won:
			last.hurt(1e6, "true", 0.0, _blow(last.position, 0.5))
			game.spawn_queue.clear()
			game.countdown = -3.0
		else:
			other.hurt(1.0, "true", 0.0, _blow(other.position, 0.5))
			game.lives = 1
			last.d = last.path.total
		await _frames(3)
		_check(game.win == won and game.over == not won, "phải %s" % ("thắng" if won else "thua"))
		_check(not game.stage.lingering.is_empty(), "đòn chưa chạm thì còn đứng")
		var t0: float = game.t
		await _frames(100)
		_check(game.t == t0, "hết ván thì luật chơi phải dừng")
		_check(game.stage.lingering.is_empty() and game.fx._later.is_empty(), "hết ván thì đòn đang hoãn vẫn phải diễn nốt")
		_check(_rec(h).a.fainted, "tướng hết máu phải nằm xuống")
		_check(is_equal_approx(u.hp_seen(), maxf(u.hp, 0.0)), "hết ván: thanh máu của lính kẹt ở mức cũ")
		var who = u if won else other
		_check(is_equal_approx(who.hp_seen(), who.hp), "hết ván: thanh máu kẹt ở mức cũ")
		_check(_rec(who).a.anim.current_animation == ("cheer" if won else "taunt"), "phải %s: %s" % ["ăn mừng" if won else "trêu ngươi", _rec(who).a.anim.current_animation])
		await _frames(20)


## Chơi lại lúc trận đang rối: việc hoãn của ván cũ không được chạy sang ván mới.
func _restart() -> void:
	for how in ["đang đánh", "vừa thua"]:
		_board()
		for i in 12:
			_foe(["orc", "imp", "wolf", "chief"][i % 4], 80.0 + i * 20.0).hurt(1.0, "true")
		await _frames(10)
		for e in game.enemies.duplicate():
			e.hurt(1e6, "true", 0.0, _blow(e.position, 0.5, true))
		game.cast_ability("meteor", Vector2(400, 300))
		game.cast_ability("reinf", Vector2(400, 300))
		await _frames(5)
		if how == "vừa thua":
			game.over = true
			await _frames(5)
		var h = game.heroes[0]
		h.hurt(1e6, null, _blow(h.position, 0.3))
		await _frames(2)
		game.new_game()
		_check(game.fx._later.is_empty() and game.stage._actors.is_empty() and game.stage.lingering.is_empty(), "%s: chơi lại phải bỏ hết việc cũ" % how)
		await _frames(3)
		_check(_shown() == game.heroes.size() and game.entities.get_child_count() == game.heroes.size(), "%s: chơi lại còn sót hình cũ" % how)
		await _frames(60)
		_check(game.fx.texts.is_empty() and game.fx.rings.is_empty() and game.shake == 0.0 and not _rec(game.heroes[0]).a.fainted, "%s: hiệu ứng ván cũ lọt sang ván mới" % how)


## Từ trận ra menu rồi vào lại, đổi tướng ở màn chọn tướng.
func _menus() -> void:
	_board()
	_foe("orc").hurt(1e6, "true", 0.0, _blow(Vector2.ZERO, 0.5))
	await _frames(2)
	for name in ["menu", "levels", "heroes", "spells", "foes", "settings", "menu"]:
		game.go_screen(name)
		await _frames(40)
		_check(game.stage.lingering.is_empty() and _shown() == 2, "màn %s: cảnh nền chỉ có hai tướng" % name)
	game.go_screen("heroes")
	await _frames(5)
	for id in ["phong", "nguyet", "son", "van"]:
		game.menus._toggle_hero(id)
		await _frames(3)
	var want: Array = game.save.heroes.duplicate()
	_check(want.size() == 2, "phải chọn được hai tướng khác: %s" % [want])
	game.start_level(lv)
	await _ready_level()
	_check(game.heroes.map(func(h): return h.hid) == want, "ra trận đúng tướng vừa chọn: %s" % [want])
	for h in game.heroes:
		_check(_rec(h).a.key == h.look(), "hình phải đúng tướng %s" % h.hid)
	game.save.heroes = ["phong", "nguyet"]


## Đổi bản đồ lúc trận đang rối.
func _travel() -> void:
	for to in [30 if lv != 30 else 31, lv]:
		_board()
		for i in 6:
			var e = _foe("ogre", 80.0 + i * 20.0)
			e.hurt(1e6, "true", 0.0, _blow(e.position, 1.5, true))
		game.cast_ability("meteor", Vector2(400, 300))
		await _frames(3)
		game.start_level(to)
		_check(game.fx._later.is_empty(), "đổi màn phải bỏ việc đang hoãn")
		await _ready_level()
		_check(game.level == to and _shown() == game.heroes.size() and game.stage.is_inside_tree(), "màn mới chỉ có hai tướng")
		await _frames(30)


## Mở lại ván đánh dở: ai đứng đâu vẫn ở đó, không trồi lên hay chạy ra lại, tướng ngất thì đang nằm, trùm không gầm lại.
func _resume() -> void:
	_board()
	for i in 3:
		game.build(game.slots[i], ["archer", "barracks", "archer"][i])
	var foes := []
	for k in ["orc", "wolf", "bat", "chief", "goblin"]:
		foes.append(_foe(k, 120.0 + foes.size() * 45.0))
	foes[3].hp = foes[3].max_hp * 0.4
	foes[3].hurt(1.0, "true")
	game.slots[0].tower.freeze(8.0, "ice")
	await _frames(40)
	game.heroes[1].hurt(1e6)
	await _frames(40)
	var n: int = game.enemies.size()
	_check(game.heroes[1].dead and n >= 4, "phải còn quái và có tướng ngất để thử, đang có %d quái" % n)
	game.toggle_pause()
	game.go_screen("menu")
	await _frames(3)
	_check(_shown() == game.heroes.size(), "về trang chính thì chỉ còn hai tướng")
	game.resume_level()
	await _frames(2)
	_check(game.screen == "play" and game._ready_t > 0.0 and game.enemies.size() == n, "mở lại phải đủ quái")
	for e in game.enemies:
		_check(_rec(e) != null and _rec(e).a._come == "", "%s phải đứng sẵn đó" % e.kind)
		_check(e.rage == null or _rec(e).rage == e.rage.n, "trùm không được gầm lại")
	_check(_rec(game.heroes[1]) != null and _rec(game.heroes[1]).a.fainted, "tướng ngất thì phải đang nằm")
	for tw in game.towers:
		_check(game.stage._towers[tw.get_instance_id()].born == 1.0, "trụ phải xây xong rồi")
	_check(game.stage._shells.size() == 1 and game.stage._shells.values()[0].scale.y == 1.0, "trụ đang đóng băng thì phải còn nguyên khối băng")
	var at: Array = game.enemies.map(func(e): return e.position)
	await _frames(60)
	_check(at == game.enemies.map(func(e): return e.position), "mấy giây đầu quái phải đứng yên")
	game.heroes[1].respawn = 0.5
	await _frames(200)
	_check(not game.heroes[1].dead and not _rec(game.heroes[1]).a.fainted, "tướng phải tỉnh lại được")
	game.save.drop_battle()


## Có vẽ hay không vẽ thì diễn biến ván chơi cũng phải y hệt: phần hình không được xin số ngẫu nhiên chung.
func _dice() -> void:
	var seen := []
	for drawn in [true, false]:
		_board()
		seed(11)
		for i in game.slots.size():
			game.build(game.slots[i], game.map.towers[i % game.map.towers.size()])
		for n in 900:
			if n % 40 == 0:
				game.spawn_enemy(["goblin", "orc", "wolf", "imp", "chief", "bat"][n / 40 % 6], 0, n / 40 % game.paths.size())
			if n % 200 == 199:
				for h in game.heroes:
					h.cast(game.enemies[0].position if not game.enemies.is_empty() else h.position)
				game.cast_ability("meteor", game.paths[0].pos_at(300.0))
			game.step(1.0 / 30.0)
			if drawn:
				game.stage.sync(1.0 / 30.0)
		seen.append([randi(), game.gold, game.lives, game.enemies.map(func(e): return e.hp), game.units.map(func(u): return u.hp)])
	_check(seen[0] == seen[1], "vẽ hình làm đổi diễn biến ván chơi")


## Chơi dài: quái ra liên tục, tháp bắn, tướng ra chiêu, bán xây lại. Không được phình bộ nhớ hay sót hình.
func _soak() -> void:
	var g = game
	_board()
	await _frames(400)
	var before := _census()
	var peak := {}
	var kinds: Array = g.map.towers
	var types := ["goblin", "orc", "wolf", "shield", "shaman", "assassin", "bat", "necro", "imp", "drowned", "ogre", "chief", "wolfking", "king", "serpent", "golem", "digger", "witch", "warder", "yeti", "corpse", "wisp", "bull", "treant"]
	g.gold = 1e9
	g.lives = 1e9
	var steps := int(soak * 30.0)
	for n in steps:
		if n % 30 == 0:
			for i in 2:
				var k: int = randi() % types.size()
				if g.enemies.size() < 45 or k < 7:
					g.spawn_enemy(types[k], g.total_waves() / 2, i % g.paths.size())
			var s: Dictionary = g.slots[n / 30 % g.slots.size()]
			if s.tower == null:
				g.build(s, kinds[n / 30 % kinds.size()])
			elif s.tower.branch >= 0:
				g.sell(s.tower)
			else:
				g.upgrade(s.tower, -1 if s.tower.level < 2 else n / 30 % 2)
		if n % 75 == 0 and not g.enemies.is_empty():
			var e = g.enemies[randi() % g.enemies.size()]
			for h in g.heroes:
				h.skill_cd = minf(h.skill_cd, 3.0)
				h.order_move(e.position)
				h.cast(e.position)
			g.cd.meteor = 0.0
			g.cd.reinf = 0.0
			g.cast_ability("meteor", e.position)
			g.cast_ability("reinf", e.position)
		# bước tay để nhanh hơn vẽ từng khung; vài bước mới nhường một khung hình thật cho Godot giải phóng nút cũ
		g.step(1.0 / 30.0)
		g.stage.sync(1.0 / 30.0)
		if n % 6 == 5:
			await process_frame
			var now := _census()
			for k in now:
				peak[k] = maxf(peak.get(k, 0.0), now[k])
	print("ĐỈNH ", peak)
	for q in [["hoãn", 200], ["gục", 120], ["vòng", 120], ["vệt", 200], ["chữ", 24], ["đạn", 200]]:
		_check(peak[q[0]] <= q[1], "%s phình tới %d" % [q[0], peak[q[0]]])
	_board()
	await _frames(400)
	var after := _census()
	print("TRƯỚC ", before)
	print("SAU   ", after)
	_check(after["nút"] == before["nút"], "chơi dài xong còn sót %d nút" % (after["nút"] - before["nút"]))
	_check(after["mồ côi"] == before["mồ côi"], "nút mồ côi: %d" % (after["mồ côi"] - before["mồ côi"]))
	_check(after["vật thể"] - before["vật thể"] < 400, "vật thể tăng %d" % (after["vật thể"] - before["vật thể"]))


func _census() -> Dictionary:
	var f = game.fx
	var s = game.stage
	return {"nút": Performance.get_monitor(Performance.OBJECT_NODE_COUNT), "mồ côi": Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
		"vật thể": Performance.get_monitor(Performance.OBJECT_COUNT), "MB": Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		"hoãn": f._later.size(), "gục": s._dying.size() + s.lingering.size(), "vòng": f.rings.size(), "chữ": f.texts.size(), "vệt": f._bolts.size() + f._slashes.size() + f._dashes.size(),
		"đạn": s.shot_count(), "mất đích": s.lost_count(), "nhân vật": s._actors.size()}


## Đổi luật của một màn thì cảnh phải dựng lại cho đúng: đêm giông có mưa, có chớp; chơi thường thì trời lại như cũ.
func _weather() -> void:
	var rain := func(): return game.view.find_children("*", "MultiMeshInstance3D", true, false).filter(func(n): return n.material_override is ShaderMaterial and n.material_override.shader.resource_path.get_file() in ["rain.gdshader", "splash.gdshader", "puddle.gdshader"]).size()
	var id: String = game.Levels.get_level(lv).id
	var night: bool = game.map.night
	game.mode = "daily"
	game.dare = {"day": "2026-01-01", "id": id, "rule": "storm", "far": 0}
	game.start_level(lv)
	await _ready_level()
	_check(game.view.map.night and rain.call() == 3, "đêm giông phải có mưa, giọt vỡ và vũng nước, đang có %d lớp" % rain.call())
	_board()
	_foe("ogre", 260.0)
	await _frames(20)
	game.storm_t = 0.0
	await _frames(2)
	_check(game._glare.visible and game._glare.color.b > 0.05, "sét đánh thì phải chớp sáng")
	await _frames(70)
	_check(not game._glare.visible, "chớp phải tắt")
	_check(game.sfx._rain.playing and game.sfx._rain.volume_db > -30.0, "phải nghe tiếng mưa")
	game.save.drop_battle()
	game.mode = ""
	game.dare = {}
	game.start_level(lv)
	await _ready_level()
	_check(game.view.map.night == night and rain.call() == (3 if game.map.storm else 0), "chơi thường thì hết giông")
	await _frames(150)
	_check(game.map.storm or not game.sfx._rain.playing, "hết giông thì tiếng mưa phải dứt")
