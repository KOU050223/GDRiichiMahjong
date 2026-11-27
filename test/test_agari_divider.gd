extends RiichiTestCase


func test_is_agari() -> void:
	assert_true(RiichiAgari.is_agari(h("123m456p789s11222z")))
	assert_false(RiichiAgari.is_agari(h("1111m2233p4455s66z")), "同種4枚は2対子と数えない")
	assert_true(RiichiAgari.is_agari(h("1133m5577p99s1122z")), "七対子")
	assert_true(RiichiAgari.is_agari(h("19m19p19s12345677z")), "国士無双")
	assert_false(RiichiAgari.is_agari(h("123m456p789s1123z")))
	assert_true(RiichiAgari.is_agari(h("11m")), "雀頭のみ")
	assert_false(RiichiAgari.is_agari(h("111m")), "雀頭なし")


func test_is_agari_with_open_sets() -> void:
	# 手牌 234p 55s ＋ 副露 123m, 777z, 1111p(カン)
	var t := h("123m1111234p55s777z")
	assert_true(RiichiAgari.is_agari(t, [[0, 1, 2], [33, 33, 33], [9, 9, 9, 9]]))
	assert_false(RiichiAgari.is_agari(t, [[0, 1, 2], [33, 33, 33]]))


func test_divide_multiple_interpretations() -> void:
	var r := RiichiHandDivider.divide_hand(h("111222333m456p77s"))
	assert_eq(r.size(), 2)
	assert_eq(r[0], [[0, 0, 0], [1, 1, 1], [2, 2, 2], [12, 13, 14], [24, 24]])
	assert_eq(r[1], [[0, 1, 2], [0, 1, 2], [0, 1, 2], [12, 13, 14], [24, 24]])


func test_divide_chiitoitsu_and_ryanpeikou() -> void:
	var r := RiichiHandDivider.divide_hand(h("112233m445566p77s"))
	assert_eq(r.size(), 2, "七対子と二盃口")
	var has_chiitoi := false
	for d in r:
		if d.size() == 7:
			has_chiitoi = true
	assert_true(has_chiitoi)


func test_divide_with_melds() -> void:
	var r := RiichiHandDivider.divide_hand(h("123m1111234p55s777z"), [[0, 1, 2], [33, 33, 33], [9, 9, 9, 9]])
	assert_eq(r, [[[0, 1, 2], [9, 9, 9, 9], [10, 11, 12], [22, 22], [33, 33, 33]]])


func test_divide_not_agari() -> void:
	assert_eq(RiichiHandDivider.divide_hand(h("123m456p789s1123z")), [])
