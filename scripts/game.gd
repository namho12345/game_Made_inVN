extends Node2D
## Điều phối chính: màn hình, trạng thái ván chơi, sinh quái, xử lý chuột.
## Luật chơi chạy trên mặt phẳng logic 960×640 qua step(dt); phần nhìn 3D (view/) chỉ đọc trạng thái.
## Nhờ vậy tốc độ x2, tạm dừng và test tự động rất đơn giản.

const Lang = preload("res://scripts/lang.gd")
const Data = preload("res://scripts/data.gd")
const Waves = preload("res://scripts/waves.gd")
const Levels = preload("res://scripts/levels.gd")
const Heroes = preload("res://scripts/heroes.gd")
const GamePath = preload("res://scripts/path_data.gd")
const Arts = preload("res://scripts/arts.gd")
const Spells = preload("res://scripts/spells.gd")
const Tower = preload("res://scripts/tower.gd")
const Enemy = preload("res://scripts/enemy.gd")
const Unit = preload("res://scripts/unit.gd")
const View3D = preload("res://scripts/view/view3d.gd")
const Stage = preload("res://scripts/view/stage.gd")
const FX = preload("res://scripts/view/fx.gd")
const Ink = preload("res://scripts/ink.gd")
const HUD = preload("res://scripts/hud.gd")
const Menus = preload("res://scripts/menus.gd")
const Icons = preload("res://scripts/view/icons.gd")
const Audio = preload("res://scripts/audio.gd")
const Save = preload("res://scripts/save.gd")
const Sprites = preload("res://scripts/sprites.gd")
const Guide = preload("res://scripts/guide.gd")
const Stats = preload("res://scripts/stats.gd")
const Feats = preload("res://scripts/feats.gd")
const Toast = preload("res://scripts/toast.gd")
const Rage = preload("res://scripts/rage.gd")
const Keep = preload("res://scripts/keep.gd")
const Dare = preload("res://scripts/dare.gd")
const Luck = preload("res://scripts/luck.gd")
const Bond = preload("res://scripts/bond.gd")
const Gfx = preload("res://scripts/gfx.gd")
const Road = preload("res://scripts/road.gd")
const Showcase = preload("res://scripts/showcase.gd")

## Cách chơi một màn: thường, Khó (quái trâu hơn, ít vàng hơn, có tinh nhuệ, trùm nổi giận sớm), Vô tận (giữ được bao nhiêu đợt thì giữ).
const HARD_HP := 1.1
const HARD_GOLD := 0.9
## Vô tận: sau các đợt có sẵn, mỗi đợt thêm quái trâu lên bấy nhiêu lần.
const ENDLESS_HP := 1.08
## Mở lại ván đang đánh dở thì cho nhìn lại thế trận từng này giây rồi quái mới đi tiếp.
const READY := 3.0
## Mồ hoang ở màn đêm: trâu chừng nào thì vỡ (một lần thiên thạch là vỡ), vỡ thì được bao nhiêu vàng,
## gọi đợt rồi mấy giây sau mới có con đầu tiên chui lên, và mỗi con hạ được cho mấy vàng.
const GRAVE := {"hp": 160.0, "gold": 25, "wait": 6.0, "pay": 2}

## "menu" | "levels" | "heroes" | "play"
## Trùm gục: chậm còn chừng này trong SLOW_HIT giây thật đầu và quanh lúc thân nện xuống đất (IMPACT giây trong trận), ở giữa đổ gần như bình thường.
const SLOW := 0.32
const SLOW_HIT := 0.55
const IMPACT := 0.34
const SLOW_MAX := 3.4
## Thứ rơi xuống nào cũng để lại hố, to bằng mấy phần hố thiên thạch.
## Mưa giông: mấy giây một tia sét (từ, tới), mất bao nhiêu phần máu (quái thường, trùm), cộng thêm bao nhiêu máu với quái thường.
const STORM := {"every": [9.0, 15.0], "part": 0.2, "boss": 0.015, "flat": 25.0}
const PITS := {"lava": 0.62, "ball": 0.42, "slab": 0.66}

var screen := "menu"
var loading := true
var level := -1
## "" | "hard" | "endless"
var mode := ""
## Ván thử thách, săn trùm: ngày nào, màn nào, luật gì (xem dare.gd).
var dare := {}
## Săn trùm: đã hạ mấy con trong ván này.
var felled := 0
## Kỷ lục Vô tận trước ván này.
var old_best := 0
## Vô tận: ba lộc đang chờ chọn và những lộc đã hái (xem luck.gd).
var luck := []
var lucky := {}
var guide
var map: Dictionary
var paths: Array = []
var slots: Array = []
var font: Font
## Chữ tiêu đề của các trang ngoài trận.
var big: Font
var entities: Node2D
var view
var stage
var fx
var hud
var menus
var sfx
var icons
var save

var gold := 0
var lives := 0
var wave := 0
var towers: Array = []
var enemies: Array = []
var units: Array = []
var projectiles: Array = []
## Đám khói độc trên đường: {p, R, t (còn mấy giây), T, dps, sec, by}
var clouds: Array = []
## Ụ chông, hố chông, vũng dầu nằm trên đường: {k ("spike" · "venom" · "oil"), p, R, t (còn mấy giây), T, tick, dmg, slow, burn, dps, sec, by, src}
var traps: Array = []
## Bộ nhà và chiêu mang vào ván này: {"towers", "spells"}. Rỗng: không giới hạn nhà, chiêu thì hai cái đầu.
var kit := {}
## Tù Và còn vang mấy giây.
var horn_t := 0.0
## Tù Và đang vang thì đánh nhanh thêm bao nhiêu phần.
var horn_k := 0.0
## Chiêu đã nâng ở trang Chiêu, chép vào lúc mở ván: mã chiêu -> [nhánh, bậc].
var spell_up := {}
var spawn_queue: Array = []
var _summoned: Array = []
var t := 0.0
## -1: chờ gọi đợt đầu · -2: đang sinh quái · -3: hết đợt · >= 0: đếm ngược tới đợt sau
var countdown := -1.0
var menu: Dictionary = {}
## Tướng đang được chọn để ra lệnh đi (null = không).
var hero_sel = null
## Mạng đường cho tướng đi (road.gd).
var road
## Chiêu đang chờ bấm chỗ thả (khóa trong Data.ABIL), "" nếu không có.
var ability := ""
var rally_tower = null
var cd := _no_wait()
var speed := 1
var paused := false
var over := false
var win := false
## Điểm nâng cấp vừa nhận khi thắng.
var gained := 0
## Thua thì được đánh lại từ đây: ván chụp lại trước đợt gần nhất mà thành còn ít nhất nửa số mạng, rỗng nếu chưa có.
## retried: ván này đã từng đánh lại như vậy, thắng cũng không được đủ 3 sao.
var _back := {}
var retried := false
const RETRY_STARS := 2
## Ăn ý -> giờ ván chơi lần cuối hiện chữ, để cả đám cùng dính thì chữ không chồng lên nhau.
var _bond_at := {}
## Thống kê của ván này.
var stats = Stats.new()
## Thông báo thành tựu.
var toast
var _feat_t := 0.0
var shake := 0.0
## Cảnh trùm gục: còn quay chậm bao nhiêu giây trong trận, đã quay bao nhiêu giây thật, và thời gian đang trôi nhanh cỡ nào (1 = thường).
var _drama := 0.0
var _drama_t := 0.0
var _slow := 1.0
var _buzz_at := 0
## Thông báo lớn giữa màn hình: {"text", "life"}
var notice := {}
## Tên trùm vừa vào sân: {"text", "life", "T", "big"}
var banner := {}
## Vũng độc trên đất: {p, R, life, dps, tick}
var pools: Array = []
## Số giây tới lần núi lửa phun kế tiếp.
var erupt_t := 0.0
## Số giây tới lần sét đánh kế tiếp, và chớp còn sáng cỡ nào.
var storm_t := 0.0
var _flash := 0.0
var _glare: ColorRect
## Cảnh đang dựng: [màn, đêm, giông, sương].
var _sight := []
## Mồ hoang của màn đêm: {"p", "hp", "path", "d"}; hp <= 0 là đã vỡ.
var graves: Array = []
## Hai tướng của ván này.
var heroes: Array = []
## Chuột trên khung giao diện và điểm tương ứng trên mặt đất.
var mouse := Vector2.ZERO
var mouse_ground := Vector2.ZERO
var speech: Array = []
var _last_say := ""
var _last_say_ms := 0
var _hover_key = null
var _press := Vector2.INF
var _dragging := false
var _end_t := 0.0
var _ready_t := 0.0
## Chạy trên điện thoại, tablet. touch: đang chơi bằng ngón tay (PC có màn cảm ứng cũng tính), khi đó không có chuyện rê chuột.
var phone := OS.has_feature("mobile")
var touch := phone
## Màn hình không đúng tỉ lệ 3:2 thì thừa ra mỗi bên từng này; khung 960×640 luôn nằm giữa, cảnh 3D và nền giấy tràn ra hết.
var pad := Vector2.ZERO
## Phần nhìn thấy và bấm được, đã trừ tai thỏ: các nút trong trận bám theo mép này.
var edge := Rect2(0, 0, Data.W, Data.H)
## Nút và chữ trong trận to gấp mấy lần: 1 trên máy bàn và tablet, tới UI_MAX trên điện thoại nhỏ (xem ui_for).
var ui := 1.0
const UI_MAX := 1.4
var _glass: ColorRect
## Mức đồ hoạ đang dùng thật, các mục của mức đó (xem gfx.gd), và bộ đo để tự chọn mức.
var gfx := 0
var look := {}
var _gauge := Gfx.new()
## Màn hình điện thoại quét nhanh nhất mấy lần mỗi giây (tính tới 120), và bao lâu nữa thì xin lại số lần quét.
var fastest := 120
var _ask := 0.0
## Máy đang nóng cỡ nào (xem gfx.gd): nóng thì tạm vẽ nhẹ bớt, nguội thì trả lại như người chơi chọn.
var hot := 0
var _feel := 0.0
var _no_slow := false   # máy này chụp nền đều đều thì giật, nên vẽ thẳng như cũ
var _slow_lag := 0.0
var _quiet := 0.0   # số giây chưa ai chạm màn hình
var _layer: CanvasLayer
var _fingers := {}
## Nút vừa chạm lần đầu để xem thông tin, chạm lần nữa mới làm. _calm: vừa làm xong, coi như không còn trỏ vào đâu.
var _armed := Vector2.INF
var _calm := false


func _ready() -> void:
	randomize()
	if phone:
		View3D.lite = true
		get_viewport().mesh_lod_threshold = 11.0   # nhân vật có sẵn bản ít tam giác, trên màn nhỏ dùng nó sớm hơn
		Engine.physics_ticks_per_second = 10   # game không dùng vật lý của Godot
		fastest = Gfx.top_rate()
	save = Save.new()
	Lang.use(save.lang)
	Feats.catch_up(save)
	sfx = Audio.new()
	add_child(sfx)
	sfx.set_volumes(save.sfx_vol, save.music_vol)
	sfx.set_mute(save.mute)
	# chữ thường dùng Alegreya Sans, số để kiểu cao bằng nhau cho dễ đọc; tiêu đề dùng Protest Riot nét cọ
	var ts := TextServerManager.get_primary_interface()
	font = FontVariation.new()
	font.base_font = load("res://fonts/AlegreyaSans-Bold.ttf")
	font.opentype_features = {ts.name_to_tag("lnum"): 1}
	big = load("res://fonts/ProtestRiot-Regular.ttf")
	# lớp làm nét nằm trên cảnh 3D, dưới mọi hình 2D và chữ
	var lens := CanvasLayer.new()
	lens.layer = -1
	add_child(lens)
	var glass := ColorRect.new()
	glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glass.material = ShaderMaterial.new()
	glass.material.shader = load("res://shaders/sharpen.gdshader")
	lens.add_child(glass)
	_glass = glass
	_glare = ColorRect.new()   # chớp: cả cảnh sáng lên một thoáng, chữ và nút thì không
	_glare.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glare.set_anchors_preset(Control.PRESET_FULL_RECT)
	_glare.material = CanvasItemMaterial.new()
	_glare.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glare.visible = false
	lens.add_child(_glare)
	use_gfx()
	if save.full:
		set_full(true)
	guide = Guide.new()
	guide.game = self
	entities = Node2D.new()
	add_child(entities)
	fx = FX.new()
	fx.game = self
	add_child(fx)
	icons = Icons.new()
	add_child(icons)
	var layer := CanvasLayer.new()
	add_child(layer)
	_layer = layer
	hud = HUD.new()
	hud.game = self
	layer.add_child(hud)
	menus = Menus.new()
	menus.game = self
	layer.add_child(menus)
	toast = Toast.new()
	toast.game = self
	layer.add_child(toast)
	fit()
	get_viewport().size_changed.connect(fit)
	await load_level(clampi(save.last_level, 0, Levels.count() - 1))
	var ui := Sprites.new()
	add_child(ui)
	HUD.register(ui)
	ui.run()
	await icons.build()
	if save.jump_to() >= 0:
		start_level(save.jump_to())
		return
	sfx.play_music("menu")
	menus.show_screen("menu")


## Vẽ theo mức đồ hoạ đang chọn trong Cài đặt; Tự động thì lấy mức đã dò được cho máy này.
func use_gfx() -> void:
	if save.gfx_auto < 0:
		save.gfx_auto = Gfx.guess(phone, RenderingServer.get_video_adapter_name())
	gfx = save.gfx if save.gfx >= 0 else mini(save.gfx_auto, Gfx.TOP_PHONE if phone else Gfx.TOP_DESK)
	if gfx == Gfx.OWN:
		look = Gfx.own(phone, save.gfx_auto, save.gfx_own)
	else:
		look = Gfx.table(phone)[gfx]
	var draw := Gfx.cooler(look, hot)
	var vp := get_viewport()
	vp.scaling_3d_scale = Gfx.scale(phone, draw.res, minf(get_window().size.x, get_window().size.y))
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][draw.aa]
	_glass.visible = draw.crisp
	RenderingServer.directional_shadow_atlas_set_size(1024 if draw.shadow <= 1 else (2048 if phone else 4096), true)
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), save.gfx < 0)
	Showcase.thrifty = phone and not draw.full
	View3D.shadows = draw.shadow > 0
	View3D.shadow_q = draw.shadow
	View3D.glow = draw.glow
	View3D.rich = draw.rich
	_glass.material.set_shader_parameter("grade", 1.0 if draw.rich else 0.0)
	View3D.keep_still = not draw.sway
	View3D.slow_sway = phone and draw.sway and not _no_slow
	View3D.thin = not draw.full
	if view != null:
		view.refresh()
	get_tree().call_group("nguoi", "remesh")


## Người chơi đổi một mục trong trang Đồ hoạ: các mục khác giữ như đang dùng.
func tune(key: String, value) -> void:
	save.gfx_own = look.duplicate()
	save.gfx_own[key] = value
	save.gfx = Gfx.OWN
	use_gfx()


## Số hình mỗi giây. Vẽ ít hình là cách giảm nóng máy, đỡ tốn pin chắc ăn nhất, nên điện thoại mặc định 30, muốn 60 hay 120 thì chọn trong Cài đặt.
func pace() -> int:
	if loading:   # nạp màn có chỗ chờ từng khung hình, vẽ thưa thì nạp lâu hơn
		return 60
	if screen == "play" and paused:
		return 20
	if hot > 0:
		return mini(pace_picked(), 60 if hot == 1 else 30)
	# không có quái, không ai chạm màn hình thì trên 60 hình cũng chẳng thấy khác, để máy nghỉ
	return pace_picked() if _quiet < 2.0 or (screen == "play" and not enemies.is_empty()) else mini(pace_picked(), 60)


## Số hình người chơi chọn; màn quét chậm hơn thì theo màn.
func pace_picked() -> int:
	return mini(save.fps, fastest)


## Mỗi năm giây hỏi máy có nóng không.
func _cool(delta: float) -> void:
	_feel += delta
	if _feel < 5.0:
		return
	var want := _gauge.settle(hot, Gfx.heat(), _feel)
	_feel = 0.0
	if want == hot:
		return
	if want > hot and screen == "play" and notice.is_empty() and (want == 2 or pace_picked() > 60):
		notice = {"text": Lang.t("Máy đang nóng, game tạm vẽ nhẹ bớt cho nguội") if want == 2 else Lang.t("Máy đang nóng, tạm về 60 hình/giây cho nguội"), "life": 4.0}
	hot = want
	_gauge.rest()
	use_gfx()


## Màn hình đang quét mấy lần mỗi giây. Hỏi hệ điều hành khá lâu nên hai giây mới hỏi lại một lần.
var _scan := 0.0
var _scan_at := -9999

func _scan_rate() -> float:
	var now := Time.get_ticks_msec()
	if now - _scan_at > 2000:
		_scan_at = now
		_scan = DisplayServer.screen_get_refresh_rate()
	return _scan


## Chụp lại nền làm vài khung nặng hơn hẳn. Máy nào vì thế mà hụt hình thì thôi, vẽ thẳng cả cảnh.
func _watch_sway(delta: float) -> void:
	var goal := float(pace())
	var rate := _scan_rate()
	if rate > 0.0:
		goal = minf(goal, rate)
	var bad: bool = View3D.slow_sway and screen == "play" and not paused and view.still != null and view.still.on and Engine.get_frames_per_second() < goal * 0.88
	_slow_lag = _slow_lag + delta if bad else 0.0
	if _slow_lag > 4.0:
		_no_slow = true
		_slow_lag = 0.0
		use_gfx()


## Để Tự động thì vừa đánh vừa đo: giật thì hạ một mức, dư sức lâu thì lên một mức. Mức nào từng giật thì không lên lại nữa.
func _ease(delta: float) -> void:
	if save.gfx >= 0 or hot > 0 or screen != "play" or paused or view.unsettled():
		_gauge.rest()
		return
	var gpu := RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	var goal := float(pace()) if phone else 60.0
	var rate := _scan_rate()
	if goal > 60.0 and rate > 0.0:
		goal = minf(goal, rate)   # máy đang tiết kiệm pin thì màn chỉ quét 60, đừng tưởng là giật mà hạ đồ hoạ
	var step := _gauge.judge(delta, Engine.get_frames_per_second(), goal, gpu)
	if step == 0 or (step < 0 and gfx == 0):
		return
	if step < 0:
		save.gfx_top = gfx - 1
	elif gfx >= mini(save.gfx_top, Gfx.TOP_PHONE if phone else Gfx.TOP_DESK):
		return
	save.gfx_auto = gfx + step
	save.store()
	use_gfx()


## Bày lại theo cỡ màn hình: khung 960×640 vào giữa, phần thừa chia đều hai bên.
func fit() -> void:
	var view_size := get_viewport().get_visible_rect().size
	var was := Rect2(-pad, Vector2(Data.W, Data.H) + pad * 2.0)
	pad = ((view_size - Vector2(Data.W, Data.H)) / 2.0).max(Vector2.ZERO)
	var room := Rect2(-pad, Vector2(Data.W, Data.H) + pad * 2.0)
	edge = room
	if phone:
		var safe := Rect2(DisplayServer.get_display_safe_area())
		if safe.has_area():
			edge = room.intersection(get_viewport().get_final_transform().affine_inverse() * safe * Transform2D(0.0, pad))
	get_viewport().canvas_transform = Transform2D(0.0, pad)
	_layer.offset = pad
	_glass.size = view_size
	View3D.pad = pad
	Ink.room = room
	if phone:
		ui = ui_for(get_viewport().get_final_transform().get_scale().x, DisplayServer.screen_get_dpi())
		use_gfx()
	if room != was:
		menus.refit()


## Một đơn vị của khung 960×640 phải dài ít nhất 0,15 mm thì nút mới vừa ngón tay. px: một đơn vị bằng mấy điểm ảnh.
static func ui_for(px: float, dpi: float) -> float:
	return clampf(0.15 / maxf(px * 25.4 / maxf(dpi, 1.0), 0.01), 1.0, UI_MAX)


## Đổi ngôn ngữ, cả chữ lẫn giọng hô.
func set_lang(want: String) -> void:
	save.lang = want
	save.store()
	Lang.use(want)
	sfx.load_voices()
	speech = []


## Chỗ thật của ba nút góc phải trên.
func spot(b: Vector2) -> Vector2:
	return Vector2(edge.end.x, edge.position.y) + (b - Vector2(Data.W, 0)) * ui


## Chỗ thật của điểm b (theo khung 960×640) bám góc trái dưới.
func low(b: Vector2) -> Vector2:
	return Vector2(edge.position.x, edge.end.y) + (b - Vector2(0, Data.H)) * ui


## Khoảng trống ở dải trên cùng, giữa bảng mạng vàng và ba nút góc phải: x là đầu trái, y là đầu phải.
func top_room() -> Vector2:
	return Vector2(edge.position.x + 318.0 * ui, edge.end.x - 150.0 * ui)


## Toàn màn hình hoặc cửa sổ. Test tự động thì không đụng tới màn hình thật.
func set_full(on: bool) -> void:
	save.full = on
	if Save.enabled:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)


func _notification(what: int) -> void:
	if not Save.enabled or save == null:
		return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		lost_focus()
	elif what == NOTIFICATION_APPLICATION_PAUSED:   # điện thoại chuyển app: có thể bị tắt luôn nên lưu ngay
		lost_focus()
		save.store()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		go_back()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		keep()
		save.store()


## Nút Back của Android: lùi một bước, trong trận thì bỏ chọn rồi tạm dừng, ở trang chính thì thoát.
func go_back() -> void:
	if loading or menus.back():
		return
	if screen == "play":
		if menu.is_empty() and ability == "" and hero_sel == null and rally_tower == null:
			toggle_pause()
		else:
			cancel_modes()
	elif screen == "menu" and Save.enabled:
		save.store()
		get_tree().quit()


## Người chơi chuyển sang cửa sổ khác: đang đánh thì tự tạm dừng.
func lost_focus() -> void:
	if screen == "play" and not loading and not paused:
		toggle_pause()


# ---------------------------------------------------------------- màn hình và bản đồ

## Dựng bản đồ idx (nếu chưa dựng) rồi bày lại ván mới.
func load_level(idx: int) -> void:
	level = idx
	var sight := [idx] + Dare.look(base())
	if sight != _sight:
		loading = true
		_sight = sight
		map = base()
		_clear_entities()
		fx.clear()
		if view != null:
			await get_tree().process_frame
			view.queue_free()
		paths = map.paths.map(func(p): return GamePath.new(p))
		road = Road.new(paths)
		slots = map.slots.map(func(p): return {"p": p, "tower": null})
		view = View3D.new()
		add_child(view)
		stage = Stage.new()
		stage.game = self
		await view.setup(idx, paths, map)
		view.add_child(stage)
	new_game()
	loading = false


func start_level(idx: int) -> void:
	save.drop_battle()
	save.last_level = idx
	save.store()
	screen = "play"
	await load_level(idx)
	menus.show_screen("play")


## Giữ lại ván đang đánh để lần sau chơi tiếp. Gọi lúc vào đợt mới, tạm dừng, rời trận và tắt game.
func keep() -> void:
	if screen != "play" or loading or over or win:
		return
	if wave == 0 and towers.is_empty():   # chưa làm gì thì không có gì để giữ
		save.drop_battle()
	else:
		save.keep_battle(Keep.pack(self))


## Đánh tiếp ván đang dở, đúng như lúc rời đi.
func resume_level() -> void:
	var q: Dictionary = save.battle
	var idx: int = save.battle_level()
	save.last_level = idx
	save.store()
	mode = q.mode
	dare = q.get("dare", {})
	kit = q.get("kit", {})
	screen = "play"
	await load_level(idx)
	Keep.unpack(self, q)
	stage.restore()
	if _sound(wave, lives):
		_back = q
	hud._shown_gold = gold   # khỏi chạy số từ đầu
	if not enemies.is_empty() or not spawn_queue.is_empty():
		_ready_t = READY
	menus.show_screen("play")


func go_screen(name: String) -> void:
	keep()
	screen = name
	if name != "play":
		save.store()
		new_game()
	menus.show_screen(name)


## Bài nhạc hợp lúc này: menu, nhạc trùm khi còn trùm trên sân, còn lại mỗi vùng một bài.
func music() -> String:
	if screen != "play":
		return "menu"
	if enemies.any(func(e): return e.boss and not e.dead):
		return "boss"
	return "r%d" % map.region


## Màn đang đánh, đã đổi luật nếu là thử thách hay săn trùm.
func base() -> Dictionary:
	return Dare.board(level, mode, dare)


## Vô tận thì không có đợt cuối, nên không bao giờ thắng.
func total_waves() -> int:
	return map.waves.size() if mode != "endless" else 1 << 30


## Vô tận: luôn soạn sẵn vài đợt phía trước để xem trước được.
func _extend_waves() -> void:
	if mode != "endless":
		return
	var own: Array = Levels.get_level(level).waves
	while map.waves.size() < wave + 3:
		map.waves.append(Waves.more(own, map.waves.size() - own.size()))


func _clear_entities() -> void:
	for n in towers + enemies + units:
		if is_instance_valid(n):
			n.queue_free()
	towers.clear()
	enemies.clear()
	units.clear()
	projectiles.clear()
	pools.clear()
	clouds.clear()
	traps.clear()
	spawn_queue.clear()
	_summoned.clear()
	speech.clear()
	if stage != null and is_instance_valid(stage):
		stage.clear()


func new_game() -> void:
	_clear_entities()
	for s in slots:
		s.tower = null
	map = base()
	if mode == "endless":   # bản riêng để thêm đợt, không đụng vào dữ liệu gốc của màn
		map = map.duplicate()
		map.waves = map.waves.duplicate()
	if not kit.is_empty():
		map = map.duplicate()
		map.towers = Levels.kit(map, kit).towers
	old_best = save.best_of(level) if mode != "hunt" else save.hunt.n
	felled = 0
	luck = []
	lucky = {}
	_back = {}
	retried = false
	_bond_at = {}
	gold = int(map.gold * (HARD_GOLD if mode == "hard" else 1.0)) if not save.rich else 9999
	lives = map.lives
	wave = 0
	_extend_waves()
	t = 0.0
	countdown = -1.0
	menu = {}
	hero_sel = null
	ability = ""
	rally_tower = null
	horn_t = 0.0
	spell_up = save.spells.duplicate(true)
	cd = _no_wait()
	paused = false
	over = false
	win = false
	gained = 0
	stats = Stats.new()
	shake = 0.0
	notice = {}
	banner = {}
	_drama = 0.0
	_slow = 1.0
	view.gaze = Vector2.INF
	storm_t = STORM.every[0]
	erupt_t = map.erupt.every * 0.6 if map.has("erupt") else 0.0
	graves = map.graves.at.map(_dig) if map.has("graves") else []
	view.flood = false
	_end_t = 0.0
	_ready_t = 0.0
	view.set_zoom(1.0)
	fx.clear()
	heroes = []
	var ids := Heroes.clean_pick(save.heroes, save.total_stars())
	for i in ids.size():
		var h = Unit.new()
		var along: Vector2 = paths[0].dir_at(near_path(map.hero).d)
		h.setup_hero(self, ids[i], road.snap(map.hero + along * (20.0 if i == 0 else -20.0)))
		heroes.append(h)
		add_unit(h)
	guide.reset()


static func _no_wait() -> Dictionary:
	var out := {}
	for k in Data.ABIL:
		out[k] = 0.0
	return out


static func alive(o) -> bool:
	return is_instance_valid(o) and not o.dead


# ---------------------------------------------------------------- toạ độ

## Điểm logic → điểm trên khung giao diện (up: độ cao, mét).
func scr(p: Vector2, up := 0.0) -> Vector2:
	return view.to_screen(p, up)


## Một đơn vị logic quanh p dài bao nhiêu điểm trên màn hình.
func px_at(p: Vector2) -> float:
	return scr(p + Vector2(5, 0)).distance_to(scr(p - Vector2(5, 0))) / 10.0


## Điểm trên đường gần p nhất, xét mọi ngả: {"d", "dist", "path", "pos"}.
func near_path(p: Vector2) -> Dictionary:
	var best := {"dist": INF}
	for i in paths.size():
		var n: Dictionary = paths[i].nearest(p)
		if n.dist < best.dist:
			best = {"d": n.d, "dist": n.dist, "path": i, "pos": paths[i].pos_at(n.d)}
	return best


## Hô câu khẩu hiệu: hiện bong bóng trên đầu `who` (nhân vật, tháp hoặc điểm) và phát giọng nếu có file.
func say(key: String, who) -> void:
	var lines: Array = Data.voice_lines().get(key, [])
	if lines.is_empty() or screen != "play":
		return
	var now := Time.get_ticks_msec()
	if key == _last_say and now - _last_say_ms < 400:
		return
	_last_say = key
	_last_say_ms = now
	var idx: int = fx.rng.randi() % lines.size()
	var life := maxf(1.8, sfx.speak(key, idx) + 0.3)
	speech = [{"text": lines[idx], "who": who, "up": 1.15 if heroes.has(who) else 2.3, "life": life}]


func add_unit(u) -> void:
	units.append(u)
	entities.add_child(u)


# ---------------------------------------------------------------- đợt quái

func can_call_wave() -> bool:
	return wave < total_waves() and (countdown == -1.0 or countdown >= 0.0)


func start_wave() -> void:
	if wave >= total_waves():
		return
	if _sound(wave, lives):
		_back = Keep.pack(self)
	var at: Vector2 = paths[0].pos_at(70.0)
	var early := Waves.early(countdown, wave)
	_skip_time(maxf(countdown, 0.0))
	var bonus: int = early + (Waves.BONUS[0] + Waves.BONUS[1] * wave if wave > 0 else 0)
	if bonus > 0:
		gold += bonus
		fx.text(at, Lang.t("+%d vàng") % bonus, Color("#ffd84a"), 1.2)
	_set_tide()
	var turn := detour(wave)
	for g in map.waves[wave]:
		var lanes := Waves.lanes(g, paths.size())
		for k in g.n:
			var lane: int = lanes[k % lanes.size()]
			spawn_queue.append({"t": t + g.d + k * g.i, "type": g.t, "wave": wave, "path": turn.get(lane, lane)})
	spawn_queue.sort_custom(func(a, b): return a.t < b.t)
	_pick_elites()
	_open_graves()
	wave += 1
	if mode == "endless":
		_extend_waves()
		save.add_best(level, wave)
	countdown = -2.0
	sfx.play("horn", 0.5, 0.0)
	if wave == 1:
		say("wave", heroes[0])
	keep()


## Ván ở đợt n còn chừng ấy mạng thì có đáng giữ lại để lỡ thua còn đánh lại không. Chỉ kiểu chơi thường mới có.
func _sound(n: int, left: int) -> bool:
	return mode == "" and n >= 2 and left * 2 >= base().lives


## Thua rồi: quay lại lúc sắp vào đợt đã giữ, còn nguyên thời gian nghỉ để xây lại cho hợp.
func can_retry() -> bool:
	return over and not _back.is_empty()


func retry_wave() -> void:
	if not can_retry():
		return
	var q := _back
	new_game()
	Keep.unpack(self, q)
	stage.restore()
	_back = q
	retried = true
	if countdown >= 0.0:
		countdown = maxf(countdown, map.gap)
	hud._shown_gold = gold
	menus.show_screen("play")
	keep()


## Con e vừa dính ăn ý id: hiện chữ, tóe hình. Lần đầu gặp thì kể cho người chơi biết.
func bonded(id: String, e) -> void:
	var q: Dictionary = Bond.LIST[id]
	var col := Color(q.col)
	if t - _bond_at.get(id, -9.0) >= 0.6:
		_bond_at[id] = t
		fx.text(e.position, Lang.t(q.name) + "!", col, e.up() + 0.9)
		match id:
			"shock":
				sfx.play("zap", 0.2, 0.1, -7.0)
			"toxic":
				sfx.play("boom", 0.2, 0.15, -9.0)
			_:
				sfx.play("ice", 0.2, 0.1, -4.0)
	match id:
		"shock":
			fx.burst(e.position, col, 6, 80.0, e.up())
		"freeze":
			fx.ring(e.position, e.r + 12.0, col, 0.5)
			fx.burst(e.position, col, 8, 60.0, e.up())
		"shatter":
			fx.shatter(view.at(e.position, e.up()), 1.1)
		"toxic":
			fx.ring(e.position, q.r, col, 0.45)
			fx.poison_splash(e.position, e.up(), 1.5)
	var mark := "an_y_" + id
	if not save.deeds.has(mark):
		save.deeds[mark] = true
		notice = {"text": "%s: %s" % [Lang.t(q.name), Lang.t(q.about)], "life": 6.0}


## Gọi sớm thì chiêu, tướng và lính đang chờ cũng được hồi luôn số giây vừa bỏ qua.
func _skip_time(sec: float) -> void:
	for k in cd:
		cd[k] = maxf(0.0, cd[k] - sec)
	for h in heroes:
		h.skill_cd = maxf(0.0, h.skill_cd - sec)
	for u in units:
		if u.dead and u.kind != "reinf":
			u.respawn = maxf(0.0, u.respawn - sec)


## Mức Khó: chọn mấy con tinh nhuệ cho đợt sắp ra, nằm rải đều trong đám cùng loại.
func _pick_elites() -> void:
	var q: Array = Waves.elites(map.waves, wave) if mode == "hard" else []
	if q.is_empty():
		return
	var same := spawn_queue.filter(func(s): return s.wave == wave and s.type == q[0])
	for i in mini(q[1], same.size()):
		same[i * same.size() / q[1]].elite = true


## Đợt idx (tính từ 0) có ngập không; trả về {ngả ngập: ngả đi thay}, rỗng nếu khô.
func detour(idx: int) -> Dictionary:
	if not map.has("flood") or not map.flood.waves.has(idx + 1):
		return {}
	return {map.flood.lane: map.flood.to}


## Các chiêu mang theo ván này.
func spells() -> Array:
	return kit.get("spells", ["meteor", "reinf"])


## Tù Và đang vang thì trụ, tướng, lính đánh nhanh thêm bao nhiêu phần.
func horn() -> float:
	return horn_k if horn_t > 0.0 else 0.0


## Lộc id đang cộng thêm bao nhiêu phần, 0 nếu chưa hái.
func lot(id: String) -> float:
	return 0.0 if lucky.is_empty() else Luck.LIST[id].k * lucky.get(id, 0)


## Vô tận: đã giữ xong đủ số đợt thì bày lộc ra. Chờ lúc sân trống, sắp hoặc vừa sang đợt mới, để không cắt ngang đang đánh.
func _deal_luck() -> void:
	var done := wave if countdown != -2.0 else wave - 1
	if Luck.taken(lucky) < done / Luck.EVERY and (enemies.is_empty() or countdown == -2.0 or (countdown >= 0.0 and countdown < 3.0)):
		luck = Luck.deal(lucky)


## Dừng trận, mở bảng chọn lộc. Ghi ván lại luôn: tắt game mở lại vẫn đúng ba lộc đó.
func _offer_luck() -> void:
	paused = true
	cancel_modes()
	keep()
	sfx.play("levelup", 0.3, 0.0)
	menus.show_screen("luck")


## Người chơi đã chọn lộc id.
func take_luck(id: String) -> void:
	if not luck.has(id):
		return
	luck = []
	lucky[id] = lucky.get(id, 0) + 1
	match id:
		"gold":
			gold += Luck.purse(wave)
		"lives":
			lives += int(Luck.LIST.lives.k)
		"hero":
			var part: float = (1.0 + lot("hero")) / (1.0 + lot("hero") - Luck.LIST.hero.k)
			for h in heroes:
				h.max_hp *= part
				h.hp *= part
	paused = false
	menus.show_screen("play")
	keep()


## Nhánh đã chọn của chiêu id kèm bậc: {"id", "i", ...}, rỗng nếu chưa nâng.
func boon(id: String) -> Dictionary:
	if not spell_up.has(id):
		return {}
	return Spells.LIST[id][spell_up[id][0]].merged({"i": spell_up[id][1] - 1})


## Bán kính vòng thả chiêu, đã tính phần nâng.
func spell_r(id: String) -> float:
	var q := boon(id)
	return Data.ABIL[id].r * (1.0 + (q.val[q.i] / 100.0 if q.get("id", "") == "swarm" else 0.0))


## Hồi máu cho quân, có số nổi lên.
func mend(u, amount: float) -> void:
	var more := minf(amount, u.max_hp - u.hp)
	if more < 1.0:
		return
	u.hp += more
	fx.text(u.position, "+%d" % more, Color("#8dff8d"), 1.2)


## Đổi mực nước khi gọi đợt mới.
func _set_tide() -> void:
	var up := not detour(wave).is_empty()
	if up == view.flood:
		return
	view.flood = up
	notice = {"text": Lang.t("Nước ngập %s, quái đi %s") % [Lang.t(map.flood.name), Lang.t(map.flood.alt)] if up else Lang.t("Nước rút, quái đi lại %s") % Lang.t(map.flood.name), "life": 4.0}
	sfx.play("summon", 0.0, 0.0)


## Điểm p có đang nằm dưới nước dâng không (quái lội qua thì chậm lại).
func in_flood(p: Vector2) -> bool:
	return view.flood and map.has("ford") and Geometry2D.get_closest_point_to_segment(p, map.ford[0], map.ford[1]).distance_to(p) < 36.0


## Mồ ở p: quái chui lên chỗ đường gần nó nhất.
func _dig(p: Vector2) -> Dictionary:
	var n := near_path(p)
	return {"p": p, "hp": GRAVE.hp, "path": n.path, "d": n.d}


## Mấy mồ sẽ mở ở đợt idx (tính từ 0). Vô tận hết đợt có sẵn thì cứ ba đợt mở một lần.
func graves_open(idx: int) -> int:
	if not map.has("graves"):
		return 0
	if not map.graves.waves.has(idx + 1) and (idx < Levels.get_level(level).waves.size() or idx % 3 != 2):
		return 0
	return graves.reduce(func(n, g): return n + int(g.hp > 0.0), 0)


func _open_graves() -> void:
	if graves_open(wave) == 0:
		return
	for i in graves.size():
		if graves[i].hp > 0.0:
			for k in map.graves.who.size():
				spawn_queue.append({"t": t + GRAVE.wait + i * 0.7 + k * 1.3, "type": map.graves.who[k], "wave": wave, "path": graves[i].path, "grave": i})
	spawn_queue.sort_custom(func(a, b): return a.t < b.t)
	notice = {"text": Lang.t("Mồ hoang sắp mở, ném thiên thạch để phá"), "life": 5.0}
	sfx.play("summon", 0.0, 0.0)


## Quái vừa chui khỏi mồ: đứng ở mép đường phía có mồ. Hạ được thì ít vàng thôi.
func _rise(e, g: Dictionary) -> void:
	e.d = g.d
	e.gold = GRAVE.pay
	e.off = 16.0
	e._place()
	var there: float = e.position.distance_to(g.p)
	e.off = -16.0
	e._place()
	if there < e.position.distance_to(g.p):
		e.off = 16.0
		e._place()
	fx.smoke(e.position, 0.9)
	sfx.play("summon", 0.4, 0.1, -4.0)


## Đạn nổ gần mồ thì mồ nứt dần rồi vỡ.
func _crack(p: Vector2, R: float, dmg: float) -> void:
	for g in graves:
		if g.hp <= 0.0 or p.distance_to(g.p) > R + 12.0:
			continue
		g.hp -= dmg
		fx.debris(g.p, false, 5)
		if g.hp <= 0.0:
			gold += GRAVE.gold
			fx.debris(g.p, false, 22)
			fx.smoke(g.p, 1.4)
			fx.text(g.p, Lang.t("+%d vàng") % GRAVE.gold, Color("#ffd84a"), 0.9)
			sfx.play("coin", 0.0, 0.05)


## Núi lửa: định kỳ ném đá xuống các ngả đường, chỗ rơi hiện vòng đỏ báo trước.
func _volcano(dt: float) -> void:
	if not map.has("erupt") or enemies.is_empty():
		return
	erupt_t -= dt
	if erupt_t > 0.0:
		return
	var q: Dictionary = map.erupt
	erupt_t = q.every
	for i in q.n:
		var pt = paths[i % paths.size()]
		var at: Vector2 = pt.pos_at(randf_range(130.0, pt.total - 150.0)) + Vector2(randf_range(-14, 14), randf_range(-14, 14))
		at = at.clamp(Vector2(60, 70), Vector2(900, 590))
		projectiles.append({"k": "lava", "to": at, "t": -q.warn - i * 0.3, "T": 0.8, "dmg": q.dmg[0] + wave * q.dmg[1], "R": q.r, "dtype": "true"})
	notice = {"text": Lang.t("Núi lửa phun, tránh vòng đỏ"), "life": 3.5}
	shake = maxf(shake, 8.0)
	sfx.play("meteor_boom", 0.0, 0.05, -2.0)
	fx.crater(View3D.PEAK, 4.6 * View3D.PEAK_S - 0.5)


## Chớp sáng rồi tắt dần, nháy nhẹ một lần. Người chơi tắt rung màn hình thì chớp cũng dịu đi.
func _lighten(delta: float) -> void:
	_flash = maxf(0.0, _flash - delta * 2.6)
	_glare.visible = _flash > 0.0
	if _glare.visible:
		var a := _flash * _flash * (0.75 + 0.25 * sin(_flash * 21.0)) * (0.34 if save.shake else 0.12)
		_glare.color = Color(0.62 * a, 0.72 * a, a)


## Mưa giông: lâu lâu một tia sét giáng xuống con quái nào đó. Trùm chỉ rát da.
func _storm(dt: float) -> void:
	if not map.storm or enemies.is_empty():
		return
	storm_t -= dt
	if storm_t > 0.0:
		return
	storm_t = randf_range(STORM.every[0], STORM.every[1])
	var seen := enemies.filter(func(e): return not e.dead and not e.under and e.d > 60.0)
	if seen.is_empty():
		return
	var e = seen[randi() % seen.size()]
	var at: Vector2 = e.position
	fx.sky_bolt(at, e.up())
	view.scars.hit(at, PITS.ball, false)
	_flash = 1.0
	shake = maxf(shake, 5.0)
	buzz(45, 0.35)
	sfx.play("thunder", 0.5, 0.08, 2.0)
	e.hurt(e.max_hp * (STORM.boss if e.boss else STORM.part) + (0.0 if e.boss else STORM.flat), "true", 0.0, {"cause": "shock", "from": at, "by": "sky"})


## Quỷ Lửa gục thì nổ, làm bỏng lính và tướng đứng gần.
func imp_burst(e) -> void:
	var at: Vector2 = e.position
	var R: float = e.def.burst[0]
	var lag := maxf(0.0, e.end.get("when", t) - t)
	fx.after(lag, func():
		fx.explosion(at, R, true)
		sfx.play("boom", 0.12, 0.1, -5.0))
	for u in units:
		if not u.dead and u.position.distance_to(e.position) <= e.def.burst[0]:
			u.hurt(e.def.burst[1], null, {"cause": "blast", "from": at, "lag": lag})


func spawn_enemy(kind: String, wave_idx: int, path_idx := 0):
	var e = Enemy.new()
	var tough: float = map.hp * (1.0 + wave_idx * map.hp_step)
	if mode == "hard":
		tough *= HARD_HP * float(Waves.HARD.get(map.id, 1.0))
	elif mode == "endless":
		tough *= pow(ENDLESS_HP, maxi(0, wave_idx + 1 - Levels.get_level(level).waves.size()))
	if mode != "endless":
		tough *= Waves.swell(map, wave_idx, map.waves.size(), mode == "hard")
	e.setup(self, kind, tough, path_idx)
	e.gold = maxi(1, roundi(e.gold * float(map.get("pay", 1.0))))
	save.meet(kind)
	enemies.append(e)
	entities.add_child(e)
	if e.def.get("big", false):
		sfx.play("howl" if e.snd == "wolf" else "roar", 0.5, 0.0)
	if e.boss:
		_boss_enters(e)
	return e


## Quái gọi thêm quân (vào trận ở đầu bước kế tiếp, không cho vàng nhiều).
func summon(by, kind: String, d: float) -> void:
	_summoned.append({"kind": kind, "d": maxf(5.0, d), "path": paths.find(by.path)})


## Con quái vỡ ra thành mấy con nhỏ ngay chỗ nó gục.
func split(e) -> void:
	for i in e.def.split[1]:
		var side := -1.0 if i % 2 else 1.0
		_summoned.append({"kind": e.def.split[0], "d": maxf(5.0, e.d - 9.0 * i), "path": paths.find(e.path), "off": clampf(e.off + 9.0 * side, -21.0, 21.0), "raised": e.raised})


## Trùm vào sân: hiện tên, tù và, rung nhẹ. Vô tận gặp trùm nhiều lần nên chỉ hiện tên gọn.
func _boss_enters(e) -> void:
	var big := mode != "endless"
	banner = {"text": Lang.t(e.def.name), "life": 2.0 if big else 1.2, "T": 2.0 if big else 1.2, "big": big}
	if big:
		sfx.play("horn", 0.5, 0.0)
		shake = maxf(shake, 10.0)
		buzz(160, 0.6)


func on_enemy_killed(e) -> void:
	if not lucky.is_empty():   # phần lẻ thì tính bằng may rủi, kẻo quái một hai vàng chẳng bao giờ được thêm
		e.gold += int(e.gold * lot("pay") + randf())
	gold += e.gold
	stats.kills += 1
	save.slay(e.kind, e.boss)
	if e.boss and mode == "hunt":
		felled += 1
		save.add_hunt(felled)
	if e.poison_t > 0.0 and e.poison_spread > 0:
		_infect(e)
	Rage.raise(self, e)
	# tiếng và vụn chờ tới lúc lưỡi đao chạm
	var at: Vector2 = e.position
	var up: float = e.up()
	var pay: int = e.gold
	var col: Color = e.col
	var cry: String = "die_" + e.snd
	var jolt := 0.0 if not e.def.get("big", false) else (12.0 if e.boss else 7.0)
	fx.after(e.end.get("when", t) - t, func():
		fx.text(at, "+%d" % pay, Color("#ffd84a"), up + 0.6)
		fx.burst(at, col, 12 if jolt > 0.0 else 4, 90.0, up)   # không phụt khói: che mất cú ngã
		sfx.play(cry, 0.05, 0.1, -2.0)
		sfx.play("coin", 0.09, 0.05, -6.0)
		if jolt > 0.0:
			shake = jolt)


## Trùm bắt đầu đổ (stage.gd gọi): quay chậm tới lúc thân chạm đất, máy quay dí lại. thud: mấy giây trong trận nữa thì chạm đất.
func boss_falls(at: Vector2, thud: float) -> void:
	if _drama > 0.0:
		return
	_drama = minf(thud, 2.4) + IMPACT * 0.75
	_drama_t = 0.0
	if save.shake and not view.keep_still:   # nền chụp sẵn đứng yên thì dí lại là phải vẽ lại cả cảnh
		view.gaze = at


## Thời gian trôi nhanh cỡ nào trong khung hình này.
func _crawl(delta: float) -> float:
	if paused or screen != "play":
		return _slow
	if _drama > 0.0:
		_drama -= minf(delta, 0.05) * _slow
		_drama_t += delta
		_slow = move_toward(_slow, SLOW if _drama_t < SLOW_HIT or _drama < IMPACT else 0.9, delta * 7.0)
		if _drama <= 0.0 or _drama_t > SLOW_MAX:
			_drama = 0.0
			view.gaze = Vector2.INF
	else:
		_slow = move_toward(_slow, 1.0, delta * 2.2)
	return _slow


## Rung máy điện thoại. hard: 0–1. Hai cái sát nhau quá thì bỏ cái sau, kẻo thành rè rè.
func buzz(ms: int, hard: float) -> void:
	var now := Time.get_ticks_msec()
	if not phone or not save.buzz or now - _buzz_at < 90:
		return
	_buzz_at = now + ms
	Input.vibrate_handheld(ms, hard)


func on_enemy_escaped(e) -> void:
	stats.leak(e.kind, mini(e.life, lives))
	lives = maxi(0, lives - e.life)
	shake = 4.0
	buzz(70, 0.8)
	fx.text(e.path.pos_at(e.path.total - 90.0), Lang.t("-%d mạng") % e.life, Color("#ff7a6a"), 1.4)
	sfx.play("bell", 0.4, 0.02)
	if lives <= 0 and not over:
		over = true
		save.drop_battle()
		save.store()
		sfx.play("lose", 1.0, 0.0)


# ---------------------------------------------------------------- tháp

func build(slot: Dictionary, kind: String) -> void:
	var d: Dictionary = Data.TOWERS[kind]
	var c: int = d.cost[0]
	if gold < c or slot.tower != null or not map.towers.has(kind):
		return
	gold -= c
	var tw = Tower.new()
	tw.setup(self, kind, slot)
	slot.tower = tw
	towers.append(tw)
	stats.built[kind] = true
	entities.add_child(tw)
	if kind == "barracks":
		tw.rally = near_path(tw.position).pos
		for i in 3:
			var s = Unit.new()
			s.setup_soldier(self, tw, i)
			tw.soldiers.append(s)
			add_unit(s)
	fx.dust(slot.p, 18, 40.0)
	sfx.play("build", 0.1, 0.03)
	say(kind + "_build", tw)


## Nâng cấp. Từ cấp 3 trở đi phải chọn nhánh 0 hoặc 1.
func upgrade(tw, branch := -1) -> void:
	if tw.branch >= 0 or (tw.level >= 2) != (branch >= 0):
		return
	var c: int = tw.def.branch[branch].cost if branch >= 0 else tw.def.cost[tw.level + 1]
	if gold < c:
		return
	gold -= c
	tw.spent += c
	if branch >= 0:
		tw.branch = branch
		save.forms["%s_%d" % [tw.kind, branch]] = true
	else:
		tw.level += 1
	for s in tw.soldiers:
		s.apply_level()
	fx.burst(tw.position, Color("#ffe07a"), 22, 130.0, 0.9)
	fx.ring(tw.position, 52.0, Color("#ffe07a"), 0.5)
	fx.dust(tw.position, 10, 36.0)
	sfx.play("upgrade", 0.1, 0.0)
	say(tw.kind + "_upgrade", tw)


## Mua hoặc nâng chiêu thứ i của trụ (xem arts.gd), chỉ khi trụ đã rẽ nhánh cuối.
func learn(tw, i: int) -> void:
	var r: int = tw.arts[i]
	if tw.branch < 0 or r >= Arts.MAX:
		return
	var a: Dictionary = Arts.of(tw.kind)[i]
	var c: int = a.cost[r]
	if gold < c:
		return
	gold -= c
	tw.spent += c
	tw.arts[i] = r + 1
	if r == 0:
		tw.art_cd[i] = 1.0
	fx.burst(tw.position, Color("#ffe07a"), 16, 120.0, 1.2)
	fx.ring(tw.position, 46.0, Color("#ffe07a"), 0.5)
	sfx.play("upgrade", 0.1, 0.0)


func sell_value(tw) -> int:
	return int(tw.spent * Data.SELL_RATE)


func sell(tw) -> void:
	gold += sell_value(tw)
	stats.of(tw)   # chốt tên và hình lúc bán
	sfx.play("sell", 0.1, 0.0)
	tw.slot.tower = null
	towers.erase(tw)
	for s in tw.soldiers:
		s.release()
		s.dead = true
		s.expired = true
		units.erase(s)
		s.queue_free()
	if rally_tower == tw:
		rally_tower = null
	fx.dust(tw.position, 20, 40.0)
	tw.queue_free()


## Dời điểm tập kết của trại lính tới điểm trên đường gần p nhất.
func try_rally(tw, p: Vector2) -> bool:
	var n := near_path(p)
	if n.dist > 40.0 or n.pos.distance_to(tw.position) > Data.RALLY_RANGE:
		fx.text(p, Lang.t("Ngoài tầm"), Color("#ff9a8a"), 0.4)
		sfx.play("denied", 0.1, 0.0)
		return false
	tw.rally = n.pos
	for s in tw.soldiers:
		s.release()
		s.update_home()
	fx.mark(n.pos)
	sfx.play("flag", 0.1)
	return true


func fire(tw, tg: Array) -> void:
	var e = tg[0]
	tw.angle = (e.position - tw.position).angle()
	var dtype: String = tw.def.dtype
	match tw.kind:
		"archer":
			sfx.play("arrow", 0.06, 0.12, -3.0)
			for q in tg:
				var heavy: bool = tw.branch == 1
				projectiles.append({"k": "heavy" if heavy else "arrow", "p": tw.position, "lp": q.position, "h0": 1.75, "h1": q.up(),
					"tgt": q, "spd": 760.0 if heavy else 520.0, "dmg": tw.roll(), "dtype": dtype, "gone": 0.0, "k01": 0.0, "pierce": tw.stat("pierce")})
		"mage":
			if tw.branch == 1:
				_lightning(tw, e)
				return
			sfx.play("mage_cast", 0.06, 0.12, -3.0)
			projectiles.append({"k": "ice" if tw.branch == 0 else "bolt", "p": tw.position, "lp": e.position, "h0": 1.95, "h1": e.up(),
				"tgt": e, "spd": 340.0, "dmg": tw.roll(), "dtype": dtype, "gone": 0.0, "k01": 0.0,
				"R": tw.stat("splash"), "slow": tw.stat("slow"), "slow_t": tw.stat("slow_t")})
		"artillery":
			var gun: bool = tw.branch == 1
			sfx.play("cannon" if gun else "catapult", 0.06, 0.12, -3.0)
			var T := 0.42 if gun else 0.95
			var lead: float = 0.0 if e.is_stopped() else e.speed() * T
			projectiles.append({"k": "ball" if gun else ("fire" if tw.branch == 0 else "shell"), "s": tw.position, "to": e.path.pos_at(e.d + lead),
				"t": 0.0, "T": T, "arc": 0.5 if gun else 2.6, "dmg": tw.roll(), "R": tw.stat("splash"), "dtype": dtype,
				"burn": tw.stat("burn"), "stun": tw.stat("stun")})
			if gun:
				fx.muzzle(tw.position + Vector2.from_angle(tw.angle) * 26.0, 0.95)
				shake = maxf(shake, 2.0)
		"poison":
			sfx.play("swing", 0.06, 0.12, -5.0)
			if tw.branch == 0:
				var T := 0.8
				var lead: float = 0.0 if e.is_stopped() else e.speed() * (T + 0.6)
				projectiles.append({"k": "pot", "s": tw.position, "to": e.path.pos_at(e.d + lead), "t": 0.0, "T": T, "arc": 1.9,
					"R": tw.stat("cloud"), "life": tw.stat("cloud_t"), "dps": tw.venom(), "sec": tw.stat("sec"), "by": tw})
			else:
				projectiles.append({"k": "jar", "p": tw.position, "lp": e.position, "h0": 1.2, "h1": e.up(), "tgt": e, "spd": 300.0, "gone": 0.0, "k01": 0.0,
					"dps": tw.venom(), "sec": tw.stat("sec"), "spread": int(tw.stat("spread", 0)), "by": tw})
		"drum":
			_beat(tw, tg)
		"spike":
			sfx.play("swing", 0.06, 0.12, -5.0)
			projectiles.append(tw.caltrop(e.position if e.is_stopped() else e.path.pos_at(e.d + e.speed() * 1.1)))
		"kite":
			sfx.play("arrow", 0.06, 0.12, -5.0)
			projectiles.append({"k": "gust", "p": tw.position, "lp": e.position, "h0": 2.7, "h1": e.up(), "tgt": e, "spd": 430.0, "dmg": tw.roll(), "dtype": dtype, "gone": 0.0, "k01": 0.0,
				"air": tw.stat("air"), "R": tw.stat("splash"), "slow": tw.stat("slow"), "slow_t": tw.stat("slow_t")})
		"wheel":
			var wet := {"R": tw.stat("splash"), "wet": tw.stat("wet"), "wet_t": tw.stat("wet_t"), "slow": tw.stat("slow"), "slow_t": tw.stat("slow_t"), "dmg": tw.roll(), "dtype": dtype}
			var walks: Array = targets_on_foot(tw) if tw.branch == 0 else []
			if not walks.is_empty():
				sfx.play("splash", 0.1, 0.08, -2.0)
				projectiles.append(wet.merged({"k": "surge", "lane": paths.find(walks[0].path), "d0": minf(walks[0].d + 26.0, walks[0].path.total - 40.0), "run": tw.stat("run"), "t": -0.25, "T": 0.85, "hit": [], "caught": []}))
			else:
				sfx.play("splash", 0.1, 0.12, -9.0)
				projectiles.append(wet.merged({"k": "jet", "p": tw.position, "lp": e.position, "h0": 1.75, "h1": e.up() * 0.6, "tgt": e, "spd": 330.0, "gone": 0.0, "k01": 0.0, "push": tw.stat("push")}))
		"mirror":
			_shine(tw)


## Quái đi bộ trong tầm trụ, con sắp vào thành đứng trước.
func targets_on_foot(tw) -> Array:
	return tw.targets(99).filter(func(e): return not e.flying)


## Một hồi trống: sóng trống làm đau mọi quái trong tầm, Trống Đồng còn làm chậm và làm choáng.
func _beat(tw, tg: Array) -> void:
	var big: bool = tw.branch == 1
	sfx.play("stomp", 0.12, 0.06, -5.0)
	if big:
		sfx.play("clash_heavy", 0.3, 0.02, -11.0)
	fx.drum_wave(tw.position, tw.range_r(), big)
	var dmg: float = tw.roll()
	for e in tg:
		e.hurt(dmg, tw.def.dtype, 0.0, {"cause": "drum", "from": tw.position, "by": tw})
		if not e.dead and big:
			e.slow(tw.stat("slow"), tw.stat("slow_t"))
			if e.deaf_t <= 0.0:
				e.deaf_t = Data.DRUM_DEAF
				e.stun(tw.stat("stun"))


## Tia gương: mỗi nhịp mọi con đang bị chiếu mất ít máu, bám càng lâu càng nặng.
func _shine(tw) -> void:
	var beat: float = tw.stat("rate")
	for q in tw.beams:
		var e = q.e
		if q.t == 0.0:
			sfx.play("crystal_hit", 0.2, 0.05, -10.0)
		q.t += beat
		e.hurt(tw.venom() * tw.warmth(q.t) * beat, "sun", 0.0, {"cause": "burn", "from": tw.position, "by": tw})
		if e.dead:
			continue
		if tw.stat("slow") > 0.0:
			e.slow(tw.stat("slow"), tw.stat("slow_t"))
		if tw.stat("burn") > 0.0 and tw.warmth(q.t) >= tw.stat("ramp") - 0.01:
			e.burn(tw.stat("burn"), 2.0, tw)


## Nước phun trúng chỗ p: con trong vùng đều đau, ướt và bị đẩy lùi.
func _splash(p: Dictionary) -> void:
	fx.splash(p.lp, p.R)
	sfx.play("splash", 0.08, 0.12, -7.0)
	var r2: float = p.R * p.R
	for e in enemies:
		if e.dead or e.under or e.d <= 0.0 or e.position.distance_squared_to(p.lp) > r2:
			continue
		e.hurt(p.dmg * (1.0 if e == p.tgt else 0.7), "water", 0.0, {"cause": "water", "from": p.p, "by": p.get("src")})
		if e.dead:
			continue
		e.soak(p.wet, p.wet_t)
		e.wash(p.push, Data.BRACE)
		if p.slow > 0.0:
			e.slow(p.slow, p.slow_t)


## Con nước của Cọn Lũ lăn ngược đường, cuốn theo mọi con nó gặp. Trùm đứng vững, quái bay không dính.
func _roll_flood(p: Dictionary, dt: float) -> void:
	if p.t <= 0.0:
		return
	var path = paths[p.lane]
	var d: float = surge_at(p)
	var at: Vector2 = path.pos_at(d)
	fx.surge(at, path.dir_at(d), p.R)
	var step: float = p.run / p.T * dt
	for e in p.caught:
		if alive(e) and not e.under:
			e.shove(step * (0.5 if e.def.get("big", false) else 1.0))
	for e in enemies:
		if e.dead or e.flying or e.under or e.d <= 0.0 or p.hit.has(e) or e.position.distance_to(at) > p.R + e.r:
			continue
		p.hit.append(e)
		e.hurt(p.dmg, "water", 0.0, {"cause": "water", "from": at, "heavy": true, "by": p.get("src")})
		if not e.dead:
			e.soak(p.wet, p.wet_t)
			# ngả khác mà chạy chung đoạn này thì cũng bị cuốn, chỉ trừ con đang cắt ngang
			if e.path.dir_at(e.d).dot(path.dir_at(d)) > 0.5 and e.wash(0.0, Data.BRACE_FLOOD):
				p.caught.append(e)


## Đầu con nước đang ở quãng nào trên đường.
func surge_at(p: Dictionary) -> float:
	return maxf(25.0, p.d0 - p.run * clampf(p.t / p.T, 0.0, 1.0))


## Sương mù thì trụ thấy gần hơn: tầm còn mấy phần.
func sight() -> float:
	return (Data.FOG if map.get("fog", false) else 1.0) * (1.0 + lot("far"))


## Trụ này được trống thúc bắn nhanh hơn bao nhiêu phần. Nhiều trống thì lấy cái mạnh nhất; trống không thúc trống.
func haste_of(tw) -> float:
	var best := 0.0
	if tw.kind == "drum":
		return best
	for q in towers:
		if q.kind == "drum" and q.frozen_t <= 0.0:
			var r: float = q.range_r()
			if q.position.distance_squared_to(tw.position) <= r * r:
				best = maxf(best, q.haste())
	return best + lot("haste")


## Trụ hoặc quân đứng ở p được Trống Thúc Quân tăng sức đánh bao nhiêu phần.
func might_at(p: Vector2) -> float:
	var best := 0.0
	for q in towers:
		if q.kind == "drum" and q.branch == 0 and q.frozen_t <= 0.0:
			var r: float = q.range_r()
			if q.position.distance_squared_to(p) <= r * r:
				best = maxf(best, q.might())
	return best + lot("might")


## Con trúng Cổ Độc gục: độc nhảy sang mấy con gần nhất, yếu dần sau mỗi lần nhảy.
func _infect(from) -> void:
	var r2 := Data.SPREAD_R * Data.SPREAD_R
	var near := []
	for e in enemies:
		if not e.dead and e != from and e.d > 0.0 and e.poison_t <= 0.0 and e.position.distance_squared_to(from.position) <= r2:
			near.append(e)
	near.sort_custom(func(a, b): return a.position.distance_squared_to(from.position) < b.position.distance_squared_to(from.position))
	var by = from.poison_by if is_instance_valid(from.poison_by) else null
	for e in near.slice(0, from.poison_spread):
		e.poison(from.poison_dps * Data.SPREAD_KEEP, by.stat("sec") if by != null else 4.0, by, from.poison_spread, from.poison_src)
		fx.infect(from.position, from.up(), e.position, e.up())


## Khói độc trên đường: con nào còn đứng trong thì còn trúng độc.
func _update_clouds(dt: float) -> void:
	for i in range(clouds.size() - 1, -1, -1):
		var c: Dictionary = clouds[i]
		c.t -= dt
		if c.t <= 0.0:
			clouds.remove_at(i)
			continue
		var r2: float = c.R * c.R
		var by = c.by if is_instance_valid(c.by) else null
		for e in enemies:
			if not e.dead and e.d > 0.0 and e.position.distance_squared_to(c.p) <= r2:
				e.poison(c.dps, c.sec, by, 0, c.src)


## Chông và vũng dầu: nửa giây một lần, con nào giẫm lên thì đau. Chông đâm cả con đang chui đất, dầu thì không; quái bay không giẫm phải.
func _update_traps(dt: float) -> void:
	for i in range(traps.size() - 1, -1, -1):
		var c: Dictionary = traps[i]
		c.t -= dt
		c.tick -= dt
		if c.t <= 0.0:
			traps.remove_at(i)
			continue
		if c.tick > 0.0:
			continue
		c.tick = 0.5
		var r2: float = c.R * c.R
		var by = c.by if is_instance_valid(c.by) else null
		for e in enemies:
			if e.dead or e.flying or e.d <= 0.0 or e.position.distance_squared_to(c.p) > r2:
				continue
			if c.slow > 0.0 and (e.slow_t <= 0.0 or e.slow_k <= c.slow):
				e.slow(c.slow, 0.6)
			if c.get("burn", 0.0) > 0.0:
				e.burn(c.burn, 1.2, c.src)
			if c.get("dps", 0.0) > 0.0:
				e.poison(c.dps, c.sec, by, 0, c.src)
			if c.dmg[1] > 0.0:
				e.hurt(randf_range(c.dmg[0], c.dmg[1]), "phys", 0.3, {"cause": "arrow", "from": c.p, "by": c.src, "deep": true})


## Sét đánh ngay lập tức rồi lan sang quái đứng gần, mỗi lần nhảy yếu đi.
func _lightning(tw, first) -> void:
	sfx.play("zap", 0.06, 0.08, -2.0)
	var dmg: float = tw.roll()
	var from: Vector2 = tw.position
	var h := 2.15
	var cur = first
	var hit := []
	const CHAIN_R2 := 85.0 * 85.0
	for i in int(tw.stat("chain")):
		var out: Array = stage.staff_tip(tw) if i == 0 else [from, h]   # chỉ là chỗ vẽ tia sét
		fx.lightning(out[0], out[1], cur.position, cur.up())
		hit.append(cur)
		from = cur.position
		h = cur.up()
		cur.hurt(dmg, "magic", 0.0, {"cause": "shock", "from": from, "by": tw})
		dmg *= 0.78
		var best = null
		var best_d2 := CHAIN_R2
		for e in enemies:
			if not e.dead and not hit.has(e) and not e.under and e.d > 0.0:
				var d2: float = e.position.distance_squared_to(from)
				if d2 < best_d2:
					best_d2 = d2
					best = e
		if best == null:
			break
		cur = best


func explode(p: Vector2, q: Dictionary) -> void:
	var R: float = q.R
	var R2 := R * R
	var inner2 := R2 * 0.16
	var by = q.get("src", q.get("by", q.k))
	var is_lava: bool = q.k == "lava"
	var sky: bool = q.k == "meteor"   # thiên thạch trúng hết mọi con trong vòng, sát thương như nhau
	if sky:
		_strike_all(q)
		if q.has("fire"):
			traps.append({"k": "fire", "p": q.hub, "R": q.wide, "t": q.fire[0], "T": q.fire[0], "tick": 0.0, "dmg": [0, 0], "slow": 0.0, "burn": q.fire[1], "dps": 0.0, "sec": 0.0, "by": null, "src": stats.of("meteor")})
	for e in enemies:
		if sky or e.dead or e.flying or (is_lava and e.def.get("fireproof", false)):
			continue
		var dd2: float = p.distance_squared_to(e.position)
		if dd2 <= R2:
			e.hurt(q.dmg * (1.0 if dd2 < inner2 else 0.65), q.dtype, 0.0, {"cause": "blast", "from": p, "heavy": true, "by": by})
			if not e.dead:
				if q.get("burn", 0.0) > 0.0:
					e.burn(q.burn, 4.0, by)
				if q.get("stun", 0.0) > 0.0:
					e.stun(q.stun)
	if not is_lava:
		_crack(q.hub if sky else p, q.wide if sky else R, q.dmg * (1.2 if sky else 1.0))
	else:
		for u in units:
			if not u.dead and p.distance_squared_to(u.position) <= R2:
				u.hurt(map.erupt.ally, null, {"cause": "blast", "from": p, "heavy": true})
	var hot: bool = q.k != "shell"
	fx.explosion(p, R * (0.8 if sky else 1.0), hot)
	if sky:
		view.scars.hit(p, 1.0 if p == q.hub else 0.74)
		buzz(45 if p != q.hub else 90, 0.7)
	elif PITS.has(q.k):
		view.scars.hit(p, PITS[q.k], false)
	sfx.play("meteor_boom" if q.k == "meteor" or q.k == "lava" else "boom", 0.08 if q.k == "meteor" else 0.12)
	shake = maxf(shake, {"meteor": 7.0, "lava": 6.0, "ball": 4.5, "slab": 5.5}.get(q.k, 2.5))


## Mọi con trong vòng tròn người chơi đã khoanh: đi bộ, bay, chui đất đều trúng như nhau.
func _strike_all(q: Dictionary) -> void:
	var r2: float = q.wide * q.wide
	for e in enemies:
		if not e.dead and e.d > -10.0 and e.position.distance_squared_to(q.hub) <= r2:
			e.hurt(q.dmg, q.dtype, 0.0, {"cause": "blast", "from": q.to, "heavy": true, "by": "meteor", "deep": true})


## Dùng chiêu chung. p: chỗ thả, chiêu nào không cần chọn chỗ thì bỏ qua.
func cast_ability(id: String, p: Vector2) -> void:
	if cd[id] > 0.0:
		return
	var a: Dictionary = Data.ABIL[id]
	var up := boon(id)
	var way: String = up.get("id", "")   # nhánh đang theo, "" nếu chưa nâng
	var val: float = up.val[up.i] if way != "" else 0.0
	var sec: float = up.sec[up.i] if up.has("sec") else 0.0
	var R := spell_r(id)
	cd[id] = a.cd
	stats.spells += 1
	sfx.play({"meteor": "meteor_fall", "reinf": "march", "horn": "horn", "herbs": "heal", "gale": "ice"}[id], 0.3, 0.02)
	match id:
		"meteor":
			for i in up.n[up.i] if way == "swarm" else 3:
				var off := Vector2.ZERO
				if i > 0:
					off = Vector2.from_angle(randf() * TAU) * randf_range(0.28, 0.54) * R
				projectiles.append({"k": "meteor", "to": p + off, "hub": p, "wide": R, "t": -i * 0.25, "T": 0.7,
					"dmg": randi_range(48, 68) + wave * 5, "R": 58.0, "dtype": "true"})
				if way == "scorch" and i == 0:
					projectiles[-1].fire = [sec, val]
		"reinf":
			var n := int(val) if way == "crowd" else 2
			for i in n:
				var u = Unit.new()
				u.setup_reinf(self, p + Vector2(-1, 0).rotated(TAU * i / n) * (13.0 if n < 4 else 18.0))
				if way == "vet":
					u.toughen(1.0 + val / 100.0, sec)
				add_unit(u)
				if i == 0:
					say("reinf", u)
				fx.smoke(u.home, 0.8)
		"horn":
			horn_t = sec if way == "fury" else a.sec
			horn_k = val / 100.0 if way == "fury" else a.val
			if way == "fear":
				for e in enemies:
					if not e.dead and e.d > 0.0 and (e.slow_t <= 0.0 or e.slow_k <= val / 100.0):
						e.slow(val / 100.0, sec)
						fx.ring(e.position, e.r + 10.0, Color("#b9a0ff"), 0.6)
			for q in towers + units:
				if not (q is Unit and q.dead):
					fx.ring(q.position, 40.0 if q is Tower else 22.0, Color("#ffcf5a"), 0.7)
		"herbs":
			fx.ring(p, R, Color("#8dff8d"), 0.8)
			for u in units:
				if u.position.distance_to(p) > R + u.r:
					continue
				if u.dead:
					if way == "wake" and u.kind != "reinf":
						u.rouse(val / 100.0)
					continue
				mend(u, u.max_hp * a.val)
				fx.burst(u.position, Color("#a8f090"), 10, 60.0, 0.7)
				if way == "bark":
					u.guard_t = sec
					u.guard_k = val / 100.0
					fx.ring(u.position, 20.0, Color("#d9a860"), 0.9)
		"gale":
			fx.ring(p, R, Color("#d6f0ff"), 0.8)
			fx.gale(p, R)
			for e in enemies:
				if e.dead or e.d <= -10.0 or e.under or e.position.distance_to(p) > R:
					continue
				e.slow(a.val, a.sec + (val if way == "freeze" else 0.0))
				e.chill_t = maxf(e.chill_t, a.sec)
				if way == "freeze":
					e.stun(val)
					fx.burst(e.position, Color("#bfeaff"), 6, 60.0, e.up())
				elif way == "swirl" and not e.boss:
					var from: Vector2 = e.position
					e.shove(val)
					fx.streak(from, e.position, Color("#dff2ff"))


# ---------------------------------------------------------------- vòng lặp

func _process(delta: float) -> void:
	_quiet += delta
	if phone and Engine.max_fps != pace():
		Engine.max_fps = pace()
		_gauge.rest()
		_ask = 0.0
		if pace_picked() <= 60 or hot > 0:
			Gfx.ask_rate(0)
	if phone and pace_picked() > 60 and hot == 0:
		_ask -= delta
		if _ask <= 0.0:
			_ask = 2.0   # ra ngoài rồi vào lại là Android quên, nên thỉnh thoảng xin lại
			Gfx.ask_rate(pace_picked())
	if loading or view == null or not view.is_ready:
		return
	if touch and _calm:
		mouse = Vector2(-9999, -9999)
	else:
		mouse = get_global_mouse_position()
		mouse_ground = view.to_logic(mouse)
	sfx.play_music(music())
	sfx.rain(screen == "play" and map.storm and not paused)
	_lighten(delta)
	if phone:
		_cool(delta)
		_watch_sway(delta)
	_ease(delta)
	if not notice.is_empty() and not paused:
		notice.life -= delta
		if notice.life <= 0.0:
			notice = {}
	if not banner.is_empty() and not paused:
		banner.life -= delta
		if banner.life <= 0.0:
			banner = {}
	for i in range(speech.size() - 1, -1, -1):
		var sp = speech[i]
		sp.life -= delta
		if sp.life <= 0.0 or not is_instance_valid(sp.who):
			speech.remove_at(i)
	var hb = hovered_button(mouse)
	var key = null if hb == null else hb.p
	if key != _hover_key:
		_hover_key = key
		if key != null:
			sfx.play("hover", 0.03, 0.0, -4.0)
	var dt := minf(delta, 0.05) * _crawl(delta)
	var sim := 0.0
	if screen == "play" and not paused and _ready_t > 0.0:
		_ready_t -= delta
		notice = {"text": Lang.t("Đánh tiếp sau %d giây") % ceili(_ready_t), "life": 1.0} if _ready_t > 0.0 else {}
	elif screen == "play" and not paused and not over and not win:
		var n := speed if _slow >= 1.0 else 1
		for i in n:
			step(dt)
		sim = dt * n
		if not luck.is_empty() and not over and _drama <= 0.0:
			_offer_luck()
	elif screen != "play" or over or win:
		fx.update(dt)
		sim = dt
		shake = maxf(0.0, shake - dt * 30.0)
	view.shake = shake if save.shake and not paused else 0.0
	view.drift = screen != "play"
	stage.sync(sim)
	guide.update()
	_feat_t -= delta
	if _feat_t <= 0.0:
		_feat_t = 0.5
		toast.push(Feats.sweep(save))
	if (over or win) and screen == "play":
		var before := _end_t
		_end_t += delta * _slow
		if before < 1.3 and _end_t >= 1.3:
			menus.show_end(win, stars())


func stars() -> int:
	var n := 0 if not win else (3 if lives >= star_lives(3) else (2 if lives >= star_lives(2) else 1))
	return n if not retried else mini(n, RETRY_STARS)


## Phải giữ được ít nhất bao nhiêu mạng để có n sao.
func star_lives(n: int) -> int:
	return Feats.star_lives(map.lives, n)


func step(dt: float) -> void:
	t += dt
	shake = maxf(0.0, shake - dt * 30.0)
	horn_t = maxf(0.0, horn_t - dt)
	for k in cd:
		cd[k] = maxf(0.0, cd[k] - dt * (1.0 + lot("calm")))

	while not spawn_queue.is_empty() and spawn_queue[0].t <= t:
		var s: Dictionary = spawn_queue.pop_front()
		if s.has("grave") and graves[s.grave].hp <= 0.0:   # mồ vỡ trước khi nó kịp chui lên
			continue
		var e = spawn_enemy(s.type, s.wave, s.path)
		if s.has("grave"):
			_rise(e, graves[s.grave])
		if s.get("elite", false):
			e.promote()
			if s.wave == Waves.ELITE_FROM:
				notice = {"text": Lang.t("Tinh nhuệ tới, đồng bọn quanh nó chạy nhanh hơn"), "life": 4.0}
				sfx.play("horn", 0.5, 0.0)
	for q in _summoned:
		var e = spawn_enemy(q.kind, wave - 1, q.path)
		e.d = q.d
		e.gold = 1
		e.off = q.get("off", e.off)
		e.raised = q.get("raised", false)
		e._place()
		fx.smoke(e.position, 0.9)
	_summoned.clear()
	if countdown == -2.0 and spawn_queue.is_empty():
		countdown = map.gap if wave < total_waves() else -3.0
	if countdown >= 0.0:
		var before := countdown
		countdown -= dt
		if countdown > 0.0 and countdown < 3.0 and ceili(before) != ceili(countdown):
			sfx.play("tick", 0.3, 0.0)
		if countdown <= 0.0:
			countdown = 0.0
			start_wave()

	_volcano(dt)
	_storm(dt)
	Rage.update_pools(self, dt)
	for e in enemies:
		if not e.dead:
			e.update(dt)
	for i in range(enemies.size() - 1, -1, -1):
		if enemies[i].dead:
			enemies[i].queue_free()
			enemies.remove_at(i)

	for u in units:
		u.update(dt)
	for i in range(units.size() - 1, -1, -1):
		var u = units[i]
		if u.kind == "reinf" and u.dead:
			u.queue_free()
			units.remove_at(i)

	for tw in towers:
		var shots := projectiles.size()
		tw.update(dt)
		stats.sign_shots(projectiles, shots, tw)
	_update_projectiles(dt)
	_update_clouds(dt)
	_update_traps(dt)
	fx.update(dt)

	if mode == "endless" and luck.is_empty():
		_deal_luck()
	if countdown == -3.0 and spawn_queue.is_empty() and enemies.is_empty() and _summoned.is_empty() and lives > 0 and not win:
		win = true
		save.drop_battle()
		sfx.play("win", 1.0, 0.0)
		match mode:
			"daily":
				gained = save.win_dare(dare.day)
			"hunt":
				save.add_hunt(felled, maxi(1, roundi(t)))
			_:
				gained = save.add_stars(level, stars())
				if mode == "hard":
					gained += save.win_hard(level)
				Feats.won(self)
		_feat_t = 0.0


func _update_projectiles(dt: float) -> void:
	var i := 0
	while i < projectiles.size():
		var p: Dictionary = projectiles[i]
		var done := false
		if p.has("tgt"):
			var e = p.tgt
			if alive(e):
				p.lp = e.position
			var to: Vector2 = p.lp - p.p
			var dd := to.length()
			var s: float = p.spd * dt
			p.gone = p.gone + s
			p.k01 = clampf(p.gone / (p.gone + maxf(dd - s, 0.0) + 0.01), 0.0, 1.0)
			if dd <= s + 2.0:
				done = true
				_hit(p, e)
			else:
				p.p = p.p + to / dd * s
			if p.k == "bolt" or p.k == "ice":
				fx.trail(p.p, lerpf(p.h0, p.h1, p.k01), Color("#cfefff") if p.k == "ice" else Color("#7fe3ff"))
		else:
			p.t = p.t + dt
			if (p.k == "meteor" or p.k == "lava") and p.t > 0.0 and p.t < p.T:
				fx.meteor_trail(meteor_at(p), 1.0)
			elif p.k == "fire":
				fx.meteor_trail(shell_at(p), 0.55)
			elif p.k == "surge":
				_roll_flood(p, dt)
			if p.t >= p.T:
				done = true
				if p.k == "surge":
					fx.splash(paths[p.lane].pos_at(surge_at(p)), p.R * 1.3)
				elif p.k == "rain":
					_rain_hit(p)
				elif p.k == "rock" or p.k == "venom":
					Rage.land(self, p)
				elif p.has("trap"):
					traps.append({"k": p.trap.k, "p": p.to, "R": p.trap.R, "t": p.trap.life, "T": p.trap.life, "tick": 0.0, "dmg": p.trap.dmg, "slow": p.trap.slow, "burn": p.trap.get("burn", 0.0),
						"dps": p.trap.get("dps", 0.0), "sec": p.trap.get("sec", 0.0), "by": p.by, "src": p.get("src", stats.of(p.by))})
					fx.dust(p.to, 5, 16.0)
					sfx.play("hit_flesh" if p.trap.k != "oil" else "poof", 0.1, 0.1, -9.0)
				elif p.k == "pot":
					clouds.append({"p": p.to, "R": p.R, "t": p.life, "T": p.life, "dps": p.dps, "sec": p.sec, "by": p.by, "src": p.get("src")})
					fx.poison_splash(p.to, 0.1, 1.6)
					sfx.play("poof", 0.1, 0.1, -4.0)
				else:
					explode(p.to, p)
		if done:
			stage.drop(p)
			projectiles.remove_at(i)
		else:
			i += 1


func _hit(p: Dictionary, e) -> void:
	var src = p.get("src", p.get("by"))
	if p.k == "ice":
		sfx.play("ice", 0.06, 0.1, -4.0)
		fx.ring(p.lp, p.R, Color("#bfeaff"), 0.35)
		fx.burst(p.lp, Color("#dff6ff"), 12, 90.0, p.h1)
		var r2: float = p.R * p.R
		for q in enemies:
			if not q.dead and q.position.distance_squared_to(p.lp) < r2:
				q.slow(p.slow, p.slow_t)
				q.hurt(p.dmg if q == e else p.dmg * 0.4, "magic", 0.0, {"cause": "ice", "from": p.p, "by": src})
		return
	if p.k == "jet":
		_splash(p)
		return
	if p.k == "jar":
		sfx.play("poof", 0.08, 0.12, -7.0)
		fx.poison_splash(p.lp, p.h1, 1.0)
		if alive(e):
			e.poison(p.dps, p.sec, p.by if is_instance_valid(p.by) else null, p.spread, src)
		return
	var how := {"cause": "magic" if p.k == "bolt" else "arrow", "from": p.p, "heavy": p.k == "heavy", "by": src}
	if p.k == "gust":
		_slice(p, e, how)
		return
	if alive(e) and p.get("burn", 0.0) > 0.0:
		e.burn(p.burn, 4.0, src)
	if alive(e):
		var by = p.get("by")
		if by != null and is_instance_valid(by):
			by.strike(e, p.dmg, p.dtype, p.pierce, how)
			if p.jump > 0:
				_jump(p, e)
		else:
			e.hurt(p.dmg, p.dtype, p.get("pierce", 0.0), how)
		if p.k == "bolt":
			sfx.play("crystal_hit", 0.06, 0.1, -5.0)
		else:
			sfx.play("hit_armor" if e.armor >= 0.2 else "hit_flesh", 0.05, 0.12, -6.0)
	if p.k == "bolt":
		fx.burst(p.lp, Color("#8fdcff"), 10, 80.0, p.h1)
	elif p.k == "heavy":
		fx.burst(p.lp, Color("#fff0c0"), 6, 90.0, p.h1)
		const HEAVY_R2 := 34.0 * 34.0
		for q in enemies:
			if not q.dead and q != e and q.position.distance_squared_to(p.lp) < HEAVY_R2:
				q.hurt(p.dmg * 0.5, p.dtype, p.pierce, how)


## Diều bổ xuống: quái bay chịu nặng hơn. Có vùng lan thì cả bầy quanh đó dính nửa đòn, diều sáo còn làm chậm.
func _slice(p: Dictionary, e, how: Dictionary) -> void:
	fx.burst(p.lp, Color("#ffe6b0"), 7, 90.0, p.h1)
	sfx.play("hit_flesh", 0.05, 0.12, -6.0)
	var hit := [e] if alive(e) else []
	if p.R > 0.0:
		fx.ring(p.lp, p.R, Color("#ffe6b0") if p.slow <= 0.0 else Color("#cfe4ff"), 0.35)
		for q in enemies:
			if not q.dead and q != e and q.d > 0.0 and q.position.distance_squared_to(p.lp) <= p.R * p.R:
				hit.append(q)
	for q in hit:
		q.hurt(p.dmg * (1.0 if q == e else 0.65) * (p.air if q.flying else 1.0), p.dtype, 0.15, how)
		if p.slow > 0.0 and not q.dead:
			q.slow(p.slow, p.slow_t)


## Tia phép của Bạch Vân nảy sang con quái gần nhất chưa trúng.
func _jump(p: Dictionary, from) -> void:
	var hit: Array = p.get("hit", []) + [from]
	var best = null
	var best_d2 := 95.0 * 95.0
	for e in enemies:
		if e.dead or e.under or e.d < 0.0 or hit.has(e):
			continue
		var dd2: float = e.position.distance_squared_to(from.position)
		if dd2 < best_d2:
			best_d2 = dd2
			best = e
	if best != null:
		projectiles.append({"k": "bolt", "p": from.position, "lp": best.position, "h0": from.up(), "h1": best.up(), "tgt": best, "spd": 420.0,
			"dmg": p.dmg * p.keep, "keep": p.keep, "dtype": p.dtype, "gone": 0.0, "k01": 0.0, "pierce": 0.0, "by": p.by, "jump": p.jump - 1, "hit": hit})


## Một mũi trong Mưa Tên cắm xuống.
func _rain_hit(p: Dictionary) -> void:
	fx.dust(p.to, 2, 5.0)
	sfx.play("arrow", 0.07, 0.15, -8.0)
	var r2: float = p.R * p.R
	for e in enemies:
		if not e.dead and e.d > 0.0 and e.position.distance_squared_to(p.to) <= r2:
			if is_instance_valid(p.by) and p.by is Unit:
				p.by.strike(e, p.dmg, p.dtype, p.pierce, {"cause": "arrow"})
			else:
				e.hurt(p.dmg, p.dtype, p.pierce, {"cause": "arrow", "by": p.get("src")})


## Vị trí 3D (mét) của đạn bay vòng cung.
func shell_at(p: Dictionary) -> Vector3:
	var k: float = p.t / p.T
	return view.at(p.s, 1.0).lerp(view.at(p.to, 0.15), k) + Vector3(0, sin(k * PI) * p.arc, 0)


func meteor_at(p: Dictionary) -> Vector3:
	var k: float = clampf(p.t / p.T, 0.0, 1.0)
	return view.at(p.to, 0.2) + Vector3(3.6, 11.0, -2.0) * (1.0 - k)


# ---------------------------------------------------------------- điều khiển

func _input(event: InputEvent) -> void:
	_quiet = 0.0
	if event is InputEventScreenTouch:
		touch = true
	elif event is InputEventMouse and event.device != InputEvent.DEVICE_ID_EMULATION:
		touch = false
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11 and not loading:
		set_full(not save.full)
		save.store()
		if menus.page == "settings":
			menus._settings()
		elif menus.page == "graphics":
			menus._graphics()
		elif menus.page == "privacy":
			menus._privacy()


func _unhandled_input(event: InputEvent) -> void:
	# Esc ở các bảng con (cài đặt, hỏi lại, sổ tay...) là lùi một bước, không phải chơi tiếp
	if not loading and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE and menus.back():
		return
	if screen != "play" or loading or over or win:
		return
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		_pinch(event)
		return
	if event is InputEventMouseButton:
		var at: Vector2 = get_global_mouse_position()
		match event.button_index:
			MOUSE_BUTTON_RIGHT:
				if event.pressed:
					cancel_modes()
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				if event.pressed:
					var up: bool = event.button_index == MOUSE_BUTTON_WHEEL_UP
					view.set_zoom(view.zoom * (1.15 if up else 1.0 / 1.15), mouse_ground if up else Vector2.INF)
					menu = {}
			MOUSE_BUTTON_LEFT:
				if event.pressed:
					_press = at if _fingers.size() < 2 else Vector2.INF
					_dragging = false
					_calm = false
				else:
					if not _dragging and _press != Vector2.INF:
						click(at)
					_press = Vector2.INF
	elif event is InputEventMouseMotion and _press != Vector2.INF:
		var at: Vector2 = get_global_mouse_position()
		if not _dragging and at.distance_to(_press) > 9.0 and view.zoom > 1.01:
			_dragging = true
		if _dragging:
			view.drag(event.relative)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE:
				if not paused or menus.page == "pause":
					toggle_pause()
			KEY_M:
				toggle_sound()
			KEY_ESCAPE:
				if menu.is_empty() and ability == "" and hero_sel == null and rally_tower == null:
					toggle_pause()
				else:
					cancel_modes()
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6:
				var B := action_buttons()
				if event.keycode - KEY_1 < B.size():
					var b: Dictionary = B[event.keycode - KEY_1]
					press_action(b)
			KEY_F:
				speed = 2 if speed == 1 else 1
			KEY_ENTER:
				if can_call_wave():
					start_wave()


## Hai ngón chụm hoặc xoè thì thu phóng quanh chỗ đang chạm, cùng kéo thì dời bản đồ.
func _pinch(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.index == 0:
				_fingers.clear()
			_fingers[event.index] = event.position
		else:
			_fingers.erase(event.index)
		if _fingers.size() == 2:
			_press = Vector2.INF
			_dragging = false
			_calm = true
			menu = {}
	elif _fingers.size() == 2 and _fingers.has(event.index):
		var old: Array = _fingers.values()
		_fingers[event.index] = event.position
		var new: Array = _fingers.values()
		var wide := maxf(20.0, old[0].distance_to(old[1]))
		view.pinch(new[0].distance_to(new[1]) / wide, view.to_logic((new[0] + new[1]) / 2.0 - pad))
		view.drag(event.relative / 2.0)


func toggle_pause() -> void:
	if over or win or menus.page == "luck":
		return
	paused = not paused
	cancel_modes()
	if paused:
		keep()
	menus.show_screen("pause" if paused else "play")


func cancel_modes() -> void:
	ability = ""
	hero_sel = null
	menu = {}
	rally_tower = null


## Tâm vòng nút: bám theo tháp nhưng luôn chừa đủ chỗ cho mọi nút trong khung hình.
func menu_center() -> Vector2:
	var c: Vector2 = scr(menu.p, 0.45)
	var more := _ring_r() - 74.0 if menu.kind == "build" else 0.0
	var x := clampf(c.x, edge.position.x + (100.0 + more) * ui, edge.end.x - (100.0 + more) * ui)
	if menu.kind == "build":
		return Vector2(x, clampf(c.y, (150.0 + more) * ui, Data.H - (118.0 + more) * ui))
	return Vector2(x, clampf(c.y, 132.0 * ui, Data.H - 104.0 * ui))


## Bán kính vòng nút xây.
func _ring_r() -> float:
	return 74.0 if map.towers.size() <= 6 else 90.0


func menu_buttons() -> Array:
	if menu.is_empty():
		return []
	var c := menu_center()
	var B := []
	if menu.kind == "build":
		var kinds: Array = map.towers   # các nhà mang theo, xếp đều quanh ô đất
		var n := kinds.size()
		var far := _ring_r()
		var first := PI if n == 2 else (-PI * 0.75 if n == 4 else -PI / 2.0)
		var slot: Dictionary = menu.slot
		for i in kinds.size():
			var k: String = kinds[i]
			var d: Dictionary = Data.TOWERS[k]
			var cost: int = d.cost[0]
			B.append({"p": c + Vector2.from_angle(first + TAU * i / n) * far * ui, "icon": k, "look": 0, "cost": cost, "ok": gold >= cost,
				"title": Lang.t(d.name), "info": Lang.t(d.desc), "act": build.bind(slot, k)})
	else:
		var tw = menu.tw
		if tw.branch >= 0:   # hết cấp rồi thì mua chiêu, trụ tự dùng
			for i in 3:
				var a: Dictionary = Arts.of(tw.kind)[i]
				var r: int = tw.arts[i]
				var top: bool = r >= Arts.MAX
				var cost: int = a.cost[mini(r, Arts.MAX - 1)]
				B.append({"p": c + [Vector2(-64, -38), Vector2(0, -74), Vector2(64, -38)][i] * ui, "icon": "art_" + a.id, "rank": r, "cost": cost if not top else -1, "ok": gold >= cost and not top, "full": top,
					"title": Lang.t(a.name) + (Lang.t(" bậc %d") % (r if top else r + 1)), "info": Arts.info(a, r + 1), "act": learn.bind(tw, i)})
		elif tw.level < 2:
			var cost: int = tw.def.cost[tw.level + 1]
			B.append({"p": c + Vector2(0, -66) * ui, "icon": "up", "cost": cost, "ok": gold >= cost,
				"title": Lang.t("Nâng cấp %d") % (tw.level + 2), "info": _gain_text(tw), "act": upgrade.bind(tw)})
		else:
			for i in 2:
				var b: Dictionary = tw.def.branch[i]
				var cost: int = b.cost
				B.append({"p": c + Vector2(-46 if i == 0 else 46, -56) * ui, "icon": tw.kind, "look": 3 + i, "cost": cost, "ok": gold >= cost,
					"title": Lang.t(b.name), "info": Lang.t(b.desc), "act": upgrade.bind(tw, i)})
		var v := sell_value(tw)
		B.append({"p": c + Vector2(0, 62) * ui, "icon": "sell", "cost": v, "ok": true,
			"title": Lang.t("Bán"), "info": Lang.t("+%d vàng") % v, "act": sell.bind(tw)})
		if tw.kind == "barracks":
			B.append({"p": c + Vector2(-66, 24) * ui, "icon": "rally", "cost": -1, "ok": true,
				"title": Lang.t("Dời lính"), "info": Lang.t("Chọn chỗ đứng mới"), "act": _begin_rally.bind(tw)})
		elif tw.kind != "drum":
			B.append({"p": c + Vector2(-66, 24) * ui, "icon": "aim", "aim": Tower.AIMS[tw.aim][0], "cost": -1, "ok": true, "keep": true,
				"title": Lang.t("Ưu tiên %s") % Lang.t(Tower.AIMS[tw.aim][1]), "info": Lang.t("Đổi sang %s") % Lang.t(Tower.AIMS[tw.next_aim()][1]), "act": _turn_aim.bind(tw)})
	return B


func _gain_text(tw) -> String:
	var L: int = tw.level
	var d: Dictionary = tw.def
	if tw.kind == "drum":
		return Lang.t("Tốc độ bắn +%d%% → +%d%%") % [roundi(d.haste[L] * 100), roundi(d.haste[L + 1] * 100)]
	if tw.kind == "poison":
		return Lang.t("Độc %d → %d mỗi giây") % [roundi(d.dps[L]), roundi(d.dps[L + 1])]
	if tw.kind == "mirror":
		return Lang.t("Mỗi giây %d-%d → %d-%d") % [roundi(d.dps[L]), roundi(d.dps[L] * d.ramp[L]), roundi(d.dps[L + 1]), roundi(d.dps[L + 1] * d.ramp[L + 1])]
	var dm: Array = d.dmg[L] + d.dmg[L + 1]
	if tw.kind == "barracks":
		return Lang.t("Máu %d → %d, sát thương %d-%d → %d-%d") % ([d.hp[L], d.hp[L + 1]] + dm)
	return Lang.t("Sát thương %d-%d → %d-%d") % dm


## Đổi kiểu ưu tiên bắn của tháp.
func _turn_aim(tw) -> void:
	tw.aim = tw.next_aim()
	sfx.play("select")


func _begin_rally(tw) -> void:
	rally_tower = tw
	sfx.play("flag", 0.1)


func hovered_button(p: Vector2):
	var best = null
	for b in menu_buttons():   # ngón tay to hơn con trỏ: chạm gần là được, lấy nút gần nhất
		if p.distance_to(b.p) <= (maxf(33.0, 27.0 * ui) if touch else 24.0) and (best == null or p.distance_to(b.p) < p.distance_to(best.p)):
			best = b
	return best


## Chạm ngón tay thì không rê trước để xem được, nên chạm lần đầu chỉ hiện thông tin. Trả về true nếu mới là lần đầu.
func _first_tap(at: Vector2, was: Vector2) -> bool:
	if touch and at.distance_to(was) > 12.0:
		_armed = at
		return true
	return false


## Nút gọi đợt: mỗi cửa vào có quái một nút, nằm ngay đầu đường.
func wave_buttons() -> Array:
	if not can_call_wave():
		return []
	var out := []
	for i in Waves.entries(map, wave, paths.size(), detour(wave)):
		var c := scr(paths[i].pos_at(0.0), 0.5)
		out.append(Vector2(clampf(c.x, 34.0 * ui, Data.W - 34.0 * ui), clampf(c.y, 84.0 * ui, Data.H - 120.0 * ui)))
	if not menu.is_empty():   # vòng nút tháp đang mở đè lên thì nhường chỗ cho nó
		var near := menu_buttons()
		out = out.filter(func(w): return near.all(func(b): return w.distance_to(b.p) > 50.0 * ui))
	return out


## Ngón tay hay con trỏ ở s có trúng nút gọi đợt w không.
func on_wave(s: Vector2, w: Vector2) -> bool:
	return s.distance_to(w) <= (maxf(36.0, 28.0 * ui) if touch else 26.0)


## Hàng nút góc trái dưới, trái sang phải trùng với phím 1–5: hai tướng (tự ra chiêu nên không có nút), rồi các chiêu mang theo.
func action_buttons() -> Array:
	var out := []
	var x := 40.0
	var y := 594.0
	for h in heroes:
		out.append({"id": "hero", "h": h, "p": low(Vector2(x, y))})
		x += 58.0
	x += 14.0
	for id in spells():
		out.append({"id": id, "h": null, "p": low(Vector2(x, y))})
		x += 58.0
	return out


func select_hero(h) -> void:
	var on: bool = hero_sel != h and not h.dead
	if h.dead:
		sfx.play("denied", 0.15, 0.0)
	cancel_modes()
	if on:
		hero_sel = h
		sfx.play("select")
		say(h.hdef.voice + "_select", h)


func press_action(b: Dictionary) -> void:
	if b.id == "hero":
		select_hero(b.h)
		return
	var ready: bool = cd[b.id] <= 0.0
	var again: bool = ability == b.id
	cancel_modes()
	if not ready:
		sfx.play("denied", 0.15, 0.0)
	elif Data.ABIL[b.id].r <= 0.0:
		cast_ability(b.id, Vector2.ZERO)
	elif not again:
		ability = b.id
		sfx.play("select")


## Con quái dưới con trỏ, null nếu không có (s: điểm trên khung giao diện).
func foe_at(s: Vector2):
	var best = null
	var bd := INF
	for e in enemies:
		if e.dead or e.under or e.d < 0.0:
			continue
		var dd := s.distance_to(scr(e.position, e.up()))
		if dd < maxf((24.0 if touch else 16.0) * ui, (e.r + 6.0) * px_at(e.position)) and dd < bd:
			bd = dd
			best = e
	return best


## Tháp hoặc ô đất dưới con trỏ (s: điểm trên khung giao diện).
func slot_at(s: Vector2):
	var best = null
	var bd := INF
	for q in slots:
		var c := scr(q.p)
		var k := px_at(q.p)
		var tall := 74.0 if q.tower != null else 18.0
		if absf(s.x - c.x) < 32.0 * k and s.y > c.y - tall * k and s.y < c.y + 24.0 * k:
			var dd := s.distance_to(c - Vector2(0, tall * 0.4 * k))
			if dd < bd:
				bd = dd
				best = q
	return best


## Nút loa trong trận và phím M.
func toggle_sound() -> void:
	save.mute = not save.mute
	save.store()
	sfx.set_mute(save.mute)
	if not save.mute:
		sfx.play("select")


func click(s: Vector2) -> void:
	if loading or over or win:
		return
	var was := _armed
	_armed = Vector2.INF
	var near := (24.0 if touch else 22.0) * ui
	if s.distance_to(spot(Data.BTN_SOUND)) <= near:
		toggle_sound()
		return
	if s.distance_to(spot(Data.BTN_SPEED)) <= near:
		speed = 2 if speed == 1 else 1
		sfx.play("select")
		return
	if s.distance_to(spot(Data.BTN_PAUSE)) <= near:
		toggle_pause()
		return
	if paused:
		return
	if guide.active() and guide.skip_rect().has_point(s):
		sfx.play("select")
		guide.finish()
		return
	if not menu.is_empty():
		var b = hovered_button(s)
		if b != null:
			if not b.get("keep", false) and b.icon != "rally" and _first_tap(b.p, was):
				return
			if b.ok:
				_calm = not b.get("keep", false)
				if not b.get("keep", false):
					menu = {}
				b.act.call()
			else:
				sfx.play("denied", 0.15, 0.0)
			return
	for b in action_buttons():
		if s.distance_to(b.p) <= (29.0 if touch else 27.0) * ui:
			press_action(b)
			return
	for w in wave_buttons():
		if on_wave(s, w):
			if _first_tap(w, was):
				return
			_calm = true
			start_wave()
			return
	var p: Vector2 = view.to_logic(s)
	if ability != "":
		cast_ability(ability, p)
		ability = ""
		return
	if rally_tower != null:
		if is_instance_valid(rally_tower):
			try_rally(rally_tower, p)
		rally_tower = null
		return
	if hero_sel != null and not hero_sel.dead:
		var e = foe_at(s)
		# bấm lại chính tướng đang chọn thì vẫn là bỏ chọn, dù quái đang vây sát
		if e != null and s.distance_to(scr(e.position, e.up())) <= s.distance_to(scr(hero_sel.position, 0.45)):
			if hero_sel.order_focus(e):
				hero_sel = null
			return
	for h in heroes:
		if not h.dead and s.distance_to(scr(h.position, 0.45)) < 26.0 * px_at(h.position):
			select_hero(h)
			return
	var q = slot_at(s)
	if q != null and hero_sel == null:
		if not menu.is_empty() and menu.p == q.p:
			menu = {}
		elif q.tower != null:
			menu = {"kind": "tower", "tw": q.tower, "p": q.p}
			sfx.play("menu_open", 0.05, 0.03)
			say(q.tower.kind + "_select", q.tower)
		else:
			menu = {"kind": "build", "slot": q, "p": q.p}
			sfx.play("menu_open", 0.05, 0.03)
		return
	if not menu.is_empty():
		menu = {}
		return
	if hero_sel != null and not hero_sel.dead:
		var h = hero_sel
		h.order_move(Vector2(clampf(p.x, 15.0, Data.W - 15.0), clampf(p.y, 40.0, Data.H - 15.0)))
		hero_sel = null
		fx.mark(h.home)
		say(h.hdef.voice + "_move", h)
