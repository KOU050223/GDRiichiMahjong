"""Python版 mahjong の和了点計算（HandCalculator）の出力を照合用フィクスチャとして書き出す。

使い方（リポジトリ直下で）:
    uv run --with mahjong==2.3.0 python tools/gen_hand_reference.py

出力: test/fixtures/python_hand_reference.json
"""

import json
import random
from pathlib import Path

from mahjong.hand_calculating.hand import HandCalculator
from mahjong.hand_calculating.hand_config import HandConfig, OptionalRules
from mahjong.hand_calculating.scores import Aotenjou, ScoresCalculator
from mahjong.meld import Meld

SEED = 20261129
N_CASES = 5000
OUT = Path(__file__).resolve().parent.parent / "test" / "fixtures" / "python_hand_reference.json"

MELD_TYPES = {Meld.CHI: 0, Meld.PON: 1, Meld.KAN: 2, Meld.SHOUMINKAN: 3}
TERMINALS = [0, 8, 9, 17, 18, 26]
HONORS = list(range(27, 34))
YAOCHU = TERMINALS + HONORS
GREENS = [19, 20, 21, 23, 25, 32]

KIND_SETS = [
    list(range(34)),  # 何でも
    list(range(34)),
    list(range(9)) + HONORS,  # 混一色寄り
    list(range(9, 18)),  # 清一色寄り
    YAOCHU,  # 混老頭・チャンタ寄り
    list(range(1, 8)) + list(range(10, 17)) + list(range(19, 26)),  # タンヤオ
    HONORS + list(range(18, 27)),  # 役牌・字一色寄り
    GREENS,  # 緑一色
    list(range(18)),  # STG用（萬子・筒子）
]


class Pool:
    def __init__(self, rng: random.Random) -> None:
        self.rng = rng
        self.free = {k: [k * 4 + i for i in range(4)] for k in range(34)}
        for ids in self.free.values():
            rng.shuffle(ids)

    def available(self, kind: int) -> int:
        return len(self.free[kind])

    def take(self, kind: int) -> int:
        return self.free[kind].pop()


def build_regular(rng: random.Random, kinds: list[int]):
    """(ブロック一覧[(種類, [136id...])], 失敗なら None)"""
    pool = Pool(rng)
    blocks = []
    for _ in range(4):
        for _attempt in range(20):
            r = rng.random()
            seq_starts = [k for k in kinds if k < 27 and k % 9 <= 6 and k + 1 in kinds and k + 2 in kinds]
            if r < 0.5 and seq_starts:
                s = rng.choice(seq_starts)
                if all(pool.available(s + d) >= 1 for d in range(3)):
                    blocks.append(("chi", [pool.take(s + d) for d in range(3)]))
                    break
            elif r < 0.9:
                k = rng.choice(kinds)
                if pool.available(k) >= 3:
                    blocks.append(("pon", [pool.take(k) for _ in range(3)]))
                    break
            else:
                k = rng.choice(kinds)
                if pool.available(k) == 4:
                    blocks.append(("kan", [pool.take(k) for _ in range(4)]))
                    break
        else:
            return None, None
    for _attempt in range(20):
        k = rng.choice(kinds)
        if pool.available(k) >= 2:
            blocks.append(("pair", [pool.take(k), pool.take(k)]))
            return blocks, pool
    return None, None


def build_chiitoitsu(rng: random.Random, kinds: list[int]):
    if len(kinds) < 7:
        kinds = list(range(34))
    pool = Pool(rng)
    blocks = [("pair", [pool.take(k), pool.take(k)]) for k in rng.sample(kinds, 7)]
    return blocks, pool


def build_kokushi(rng: random.Random):
    pool = Pool(rng)
    tiles = [pool.take(k) for k in YAOCHU]
    tiles.append(pool.take(rng.choice(YAOCHU)))
    return [("kokushi", tiles)], pool


def build_fixed(rng: random.Random, groups: list[tuple[str, list[int]]]):
    """34種インデックスで指定したブロックから136 IDを割り当てる。"""
    pool = Pool(rng)
    blocks = []
    for ty, ks in groups:
        if any(pool.available(k) < ks.count(k) for k in ks):
            return None, None
        blocks.append((ty, [pool.take(k) for k in ks]))
    return blocks, pool


def build_special(rng: random.Random):
    r = rng.randrange(7)
    if r == 0:  # 九蓮宝燈（純正を含む）
        base = rng.choice([0, 9, 18])
        extra = base + rng.randrange(9)
        counts = [3, 1, 1, 1, 1, 1, 1, 1, 3]
        counts[extra - base] += 1
        ks = [base + i for i in range(9) for _ in range(counts[i])]
        return build_fixed(rng, [("chuuren", ks)])
    if r == 1:  # 大車輪系
        base = rng.choice([0, 9, 18])
        return build_fixed(rng, [("pair", [base + i, base + i]) for i in range(1, 8)])
    if r == 2:  # 大七星
        return build_fixed(rng, [("pair", [k, k]) for k in HONORS])
    if r == 3:  # 清老頭
        ks = rng.sample(TERMINALS, 5)
        return build_fixed(rng, [("pon", [k] * 3) for k in ks[:4]] + [("pair", [ks[4]] * 2)])
    if r == 4:  # 四槓子・三槓子
        ks = rng.sample(range(34), 5)
        n_kan = rng.choice([3, 4])
        groups = [("kan", [k] * 4) for k in ks[:n_kan]] + [("pon", [k] * 3) for k in ks[n_kan:4]]
        return build_fixed(rng, groups + [("pair", [ks[4]] * 2)])
    if r == 5:  # 三色同順
        st = rng.randrange(7)
        other = rng.choice([("chi", [x, x + 1, x + 2]) for x in range(27) if x % 9 <= 6] + [("pon", [k] * 3) for k in range(34)])
        pair = rng.randrange(34)
        return build_fixed(rng, [("chi", [b + st + d for d in range(3)]) for b in (0, 9, 18)] + [other, ("pair", [pair, pair])])
    # 純全帯幺九・一気通貫
    if rng.random() < 0.5:
        b = rng.choice([0, 9, 18])
        other = rng.choice([("chi", [x, x + 1, x + 2]) for x in range(27) if x % 9 <= 6])
        pair = rng.randrange(34)
        return build_fixed(rng, [("chi", [b + i, b + i + 1, b + i + 2]) for i in (0, 3, 6)] + [other, ("pair", [pair, pair])])
    groups = []
    for _ in range(4):
        x = rng.choice([0, 6, 9, 15, 18, 24])
        groups.append(("chi", [x, x + 1, x + 2]) if rng.random() < 0.7 else ("pon", [rng.choice(TERMINALS)] * 3))
    pair = rng.choice(TERMINALS)
    return build_fixed(rng, groups + [("pair", [pair, pair])])


def random_case(rng: random.Random):
    r = rng.random()
    kinds = rng.choice(KIND_SETS)
    if r < 0.08:
        blocks, pool = build_chiitoitsu(rng, kinds)
    elif r < 0.12:
        blocks, pool = build_kokushi(rng)
    elif r < 0.25:
        blocks, pool = build_special(rng)
    else:
        blocks, pool = build_regular(rng, kinds)
    if blocks is None:
        return None

    melds = []
    closed_tiles = []
    open_prob = rng.choice([0.0, 0.0, 0.3, 0.6])
    for ty, ids in blocks:
        if ty == "kan":
            kind = rng.random()
            if kind < 0.4:
                melds.append(Meld(Meld.KAN, ids, opened=False))
            elif kind < 0.7:
                melds.append(Meld(Meld.KAN, ids, opened=True))
            else:
                melds.append(Meld(Meld.SHOUMINKAN, ids, opened=True))
        elif ty in ("chi", "pon") and rng.random() < open_prob:
            melds.append(Meld(Meld.CHI if ty == "chi" else Meld.PON, ids, opened=True))
        else:
            closed_tiles.extend(ids)
    if not closed_tiles:
        return None
    tiles = sorted([t for _, ids in blocks for t in ids])
    win_tile = rng.choice(closed_tiles)
    is_open = any(m.opened for m in melds)
    has_kan = any(m.type in (Meld.KAN, Meld.SHOUMINKAN) for m in melds)

    def rand_indicators(n):
        return [rng.randrange(136) for _ in range(n)]

    dora = rand_indicators(rng.choice([0, 1, 1, 2, 3]))
    ura = rand_indicators(rng.choice([0, 1, 2]))

    chaos = rng.random() < 0.1  # 矛盾した状況も混ぜてエラー判定を確認する
    is_tsumo = rng.random() < 0.5
    is_riichi = (not is_open or chaos) and rng.random() < 0.4
    is_daburu = is_riichi and rng.random() < 0.1
    player_wind = rng.choice([27, 28, 29, 30, None] if chaos else [27, 28, 29, 30])
    round_wind = rng.choice([27, 28, 29, 30] if rng.random() < 0.2 else [27, 28])
    cfg = {
        "is_tsumo": is_tsumo,
        "is_riichi": is_riichi,
        "is_daburu_riichi": is_daburu,
        "is_ippatsu": (is_riichi or chaos) and rng.random() < 0.2,
        "is_open_riichi": is_riichi and rng.random() < 0.05,
        "is_rinshan": (is_tsumo and has_kan or chaos) and rng.random() < 0.3,
        "is_chankan": (not is_tsumo or chaos) and rng.random() < 0.05,
        "is_haitei": (is_tsumo or chaos) and rng.random() < 0.05,
        "is_houtei": (not is_tsumo or chaos) and rng.random() < 0.05,
        "is_tenhou": rng.random() < (0.05 if chaos else 0.01),
        "is_chiihou": rng.random() < (0.05 if chaos else 0.01),
        "is_renhou": rng.random() < (0.05 if chaos else 0.01),
        "is_nagashi_mangan": rng.random() < 0.01,
        "player_wind": player_wind,
        "round_wind": round_wind,
        "kyoutaku_number": rng.choice([0, 0, 1, 2]) if not (chaos and rng.random() < 0.1) else -1,
        "tsumi_number": rng.choice([0, 0, 1, 3]),
        "paarenchan": rng.choice([0] * 60 + [1, 2]),
    }
    if cfg["is_rinshan"] and cfg["is_ippatsu"] and not chaos:
        cfg["is_ippatsu"] = False
    if not chaos:
        # 天和・地和・人和は条件に合う場合だけ立てる
        dealer = player_wind == 27
        cfg["is_tenhou"] = cfg["is_tenhou"] and dealer and is_tsumo and not melds
        cfg["is_chiihou"] = cfg["is_chiihou"] and not dealer and is_tsumo and not melds
        cfg["is_renhou"] = cfg["is_renhou"] and not dealer and not is_tsumo and not melds
        if cfg["is_haitei"] and cfg["is_rinshan"]:
            cfg["is_haitei"] = False
        if cfg["is_houtei"] and cfg["is_chankan"]:
            cfg["is_houtei"] = False
    opts = {
        "has_open_tanyao": rng.random() < 0.5,
        "has_aka_dora": rng.random() < 0.5,
        "has_double_yakuman": rng.random() < 0.7,
        "kazoe_limit": rng.choice([0, 0, 1, 2]),
        "kiriage": rng.random() < 0.3,
        "fu_for_open_pinfu": rng.random() < 0.7,
        "fu_for_pinfu_tsumo": rng.random() < 0.3,
        "renhou_as_yakuman": rng.random() < 0.3,
        "has_daisharin": rng.random() < 0.2,
        "has_daisharin_other_suits": rng.random() < 0.1,
        "has_daichisei": rng.random() < 0.2,
        "has_sashikomi_yakuman": rng.random() < 0.2,
        "limit_to_sextuple_yakuman": rng.random() < 0.8,
        "paarenchan_needs_yaku": rng.random() < 0.7,
    }
    aotenjou = rng.random() < 0.05
    return tiles, win_tile, melds, dora, ura, cfg, opts, aotenjou


def main() -> None:
    rng = random.Random(SEED)
    cases = []
    errors_seen: dict[str, int] = {}
    yaku_seen: dict[int, int] = {}
    config_keys = None
    while len(cases) < N_CASES:
        made = random_case(rng)
        if made is None:
            continue
        tiles, win_tile, melds, dora, ura, cfg, opts, aotenjou = made
        config = HandConfig(**cfg, options=OptionalRules(**opts))
        try:
            res = HandCalculator.estimate_hand_value(
                tiles,
                win_tile,
                melds=melds,
                dora_indicators=dora,
                config=config,
                scores_calculator_factory=Aotenjou if aotenjou else ScoresCalculator,
                ura_dora_indicators=ura,
            )
        except Exception:  # noqa: BLE001  Python版自体が例外を出す入力は対象外
            continue
        if res.cost and res.cost["total"] >= 2**62:
            continue  # GDScript の int（64bit）に収まらない青天井
        if res.error:
            errors_seen[res.error] = errors_seen.get(res.error, 0) + 1
        for y in res.yaku or []:
            yaku_seen[y.yaku_id] = yaku_seen.get(y.yaku_id, 0) + 1
        out_cfg = dict(cfg)
        out_cfg["player_wind"] = -1 if cfg["player_wind"] is None else cfg["player_wind"]
        out_cfg.update(opts)
        out_cfg["is_aotenjou"] = aotenjou
        if config_keys is None:
            config_keys = list(out_cfg)
        out_cfg = [int(out_cfg[k]) for k in config_keys]
        cases.append(
            {
                "tiles": tiles,
                "win_tile": win_tile,
                "melds": [[MELD_TYPES[m.type], list(m.tiles), m.opened] for m in melds],
                "dora": dora,
                "ura": ura,
                "config": out_cfg,
                "error": res.error or "",
                "han": res.han or 0,
                "fu": res.fu or 0,
                "cost": [] if not res.cost else [
                    res.cost["main"], res.cost["additional"], res.cost["main_bonus"],
                    res.cost["additional_bonus"], res.cost["kyoutaku_bonus"], res.cost["total"],
                    res.cost["yaku_level"],
                ],
                "yaku": [[y.yaku_id, y.name, y.han_open, y.han_closed] for y in res.yaku or []],
                "fu_details": [[d["fu"], d["reason"]] for d in res.fu_details or []],
            }
        )
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(json.dumps({"source": "mahjong==2.3.0 (PyPI)", "seed": SEED, "config_keys": config_keys, "cases": cases}, separators=(",", ":")))
    print(f"cases={len(cases)} -> {OUT}")
    print("errors:", dict(sorted(errors_seen.items(), key=lambda kv: -kv[1])))
    print("yaku coverage:", len(yaku_seen), "kinds", dict(sorted(yaku_seen.items())))


if __name__ == "__main__":
    main()
