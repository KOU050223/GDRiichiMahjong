extends Logger
## テスト中のスクリプトエラーを集める（Godot 4.5 以降の Logger を使う）。
## run_tests.gd が Logger クラスのあるときだけ読み込む。古い Godot では読み込まれない。

var _mutex := Mutex.new()
var _errors: PackedStringArray = []


func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
	if error_type == ERROR_TYPE_WARNING:
		return
	var msg := rationale if rationale != "" else code
	_mutex.lock()
	_errors.append("%s (%s:%d %s)" % [msg, file, line, function])
	_mutex.unlock()


func _log_message(_message: String, _error: bool) -> void:
	pass


func take() -> PackedStringArray:
	_mutex.lock()
	var out := _errors
	_errors = PackedStringArray()
	_mutex.unlock()
	return out
