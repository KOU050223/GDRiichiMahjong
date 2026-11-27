class_name RiichiMeld
extends RefCounted
## 副露（チー・ポン・カン・加槓・抜きドラ）。Python版 mahjong 2.3.0 の mahjong/meld.py を移植。
## tiles は136配列のID。暗槓は KAN で opened = false。

enum Type { CHI, PON, KAN, SHOUMINKAN, NUKI }

var type: Type
var tiles: PackedInt32Array
var opened: bool
## 鳴いた牌（136形式）。点数計算では使わない。-1 = 不明
var called_tile: int


func _init(meld_type: Type = Type.CHI, meld_tiles: PackedInt32Array = PackedInt32Array(), is_opened: bool = true, called: int = -1) -> void:
	type = meld_type
	tiles = meld_tiles
	opened = is_opened
	called_tile = called


static func chi(meld_tiles: PackedInt32Array) -> RiichiMeld:
	return RiichiMeld.new(Type.CHI, meld_tiles, true)


static func pon(meld_tiles: PackedInt32Array) -> RiichiMeld:
	return RiichiMeld.new(Type.PON, meld_tiles, true)


## 明槓（大明槓）。is_opened = false で暗槓。
static func kan(meld_tiles: PackedInt32Array, is_opened: bool = true) -> RiichiMeld:
	return RiichiMeld.new(Type.KAN, meld_tiles, is_opened)


static func shouminkan(meld_tiles: PackedInt32Array) -> RiichiMeld:
	return RiichiMeld.new(Type.SHOUMINKAN, meld_tiles, true)


## MPSZ から副露を作る（例: RiichiMeld.from_mpsz(RiichiMeld.Type.PON, "777z")）。
## 手牌側と同じ136 IDを使う必要があるので、通常は tiles_136 から切り出した ID で new() すること。
static func from_mpsz(meld_type: Type, mpsz: String, is_opened: bool = true, has_aka_dora: bool = false) -> RiichiMeld:
	return RiichiMeld.new(meld_type, RiichiTiles.mpsz_to_136(mpsz, has_aka_dora), is_opened)


func tiles_34() -> PackedInt32Array:
	var out := PackedInt32Array()
	for t in tiles:
		@warning_ignore("integer_division")
		out.append(t / 4)
	return out


func sorted_tiles_34() -> PackedInt32Array:
	var out := tiles_34()
	out.sort()
	return out


func is_kan() -> bool:
	return type == Type.KAN or type == Type.SHOUMINKAN


func is_valid() -> bool:
	var t := sorted_tiles_34()
	var ok := false
	match type:
		Type.CHI:
			@warning_ignore("integer_division")
			ok = t.size() == 3 and t[0] + 1 == t[1] and t[1] + 1 == t[2] and t[0] < 27 and t[0] / 9 == t[2] / 9
		Type.PON:
			ok = t.size() == 3 and t[0] == t[1] and t[1] == t[2]
		Type.KAN, Type.SHOUMINKAN:
			ok = t.size() == 4 and t[0] == t[3]
		Type.NUKI:
			ok = t.size() > 0 and t.size() <= 4
			for x in t:
				if x != RiichiTiles.NORTH:
					ok = false
		_:
			return false
	return ok and (opened or type == Type.KAN or type == Type.NUKI)
