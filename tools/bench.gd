extends SceneTree
## 計算の速さを測る: godot --headless --path . -s tools/bench.gd
## test/fixtures/python_reference.json の手牌を使う。

func _init() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://test/fixtures/python_reference.json"))
	var hands13: Array[PackedInt32Array] = []
	var hands14: Array[PackedInt32Array] = []
	var all: Array[PackedInt32Array] = []
	for c in data.shanten:
		if c.three:
			continue
		var t := RiichiTiles.mpsz_to_34(c.tiles)
		all.append(t)
		var n := RiichiTiles.count(t)
		if n == 13:
			hands13.append(t)
		elif n == 14:
			hands14.append(t)
	var t0 := Time.get_ticks_usec()
	for t in all:
		RiichiShanten.calculate(t)
	var us_shanten := float(Time.get_ticks_usec() - t0) / all.size()
	t0 = Time.get_ticks_usec()
	var n_u := mini(hands13.size(), 300)
	for i in n_u:
		RiichiWaits.get_ukeire(hands13[i])
	var us_ukeire := float(Time.get_ticks_usec() - t0) / n_u
	t0 = Time.get_ticks_usec()
	var n_d := mini(hands14.size(), 100)
	for i in n_d:
		RiichiWaits.get_discard_candidates(hands14[i])
	var us_disc := float(Time.get_ticks_usec() - t0) / n_d
	# 順子が重なる清一色系は分解の枝が多く、最も重い
	var heavy := ["11223344556677m", "11123456789999m", "22334455667788p", "1122335566778p9p"]
	t0 = Time.get_ticks_usec()
	for mpsz in heavy:
		RiichiWaits.get_discard_candidates(RiichiTiles.mpsz_to_34(mpsz))
	var us_heavy := float(Time.get_ticks_usec() - t0) / heavy.size()
	print("shanten: %.1f us/手 (%d手)" % [us_shanten, all.size()])
	print("ukeire(13枚): %.2f ms/手 (%d手)" % [us_ukeire / 1000.0, n_u])
	print("discard_candidates(14枚): %.2f ms/手 (%d手)" % [us_disc / 1000.0, n_d])
	print("discard_candidates(清一色系): %.2f ms/手" % (us_heavy / 1000.0))
	quit()
