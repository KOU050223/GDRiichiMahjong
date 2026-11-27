class_name RiichiYaku
extends RefCounted
## 役の定義と成立条件。Python版 mahjong 2.3.0 の hand_calculating/yaku_list を移植。
## 役の ID は Python版の yaku_id と同じ。han_open = 0 は門前限定。
## hand は RiichiHandDivider.divide_hand() の1分解（Array[PackedInt32Array]）。

const TSUMO := 0
const RIICHI := 1
const OPEN_RIICHI := 2
const IPPATSU := 3
const CHANKAN := 4
const RINSHAN := 5
const HAITEI := 6
const HOUTEI := 7
const DABURU_RIICHI := 8
const DABURU_OPEN_RIICHI := 9
const NAGASHI_MANGAN := 10
const RENHOU := 11
const PINFU := 12
const TANYAO := 13
const IIPEIKO := 14
const HAKU := 15
const HATSU := 16
const CHUN := 17
const SEAT_WIND_EAST := 18
const SEAT_WIND_SOUTH := 19
const SEAT_WIND_WEST := 20
const SEAT_WIND_NORTH := 21
const ROUND_WIND_EAST := 22
const ROUND_WIND_SOUTH := 23
const ROUND_WIND_WEST := 24
const ROUND_WIND_NORTH := 25
const SANSHOKU := 26
const ITTSU := 27
const CHANTAI := 28
const HONROTO := 29
const TOITOI := 30
const SANANKOU := 31
const SANKANTSU := 32
const SANSHOKU_DOUKO := 33
const CHIITOITSU := 34
const SHOSANGEN := 35
const HONITSU := 36
const JUNCHAN := 37
const RYANPEIKO := 38
const CHINITSU := 39
const KOKUSHI := 100
const CHUUREN_POUTOU := 101
const SUUANKOU := 102
const DAISANGEN := 103
const SHOSUUSHI := 104
const RYUISOU := 105
const SUUKANTSU := 106
const TSUISOU := 107
const CHINROTO := 108
const DAISHARIN := 109
const DAICHISEI := 110
const DAISUUSHI := 111
const DABURU_KOKUSHI := 112
const SUUANKOU_TANKI := 113
const DABURU_CHUUREN_POUTOU := 114
const TENHOU := 115
const CHIIHOU := 116
const RENHOU_YAKUMAN := 117
const SASHIKOMI := 118
const PAARENCHAN := 119
const DORA := 120
const AKA_DORA := 121
const URA_DORA := 122

## id → [英名(Python版と同じ), 日本語名, 鳴き翻, 門前翻, 役満か]
const TABLE := {
	TSUMO: ["Menzen Tsumo", "門前清自摸和", 0, 1, false],
	RIICHI: ["Riichi", "立直", 0, 1, false],
	OPEN_RIICHI: ["Open Riichi", "オープン立直", 0, 2, false],
	IPPATSU: ["Ippatsu", "一発", 0, 1, false],
	CHANKAN: ["Chankan", "槍槓", 1, 1, false],
	RINSHAN: ["Rinshan Kaihou", "嶺上開花", 1, 1, false],
	HAITEI: ["Haitei Raoyue", "海底摸月", 1, 1, false],
	HOUTEI: ["Houtei Raoyui", "河底撈魚", 1, 1, false],
	DABURU_RIICHI: ["Double Riichi", "ダブル立直", 0, 2, false],
	DABURU_OPEN_RIICHI: ["Double Open Riichi", "ダブルオープン立直", 0, 3, false],
	NAGASHI_MANGAN: ["Nagashi Mangan", "流し満貫", 5, 5, false],
	RENHOU: ["Renhou", "人和", 0, 5, false],
	PINFU: ["Pinfu", "平和", 0, 1, false],
	TANYAO: ["Tanyao", "断幺九", 1, 1, false],
	IIPEIKO: ["Iipeiko", "一盃口", 0, 1, false],
	HAKU: ["Yakuhai (haku)", "役牌 白", 1, 1, false],
	HATSU: ["Yakuhai (hatsu)", "役牌 發", 1, 1, false],
	CHUN: ["Yakuhai (chun)", "役牌 中", 1, 1, false],
	SEAT_WIND_EAST: ["Yakuhai (seat wind east)", "自風 東", 1, 1, false],
	SEAT_WIND_SOUTH: ["Yakuhai (seat wind south)", "自風 南", 1, 1, false],
	SEAT_WIND_WEST: ["Yakuhai (seat wind west)", "自風 西", 1, 1, false],
	SEAT_WIND_NORTH: ["Yakuhai (seat wind north)", "自風 北", 1, 1, false],
	ROUND_WIND_EAST: ["Yakuhai (round wind east)", "場風 東", 1, 1, false],
	ROUND_WIND_SOUTH: ["Yakuhai (round wind south)", "場風 南", 1, 1, false],
	ROUND_WIND_WEST: ["Yakuhai (round wind west)", "場風 西", 1, 1, false],
	ROUND_WIND_NORTH: ["Yakuhai (round wind north)", "場風 北", 1, 1, false],
	SANSHOKU: ["Sanshoku Doujun", "三色同順", 1, 2, false],
	ITTSU: ["Ittsu", "一気通貫", 1, 2, false],
	CHANTAI: ["Chantai", "混全帯幺九", 1, 2, false],
	HONROTO: ["Honroutou", "混老頭", 2, 2, false],
	TOITOI: ["Toitoi", "対々和", 2, 2, false],
	SANANKOU: ["San Ankou", "三暗刻", 2, 2, false],
	SANKANTSU: ["San Kantsu", "三槓子", 2, 2, false],
	SANSHOKU_DOUKO: ["Sanshoku Doukou", "三色同刻", 2, 2, false],
	CHIITOITSU: ["Chiitoitsu", "七対子", 0, 2, false],
	SHOSANGEN: ["Shou Sangen", "小三元", 2, 2, false],
	HONITSU: ["Honitsu", "混一色", 2, 3, false],
	JUNCHAN: ["Junchan", "純全帯幺九", 2, 3, false],
	RYANPEIKO: ["Ryanpeikou", "二盃口", 0, 3, false],
	CHINITSU: ["Chinitsu", "清一色", 5, 6, false],
	KOKUSHI: ["Kokushi Musou", "国士無双", 0, 13, true],
	CHUUREN_POUTOU: ["Chuuren Poutou", "九蓮宝燈", 0, 13, true],
	SUUANKOU: ["Suu Ankou", "四暗刻", 0, 13, true],
	DAISANGEN: ["Daisangen", "大三元", 13, 13, true],
	SHOSUUSHI: ["Shousuushii", "小四喜", 13, 13, true],
	RYUISOU: ["Ryuuiisou", "緑一色", 13, 13, true],
	SUUKANTSU: ["Suu Kantsu", "四槓子", 13, 13, true],
	TSUISOU: ["Tsuu Iisou", "字一色", 13, 13, true],
	CHINROTO: ["Chinroutou", "清老頭", 13, 13, true],
	DAISHARIN: ["Daisharin", "大車輪", 0, 13, true],
	DAICHISEI: ["Daichisei", "大七星", 0, 13, true],
	DAISUUSHI: ["Dai Suushii", "大四喜", 26, 26, true],
	DABURU_KOKUSHI: ["Kokushi Musou Juusanmen Matchi", "国士無双十三面待ち", 0, 26, true],
	SUUANKOU_TANKI: ["Suu Ankou Tanki", "四暗刻単騎", 0, 26, true],
	DABURU_CHUUREN_POUTOU: ["Daburu Chuuren Poutou", "純正九蓮宝燈", 0, 26, true],
	TENHOU: ["Tenhou", "天和", 0, 13, true],
	CHIIHOU: ["Chiihou", "地和", 0, 13, true],
	RENHOU_YAKUMAN: ["Renhou (yakuman)", "人和（役満）", 0, 13, true],
	SASHIKOMI: ["Sashikomi", "オープン立直への放銃", 0, 13, true],
	PAARENCHAN: ["Paarenchan", "八連荘", 13, 13, true],
	DORA: ["Dora", "ドラ", 1, 1, false],
	AKA_DORA: ["Aka Dora", "赤ドラ", 1, 1, false],
	URA_DORA: ["Ura Dora", "裏ドラ", 0, 1, false],
}


## 役1つぶんの Dictionary を作る: { id, name, name_ja, han_open, han_closed, is_yakuman }
static func make(id: int) -> Dictionary:
	var row: Array = TABLE[id]
	return {"id": id, "name": row[0], "name_ja": row[1], "han_open": row[2], "han_closed": row[3], "is_yakuman": row[4]}


# ---------------------------------------------------------------- 面子の種類

static func is_chi(item: PackedInt32Array) -> bool:
	return item.size() == 3 and item[0] + 1 == item[1] and item[1] + 1 == item[2]


static func is_pon_or_kan(item: PackedInt32Array) -> bool:
	if item.size() == 4:
		return true
	return item.size() == 3 and item[0] == item[1] and item[1] == item[2]


static func is_pair(item: PackedInt32Array) -> bool:
	return item.size() == 2


static func has_pon_or_kan_of(hand: Array, tile: int) -> bool:
	for item: PackedInt32Array in hand:
		if item[0] != tile:
			continue
		if item.size() == 4 or (item.size() == 3 and item[1] == tile):
			return true
	return false


## [suit_mask(索=1, 筒=2, 萬=4), 字牌ブロック数]
static func classify_hand_suits(hand: Array) -> Array[int]:
	var mask := 0
	var honors := 0
	for item: PackedInt32Array in hand:
		var first := item[0]
		if first >= 27:
			honors += 1
		elif first >= 18:
			mask |= 1
		elif first >= 9:
			mask |= 2
		else:
			mask |= 4
	return [mask, honors]


static func _all_tiles(hand: Array, pred: Callable) -> bool:
	for item: PackedInt32Array in hand:
		for x in item:
			if not pred.call(x):
				return false
	return true


static func _is_terminal_index(x: int) -> bool:
	return x in RiichiTiles.TERMINAL_INDICES


# ---------------------------------------------------------------- 成立条件

static func tanyao(hand: Array) -> bool:
	return _all_tiles(hand, func(x: int) -> bool: return not RiichiTiles.is_yaochu(x))


static func chiitoitsu(hand: Array) -> bool:
	return hand.size() == 7


static func chinitsu(hand: Array) -> bool:
	var s := classify_hand_suits(hand)
	return s[1] == 0 and s[0] in [1, 2, 4]


static func honitsu(hand: Array) -> bool:
	var s := classify_hand_suits(hand)
	return s[0] in [1, 2, 4] and s[1] > 0


static func honroto(hand: Array) -> bool:
	return _all_tiles(hand, func(x: int) -> bool: return RiichiTiles.is_yaochu(x))


static func tsuisou(hand: Array) -> bool:
	return _all_tiles(hand, func(x: int) -> bool: return x >= 27)


static func chinroto(hand: Array) -> bool:
	return _all_tiles(hand, func(x: int) -> bool: return _is_terminal_index(x))


static func ryuisou(hand: Array) -> bool:
	return _all_tiles(hand, func(x: int) -> bool: return x in [19, 20, 21, 23, 25, RiichiTiles.HATSU])


static func daichisei(hand: Array) -> bool:
	return hand.size() == 7 and tsuisou(hand)


static func chantai(hand: Array) -> bool:
	var honor_sets := 0
	var terminal_sets := 0
	var chi := 0
	for item: PackedInt32Array in hand:
		if is_chi(item):
			chi += 1
		if _is_terminal_index(item[0]) or _is_terminal_index(item[item.size() - 1]):
			terminal_sets += 1
		elif item[0] >= 27:
			honor_sets += 1
	if chi == 0:
		return false
	return terminal_sets + honor_sets == 5 and terminal_sets != 0 and honor_sets != 0


static func junchan(hand: Array) -> bool:
	var terminal_sets := 0
	var chi := 0
	for item: PackedInt32Array in hand:
		if is_chi(item):
			chi += 1
		if _is_terminal_index(item[0]) or _is_terminal_index(item[item.size() - 1]):
			terminal_sets += 1
	if chi == 0:
		return false
	return terminal_sets == 5


static func ittsu(hand: Array) -> bool:
	var masks := [0, 0, 0]
	for item: PackedInt32Array in hand:
		var first := item[0]
		if first + 1 != item[1]:
			continue
		var bit := 0
		match first % 9:
			0: bit = 1
			3: bit = 2
			6: bit = 4
			_: continue
		@warning_ignore("integer_division")
		masks[first / 9] |= bit
	return masks[0] == 7 or masks[1] == 7 or masks[2] == 7


static func _chi_pairs(hand: Array) -> int:
	var counts := {}
	for item: PackedInt32Array in hand:
		if is_chi(item):
			counts[item[0]] = counts.get(item[0], 0) + 1
	var total := 0
	for k in counts:
		total += counts[k] / 2
	return total


static func iipeiko(hand: Array) -> bool:
	return _chi_pairs(hand) >= 1


static func ryanpeiko(hand: Array) -> bool:
	return _chi_pairs(hand) >= 2


static func sanshoku(hand: Array) -> bool:
	var masks := [0, 0, 0]
	for item: PackedInt32Array in hand:
		var first := item[0]
		if first + 1 != item[1]:
			continue
		@warning_ignore("integer_division")
		masks[first / 9] |= 1 << (first % 9)
	return (masks[0] & masks[1] & masks[2]) != 0


static func sanshoku_douko(hand: Array) -> bool:
	var masks := [0, 0, 0]
	for item: PackedInt32Array in hand:
		var first := item[0]
		if first >= 27 or not is_pon_or_kan(item):
			continue
		@warning_ignore("integer_division")
		masks[first / 9] |= 1 << (first % 9)
	return (masks[0] & masks[1] & masks[2]) != 0


static func toitoi(hand: Array) -> bool:
	var n := 0
	for item: PackedInt32Array in hand:
		if is_pon_or_kan(item):
			n += 1
	return n == 4


static func shosangen(hand: Array) -> bool:
	var n := 0
	for item: PackedInt32Array in hand:
		if item[0] >= RiichiTiles.HAKU and (is_pair(item) or is_pon_or_kan(item)):
			n += 1
	return n == 3


static func daisangen(hand: Array) -> bool:
	var n := 0
	for item: PackedInt32Array in hand:
		if item[0] >= RiichiTiles.HAKU and is_pon_or_kan(item):
			n += 1
	return n == 3


static func shosuushi(hand: Array) -> bool:
	var sets := 0
	var pairs := 0
	for item: PackedInt32Array in hand:
		if item[0] < RiichiTiles.EAST or item[0] > RiichiTiles.NORTH:
			continue
		if is_pair(item):
			pairs += 1
		elif is_pon_or_kan(item):
			sets += 1
	return sets == 3 and pairs == 1


static func daisuushi(hand: Array) -> bool:
	var sets := 0
	for item: PackedInt32Array in hand:
		if item[0] >= RiichiTiles.EAST and item[0] <= RiichiTiles.NORTH and is_pon_or_kan(item):
			sets += 1
	return sets == 4


static func chuuren_poutou(hand: Array) -> bool:
	var s := classify_hand_suits(hand)
	if s[1] > 0 or not s[0] in [1, 2, 4]:
		return false
	var counts := PackedInt32Array()
	counts.resize(9)
	counts.fill(0)
	for item: PackedInt32Array in hand:
		for x in item:
			counts[x % 9] += 1
	if counts[0] < 3 or counts[8] < 3:
		return false
	counts[0] -= 2
	counts[8] -= 2
	var has_two := false
	for c in counts:
		if c == 1:
			continue
		if c == 2:
			if has_two:
				return false
			has_two = true
		else:
			return false
	return has_two


static func daisharin(hand: Array, allow_other_suits: bool) -> bool:
	var s := classify_hand_suits(hand)
	if s[1] > 0 or not s[0] in [1, 2, 4]:
		return false
	if not allow_other_suits and s[0] != 2:
		return false
	var counts := PackedInt32Array()
	counts.resize(9)
	counts.fill(0)
	for item: PackedInt32Array in hand:
		for x in item:
			counts[x % 9] += 1
	for i in range(1, 8):
		if counts[i] != 2:
			return false
	return true


## 大車輪系の名前（Python版の rename 相当）: [英名, 日本語名]
static func daisharin_names(hand: Array) -> Array[String]:
	var first: int = hand[0][0]
	if first >= 18:
		return ["Daichikurin", "大竹林"]
	if first >= 9:
		return ["Daisharin", "大車輪"]
	return ["Daisuurin", "大数隣"]


static func kokushi(tiles_34: PackedInt32Array) -> bool:
	if RiichiTiles.count(tiles_34) != 14:
		return false
	var prod := 1
	for i in RiichiTiles.TERMINAL_AND_HONOR_INDICES:
		prod *= tiles_34[i]
	return prod == 2


## 三暗刻。open_keys は副露済みブロックのキー集合（RiichiHandCalculator が作る）。
static func sanankou(hand: Array, win_tile_34: int, open_keys: Dictionary, is_tsumo: bool) -> bool:
	var has_chi_with_win_tile := false
	var closed_pon := 0
	for item: PackedInt32Array in hand:
		var key := block_key(item)
		if is_pon_or_kan(item):
			if not open_keys.has(key):
				closed_pon += 1
		elif is_chi(item) and win_tile_34 in item and not open_keys.has(key):
			has_chi_with_win_tile = true
	if not is_tsumo and not has_chi_with_win_tile:
		for item: PackedInt32Array in hand:
			if is_pon_or_kan(item) and item[0] == win_tile_34 and not open_keys.has(block_key(item)):
				closed_pon -= 1
				break
	return closed_pon == 3


static func suuankou(hand: Array, win_tile_34: int, is_tsumo: bool) -> bool:
	var n := 0
	for item: PackedInt32Array in hand:
		if not is_tsumo and win_tile_34 in item and is_pon_or_kan(item):
			continue
		if is_pon_or_kan(item):
			n += 1
	return n == 4


## ブロックを比較用の整数キーにする（先頭牌・枚数・順子かどうか）
static func block_key(item: PackedInt32Array) -> int:
	return item[0] * 16 + item.size() * 2 + (1 if is_chi(item) else 0)
