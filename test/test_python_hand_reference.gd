extends RiichiTestCase
## Python版 mahjong 2.3.0 の HandCalculator.estimate_hand_value との大量照合。
## フィクスチャの再生成: uv run --with mahjong==2.3.0 python tools/gen_hand_reference.py

const FIXTURE := "res://test/fixtures/python_hand_reference.json"
const MAX_REPORT := 8

static var _data: Dictionary = {}


func _fixture() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	return _data


static func _ints(a: Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	for x in a:
		out.append(int(x))
	return out


func _run_case(c: Dictionary, keys: Array) -> Dictionary:
	var cfg := RiichiHandConfig.new()
	for i in keys.size():
		var key: String = keys[i]
		var v := int(c.config[i])
		if typeof(cfg.get(key)) == TYPE_BOOL:
			cfg.set(key, v != 0)
		else:
			cfg.set(key, v)
	var melds: Array = []
	for m in c.melds:
		melds.append(RiichiMeld.new(int(m[0]) as RiichiMeld.Type, _ints(m[1]), bool(m[2])))
	return RiichiHandCalculator.estimate_hand_value(_ints(c.tiles), int(c.win_tile), melds, _ints(c.dora), cfg, _ints(c.ura))


func test_hand_calculator_matches_python() -> void:
	var data := _fixture()
	var keys: Array = data.config_keys
	var errors := 0
	var cases: Array = data.cases
	for c in cases:
		var r := _run_case(c, keys)
		var got := {
			"error": r.error, "han": r.han, "fu": r.fu,
			"cost": [] if r.cost.is_empty() else [r.cost.main, r.cost.additional, r.cost.main_bonus, r.cost.additional_bonus, r.cost.kyoutaku_bonus, r.cost.total],
			"yaku": r.yaku.map(func(y): return [y.id, y.name, y.han_open, y.han_closed]),
			"fu_details": r.fu_details.map(func(d): return [d.fu, d.reason]),
		}
		var want := {
			"error": c.error, "han": c.han, "fu": c.fu,
			"cost": [] if c.cost.is_empty() else c.cost.slice(0, 6),
			"yaku": c.yaku, "fu_details": c.fu_details,
		}
		var ok := _equals(got, want)
		# yaku_level は数え役満の表記だけ意図的に違う（README 参照）
		if ok and not c.cost.is_empty() and r.cost.yaku_level != c.cost[6] and not String(r.cost.yaku_level).begins_with("kazoe"):
			ok = false
			got["yaku_level"] = r.cost.yaku_level
			want["yaku_level"] = c.cost[6]
		if not ok:
			errors += 1
			if errors <= MAX_REPORT:
				@warning_ignore("integer_division")
				fail("%s win=%s melds=%s\n         期待 %s\n         実際 %s" % [RiichiTiles.tiles_136_to_mpsz(_ints(c.tiles)), RiichiTiles.index_to_string(int(c.win_tile) / 4), c.melds, want, got])
	assert_eq(errors, 0, "/ %d 件" % cases.size())
	assert_true(cases.size() >= 1000)
