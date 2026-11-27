# GDRiichiMahjong

Godot 4 用のリーチ麻雀ロジックライブラリ。純 GDScript なので Windows / macOS / Linux / Web / Android / iOS で同じ挙動になります。

[English README](README.md)

- 移植元: [MahjongRepository/mahjong](https://github.com/MahjongRepository/mahjong)（Python, MIT）2.3.0。天鳳鳳凰卓の和了 26,148,050件（四麻）と 8,406,421件（三麻）で検証されたと公表されているライブラリです
- 対応: Godot 4.2 以降。4.2.2・4.3・4.4.1・4.5.2・4.6.3・4.7.2 でテストが通ることを確認済み

## 機能

| クラス | 内容 |
|---|---|
| `RiichiTiles` | 牌表現。MPSZ文字列 ⇔ 34種配列 ⇔ 136配列、赤5、ドラ表示牌 |
| `RiichiShanten` | シャンテン数（通常形・七対子・国士無双、副露あり、三麻） |
| `RiichiAgari` | 和了形の判定（役は見ない） |
| `RiichiHandDivider` | 和了形の全分解（役・符は分解によって変わるため） |
| `RiichiWaits` | 待ち牌・受け入れ（残り枚数つき）・打牌候補 |
| `RiichiScore` | 翻・符 → 点数（満貫以上、切り上げ満貫、数え役満、本場・供託、青天井） |
| `RiichiHandCalculator` | 和了点の一括計算（役・翻・符・点数）。Python版 `HandCalculator.estimate_hand_value` 相当 |
| `RiichiHandConfig` | 和了時の状況（ツモ・リーチ・一発・嶺上・自風・場風・本場など）とルール設定 |
| `RiichiMeld` | 副露（チー・ポン・明槓・暗槓・加槓） |
| `RiichiYaku` / `RiichiFu` | 役の定義（Python版と同じID、英名・日本語名つき）と成立条件、符計算 |

役は Python版にある63種すべて（ドラ・赤ドラ・裏ドラ、ローカル役の大車輪・大七星・八連荘・人和役満・オープン立直への放銃を含む）に対応しています。

## 導入

`addons/riichi_mahjong/` を自分のプロジェクトの `addons/` にコピーしてください（Godot Asset Store からも入れられるようにする予定です）。各スクリプトに `class_name` があるので、プラグインを有効にしなくてもそのまま使えます。

使用例: [`addons/riichi_mahjong/examples/basic_usage.gd`](addons/riichi_mahjong/examples/basic_usage.gd)（`godot --headless -s res://addons/riichi_mahjong/examples/basic_usage.gd` で実行）

## 使い方

```gdscript
var hand := RiichiTiles.mpsz_to_34("123m456p789s1122z")

RiichiShanten.calculate(hand)         # 0（テンパイ）
RiichiWaits.get_waits(hand)           # [27, 28]（1z と 2z のシャンポン待ち）

# 有効牌と残り枚数。visible には河・副露・ドラ表示牌など、自分以外に見えている牌を渡す
var visible := RiichiTiles.mpsz_to_34("11z")
var u := RiichiWaits.get_ukeire(hand, visible)
# { shanten = 0, tiles = [27, 28], remaining = [0, 2], total = 2 }

# 14枚の手で、どれを切るのが良いか
var best := RiichiWaits.get_discard_candidates(RiichiTiles.mpsz_to_34("123m456p789s11122z"))[0]
# best.discard（切る牌）, best.shanten, best.tiles（有効牌）, best.total

RiichiAgari.is_agari(RiichiTiles.mpsz_to_34("123m456p789s11222z"))   # true
RiichiHandDivider.divide_hand(RiichiTiles.mpsz_to_34("111222333m456p77s"))  # 2通り

RiichiScore.calculate(3, 30, false, false).main   # 3900（子 3翻30符 ロン）
```

### 和了点の計算

入力は Python版と同じく136形式です（赤5を区別するため）。手牌 `tiles` には副露した牌も含めます。

```gdscript
var tiles := RiichiTiles.mpsz_to_136("123m456p234789s55p")
var win_tile := tiles[3]   # 4p（和了牌は tiles に含まれる136 ID）

var config := RiichiHandConfig.new()
config.is_riichi = true
config.is_tsumo = true
config.player_wind = RiichiTiles.EAST   # 親
config.round_wind = RiichiTiles.EAST
# Dictionary でも作れる: RiichiHandConfig.from_dict({"is_riichi": true, ...})

var r := RiichiHandCalculator.estimate_hand_value(tiles, win_tile, [], PackedInt32Array(), config)
# r.error == ""、r.han == 3、r.fu == 20
# r.cost == { main = 1300, additional = 1300, total = 3900, yaku_level = "", ... }
# r.yaku.map(func(y): return y.name_ja) == ["門前清自摸和", "立直", "平和"]
# r.fu_details == [{ fu = 20, reason = "base" }]
```

副露は `RiichiMeld` で渡します。牌IDは `tiles` 中のものを使ってください。

```gdscript
var tiles := RiichiTiles.mpsz_to_136("234m456p678s55p777s")
var chi := RiichiMeld.chi(tiles.slice(0, 3))          # 234m をチー
var c := RiichiHandConfig.from_dict({"has_open_tanyao": true, "player_wind": RiichiTiles.SOUTH, "round_wind": RiichiTiles.EAST})
var r := RiichiHandCalculator.estimate_hand_value(tiles, tiles[13], [chi], PackedInt32Array(), c)
# 喰いタン 1翻30符 1000点
```

- `cost.main` / `cost.additional`: ロンなら `main` が放銃者の支払い。ツモなら `main` は親（子のツモ）または各家（親のツモ）、`additional` は子1人あたり。
- 分解が複数ある手は、Python版と同じ基準（点数 → 役満か → 翻 → 符 → 符の内訳合計）で最も高いものを選びます。
- エラーは `r.error` に `RiichiHandCalculator.ERR_*` の文字列が入ります（役なし `"no_yaku"`、和了形でない `"hand_not_winning"`、副露してリーチ `"open_hand_riichi_not_allowed"` など、Python版と同じ30種）。

### 入力と戻り値の決まり

- 手牌は 34種配列 `PackedInt32Array`（長さ34）。インデックスは 0-8 = 1m-9m、9-17 = 1p-9p、18-26 = 1s-9s、27-33 = 東南西北白發中。
- 枚数が 3n+1 / 3n+2 に満たない手牌は、足りない面子を副露済みとみなします（例: 7枚は2副露）。
- MPSZ の `0` は赤5です。不正な文字列は `RiichiTiles.parse_mpsz()` が `{ ok = false, error = "..." }` を返し、`mpsz_to_34()` は空配列を返します。
- シャンテン数の不正入力（15枚以上、3の倍数枚、同種5枚以上）は `RiichiShanten.INVALID`（99）を返します。テンパイと取り違えないよう大きな正数にしています。
- 例外も `push_error` も使いません（`RiichiHandConfig.from_dict` に未知のキーを渡したときだけ `push_warning` します）。どの関数も Node・OS・ファイル・乱数に触れない純粋関数です。

## テスト

依存のない自前の小さなランナー（`test/run_tests.gd`）を使っています（GdUnit4 は不要）。
アサーションの失敗に加えて、次の場合も FAIL として数え、終了コード 1 を返します。

- テスト中の実行時エラー（null 参照・存在しないキーなど）。`OS.add_logger` でエラーを拾っているので、検出できるのは Godot 4.5 以降です。それより古い Godot ではアサーションだけで判定します
- 文法エラーなどで読み込めないテストファイル
- `RiichiTestCase` を継承していないファイル、`test_` メソッドが1つもないファイル

```sh
godot --headless --path . -s test/run_tests.gd   # 失敗があれば終了コード 1
```

- `test/test_*.gd`: 手で検算できる例（牌変換・シャンテン・和了/分解・待ち/受け入れ・点数・和了点計算）
- `test/test_python_reference.gd`: Python版の出力との大量照合。シャンテン 8,848件・和了判定 5,348件・分解 1,470件・点数 3,696件
- `test/test_python_hand_reference.gd`: 和了点計算の大量照合 5,000件。役・翻・符・符の内訳・点数・エラーをすべて比較。63種の役がすべて1回以上出る

照合データは `tools/` のスクリプトで作ります（乱数シード固定）。

```sh
uv run --with mahjong==2.3.0 python tools/gen_reference.py        # シャンテン・和了・分解・点数表
uv run --with mahjong==2.3.0 python tools/gen_hand_reference.py   # 和了点計算
```

`gen_hand_reference.py` は和了形を無作為に組み、副露（チー・ポン・明槓・暗槓・加槓）・ドラ・状況・ルール設定も無作為に選びます。約1割は矛盾した状況（副露してリーチなど）にして、エラー判定も照合しています。別シードの3万件でも全件一致を確認しました。

## Python版との違い

計算結果（役・翻・符・点数・エラー）は Python版と一致させています。違いは次の点だけです。

- `RiichiScore` の `yaku_level`: Python版は数え役満（数え三倍満）の名前を `"yakuman"`（`"sanbaiman"`）で上書きしてしまいます。こちらは `"kazoe yakuman"`（`"kazoe sanbaiman"`）を返します。点数は同じです。
- `RiichiTiles.mpsz_to_136("5555m", true)`: Python版は4枚目に 6m のIDを割り当てますが、こちらは赤5のIDを使います。
- `RiichiWaits.get_waits`: 自分で4枚持っている牌は待ちに含めません。Python版の `Agari.is_agari` に5枚目を足すと和了扱いになる手がありますが、シャンテン数ではテンパイにならないので、それに合わせています。

Python版との API の対応表: [docs/SPEC.md](docs/SPEC.md)

## 制限

- 青天井で点数が 2^62 を超える手（役満を何重にも重ねた場合）は、GDScript の64bit整数に収まらないため正しく計算できません。
- 抜きドラは `RiichiHandConfig.num_nuki_dora` で枚数を渡します（`RiichiMeld.Type.NUKI` の副露は Python版と同じくエラー）。

## リリース手順

1. `CHANGELOG.md` の先頭に `## 0.3.0 (YYYY-MM-DD)` の節を足してコミットする
2. タグを切って push する: `git tag -a v0.3.0 -m v0.3.0 && git push origin v0.3.0`
3. GitHub Actions（`.github/workflows/release.yml`）が、Godot 4.2〜4.7 の全バージョンでテストし、通れば ZIP を添付した GitHub リリースを作る。タグと CHANGELOG の版が違うと止まる
4. リリースに付いた ZIP を Godot Asset Store の「バージョン」タブから手でアップロードする（ストアにはまだアップロード用の API がないため）

Actions の画面から release を手動実行すると、既定では dry run になり、リリースを作らずに ZIP とリリースノートだけを成果物として作る。

## クレジット

- 移植元: [MahjongRepository/mahjong](https://github.com/MahjongRepository/mahjong)（mahjong Python library contributors, MIT）。シャンテン・和了判定・分解・役・符・点数計算はここから移植しています。
- この移植は AI コーディングアシスタント（Claude）の助けを借りて書き、上記のテストで移植元と照合しています。

## ライセンス

MIT。[LICENSE](LICENSE) を参照してください。移植元の著作権表示も同じファイルに含めています。
