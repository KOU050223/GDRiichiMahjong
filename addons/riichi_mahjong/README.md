# GDRiichiMahjong

Riichi mahjong logic for Godot 4 in pure GDScript: shanten, winning-hand detection, waits and tile acceptance, yaku, fu and scoring.

Every script has a `class_name`, so there is no plugin to enable. Copy this folder to `res://addons/riichi_mahjong/` and use the classes directly.

```gdscript
var hand := RiichiTiles.mpsz_to_34("123m456p789s1122z")
RiichiShanten.calculate(hand)   # 0 = tenpai
RiichiWaits.get_waits(hand)     # [27, 28] = 1z, 2z

var tiles := RiichiTiles.mpsz_to_136("123m456p234789s55p")
var config := RiichiHandConfig.from_dict({"is_riichi": true, "is_tsumo": true, "player_wind": RiichiTiles.EAST, "round_wind": RiichiTiles.EAST})
var r := RiichiHandCalculator.estimate_hand_value(tiles, tiles[3], [], PackedInt32Array(), config)
# r.han == 3, r.fu == 20, r.cost.total == 3900, yaku: Menzen Tsumo, Riichi, Pinfu
```

| Class | What it does |
|---|---|
| `RiichiTiles` | MPSZ strings, 34-tile and 136-tile arrays, red fives, dora indicators |
| `RiichiShanten` | Shanten (regular, seven pairs, thirteen orphans) |
| `RiichiAgari` / `RiichiHandDivider` | Complete-hand check and every way to split a hand |
| `RiichiWaits` | Winning tiles, tile acceptance, best discard |
| `RiichiHandCalculator` | Yaku, han, fu and points (configure with `RiichiHandConfig` and `RiichiMeld`) |
| `RiichiScore` | Han and fu to points |

More examples: `examples/basic_usage.gd` (run with `godot --headless -s res://addons/riichi_mahjong/examples/basic_usage.gd`).

Ported from [MahjongRepository/mahjong](https://github.com/MahjongRepository/mahjong) 2.3.0 (MIT). MIT licensed; see `LICENSE` in this folder, which also contains the original library's copyright notice.
