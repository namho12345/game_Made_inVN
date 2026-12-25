extends Node3D
## Đỡ việc cho chip điện thoại: đất, cây, nhà đứng yên nên chỉ vẽ một lần ra ảnh nền, mỗi khung hình chỉ vẽ lại quái, trụ, nước, hiệu ứng.
## Máy quay nhúc nhích (kéo, thu phóng bản đồ) thì vẽ thẳng như thường, đứng yên lại thì chụp ảnh nền mới.
## Đổi lại cây không đung đưa, nên chỉ dùng ở các mức đồ hoạ thấp (xem gfx.gd).

## Lớp hiển thị: 1 là thứ cử động, 2 là đất và cây (đèn nhỏ không chiếu), 4 là vật tĩnh khác, 8 là tấm nền, 16 là tấm chép độ sâu.
const MOVING := 1
const FIXED := 2 | 4
const SHEET := 8
const PROBE := 16

var view
var sun: DirectionalLight3D
var on := false            # đang dùng ảnh nền
var shots := 0             # số lần đã chụp, để kiểm tra
var _shot: SubViewport
var _deep: SubViewport
var _mat: ShaderMaterial
var _key := []
var _calm := 0
var _busy := false


func setup(v, light: DirectionalLight3D, env: Environment, height: Texture2D) -> void:
	view = v
	sun = light
	sun.layers = MOVING | FIXED   # máy quay chỉ nhận đèn nằm trong lớp nó nhìn thấy
	var flat := env.duplicate() as Environment   # ảnh nền giữ màu thô, chỉnh màu để khung hình chính làm một lần
	flat.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	flat.tonemap_white = 1.0
	flat.adjustment_enabled = false
	flat.glow_enabled = false
	_shot = _viewport(flat, FIXED)
	_deep = _viewport(flat, FIXED | PROBE)
	_deep.debug_draw = Viewport.DEBUG_DRAW_UNSHADED
	var probe := ShaderMaterial.new()
	probe.shader = load("res://shaders/still_depth.gdshader")
	probe.render_priority = 127
	_sheet(probe, PROBE)
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/still.gdshader")
	_mat.render_priority = -128
	_mat.set_shader_parameter("height_map", height)
	_mat.set_shader_parameter("shot", _shot.get_texture())
	_mat.set_shader_parameter("shot_depth", _deep.get_texture())
	_mat.set_shader_parameter("center", view.CENTER)
	_sheet(_mat, SHEET)
	_use(false)


func _viewport(env: Environment, mask: int) -> SubViewport:
	var sv := SubViewport.new()
	sv.use_hdr_2d = true
	sv.render_target_update_mode = SubViewport.UPDATE_DISABLED
	sv.positional_shadow_atlas_size = 0
	var cam := Camera3D.new()
	cam.environment = env
	cam.cull_mask = mask
	sv.add_child(cam)
	add_child(sv)
	return sv


func _sheet(mat: Material, layer: int) -> void:
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 2.0
	q.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.layers = layer
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0)
	add_child(mi)


func set_decals(v: PackedVector4Array, c: PackedVector4Array, n: int) -> void:
	_mat.set_shader_parameter("dec_n", n)
	if n > 0:
		_mat.set_shader_parameter("dec", v)
		_mat.set_shader_parameter("dec_col", c)


func _use(yes: bool) -> void:
	on = yes
	view.cam.cull_mask = MOVING | SHEET if yes else MOVING | FIXED
	sun.shadow_caster_mask = MOVING if yes else MOVING | FIXED


## view3d.gd gọi mỗi khung hình, sau khi đặt máy quay.
func follow() -> void:
	var vp := get_viewport()
	if vp.disable_3d or _busy:
		return
	if not view.keep_still:
		if on:
			_use(false)
			_key = []
		return
	var size := Vector2i((vp.get_visible_rect().size * vp.get_final_transform().get_scale() * vp.scaling_3d_scale).round())
	var key := [view.cam.global_transform, view.cam.fov, size, vp.msaa_3d, view.rev]
	if key != _key:
		_key = key
		_calm = 0
		if on:
			_use(false)
		return
	_calm += 1
	if not on and _calm >= 2:
		_snap(size, vp.msaa_3d)


func _snap(size: Vector2i, aa: Viewport.MSAA) -> void:
	_busy = true
	for sv: SubViewport in [_shot, _deep]:
		sv.size = size
		var c: Camera3D = sv.get_child(0)
		c.global_transform = view.cam.global_transform
		c.fov = view.cam.fov
		c.near = view.cam.near
		c.far = view.cam.far
		sv.render_target_update_mode = SubViewport.UPDATE_ONCE
	_shot.msaa_3d = maxi(aa, Viewport.MSAA_4X) as Viewport.MSAA   # chỉ vẽ một lần nên khử răng cưa cho kỹ
	sun.shadow_caster_mask = FIXED   # bóng của quái không được in vào ảnh nền
	await RenderingServer.frame_post_draw
	_busy = false
	shots += 1
	_use(true)
