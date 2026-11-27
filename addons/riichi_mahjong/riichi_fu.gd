class_name RiichiFu
extends RefCounted
## 符計算。Python版 mahjong 2.3.0 の hand_calculating/fu.py を移植。

const BASE := "base"
const PENCHAN := "penchan"
const KANCHAN := "kanchan"
const VALUED_PAIR := "valued_pair"
const DOUBLE_VALUED_PAIR := "double_valued_pair"
const PAIR_WAIT := "pair_wait"
const TSUMO := "tsumo"
const HAND_WITHOUT_FU := "hand_without_fu"
const CLOSED_PON := "closed_pon"
const OPEN_PON := "open_pon"
const CLOSED_TERMINAL_PON := "closed_terminal_pon"
const OPEN_TERMINAL_PON := "open_terminal_pon"
const CLOSED_KAN := "closed_kan"
const OPEN_KAN := "open_kan"
const CLOSED_TERMINAL_KAN := "closed_terminal_kan"
const OPEN_TERMINAL_KAN := "open_terminal_kan"

## [么九か][槓子か][明刻か] → [符, 理由]
const _PON_KAN_FU_TABLE := [
	[[[4, CLOSED_PON], [2, OPEN_PON]], [[16, CLOSED_KAN], [8, OPEN_KAN]]],
	[[[8, CLOSED_TERMINAL_PON], [4, OPEN_TERMINAL_PON]], [[32, CLOSED_TERMINAL_KAN], [16, OPEN_TERMINAL_KAN]]],
]

const _OPENED := 1
const _IS_KAN := 2


## 戻り値: { details: Array[Dictionary{fu, reason}], fu: int（10符単位に切り上げ済み） }
## hand: 分解1つ（副露ブロックを含む）, win_tile: 和了牌（136形式）, win_group: 和了牌を含むブロック
## valued_tiles: 役牌（白發中・自風・場風。連風牌は2回入る）
static func calculate(hand: Array, win_tile: int, win_group: PackedInt32Array, config: RiichiHandConfig, valued_tiles: Array = [], melds: Array = []) -> Dictionary:
	if hand.size() == 7:
		return {"details": [{"fu": 25, "reason": BASE}], "fu": 25}

	var win_tile_34 := win_tile >> 2
	var details: Array[Dictionary] = []
	var total := 0
	var is_tsumo := config.is_tsumo
	var wg_len := win_group.size()

	var wg_is_chi := false
	var wg0 := -1
	var wg1 := -1
	var wg2 := -1
	if wg_len == 3:
		wg0 = win_group[0]
		wg1 = win_group[1]
		wg2 = win_group[2]
		wg_is_chi = wg0 != wg1

	var pair_tile := -1
	var pon_sets: Array[PackedInt32Array] = []
	var wg_chi_in_hand := 0
	for grp: PackedInt32Array in hand:
		if grp.size() == 2:
			pair_tile = grp[0]
			continue
		if grp[0] == grp[1]:
			pon_sets.append(grp)
			continue
		if wg_is_chi and grp.size() == 3 and grp[0] == wg0 and grp[1] == wg1 and grp[2] == wg2:
			wg_chi_in_hand += 1

	var is_open_hand := false
	var wg_open_chi := 0
	var meld_state := PackedInt32Array()
	meld_state.resize(34)
	meld_state.fill(0)
	for m: RiichiMeld in melds:
		if m.opened:
			is_open_hand = true
		if m.type == RiichiMeld.Type.CHI:
			if wg_is_chi:
				var t := m.tiles
				if t[0] >> 2 == wg0 and t[1] >> 2 == wg1 and t[2] >> 2 == wg2:
					wg_open_chi += 1
		else:
			var state := 0
			if m.opened:
				state |= _OPENED
			if m.is_kan():
				state |= _IS_KAN
			meld_state[m.tiles[0] >> 2] = state

	var wg_is_closed_chi := wg_is_chi and wg_chi_in_hand > wg_open_chi
	if wg_is_closed_chi:
		var start_rank := wg0 % 9
		if (start_rank == 0 and win_tile_34 == wg2) or (start_rank == 6 and win_tile_34 == wg0):
			details.append({"fu": 2, "reason": PENCHAN})
			total += 2
		if win_tile_34 == wg1:
			details.append({"fu": 2, "reason": KANCHAN})
			total += 2

	if pair_tile >= 0 and not valued_tiles.is_empty():
		var valued := valued_tiles.count(pair_tile)
		if valued == 1:
			details.append({"fu": 2, "reason": VALUED_PAIR})
			total += 2
		elif valued >= 2:
			details.append({"fu": 4, "reason": DOUBLE_VALUED_PAIR})
			total += 4

	if wg_len == 2:
		details.append({"fu": 2, "reason": PAIR_WAIT})
		total += 2

	for set_item in pon_sets:
		var tile := set_item[0]
		var state := meld_state[tile]
		var was_open := (state & _OPENED) != 0
		var is_kan_set := set_item.size() == 4 or (state & _IS_KAN) != 0
		# ロンで刻子を完成させた場合は明刻扱い
		if not is_tsumo and wg_len == set_item.size() and win_group[0] == tile and win_group[1] == tile:
			was_open = true
		var entry: Array = _PON_KAN_FU_TABLE[1 if RiichiTiles.is_yaochu(tile) else 0][1 if is_kan_set else 0][1 if was_open else 0]
		details.append({"fu": entry[0], "reason": entry[1]})
		total += entry[0]

	if is_tsumo and (is_open_hand or total > 0 or config.fu_for_pinfu_tsumo):
		details.append({"fu": 2, "reason": TSUMO})
		total += 2

	if is_open_hand and not is_tsumo and total == 0 and config.fu_for_open_pinfu:
		details.append({"fu": 2, "reason": HAND_WITHOUT_FU})
		total += 2

	var base := 20 if is_open_hand or is_tsumo else 30
	details.append({"fu": base, "reason": BASE})
	total += base
	@warning_ignore("integer_division")
	return {"details": details, "fu": (total + 9) / 10 * 10}
