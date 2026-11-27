# Godot Asset Store listing (draft)

ストアの「Settings」「Media」「Versions」タブに貼る文面の下書き。

## Asset Name

GDRiichiMahjong

## Summary

Riichi mahjong rules in pure GDScript: shanten, waits, tile acceptance, yaku, fu and scoring.

## Description

GDRiichiMahjong is a riichi (Japanese) mahjong rules library for Godot 4, written in pure GDScript. It has no C# or GDExtension parts, so it works the same on every export platform, including Web and mobile.

It is a port of the Python library MahjongRepository/mahjong 2.3.0 (MIT). The original authors report validating it on more than 26 million four-player winning hands from tenhou.net. This port is compared with the original on more than 20,000 test cases, covering shanten, winning-hand detection, hand splitting, scoring and full hand value.

Features:
- Tile notation: MPSZ strings such as "123m406p789s11z", 34-tile count arrays and 136-tile ID arrays, with red fives.
- Shanten for regular hands, seven pairs and thirteen orphans, with open melds and three-player rules.
- Winning tiles, tile acceptance with the number of tiles left, and the best discard for a 14-tile hand.
- Full hand value: yaku, han, fu and points. All 63 yaku of the original library are supported, including dora, red fives, ura dora and optional local yaku.
- Rule options such as open tanyao, double yakuman, kiriage mangan, kazoe yakuman limits and aotenjou.
- English and Japanese yaku names.

Every script has a class_name, so there is no plugin to enable. Copy addons/riichi_mahjong into your project and call the static functions, for example RiichiShanten.calculate() or RiichiHandCalculator.estimate_hand_value(). An example script is included in addons/riichi_mahjong/examples.

## Tags

mahjong, riichi, card-game, board-game, gdscript, library

## Asset type

Addon

## License

MIT

## AI usage disclosure

The GDScript port, tests and documentation were written with the help of an AI coding assistant (Claude by Anthropic), directed and reviewed by the author. The logic is ported from the MIT-licensed Python library MahjongRepository/mahjong. Correctness was checked by comparing the results with that library on more than 20,000 test cases. The icon and thumbnail were drawn as SVG by the same assistant.

## Media

- Thumbnail (16:9): media/thumbnail.png (1280x720)
- Icon (square, for the legacy Asset Library): media/icon.png (256x256)

## Version

- Name: 0.2.0
- Minimum Godot version: 4.2（4.2.2 / 4.3 / 4.4.1 / 4.5.2 / 4.6.3 / 4.7.2 で確認済み）
- Upload: `GDRiichiMahjong-<version>.zip` attached to the GitHub release (or `sh tools/package.sh`)
- Changelog: see CHANGELOG.md
