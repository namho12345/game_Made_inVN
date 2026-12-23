extends RefCounted
## Lưu tiến trình và cài đặt vào user://save.cfg.

const Heroes = preload("res://scripts/heroes.gd")

const PATH := "user://save.cfg"

## Số sao cao nhất của từng bản đồ.
var stars := [0, 0, 0, 0, 0]
var last_level := 0
## Hai tướng chọn gần nhất.
var heroes := ["phong", "nguyet"]
var sfx_vol := 0.8
var music_vol := 0.6
var shake := true
## Test tự động đặt false để không đè lên tiến trình thật.
static var enabled := true
## Chạy game kèm "-- --mo-het": mở mọi bản đồ và tướng để xem thử, không ghi đè tiến trình.
var trial := OS.get_cmdline_user_args().has("--mo-het")


func _init() -> void:
	if trial:
		stars = [3, 3, 3, 3, 3]
		return
	var c := ConfigFile.new()
	if not enabled or c.load(PATH) != OK:
		return
	var s = c.get_value("tien_trinh", "sao", stars)
	if s is Array:
		for i in mini(s.size(), stars.size()):
			stars[i] = clampi(int(s[i]), 0, 3)
	last_level = clampi(int(c.get_value("tien_trinh", "ban_do_gan_nhat", 0)), 0, stars.size() - 1)
	var hs = c.get_value("tien_trinh", "tuong", heroes)
	if hs is Array:
		heroes = Heroes.clean_pick(hs, total_stars())
	sfx_vol = clampf(float(c.get_value("cai_dat", "am_thanh", sfx_vol)), 0.0, 1.0)
	music_vol = clampf(float(c.get_value("cai_dat", "nhac_nen", music_vol)), 0.0, 1.0)
	shake = bool(c.get_value("cai_dat", "rung_man_hinh", shake))


func store() -> void:
	if not enabled or trial:
		return
	var c := ConfigFile.new()
	c.set_value("tien_trinh", "sao", stars)
	c.set_value("tien_trinh", "ban_do_gan_nhat", last_level)
	c.set_value("tien_trinh", "tuong", heroes)
	c.set_value("cai_dat", "am_thanh", sfx_vol)
	c.set_value("cai_dat", "nhac_nen", music_vol)
	c.set_value("cai_dat", "rung_man_hinh", shake)
	c.save(PATH)


func total_stars() -> int:
	return stars.reduce(func(a, b): return a + b, 0)


func unlocked(i: int) -> bool:
	return i == 0 or stars[i - 1] > 0


func add_stars(i: int, n: int) -> void:
	stars[i] = maxi(stars[i], n)
	store()
