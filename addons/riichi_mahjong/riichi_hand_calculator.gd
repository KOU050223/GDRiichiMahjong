class_name RiichiHandCalculator
extends RefCounted
## 和了点の一括計算（役・翻・符・点数）。Python版 mahjong 2.3.0 の hand_calculating/hand.py を移植。
##
## tiles: 和了形14枚（副露牌も含む）の136配列
## win_tile: 和了牌（136形式。tiles に含まれていること）
## melds: Array[RiichiMeld]
## dora_indicators / ura_dora_indicators: 表示牌の136配列
##
## 戻り値: {
##   error: String,               # "" なら成功。ERR_* のいずれか
##   han: int, fu: int,
##   cost: Dictionary,            # RiichiScore.calculate() の戻り値（エラー時は空）
##   yaku: Array[Dictionary],     # RiichiYaku.make() に han（実際に数えた翻）を足したもの。ID順
##   fu_details: Array[Dictionary],  # { fu, reason }。符の大きい順
##   is_open_hand: bool,
## }

const ERR_NO_WINNING_TILE := "winning_tile_not_in_hand"
const ERR_HAND_NOT_WINNING := "hand_not_winning"
const ERR_NO_YAKU := "no_yaku"
const ERR_NEGATIVE_TSUMI_NUMBER := "negative_tsumi_number_not_allowed"
const ERR_NEGATIVE_KYOUTAKU_NUMBER := "negative_kyoutaku_number_not_allowed"
const ERR_NEGATIVE_PAARENCHAN := "negative_paarenchan_not_allowed"
const ERR_NEGATIVE_NUKI_DORA := "negative_nuki_dora_not_allowed"
const ERR_MELD_INVALID := "meld_invalid"
const ERR_NUKI_MELD_NOT_SUPPORTED := "nuki_meld_not_supported"
const ERR_MELD_TILE_NOT_IN_HAND := "meld_tile_not_in_hand"
const ERR_OPEN_HAND_RIICHI := "open_hand_riichi_not_allowed"
const ERR_OPEN_HAND_DABURI := "open_hand_daburi_not_allowed"
const ERR_IPPATSU_WITHOUT_RIICHI := "ippatsu_without_riichi_not_allowed"
const ERR_CHANKAN_WITH_TSUMO := "chankan_with_tsumo_not_allowed"
const ERR_RINSHAN_WITHOUT_TSUMO := "rinshan_without_tsumo_not_allowed"
const ERR_HAITEI_WITHOUT_TSUMO := "haitei_without_tsumo_not_allowed"
const ERR_HOUTEI_WITH_TSUMO := "houtei_with_tsumo_not_allowed"
const ERR_HAITEI_WITH_RINSHAN := "haitei_with_rinshan_not_allowed"
const ERR_HOUTEI_WITH_CHANKAN := "houtei_with_chankan_not_allowed"
const ERR_RINSHAN_WITHOUT_KAN := "rinshan_without_kan_not_allowed"
const ERR_IPPATSU_WITH_RINSHAN := "ippatsu_with_rinshan_not_allowed"
const ERR_TENHOU_NOT_AS_DEALER := "tenhou_not_as_dealer_not_allowed"
const ERR_TENHOU_WITHOUT_TSUMO := "tenhou_without_tsumo_not_allowed"
const ERR_TENHOU_WITH_MELD := "tenhou_with_meld_not_allowed"
const ERR_CHIIHOU_AS_DEALER := "chiihou_as_dealer_not_allowed"
const ERR_CHIIHOU_WITHOUT_TSUMO := "chiihou_without_tsumo_not_allowed"
const ERR_CHIIHOU_WITH_MELD := "chiihou_with_meld_not_allowed"
const ERR_RENHOU_AS_DEALER := "renhou_as_dealer_not_allowed"
const ERR_RENHOU_WITH_TSUMO := "renhou_with_tsumo_not_allowed"
const ERR_RENHOU_WITH_MELD := "renhou_with_meld_not_allowed"

const _DOUBLE_YAKUMAN := [RiichiYaku.DABURU_KOKUSHI, RiichiYaku.SUUANKOU_TANKI, RiichiYaku.DABURU_CHUUREN_POUTOU, RiichiYaku.DAISUUSHI]
const _ALL_SUITS_MASK := 7


static func estimate_hand_value(tiles: PackedInt32Array, win_tile: int, melds: Array = [], dora_indicators: PackedInt32Array = PackedInt32Array(), config: RiichiHandConfig = null, ura_dora_indicators: PackedInt32Array = PackedInt32Array()) -> Dictionary:
	if config == null:
		config = RiichiHandConfig.new()
	var ctx := _Context.new(config)
	var tiles_34 := RiichiTiles.from_136(tiles)
	var is_open_hand := false
	for m: RiichiMeld in melds:
		if m.opened:
			is_open_hand = true

	if config.tsumi_number < 0:
		return _error(ERR_NEGATIVE_TSUMI_NUMBER)
	if config.kyoutaku_number < 0:
		return _error(ERR_NEGATIVE_KYOUTAKU_NUMBER)
	if config.paarenchan < 0:
		return _error(ERR_NEGATIVE_PAARENCHAN)
	if config.num_nuki_dora < 0:
		return _error(ERR_NEGATIVE_NUKI_DORA)

	if config.is_nagashi_mangan:
		var y := ctx.yaku(RiichiYaku.NAGASHI_MANGAN)
		var nagashi_han: int = y.han_closed
		var cost := _scores(nagashi_han, 30, config, false, true)
		y["han"] = nagashi_han
		return _response(cost, nagashi_han, 30, [y], [], false)

	if not win_tile in tiles:
		return _error(ERR_NO_WINNING_TILE)
	for m: RiichiMeld in melds:
		var meld_error := _validate_meld(m, tiles)
		if meld_error != "":
			return _error(meld_error)

	var has_kan := false
	for m: RiichiMeld in melds:
		if m.is_kan():
			has_kan = true
	var c := config
	if c.is_riichi and not c.is_daburu_riichi and is_open_hand:
		return _error(ERR_OPEN_HAND_RIICHI)
	if c.is_daburu_riichi and is_open_hand:
		return _error(ERR_OPEN_HAND_DABURI)
	if c.is_ippatsu and not c.is_riichi and not c.is_daburu_riichi:
		return _error(ERR_IPPATSU_WITHOUT_RIICHI)
	if c.is_chankan and c.is_tsumo:
		return _error(ERR_CHANKAN_WITH_TSUMO)
	if c.is_rinshan and not c.is_tsumo:
		return _error(ERR_RINSHAN_WITHOUT_TSUMO)
	if c.is_haitei and not c.is_tsumo:
		return _error(ERR_HAITEI_WITHOUT_TSUMO)
	if c.is_houtei and c.is_tsumo:
		return _error(ERR_HOUTEI_WITH_TSUMO)
	if c.is_haitei and c.is_rinshan:
		return _error(ERR_HAITEI_WITH_RINSHAN)
	if c.is_houtei and c.is_chankan:
		return _error(ERR_HOUTEI_WITH_CHANKAN)
	if c.is_rinshan and c.num_nuki_dora == 0 and not has_kan:
		return _error(ERR_RINSHAN_WITHOUT_KAN)
	if c.is_rinshan and c.is_ippatsu:
		return _error(ERR_IPPATSU_WITH_RINSHAN)
	if c.is_tenhou and not c.is_dealer():
		return _error(ERR_TENHOU_NOT_AS_DEALER)
	if c.is_tenhou and not c.is_tsumo:
		return _error(ERR_TENHOU_WITHOUT_TSUMO)
	if c.is_tenhou and not melds.is_empty():
		return _error(ERR_TENHOU_WITH_MELD)
	if c.is_chiihou and c.is_dealer():
		return _error(ERR_CHIIHOU_AS_DEALER)
	if c.is_chiihou and not c.is_tsumo:
		return _error(ERR_CHIIHOU_WITHOUT_TSUMO)
	if c.is_chiihou and not melds.is_empty():
		return _error(ERR_CHIIHOU_WITH_MELD)
	if c.is_renhou and c.is_dealer():
		return _error(ERR_RENHOU_AS_DEALER)
	if c.is_renhou and c.is_tsumo:
		return _error(ERR_RENHOU_WITH_TSUMO)
	if c.is_renhou and not melds.is_empty():
		return _error(ERR_RENHOU_WITH_MELD)

	var melds_34: Array = []
	var meld_blocks: Array[PackedInt32Array] = []
	var open_keys := {}
	for m: RiichiMeld in melds:
		var s := m.sorted_tiles_34()
		melds_34.append(s)
		meld_blocks.append(s)
		if m.opened:
			open_keys[RiichiYaku.block_key(s)] = true
	var hand_options := RiichiHandDivider.divide_hand(tiles_34, melds_34)

	# ドラ
	var dora_map := _dora_count_map(dora_indicators, c.is_three_player)
	var dora := _count_dora(tiles_34, dora_map)
	if c.num_nuki_dora > 0:
		dora += int(dora_map.get(RiichiTiles.NORTH, 0)) * c.num_nuki_dora + c.num_nuki_dora
	var aka_dora := 0
	if c.has_aka_dora:
		aka_dora = RiichiTiles.count_aka(tiles)
	var ura_dora := 0
	if c.is_riichi or c.is_daburu_riichi:
		var ura_map := _dora_count_map(ura_dora_indicators, c.is_three_player)
		ura_dora = _count_dora(tiles_34, ura_map)
		if c.num_nuki_dora > 0:
			ura_dora += int(ura_map.get(RiichiTiles.NORTH, 0)) * c.num_nuki_dora

	@warning_ignore("integer_division")
	var win_tile_34 := win_tile / 4
	var calculated: Array[Dictionary] = []
	var hand_yaku: Array[Dictionary] = []
	var has_daisharin := c.has_daisharin or c.has_daisharin_other_suits

	for hand: Array in hand_options:
		var is_chiitoitsu := RiichiYaku.chiitoitsu(hand)
		var valued_tiles := [RiichiTiles.HAKU, RiichiTiles.HATSU, RiichiTiles.CHUN, c.player_wind, c.round_wind]
		var chi_sets := 0
		var pon_sets := 0
		var kan_sets := 0
		for x: PackedInt32Array in hand:
			if x.size() == 4:
				kan_sets += 1
			elif x.size() == 3:
				if x[0] == x[1]:
					pon_sets += 1
				else:
					chi_sets += 1
		var is_tanyao_hand := RiichiYaku.tanyao(hand)
		var suits := RiichiYaku.classify_hand_suits(hand)
		var suit_mask := suits[0]
		var has_honors := suits[1] > 0

		for win_group: PackedInt32Array in _find_win_groups(win_tile_34, hand, meld_blocks):
			var error := ""
			hand_yaku = []
			var han := 0
			var fu_result := RiichiFu.calculate(hand, win_tile, win_group, c, valued_tiles, melds)
			var fu_details: Array = fu_result.details
			var fu: int = fu_result.fu
			var is_pinfu := fu_details.size() == 1 and not is_chiitoitsu and not is_open_hand

			if c.is_tsumo and not is_open_hand:
				hand_yaku.append(ctx.yaku(RiichiYaku.TSUMO))
			if is_pinfu:
				hand_yaku.append(ctx.yaku(RiichiYaku.PINFU))
			if is_chiitoitsu:
				hand_yaku.append(ctx.yaku(RiichiYaku.CHIITOITSU))
			if has_daisharin and RiichiYaku.daisharin(hand, c.has_daisharin_other_suits):
				var y := ctx.yaku(RiichiYaku.DAISHARIN)
				var names := RiichiYaku.daisharin_names(hand)
				y.name = names[0]
				y.name_ja = names[1]
				hand_yaku.append(y)
			if c.has_daichisei and RiichiYaku.daichisei(hand):
				hand_yaku.append(ctx.yaku(RiichiYaku.DAICHISEI))
			if (not is_open_hand or c.has_open_tanyao) and is_tanyao_hand:
				hand_yaku.append(ctx.yaku(RiichiYaku.TANYAO))
			if c.is_riichi and not c.is_daburu_riichi:
				hand_yaku.append(ctx.yaku(RiichiYaku.OPEN_RIICHI if c.is_open_riichi else RiichiYaku.RIICHI))
			if c.is_daburu_riichi:
				hand_yaku.append(ctx.yaku(RiichiYaku.DABURU_OPEN_RIICHI if c.is_open_riichi else RiichiYaku.DABURU_RIICHI))
			if not c.is_tsumo and c.has_sashikomi_yakuman and (_has(hand_yaku, RiichiYaku.DABURU_OPEN_RIICHI) or _has(hand_yaku, RiichiYaku.OPEN_RIICHI)):
				hand_yaku.append(ctx.yaku(RiichiYaku.SASHIKOMI))
			if c.is_ippatsu:
				hand_yaku.append(ctx.yaku(RiichiYaku.IPPATSU))
			if c.is_rinshan:
				hand_yaku.append(ctx.yaku(RiichiYaku.RINSHAN))
			if c.is_chankan:
				hand_yaku.append(ctx.yaku(RiichiYaku.CHANKAN))
			if c.is_haitei:
				hand_yaku.append(ctx.yaku(RiichiYaku.HAITEI))
			if c.is_houtei:
				hand_yaku.append(ctx.yaku(RiichiYaku.HOUTEI))
			if c.is_renhou:
				hand_yaku.append(ctx.yaku(RiichiYaku.RENHOU_YAKUMAN if c.renhou_as_yakuman else RiichiYaku.RENHOU))
			if c.is_tenhou:
				hand_yaku.append(ctx.yaku(RiichiYaku.TENHOU))
			if c.is_chiihou:
				hand_yaku.append(ctx.yaku(RiichiYaku.CHIIHOU))

			if RiichiYaku.chinitsu(hand):
				hand_yaku.append(ctx.yaku(RiichiYaku.CHINITSU))
			elif RiichiYaku.honitsu(hand):
				hand_yaku.append(ctx.yaku(RiichiYaku.HONITSU))

			if chi_sets == 0:
				if has_honors and RiichiYaku.tsuisou(hand):
					hand_yaku.append(ctx.yaku(RiichiYaku.TSUISOU))
				if not is_tanyao_hand:
					if RiichiYaku.honroto(hand):
						hand_yaku.append(ctx.yaku(RiichiYaku.HONROTO))
					if not has_honors and RiichiYaku.chinroto(hand):
						hand_yaku.append(ctx.yaku(RiichiYaku.CHINROTO))

			if RiichiYaku.ryuisou(hand):
				hand_yaku.append(ctx.yaku(RiichiYaku.RYUISOU))

			if c.paarenchan > 0 and not c.paarenchan_needs_yaku:
				hand_yaku.append(ctx.paarenchan())

			if chi_sets > 0:
				if not is_tanyao_hand:
					if RiichiYaku.chantai(hand):
						hand_yaku.append(ctx.yaku(RiichiYaku.CHANTAI))
					if RiichiYaku.junchan(hand):
						hand_yaku.append(ctx.yaku(RiichiYaku.JUNCHAN))
					if RiichiYaku.ittsu(hand):
						hand_yaku.append(ctx.yaku(RiichiYaku.ITTSU))
				if not is_open_hand:
					if RiichiYaku.ryanpeiko(hand):
						hand_yaku.append(ctx.yaku(RiichiYaku.RYANPEIKO))
					elif RiichiYaku.iipeiko(hand):
						hand_yaku.append(ctx.yaku(RiichiYaku.IIPEIKO))
				if suit_mask == _ALL_SUITS_MASK and RiichiYaku.sanshoku(hand):
					hand_yaku.append(ctx.yaku(RiichiYaku.SANSHOKU))

			if pon_sets > 0 or kan_sets > 0:
				if RiichiYaku.toitoi(hand):
					hand_yaku.append(ctx.yaku(RiichiYaku.TOITOI))
				if RiichiYaku.sanankou(hand, win_tile_34, open_keys, c.is_tsumo):
					hand_yaku.append(ctx.yaku(RiichiYaku.SANANKOU))
				if suit_mask == _ALL_SUITS_MASK and RiichiYaku.sanshoku_douko(hand):
					hand_yaku.append(ctx.yaku(RiichiYaku.SANSHOKU_DOUKO))
				if has_honors:
					if RiichiYaku.shosangen(hand):
						hand_yaku.append(ctx.yaku(RiichiYaku.SHOSANGEN))
					if RiichiYaku.has_pon_or_kan_of(hand, RiichiTiles.HAKU):
						hand_yaku.append(ctx.yaku(RiichiYaku.HAKU))
					if RiichiYaku.has_pon_or_kan_of(hand, RiichiTiles.HATSU):
						hand_yaku.append(ctx.yaku(RiichiYaku.HATSU))
					if RiichiYaku.has_pon_or_kan_of(hand, RiichiTiles.CHUN):
						hand_yaku.append(ctx.yaku(RiichiYaku.CHUN))
					for k in 4:
						var wind := RiichiTiles.EAST + k
						if c.player_wind == wind and RiichiYaku.has_pon_or_kan_of(hand, wind):
							hand_yaku.append(ctx.yaku(RiichiYaku.SEAT_WIND_EAST + k))
					for k in 4:
						var wind := RiichiTiles.EAST + k
						if c.round_wind == wind and RiichiYaku.has_pon_or_kan_of(hand, wind):
							hand_yaku.append(ctx.yaku(RiichiYaku.ROUND_WIND_EAST + k))
					if RiichiYaku.daisangen(hand):
						hand_yaku.append(ctx.yaku(RiichiYaku.DAISANGEN))
					if RiichiYaku.shosuushi(hand):
						hand_yaku.append(ctx.yaku(RiichiYaku.SHOSUUSHI))
					if RiichiYaku.daisuushi(hand):
						hand_yaku.append(ctx.yaku(RiichiYaku.DAISUUSHI))
				if melds.is_empty() and not is_tanyao_hand and RiichiYaku.chuuren_poutou(hand):
					var n := tiles_34[win_tile_34]
					hand_yaku.append(ctx.yaku(RiichiYaku.DABURU_CHUUREN_POUTOU if n == 2 or n == 4 else RiichiYaku.CHUUREN_POUTOU))
				if not is_open_hand and RiichiYaku.suuankou(hand, win_tile_34, c.is_tsumo):
					hand_yaku.append(ctx.yaku(RiichiYaku.SUUANKOU_TANKI if tiles_34[win_tile_34] == 2 else RiichiYaku.SUUANKOU))
				var kan_count := 0
				for m: RiichiMeld in melds:
					if m.is_kan():
						kan_count += 1
				if kan_count == 3:
					hand_yaku.append(ctx.yaku(RiichiYaku.SANKANTSU))
				if kan_count == 4:
					hand_yaku.append(ctx.yaku(RiichiYaku.SUUKANTSU))

			if c.paarenchan > 0 and c.paarenchan_needs_yaku and not hand_yaku.is_empty():
				hand_yaku.append(ctx.paarenchan())

			var yakuman_list: Array[Dictionary] = []
			for y in hand_yaku:
				if y.is_yakuman:
					yakuman_list.append(y)
			if not yakuman_list.is_empty():
				if not c.is_aotenjou:
					hand_yaku = yakuman_list
				else:
					_aotenjou_filter_yaku(hand_yaku)
					yakuman_list = []

			for y in hand_yaku:
				var h: int = y.han_open if is_open_hand and y.han_open else y.han_closed
				y["han"] = h
				han += h

			if han == 0:
				error = ERR_NO_YAKU

			if yakuman_list.is_empty() and error == "":
				if dora:
					hand_yaku.append(ctx.dora(RiichiYaku.DORA, dora))
					han += dora
				if aka_dora:
					hand_yaku.append(ctx.dora(RiichiYaku.AKA_DORA, aka_dora))
					han += aka_dora
				if ura_dora:
					hand_yaku.append(ctx.dora(RiichiYaku.URA_DORA, ura_dora))
					han += ura_dora

			if not c.is_aotenjou and c.limit_to_sextuple_yakuman and han > 78:
				han = 78

			var cost := {}
			if error == "":
				cost = _scores(han, fu, c, not yakuman_list.is_empty(), false)
			calculated.append({"cost": cost, "error": error, "yaku": hand_yaku, "han": han, "fu": fu, "fu_details": fu_details})

	if melds.is_empty() and RiichiYaku.kokushi(tiles_34):
		hand_yaku = []
		hand_yaku.append(ctx.yaku(RiichiYaku.DABURU_KOKUSHI if tiles_34[win_tile_34] == 2 else RiichiYaku.KOKUSHI))
		if not c.is_tsumo and c.has_sashikomi_yakuman and c.is_open_riichi and (c.is_daburu_riichi or c.is_riichi):
			hand_yaku.append(ctx.yaku(RiichiYaku.SASHIKOMI))
		if c.is_renhou and c.renhou_as_yakuman:
			hand_yaku.append(ctx.yaku(RiichiYaku.RENHOU_YAKUMAN))
		if c.is_tenhou:
			hand_yaku.append(ctx.yaku(RiichiYaku.TENHOU))
		if c.is_chiihou:
			hand_yaku.append(ctx.yaku(RiichiYaku.CHIIHOU))
		if c.paarenchan > 0:
			hand_yaku.append(ctx.paarenchan())
		var han := 0
		for y in hand_yaku:
			y["han"] = y.han_closed
			han += y.han_closed
		var fu := 0
		if c.is_aotenjou:
			fu = 30 if c.is_tsumo else 40
			var k_dora := _count_dora(tiles_34, dora_map)
			if k_dora:
				hand_yaku.append(ctx.dora(RiichiYaku.DORA, k_dora))
				han += k_dora
			if c.is_riichi or c.is_daburu_riichi:
				var k_ura := _count_dora(tiles_34, _dora_count_map(ura_dora_indicators, c.is_three_player))
				if k_ura:
					hand_yaku.append(ctx.dora(RiichiYaku.URA_DORA, k_ura))
					han += k_ura
		var cost := _scores(han, fu, c, not hand_yaku.is_empty(), false)
		calculated.append({"cost": cost, "error": "", "yaku": hand_yaku, "han": han, "fu": fu, "fu_details": []})

	if calculated.is_empty():
		return _error(ERR_HAND_NOT_WINNING)

	# Python版と同じ選び方: (点数, 役満か, 翻, 符) が最大のもの → その中で符の内訳合計が最大のもの。
	# 同点なら先に見つかった方（Python の安定ソートと同じ結果）。
	var best: Dictionary = calculated[0]
	for i in range(1, calculated.size()):
		var cand: Dictionary = calculated[i]
		var cmp := _compare_priority(cand, best)
		if cmp > 0 or (cmp == 0 and _fu_sum(cand) > _fu_sum(best)):
			best = cand
	if best.error != "":
		return _error(best.error)
	return _response(best.cost, best.han, best.fu, best.yaku, best.fu_details, is_open_hand)


# ---------------------------------------------------------------- 内部

class _Context:
	var config: RiichiHandConfig

	func _init(c: RiichiHandConfig) -> void:
		config = c

	func yaku(id: int) -> Dictionary:
		var y := RiichiYaku.make(id)
		if not config.has_double_yakuman and id in RiichiHandCalculator._DOUBLE_YAKUMAN:
			y.han_closed = 13
			if id == RiichiYaku.DAISUUSHI:
				y.han_open = 13
		return y

	func paarenchan() -> Dictionary:
		var y := RiichiYaku.make(RiichiYaku.PAARENCHAN)
		y.han_open = 13 * config.paarenchan
		y.han_closed = 13 * config.paarenchan
		y["count"] = config.paarenchan
		return y

	func dora(id: int, count: int) -> Dictionary:
		var y := RiichiYaku.make(id)
		if id != RiichiYaku.URA_DORA:
			y.han_open = count
		y.han_closed = count
		y["han"] = count
		return y


static func _has(list: Array[Dictionary], id: int) -> bool:
	for y in list:
		if y.id == id:
			return true
	return false


static func _remove(list: Array[Dictionary], id: int) -> void:
	for i in list.size():
		if list[i].id == id:
			list.remove_at(i)
			return


static func _aotenjou_filter_yaku(list: Array[Dictionary]) -> void:
	if _has(list, RiichiYaku.DAISANGEN):
		for id in [RiichiYaku.CHUN, RiichiYaku.HATSU, RiichiYaku.HAKU, RiichiYaku.SHOSANGEN]:
			_remove(list, id)
	if _has(list, RiichiYaku.TSUISOU):
		_remove(list, RiichiYaku.TOITOI)
		_remove(list, RiichiYaku.HONROTO)
	if _has(list, RiichiYaku.DAISUUSHI):
		_remove(list, RiichiYaku.TOITOI)
	if _has(list, RiichiYaku.SUUANKOU) or _has(list, RiichiYaku.SUUANKOU_TANKI):
		_remove(list, RiichiYaku.TOITOI)
	if _has(list, RiichiYaku.CHINROTO):
		_remove(list, RiichiYaku.TOITOI)
		_remove(list, RiichiYaku.HONROTO)
	if _has(list, RiichiYaku.SUUKANTSU):
		_remove(list, RiichiYaku.TOITOI)
	if _has(list, RiichiYaku.CHUUREN_POUTOU) or _has(list, RiichiYaku.DABURU_CHUUREN_POUTOU):
		_remove(list, RiichiYaku.CHINITSU)
	if _has(list, RiichiYaku.DAISHARIN):
		for id in [RiichiYaku.CHINITSU, RiichiYaku.PINFU, RiichiYaku.TANYAO, RiichiYaku.RYANPEIKO, RiichiYaku.CHIITOITSU]:
			_remove(list, id)
	if _has(list, RiichiYaku.RYUISOU):
		_remove(list, RiichiYaku.HONITSU)


static func _scores(han: int, fu: int, c: RiichiHandConfig, is_yakuman: bool, is_nagashi: bool) -> Dictionary:
	var opts := c.score_options()
	opts["is_nagashi_mangan"] = is_nagashi
	if c.is_aotenjou:
		return RiichiScore.calculate_aotenjou(han, fu, c.is_dealer(), c.is_tsumo, opts)
	return RiichiScore.calculate(han, fu, c.is_dealer(), c.is_tsumo, c.tsumi_number, c.kyoutaku_number, is_yakuman, opts)


static func _compare_priority(a: Dictionary, b: Dictionary) -> int:
	var pa := _priority(a)
	var pb := _priority(b)
	for i in pa.size():
		if pa[i] != pb[i]:
			return 1 if pa[i] > pb[i] else -1
	return 0


static func _priority(h: Dictionary) -> Array[int]:
	var total: int = h.cost.total if not h.cost.is_empty() else -1
	var has_yakuman := 0
	for y in h.yaku:
		if y.is_yakuman:
			has_yakuman = 1
	return [total, has_yakuman, h.han, h.fu]


static func _fu_sum(h: Dictionary) -> int:
	var s := 0
	for d in h.fu_details:
		s += d.fu
	return s


static func _find_win_groups(win_tile_34: int, hand: Array, meld_blocks: Array[PackedInt32Array]) -> Array[PackedInt32Array]:
	var consumed := []
	consumed.resize(meld_blocks.size())
	consumed.fill(false)
	var seen := {}
	var groups: Array[PackedInt32Array] = []
	for x: PackedInt32Array in hand:
		var is_declared := false
		for i in meld_blocks.size():
			if not consumed[i] and x == meld_blocks[i]:
				consumed[i] = true
				is_declared = true
				break
		if is_declared:
			continue
		if win_tile_34 in x:
			var key := str(x)
			if not seen.has(key):
				seen[key] = true
				groups.append(x)
	return groups


static func _validate_meld(m: RiichiMeld, tiles: PackedInt32Array) -> String:
	if not m.is_valid():
		return ERR_MELD_INVALID
	if m.type == RiichiMeld.Type.NUKI:
		return ERR_NUKI_MELD_NOT_SUPPORTED
	for t in m.tiles:
		if not t in tiles:
			return ERR_MELD_TILE_NOT_IN_HAND
	return ""


static func _dora_count_map(indicators: PackedInt32Array, is_three_player: bool) -> Dictionary:
	var m := {}
	for ind in indicators:
		@warning_ignore("integer_division")
		var d := RiichiTiles.dora_from_indicator(ind / 4, is_three_player)
		m[d] = int(m.get(d, 0)) + 1
	return m


static func _count_dora(tiles_34: PackedInt32Array, dora_map: Dictionary) -> int:
	var total := 0
	for t in dora_map:
		total += tiles_34[t] * int(dora_map[t])
	return total


static func _error(code: String) -> Dictionary:
	return {"error": code, "han": 0, "fu": 0, "cost": {}, "yaku": [], "fu_details": [], "is_open_hand": false}


static func _response(cost: Dictionary, han: int, fu: int, yaku: Array, fu_details: Array, is_open_hand: bool) -> Dictionary:
	var ys := yaku.duplicate()
	ys.sort_custom(func(a, b): return a.id < b.id)
	return {"error": "", "han": han, "fu": fu, "cost": cost, "yaku": ys, "fu_details": _stable_sort_fu(fu_details), "is_open_hand": is_open_hand}


## 符の大きい順。同じ符は元の順を保つ（Python の sorted と同じ）
static func _stable_sort_fu(details: Array) -> Array:
	var out := details.duplicate()
	for i in range(1, out.size()):
		var cur = out[i]
		var j := i - 1
		while j >= 0 and out[j].fu < cur.fu:
			out[j + 1] = out[j]
			j -= 1
		out[j + 1] = cur
	return out
