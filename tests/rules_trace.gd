extends SceneTree
## Ghi lại diễn biến luật chơi của một màn với hạt giống cố định rồi in mã băm. Chỉ đổi phần hình thì mã phải y nguyên.
##   godot --headless --path . --script res://tests/rules_trace.gd -- 0 9 19      (số thứ tự màn, từ 0)

const Heroes = preload("res://scripts/heroes.gd")

var game
var todo: Array = []
var frame := 0


func _initialize() -> void:
	load("res://scripts/save.gd").enabled = false
	load("res://scripts/lang.gd").machine = "vi"
	for a in OS.get_cmdline_user_args():
		todo.append(int(a))
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)


func _process(_d: float) -> bool:
	if game.menus == null or game.loading:
		return false
	frame += 1
	if frame == 1:
		if todo.is_empty():
			quit(0)
			return true
		game.start_level(todo[0])
	elif frame == 4:
		var lv: int = todo.pop_front()
		for sd in 2:
			_play(lv, sd)
		frame = 0
	return false


func _play(lv: int, sd: int) -> void:
	var g = game
	g.sfx.sounds = {}
	g.save.heroes = [["phong", "nguyet"], ["hac", "son"]][sd]
	g.save.stars["__thu"] = 999
	g.save.ranks = Heroes.spread(g.save.heroes, 30)
	g.new_game()
	seed(1000 + sd)
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_MD5)
	var kinds: Array = g.map.towers
	var n := 0
	var kills := 0
	var seen := 0
	while not g.win and not g.over and n < 14000:
		if n % 60 == 0:
			for i in g.slots.size():
				var s = g.slots[i]
				if s.tower == null:
					g.build(s, kinds[(i + sd) % kinds.size()])
				elif s.tower.level < 2:
					g.upgrade(s.tower)
				elif s.tower.branch < 0:
					g.upgrade(s.tower, (i + sd) % 2)
		if (g.wave == 0 and n > 60) or (g.countdown > 0.0 and n % 200 == 0):
			g.start_wave()
		if n % 90 == 0 and not g.enemies.is_empty():
			var e = g.enemies[0]
			for h in g.heroes:
				h.cast(e.position)
			g.cast_ability("meteor", e.position)
			g.cast_ability("reinf", e.position)
		g.step(1.0 / 30.0)
		n += 1
		var row := PackedFloat64Array([g.t, g.gold, g.lives, g.wave, g.enemies.size(), g.units.size(), g.projectiles.size(), g.countdown])
		for e in g.enemies:
			row.append_array([e.hp, e.d, e.position.x, e.position.y, e.atk_cd, e.stun_t, e.slow_t, e.burn_t, e.atk_n, e.hit_n, e.skill_n])
		for u in g.units:
			row.append_array([u.hp, u.position.x, u.position.y, u.atk_cd, u.atk_n, u.hit_n, u.respawn, u.level])
		ctx.update(row.to_byte_array())
		seen = maxi(seen, g.enemies.size())
	print("TRACE man=%d hat=%d %s buoc=%d vang=%d mang=%d dot=%d thang=%s dong_nhat=%d" % [lv, sd, ctx.finish().hex_encode(), n, g.gold, g.lives, g.wave, g.win, seen])
