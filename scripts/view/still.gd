extends Node3D
## Đỡ việc cho chip điện thoại: đất, cây, nhà đứng yên nên chỉ vẽ một lần ra ảnh nền, mỗi khung hình chỉ vẽ lại quái, trụ, nước, hiệu ứng.
## Máy quay nhúc nhích (kéo, thu phóng bản đồ) thì vẽ thẳng như thường, đứng yên lại thì chụp ảnh nền mới.
## Đổi lại cây không đung đưa, nên chỉ dùng ở các mức đồ hoạ thấp (xem gfx.gd).
## view.slow_sway: cây vẫn đung đưa. Cứ EVERY giây chụp một ảnh nền mới, giữa hai lần chụp thì hoà dần ảnh cũ sang ảnh mới:
## cây lay chậm, hai ảnh kề nhau chỉ lệch chừng một điểm ảnh, nên nhìn vẫn mượt theo số hình của màn.

## Lớp hiển thị: 1 là thứ cử động, 2 là đất và cây (đèn nhỏ không chiếu), 4 là vật tĩnh khác, 8 là tấm nền, 16 là tấm chép độ sâu.
const MOVING := 1
const FIXED := 2 | 4
const SHEET := 8
const PROBE := 16
const SNAP := 32   # mặt trời riêng của ảnh nền: chỉ các máy chụp nhìn thấy
const EVERY := 1.0 / 8.0
const FAST := 1.0 / 24.0   # đang có vụ nổ làm cây ngả mạnh thì chụp dày hơn
const DEEP_EVERY := 2   # độ sâu chỉ để che quái sau cây, lệch vài điểm ảnh không ai thấy, nên hai lần chụp nền mới chép lại một lần

var view
var sun: DirectionalLight3D
var on := false            # đang dùng ảnh nền
var shots := 0             # số lần đã chụp, để kiểm tra
var _shot: SubViewport     # ảnh nền mới nhất
var _old: SubViewport      # ảnh chụp trước đó, để hoà dần sang ảnh mới
var _deep: SubViewport
var _mat: ShaderMaterial
var _key := []
var _calm := 0
var _busy := false
var _cold := true          # mặt trời của ảnh nền chưa vẽ lần nào với kiểu bóng hiện tại
var _live := false
var _fade := 1.0           # đã hoà sang ảnh mới bao nhiêu phần
var _deep_at := 0
var _sun2: DirectionalLight3D   # mặt trời riêng của ảnh nền: bóng quái không in vào ảnh nền, mà khung hình đang chơi cũng không mất bóng lúc chụp


func setup(v, light: DirectionalLight3D, env: Environment, height: Texture2D) -> void:
	view = v
	sun = light
	sun.layers = MOVING   # máy quay chỉ nhận đèn nằm trong lớp nó nhìn thấy
	var flat := env.duplicate() as Environment   # ảnh nền giữ màu thô, chỉnh màu để khung hình chính làm một lần
	flat.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	flat.tonemap_white = 1.0
	flat.adjustment_enabled = false
	flat.glow_enabled = false
	_shot = _viewport(flat, FIXED)
	_old = _viewport(flat, FIXED)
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
	_show()
	_mat.set_shader_parameter("shot_depth", _deep.get_texture())
	_mat.set_shader_parameter("center", view.CENTER)
	_sheet(_mat, SHEET)
	_sun2 = sun.duplicate()
	_sun2.layers = SNAP
	_sun2.shadow_caster_mask = FIXED
	_sun2.visible = false
	view.add_child(_sun2)
	_use(false)


func _viewport(env: Environment, mask: int) -> SubViewport:
	var sv := SubViewport.new()
	sv.use_hdr_2d = true
	sv.render_target_update_mode = SubViewport.UPDATE_DISABLED
	sv.positional_shadow_atlas_size = 0
	var cam := Camera3D.new()
	cam.environment = env
	cam.cull_mask = mask | SNAP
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


## Cỡ ảnh nền, tính bằng điểm ảnh.
func size() -> Vector2i:
	return _shot.size


## Cả khung hình đang bị xê đi (rung màn hình) thì tra ảnh nền cũng phải xê theo.
func slide(by: Vector2) -> void:
	_mat.set_shader_parameter("slide", by)


func _show() -> void:
	_mat.set_shader_parameter("shot", _shot.get_texture())
	_mat.set_shader_parameter("shot_old", _old.get_texture())


func _use(yes: bool) -> void:
	on = yes
	view.cam.cull_mask = MOVING | SHEET if yes else MOVING | FIXED
	sun.shadow_caster_mask = MOVING if yes else MOVING | FIXED
	_live = yes and view.slow_sway and not view.keep_still
	_second_sun(_live)
	_fade = 1.0
	_mat.set_shader_parameter("fade", _fade)


func _second_sun(yes: bool) -> void:
	_sun2.visible = yes
	if yes:
		_cold = _cold or _sun2.shadow_enabled != sun.shadow_enabled
		for k in ["light_color", "light_energy", "shadow_enabled", "shadow_blur", "shadow_bias", "shadow_normal_bias"]:
			_sun2.set(k, sun.get(k))


## view3d.gd gọi mỗi khung hình, sau khi đặt máy quay.
func follow(dt := 0.0) -> void:
	var vp := get_viewport()
	if vp.disable_3d or _busy:
		return
	if not (view.keep_still or view.slow_sway):
		if on:
			_use(false)
			_key = []
		return
	var room := Vector2i((vp.get_visible_rect().size * vp.get_final_transform().get_scale() * vp.scaling_3d_scale).round())
	var key := [view.cam.global_transform, view.cam.fov, room, vp.msaa_3d, view.rev, view.keep_still]
	if key != _key:
		_key = key
		_calm = 0
		if on:
			_use(false)
		return
	_calm += 1
	if _live:
		_fade += dt / (FAST if view.blown() else EVERY)
		if _fade >= 0.98:
			_fade = clampf(_fade - 1.0, 0.0, 0.5)
			var was := _old
			_old = _shot
			_shot = was
			_show()
			_shot.render_target_update_mode = SubViewport.UPDATE_ONCE
			shots += 1
		elif shots % DEEP_EVERY == 0 and _deep_at != shots:   # khung khác khung chụp nền, để việc nặng không dồn một chỗ
			_deep_at = shots
			_deep.render_target_update_mode = SubViewport.UPDATE_ONCE
		_mat.set_shader_parameter("fade", _fade)
	if not on and _calm == 4:
		_second_sun(true)
		if _cold:   # lần vẽ đầu tiên của mặt trời này không ra bóng: chụp nháp một lần rồi mới chụp thật, kẻo ảnh nền mất hết bóng cây
			_cold = false
			_shot.render_target_update_mode = SubViewport.UPDATE_ONCE
	if not on and _calm >= 8:
		_snap(room, vp.msaa_3d)


func _snap(room: Vector2i, aa: Viewport.MSAA) -> void:
	_busy = true
	for sv: SubViewport in [_shot, _deep, _old]:
		if sv == _old and view.keep_still:   # nền đứng yên thì không cần ảnh thứ hai
			sv.size = Vector2i(2, 2)
			continue
		sv.size = room
		var c: Camera3D = sv.get_child(0)
		c.global_transform = view.cam.global_transform
		c.fov = view.cam.fov
		c.near = view.cam.near
		c.far = view.cam.far
		sv.render_target_update_mode = SubViewport.UPDATE_ONCE
	_shot.msaa_3d = (maxi(aa, Viewport.MSAA_4X) if view.keep_still else aa) as Viewport.MSAA   # chỉ vẽ một lần thì khử răng cưa cho kỹ
	_old.msaa_3d = _shot.msaa_3d
	await RenderingServer.frame_post_draw
	_busy = false
	shots += 1
	_use(true)
