extends RefCounted
## Ngôn ngữ của game. Chữ gốc viết thẳng bằng tiếng Việt trong code và cũng là khóa tra; bản tiếng Anh nằm ở lang/en.po.
## Câu nào hiện lên màn hình thì bọc Lang.t("..."), kể cả câu mẫu có %d, %s: dịch câu mẫu trước rồi mới điền số.
## Nhãn và nút của Godot tự dịch chữ nguyên câu, nên tên lấy từ data.gd đưa thẳng vào nhãn là được.

const EN := "res://lang/en.po"
const ALL := [["vi", "Tiếng Việt"], ["en", "English"]]

## Đang dùng tiếng nào.
static var now := "vi"
## Test đặt sẵn ngôn ngữ máy ở đây để chạy ở đâu cũng ra một kết quả.
static var machine := ""
static var _book: Translation


## want: "vi", "en", hoặc "" là theo ngôn ngữ máy (máy tiếng Việt thì tiếng Việt, còn lại tiếng Anh).
static func use(want: String) -> void:
	if want == "":
		want = "vi" if (machine if machine != "" else OS.get_locale_language()) == "vi" else "en"
	now = want
	if _book == null:
		_book = load(EN)
	TranslationServer.remove_translation(_book)
	if now == "en":
		TranslationServer.add_translation(_book)
	TranslationServer.set_locale(now)
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_title(t("Thành Lũy Cuối Cùng"))


static func t(s: String) -> String:
	return s if now == "vi" or s == "" else String(TranslationServer.translate(s))


## Số lẻ: tiếng Việt dùng dấu phẩy, tiếng Anh dùng dấu chấm.
static func num(x: float, digits := 2) -> String:
	var s := String.num(x, digits).trim_suffix(".0")
	return s.replace(".", ",") if now == "vi" else s
