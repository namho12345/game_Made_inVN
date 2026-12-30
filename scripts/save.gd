extends RefCounted
## Lưu tiến trình và cài đặt vào user://save.cfg.
## Sao ghi theo mã màn (không theo số thứ tự) nên sau này chèn thêm màn vẫn giữ đúng tiến trình.

const Data = preload("res://scripts/data.gd")
const Heroes = preload("res://scripts/heroes.gd")
const Spells = preload("res://scripts/spells.gd")
const Levels = preload("res://scripts/levels.gd")
const Feats = preload("res://scripts/feats.gd")
const Keep = preload("res://scripts/keep.gd")
static var path := "user://save.cfg"

## Điểm nâng cấp thêm khi thắng mức Khó của một màn lần đầu.
const HARD_POINT := 1
## Điểm nâng cấp cho mỗi ngày thắng thử thách.
const DARE_POINT := 1

## Mã màn -> số sao cao nhất.
var stars := {}
var last_level := 0
## Mã tướng -> bậc ba kỹ năng. Điểm còn lại không ghi vào tệp mà tính lại từ số sao, mức Khó và thành tựu (xem earned), nên không cày lại màn cũ để lấy thêm được.
var ranks := {}
## Mã chiêu -> [nhánh, bậc], chỉ ghi chiêu đã nâng. Tiêu chung điểm với tướng.
var spells := {}
## Hai tướng chọn gần nhất.
var heroes := ["phong", "nguyet"]
var sfx_vol := 0.8
var music_vol := 0.6
## Tắt hết âm thanh bằng nút loa trong trận hoặc phím M; hai mức âm lượng ở trên vẫn giữ nguyên.
var mute := false
## Mức đồ hoạ trong gfx.gd, -1 là Tự động. gfx_auto: mức Tự động đã dò được cho máy này, -1 là chưa dò. gfx_top: cao hơn mức này thì máy giật.
var gfx := -1
var gfx_auto := -1
var gfx_top := 3
## Các mục tự chỉnh khi gfx bằng 4 (xem gfx.gd).
var gfx_own := {}
## Điện thoại: 60 hình/giây thay vì 30, mượt hơn nhưng nóng máy.
var fps := 30
var shake := true
## Rung máy điện thoại lúc thiên thạch rơi, trùm ra, trùm gục, quái lọt thành.
var buzz := true
var full := false
## "vi", "en", hoặc "" là theo ngôn ngữ máy.
var lang := ""
## Đã xem xong hướng dẫn ở màn 1.
var taught := false
## Mã màn -> đã thắng ở mức Khó. Mã màn -> đợt xa nhất ở chế độ Vô tận. Mã quái -> đã gặp (cho sổ tay quái).
var hard := {}
var best := {}
var seen := {}
## Thành tựu đã đạt, và số liệu để tính thành tựu (xem feats.gd). kills = -1: tệp lưu có từ trước khi có thành tựu.
var feats := {}
var kills := 0
## Loại trùm -> số lần giết. Mã màn -> đã thắng không mất mạng. Mã tướng -> đã thắng cùng. Nhánh trụ -> đã xây. Việc làm một lần -> đã làm.
var bosses := {}
var clean := {}
var won_with := {}
var forms := {}
var deeds := {}
## Mã màn -> bộ nhà và chiêu người chơi chọn lần gần nhất ở màn đó (xem Levels.kit).
var kits := {}
## Thử thách của hôm nay (xem dare.gd), và ngày -> đã thắng thử thách ngày đó.
var dare := {}
var dares := {}
## Săn trùm: một lượt hạ được nhiều nhất mấy con, và hạ đủ nhanh nhất trong bao nhiêu giây (0 là chưa hạ đủ).
var hunt := {"n": 0, "t": 0}
## Số thứ tự vùng -> đã xem lời mở đầu.
var visited := {}
## Ván đang đánh dở (xem keep.gd), rỗng nếu không có. Nằm ở tệp riêng, xem battle_path.
var battle := {}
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
		kills = -1
		return
	var c := ConfigFile.new()
	if not enabled:
		return
	if c.load(path) == OK and c.has_section("tien_trinh"):
		_copy(path, path + ".truoc")
	else:
		if FileAccess.file_exists(path):   # tệp hỏng: giữ lại một bản trước khi ghi đè
			_copy(path, path + ".hong")
		c = ConfigFile.new()
		if c.load(path + ".truoc") != OK:   # lấy lại tiến trình của lần mở game trước
			return
	battle = _read_battle()
	var s = c.get_value("tien_trinh", "sao", stars)
	if s is Dictionary:
		for id in s:
			stars[str(id)] = clampi(_int(s[id]), 0, 3)
	elif s is Array:
		# file lưu cũ ghi theo số thứ tự bản đồ, nay là các màn trùm vẽ tay
		for i in Levels.count():
			var k: int = Levels.get_level(i).made
			if k >= 0 and k < s.size():
				stars[Levels.get_level(i).id] = clampi(_int(s[k]), 0, 3)
	last_level = maxi(0, Levels.index_of(str(c.get_value("tien_trinh", "man_gan_nhat", ""))))
	var hs = c.get_value("tien_trinh", "tuong", heroes)
	if hs is Array:
		heroes = Heroes.clean_pick(hs, total_stars())
	var rk = c.get_value("tien_trinh", "ky_nang", {})
	if rk is Dictionary:
		for id in rk:
			if Heroes.HEROES.has(id) and rk[id] is Array and rk[id].size() == 3:
				ranks[id] = range(3).map(func(i): return clampi(_int(rk[id][i]), 1 if i == 0 else 0, Heroes.SKILL_MAX))
	var sp = c.get_value("tien_trinh", "chieu", {})
	if sp is Dictionary:
		for id in sp:
			if Spells.LIST.has(id) and sp[id] is Array and sp[id].size() == 2 and _int(sp[id][1]) > 0:
				spells[id] = [clampi(_int(sp[id][0]), 0, 1), mini(_int(sp[id][1]), Spells.MAX)]
	# phải đọc hai thứ này trước khi soát điểm ở dưới, vì chúng cho thêm điểm
	hard = _dict(c, "muc_kho")
	feats = _dict(c, "thanh_tuu")
	dares = _dict(c, "thu_thach_da_thang")
	if points() < 0:
		ranks = {}   # tệp hỏng hoặc bị sửa tay: trả lại hết điểm
		spells = {}
	sfx_vol = clampf(float(c.get_value("cai_dat", "am_thanh", sfx_vol)), 0.0, 1.0)
	music_vol = clampf(float(c.get_value("cai_dat", "nhac_nen", music_vol)), 0.0, 1.0)
	mute = bool(c.get_value("cai_dat", "tat_tieng", mute))
	gfx = clampi(_int(c.get_value("cai_dat", "do_hoa", gfx)), -1, 4)
	var own = c.get_value("cai_dat", "do_hoa_rieng", {})
	gfx_own = own if own is Dictionary else {}
	gfx_auto = clampi(_int(c.get_value("cai_dat", "do_hoa_tu_dong", gfx_auto)), -1, 3)
	gfx_top = clampi(_int(c.get_value("cai_dat", "do_hoa_tran", gfx_top)), 0, 3)
	fps = _int(c.get_value("cai_dat", "so_hinh", 60 if c.get_value("cai_dat", "60_hinh", false) else 30))   # bản cũ chỉ có nút bật 60
	if not fps in [30, 60, 120]:
		fps = 30
	shake = bool(c.get_value("cai_dat", "rung_man_hinh", shake))
	buzz = bool(c.get_value("cai_dat", "rung_may", buzz))
	lang = str(c.get_value("cai_dat", "ngon_ngu", lang))
	if not lang in ["vi", "en"]:
		lang = ""
	full = bool(c.get_value("cai_dat", "toan_man_hinh", full))
	# người đã chơi từ bản cũ thì khỏi dạy lại
	taught = bool(c.get_value("tien_trinh", "da_huong_dan", total_stars() > 0))
	best = _counts(c, "vo_tan")
	seen = _dict(c, "da_gap")
	kills = maxi(-1, _int(c.get_value("tien_trinh", "so_quai", -1)))
	bosses = _counts(c, "so_trum")
	clean = _dict(c, "khong_mat_mang")
	won_with = _dict(c, "tuong_da_thang")
	forms = _dict(c, "nhanh_da_xay")
	deeds = _dict(c, "viec_da_lam")
	visited = _dict(c, "vung_da_vao")
	kits = _dict(c, "bo_nha")
	dare = _dict(c, "thu_thach")
	var hu := _counts(c, "san_trum")
	hunt = {"n": int(hu.get("n", 0)), "t": int(hu.get("t", 0))}


func _dict(c: ConfigFile, key: String) -> Dictionary:
	var q = c.get_value("tien_trinh", key, {})
	return q if q is Dictionary else {}


## Như trên, nhưng giá trị là số đếm.
func _counts(c: ConfigFile, key: String) -> Dictionary:
	var q := _dict(c, key)
	for k in q:
		q[k] = maxi(0, _int(q[k]))
	return q


## Tệp bị sửa hỏng thì chỗ đáng lẽ là số có thể là thứ khác.
static func _int(v) -> int:
	return int(v) if v is int or v is float else 0


func store() -> void:
	if not enabled or trial:
		return
	var c := ConfigFile.new()
	c.set_value("tien_trinh", "sao", stars)
	c.set_value("tien_trinh", "man_gan_nhat", Levels.get_level(last_level).id)
	c.set_value("tien_trinh", "tuong", heroes)
	c.set_value("tien_trinh", "ky_nang", ranks)
	c.set_value("tien_trinh", "chieu", spells)
	c.set_value("cai_dat", "am_thanh", sfx_vol)
	c.set_value("cai_dat", "nhac_nen", music_vol)
	c.set_value("cai_dat", "tat_tieng", mute)
	c.set_value("cai_dat", "do_hoa", gfx)
	c.set_value("cai_dat", "do_hoa_tu_dong", gfx_auto)
	c.set_value("cai_dat", "do_hoa_tran", gfx_top)
	c.set_value("cai_dat", "do_hoa_rieng", gfx_own)
	c.set_value("cai_dat", "so_hinh", fps)
	c.set_value("cai_dat", "rung_man_hinh", shake)
	c.set_value("cai_dat", "rung_may", buzz)
	c.set_value("cai_dat", "toan_man_hinh", full)
	c.set_value("cai_dat", "ngon_ngu", lang)
	c.set_value("tien_trinh", "da_huong_dan", taught)
	c.set_value("tien_trinh", "muc_kho", hard)
	c.set_value("tien_trinh", "vo_tan", best)
	c.set_value("tien_trinh", "da_gap", seen)
	c.set_value("tien_trinh", "thanh_tuu", feats)
	c.set_value("tien_trinh", "so_quai", kills)
	c.set_value("tien_trinh", "so_trum", bosses)
	c.set_value("tien_trinh", "khong_mat_mang", clean)
	c.set_value("tien_trinh", "tuong_da_thang", won_with)
	c.set_value("tien_trinh", "nhanh_da_xay", forms)
	c.set_value("tien_trinh", "viec_da_lam", deeds)
	c.set_value("tien_trinh", "vung_da_vao", visited)
	c.set_value("tien_trinh", "bo_nha", kits)
	c.set_value("tien_trinh", "thu_thach", dare)
	c.set_value("tien_trinh", "thu_thach_da_thang", dares)
	c.set_value("tien_trinh", "san_trum", hunt)
	if c.save(path + ".tam") == OK:
		_move(path + ".tam", path)


## Ghi ra tệp tạm rồi mới đổi tên đè lên tệp thật: đang ghi mà máy tắt hay app bị đóng thì tệp cũ vẫn còn nguyên.
static func _move(from: String, to: String) -> void:
	DirAccess.rename_absolute(ProjectSettings.globalize_path(from), ProjectSettings.globalize_path(to))


static func _copy(from: String, to: String) -> void:
	DirAccess.copy_absolute(ProjectSettings.globalize_path(from), ProjectSettings.globalize_path(to))


# ---------------------------------------------------------------- ván đang đánh dở

static func battle_path() -> String:
	return path.get_basename() + "_van.dat"


## Giữ ván q để lần sau chơi tiếp. Mỗi lúc chỉ có một ván.
func keep_battle(q: Dictionary) -> void:
	battle = q
	if not enabled or trial:
		return
	var raw := var_to_bytes(q)
	var f := FileAccess.open(battle_path() + ".tam", FileAccess.WRITE)
	if f == null:
		return
	# 16 byte đầu để biết tệp còn nguyên vẹn
	var ok := f.store_buffer(_sum(raw)) and f.store_buffer(raw)
	f.close()
	if ok:
		_move(battle_path() + ".tam", battle_path())


func drop_battle() -> void:
	battle = {}
	if enabled and not trial and FileAccess.file_exists(battle_path()):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(battle_path()))


## Tệp hỏng, hoặc ván của bản game cũ không còn khớp thì coi như không có.
static func _read_battle() -> Dictionary:
	var all := FileAccess.get_file_as_bytes(battle_path()) if FileAccess.file_exists(battle_path()) else PackedByteArray()
	var raw := all.slice(16)
	if raw.is_empty() or all.slice(0, 16) != _sum(raw):
		return {}
	var q = bytes_to_var(raw)
	return q if q is Dictionary and Keep.usable(q) else {}


static func _sum(raw: PackedByteArray) -> PackedByteArray:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_MD5)
	h.update(raw)
	return h.finish()


## Màn của ván đang đánh dở, -1 nếu không có.
func battle_level() -> int:
	return -1 if battle.is_empty() else Levels.index_of(battle.id)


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


## Thắng mức Khó. Lần đầu ở mỗi màn được thêm điểm nâng cấp; trả về số điểm vừa nhận.
func win_hard(i: int) -> int:
	var more := 0 if hard_won(i) else HARD_POINT
	hard[Levels.get_level(i).id] = true
	store()
	return more


func best_of(i: int) -> int:
	return int(best.get(Levels.get_level(i).id, 0))


func add_best(i: int, wave: int) -> void:
	if wave > best_of(i):
		best[Levels.get_level(i).id] = wave
		store()


## Thắng thử thách của ngày day. Mỗi ngày chỉ được điểm một lần; trả về số điểm vừa nhận.
func win_dare(day: String) -> int:
	var more := 0 if dares.has(day) else DARE_POINT
	dares[day] = true
	store()
	return more


## Săn trùm: lượt này đã hạ n con; sec là số giây đã đánh nếu vừa hạ đủ.
func add_hunt(n: int, sec := 0) -> void:
	hunt.n = maxi(hunt.n, n)
	if sec > 0 and (hunt.t == 0 or sec < hunt.t):
		hunt.t = sec
	store()


## Đếm quái đã giết. Không ghi tệp ngay: hết ván hoặc rời màn mới ghi.
func slay(kind: String, boss: bool) -> void:
	kills += 1
	if boss:
		bosses[kind] = int(bosses.get(kind, 0)) + 1


## Vùng này đã từng vào chưa: đã xem lời mở đầu, hoặc đã thắng màn nào trong vùng.
func been_to(region: int) -> bool:
	return visited.has(str(region)) or Levels.regions()[region].levels.any(func(i): return stars_of(i) > 0)


func visit(region: int) -> void:
	visited[str(region)] = true
	store()


## Gặp loại quái này lần đầu thì ghi vào sổ tay.
func meet(kind: String) -> void:
	if not seen.has(kind):
		seen[kind] = true
		store()


# ---------------------------------------------------------------- kỹ năng tướng

func ranks_of(id: String) -> Array:
	return ranks.get(id, [1, 0, 0]).duplicate()


## Tổng điểm nâng cấp đã nhận: mỗi sao một điểm, mỗi màn thắng mức Khó thêm HARD_POINT, mỗi ngày thắng thử thách thêm DARE_POINT, và điểm thưởng của thành tựu.
func earned() -> int:
	return total_stars() + Feats.bonus(feats) + DARE_POINT * dares.size() + HARD_POINT * range(Levels.count()).filter(hard_won).size()


## Điểm nâng cấp chưa dùng.
func points() -> int:
	var used := 0
	for r in ranks.values():
		used += Heroes.cost(r)
	for q in spells.values():
		used += Spells.cost(q[1])
	return earned() - used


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


## Đã chơi tới màn mở chiêu này chưa.
func spell_open(id: String) -> bool:
	return Data.ABIL[id].from <= open_count()


## Bậc đang có của nhánh i ở chiêu id.
func spell_rank(id: String, i: int) -> int:
	return spells[id][1] if spells.has(id) and spells[id][0] == i else 0


## Đã theo nhánh kia thì phải đặt lại mới đổi được.
func can_train(id: String, i: int) -> bool:
	var r := spell_rank(id, i)
	return spell_open(id) and (r > 0 or not spells.has(id)) and r < Spells.MAX and points() >= r + 1


## Chọn nhánh i cho chiêu id, hoặc nâng nhánh đang theo thêm một bậc.
func train(id: String, i: int) -> bool:
	if not can_train(id, i):
		return false
	spells[id] = [i, spell_rank(id, i) + 1]
	store()
	return true


func reset_spell(id: String) -> void:
	spells.erase(id)
	store()


## Đã chơi tới màn có loại trụ này chưa.
func tower_open(kind: String) -> bool:
	for i in open_count():
		if Levels.get_level(i).towers.has(kind):
			return true
	return false
