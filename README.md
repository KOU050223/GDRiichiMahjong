# GDRiichiMahjong

Riichi mahjong logic for Godot 4, written in pure GDScript.
Shanten, winning-hand detection, waits and tile acceptance, yaku, fu and scoring.

[日本語版 README](README.ja.md)

![GDRiichiMahjong](media/thumbnail.png)

- **Pure GDScript.** No C#, no GDExtension, so it behaves the same on Windows, macOS, Linux, Web, Android and iOS.
- **Pure functions.** Static functions on `RefCounted` classes. No nodes, no file access, no randomness.
- **A faithful port.** Ported from the Python library [MahjongRepository/mahjong](https://github.com/MahjongRepository/mahjong) 2.3.0 (MIT), whose authors report validating it on 26,148,050 four-player and 8,406,421 three-player winning hands from tenhou.net Phoenix replays. The test suite compares this port with the original on more than 20,000 cases.
- **Godot 4.2 or later.** Tested on 4.2.2, 4.3, 4.4.1, 4.5.2, 4.6.3 and 4.7.2.

## Features

| Class | What it does |
|---|---|
| `RiichiTiles` | Tile notation: MPSZ strings (`"123m406p789s11z"`), 34-tile count arrays, 136-tile ID arrays, red fives, dora indicators |
| `RiichiShanten` | Shanten number for regular hands, seven pairs and thirteen orphans, with open melds and three-player rules |
| `RiichiAgari` | Is this a complete hand? (shape only, ignores yaku) |
| `RiichiHandDivider` | Every way to split a complete hand into melds and a pair |
| `RiichiWaits` | Winning tiles, tile acceptance (with tiles left), and the best discard |
| `RiichiHandCalculator` | Full hand value: yaku, han, fu and points |
| `RiichiHandConfig` | Win situation (tsumo, riichi, ippatsu, seat and round wind, honba, ...) and rule options |
| `RiichiMeld` | Called melds: chi, pon, open kan, closed kan, added kan |
| `RiichiYaku` / `RiichiFu` | Yaku definitions (same IDs as the Python library, English and Japanese names) and fu calculation |
| `RiichiScore` | Han and fu to points: limit hands, kiriage mangan, kazoe yakuman, honba, riichi sticks, aotenjou |

All 63 yaku from the Python library are supported, including dora, red fives and ura dora, and the optional local yaku (daisharin, daichisei, paarenchan, renhou as yakuman, sashikomi).

## Installation

1. Copy `addons/riichi_mahjong/` into your project's `addons/` folder (or install it from the Godot Asset Store).
2. That's it. Every script has a `class_name`, so there is no plugin to enable.

## Usage

### Shanten, waits and discards

```gdscript
var hand := RiichiTiles.mpsz_to_34("123m456p789s1122z")

RiichiShanten.calculate(hand)     # 0 (tenpai)
RiichiWaits.get_waits(hand)       # [27, 28] -> 1z and 2z

# Tiles visible on the table: discards, melds, dora indicators
var visible := RiichiTiles.mpsz_to_34("11z")
var u := RiichiWaits.get_ukeire(hand, visible)
# { shanten = 0, tiles = [27, 28], remaining = [0, 2], total = 2 }

# Which tile should I discard from 14 tiles?
var best := RiichiWaits.get_discard_candidates(RiichiTiles.mpsz_to_34("123m456p789s11122z"))[0]
# best.discard (tile index), best.shanten, best.tiles (tiles that help), best.total
```

### Hand value

Hand value uses 136-tile IDs, so red fives can be told apart. `tiles` must include the tiles of called melds.

```gdscript
var tiles := RiichiTiles.mpsz_to_136("123m456p234789s55p")
var win_tile := tiles[3]   # 4p

var config := RiichiHandConfig.new()
config.is_riichi = true
config.is_tsumo = true
config.player_wind = RiichiTiles.EAST   # dealer
config.round_wind = RiichiTiles.EAST
# or: RiichiHandConfig.from_dict({"is_riichi": true, "is_tsumo": true, ...})

var r := RiichiHandCalculator.estimate_hand_value(tiles, win_tile, [], PackedInt32Array(), config)
# r.error == "", r.han == 3, r.fu == 20
# r.cost == { main = 1300, additional = 1300, total = 3900, yaku_level = "", ... }
# r.yaku.map(func(y): return y.name)    == ["Menzen Tsumo", "Riichi", "Pinfu"]
# r.yaku.map(func(y): return y.name_ja) == ["門前清自摸和", "立直", "平和"]
```

Called melds are passed as `RiichiMeld`, using tile IDs taken from `tiles`:

```gdscript
var tiles := RiichiTiles.mpsz_to_136("234m456p678s55p777s")
var chi := RiichiMeld.chi(tiles.slice(0, 3))   # called 234m
var c := RiichiHandConfig.from_dict({"has_open_tanyao": true, "player_wind": RiichiTiles.SOUTH, "round_wind": RiichiTiles.EAST})
var r := RiichiHandCalculator.estimate_hand_value(tiles, tiles[13], [chi], PackedInt32Array(), c)
# open tanyao: 1 han 30 fu, 1000 points
```

- `cost.main` / `cost.additional`: on ron, `main` is what the discarder pays. On tsumo, `main` is what the dealer pays (non-dealer win) or what each player pays (dealer win), and `additional` is what each non-dealer pays.
- When a hand can be split in several ways, the highest-scoring split is used, with the same tie-breaking as the Python library.
- Errors are returned in `r.error` as one of the `RiichiHandCalculator.ERR_*` strings, for example `"no_yaku"`, `"hand_not_winning"` or `"open_hand_riichi_not_allowed"`.

More examples: [`addons/riichi_mahjong/examples/basic_usage.gd`](addons/riichi_mahjong/examples/basic_usage.gd)

```sh
godot --headless -s res://addons/riichi_mahjong/examples/basic_usage.gd
```

### Conventions

- A 34-tile array is a `PackedInt32Array` of length 34 holding tile counts. Indices: 0-8 = 1m-9m, 9-17 = 1p-9p, 18-26 = 1s-9s, 27-33 = East, South, West, North, White, Green, Red.
- In MPSZ strings, `0` is a red five.
- A hand with fewer than 13 or 14 tiles is treated as having called melds for the missing sets (7 tiles = 2 melds called).
- Invalid MPSZ strings: `RiichiTiles.parse_mpsz()` returns `{ ok = false, error = "..." }`, and `mpsz_to_34()` returns an empty array.
- Invalid shanten input returns `RiichiShanten.INVALID` (99), a large positive number so it is never mistaken for tenpai.
- No exceptions and no `push_error`. The only exception is `RiichiHandConfig.from_dict()`, which calls `push_warning` for an unknown key.

## Differences from the Python library

Results (yaku, han, fu, points, errors) match the Python library. The only intentional differences are:

- `RiichiScore` `yaku_level`: the Python library overwrites the label of kazoe yakuman (kazoe sanbaiman) with `"yakuman"` (`"sanbaiman"`). This port returns `"kazoe yakuman"` (`"kazoe sanbaiman"`). Points are the same.
- `RiichiTiles.mpsz_to_136("5555m", true)`: the Python library gives the fourth tile the ID of a 6m. This port uses the red-five ID.
- `RiichiWaits.get_waits` does not list tiles you already hold all four of.

API mapping to the Python library: [docs/SPEC.md](docs/SPEC.md)

## Limitations

- With aotenjou (no limit) scoring, points above 2^62 (several stacked yakuman) do not fit in GDScript's 64-bit integers and are wrong.
- Nuki dora (three-player North) is passed as a count, `RiichiHandConfig.num_nuki_dora`. A `RiichiMeld.Type.NUKI` meld is an error, as in the Python library.

## Tests

The project uses a small, dependency-free test runner:

```sh
godot --headless --path . --import          # first time only, registers class_name scripts
godot --headless --path . -s test/run_tests.gd   # exit code 1 on failure
```

Besides failed assertions, the runner also fails on runtime errors inside a test, on test files that fail to load, and on files with no `test_` methods. Catching runtime errors needs the `Logger` class from Godot 4.5; on older versions only assertions are checked. CI runs the tests on every Godot version listed above.

- `test/test_*.gd`: readable, hand-checked examples
- `test/test_python_reference.gd`: compared with the Python library on 8,848 shanten, 5,348 winning-hand, 1,470 hand-split and 3,696 scoring cases
- `test/test_python_hand_reference.gd`: compared with the Python library on 5,000 full hand-value cases (yaku, han, fu, fu breakdown, points and errors). Every one of the 63 yaku appears at least once.

The reference data is generated from the Python library with a fixed seed:

```sh
uv run --with mahjong==2.3.0 python tools/gen_reference.py
uv run --with mahjong==2.3.0 python tools/gen_hand_reference.py
```

## Releasing

1. Add a `## 0.3.0 (YYYY-MM-DD)` section at the top of `CHANGELOG.md` and commit it.
2. Tag and push: `git tag -a v0.3.0 -m v0.3.0 && git push origin v0.3.0`.
3. GitHub Actions (`.github/workflows/release.yml`) runs the tests on every supported Godot version and, if they pass, creates a GitHub release with the ZIP attached. It stops if the tag does not match the version in `CHANGELOG.md`.
4. Upload the ZIP from the release to the Godot Asset Store by hand. The store has no upload API yet.

Running the release workflow by hand from the Actions tab is a dry run by default: it builds the ZIP and release notes as an artifact without creating a release.

## Credits

- Original library: [MahjongRepository/mahjong](https://github.com/MahjongRepository/mahjong) by the mahjong Python library contributors (MIT). Shanten, agari, hand dividing, yaku, fu and scoring are ported from it.
- This port was written with the help of an AI coding assistant (Claude) and checked against the original library with the tests above.

## License

MIT. See [LICENSE](LICENSE). The license file includes the original library's copyright notice.
