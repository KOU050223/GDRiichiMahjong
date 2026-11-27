extends SceneTree
## ヘッドレス実行用テストランナー。
##   godot --headless --path . -s test/run_tests.gd
## 終了コード: 0 = 全件成功, 1 = 失敗あり
##
## 次の場合も FAIL として数える:
##   - テスト中に実行時エラー（null 参照・存在しないキーなど）が出た
##     （GDScript はエラーの時点で関数を抜けるだけなので、OS.add_logger でエラーを拾う）
##   - テストファイルが読み込めない（文法エラーなど）
##   - RiichiTestCase を継承していない / test_ メソッドが1つもない
##   - テストファイルが1つも見つからない


class _ErrorCatcher extends Logger:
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


func _init() -> void:
	var catcher := _ErrorCatcher.new()
	OS.add_logger(catcher)

	var dir := DirAccess.open("res://test")
	var files := PackedStringArray()
	for f in dir.get_files():
		if f.begins_with("test_") and f.ends_with(".gd") and f != "test_case.gd":
			files.append(f)
	files.sort()

	var total := 0
	var failed := 0
	if files.is_empty():
		print("  FAIL テストファイルが見つかりません")
		failed += 1

	for f in files:
		var label := f.get_basename()
		catcher.take()
		var script := load("res://test/" + f) as GDScript
		var load_errors := catcher.take()
		if script == null or not script.can_instantiate():
			total += 1
			failed += 1
			print("  FAIL ", label, " (読み込めません)")
			for e in load_errors:
				print("       ", e)
			continue

		var methods := PackedStringArray()
		for m in script.get_script_method_list():
			if String(m.name).begins_with("test_") and not methods.has(m.name):
				methods.append(m.name)
		if methods.is_empty():
			total += 1
			failed += 1
			print("  FAIL ", label, " (test_ メソッドがありません)")
			continue

		for m in methods:
			total += 1
			var name := "%s::%s" % [label, m]
			catcher.take()
			var tc := script.new() as RiichiTestCase
			if tc == null:
				failed += 1
				print("  FAIL ", name, " (RiichiTestCase を継承していません)")
				continue
			tc.set_current(name)
			tc.call(m)
			var messages: Array[String] = tc.failures.duplicate()
			for e in catcher.take():
				messages.append("%s: 実行時エラー %s" % [name, e])
			if messages.is_empty():
				print("  PASS ", name)
			else:
				failed += 1
				print("  FAIL ", name)
				for msg in messages:
					print("       ", msg)

	OS.remove_logger(catcher)
	print("\n%d / %d passed" % [total - failed, total])
	quit(1 if failed > 0 else 0)
