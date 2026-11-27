extends RiichiTestCase


func s(mpsz: String) -> int:
	return RiichiShanten.calculate(h(mpsz))


func test_agari_and_tenpai() -> void:
	assert_eq(s("123m456p789s11222z"), -1)
	assert_eq(s("123m456p789s1122z"), 0)
	assert_eq(s("123m456p789s1z"), 0, "10枚＝1副露、単騎")


func test_regular_shanten() -> void:
	assert_eq(s("123m456p78s123467z"), 3)
	assert_eq(s("13579m13579p135s"), 4)
	assert_eq(s("147m258p369s1234z"), 6)


func test_chiitoitsu_separate_from_regular() -> void:
	var t := h("1199m1199p1199s1z")
	assert_eq(RiichiShanten.chiitoitsu(t), 0)
	assert_eq(RiichiShanten.regular(t), 3)
	assert_eq(RiichiShanten.calculate(t), 0)
	assert_eq(RiichiShanten.calculate(t, false), 3, "七対子なしなら通常形")


func test_chiitoitsu_four_of_a_kind_is_not_two_pairs() -> void:
	# 対子は 1m,2p,3p,4s,5s の5組（1111m は1組扱い）、種類6 → 6-5+(7-6) = 2
	assert_eq(RiichiShanten.chiitoitsu(h("1111m2233p4455s6z")), 2)


func test_kokushi_separate_from_regular() -> void:
	var t := h("19m19p19s1234567z")
	assert_eq(RiichiShanten.kokushi(t), 0)
	assert_eq(RiichiShanten.calculate(t), 0)
	assert_true(RiichiShanten.calculate(t, true, false) > 0, "国士なしならテンパイではない")
	assert_eq(RiichiShanten.kokushi(h("119m19p19s1234567z")), -1)


func test_with_open_melds() -> void:
	assert_eq(s("123m45p"), 0, "7枚＝2副露")
	assert_eq(s("11m"), -1, "雀頭のみ＝4副露後の和了")
	assert_eq(s("1m"), 0)
	assert_eq(s("1m2p"), 0, "どちらかを重ねれば雀頭")


func test_stg_two_suit_hands() -> void:
	# 萬子・筒子だけの手でも成立すること
	assert_eq(s("123456789m11p"), -1, "11枚の和了形")
	assert_eq(s("1234567m123456p"), 0, "7m単騎")
	assert_eq(s("11122233m444556p"), 0)


func test_waiting_on_fifth_tile_is_not_tenpai() -> void:
	# 1111m のみの単騎待ちは5枚目がないのでテンパイではない
	assert_eq(s("1111m"), 1)
	assert_eq(s("1111z"), 1)


func test_invalid_inputs() -> void:
	assert_eq(s("123m"), RiichiShanten.INVALID, "3の倍数")
	assert_eq(s("123456789m123456p"), RiichiShanten.INVALID, "15枚")
	assert_eq(RiichiShanten.calculate(PackedInt32Array([1, 2])), RiichiShanten.INVALID, "長さ不正")


func test_three_player() -> void:
	var t := h("1111m111122233z")
	assert_eq(RiichiShanten.regular(t), 1)
	assert_eq(RiichiShanten.regular(t, true), 2)
	assert_eq(RiichiShanten.regular(h("2m11122z"), true), RiichiShanten.INVALID)
