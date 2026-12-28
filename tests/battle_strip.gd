extends SceneTree
## Chụp phim một cảnh đánh nhau trong trận thật, ghép thành một ảnh nhiều khung. Phải có --fixed-fps 60 để giờ chạy đều.
##   godot --path . --fixed-fps 60 --script res://tests/battle_strip.gd -- anh.png <màn 0–39> <cảnh> [số khung=12] [cách nhau mấy khung hình=6] [bắt đầu từ khung=30] [tốc độ=1]
## Cảnh: danh sách cách nhau dấu phẩy
##   <loại quái>[*số] cho quái ra giữa đường · hero=phong/nguyet · barracks / archer / mage / artillery [=cấp 0–4] dựng tháp cạnh đó
##   reinf · meteor · skill (tướng thứ nhất ra chiêu) · hp=<máu quái> · win · lose · zoom=<1–2.2> · rao (quái đứng yên không đi)
##   solo (chỉ để lại tướng thứ nhất) · move (tướng thứ nhất chạy dọc đường) · faint[=giây tỉnh lại] (tướng thứ nhất ngất) · kill=<loại đòn> (quái đầu đàn bị hạ bằng một đòn nặng) · mow=<loại đòn> (cả đám gục lần lượt)

const CROP := Vector2i(360, 300)

var game
var a: PackedStringArray
var frame := 0
var shots: Array = []
var n := 12
var gap := 6
var from := 30
var focus: Dictionary
var cam_at := Vector2.ZERO


func _initialize() -> void:
	load("res://scripts/save.gd").enabled = false
	load("res://scripts/lang.gd").machine = "vi"
	a = OS.get_cmdline_user_args()
	if a.size() > 3: n = int(a[3])
	if a.size() > 4: gap = int(a[4])
	if a.size() > 5: from = int(a[5])
	seed(7)
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)


func _process(_d: float) -> bool:
	if game.menus == null or game.loading or game.icons.tex == null:
		return false
	frame += 1
	var g = game
	if frame == 2:
		for q in a[2].split(","):
			if q.begins_with("hero="):
				g.save.stars["__thu"] = 999
				g.save.heroes = Array(q.substr(5).split("/"))
		g.start_level(int(a[1]))
	elif frame == 6:
		_scene()
		if a.size() > 6: g.speed = int(a[6])
	elif frame > 6:
		g.view.pan = cam_at - g.view.CENTER
		var k := frame - 6 - from
		if k >= 0 and k % gap == 0 and shots.size() < n:
			var im := root.get_texture().get_image()
			var c: Vector2 = g.scr(cam_at, 0.4) * float(im.get_width()) / 960.0
			im.convert(Image.FORMAT_RGB8)
			shots.append(im.get_region(Rect2i(Vector2i(c) - CROP / 2, CROP)))
		if shots.size() >= n:
			var cols := mini(6, n)
			var out := Image.create(CROP.x * cols, CROP.y * ceili(float(n) / cols), false, Image.FORMAT_RGB8)
			for i in n:
				out.blit_rect(shots[i], Rect2i(Vector2i.ZERO, CROP), Vector2i(i % cols, i / cols) * CROP)
			print("STRIP ", a[0], " luu=", out.save_png(a[0]))
			quit(0)
			return true
	return false


func _scene() -> void:
	var g = game
	g.gold = 99999
	g.countdown = -2.0
	g.spawn_queue.append({"t": 1e9, "type": "goblin", "wave": 0, "path": 0})
	var spot: Dictionary = {}
	for s in g.slots:   # ô tháp gần đường nhất, xa hai đầu và gần giữa bản đồ
		var q: Dictionary = g.near_path(s.p)
		q.slot = s
		q.w = q.dist + g.view.CENTER.distance_to(s.p) * 0.25
		if g.paths[q.path].total - q.d > 260.0 and q.d > 220.0 and (spot.is_empty() or q.w < spot.w):
			spot = q
	focus = spot
	cam_at = spot.pos
	g.view.set_zoom(2.0)
	var hp := 0.0
	var stay := false
	var foes := []
	for q in a[2].split(","):
		var v := q.get_slice("=", 1) if q.contains("=") else ""
		var id := q.get_slice("=", 0)
		if id == "hp":
			hp = float(v)
		elif id == "zoom":
			g.view.set_zoom(float(v))
		elif id == "rao":
			stay = true
		elif id == "hero":
			for i in g.heroes.size():
				g.heroes[i].position = spot.pos + Vector2(12.0 * i, 16.0 * i - 8.0)
				g.heroes[i].home = g.heroes[i].position
		elif g.Data.TOWERS.has(id):
			g.build(spot.slot, id)
			var L := int(v) if v != "" else 0
			for k in mini(L, 2):
				g.upgrade(spot.slot.tower)
			if L > 2:
				g.upgrade(spot.slot.tower, L - 3)
			if id == "barracks":
				spot.slot.tower.rally = spot.pos
				for s in spot.slot.tower.soldiers:
					s.update_home()
		elif g.Data.ENEMIES.has(q.get_slice("*", 0)):
			for k in (int(q.get_slice("*", 1)) if q.contains("*") else 1):
				var e = g.spawn_enemy(q.get_slice("*", 0), 0, spot.path)
				e.d = spot.d - 34.0 - foes.size() * 13.0
				foes.append(e)
	for e in foes:
		if hp > 0.0:
			e.max_hp = maxf(e.max_hp, hp)
			e.hp = hp
		if stay:
			e.spd = 0.0
		e._place()
	for q in a[2].split(","):
		match q:
			"reinf": g.cast_ability("reinf", spot.pos)
			"meteor": g.cast_ability("meteor", foes[0].position if not foes.is_empty() else spot.pos)
			"skill": g.heroes[0].cast(foes[0].position if not foes.is_empty() else spot.pos)
			"win": g.win = true
			"lose": g.over = true
			"move":
				var dir: Vector2 = g.paths[spot.path].dir_at(spot.d)
				g.heroes[0].position = spot.pos - dir * 70.0
				g.heroes[0].order_move(spot.pos + dir * 70.0)
			"solo":
				for i in range(1, g.heroes.size()):
					g.heroes[i].position = spot.pos + Vector2(900, 900)
					g.heroes[i].home = g.heroes[i].position
		if q.begins_with("faint"):
			g.fx.after(0.3, func():
				g.heroes[0].hurt(9999.0, null, {"cause": "blade", "from": g.heroes[0].position + Vector2(0, 30), "lag": 0.3})
				if q.contains("="):
					g.heroes[0].respawn = float(q.get_slice("=", 1)))
		elif q.begins_with("mow="):   # cả đám gục lần lượt, mỗi con trúng đòn từ một hướng
			for i in foes.size():
				var e = foes[i]
				g.fx.after(0.3 + i * 0.12, func(): e.hurt(99999.0, "true", 0.0, {"cause": q.get_slice("=", 1), "from": e.position + Vector2.from_angle(i * 2.4) * 30.0}))
		elif q.begins_with("kill=") and not foes.is_empty():
			g.fx.after(0.8, func(): foes[0].hurt(99999.0, "true", 0.0, {"cause": q.get_slice("=", 1), "from": spot.pos, "heavy": true}))
