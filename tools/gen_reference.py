"""Python版 mahjong の出力を照合用フィクスチャとして書き出す。

使い方（リポジトリ直下で）:
    uv run --with mahjong==2.3.0 python tools/gen_reference.py

出力: test/fixtures/python_reference.json
GDScript 側は test/test_python_reference.gd がこのファイルを読んで同じ結果になるか確認する。
"""

import json
import random
from pathlib import Path

from mahjong.agari import Agari
from mahjong.hand_calculating.divider import HandDivider
from mahjong.hand_calculating.hand_config import HandConfig, OptionalRules
from mahjong.hand_calculating.scores import ScoresCalculator
from mahjong.shanten import Shanten
from mahjong.tile import TilesConverter

SEED = 20261128
OUT = Path(__file__).resolve().parent.parent / "test" / "fixtures" / "python_reference.json"


def to_mpsz(t: list[int]) -> str:
    out = ""
    for suit, ch in enumerate("mpsz"):
        n = 7 if suit == 3 else 9
        part = "".join(str(k + 1) * t[suit * 9 + k] for k in range(n))
        if part:
            out += part + ch
    return out


def random_wall_hand(rng: random.Random, n: int, kinds: list[int]) -> list[int]:
    wall = [k for k in kinds for _ in range(4)]
    rng.shuffle(wall)
    t = [0] * 34
    for k in wall[:n]:
        t[k] += 1
    return t


def random_complete_hand(rng: random.Random, n_melds: int, kinds: list[int]) -> list[int] | None:
    """面子 n_melds + 雀頭 の和了形を作る（5枚目が出たらやり直し）。"""
    t = [0] * 34
    for _ in range(n_melds):
        if rng.random() < 0.6:
            starts = [k for k in kinds if k < 27 and k % 9 <= 6 and k + 1 in kinds and k + 2 in kinds]
            if starts:
                s = rng.choice(starts)
                for k in (s, s + 1, s + 2):
                    t[k] += 1
                continue
        k = rng.choice(kinds)
        t[k] += 3
    t[rng.choice(kinds)] += 2
    if any(c > 4 for c in t):
        return None
    return t


def perturb(rng: random.Random, t: list[int], kinds: list[int], swaps: int) -> list[int] | None:
    t = list(t)
    for _ in range(swaps):
        held = [i for i in range(34) if t[i] > 0]
        t[rng.choice(held)] -= 1
        k = rng.choice(kinds)
        t[k] += 1
    if any(c > 4 for c in t):
        return None
    return t


def main() -> None:
    rng = random.Random(SEED)
    all_kinds = list(range(34))
    stg_kinds = list(range(18))  # 萬子・筒子のみ
    sanma_kinds = [0, 8, *range(9, 34)]

    shanten_cases = []
    agari_cases = []

    def add_shanten(t: list[int], three: bool = False) -> None:
        n = sum(t)
        if n == 0 or n > 14 or n % 3 == 0:
            return
        shanten_cases.append(
            {
                "tiles": to_mpsz(t),
                "three": three,
                "regular": Shanten.calculate_shanten_for_regular_hand(t, is_three_player=three),
                "chiitoitsu": Shanten.calculate_shanten_for_chiitoitsu_hand(t),
                "kokushi": Shanten.calculate_shanten_for_kokushi_hand(t),
                "total": Shanten.calculate_shanten(t, is_three_player=three),
            }
        )

    # 山からの無作為な配牌（各サイズ）
    for _ in range(1000):
        add_shanten(random_wall_hand(rng, rng.choice([13, 14]), all_kinds))
    for _ in range(500):
        add_shanten(random_wall_hand(rng, rng.choice([1, 2, 4, 5, 7, 8, 10, 11]), all_kinds))
    for _ in range(500):
        add_shanten(random_wall_hand(rng, rng.choice([13, 14]), stg_kinds))
    for _ in range(300):
        add_shanten(random_wall_hand(rng, rng.choice([13, 14]), sanma_kinds), three=True)

    # 和了形とその崩し（テンパイ〜数シャンテンを厚く）
    made = 0
    while made < 1200:
        kinds = stg_kinds if made % 4 == 0 else all_kinds
        n_melds = 4 if made % 3 else rng.choice([0, 1, 2, 3])
        t = random_complete_hand(rng, n_melds, kinds)
        if t is None:
            continue
        made += 1
        agari_cases.append({"tiles": to_mpsz(t), "agari": Agari.is_agari(t)})
        add_shanten(t)
        # 1枚抜いた 3n+1 形（テンパイ形が中心）
        held = [i for i in range(34) if t[i] > 0]
        t13 = list(t)
        t13[rng.choice(held)] -= 1
        add_shanten(t13)
        for swaps in (1, 2, 3):
            p = perturb(rng, t, kinds, swaps)
            if p is not None:
                add_shanten(p)
                agari_cases.append({"tiles": to_mpsz(p), "agari": Agari.is_agari(p)})

    # 七対子・国士寄りの手
    for _ in range(300):
        pairs = rng.sample(all_kinds, 7)
        t = [0] * 34
        for k in pairs:
            t[k] = 2
        agari_cases.append({"tiles": to_mpsz(t), "agari": Agari.is_agari(t)})
        p = perturb(rng, t, all_kinds, rng.choice([0, 1, 2]))
        if p is not None:
            add_shanten(p)
    yaochu = [0, 8, 9, 17, 18, 26, 27, 28, 29, 30, 31, 32, 33]
    for _ in range(300):
        t = [0] * 34
        for k in yaochu:
            t[k] = 1
        t[rng.choice(yaochu)] += 1
        agari_cases.append({"tiles": to_mpsz(t), "agari": Agari.is_agari(t)})
        p = perturb(rng, t, all_kinds, rng.choice([1, 2, 3]))
        if p is not None:
            add_shanten(p)

    # 分解（14枚の和了形）
    divider_cases = []
    for c in agari_cases:
        if not c["agari"]:
            continue
        t = TilesConverter.one_line_string_to_34_array(c["tiles"])
        if sum(t) == 14:
            divider_cases.append({"tiles": c["tiles"], "result": HandDivider.divide_hand(t)})

    # 点数表
    score_cases = []
    for kiriage in (False, True):
        for kazoe in (HandConfig.KAZOE_LIMITED, HandConfig.KAZOE_SANBAIMAN, HandConfig.KAZOE_NO_LIMIT):
            options = OptionalRules(kiriage=kiriage, kazoe_limit=kazoe)
            for han in [*range(1, 14), 26, 39]:
                if kazoe != HandConfig.KAZOE_LIMITED and han < 13:
                    continue
                for fu in (20, 25, 30, 40, 50, 60, 70, 80, 90, 100, 110):
                    for dealer in (False, True):
                        for tsumo in (False, True):
                            for honba, kyoutaku in ((0, 0), (2, 1)):
                                cfg = HandConfig(
                                    is_tsumo=tsumo,
                                    player_wind=27 if dealer else 28,
                                    round_wind=27,
                                    options=options,
                                    tsumi_number=honba,
                                    kyoutaku_number=kyoutaku,
                                )
                                is_yakuman = han in (26, 39)
                                r = ScoresCalculator.calculate_scores(han, fu, cfg, is_yakuman)
                                # [han, fu, dealer, tsumo, honba, kyoutaku, yakuman, kiriage, kazoe,
                                #  main, additional, main_bonus, additional_bonus, kyoutaku_bonus, total, yaku_level]
                                score_cases.append(
                                    [han, fu, int(dealer), int(tsumo), honba, kyoutaku, int(is_yakuman),
                                     int(kiriage), kazoe, r["main"], r["additional"], r["main_bonus"],
                                     r["additional_bonus"], r["kyoutaku_bonus"], r["total"], r["yaku_level"]]
                                )

    OUT.parent.mkdir(parents=True, exist_ok=True)
    data = {
        "source": "mahjong==2.3.0 (PyPI)",
        "seed": SEED,
        "shanten": shanten_cases,
        "agari": agari_cases,
        "divider": divider_cases,
        "scores": score_cases,
    }
    OUT.write_text(json.dumps(data, separators=(",", ":"), ensure_ascii=False))
    print(
        f"shanten={len(shanten_cases)} agari={len(agari_cases)} "
        f"divider={len(divider_cases)} scores={len(score_cases)} -> {OUT}"
    )


if __name__ == "__main__":
    main()
