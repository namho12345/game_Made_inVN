extends RefCounted
## Lưu tiến trình và cài đặt vào user://save.cfg.
## Sao ghi theo mã màn (không theo số thứ tự) nên sau này chèn thêm màn vẫn giữ đúng tiến trình.

const Data = preload("res://scripts/data.gd")
const Heroes = preload("res://scripts/heroes.gd")
const Levels = preload("res://scripts/levels.gd")
static var path := "user://save.cfg"

## Mã màn -> số sao cao nhất.
var stars := {}
var last_level := 0
## Mã tướng -> bậc ba kỹ năng. Điểm còn lại không ghi vào tệp mà tính từ số sao, nên không cày lại màn cũ để lấy thêm được.
var ranks := {}
## Hai tướng chọn gần nhất.
var heroes := ["phong", "nguyet"]
var sfx_vol := 0.8
var music_vol := 0.6
## Tắt hết âm thanh bằng nút loa trong trận hoặc phím M; hai mức âm lượng ở trên vẫn giữ nguyên.
var mute := false
## Đồ hoạ chất lượng cao: vẽ cảnh 3D lớn gấp rưỡi rồi thu lại. Card đồ hoạ yếu thì tắt.
var sharp := true
var shake := true
var full := false
## Đã xem xong hướng dẫn ở màn 1.
var taught := false
## Mã màn -> đã thắng ở mức Khó. Mã màn -> đợt xa nhất ở chế độ Vô tận. Mã quái -> đã gặp (cho sổ tay quái).
var hard := {}
var best := {}
var seen := {}
## Test tự động đặt false để không đè lên tiến trình thật.
static var enabled := true
## Chạy game kèm "-- --mo-het": mở mọi bản đồ và tướng để xem thử, không ghi đè tiến trình.
var trial := OS.get_cmdline_user_args().has("--mo-het")
## Thêm "--nhieu-vang": ván nào cũng có sẵn nhiều vàng để thử tháp. "--man=10": mở game là vào thẳng màn 10.
var rich := trial and OS.get_cmdline_user_args().has("--nhieu-vang")


## Màn (từ 0) cần vào thẳng khi chơi thử, -1 nếu không có.
func jump_to() -> int:
	for a in OS.get_cmdline_user_args():
		if trial and a.begins_with("--man="):
			return clampi(int(a.get_slice("=", 1)), 1, Levels.count()) - 1
	return -1


func _init() -> void:
	if trial:
		for i in Levels.count():
			stars[Levels.get_level(i).id] = 3
		taught = true
		for k in Data.ENEMIES:
			seen[k] = true
		return
	var c := ConfigFile.new()
	if not enabled or c.load(path) != OK:
		return
	var s = c.get_value("tien_trinh", "sao", stars)
	if s is Dictionary:
		for id in s:
			stars[str(id)] = clampi(int(s[id]), 0, 3)
	elif s is Array:
		# file lưu cũ ghi theo số thứ tự bản đồ, nay là các màn trùm vẽ tay
		for i in Levels.count():
			var k: int = Levels.get_level(i).made
			if k >= 0 and k < s.size():
				stars[Levels.get_level(i).id] = clampi(int(s[k]), 0, 3)
	last_level = maxi(0, Levels.index_of(str(c.get_value("tien_trinh", "man_gan_nhat", ""))))
	var hs = c.get_value("tien_trinh", "tuong", heroes)
	if hs is Array:
		heroes = Heroes.clean_pick(hs, total_stars())
	var rk = c.get_value("tien_trinh", "ky_nang", {})
	if rk is Dictionary:
		for id in rk:
			if Heroes.HEROES.has(id) and rk[id] is Array and rk[id].size() == 3:
				ranks[id] = range(3).map(func(i): return clampi(int(rk[id][i]), 1 if i == 0 else 0, Heroes.SKILL_MAX))
	if points() < 0:
		ranks = {}   # tệp hỏng hoặc bị sửa tay: trả lại hết điểm
	sfx_vol = clampf(float(c.get_value("cai_dat", "am_thanh", sfx_vol)), 0.0, 1.0)
	music_vol = clampf(float(c.get_value("cai_dat", "nhac_nen", music_vol)), 0.0, 1.0)
	mute = bool(c.get_value("cai_dat", "tat_tieng", mute))
	sharp = bool(c.get_value("cai_dat", "sieu_net", sharp))
	shake = bool(c.get_value("cai_dat", "rung_man_hinh", shake))
	full = bool(c.get_value("cai_dat", "toan_man_hinh", full))
	# người đã chơi từ bản cũ thì khỏi dạy lại
	taught = bool(c.get_value("tien_trinh", "da_huong_dan", total_stars() > 0))
	hard = _dict(c, "muc_kho")
	best = _dict(c, "vo_tan")
	seen = _dict(c, "da_gap")


func _dict(c: ConfigFile, key: String) -> Dictionary:
	var q = c.get_value("tien_trinh", key, {})
	return q if q is Dictionary else {}


func store() -> void:
	if not enabled or trial:
		return
	var c := ConfigFile.new()
	c.set_value("tien_trinh", "sao", stars)
	c.set_value("tien_trinh", "man_gan_nhat", Levels.get_level(last_level).id)
	c.set_value("tien_trinh", "tuong", heroes)
	c.set_value("tien_trinh", "ky_nang", ranks)
	c.set_value("cai_dat", "am_thanh", sfx_vol)
	c.set_value("cai_dat", "nhac_nen", music_vol)
	c.set_value("cai_dat", "tat_tieng", mute)
	c.set_value("cai_dat", "sieu_net", sharp)
	c.set_value("cai_dat", "rung_man_hinh", shake)
	c.set_value("cai_dat", "toan_man_hinh", full)
	c.set_value("tien_trinh", "da_huong_dan", taught)
	c.set_value("tien_trinh", "muc_kho", hard)
	c.set_value("tien_trinh", "vo_tan", best)
	c.set_value("tien_trinh", "da_gap", seen)
	c.save(path)


func stars_of(i: int) -> int:
	return stars.get(Levels.get_level(i).id, 0)


## Số màn đang mở: mọi màn tới ngay sau màn xa nhất đã thắng.
func open_count() -> int:
	for i in range(Levels.count() - 1, -1, -1):
		if stars_of(i) > 0:
			return mini(i + 2, Levels.count())
	return 1


func total_stars() -> int:
	return stars.values().reduce(func(a, b): return a + b, 0)


func unlocked(i: int) -> bool:
	return i < open_count()


## Ghi kết quả thắng màn. Trả về số sao mới, cũng là số điểm kỹ năng vừa nhận.
func add_stars(i: int, n: int) -> int:
	var more := maxi(0, n - stars_of(i))
	stars[Levels.get_level(i).id] = maxi(stars_of(i), n)
	store()
	return more


## Thắng màn rồi mới mở mức Khó và chế độ Vô tận của màn đó.
func modes_open(i: int) -> bool:
	return stars_of(i) > 0


func hard_won(i: int) -> bool:
	return hard.has(Levels.get_level(i).id)


func win_hard(i: int) -> void:
	hard[Levels.get_level(i).id] = true
	store()


func best_of(i: int) -> int:
	return int(best.get(Levels.get_level(i).id, 0))


func add_best(i: int, wave: int) -> void:
	if wave > best_of(i):
		best[Levels.get_level(i).id] = wave
		store()


## Gặp loại quái này lần đầu thì ghi vào sổ tay.
func meet(kind: String) -> void:
	if not seen.has(kind):
		seen[kind] = true
		store()


# ---------------------------------------------------------------- kỹ năng tướng

func ranks_of(id: String) -> Array:
	return ranks.get(id, [1, 0, 0]).duplicate()


## Điểm kỹ năng chưa dùng.
func points() -> int:
	return total_stars() - ranks.values().reduce(func(a, r): return a + Heroes.cost(r), 0)


func can_raise(id: String, i: int) -> bool:
	var r: int = ranks_of(id)[i]
	return Heroes.unlocked(id, total_stars()) and r < Heroes.SKILL_MAX and points() >= r + 1


## Nâng kỹ năng thứ i của tướng lên một bậc.
func raise_skill(id: String, i: int) -> bool:
	if not can_raise(id, i):
		return false
	var r := ranks_of(id)
	r[i] += 1
	ranks[id] = r
	store()
	return true


## Trả lại toàn bộ điểm đã dùng cho một tướng.
func reset_skills(id: String) -> void:
	ranks.erase(id)
	store()
