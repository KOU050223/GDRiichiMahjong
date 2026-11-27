class_name RiichiWaits
extends RefCounted
## 待ち・受け入れ（有効牌）・打牌候補。
##
## visible_34 には自分の手牌以外で見えている牌（河・副露・ドラ表示牌など）を34種配列で渡す。
## 残り枚数 = 4 - 手牌の枚数 - 見えている枚数（0未満にはしない）。


## テンパイ形（3n+1枚）の待ち牌。和了になる牌の34種インデックスを昇順で返す。
## 自分で4枚持っている牌は引けないので含めない（純カラ判定は get_ukeire の remaining で行う）。
static func get_waits(tiles_34: PackedInt32Array, open_sets_34: Array = []) -> PackedInt32Array:
	var result := PackedInt32Array()
	if not RiichiTiles.is_valid_34(tiles_34):
		return result
	var closed := RiichiTiles.count(tiles_34)
	for meld in open_sets_34:
		closed -= meld.size()
	if closed % 3 != 1:
		return result
	var t := tiles_34.duplicate()
	for i in 34:
		if t[i] >= 4:
			continue
		t[i] += 1
		if RiichiAgari.is_agari(t, open_sets_34):
			result.append(i)
		t[i] -= 1
	return result


## 受け入れ（3n+1枚の手牌に対して、引くとシャンテン数が下がる牌）。
## 戻り値: {
##   shanten: int,                      # 現在のシャンテン数
##   tiles: PackedInt32Array,           # 有効牌（34種インデックス昇順）
##   remaining: PackedInt32Array,       # tiles と同じ並びで、各牌の残り枚数
##   total: int                         # 残り枚数の合計
## }
## 和了済み・不正入力なら tiles は空。
static func get_ukeire(tiles_34: PackedInt32Array, visible_34: PackedInt32Array = PackedInt32Array(), use_chiitoitsu: bool = true, use_kokushi: bool = true) -> Dictionary:
	var result := {"shanten": RiichiShanten.INVALID, "tiles": PackedInt32Array(), "remaining": PackedInt32Array(), "total": 0}
	if not RiichiTiles.is_valid_34(tiles_34) or RiichiTiles.count(tiles_34) % 3 != 1:
		return result
	var current := RiichiShanten.calculate(tiles_34, use_chiitoitsu, use_kokushi)
	result.shanten = current
	if current == RiichiShanten.INVALID or current <= RiichiShanten.AGARI_STATE:
		return result
	var t := tiles_34.duplicate()
	var tiles := PackedInt32Array()
	var remaining := PackedInt32Array()
	var total := 0
	for i in 34:
		if t[i] >= 4:
			continue
		t[i] += 1
		if RiichiShanten.calculate(t, use_chiitoitsu, use_kokushi) < current:
			var rest := 4 - tiles_34[i]
			if visible_34.size() == 34:
				rest -= visible_34[i]
			rest = maxi(rest, 0)
			tiles.append(i)
			remaining.append(rest)
			total += rest
		t[i] -= 1
	result.tiles = tiles
	result.remaining = remaining
	result.total = total
	return result


## 3n+2枚の手牌について、各打牌後のシャンテン数と受け入れを返す。
## 戻り値: Array[Dictionary]。各要素 { discard: int, shanten: int, tiles, remaining, total }。
## 並び: シャンテン数の小さい順 → 受け入れ枚数の多い順 → 牌インデックス順。
## 先頭要素が「最も良い打牌」。STGの有用牌発光などは、先頭と同じ shanten の候補を見ればよい。
static func get_discard_candidates(tiles_34: PackedInt32Array, visible_34: PackedInt32Array = PackedInt32Array(), use_chiitoitsu: bool = true, use_kokushi: bool = true) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not RiichiTiles.is_valid_34(tiles_34) or RiichiTiles.count(tiles_34) % 3 != 2:
		return out
	var t := tiles_34.duplicate()
	for i in 34:
		if t[i] == 0:
			continue
		t[i] -= 1
		var u := get_ukeire(t, visible_34, use_chiitoitsu, use_kokushi)
		u["discard"] = i
		out.append(u)
		t[i] += 1
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.shanten != b.shanten:
			return a.shanten < b.shanten
		if a.total != b.total:
			return a.total > b.total
		return a.discard < b.discard
	)
	return out
