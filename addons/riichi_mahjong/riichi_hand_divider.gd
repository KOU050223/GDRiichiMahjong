class_name RiichiHandDivider
extends RefCounted
## 和了形の分解。Python版 mahjong 2.3.0 の hand_calculating/divider.py を移植。
##
## 役と符は分解によって変わるため、可能な分解をすべて返す。
## 例: 111222333m456p77s → 刻子×3 と 順子×3 の2通り。
## 戻り値: Array（分解の一覧）。各分解は Array[PackedInt32Array]（ブロックごとの34種インデックス列）。
##   ブロックは (先頭牌, 種類[槓子<刻子<対子<順子]) 順、分解同士はその辞書順で並ぶ（Python版と同順）。
## melds_34: 副露を34種インデックス列で渡す（[0,1,2]=チー, [5,5,5]=ポン, [5,5,5,5]=カン）。
##   tiles_34 には副露牌も含めること（Python版と同じ）。

enum BlockType { QUAD, TRIPLET, PAIR, SEQUENCE }


static func divide_hand(tiles_34: PackedInt32Array, melds_34: Array = []) -> Array:
	if not RiichiTiles.is_valid_34(tiles_34):
		return []
	var meld_blocks: Array[int] = []
	var pure := tiles_34.duplicate()
	for meld in melds_34:
		var b := _meld_to_block(meld)
		if b < 0:
			return []
		meld_blocks.append(b)
		for idx in meld:
			pure[idx] -= 1
	for c in pure:
		if c < 0:
			return []

	var man := _decompose_suit(pure, 0)
	var pin := _decompose_suit(pure, 9)
	var sou := _decompose_suit(pure, 18)
	var honors := _decompose_honors(pure)

	var combinations: Array = []
	if meld_blocks.is_empty():
		var chiitoi := _decompose_chiitoitsu(pure)
		if not chiitoi.is_empty():
			combinations.append(chiitoi)

	for a in man:
		for b in pin:
			for c in sou:
				for d in honors:
					var blocks: Array[int] = []
					blocks.append_array(a)
					blocks.append_array(b)
					blocks.append_array(c)
					blocks.append_array(d)
					var num_pair := 0
					for blk in blocks:
						if blk % 4 == BlockType.PAIR:
							num_pair += 1
					if num_pair != 1:
						continue
					blocks.append_array(meld_blocks)
					if blocks.size() != 5:
						continue
					blocks.sort()
					combinations.append(blocks)

	combinations.sort_custom(_less_blocks)
	var result: Array = []
	for blocks in combinations:
		var hand: Array[PackedInt32Array] = []
		for blk in blocks:
			hand.append(block_tiles(blk))
		result.append(hand)
	return result


## ブロックキー（tile*4 + BlockType）→ 34種インデックス列
static func block_tiles(block: int) -> PackedInt32Array:
	@warning_ignore("integer_division")
	var tile := block / 4
	match block % 4:
		BlockType.QUAD: return PackedInt32Array([tile, tile, tile, tile])
		BlockType.TRIPLET: return PackedInt32Array([tile, tile, tile])
		BlockType.PAIR: return PackedInt32Array([tile, tile])
		_: return PackedInt32Array([tile, tile + 1, tile + 2])


static func _meld_to_block(meld) -> int:
	var t: Array = Array(meld)
	t.sort()
	if t.is_empty():
		return -1
	var first: int = t[0]
	if t.size() == 4 and t[3] == first and t[1] == first and t[2] == first:
		return first * 4 + BlockType.QUAD
	if t.size() == 3:
		if t[1] == first and t[2] == first:
			return first * 4 + BlockType.TRIPLET
		if first < 27 and first % 9 <= 6 and t[1] == first + 1 and t[2] == first + 2:
			return first * 4 + BlockType.SEQUENCE
	return -1


static func _less_blocks(a: Array, b: Array) -> bool:
	for k in mini(a.size(), b.size()):
		if a[k] != b[k]:
			return a[k] < b[k]
	return a.size() < b.size()


static func _decompose_chiitoitsu(pure: PackedInt32Array) -> Array[int]:
	var blocks: Array[int] = []
	for i in 34:
		if pure[i] == 2:
			blocks.append(i * 4 + BlockType.PAIR)
		elif pure[i] != 0:
			return []
	if blocks.size() == 7:
		return blocks
	return []


## 1色ぶん（suit = 0/9/18）を分解。分解不能なら []、牌がなければ [[]]。
static func _decompose_suit(pure: PackedInt32Array, suit: int) -> Array:
	var hand := pure.slice(suit, suit + 9)
	var remaining := RiichiTiles.count(hand)
	var empty: Array[int] = []
	var combinations := _decompose_without_pair(hand, empty, 0, suit, remaining)
	if combinations.is_empty():
		for pair in 9:
			if hand[pair] < 2:
				continue
			hand[pair] -= 2
			var blocks: Array[int] = [(suit + pair) * 4 + BlockType.PAIR]
			combinations.append_array(_decompose_without_pair(hand, blocks, 0, suit, remaining - 2))
			hand[pair] += 2
	return combinations


static func _decompose_without_pair(hand: PackedInt32Array, blocks: Array[int], i: int, suit: int, remaining: int) -> Array:
	if i == 9:
		return [blocks] if remaining == 0 else []
	if hand[i] == 0:
		return _decompose_without_pair(hand, blocks, i + 1, suit, remaining)
	var combinations: Array = []
	if i < 7 and hand[i] >= 1 and hand[i + 1] >= 1 and hand[i + 2] >= 1:
		hand[i] -= 1
		hand[i + 1] -= 1
		hand[i + 2] -= 1
		var nb := blocks.duplicate()
		nb.append((suit + i) * 4 + BlockType.SEQUENCE)
		combinations.append_array(_decompose_without_pair(hand, nb, i, suit, remaining - 3))
		hand[i] += 1
		hand[i + 1] += 1
		hand[i + 2] += 1
	if hand[i] >= 3:
		hand[i] -= 3
		var nb := blocks.duplicate()
		nb.append((suit + i) * 4 + BlockType.TRIPLET)
		combinations.append_array(_decompose_without_pair(hand, nb, i + 1, suit, remaining - 3))
		hand[i] += 3
	return combinations


static func _decompose_honors(pure: PackedInt32Array) -> Array:
	var has_pair := false
	var blocks: Array[int] = []
	for k in 7:
		var c := pure[27 + k]
		match c:
			0:
				continue
			2:
				if has_pair:
					return []
				blocks.append((27 + k) * 4 + BlockType.PAIR)
				has_pair = true
			3:
				blocks.append((27 + k) * 4 + BlockType.TRIPLET)
			_:
				return []
	return [blocks]
