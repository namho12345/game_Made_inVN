extends SceneTree
## Dựng một cảnh đang đánh nhau rồi chụp màn hình:
##   godot --path . --script res://tests/screenshot.gd -- <đường_dẫn_png> [màn 0–39]

var game
var frame := 0
var out_path := "user://screenshot.png"
var lv := 0


func _initialize() -> void:
	load("res://scripts/save.gd").enabled = false
	load("res://scripts/lang.gd").machine = "vi"
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_path = args[0]
	if args.size() > 1:
		lv = int(args[1])
	seed(7)
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)


func _process(_delta: float) -> bool:
	if game.menus == null or game.loading or game.icons.tex == null:
		return false
	frame += 1
	var g = game
	if frame == 2:
		g.start_level(lv)
	if frame == 6:
		g.gold = 9999
		var kinds: Array = g.map.towers
		for i in g.slots.size():
			g.build(g.slots[i], kinds[i % kinds.size()])
			for k in i % 3:
				g.upgrade(g.slots[i].tower)
		g.wave = 4
		g.start_wave()
		for i in 700:
			g.step(1.0 / 60.0)
	if frame == 90:
		root.get_texture().get_image().save_png(out_path)
		print("SAVED ", out_path)
		return true
	return false
