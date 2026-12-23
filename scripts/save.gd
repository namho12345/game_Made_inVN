extends RefCounted
## Lưu tiến trình và cài đặt vào user://save.cfg.
## Sao ghi theo mã màn (không theo số thứ tự) nên sau này chèn thêm màn vẫn giữ đúng tiến trình.

const Levels = preload("res://scripts/levels.gd")
static var path := "user://save.cfg"

## Mã màn -> số sao cao nhất.
var stars := {}
var last_level := 0
var sfx_vol := 0.8
var music_vol := 0.6
var shake := true
## Test tự động đặt false để không đè lên tiến trình thật.
static var enabled := true


func _init() -> void:
	var c := ConfigFile.new()
	if not enabled or c.load(path) != OK:
		return
	var s = c.get_value("tien_trinh", "sao", stars)
	if s is Dictionary:
		for id in s:
			stars[str(id)] = clampi(int(s[id]), 0, 3)
	elif s is Array:
		# file lưu cũ chỉ có ba bản đồ, nay là ba màn trùm vẽ tay
		for i in Levels.count():
			var k: int = Levels.get_level(i).made
			if k >= 0 and k < s.size():
				stars[Levels.get_level(i).id] = clampi(int(s[k]), 0, 3)
	last_level = maxi(0, Levels.index_of(str(c.get_value("tien_trinh", "man_gan_nhat", ""))))
	sfx_vol = clampf(float(c.get_value("cai_dat", "am_thanh", sfx_vol)), 0.0, 1.0)
	music_vol = clampf(float(c.get_value("cai_dat", "nhac_nen", music_vol)), 0.0, 1.0)
	shake = bool(c.get_value("cai_dat", "rung_man_hinh", shake))


func store() -> void:
	if not enabled:
		return
	var c := ConfigFile.new()
	c.set_value("tien_trinh", "sao", stars)
	c.set_value("tien_trinh", "man_gan_nhat", Levels.get_level(last_level).id)
	c.set_value("cai_dat", "am_thanh", sfx_vol)
	c.set_value("cai_dat", "nhac_nen", music_vol)
	c.set_value("cai_dat", "rung_man_hinh", shake)
	c.save(path)


func stars_of(i: int) -> int:
	return stars.get(Levels.get_level(i).id, 0)


## Số màn đang mở: mọi màn tới ngay sau màn xa nhất đã thắng.
func open_count() -> int:
	for i in range(Levels.count() - 1, -1, -1):
		if stars_of(i) > 0:
			return mini(i + 2, Levels.count())
	return 1


func unlocked(i: int) -> bool:
	return i < open_count()


func add_stars(i: int, n: int) -> void:
	stars[Levels.get_level(i).id] = maxi(stars_of(i), n)
	store()
