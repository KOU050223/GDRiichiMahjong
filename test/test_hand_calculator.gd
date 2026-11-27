extends RiichiTestCase
## 和了点計算の読める例。期待値は Python版 mahjong 2.3.0 で確認済み。


## mpsz の手牌で計算する。win は和了牌の種類（"4p" など）。
## melds は [[RiichiMeld.Type, "234m", opened], ...]。副露牌は手牌の同じ種類から先に取る。
func calc(mpsz: String, win: String, melds: Array = [], config: Dictionary = {}, dora: String = "") -> Dictionary:
	var tiles := RiichiTiles.mpsz_to_136(mpsz, true)
	var win_kind := RiichiTiles.string_to_index(win)
	var win_tile := -1
	for t in tiles:
		@warning_ignore("integer_division")
		if t / 4 == win_kind:
			win_tile = t
	var used := {}
	var meld_objs: Array = []
	for m in melds:
		var ids := PackedInt32Array()
		for k in RiichiTiles.parse_mpsz(m[1]).order:
			for t in tiles:
				@warning_ignore("integer_division")
				if t / 4 == k and not used.has(t):
					ids.append(t)
					used[t] = true
					break
		meld_objs.append(RiichiMeld.new(m[0], ids, m[2]))
	var cfg_values := {"player_wind": RiichiTiles.SOUTH, "round_wind": RiichiTiles.EAST}
	cfg_values.merge(config, true)
	var dora_ids := RiichiTiles.mpsz_to_136(dora) if dora != "" else PackedInt32Array()
	return RiichiHandCalculator.estimate_hand_value(tiles, win_tile, meld_objs, dora_ids, RiichiHandConfig.from_dict(cfg_values))


func yaku_names(r: Dictionary) -> Array:
	return r.yaku.map(func(y): return y.name_ja)


func test_pinfu_ron() -> void:
	var r := calc("123m456p234789s55p", "4p")
	assert_eq([r.han, r.fu, r.cost.main], [1, 30, 1000])
	assert_eq(yaku_names(r), ["平和"])


func test_riichi_pinfu_tsumo_dealer() -> void:
	var r := calc("123m456p234789s55p", "4p", [], {"is_riichi": true, "is_tsumo": true, "player_wind": RiichiTiles.EAST})
	assert_eq([r.han, r.fu], [3, 20])
	assert_eq([r.cost.main, r.cost.additional, r.cost.total], [1300, 1300, 3900], "親の平和ツモ 20符は 1300オール")
	assert_eq(yaku_names(r), ["門前清自摸和", "立直", "平和"])


func test_chiitoitsu_is_25_fu() -> void:
	var r := calc("1133m5577p99s1122z", "2z")
	assert_eq([r.han, r.fu, r.cost.main], [2, 25, 1600])


func test_kokushi_13_wait_double_yakuman() -> void:
	var r := calc("19m19p19s12345677z", "7z")
	assert_eq([r.han, r.cost.main], [26, 64000])
	assert_eq(yaku_names(r), ["国士無双十三面待ち"])
	r = calc("19m19p19s12345677z", "7z", [], {"has_double_yakuman": false})
	assert_eq([r.han, r.cost.main], [13, 32000], "ダブル役満なし")


func test_open_tanyao_rule() -> void:
	var melds := [[RiichiMeld.Type.CHI, "234m", true]]
	assert_eq(calc("234m456p678s55p777s", "7s", melds).error, RiichiHandCalculator.ERR_NO_YAKU, "喰いタンなし")
	var r := calc("234m456p678s55p777s", "7s", melds, {"has_open_tanyao": true})
	assert_eq([r.error, r.han, r.fu, r.cost.main], ["", 1, 30, 1000])


func test_highest_scoring_interpretation_is_chosen() -> void:
	# 111222333m は 三暗刻 と 一盃口(順子×3) の両方に分解できる
	var r := calc("111222333m456p77s", "4p", [], {"is_tsumo": true})
	assert_eq([r.han, r.fu, r.cost.total], [3, 40, 5200])
	assert_eq(yaku_names(r), ["門前清自摸和", "三暗刻"])
	r = calc("111222333m456p77s", "1m")
	assert_eq([r.han, r.fu, r.cost.main], [2, 30, 2000])
	assert_eq(yaku_names(r), ["平和", "一盃口"])


func test_dora_and_aka_dora() -> void:
	var r := calc("234m406p678s55p777s", "5p", [], {"is_riichi": true, "has_aka_dora": true}, "4p")
	assert_eq([r.han, r.fu, r.cost.main], [6, 40, 12000])
	assert_eq(yaku_names(r), ["立直", "断幺九", "ドラ", "赤ドラ"])
	assert_eq(r.yaku[2].han, 3, "ドラ3")
	assert_eq(r.yaku[3].han, 1, "赤1")


func test_closed_kan_rinshan() -> void:
	var r := calc("1111m456p789s11222z", "1z", [[RiichiMeld.Type.KAN, "1111m", false]], {"is_tsumo": true, "is_rinshan": true})
	assert_eq([r.han, r.fu, r.cost.total], [3, 70, 8000])
	assert_eq(yaku_names(r), ["門前清自摸和", "嶺上開花", "自風 南"])
	assert_eq(r.fu_details[0], {"fu": 32, "reason": RiichiFu.CLOSED_TERMINAL_KAN})


func test_junsei_chuuren() -> void:
	var r := calc("1112345678999m5m", "5m", [], {"is_tsumo": true})
	assert_eq(yaku_names(r), ["純正九蓮宝燈"])
	assert_eq(r.cost.total, 64000)


func test_errors() -> void:
	assert_eq(calc("123m456p789s11222z", "1z", [[RiichiMeld.Type.PON, "222z", true]], {"is_riichi": true}).error, RiichiHandCalculator.ERR_OPEN_HAND_RIICHI)
	assert_eq(calc("123m456p789s1123z", "1z").error, RiichiHandCalculator.ERR_HAND_NOT_WINNING)
	var tiles := RiichiTiles.mpsz_to_136("123m456p789s11222z")
	assert_eq(RiichiHandCalculator.estimate_hand_value(tiles, 135).error, RiichiHandCalculator.ERR_NO_WINNING_TILE)
	assert_eq(calc("123m456p789s11222z", "1z", [], {"is_ippatsu": true}).error, RiichiHandCalculator.ERR_IPPATSU_WITHOUT_RIICHI)


func test_nagashi_mangan() -> void:
	var r := calc("123m456p789s11222z", "1z", [], {"is_nagashi_mangan": true, "tsumi_number": 2})
	assert_eq([r.han, r.fu, r.cost.total, r.cost.yaku_level], [5, 30, 8000, "nagashi mangan"], "本場は加えない")


func test_meld_validation() -> void:
	assert_true(RiichiMeld.from_mpsz(RiichiMeld.Type.CHI, "234m").is_valid())
	assert_false(RiichiMeld.from_mpsz(RiichiMeld.Type.CHI, "891m").is_valid())
	assert_false(RiichiMeld.from_mpsz(RiichiMeld.Type.CHI, "123z").is_valid())
	assert_true(RiichiMeld.from_mpsz(RiichiMeld.Type.KAN, "1111z", false).is_valid())
	assert_false(RiichiMeld.from_mpsz(RiichiMeld.Type.PON, "111z", false).is_valid(), "閉じたポンはない")
