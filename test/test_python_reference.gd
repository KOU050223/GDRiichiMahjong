extends RiichiTestCase
## Python版 mahjong 2.3.0 の出力（test/fixtures/python_reference.json）とのランダム大量照合。
## フィクスチャの再生成: uv run --with mahjong==2.3.0 python tools/gen_reference.py

const FIXTURE := "res://test/fixtures/python_reference.json"
const MAX_REPORT := 10

static var _data: Dictionary = {}


func _fixture() -> Dictionary:
	if _data.is_empty():
		var text := FileAccess.get_file_as_string(FIXTURE)
		_data = JSON.parse_string(text)
	return _data


func _report(errors: int, label: String, msg: String) -> void:
	if errors <= MAX_REPORT:
		fail("%s: %s" % [label, msg])


func test_shanten_matches_python() -> void:
	var errors := 0
	var cases: Array = _fixture().shanten
	for c in cases:
		var t := h(c.tiles)
		var three: bool = c.three
		var got := [RiichiShanten.regular(t, three), RiichiShanten.chiitoitsu(t), RiichiShanten.kokushi(t), RiichiShanten.calculate(t, true, true, three)]
		var want := [int(c.regular), int(c.chiitoitsu), int(c.kokushi), int(c.total)]
		if got != want:
			errors += 1
			_report(errors, c.tiles, "[通常,七対,国士,最小] 期待 %s / 実際 %s (三麻=%s)" % [want, got, three])
	assert_eq(errors, 0, "/ %d 件" % cases.size())
	assert_true(cases.size() > 1000, "フィクスチャ件数")


func test_agari_matches_python() -> void:
	var errors := 0
	var cases: Array = _fixture().agari
	for c in cases:
		var got := RiichiAgari.is_agari(h(c.tiles))
		if got != c.agari:
			errors += 1
			_report(errors, c.tiles, "期待 %s / 実際 %s" % [c.agari, got])
	assert_eq(errors, 0, "/ %d 件" % cases.size())


func test_divider_matches_python() -> void:
	var errors := 0
	var cases: Array = _fixture().divider
	for c in cases:
		var got := RiichiHandDivider.divide_hand(h(c.tiles))
		if not _equals(got, c.result):
			errors += 1
			_report(errors, c.tiles, "期待 %s / 実際 %s" % [c.result, got])
	assert_eq(errors, 0, "/ %d 件" % cases.size())


func test_waits_consistent_with_shanten() -> void:
	# 待ちがある ⇔ テンパイ（3n+1枚の門前手）。ライブラリ内部の整合性確認。
	var errors := 0
	for c in _fixture().shanten:
		var t := h(c.tiles)
		if RiichiTiles.count(t) % 3 != 1 or c.three:
			continue
		var tenpai := RiichiShanten.calculate(t) == 0
		var waits := RiichiWaits.get_waits(t)
		var u := RiichiWaits.get_ukeire(t)
		if tenpai != (waits.size() > 0) or (tenpai and not _equals(waits, u.tiles)):
			errors += 1
			_report(errors, c.tiles, "シャンテン %d / 待ち %s / 受け入れ %s" % [RiichiShanten.calculate(t), waits, u.tiles])
	assert_eq(errors, 0)


func test_scores_match_python() -> void:
	var errors := 0
	var cases: Array = _fixture().scores
	for c in cases:
		var han := int(c[0])
		var is_yakuman := bool(c[6])
		var kazoe := int(c[8])
		var r := RiichiScore.calculate(han, int(c[1]), bool(c[2]), bool(c[3]), int(c[4]), int(c[5]), is_yakuman, {"kiriage": bool(c[7]), "kazoe_limit": kazoe})
		var got := [r.main, r.additional, r.main_bonus, r.additional_bonus, r.kyoutaku_bonus, r.total]
		var want := [int(c[9]), int(c[10]), int(c[11]), int(c[12]), int(c[13]), int(c[14])]
		# Python版は数え役満/数え三倍満の yaku_level を "yakuman"/"sanbaiman" で上書きしてしまう。
		# こちらは "kazoe yakuman"/"kazoe sanbaiman" を残すので、その場合だけ yaku_level を比較しない。
		var kazoe_applied := han >= 13 and not is_yakuman and kazoe != RiichiScore.KazoeLimit.NO_LIMIT
		if got != want or (not kazoe_applied and r.yaku_level != c[15]):
			errors += 1
			_report(errors, str(c.slice(0, 9)), "期待 %s %s / 実際 %s %s" % [want, c[15], got, r.yaku_level])
	assert_eq(errors, 0, "/ %d 件" % cases.size())
