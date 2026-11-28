"""UADD_Mastercraft: the lines `/uadd missed` caught English (2026-11-28), on the stand-in, in a game of their
own (called from flow_mastercraft.run). Templates by their key and the drop lines from the installed addon's
RecipeData.lua, read at test time (never kept here); the game names in them get made-up Ukrainian.

  * A drop line "<npc> (<rank>), level N - <zone>: <chance>" (or ": few reports", or no level): the NPC and the
    zone each through its route, the rank UALL Forever's word; one unknown name keeps the whole line English.
  * A faction line "<faction>  <grey standing  75 / 3000>": the faction through a route, the standing ours.
  * A credits row's "by <authors>" (authors in small letters too): ours on the credits card only (by source).
  * The supporters cut short ("<names> and N more") and "<addon> (formerly <addon>)": the names kept.
"""
import re

import hashtext
from loader import lua_str, txt

KEYS = {"by": "5:0f2f48b8", "more": "14:bc3c6cec", "few": "15:8ea603c8", "formerly": "16:e5407c96"}
NPC_UK, ZONE_UK, FACTION, FACTION_UK = "Ґоббікс Перо", "Квіксова Балка", "Quixbury Traders", "Квіксові торговці"
GREY = "|cff8a93a6"


def drops(addon):
    """Real drop lines from RecipeData.lua: (line, npc, zone) for an elite with a level and a chance, a rare
    with few reports, and an elite with no level."""
    try:
        data = (addon / "RecipeData.lua").read_text(encoding="utf-8", errors="replace")
    except OSError:
        return {}
    shape = re.compile(r"^(?P<npc>[^(\n]+?) \((?P<rank>elite|rare|rare elite)\)(?P<lv>, level \d+(?:-\d+)?)?"
                       r" - (?P<zone>[^:\n]+): (?P<tail>[<\d.]+%|few reports)$")
    out = {}
    for d in re.findall(r'd = "([^"]*)"', data):
        for line in d.split("\\n"):
            m = shape.match(line)
            if not m:
                continue
            kind = ("level" if m["lv"] and m["tail"][-1] == "%" and m["rank"] == "elite" else
                    "few" if m["lv"] and m["rank"] == "rare" and m["tail"] == "few reports" else
                    "nolevel" if not m["lv"] and m["rank"] == "elite" else None)
            if kind and kind not in out:
                out[kind] = (line, m["npc"], m["zone"])
    return out


def run(check, F, src):
    import flow_mc_code
    en = {hashtext.key(e): e for e, _ in src}
    lines = drops(F.addon_dir())
    miss = [k for k, key in KEYS.items() if key not in en] + [k for k in ("level", "few", "nolevel") if k not in lines]
    check("missed lines: each text and drop line read from the installed Mastercraft", not miss, miss)
    if miss:
        return
    E = {k: en[key] for k, key in KEYS.items()}
    c, M, C = flow_mc_code._game(F)
    cyr = lambda s: any("Ѐ" <= ch <= "ӿ" for ch in s)
    latin = lambda s: re.search(r"[A-Za-z]", re.sub(r"\|c[0-9a-fA-F]{8}|\|r", "", s)) is not None
    n = [0]

    def put(text):
        n[0] += 1
        name = f"src{n[0]}"
        C.text(lua_str(name))
        return txt(C.set(lua_str(name), lua_str(text)))

    def fill(k, *vals):
        return txt(C.fill(lua_str(KEYS[k]), *map(lua_str, vals)))

    # drop lines: unknown names first (whole English), then with the NPC and the zone known
    line, npc, zone = lines["level"]
    check("drop line: an NPC no route knows keeps the whole line English", put(line) == line, line)
    C.names(lua_str(zone), lua_str(ZONE_UK))
    check("drop line: the zone known, the NPC not: whole English", put(line) == line, line)
    for kind, mark in (("level", "А"), ("few", "Б"), ("nolevel", "В")):
        line, npc, zone = lines[kind]
        C.names(lua_str(npc), lua_str(NPC_UK + mark))
        C.names(lua_str(zone), lua_str(ZONE_UK))
        got = put(line)
        ok = cyr(got) and not latin(got) and got.startswith(NPC_UK + mark + " (") and " - " + ZONE_UK + ": " in got
        if kind == "few":
            ok = ok and got.endswith(fill("few", "7")[1:]) and "(рідкісний)" in got
        else:
            ok = ok and got.endswith(line[line.rindex(": "):]) and "(елітний)" in got
        check(f"drop line ({kind}): the NPC, rank, level, zone and chance all Ukrainian", ok, (line, got))
    odd = lines["level"][0].replace("(elite)", "(wobbly)")
    check("drop line: a rank we have no word for keeps the whole line English", put(odd) == odd, odd)

    # the faction line, as its Forever tab builds it from the game's standing global
    line = f"{FACTION}  {GREY}Neutral  75 / 3000|r"
    check("faction line: a faction no route knows stays English", put(line) == line, line)
    C.names(lua_str(FACTION), lua_str(FACTION_UK), lua_str("Text"))
    got = put(line)
    check("faction line: the faction through its route, the standing UALL Forever's word, numbers kept",
          got == f"{FACTION_UK}  {GREY}Нейтральний  75 / 3000|r", got)
    odd = f"{FACTION}  {GREY}Wobbly  75 / 3000|r"
    check("faction line: a standing we have no word for keeps it English", put(odd) == odd, odd)

    # the credits card: the authors kept, our "by" before them, only on a credits row (lesson 13)
    C.credits()
    by = E["by"] % "wobblix, Quax_9"
    got = txt(C.credSet(lua_str("credBy"), lua_str(by)))
    want = fill("by", "wobblix, Quax_9")
    check("credits: «by <authors>» ours on the credits row, the authors as they are", got == want and cyr(got), got)
    got = txt(C.credSet(lua_str("credOther"), lua_str(by)))
    check("credits: the same text on another string stays English (known by its source)", got == by, got)
    glued = by + " - wobbly gizmo"
    got = txt(C.credSet(lua_str("credBy"), lua_str(glued)))
    check("credits: authors with English glued on keep the row English", got == glued, got)

    more = E["more"] % ("Thrallix, Jainix, Quaxa", 18)
    got = put(more)
    check("supporters cut short: the names kept, our words around them", got == fill("more", "Thrallix, Jainix, Quaxa", "18"),
          got)
    former = E["formerly"] % ("Wobblebar", "QuixBar")
    got = put(former)
    check("an addon and its old name: both kept, our word between", got == fill("formerly", "Wobblebar", "QuixBar"), got)
