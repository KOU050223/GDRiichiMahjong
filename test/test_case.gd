class_name RiichiTestCase
extends RefCounted
## 依存ゼロの最小テスト基底クラス。test_ で始まるメソッドが実行される。

var failures: Array[String] = []
var _current := ""


func set_current(name: String) -> void:
	_current = name


func fail(msg: String) -> void:
	failures.append("%s: %s" % [_current, msg])


func assert_eq(actual, expected, msg: String = "") -> void:
	if not _equals(actual, expected):
		fail("期待値 %s / 実際 %s %s" % [var_to_str(expected), var_to_str(actual), msg])


func assert_true(cond: bool, msg: String = "") -> void:
	if not cond:
		fail("true であるべき %s" % msg)


func assert_false(cond: bool, msg: String = "") -> void:
	if cond:
		fail("false であるべき %s" % msg)


## MPSZ文字列 → 34種配列（テスト用の短縮）
func h(mpsz: String) -> PackedInt32Array:
	var r := RiichiTiles.parse_mpsz(mpsz)
	if not r.ok:
		fail("テスト入力が不正: %s (%s)" % [mpsz, r.error])
	return r.tiles_34


static func _equals(a, b) -> bool:
	# PackedInt32Array と Array[int] を同一視して比較する
	if (a is Array or a is PackedInt32Array) and (b is Array or b is PackedInt32Array):
		if a.size() != b.size():
			return false
		for i in a.size():
			if not _equals(a[i], b[i]):
				return false
		return true
	if a is Dictionary and b is Dictionary:
		if a.size() != b.size():
			return false
		for k in a:
			if not b.has(k) or not _equals(a[k], b[k]):
				return false
		return true
	# JSON 由来の数値は float になるので int と数値として比較する
	if (a is int or a is float) and (b is int or b is float):
		return a == b
	return typeof(a) == typeof(b) and a == b
