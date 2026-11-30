class_name RiichiShanten
extends RefCounted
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


## 入力の検査を省いた calculate（四麻のみ）。n は手牌の枚数。RiichiWaits の内側のループ用
static func _calculate_unchecked(tiles_34: PackedInt32Array, n: int, use_chiitoitsu: bool, use_kokushi: bool) -> int:
	var result := _regular_unchecked(tiles_34, n, false)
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
	return _regular_unchecked(tiles_34, n, is_three_player)


# ---------------------------------------------------------------- 通常形の計算
#
# Python版の通常形は、萬子・筒子・索子を 1m から順に「刻子・順子・雀頭・搭子・孤立牌」へ
# 分ける全探索で、分け方ごとに (面子数, 搭子数, 雀頭数, 孤立牌の集合) から値を出して最小を取る。
# 順子や搭子は色をまたがないので、全体の分け方は「色ごとの分け方」の組み合わせ（直積）になる。
# そこで色ごとに、到達できる (面子数, 搭子数, 雀頭数, 孤立牌の有無, 孤立牌がすべて4枚持ちの牌か) を
# 列挙して色の並び（9枚ぶんの枚数）ごとにキャッシュし、最後に組み合わせて同じ式で最小を取る。
# 打牌候補や受け入れの計算では同じ並びが何度も出るので、ほとんどがキャッシュから取れる。
#
# 状態は1つの int に詰める: bit0-3 面子, bit4-7 搭子, bit8-11 雀頭,
# bit12 孤立牌がある, bit13 孤立牌がすべて4枚持ちの牌（孤立牌がなければ 1）。
# 面子・搭子・雀頭はそれぞれ 15 を超えないので、足し算でそのまま合算できる。

const _COUNT_MASK := 0xFFF
const _ISO_ANY := 1 << 12
const _ISO_ALL_FOUR := 1 << 13
## キャッシュがこれを超えたら捨てる（9枚の並びは最大 5^9 通り。通常の対局ではここまで増えない）
const _SUIT_CACHE_LIMIT := 100000

static var _suit_cache: Dictionary = {}
static var _suit_cache_mutex := Mutex.new()


static func _regular_unchecked(tiles_34: PackedInt32Array, n: int, is_three_player: bool) -> int:
	# 足りない面子は副露済みとみなす
	@warning_ignore("integer_division")
	var melds := (14 - n) / 3
	var pairs := 0
	var jidahai := 0
	var four_copies := 0
	var isolated := 0
	# 字牌（三麻では 1m・9m も）は順子にならないので、枚数だけで先に数える
	var flag_pos := 0
	for idx in _HONOR_LIKE_3P if is_three_player else _HONOR_LIKE:
		var c := tiles_34[idx]
		if c == 4:
			melds += 1
			jidahai += 1
			four_copies |= 1 << flag_pos
			isolated |= 1 << flag_pos
		elif c == 3:
			melds += 1
		elif c == 2:
			pairs += 1
		elif c == 1:
			isolated |= 1 << flag_pos
		flag_pos += 1
	if jidahai and n % 3 == 2:
		jidahai -= 1
	var base := melds | (pairs << 8)
	if isolated:
		base |= _ISO_ANY
		if (four_copies | isolated) == four_copies:
			base |= _ISO_ALL_FOUR
	else:
		base |= _ISO_ALL_FOUR

	var states := PackedInt32Array([base])
	# 三麻は萬子を飛ばす（1m/9m は上で字牌と一緒に数えた）
	for suit in range(1 if is_three_player else 0, 3):
		var off := suit * 9
		var key := 0
		for k in 9:
			key = key * 5 + tiles_34[off + k]
		if key == 0:
			continue
		states = _combine(states, _suit_states(tiles_34, off, key))

	var best := 8
	for st in states:
		var m := st & 0xF
		var t := (st >> 4) & 0xF
		var p := (st >> 8) & 0xF
		var ret := 8 - m * 2 - t - p
		var kouho := m + t
		if p:
			kouho += p - 1
		elif (st & _ISO_ANY) and (st & _ISO_ALL_FOUR):
			# 雀頭がなく、孤立牌がすべて4枚使い切りの牌なら単騎にできない
			ret += 1
		if kouho > 4:
			ret += kouho - 4
		if ret != AGARI_STATE and ret < jidahai:
			ret = jidahai
		if ret < best:
			best = ret
			if best == AGARI_STATE:
				break
	return best


const _HONOR_LIKE: Array[int] = [27, 28, 29, 30, 31, 32, 33]
const _HONOR_LIKE_3P: Array[int] = [27, 28, 29, 30, 31, 32, 33, 0, 8]


## 2つの状態集合の組み合わせ（直積）。面子・搭子・雀頭は足し、孤立牌の有無は OR、4枚持ちかは AND
static func _combine(a: PackedInt32Array, b: PackedInt32Array) -> PackedInt32Array:
	# 片方が1つなら重複を気にせずそのまま並べる（重複があっても最小値は変わらない）
	if a.size() == 1:
		var x := a[0]
		var out := PackedInt32Array()
		out.resize(b.size())
		for k in b.size():
			var y := b[k]
			out[k] = ((x & _COUNT_MASK) + (y & _COUNT_MASK)) | ((x | y) & _ISO_ANY) | ((x & y) & _ISO_ALL_FOUR)
		return out
	var seen := {}
	for x in a:
		for y in b:
			var z := ((x & _COUNT_MASK) + (y & _COUNT_MASK)) | ((x | y) & _ISO_ANY) | ((x & y) & _ISO_ALL_FOUR)
			seen[z] = true
	return PackedInt32Array(seen.keys())


## 1色（tiles_34[off..off+8]）の分け方で到達できる状態の一覧。key は9枚の枚数を5進数にしたもの
static func _suit_states(tiles_34: PackedInt32Array, off: int, key: int) -> PackedInt32Array:
	_suit_cache_mutex.lock()
	var cached: Variant = _suit_cache.get(key)
	_suit_cache_mutex.unlock()
	if cached != null:
		return cached
	var e := _SuitEnumerator.new(tiles_34.slice(off, off + 9))
	e.run(0)
	var result := PackedInt32Array(e.states.keys())
	_suit_cache_mutex.lock()
	if _suit_cache.size() >= _SUIT_CACHE_LIMIT:
		_suit_cache.clear()
	_suit_cache[key] = result
	_suit_cache_mutex.unlock()
	return result


## 1色ぶんの全探索。分け方の手順は Python版の通常形と同じ（色の中だけで閉じている）。
## 再帰の中では関数呼び出しを減らすため、面子・搭子・孤立牌の出し入れを直接書いている
class _SuitEnumerator:
	var _tiles: PackedInt32Array
	var _four := 0
	var _melds := 0
	var _tatsu := 0
	var _pairs := 0
	var _isolated := 0
	## 到達した状態の集合（キーだけ使う）
	var states := {}

	func _init(suit_tiles: PackedInt32Array) -> void:
		_tiles = suit_tiles
		for i in 9:
			if _tiles[i] == 4:
				_four |= 1 << i

	func _record() -> void:
		var st := _melds | (_tatsu << 4) | (_pairs << 8)
		if _isolated:
			st |= _ISO_ANY
			if (_four | _isolated) == _four:
				st |= _ISO_ALL_FOUR
		else:
			st |= _ISO_ALL_FOUR
		states[st] = true

	func run(i: int) -> void:
		while i < 9 and _tiles[i] == 0:
			i += 1
		if i >= 9:
			_record()
			return
		var i1 := i + 1
		var i2 := i + 2

		if _tiles[i] == 4:
			# 刻子
			_tiles[i] -= 3
			_melds += 1
			if i < 7 and _tiles[i2]:
				if _tiles[i1]:
					_tiles[i] -= 1; _tiles[i1] -= 1; _tiles[i2] -= 1; _melds += 1
					run(i1)
					_tiles[i] += 1; _tiles[i1] += 1; _tiles[i2] += 1; _melds -= 1
				_tiles[i] -= 1; _tiles[i2] -= 1; _tatsu += 1
				run(i1)
				_tiles[i] += 1; _tiles[i2] += 1; _tatsu -= 1
			if i < 8 and _tiles[i1]:
				_tiles[i] -= 1; _tiles[i1] -= 1; _tatsu += 1
				run(i1)
				_tiles[i] += 1; _tiles[i1] += 1; _tatsu -= 1
			var had := _isolated
			_tiles[i] -= 1; _isolated |= 1 << i
			run(i1)
			_tiles[i] += 1; _isolated = had
			_tiles[i] += 3
			_melds -= 1
			# 雀頭
			_tiles[i] -= 2
			_pairs += 1
			if i < 7 and _tiles[i2]:
				if _tiles[i1]:
					_tiles[i] -= 1; _tiles[i1] -= 1; _tiles[i2] -= 1; _melds += 1
					run(i)
					_tiles[i] += 1; _tiles[i1] += 1; _tiles[i2] += 1; _melds -= 1
				_tiles[i] -= 1; _tiles[i2] -= 1; _tatsu += 1
				run(i1)
				_tiles[i] += 1; _tiles[i2] += 1; _tatsu -= 1
			if i < 8 and _tiles[i1]:
				_tiles[i] -= 1; _tiles[i1] -= 1; _tatsu += 1
				run(i1)
				_tiles[i] += 1; _tiles[i1] += 1; _tatsu -= 1
			_tiles[i] += 2
			_pairs -= 1

		if _tiles[i] == 3:
			_tiles[i] -= 3
			_melds += 1
			run(i1)
			_tiles[i] += 3
			_melds -= 1
			_tiles[i] -= 2
			_pairs += 1
			if i < 7 and _tiles[i1] and _tiles[i2]:
				_tiles[i] -= 1; _tiles[i1] -= 1; _tiles[i2] -= 1; _melds += 1
				run(i1)
				_tiles[i] += 1; _tiles[i1] += 1; _tiles[i2] += 1; _melds -= 1
			else:
				if i < 7 and _tiles[i2]:
					_tiles[i] -= 1; _tiles[i2] -= 1; _tatsu += 1
					run(i1)
					_tiles[i] += 1; _tiles[i2] += 1; _tatsu -= 1
				if i < 8 and _tiles[i1]:
					_tiles[i] -= 1; _tiles[i1] -= 1; _tatsu += 1
					run(i1)
					_tiles[i] += 1; _tiles[i1] += 1; _tatsu -= 1
			_tiles[i] += 2
			_pairs -= 1
			if i < 7 and _tiles[i2] >= 2 and _tiles[i1] >= 2:
				_tiles[i] -= 2; _tiles[i1] -= 2; _tiles[i2] -= 2; _melds += 2
				run(i)
				_tiles[i] += 2; _tiles[i1] += 2; _tiles[i2] += 2; _melds -= 2

		if _tiles[i] == 2:
			_tiles[i] -= 2
			_pairs += 1
			run(i1)
			_tiles[i] += 2
			_pairs -= 1
			if i < 7 and _tiles[i2] and _tiles[i1]:
				_tiles[i] -= 1; _tiles[i1] -= 1; _tiles[i2] -= 1; _melds += 1
				run(i)
				_tiles[i] += 1; _tiles[i1] += 1; _tiles[i2] += 1; _melds -= 1

		if _tiles[i] == 1:
			if i < 6 and _tiles[i1] == 1 and _tiles[i2] and _tiles[i + 3] != 4:
				_tiles[i] -= 1; _tiles[i1] -= 1; _tiles[i2] -= 1; _melds += 1
				run(i2)
				_tiles[i] += 1; _tiles[i1] += 1; _tiles[i2] += 1; _melds -= 1
			else:
				var had := _isolated
				_tiles[i] -= 1; _isolated |= 1 << i
				run(i1)
				_tiles[i] += 1; _isolated = had
				if i < 7 and _tiles[i2]:
					if _tiles[i1]:
						_tiles[i] -= 1; _tiles[i1] -= 1; _tiles[i2] -= 1; _melds += 1
						run(i1)
						_tiles[i] += 1; _tiles[i1] += 1; _tiles[i2] += 1; _melds -= 1
					_tiles[i] -= 1; _tiles[i2] -= 1; _tatsu += 1
					run(i1)
					_tiles[i] += 1; _tiles[i2] += 1; _tatsu -= 1
				if i < 8 and _tiles[i1]:
					_tiles[i] -= 1; _tiles[i1] -= 1; _tatsu += 1
					run(i1)
					_tiles[i] += 1; _tiles[i1] += 1; _tatsu -= 1
