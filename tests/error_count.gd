extends Logger
## Lỗi script không làm Godot thoát với mã lỗi, nên test phải tự đếm: gọi OS.add_logger() ngay đầu bài test rồi xem `n`.

var n := 0
var _lock := Mutex.new()


func _log_error(_fn: String, file: String, line: int, code: String, why: String, _ed: bool, type: int, _bt: Array[ScriptBacktrace]) -> void:
	if type == Logger.ERROR_TYPE_WARNING:
		return
	_lock.lock()
	n += 1
	var k := n
	_lock.unlock()
	if k <= 8:
		print("HỎNG: lỗi %s:%d %s %s" % [file, line, code, why])


func _log_message(_m: String, _e: bool) -> void:
	pass
