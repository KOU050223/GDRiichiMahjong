extends SceneTree
## Usage examples for GDRiichiMahjong.
## Run from your project root:
##   godot --headless -s res://addons/riichi_mahjong/examples/basic_usage.gd


func _init() -> void:
	_shanten_and_waits()
	_discard_advice()
	_hand_value()
	_open_hand()
	quit()


func _shanten_and_waits() -> void:
	print("--- Shanten and waits ---")
	var hand := RiichiTiles.mpsz_to_34("123m456p789s1122z")
	print("shanten: ", RiichiShanten.calculate(hand))  # 0 = tenpai
	var waits := RiichiWaits.get_waits(hand)
	print("waits: ", Array(waits).map(RiichiTiles.index_to_string))  # ["1z", "2z"]

	# Tiles already visible on the table (discards, melds, dora indicators)
	var visible := RiichiTiles.mpsz_to_34("11z")
	var ukeire := RiichiWaits.get_ukeire(hand, visible)
	print("tiles left to win on: ", ukeire.total)  # 2 (1z is gone)


func _discard_advice() -> void:
	print("--- Best discard ---")
	var hand := RiichiTiles.mpsz_to_34("123m456p789s11122z")
	var best: Dictionary = RiichiWaits.get_discard_candidates(hand)[0]
	print("discard %s -> shanten %d, %d tiles accept" % [RiichiTiles.index_to_string(best.discard), best.shanten, best.total])


func _hand_value() -> void:
	print("--- Hand value (riichi, tsumo, pinfu as dealer) ---")
	var tiles := RiichiTiles.mpsz_to_136("123m456p234789s55p")
	var win_tile := tiles[3]  # 4p
	var config := RiichiHandConfig.new()
	config.is_riichi = true
	config.is_tsumo = true
	config.player_wind = RiichiTiles.EAST
	config.round_wind = RiichiTiles.EAST
	var result := RiichiHandCalculator.estimate_hand_value(tiles, win_tile, [], PackedInt32Array(), config)
	if result.error != "":
		print("error: ", result.error)
		return
	print("%d han %d fu, %d points (%d all)" % [result.han, result.fu, result.cost.total, result.cost.main])
	for yaku: Dictionary in result.yaku:
		print("  %s / %s: %d han" % [yaku.name, yaku.name_ja, yaku.han])


func _open_hand() -> void:
	print("--- Open hand (kuitan) ---")
	var tiles := RiichiTiles.mpsz_to_136("234m456p678s55p777s")
	var chi := RiichiMeld.chi(tiles.slice(0, 3))  # called 234m
	var config := RiichiHandConfig.from_dict({
		"has_open_tanyao": true,
		"player_wind": RiichiTiles.SOUTH,
		"round_wind": RiichiTiles.EAST,
	})
	var result := RiichiHandCalculator.estimate_hand_value(tiles, tiles[13], [chi], PackedInt32Array(), config)
	print("%d han %d fu, %d points" % [result.han, result.fu, result.cost.main])
