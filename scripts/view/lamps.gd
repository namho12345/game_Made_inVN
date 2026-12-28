extends Node2D
## Ánh đèn của màn đêm khi bật Ánh sáng đẹp: vẽ quầng sáng của từng ngọn đèn ra một tấm ảnh nhỏ nhìn từ trên xuống,
## mọi shader tra chung tấm đó (lamp.gdshaderinc). stage.gd báo đèn nào đang sáng.

const RES := Vector2i(370, 340)

## Đèn đứng yên của cảnh (cổng, nhà, dung nham) và đèn của ván chơi (trụ, tướng, lửa, vụ nổ): [chỗ, tầm, màu].
var fixed: Array = []
var live: Array = []
var _spot: GradientTexture2D
var _region: Rect2


static func make(region: Rect2) -> SubViewport:
	var sv := SubViewport.new()
	sv.size = RES
	sv.disable_3d = true
	sv.transparent_bg = false
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.size = RES
	sv.add_child(bg)
	var me := new()
	me._region = region
	sv.add_child(me)
	return sv


func _init() -> void:
	var g := Gradient.new()
	g.offsets = [0.0, 0.10, 0.25, 0.45, 0.70, 1.0]
	g.colors = [Color.WHITE, Color(0.86, 0.86, 0.86), Color(0.55, 0.55, 0.55), Color(0.25, 0.25, 0.25), Color(0.07, 0.07, 0.07), Color.BLACK]
	_spot = GradientTexture2D.new()
	_spot.gradient = g
	_spot.fill = GradientTexture2D.FILL_RADIAL
	_spot.fill_from = Vector2(0.5, 0.5)
	_spot.fill_to = Vector2(1.0, 0.5)
	_spot.width = 128
	_spot.height = 128
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = m


func _draw() -> void:
	var k := Vector2(RES) / _region.size
	for q in fixed + live:
		var r: float = q[1]
		draw_texture_rect(_spot, Rect2((q[0] - _region.position - Vector2(r, r)) * k, Vector2(r, r) * 2.0 * k), false, q[2])
