"""OneForAll's slot letters by Code key (or by English), one letter per slot, %d too: ofa_rules.SORTS (imported back
there, so every user of ofa_rules sees the same table). A %s missing here is "?" in review. Letters: v a value,
f a name kept as it is, n a game name, t our text glued in, u a slot no reader can fill (the line stays English);
see tools/ofa_rules.py.
"""
SORTS = {
    "Code.1b81fd25": "f", "Code.76a1a50f": "n", "Code.3f909f1d": "n", "Code.288a1b13": "n", "Code.c6e1d0dc": "n",
    "Code.00ee5646": "vvv", "Code.00f5c353": "n", "Code.015a3685": "n", "Code.01da3541": "f",
    "Code.05494310": "v", "Code.05b15d03": "vf", "Code.06ac75a1": "n", "Code.0a51fcad": "v",
    "Code.0adc2da1": "v", "Code.0b064a70": "n", "Code.0c2189e5": "n", "Code.0c54d8fb": "ntv",
    "Code.0c5f3a6b": "v", "Code.0d8dfc5f": "v", "Code.0e2c75e0": "n", "Code.0f27853f": "n",
    "Code.0f94c355": "f", "Code.125126cf": "f", "Code.1294e9b0": "f", "Code.13ddce5b": "t",
    "Code.14d4d8df": "f", "Code.15535c35": "n", "Code.15cdc0c3": "nv", "Code.1617a860": "tn",
    "Code.166ad36a": "n", "Code.181c6902": "vvn", "Code.1898a055": "v", "Code.18e98644": "v",
    "Code.1bf385f6": "n", "Code.1bf5bc72": "nn", "Code.1c109aac": "v", "Code.1c964ba5": "v",
    "Code.1e070028": "v", "Code.21a5c0dc": "vv", "Code.222d4471": "n", "Code.22d82511": "v",
    "Code.24312e48": "n", "Code.24423d3c": "vvv", "Code.24a8628e": "t", "Code.24e26421": "v",
    "Code.268cf87e": "t", "Code.27c6530f": "fv", "Code.2850814d": "nnv", "Code.2914c1d3": "nv",
    "Code.2a894688": "nf", "Code.2c0fd0d0": "f", "Code.2d19fdea": "fv", "Code.2d360c43": "ff",
    "Code.2dd2342e": "n", "Code.2ddcd47e": "vv", "Code.2e174645": "ft", "Code.2e3f31b3": "f",
    "Code.3021fcd7": "n", "Code.31774ba8": "fvv", "Code.3299f542": "fv", "Code.32ad761f": "n",
    "Code.33bd8c3d": "f", "Code.3574d1a9": "v", "Code.35a670e2": "t", "Code.36c23ae2": "v",
    "Code.3ae14509": "n", "Code.3b852b9b": "n", "Code.3e6e7a5c": "v", "Code.3e777cab": "t",
    "Code.3f4295f4": "ff", "Code.4024d16b": "t", "Code.41608240": "v", "Code.43b4914b": "t",
    "Code.443d8fad": "t", "Code.4919da4d": "v", "Code.4cb5f43c": "v", "Code.512255b7": "f",
    "Code.51359af5": "f", "Code.524f194a": "f", "Code.530a41e7": "t", "Code.56cefc41": "t",
    "Code.57dd507d": "v", "Code.580c98ca": "n", "Code.58c59232": "n", "Code.59152f21": "nv",
    "Code.59b43698": "f", "Code.5c4e4e49": "f", "Code.5f4a5321": "vv", "Code.5fc7ae5b": "t",
    "Code.60f4dd1c": "v", "Code.615a1562": "f", "Code.6263b96b": "v", "Code.62fba321": "t",
    "Code.646a7ddd": "n", "Code.674dfcec": "v", "Code.68f9c3c8": "vvn", "Code.699ab1d9": "t",
    "Code.69d212df": "n", "Code.6a04642b": "t", "Code.6a938310": "n", "Code.6e002485": "v",
    "Code.6f2e9b24": "n", "Code.6f999cc0": "t", "Code.7164bbbc": "n", "Code.71894578": "ffv",
    "Code.71e62e4b": "v", "Code.744fae47": "vn", "Code.76048340": "t", "Code.796c1b33": "v",
    "Code.7a9cde6b": "n", "Code.7d7ef18e": "t", "Code.7f09e971": "f", "Code.805fca38": "fv",
    "Code.8156e1b5": "n", "Code.818ccf93": "t", "Code.846fc024": "v", "Code.84b1f05c": "n",
    "Code.856f561b": "v", "Code.86798557": "n", "Code.88ea47ff": "f", "Code.89d3cce4": "n",
    "Code.8bd69a69": "v", "Code.8c5f4cd2": "v", "Code.8f898696": "vn", "Code.918a17a4": "f",
    "Code.93830646": "n", "Code.93f737ea": "t", "Code.944cf9dd": "t", "Code.94815478": "f",
    "Code.962d3989": "v", "Code.9856bfbc": "v", "Code.99bc95d2": "t", "Code.9b269860": "vntvv",
    "Code.9cb03d4b": "n", "Code.9d21f843": "t", "Code.9d8cad25": "n", "Code.9d8cd6f1": "fv",
    "Code.9f96b273": "v", "Code.a0d33c75": "v", "Code.a263868f": "n", "Code.a3427f33": "v",
    "Code.a34ec0fe": "t", "Code.a9512651": "n", "Code.aa0b08b0": "n", "Code.aafb62cc": "n",
    "Code.abccb153": "ft", "Code.ac32e275": "nv", "Code.ad082b38": "n", "Code.ae60f26c": "n",
    "Code.af911cb4": "ff", "Code.b00d4dea": "v", "Code.b067376a": "n", "Code.b19a4a44": "f",
    "Code.b40742bd": "fv", "Code.b5aa3664": "v", "Code.b5bd0e78": "t", "Code.b5d82b67": "n",
    "Code.b8f1f850": "t", "Code.ba752530": "v", "Code.bb6c1be2": "t", "Code.bb9a5dba": "f",
    "Code.be5ed555": "tvv", "Code.bfc1222e": "f", "Code.bfe21f04": "v", "Code.c04bedf2": "f",
    "Code.c1464234": "n", "Code.c1758401": "v", "Code.c32374a0": "vv", "Code.c3d09e10": "v",
    "Code.c50372a5": "v", "Code.c5b09e86": "n", "Code.c6330e0b": "f", "Code.c6a9167c": "v",
    "Code.c7f3255b": "f", "Code.c983c98d": "vn", "Code.ca2a7b8b": "nf", "Code.cb43a0f6": "tt",
    "Code.cb7be02a": "n", "Code.ce10d379": "n", "Code.d0cf26fb": "vv", "Code.d19aad4f": "n",
    "Code.d25947f0": "ttv", "Code.d270fb0a": "n", "Code.d757ac00": "n", "Code.d8821f2e": "nvv",
    "Code.d8e9ae47": "t", "Code.d9dda078": "n", "Code.d9f2a213": "n", "Code.db3511e7": "vv",
    "Code.dba8f5a8": "nf", "Code.dbee665a": "nf", "Code.dedd2926": "ttn", "Code.df57a77c": "f",
    "Code.dff9b97e": "v", "Code.e2662d71": "n", "Code.e387a0bd": "t", "Code.e39f3245": "t",
    "Code.e7641635": "n", "Code.ecf3e226": "t", "Code.edd65af9": "v", "Code.ee407b2b": "f",
    "Code.ef33a4f0": "fv", "Code.efb22e55": "ftv", "Code.eff6aa8f": "v", "Code.f23487e3": "n",
    "Code.f267241d": "vn", "Code.f278c82d": "n", "Code.f5388795": "n", "Code.f58996c8": "f",
    "Code.f5fc475f": "v", "Code.f63ac0a5": "v", "Code.f6883947": "n", "Code.f6c877e7": "n",
    "Code.f6f15ff7": "tv", "Code.fc405369": "v", "Code.fd3a6448": "n", "Code.fd812865": "v",
    "Code.fe038c61": "n", "Code.a174ec26": "v",
    "Code.e6a0c449": "vn",    # a count, then the dungeon's name (FLT.DungeonName)
    "Code.54e50a58": "v", "Code.d03d79eb": "v", "Code.e70eba84": "v", "Code.ab9a6ab8": "v",    # RT.Clock times
    "Code.f31989ba": "n",     # the wishlist item's name (GetItemInfo)
    # 6.2.17
    "Code.6a448f9b": "nff",   # thanks log: the buff, the player, the emote or text the player set (QoL.lua)
    "Code.ebe093f6": "f",     # the emote the player typed in its option (UI/QoL.lua)
    "Code.83d58a18": "v",     # loot value: money (RunHistory.lua)
    # 6.3.0
    "Code.0121e60f": "n",     # Flights.lua: the flight point's place (short(f.landAt), "Camp Taurajo")
    "Code.f6ba9ff6": "n",     # Flights.lua: the next stop's place, in white
    "Code.6cd97e0c": "v",     # UI/GatherUI.lua: a level range of its guide data (st.lv, "10-20")
    "Code.867aae40": "vvn",   # UI/GatherUI.lua: skill range, then the Cooking recipe's name in gold
    "Code.cbdc9046": "nv",    # UI/GatherUI.lua: the smelted item's name (FLT.ItemName / GetItemInfo), a count
    "Code.8f1d050b": "tv",    # UI/GatherUI.lua: a rank (L[rk[1]], "Artisan"), a skill
    "Code.2a248dc8": "tvv",   # UI/GatherUI.lua: a rank (L[rk[1]]), a skill, the new cap
    "Code.7fbd9c1f": "tv",    # UI/GatherUI.lua: a rank (L[_RANKS[k]]), its cap
    "Code.cfc9bac2": "n",     # UI/GatherUI.lua: the book's item name (FLT.ItemName / GetItemInfo)
    "Code.b9499dc2": "v",     # UI/GatherUI.lua: the fee, money (QoL.Money)
    "Code.ab14b56d": "v",     # UI/FavorCalcUI.lua: the scan's age (SecondsToTime, or "%d min")
    "Code.1510a021": "vvv",   # UI/FavorCalcUI.lua: Favor, total money, money per Favor
    "Code.a799ff6f": "vn",    # UI/FavorCalcUI.lua: a count, the bundle's item name (iname)
    "Code.d75bb296": "v",     # UI/FavorCalcUI.lua: the highest price, money
    # 6.7.1
    "Code.f0ecbcc1": "n",     # QoL.lua BisLines: the class (LOCALIZED_CLASS_NAMES_MALE; ours: the glossary's class.*)
    "Code.f4642623": "f",     # UI/Characters.lua: "Forget %s?", the character's name
    "Code.27a761a9": "t",     # UI/Characters.lua: the bank's age, its own "%d h ago" (ago())
    "Code.224c7b84": "v",     # UI/Characters.lua: "Rested %s", "~" and a percent
    "Code.4e80ae54": "v",     # UI/Characters.lua: "Server %s", the realm's number from the player key
    "Code.1261e8fd": "v",     # UI/AHTab.lua: the buyout, money (QoL.Money)
    "Code.61c6c115": "n",     # UI/AHTab.lua: the item's name
    "Code.3578e44e": "n",     # UI/AHTab.lua: the item's name
    "Code.fb3b7d65": "v",     # UI/AHTab.lua: the highest price, money
    "Code.2afb578d": "t",     # UI/Armory.lua: L[pvp], a set kind of its own
    "Code.5a25c8d1": "n",     # 6.8.1 demon trainer title: the zone
    "Code.84f7f816": "n",     # 6.8.1 demon trainer: the NPC's name
    "Code.19d447ba": "nv",    # 6.8.1 grimoire tip: the pet's name, the level
    "Code.e3d363a4": "n", "Code.19922ddc": "n", "Code.d24d253b": "n",  # 6.8.1 grimoire tip vendor; summon hint pets
    "Code.323722f0": "n", "Code.a84faafc": "v", "Code.e6f7c3b9": "f",  # 6.8.1 faction; cooldown; another addon's button
    "Code.32a051dc": "v", "Code.5495bb56": "vv", "Code.494dd34e": "fn", "Code.7564be0e": "n", "Code.f2ef0794": "v",
    "Code.26081fb0": "v", "Code.cd524bda": "f", "Code.0c607178": "f",  # 6.9/6.10 (draft_94, upd1206)
    # 6.11 gear sets: a set's name as typed (tip note, delete box, macro, /ofa set, chat list); planner's slot word
    "Code.8c156563": "f", "Code.472b1bff": "f", "Code.85d75b60": "f", "Code.f1603fb0": "f", "Code.980fd4a0": "f",
    "Code.34fd3f8d": "t", **__import__("ofa_rules_613").SORTS,   # 6.13.0's slot sorts (tools/ofa_rules_613.py)
    # 6.16.1 (u: a slot no reader can fill, so the whole line stays English)
    "Code.69922694": "nu",    # UI/GearValue.lua: the item's link; the worn set as "|T<icon>|t |c..<set>|r (<specs>)", glued
    "Code.407375e1": "nu",    # Proximity.lua: the book's name in gold; "<zone> <x>, <y>[ - about <n> yd away]", glued
    "Code.953b1038": "nvvu",  # UI/LowRank.lua: the spell's name, two ranks, its "slot %d (...)" places joined with ", "
    "Code.55e81694": "n",     # 6.19.1 UI/SkillUpUI.lua: the item the recipe needs
    "Code.32009dc5": "n",     # 6.19.1 UI/HunterPets.lua: the zone ("this zone" when unknown: that line stays English)
}
