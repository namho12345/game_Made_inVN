extends RefCounted
## Các mức đồ hoạ, và cách chọn mức hợp với máy khi để Tự động (game.gd gọi).

const NAMES := ["Thấp", "Vừa", "Cao", "Rất cao"]
## Người chơi tự chỉnh từng mục (trang Đồ hoạ trong menus.gd): save.gfx bằng số này, các mục nằm ở save.gfx_own.
const OWN := 4
## res: độ nét của khung 3D, điện thoại tính bằng số dòng (0 là đủ mọi điểm ảnh của màn hình), máy bàn tính bằng phần trăm.
## aa: khử răng cưa 0 tắt, 1 là 2x, 2 là 4x (đã vẽ 150% rồi thu lại thì 2x nhìn y như 4x). shadow: bóng đổ 0 tắt, 1 thấp, 2 cao.
## sway: cây đung đưa; tắt thì đất, cây, nhà chỉ vẽ một lần làm nền (xem view/still.gd), là khoản nhẹ máy nhất.
## glow: hào quang, crisp: lớp làm nét, cả hai phải đọc lại cả khung hình nên tốn trên chip điện thoại. full: nhân vật đủ chi tiết.
## rich: Ánh sáng đẹp (bóng khe, nước phản chiếu, vân đất nổi, nắng xuyên lá), chỉ máy bàn có.
const PHONE := [
	{"res": 720, "aa": 1, "shadow": 0, "sway": false, "glow": false, "crisp": false, "full": false, "rich": false},
	{"res": 900, "aa": 1, "shadow": 1, "sway": false, "glow": false, "crisp": false, "full": false, "rich": false},
	{"res": 1080, "aa": 2, "shadow": 2, "sway": false, "glow": false, "crisp": false, "full": true, "rich": false},
	{"res": 1080, "aa": 2, "shadow": 2, "sway": true, "glow": true, "crisp": true, "full": true, "rich": false}]
const DESK := [
	{"res": 70, "aa": 1, "shadow": 1, "sway": false, "glow": false, "crisp": false, "full": true, "rich": false},
	{"res": 100, "aa": 1, "shadow": 2, "sway": false, "glow": true, "crisp": true, "full": true, "rich": false},
	{"res": 100, "aa": 2, "shadow": 2, "sway": true, "glow": true, "crisp": true, "full": true, "rich": true},
	{"res": 150, "aa": 1, "shadow": 2, "sway": true, "glow": true, "crisp": true, "full": true, "rich": true}]
const RES_PHONE := [540, 720, 900, 1080, 0]
const RES_DESK := [70, 100, 150]
## Tự động chỉ lên tới mức này. Điện thoại dừng ở Cao, để còn mát máy.
const TOP_PHONE := 2
const TOP_DESK := 3


static func table(phone: bool) -> Array:
	return PHONE if phone else DESK


## Các mục người chơi tự chỉnh; mục nào thiếu hoặc hỏng thì lấy theo mức `base`.
static func own(phone: bool, base: int, q: Dictionary) -> Dictionary:
	var out: Dictionary = table(phone)[base].duplicate()
	for k in out:
		if q.has(k) and typeof(q[k]) == typeof(out[k]):
			out[k] = q[k]
	if not out.res in (RES_PHONE if phone else RES_DESK):
		out.res = table(phone)[base].res
	out.aa = clampi(out.aa, 0, 2)
	out.shadow = clampi(out.shadow, 0, 2)
	out.rich = out.rich and not phone
	return out


## Khung 3D to bằng mấy phần khung hình thật; short: cạnh ngắn của màn hình, tính bằng điểm ảnh.
static func scale(phone: bool, res: int, short: float) -> float:
	if not phone:
		return res / 100.0
	return 1.0 if res == 0 else clampf(res / short, 0.25, 1.0)


## Mức khởi đầu khi chưa chơi trận nào: đoán theo tên chip đồ hoạ, sau đó đo thật mà chỉnh.
static func guess(phone: bool, chip: String) -> int:
	chip = chip.to_lower()
	if not phone:
		for weak in ["intel(r) hd", "intel(r) uhd", "llvmpipe", "swiftshader"]:
			if chip.contains(weak):
				return 1
		return TOP_DESK
	var re := RegEx.create_from_string("adreno \\(tm\\) (\\d+)|adreno (\\d+)|mali-t|mali-g(\\d+)|powervr")
	var m := re.search(chip)
	if m == null:
		return 1
	var adreno := int(m.get_string(1) + m.get_string(2))
	if adreno > 0:
		return 0 if adreno < 640 else 1   # dòng 6xx giá rẻ và đời cũ hơn
	var mali := int(m.get_string(3))
	return 0 if mali == 0 or mali in [31, 51, 52, 57] else 1


## Gọi lần lượt các hàm Java không tham số, bắt đầu từ cửa sổ của game. Máy nào thiếu hàm nào thì trả về null.
static func _java(names: Array) -> Variant:
	if not Engine.has_singleton("AndroidRuntime"):
		return null
	var o: Variant = Engine.get_singleton("AndroidRuntime").getActivity()
	for n in names:
		if not o is Object or not o.has_java_method(n):
			return null
		o = o.call(n)
	return o


## Màn hình quét nhanh nhất mấy lần mỗi giây, từ 60 tới 120. Không đọc được thì cứ cho là 120, màn chậm sẽ tự ghìm lại.
static func top_rate() -> int:
	var rates: Variant = _java(["getWindowManager", "getDefaultDisplay", "getSupportedRefreshRates"])
	if not (rates is PackedFloat32Array or rates is Array) or rates.is_empty():
		return 120
	var top := 60.0
	for r in rates:
		top = maxf(top, r)
	return mini(roundi(top), 120)


## Xin Android cho màn hình quét chừng này lần mỗi giây, 0 là để máy tự lo. Không xin thì nhiều máy 120 Hz chỉ chạy game ở 60.
static func ask_rate(rate: int) -> void:
	var surface: Variant = _java(["getGodot", "getRenderView", "getView", "getHolder", "getSurface"])
	if surface is Object and surface.has_java_method("setFrameRate"):   # có từ Android 11
		surface.setFrameRate(float(rate), 0)


## Đếm số giây máy bị đuối và số giây máy quá thảnh thơi, đủ lâu thì trả về -1 (hạ mức) hoặc 1 (lên mức).
## fps: số hình đang có, goal: số hình muốn có, gpu: chip đồ hoạ mất mấy mili giây cho một hình, 0 là máy không đo được.
var _lag := 0.0
var _idle := 0.0

func judge(delta: float, fps: float, goal: float, gpu: float) -> int:
	var frame := 1000.0 / goal
	# code chạy chậm thì hạ đồ hoạ cũng vô ích, nên phải đúng là chip đồ hoạ đuối
	_lag = _lag + delta if fps < goal * 0.8 and (gpu <= 0.0 or gpu > frame * 0.7) else 0.0
	_idle = _idle + delta if gpu > 0.0 and gpu < frame * 0.3 and fps > goal * 0.9 else 0.0
	if _lag > 3.0:
		rest()
		return -1
	if _idle > 20.0:
		rest()
		return 1
	return 0


func rest() -> void:
	_lag = 0.0
	_idle = 0.0
