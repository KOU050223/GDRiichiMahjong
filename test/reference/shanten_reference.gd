extends RefCounted
## 最適化前の RiichiShanten（Python版 mahjong 2.3.0 からそのまま移植した全探索）。
## 高速版の結果が変わっていないかを test_shanten_fast.gd で突き合わせるためだけに置いている。
## シャンテン数計算。Python版 mahjong 2.3.0 の mahjong/shanten.py を移植。
##
## -1 = 和了, 0 = テンパイ, 1以上 = シャンテン数。
## 手牌の枚数は 3n+1 か 3n+2（1,2,4,5,7,8,10,11,13,14）。足りない面子は副露済みとみなす。
## 不正入力（15枚以上・3の倍数・5枚以上の同種・三麻で2m-8m）は INVALID を返す。

const AGARI_STATE := -1
const TENPAI_STATE := 0
## 不正入力。誤ってテンパイ扱いされないよう大きな正数にしている。
const INVALID := 99


## 通常形・七対子・国士無双の最小シャンテン数。
## 七対子と国士は手牌が13枚以上（門前）のときだけ考慮する。
static func calculate(tiles_34: PackedInt32Array, use_chiitoitsu: bool = true, use_kokushi: bool = true, is_three_player: bool = false) -> int:
	var result := regular(tiles_34, is_three_player)
	if result == INVALID:
		return INVALID
	var n := RiichiTiles.count(tiles_34)
	if n >= 13:
		if use_chiitoitsu:
			result = mini(result, chiitoitsu(tiles_34))
		if use_kokushi:
			result = mini(result, kokushi(tiles_34))
	return result


static func chiitoitsu(tiles_34: PackedInt32Array) -> int:
	var pairs := 0
	var kinds := 0
	for c in tiles_34:
		if c >= 2:
			pairs += 1
		if c >= 1:
			kinds += 1
	if pairs == 7:
		return AGARI_STATE
	return 6 - pairs + (7 - kinds if kinds < 7 else 0)


static func kokushi(tiles_34: PackedInt32Array) -> int:
	var has_pair := false
	var terminals := 0
	for i in RiichiTiles.TERMINAL_AND_HONOR_INDICES:
		if tiles_34[i] >= 2:
			has_pair = true
		if tiles_34[i] != 0:
			terminals += 1
	return 13 - terminals - (1 if has_pair else 0)


## 通常形（4面子1雀頭）のシャンテン数。
static func regular(tiles_34: PackedInt32Array, is_three_player: bool = false) -> int:
	if not RiichiTiles.is_valid_34(tiles_34):
		return INVALID
	var n := RiichiTiles.count(tiles_34)
	if n > 14 or n % 3 == 0:
		return INVALID
	if is_three_player:
		for i in range(1, 8):
			if tiles_34[i] != 0:
				return INVALID
	var s := _RegularShanten.new(tiles_34)
	return s.calculate(n, is_three_player)


class _RegularShanten:
	var _tiles: PackedInt32Array
	var _number_melds := 0
	var _number_tatsu := 0
	var _number_pairs := 0
	var _number_jidahai := 0
	var _flag_four_copies := 0
	var _flag_isolated_tiles := 0
	var _min_shanten := 8

	func _init(tiles_34: PackedInt32Array) -> void:
		_tiles = tiles_34.duplicate()

	func calculate(count_of_tiles: int, is_three_player: bool) -> int:
		_remove_honor_and_terminal_man_tiles(count_of_tiles, is_three_player)
		@warning_ignore("integer_division")
		var init_mentsu := (14 - count_of_tiles) / 3
		for i in 27:
			if _tiles[i] == 4:
				_flag_four_copies |= 1 << i
		_number_melds += init_mentsu
		# 三麻は萬子を飛ばして 1p から走査（1m/9m は字牌と一緒に前処理済み）
		_run(9 if is_three_player else 0)
		return _min_shanten

	func _run(depth: int) -> void:
		if _min_shanten == AGARI_STATE:
			return
		while depth < 27 and _tiles[depth] == 0:
			depth += 1
		if depth >= 27:
			_update_result()
			return

		var i := depth % 9

		if _tiles[depth] == 4:
			_increase_set(depth)
			if i < 7 and _tiles[depth + 2]:
				if _tiles[depth + 1]:
					_increase_syuntsu(depth)
					_run(depth + 1)
					_decrease_syuntsu(depth)
				_increase_tatsu_second(depth)
				_run(depth + 1)
				_decrease_tatsu_second(depth)
			if i < 8 and _tiles[depth + 1]:
				_increase_tatsu_first(depth)
				_run(depth + 1)
				_decrease_tatsu_first(depth)
			_increase_isolated_tile(depth)
			_run(depth + 1)
			_decrease_isolated_tile(depth)
			_decrease_set(depth)
			_increase_pair(depth)
			if i < 7 and _tiles[depth + 2]:
				if _tiles[depth + 1]:
					_increase_syuntsu(depth)
					_run(depth)
					_decrease_syuntsu(depth)
				_increase_tatsu_second(depth)
				_run(depth + 1)
				_decrease_tatsu_second(depth)
			if i < 8 and _tiles[depth + 1]:
				_increase_tatsu_first(depth)
				_run(depth + 1)
				_decrease_tatsu_first(depth)
			_decrease_pair(depth)

		if _tiles[depth] == 3:
			_increase_set(depth)
			_run(depth + 1)
			_decrease_set(depth)
			_increase_pair(depth)
			if i < 7 and _tiles[depth + 1] and _tiles[depth + 2]:
				_increase_syuntsu(depth)
				_run(depth + 1)
				_decrease_syuntsu(depth)
			else:
				if i < 7 and _tiles[depth + 2]:
					_increase_tatsu_second(depth)
					_run(depth + 1)
					_decrease_tatsu_second(depth)
				if i < 8 and _tiles[depth + 1]:
					_increase_tatsu_first(depth)
					_run(depth + 1)
					_decrease_tatsu_first(depth)
			_decrease_pair(depth)
			if i < 7 and _tiles[depth + 2] >= 2 and _tiles[depth + 1] >= 2:
				_increase_syuntsu(depth)
				_increase_syuntsu(depth)
				_run(depth)
				_decrease_syuntsu(depth)
				_decrease_syuntsu(depth)

		if _tiles[depth] == 2:
			_increase_pair(depth)
			_run(depth + 1)
			_decrease_pair(depth)
			if i < 7 and _tiles[depth + 2] and _tiles[depth + 1]:
				_increase_syuntsu(depth)
				_run(depth)
				_decrease_syuntsu(depth)

		if _tiles[depth] == 1:
			if i < 6 and _tiles[depth + 1] == 1 and _tiles[depth + 2] and _tiles[depth + 3] != 4:
				_increase_syuntsu(depth)
				_run(depth + 2)
				_decrease_syuntsu(depth)
			else:
				_increase_isolated_tile(depth)
				_run(depth + 1)
				_decrease_isolated_tile(depth)
				if i < 7 and _tiles[depth + 2]:
					if _tiles[depth + 1]:
						_increase_syuntsu(depth)
						_run(depth + 1)
						_decrease_syuntsu(depth)
					_increase_tatsu_second(depth)
					_run(depth + 1)
					_decrease_tatsu_second(depth)
				if i < 8 and _tiles[depth + 1]:
					_increase_tatsu_first(depth)
					_run(depth + 1)
					_decrease_tatsu_first(depth)

	func _update_result() -> void:
		var ret := 8 - _number_melds * 2 - _number_tatsu - _number_pairs
		var kouho := _number_melds + _number_tatsu
		if _number_pairs:
			kouho += _number_pairs - 1
		elif _flag_four_copies and _flag_isolated_tiles and (_flag_four_copies | _flag_isolated_tiles) == _flag_four_copies:
			ret += 1
		if kouho > 4:
			ret += kouho - 4
		if ret != AGARI_STATE and ret < _number_jidahai:
			ret = _number_jidahai
		_min_shanten = mini(_min_shanten, ret)

	func _increase_set(k: int) -> void:
		_tiles[k] -= 3
		_number_melds += 1

	func _decrease_set(k: int) -> void:
		_tiles[k] += 3
		_number_melds -= 1

	func _increase_pair(k: int) -> void:
		_tiles[k] -= 2
		_number_pairs += 1

	func _decrease_pair(k: int) -> void:
		_tiles[k] += 2
		_number_pairs -= 1

	func _increase_syuntsu(k: int) -> void:
		_tiles[k] -= 1
		_tiles[k + 1] -= 1
		_tiles[k + 2] -= 1
		_number_melds += 1

	func _decrease_syuntsu(k: int) -> void:
		_tiles[k] += 1
		_tiles[k + 1] += 1
		_tiles[k + 2] += 1
		_number_melds -= 1

	func _increase_tatsu_first(k: int) -> void:
		_tiles[k] -= 1
		_tiles[k + 1] -= 1
		_number_tatsu += 1

	func _decrease_tatsu_first(k: int) -> void:
		_tiles[k] += 1
		_tiles[k + 1] += 1
		_number_tatsu -= 1

	func _increase_tatsu_second(k: int) -> void:
		_tiles[k] -= 1
		_tiles[k + 2] -= 1
		_number_tatsu += 1

	func _decrease_tatsu_second(k: int) -> void:
		_tiles[k] += 1
		_tiles[k + 2] += 1
		_number_tatsu -= 1

	func _increase_isolated_tile(k: int) -> void:
		_tiles[k] -= 1
		_flag_isolated_tiles |= 1 << k

	func _decrease_isolated_tile(k: int) -> void:
		_tiles[k] += 1
		_flag_isolated_tiles &= ~(1 << k)

	func _remove_honor_and_terminal_man_tiles(nc: int, is_three_player: bool) -> void:
		var four_copies := 0
		var isolated := 0
		var indices: Array[int] = [27, 28, 29, 30, 31, 32, 33]
		if is_three_player:
			indices.append_array([0, 8])
		for flag_pos in indices.size():
			var idx := indices[flag_pos]
			var c := _tiles[idx]
			if c == 4:
				_number_melds += 1
				_number_jidahai += 1
				four_copies |= 1 << flag_pos
				isolated |= 1 << flag_pos
			if c == 3:
				_number_melds += 1
			if c == 2:
				_number_pairs += 1
			if c == 1:
				isolated |= 1 << flag_pos
		if _number_jidahai and nc % 3 == 2:
			_number_jidahai -= 1
		if isolated:
			_flag_isolated_tiles |= 1 << 27
			if (four_copies | isolated) == four_copies:
				_flag_four_copies |= 1 << 27
