class_name RiichiTiles
extends RefCounted
## 牌の表現と変換。
##
## 34種配列（tiles_34）: 長さ34の PackedInt32Array。各要素はその種類の枚数（0〜4）。
##   0-8 = 1m-9m, 9-17 = 1p-9p, 18-26 = 1s-9s, 27-33 = 東南西北白發中
## 136配列（tiles_136）: 牌1枚ずつのID。id / 4 が34種インデックス。
##   赤5は Python版 mahjong と同じく 16(0m), 52(0p), 88(0s)。
## MPSZ文字列: "123m406p789s1122z"。0 は赤5。z は 1-7 のみ。
##
## すべて副作用のない静的関数。Node / OS / 乱数には触れない。

const MAN := 0
const PIN := 9
const SOU := 18
const HONOR := 27

const EAST := 27
const SOUTH := 28
const WEST := 29
const NORTH := 30
const HAKU := 31
const HATSU := 32
const CHUN := 33

const FIVE_RED_MAN := 16
const FIVE_RED_PIN := 52
const FIVE_RED_SOU := 88
const AKA_DORAS: Array[int] = [FIVE_RED_MAN, FIVE_RED_PIN, FIVE_RED_SOU]

const TERMINAL_INDICES: Array[int] = [0, 8, 9, 17, 18, 26]
const HONOR_INDICES: Array[int] = [27, 28, 29, 30, 31, 32, 33]
const TERMINAL_AND_HONOR_INDICES: Array[int] = [0, 8, 9, 17, 18, 26, 27, 28, 29, 30, 31, 32, 33]

const _SUIT_CHARS := "mpsz"


## 空の34種配列を返す。
static func empty_34() -> PackedInt32Array:
	var arr := PackedInt32Array()
	arr.resize(34)
	arr.fill(0)
	return arr


## 長さ34・各要素0〜4なら true。
static func is_valid_34(tiles_34: PackedInt32Array) -> bool:
	if tiles_34.size() != 34:
		return false
	for c in tiles_34:
		if c < 0 or c > 4:
			return false
	return true


static func count(tiles_34: PackedInt32Array) -> int:
	var total := 0
	for c in tiles_34:
		total += c
	return total


static func is_honor(index: int) -> bool:
	return index >= HONOR


static func is_terminal(index: int) -> bool:
	return index < HONOR and (index % 9 == 0 or index % 9 == 8)


## 么九牌（老頭牌＋字牌）
static func is_yaochu(index: int) -> bool:
	return is_honor(index) or is_terminal(index)


## 0=萬, 1=筒, 2=索, 3=字
static func suit_of(index: int) -> int:
	@warning_ignore("integer_division")
	return index / 9 if index < HONOR else 3


## 数牌なら 1〜9、字牌なら 1〜7（東=1 … 中=7）
static func number_of(index: int) -> int:
	return (index % 9) + 1 if index < HONOR else index - HONOR + 1


## 34種インデックス → "5m" / "1z"
static func index_to_string(index: int) -> String:
	if index < 0 or index > 33:
		return ""
	return str(number_of(index)) + _SUIT_CHARS[suit_of(index)]


## "5m" / "0p" / "7z" → 34種インデックス。不正なら -1。
static func string_to_index(s: String) -> int:
	var r := parse_mpsz(s)
	if not r.ok or count(r.tiles_34) != 1:
		return -1
	for i in 34:
		if r.tiles_34[i] == 1:
			return i
	return -1


## MPSZ文字列を解析する。
## 戻り値: { ok: bool, error: String, tiles_34: PackedInt32Array,
##          aka: PackedInt32Array(萬,筒,索 の赤5枚数), order: PackedInt32Array(出現順の34種インデックス) }
## 不正文字・接尾辞なしの数字・z の 0/8/9・同種5枚以上を検出する。空白は無視。
static func parse_mpsz(s: String) -> Dictionary:
	var tiles := empty_34()
	var aka := PackedInt32Array([0, 0, 0])
	var order := PackedInt32Array()
	var pending := PackedInt32Array()  # 未確定の数字（0-9）
	for ch in s:
		if ch == " " or ch == "\t" or ch == "\n":
			continue
		if ch >= "0" and ch <= "9":
			pending.append(ch.unicode_at(0) - 48)
			continue
		var suit := -1
		match ch:
			"m": suit = 0
			"p": suit = 1
			"s": suit = 2
			"z", "h": suit = 3
		if suit < 0:
			return _parse_error("不正な文字 '%s'" % ch)
		if pending.is_empty():
			return _parse_error("'%s' の前に数字がありません" % ch)
		for d in pending:
			var index := -1
			if suit == 3:
				if d < 1 or d > 7:
					return _parse_error("字牌は 1-7z のみです: %d%s" % [d, ch])
				index = HONOR + d - 1
			else:
				if d == 0:
					aka[suit] += 1
					index = suit * 9 + 4
				else:
					index = suit * 9 + d - 1
			tiles[index] += 1
			if tiles[index] > 4:
				return _parse_error("%s が5枚以上あります" % index_to_string(index))
			order.append(index)
		pending.clear()
	if not pending.is_empty():
		return _parse_error("末尾の数字に m/p/s/z がありません")
	return {"ok": true, "error": "", "tiles_34": tiles, "aka": aka, "order": order}


static func _parse_error(msg: String) -> Dictionary:
	return {"ok": false, "error": msg, "tiles_34": PackedInt32Array(), "aka": PackedInt32Array(), "order": PackedInt32Array()}


## MPSZ → 34種配列。不正なら空配列（size 0）。
static func mpsz_to_34(s: String) -> PackedInt32Array:
	return parse_mpsz(s).tiles_34


## 34種配列 → MPSZ。aka（[萬,筒,索]の赤枚数）を渡すとその枚数だけ 5 を 0 で表記する。
static func to_mpsz(tiles_34: PackedInt32Array, aka: PackedInt32Array = PackedInt32Array()) -> String:
	var out := ""
	for suit in 4:
		var part := ""
		var base := suit * 9
		var n := 7 if suit == 3 else 9
		for k in n:
			var c := tiles_34[base + k]
			var red := 0
			if suit < 3 and k == 4 and aka.size() > suit:
				red = mini(aka[suit], c)
			for j in c - red:
				part += str(k + 1)
			for j in red:
				part += "0"
		if part != "":
			out += part + _SUIT_CHARS[suit]
	return out


## MPSZ → 136配列（Python版 TilesConverter.one_line_string_to_136_array 相当）。
## has_aka_dora=true のとき "0" は赤5ID、"5" は赤以外の5に割り当てる。
static func mpsz_to_136(s: String, has_aka_dora: bool = false) -> PackedInt32Array:
	var r := parse_mpsz(s)
	if not r.ok:
		return PackedInt32Array()
	var used := {}
	var result := PackedInt32Array()
	# 赤を先に確定させる
	var red_left: PackedInt32Array = r.aka.duplicate()
	for index in r.order:
		var base: int = index * 4
		var suit := suit_of(index)
		var tile_id := -1
		if has_aka_dora and suit < 3 and index % 9 == 4 and red_left[suit] > 0 and not used.has(AKA_DORAS[suit]):
			tile_id = AKA_DORAS[suit]
			red_left[suit] -= 1
		else:
			for k in 4:
				var cand := base + k
				if has_aka_dora and cand in AKA_DORAS:
					continue
				if not used.has(cand):
					tile_id = cand
					break
			if tile_id < 0:
				# 赤ではない5を4枚書いた場合は、残る赤IDを使う
				for k in 4:
					if not used.has(base + k):
						tile_id = base + k
						break
		used[tile_id] = true
		result.append(tile_id)
	return result


## 136配列 → 34種配列
static func from_136(tiles_136: PackedInt32Array) -> PackedInt32Array:
	var arr := empty_34()
	for t in tiles_136:
		@warning_ignore("integer_division")
		arr[t / 4] += 1
	return arr


## 34種配列 → 136配列（各種類の先頭IDから順に割り当て）
static func to_136(tiles_34: PackedInt32Array) -> PackedInt32Array:
	var result := PackedInt32Array()
	for i in 34:
		for k in tiles_34[i]:
			result.append(i * 4 + k)
	return result


## 136配列 → MPSZ。print_aka_dora=true なら赤5IDを 0 で表記。
static func tiles_136_to_mpsz(tiles_136: PackedInt32Array, print_aka_dora: bool = false) -> String:
	var aka := PackedInt32Array([0, 0, 0])
	if print_aka_dora:
		for t in tiles_136:
			var k := AKA_DORAS.find(t)
			if k >= 0:
				aka[k] += 1
	return to_mpsz(from_136(tiles_136), aka)


## 136配列中の赤5の枚数
static func count_aka(tiles_136: PackedInt32Array) -> int:
	var n := 0
	for t in tiles_136:
		if t in AKA_DORAS:
			n += 1
	return n


## ドラ表示牌（34種）→ ドラ（34種）。三麻では 2m-8m がないので 1m 表示なら 9m。
static func dora_from_indicator(indicator: int, is_three_player: bool = false) -> int:
	if is_three_player and indicator == 0:
		return 8
	if indicator < HONOR:
		var base := indicator - indicator % 9
		return base + (indicator % 9 + 1) % 9
	if indicator <= NORTH:
		return EAST + (indicator - EAST + 1) % 4
	return HAKU + (indicator - HAKU + 1) % 3
