extends RiichiTestCase


func test_tanki_wait() -> void:
	assert_eq(RiichiWaits.get_waits(h("123m456p789s1112z")), [28], "2z単騎")


func test_ryanmen_wait() -> void:
	assert_eq(RiichiWaits.get_waits(h("23m456p789s11122z")), [0, 3])


func test_nobetan_and_complex() -> void:
	assert_eq(RiichiWaits.get_waits(h("1234m")), [0, 3])
	assert_eq(RiichiWaits.get_waits(h("1112345678999m")), [0, 1, 2, 3, 4, 5, 6, 7, 8], "九蓮宝燈")


func test_waits_exclude_tiles_all_in_hand() -> void:
	# 1111m の1m単騎は5枚目がないので待ちにならない（シャンテン数も 1）
	var t := h("1111m234p567s789s")
	assert_eq(RiichiWaits.get_waits(t), [])
	assert_eq(RiichiShanten.calculate(t), 1)


func test_not_tenpai_has_no_waits() -> void:
	assert_eq(RiichiWaits.get_waits(h("147m258p369s1234z")), [])


func test_ukeire_counts_hand_and_visible() -> void:
	var t := h("23m456p789s11122z")
	var visible := RiichiTiles.mpsz_to_34("114m")
	var u := RiichiWaits.get_ukeire(t, visible)
	assert_eq(u.shanten, 0)
	assert_eq(u.tiles, [0, 3])
	assert_eq(u.remaining, [2, 3], "1m: 4-0-2, 4m: 4-0-1")
	assert_eq(u.total, 5)


func test_ukeire_subtracts_own_tiles() -> void:
	var u := RiichiWaits.get_ukeire(h("123m456p789s1112z"))
	assert_eq(u.tiles, [28])
	assert_eq(u.remaining, [3])


func test_ukeire_one_shanten() -> void:
	var u := RiichiWaits.get_ukeire(h("123m456p13s589s11z"))
	assert_eq(u.shanten, 1)
	assert_eq(u.tiles, [19, 21, 24], "2s 4s 7s")
	assert_eq(u.total, 12)


func test_discard_candidates() -> void:
	var c := RiichiWaits.get_discard_candidates(h("123m456p789s11122z"))
	assert_eq(c[0].shanten, 0, "和了形から1枚切るとテンパイ")
	# 1m切り（23m で 1m4m 待ち＝4+4枚）が受け入れ最大。同枚数なら牌インデックスの小さい順
	assert_eq(c[0].discard, 0)
	assert_eq(c[0].total, 8)
	for cand in c:
		assert_true(cand.shanten >= c[0].shanten)
