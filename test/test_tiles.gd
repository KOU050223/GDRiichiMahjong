extends RiichiTestCase


func test_mpsz_to_34_basic() -> void:
	var t := RiichiTiles.mpsz_to_34("123m456p789s1234567z")
	assert_eq(RiichiTiles.count(t), 16)
	assert_eq(t[0], 1)
	assert_eq(t[12], 1)   # 4p
	assert_eq(t[26], 1)   # 9s
	assert_eq(t[33], 1)   # 中


func test_aka_is_counted_as_five() -> void:
	var r := RiichiTiles.parse_mpsz("055m0p")
	assert_true(r.ok)
	assert_eq(r.tiles_34[4], 3)
	assert_eq(r.tiles_34[13], 1)
	assert_eq(r.aka, [1, 1, 0])


func test_roundtrip_34() -> void:
	for s in ["123m456p789s11222z", "19m19p19s1234567z", "1112345678999m", "4506m"]:
		var r := RiichiTiles.parse_mpsz(s)
		assert_eq(RiichiTiles.to_mpsz(r.tiles_34, r.aka), s, s)


func test_roundtrip_136_with_aka() -> void:
	var ids := RiichiTiles.mpsz_to_136("0m55m0p0s", true)
	assert_true(RiichiTiles.FIVE_RED_MAN in ids)
	assert_true(RiichiTiles.FIVE_RED_PIN in ids)
	assert_true(RiichiTiles.FIVE_RED_SOU in ids)
	assert_eq(RiichiTiles.count_aka(ids), 3)
	assert_eq(RiichiTiles.tiles_136_to_mpsz(ids, true), "550m0p0s")
	assert_eq(RiichiTiles.tiles_136_to_mpsz(ids, false), "555m5p5s")


func test_136_four_fives_without_red_marker() -> void:
	var ids := RiichiTiles.mpsz_to_136("5555m", true)
	assert_eq(RiichiTiles.from_136(ids)[4], 4, "4枚とも5mであること")


func test_136_ids_are_unique() -> void:
	var ids := RiichiTiles.mpsz_to_136("1111m2222p", false)
	var seen := {}
	for i in ids:
		assert_false(seen.has(i), "ID重複 %d" % i)
		seen[i] = true


func test_invalid_inputs() -> void:
	assert_false(RiichiTiles.parse_mpsz("11111m").ok, "同種5枚")
	assert_false(RiichiTiles.parse_mpsz("5550m55m").ok, "赤込みで5枚")
	assert_false(RiichiTiles.parse_mpsz("123x").ok, "不正文字")
	assert_false(RiichiTiles.parse_mpsz("123").ok, "接尾辞なし")
	assert_false(RiichiTiles.parse_mpsz("8z").ok, "8z")
	assert_false(RiichiTiles.parse_mpsz("0z").ok, "0z")
	assert_false(RiichiTiles.parse_mpsz("m").ok, "数字なし")
	assert_eq(RiichiTiles.mpsz_to_34("11111m").size(), 0)


func test_index_string() -> void:
	assert_eq(RiichiTiles.index_to_string(0), "1m")
	assert_eq(RiichiTiles.index_to_string(13), "5p")
	assert_eq(RiichiTiles.index_to_string(33), "7z")
	assert_eq(RiichiTiles.string_to_index("9s"), 26)
	assert_eq(RiichiTiles.string_to_index("0p"), 13)
	assert_eq(RiichiTiles.string_to_index("12m"), -1)


func test_classification() -> void:
	assert_true(RiichiTiles.is_terminal(0))
	assert_true(RiichiTiles.is_terminal(17))
	assert_false(RiichiTiles.is_terminal(27))
	assert_true(RiichiTiles.is_yaochu(27))
	assert_false(RiichiTiles.is_yaochu(4))
	assert_eq(RiichiTiles.suit_of(10), 1)
	assert_eq(RiichiTiles.number_of(10), 2)


func test_dora_from_indicator() -> void:
	assert_eq(RiichiTiles.dora_from_indicator(8), 0)    # 9m → 1m
	assert_eq(RiichiTiles.dora_from_indicator(13), 14)  # 5p → 6p
	assert_eq(RiichiTiles.dora_from_indicator(30), 27)  # 北 → 東
	assert_eq(RiichiTiles.dora_from_indicator(33), 31)  # 中 → 白
