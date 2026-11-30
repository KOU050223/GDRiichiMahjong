extends RiichiTestCase
## 高速化したシャンテン数計算が、最適化前の全探索（test/reference/shanten_reference.gd）と
## 同じ値を返すかを大量の手牌で突き合わせる。
## Python版との照合（test_python_reference.gd）は無作為な手が中心なので、ここでは
## 偏った手（清一色・4枚持ち・字牌の4枚・三麻）を多めに作る。

const Reference := preload("res://test/reference/shanten_reference.gd")
const SIZES := [1, 2, 4, 5, 7, 8, 10, 11, 13, 14]
const CASES := 20000
const MAX_REPORT := 10


func test_regular_matches_reference_on_python_fixture() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://test/fixtures/python_reference.json"))
	var errors := 0
	for c in data.shanten:
		var t := h(c.tiles)
		var want: int = Reference.regular(t, c.three)
		var got := RiichiShanten.regular(t, c.three)
		if got != want:
			errors += 1
			if errors <= MAX_REPORT:
				fail("%s: 期待 %d / 実際 %d (三麻=%s)" % [c.tiles, want, got, c.three])
	assert_eq(errors, 0)


func test_regular_matches_reference_on_skewed_random_hands() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261130
	var errors := 0
	for k in CASES:
		var three := k % 5 == 0
		var t := _random_hand(rng, SIZES[rng.randi() % SIZES.size()], three)
		var want: int = Reference.calculate(t, true, true, three)
		var got := RiichiShanten.calculate(t, true, true, three)
		var want_r: int = Reference.regular(t, three)
		var got_r := RiichiShanten.regular(t, three)
		if got != want or got_r != want_r:
			errors += 1
			if errors <= MAX_REPORT:
				fail("%s: 期待 %d/%d / 実際 %d/%d (三麻=%s)" % [RiichiTiles.to_mpsz(t), want_r, want, got_r, got, three])
	assert_eq(errors, 0, "/ %d 件" % CASES)


func test_ukeire_matches_brute_force() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var errors := 0
	var cases := 0
	for k in 1500:
		var n: int = [1, 4, 7, 10, 13][k % 5]
		var t := _random_hand(rng, n, false)
		for chi in [true, false]:
			var got := RiichiWaits.get_ukeire(t, PackedInt32Array(), chi, chi)
			var want := _ukeire_brute(t, chi)
			cases += 1
			if got.shanten != want.shanten or got.tiles != want.tiles:
				errors += 1
				if errors <= MAX_REPORT:
					fail("%s (七対・国士=%s): 期待 %s %s / 実際 %s %s" % [RiichiTiles.to_mpsz(t), chi, want.shanten, want.tiles, got.shanten, got.tiles])
	assert_eq(errors, 0, "/ %d 件" % cases)


func test_discard_candidates_match_brute_force() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var errors := 0
	for k in 150:
		var t := _random_hand(rng, 14, false)
		var got := RiichiWaits.get_discard_candidates(t)
		var want: Array = []
		for i in 34:
			if t[i] == 0:
				continue
			t[i] -= 1
			var u := _ukeire_brute(t, true)
			want.append([i, u.shanten, u.tiles])
			t[i] += 1
		var got_set: Array = []
		for c in got:
			got_set.append([c.discard, c.shanten, c.tiles])
		got_set.sort()
		want.sort()
		if got_set != want:
			errors += 1
			if errors <= MAX_REPORT:
				fail("%s: 打牌候補が違う" % RiichiTiles.to_mpsz(t))
	assert_eq(errors, 0)


## 最適化前と同じやり方（34種すべてを足して全探索）の受け入れ
func _ukeire_brute(tiles_34: PackedInt32Array, chi: bool) -> Dictionary:
	var current: int = Reference.calculate(tiles_34, chi, chi)
	var tiles := PackedInt32Array()
	if current <= RiichiShanten.AGARI_STATE or current == RiichiShanten.INVALID:
		return {"shanten": current, "tiles": tiles}
	var t := tiles_34.duplicate()
	for i in 34:
		if t[i] >= 4:
			continue
		t[i] += 1
		if Reference.calculate(t, chi, chi) < current:
			tiles.append(i)
		t[i] -= 1
	return {"shanten": current, "tiles": tiles}


## 偏った手を作る。色を1〜2種に絞ったり、同じ牌を4枚にしたりする
func _random_hand(rng: RandomNumberGenerator, n: int, three: bool) -> PackedInt32Array:
	var pool: Array[int] = []
	var mode := rng.randi() % 4
	# 三麻の萬子は 1m・9m しかないので、色を選ぶときは筒子・索子から選ぶ
	var suits: Array = [1, 2] if three else [0, 1, 2]
	var kinds: Array[int] = []
	match mode:
		0:  # 全種
			for i in 34:
				kinds.append(i)
		1:  # 1色（清一色）
			var s: int = suits[rng.randi() % suits.size()]
			for i in 9:
				kinds.append(s * 9 + i)
		2:  # 1色＋字牌
			var s: int = suits[rng.randi() % suits.size()]
			for i in 9:
				kinds.append(s * 9 + i)
			for i in range(27, 34):
				kinds.append(i)
		3:  # 2色
			var a := rng.randi() % 3
			var b := (a + 1 + rng.randi() % 2) % 3
			if three:
				a = 1
				b = 2
			for i in 9:
				kinds.append(a * 9 + i)
				kinds.append(b * 9 + i)
	for i in kinds:
		if three and i >= 1 and i <= 7:
			continue
		for c in 4:
			pool.append(i)
	var t := PackedInt32Array()
	t.resize(34)
	# 4枚持ちを作りやすくする
	if rng.randf() < 0.3 and n >= 4:
		var x: int = pool[rng.randi() % pool.size()]
		t[x] = 4
	while RiichiTiles.count(t) < n:
		var x: int = pool[rng.randi() % pool.size()]
		if t[x] < 4:
			t[x] += 1
	return t
