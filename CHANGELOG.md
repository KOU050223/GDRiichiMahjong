# Changelog

## 0.2.1 (2026-12-01)

- Faster shanten: the regular-hand search now enumerates each suit separately and caches the result by suit pattern (same results as before; checked against the previous implementation on the Python fixture and 20,000 skewed random hands)
- Faster tile acceptance and discard candidates: tiles with no neighbour within two in the same suit skip the regular-hand search (about 5x faster for `get_discard_candidates`)

## 0.2.0 (2026-11-28)

First public release.

- Tiles: MPSZ strings, 34-tile and 136-tile arrays, red fives, dora indicators
- Shanten for regular hands, seven pairs and thirteen orphans (open melds, three-player rules)
- Complete-hand check and hand dividing
- Waits, tile acceptance and discard candidates
- Hand value: all 63 yaku of the Python library, fu, points (kiriage, kazoe limits, aotenjou, nagashi mangan)
- Compared with the Python library `mahjong` 2.3.0 on more than 20,000 cases
- Supports Godot 4.2 and later (tested on 4.2.2, 4.3, 4.4.1, 4.5.2, 4.6.3 and 4.7.2)
