class_name RiichiScore
extends RefCounted
## 翻・符から点数を求める。Python版 mahjong 2.3.0 の hand_calculating/scores.py を移植。
## 役判定・符計算は v0.2 で追加予定。ここは点数表だけを扱う。

enum KazoeLimit { LIMITED, SANBAIMAN, NO_LIMIT }

const DEFAULT_OPTIONS := {
	"kiriage": false,                    # 4翻30符・3翻60符を満貫に切り上げ
	"kazoe_limit": KazoeLimit.LIMITED,   # 数え役満の上限
	"is_three_player": false,
	"limit_to_sextuple_yakuman": true,
	"is_nagashi_mangan": false,          # 流し満貫（ツモ扱い・本場/供託なし）
}


## 戻り値: {
##   main: int,              # ロン: 放銃者の支払い / ツモ: 親（子のツモ時）または各家の支払い
##   additional: int,        # ツモ: 子1人あたりの支払い（ロンなら0）
##   main_bonus: int, additional_bonus: int,  # 本場分
##   kyoutaku_bonus: int,    # 供託分
##   total: int,             # 和了者の収入合計
##   yaku_level: String      # "", "mangan", "haneman", "baiman", "sanbaiman", "yakuman", "2x yakuman", "kazoe yakuman" など
## }
static func calculate(han: int, fu: int, is_dealer: bool, is_tsumo: bool, honba: int = 0, kyoutaku: int = 0, is_yakuman: bool = false, options: Dictionary = {}) -> Dictionary:
	var opt := DEFAULT_OPTIONS.duplicate()
	opt.merge(options, true)
	var yaku_level := ""

	if han >= 13 and not is_yakuman:
		if opt.kazoe_limit == KazoeLimit.LIMITED:
			han = 13
			yaku_level = "kazoe yakuman"
		elif opt.kazoe_limit == KazoeLimit.SANBAIMAN:
			han = 12
			yaku_level = "kazoe sanbaiman"

	var rounded := 0
	var double_rounded := 0
	var four_rounded := 0
	var six_rounded := 0

	if han >= 5:
		if han >= 78:
			yaku_level = "6x yakuman"
			@warning_ignore("integer_division")
			rounded = 48000 if opt.limit_to_sextuple_yakuman else 48000 + ((han - 78) / 13) * 8000
		elif han >= 65:
			yaku_level = "5x yakuman"
			rounded = 40000
		elif han >= 52:
			yaku_level = "4x yakuman"
			rounded = 32000
		elif han >= 39:
			yaku_level = "3x yakuman"
			rounded = 24000
		elif han >= 26:
			yaku_level = "2x yakuman"
			rounded = 16000
		elif han >= 13:
			yaku_level = "yakuman" if yaku_level == "" else yaku_level
			rounded = 8000
		elif han >= 11:
			yaku_level = "sanbaiman" if yaku_level == "" else yaku_level
			rounded = 6000
		elif han >= 8:
			yaku_level = "baiman"
			rounded = 4000
		elif han >= 6:
			yaku_level = "haneman"
			rounded = 3000
		else:
			yaku_level = "mangan"
			rounded = 2000
		double_rounded = rounded * 2
		four_rounded = double_rounded * 2
		six_rounded = double_rounded * 3
	else:
		var base_points := fu * int(pow(2, 2 + han))
		rounded = _ceil100(base_points)
		double_rounded = _ceil100(2 * base_points)
		four_rounded = _ceil100(4 * base_points)
		six_rounded = _ceil100(6 * base_points)
		var is_kiriage := false
		if opt.kiriage:
			if (han == 4 and fu == 30) or (han == 3 and fu == 60):
				yaku_level = "kiriage mangan"
				is_kiriage = true
		elif rounded > 2000:
			yaku_level = "mangan"
		if rounded > 2000 or is_kiriage:
			rounded = 2000
			double_rounded = rounded * 2
			four_rounded = double_rounded * 2
			six_rounded = double_rounded * 3

	var nagashi: bool = opt.is_nagashi_mangan
	if nagashi:
		honba = 0
		kyoutaku = 0
	var main := 0
	var additional := 0
	var main_bonus := 0
	var additional_bonus := 0
	if is_tsumo or nagashi:
		main = double_rounded
		main_bonus = 100 * honba
		additional_bonus = main_bonus
		additional = main if is_dealer else rounded
	else:
		main = six_rounded if is_dealer else four_rounded
		main_bonus = (200 if opt.is_three_player else 300) * honba

	var num_additional := 1 if opt.is_three_player else 2
	var kyoutaku_bonus := 1000 * kyoutaku
	var total := (main + main_bonus) + num_additional * (additional + additional_bonus) + kyoutaku_bonus
	if nagashi:
		yaku_level = "nagashi mangan"
	return {
		"main": main,
		"additional": additional,
		"main_bonus": main_bonus,
		"additional_bonus": additional_bonus,
		"kyoutaku_bonus": kyoutaku_bonus,
		"total": total,
		"yaku_level": yaku_level,
	}


static func _ceil100(x: int) -> int:
	@warning_ignore("integer_division")
	return (x + 99) / 100 * 100


## 青天井（上限なし。本場・供託も加えない）。Python版 Aotenjou.calculate_scores 相当。
static func calculate_aotenjou(han: int, fu: int, is_dealer: bool, is_tsumo: bool, options: Dictionary = {}) -> Dictionary:
	var opt := DEFAULT_OPTIONS.duplicate()
	opt.merge(options, true)
	var base_points := fu * (1 << (2 + han))
	var rounded := _ceil100(base_points)
	var double_rounded := _ceil100(2 * base_points)
	var four_rounded := _ceil100(4 * base_points)
	var six_rounded := _ceil100(6 * base_points)
	var main := 0
	var additional := 0
	if is_tsumo or opt.is_nagashi_mangan:
		main = double_rounded
		additional = double_rounded if is_dealer else rounded
	else:
		main = six_rounded if is_dealer else four_rounded
	return {
		"main": main,
		"additional": additional,
		"main_bonus": 0,
		"additional_bonus": 0,
		"kyoutaku_bonus": 0,
		"total": main + (1 if opt.is_three_player else 2) * additional,
		"yaku_level": "",
	}
