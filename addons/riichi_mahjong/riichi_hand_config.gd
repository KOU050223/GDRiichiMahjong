class_name RiichiHandConfig
extends RefCounted
## 和了時の状況とルール設定。Python版 mahjong 2.3.0 の HandConfig / OptionalRules を移植。

# --- 状況 ---
var is_tsumo := false
var is_riichi := false
var is_ippatsu := false
var is_rinshan := false
var is_chankan := false
var is_haitei := false
var is_houtei := false
var is_daburu_riichi := false
var is_nagashi_mangan := false
var is_tenhou := false
var is_renhou := false
var is_chiihou := false
var is_open_riichi := false

## 自風・場風（34種インデックス。RiichiTiles.EAST など）。-1 = 指定なし
var player_wind := -1
var round_wind := -1
## 八連荘の連荘数（0 = なし）
var paarenchan := 0

## 供託リーチ棒の本数
var kyoutaku_number := 0
## 本場
var tsumi_number := 0
## 抜きドラ（三麻の北）の枚数
var num_nuki_dora := 0

# --- ルール ---
var has_open_tanyao := false
var has_aka_dora := false
var has_double_yakuman := true
var kazoe_limit: RiichiScore.KazoeLimit = RiichiScore.KazoeLimit.LIMITED
var kiriage := false
## 副露の平和形ロンに2符つけて30符にする
var fu_for_open_pinfu := true
## 平和ツモにもツモ符2符をつける
var fu_for_pinfu_tsumo := false
var renhou_as_yakuman := false
var has_daisharin := false
var has_daisharin_other_suits := false
var has_daichisei := false
var has_sashikomi_yakuman := false
var limit_to_sextuple_yakuman := true
var paarenchan_needs_yaku := true
var is_three_player := false
## 青天井ルール（満貫などの上限なし）
var is_aotenjou := false


func is_dealer() -> bool:
	return player_wind == RiichiTiles.EAST


## Dictionary からまとめて設定する（例: RiichiHandConfig.from_dict({"is_tsumo": true, "player_wind": 27})）。
static func from_dict(values: Dictionary) -> RiichiHandConfig:
	var c := RiichiHandConfig.new()
	for k in values:
		if not k in c:
			push_warning("RiichiHandConfig: 未知の設定 '%s'" % k)
			continue
		c.set(k, values[k])
	return c


func score_options() -> Dictionary:
	return {
		"kiriage": kiriage,
		"kazoe_limit": kazoe_limit,
		"is_three_player": is_three_player,
		"limit_to_sextuple_yakuman": limit_to_sextuple_yakuman,
	}
