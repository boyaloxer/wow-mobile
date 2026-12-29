# Copyright (C) 2026 boyaloxer
# SPDX-License-Identifier: GPL-2.0-only
"""Makes the small print: python3 tools/make_text_font.py  (needs fonttools)

The game puts every letter on a whole dot and rounds its width UP. In small print that adds about half a dot after each letter, so words
come out some 10 in 100 too wide and look loose. These copies of Inter have letters that are narrower by what the game adds: with it they
are as wide as Inter means them to be. Only the widths differ. Theme.lua picks them for print of up to 32 dots."""
import math, os
from fontTools.ttLib import TTFont
HERE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "Media", "fonts")
SAMPLE = "Lowest in 30 days Price from 2 hours ago 9,837 right now Top movers Watchlist Settings Black Lotus Monday, December 28 Search for a player or guild 412g 25s 39c of 96 bag slots Gear durability Combat Rogue, US PvP"
PX = [(12, 13), (13, 14), (14, 15), (15, 17), (16, 18), (18, 20), (20, 22)] # size, the dots it gets on a 1080 monitor
if __name__ == "__main__":
    for w in ("Regular", "Medium", "SemiBold", "Bold"):
        f = TTFont(f"{HERE}/Inter-{w}.ttf"); m, c, u = f["hmtx"].metrics, f.getBestCmap(), f["head"].unitsPerEm; adv = [m[c[ord(x)]][0] for x in SAMPLE]
        def off(cut): return [sum(math.ceil((a - cut) * px / u) for a in adv) / sum(a * s * 1.1016 / u for a in adv) for s, px in PX]
        cut = min(range(0, 140, 2), key=lambda k: sum((r - 1.012) ** 2 for r in off(k))); print(w, cut, [round(r, 3) for r in off(0)], "->", [round(r, 3) for r in off(cut)])
        for g, (a, l) in list(m.items()):
            if a > 3 * cut: m[g] = (a - cut, l)
        f.save(f"{HERE}/Inter-Text-{w}.ttf")
