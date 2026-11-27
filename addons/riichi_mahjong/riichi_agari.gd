class_name RiichiAgari
extends RefCounted
## 和了形の判定（役の有無は見ない）。Python版 mahjong 2.3.0 の mahjong/agari.py を移植。
##
## 4面子1雀頭・七対子・国士無双のいずれかの形なら true。
## 副露がある場合は open_sets_34（例: [[0,1,2], [27,27,27]]）を渡すと、その牌を差し引いて残りを判定する。
## 手牌だけ渡す場合は、面子数 0〜4 ＋ 雀頭1 の形なら true（足りない面子は副露済みとみなす）。


static func is_agari(tiles_34: PackedInt32Array, open_sets_34: Array = []) -> bool:
	if tiles_34.size() != 34:
		return false
	var t := tiles_34
	if not open_sets_34.is_empty():
		t = tiles_34.duplicate()
		for meld in open_sets_34:
			for idx in meld:
				t[idx] -= 1
	for c in t:
		if c < 0 or c > 4:
			return false

	var j := 0
	for k in range(27, 34):
		j |= 1 << t[k]
	if j >= 0x10:
		return false

	# 国士無双
	if (j & 3) == 2:
		var prod := 1
		for k in RiichiTiles.TERMINAL_AND_HONOR_INDICES:
			prod *= t[k]
		if prod == 2:
			return true

	# 七対子
	if not (j & 10):
		var pairs := 0
		for c in t:
			if c == 2:
				pairs += 1
		if pairs == 7:
			return true

	if j & 2:
		return false

	var n00 := t[0] + t[3] + t[6]
	var n01 := t[1] + t[4] + t[7]
	var n02 := t[2] + t[5] + t[8]
	var n10 := t[9] + t[12] + t[15]
	var n11 := t[10] + t[13] + t[16]
	var n12 := t[11] + t[14] + t[17]
	var n20 := t[18] + t[21] + t[24]
	var n21 := t[19] + t[22] + t[25]
	var n22 := t[20] + t[23] + t[26]

	var n0 := (n00 + n01 + n02) % 3
	if n0 == 1:
		return false
	var n1 := (n10 + n11 + n12) % 3
	if n1 == 1:
		return false
	var n2 := (n20 + n21 + n22) % 3
	if n2 == 1:
		return false

	var pair_groups := int(n0 == 2) + int(n1 == 2) + int(n2 == 2)
	for k in range(27, 34):
		pair_groups += int(t[k] == 2)
	if pair_groups != 1:
		return false

	var nn0 := (n00 + n01 * 2) % 3
	var m0 := _to_meld(t, 0)
	var nn1 := (n10 + n11 * 2) % 3
	var m1 := _to_meld(t, 9)
	var nn2 := (n20 + n21 * 2) % 3
	var m2 := _to_meld(t, 18)

	if j & 4:
		return not (n0 | nn0 | n1 | nn1 | n2 | nn2) and _is_mentsu(m0) and _is_mentsu(m1) and _is_mentsu(m2)
	if n0 == 2:
		return not (n1 | nn1 | n2 | nn2) and _is_mentsu(m1) and _is_mentsu(m2) and _is_atama_mentsu(nn0, m0)
	if n1 == 2:
		return not (n2 | nn2 | n0 | nn0) and _is_mentsu(m2) and _is_mentsu(m0) and _is_atama_mentsu(nn1, m1)
	return not (n0 | nn0 | n1 | nn1) and _is_mentsu(m0) and _is_mentsu(m1) and _is_atama_mentsu(nn2, m2)


static func _is_mentsu(m: int) -> bool:
	var a := m & 7
	var b := 0
	var c := 0
	if a == 1 or a == 4:
		b = 1
		c = 1
	elif a == 2:
		b = 2
		c = 2
	m >>= 3
	a = (m & 7) - b
	if a < 0:
		return false
	for _k in 6:
		b = c
		c = 0
		if a == 1 or a == 4:
			b += 1
			c += 1
		elif a == 2:
			b += 2
			c += 2
		m >>= 3
		a = (m & 7) - b
		if a < 0:
			return false
	m >>= 3
	a = (m & 7) - c
	return a == 0 or a == 3


static func _is_atama_mentsu(nn: int, m: int) -> bool:
	var shifts: Array[int]
	match nn:
		0: shifts = [6, 15, 24]
		1: shifts = [3, 12, 21]
		2: shifts = [0, 9, 18]
		_: return false
	for s in shifts:
		if (m & (7 << s)) >= (2 << s) and _is_mentsu(m - (2 << s)):
			return true
	return false


static func _to_meld(t: PackedInt32Array, d: int) -> int:
	var m := 0
	for k in 9:
		m |= t[d + k] << (3 * k)
	return m
