# SPEC: Python版 mahjong 2.3.0 との対応表

| Python | GDScript | 備考 |
|---|---|---|
| `TilesConverter.one_line_string_to_34_array(s)` | `RiichiTiles.mpsz_to_34(s)` | 不正入力を検出する（Python版は検出しない） |
| `TilesConverter.one_line_string_to_136_array(s, has_aka_dora)` | `RiichiTiles.mpsz_to_136(s, has_aka_dora)` | |
| `TilesConverter.to_34_array(tiles_136)` | `RiichiTiles.from_136(tiles_136)` | |
| `TilesConverter.to_136_array(tiles_34)` | `RiichiTiles.to_136(tiles_34)` | |
| `TilesConverter.to_one_line_string(tiles_136, print_aka_dora)` | `RiichiTiles.tiles_136_to_mpsz(tiles_136, print_aka_dora)` | |
| — | `RiichiTiles.parse_mpsz(s)` / `to_mpsz(tiles_34, aka)` | 34種配列と赤5の枚数を別々に持つ |
| `Shanten.calculate_shanten(t, use_chiitoitsu, use_kokushi, is_three_player)` | `RiichiShanten.calculate(t, use_chiitoitsu, use_kokushi, is_three_player)` | 例外の代わりに `INVALID`（99） |
| `Shanten.calculate_shanten_for_regular_hand(t, is_three_player)` | `RiichiShanten.regular(t, is_three_player)` | |
| `Shanten.calculate_shanten_for_chiitoitsu_hand(t)` | `RiichiShanten.chiitoitsu(t)` | |
| `Shanten.calculate_shanten_for_kokushi_hand(t)` | `RiichiShanten.kokushi(t)` | |
| `Agari.is_agari(t, open_sets_34)` | `RiichiAgari.is_agari(t, open_sets_34)` | |
| `HandDivider.divide_hand(t, melds)` | `RiichiHandDivider.divide_hand(t, melds_34)` | 副露は `Meld` ではなく34種インデックス列で渡す |
| `ScoresCalculator.calculate_scores(han, fu, config, is_yakuman)` | `RiichiScore.calculate(han, fu, is_dealer, is_tsumo, honba, kyoutaku, is_yakuman, options)` | `HandConfig` の代わりに引数と Dictionary |
| — | `RiichiWaits.get_waits` / `get_ukeire` / `get_discard_candidates` | Python版にはない（ゲーム側で使う補助） |
| `HandCalculator.estimate_hand_value(tiles, win_tile, melds, dora_indicators, config, scores_calculator_factory, ura_dora_indicators)` | `RiichiHandCalculator.estimate_hand_value(tiles, win_tile, melds, dora_indicators, config, ura_dora_indicators)` | 青天井は `scores_calculator_factory=Aotenjou` の代わりに `config.is_aotenjou = true` |
| `HandResponse` | Dictionary `{ error, han, fu, cost, yaku, fu_details, is_open_hand }` | エラー時は `error` 以外が 0 / 空 |
| `HandConfig` + `OptionalRules` | `RiichiHandConfig` | 状況とルールを1つのクラスにまとめた。フィールド名は同じ |
| `Meld(meld_type, tiles, opened)` | `RiichiMeld.new(type, tiles, opened)` / `RiichiMeld.chi()` など | `type` は enum `RiichiMeld.Type` |
| `FuCalculator.calculate_fu(...)` | `RiichiFu.calculate(...)` | 戻り値は `{ details, fu }` |
| `yaku_list/*`（Yaku クラス） | `RiichiYaku`（ID定数・`TABLE`・成立条件の静的関数） | 役は Dictionary `{ id, name, name_ja, han_open, han_closed, is_yakuman, han }` |
| `Aotenjou.calculate_scores` | `RiichiScore.calculate_aotenjou` | |
