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
## 実行時エラーの検出は Godot 4.5 以降のみ（Logger クラスが必要）。それより古い Godot ではアサーションだけで判定する。


func _init() -> void:
	# Logger は Godot 4.5 で追加された。古い Godot でも文法エラーにならないよう、別ファイルを動的に読み込む
	var catcher: Object = null
	if ClassDB.class_exists("Logger"):
		catcher = (load("res://test/error_catcher.gd") as GDScript).new()
		OS.call("add_logger", catcher)
	else:
		print("注意: Godot %s には Logger がないため、テスト中の実行時エラーは検出できません（4.5 以降で検出）\n" % Engine.get_version_info().string)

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
		_take(catcher)
		var script := load("res://test/" + f) as GDScript
		var load_errors := _take(catcher)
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
			_take(catcher)
			var tc := script.new() as RiichiTestCase
			if tc == null:
				failed += 1
				print("  FAIL ", name, " (RiichiTestCase を継承していません)")
				continue
			tc.set_current(name)
			tc.call(m)
			var messages: Array[String] = tc.failures.duplicate()
			for e in _take(catcher):
				messages.append("%s: 実行時エラー %s" % [name, e])
			if messages.is_empty():
				print("  PASS ", name)
			else:
				failed += 1
				print("  FAIL ", name)
				for msg in messages:
					print("       ", msg)

	if catcher != null:
		OS.call("remove_logger", catcher)
	print("\n%d / %d passed" % [total - failed, total])
	quit(1 if failed > 0 else 0)


func _take(catcher: Object) -> PackedStringArray:
	if catcher == null:
		return PackedStringArray()
	return catcher.call("take")
