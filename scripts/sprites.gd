extends Node
## Lưu sẵn hình vẽ bằng code thành ảnh lúc mở game (vẽ to gấp SCALE lần rồi qua shader hoàn thiện).
## Nhờ vậy hình có thể rất nhiều chi tiết mà mỗi khung hình chỉ tốn một lệnh vẽ ảnh.
## Chưa lưu xong (hoặc chạy --headless) thì draw() trả về false để nơi gọi vẽ trực tiếp.

const Painter = preload("res://scripts/painter.gd")
const Finish = preload("res://shaders/sprite_finish.gdshader")

const SCALE := 3.0

static var sheets := {}

signal finished

var _jobs: Array = []
var pending := 0
var total := 0


## fn(P, khung) vẽ một khung hình với gốc toạ độ ở `origin` trong ô `cell`.
func add(key: String, cell: Vector2, origin: Vector2, frames: int, fn: Callable, outline := 0.9) -> void:
	_jobs.append({"key": key, "cell": cell, "origin": origin, "frames": frames, "fn": fn, "outline": outline})


func run() -> void:
	if DisplayServer.get_name() == "headless":
		finished.emit()
		return
	pending = _jobs.size()
	total = pending
	while not _jobs.is_empty():
		var batch := []
		for i in mini(4, _jobs.size()):
			batch.append(_start(_jobs.pop_front()))
		for i in 3:
			await RenderingServer.frame_post_draw
		for b in batch:
			_finish(b)
			pending -= 1
	finished.emit()


func _start(job: Dictionary) -> Dictionary:
	var cols := ceili(sqrt(job.frames * job.cell.y / job.cell.x))
	var rows := ceili(float(job.frames) / cols)
	var size := Vector2i((Vector2(cols, rows) * job.cell * SCALE).ceil())
	var raw := _viewport(size)
	raw.msaa_2d = Viewport.MSAA_4X
	var sheet := Sheet.new()
	sheet.job = job
	sheet.cols = cols
	raw.add_child(sheet)
	var out := _viewport(size)
	var spr := Sprite2D.new()
	spr.centered = false
	spr.texture = raw.get_texture()
	var mat := ShaderMaterial.new()
	mat.shader = Finish
	mat.set_shader_parameter("px", SCALE)
	mat.set_shader_parameter("outline", job.outline)
	spr.material = mat
	out.add_child(spr)
	return {"job": job, "cols": cols, "raw": raw, "out": out}


func _viewport(size: Vector2i) -> SubViewport:
	var v := SubViewport.new()
	v.size = size
	v.transparent_bg = true
	v.disable_3d = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(v)
	return v


func _finish(b: Dictionary) -> void:
	var img: Image = b.out.get_texture().get_image()
	img.generate_mipmaps()
	sheets[b.job.key] = {"tex": ImageTexture.create_from_image(img), "cell": b.job.cell,
		"origin": b.job.origin, "cols": b.cols, "frames": b.job.frames}
	b.raw.queue_free()
	b.out.queue_free()


## Đang lưu ảnh: 0 → 1.
func progress() -> float:
	return 1.0 - float(pending) / maxi(1, total)


static func has_sheet(key: String) -> bool:
	return sheets.has(key)


## Vẽ một khung hình với phép biến đổi xf (gốc = chân nhân vật).
static func draw(ci: CanvasItem, key: String, frame: int, xf := Transform2D.IDENTITY, tint := Color.WHITE) -> bool:
	if not sheets.has(key):
		return false
	var s: Dictionary = sheets[key]
	var cell: Vector2 = s.cell
	var f := posmod(frame, s.frames)
	var src := Rect2(Vector2(f % s.cols, f / s.cols) * cell * SCALE, cell * SCALE)
	ci.draw_set_transform_matrix(xf)
	ci.draw_texture_rect_region(s.tex, Rect2(-s.origin, cell), src, tint)
	return true


## Bóng đổ: chính hình đó, đổ rạp về bên phải.
static func shadow(ci: CanvasItem, key: String, frame: int, flip := 1.0, length := 0.5, alpha := 0.27, lift := Vector2.ZERO) -> void:
	draw(ci, key, frame, Transform2D(Vector2(flip, 0), Vector2(-length, length * 0.42), lift), Color(0.03, 0.05, 0.1, alpha))


class Sheet extends Node2D:
	var job: Dictionary
	var cols := 1

	func _draw() -> void:
		var P = Painter.new(self)
		for i in job.frames:
			P.rng.seed = hash(job.key)
			P.push()
			P.scale(Vector2(SCALE, SCALE))
			P.translate(Vector2(i % cols, i / cols) * job.cell + job.origin)
			job.fn.call(P, i)
			P.pop()
		P.reset()
