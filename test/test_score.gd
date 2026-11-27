extends RiichiTestCase


func pts(han: int, fu: int, dealer: bool, tsumo: bool, opts: Dictionary = {}) -> Dictionary:
	return RiichiScore.calculate(han, fu, dealer, tsumo, 0, 0, false, opts)


func test_basic_ron() -> void:
	assert_eq(pts(3, 30, false, false).main, 3900)
	assert_eq(pts(1, 30, false, false).main, 1000)
	assert_eq(pts(2, 40, true, false).main, 3900)
	assert_eq(pts(4, 30, true, false).main, 11600)


func test_basic_tsumo() -> void:
	var r := pts(1, 30, false, true)
	assert_eq([r.main, r.additional], [500, 300])
	r = pts(3, 30, true, true)
	assert_eq([r.main, r.additional, r.total], [2000, 2000, 6000])


func test_limits() -> void:
	assert_eq(pts(4, 40, false, false).main, 8000)
	assert_eq(pts(4, 40, false, false).yaku_level, "mangan")
	assert_eq(pts(6, 30, false, false).main, 12000)
	assert_eq(pts(8, 30, true, false).main, 24000)
	assert_eq(pts(11, 30, true, false).main, 36000)
	assert_eq(pts(11, 30, false, false).main, 24000)
	assert_eq(pts(13, 30, false, false).main, 32000)
	assert_eq(pts(13, 30, false, false).yaku_level, "kazoe yakuman")
	assert_eq(RiichiScore.calculate(26, 0, false, false, 0, 0, true).main, 64000)


func test_kiriage() -> void:
	assert_eq(pts(4, 30, false, false).main, 7700)
	assert_eq(pts(4, 30, false, false, {"kiriage": true}).main, 8000)


func test_honba_and_kyoutaku() -> void:
	var r := RiichiScore.calculate(1, 30, false, false, 2, 1)
	assert_eq(r.main_bonus, 600)
	assert_eq(r.total, 1000 + 600 + 1000)
	r = RiichiScore.calculate(1, 30, false, true, 1, 0)
	assert_eq(r.total, 500 + 100 + 2 * (300 + 100))
