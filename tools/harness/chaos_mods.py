"""The chaos test's modules: for each UADD_* folder with a harness flow, how to build its game with the flow's
own builder (the stand-in, UADD, the module) and show the addon's windows, so the module has changed texts.

RECIPES: [(module folder, the addon its code is, build)]; build() -> Client, or None when the flow cannot run
here (the addon is not installed). Questie and the Dungeon Journal need the real addons and UALL Forever
(flow.py, flow_dj_module.py): they are left to those flows and named in SKIPPED.
The builders from RareScanner on are in chaos_mods2.py.
"""
import os

import session
from chaos_mods2 import _att, _bs, _dci, _gm, _gq, _lm, _ls, _lt, _pawn, _rts, _sal, _scrap, _wql, _wtw
from chaos_rs import _rs        # with a shake of its wanted-rare wrap first (Wanted.lua)

SKIPPED = {"UADD_Questie": "needs the real Questie and UALL Forever (flow.py)",
           "UADD_DungeonJournal": "needs the real ForeverDungeonJournal and UALL Forever (flow_dj_module.py)"}


def _lsw():
    import flow_lsw as F
    c, M = F._game([F.STAND_IN, F._addon("UADD"), F._addon(F.MODULE)])
    M.panel(True)
    M.miniSetup(M.en("swap"), M.en("now"), M.en("options"))   # its minimap tooltip, wrapped by the tick
    M.miniHosting(True)
    M.wait(1.2)
    M.miniHover()                                             # shown through the chaos (stand-in labels)
    return c


def _fxpb():
    import flow_fxpb as F
    c, M = F._game([F.STAND_IN, F._addon("UADD"), F._addon(F.MODULE)])
    F._seed(c, M)
    return c


def _auc():
    import flow_auc as F
    c, _ = F._game([F.STAND_IN, F._addon("UADD"), F._addon(F.MODULE)])
    return c


def _ap():
    import flow_autopotion as F
    en = F.english()
    if en is None:
        return None
    c, _ = F._game([F.STAND_IN, F._addon("UADD"), F._addon(F.MODULE)], en)
    return c


def _dui():
    import flow_dialogueui as F
    c, M = F._game([F.STAND_IN, F._uadd(), F._module()])
    M.showAll()
    M.wait(F.WAIT)
    return c


def _bgn():
    import flow_bagnon as F
    import make_bgn_text
    if not make_bgn_text.texts(make_bgn_text.addon_dir())[0]:
        return None
    c, M = F._game([F._stand_in("Bagnon"), F._addon("UADD"), F._addon(F.MODULE), F._stand_in(F.LATER)])
    F._show(M)
    M.open("bank")
    return c


def _mc():
    import flow_mastercraft as F
    src = F.rows()
    if not src:
        return None
    p = F.picks(src, *F.shipped())
    if not p:
        return None
    c, M = F._game([F._stand_in(), F._addon("UADD"), F._addon(F.MODULE)], "enUS", p)
    M.later()
    _mc_orders(c, src)
    c.H.pump(5)
    return c


def _mc_orders(c, src):
    """The craft orders board and cards (raw cells with a reader each, Raw.lua), filled the way Mastercraft
    glues them, with whatever of its English is there (a word our data lacks keeps its line English)."""
    import hashtext
    en = {hashtext.key(e): e for e, _ in src}
    w = {k: en.get(key, "") for k, key in (("prof", "9:468c47ae"), ("all", "16:ab6884aa"), ("asked", "8:5e94e301"),
                                          ("now", "3:0b880d79"), ("crafter", "7:3a3ece0c"), ("buyer", "5:0ceb89ec"),
                                          ("mats", "9:55c2e867"), ("when", "4:7c8e8c57"), ("tip", "3:0b882632"))}
    c.lua.globals().MastercraftStandIn.Orders()
    c.H.pump(2)
    o = c.lua.globals().MastercraftStandIn.orders
    gold = "5|TInterface\\MoneyFrame\\UI-GoldIcon:0:0:2:0|t"
    texts = (("row", "sub", f"{w['prof']} 150"), ("row", "mats", w["all"]), ("post", "selSub", f"{w['prof']} 300"),
             ("mrow", "sub", f"{w['prof']} 150   {w['asked']}   {w['now']}   \"bags, ask me\""),
             ("offer", "info", f"{w['buyer']}: Thrallix   {w['all']}   {w['tip']} {gold}\n\"soon\""),
             ("deal", "body", f"{w['crafter']}: Thrallix\nWobbly Vest  x2\n{w['mats']}: {w['all']}\n"
                              f"{w['when']}: {w['now']}"))
    for card, field, text in texts:
        o[card][field].SetText(o[card][field], text)


def _wt():
    import flow_whatstraining as F
    src = F.rows()
    if not src:
        return None
    p = F.picks(src, *F.shipped())
    if not p:
        return None
    p["title"] = F.title(F.shipped()[0]) or p["label"]
    c, M = F._game([F._stand_in(), F._addon("UADD"), F._addon(F.MODULE)], "enUS", p)
    M.later()
    c.H.pump(5)
    return c


def _tt():
    import flow_tomtom as F
    src = F.rows()
    if not src:
        return None
    p = F.picks(src, *F.shipped())
    if not p:
        return None
    c, _ = F._game(p)
    return c


def _wp():
    import flow_wp as F
    src = F.rows()
    p = src and F.picks(src, *F.shipped())
    if not p:
        return None
    c, _ = F._game(p)
    return c


def _fqp():
    import flow_fqp as F
    if not F.installed():
        return None
    c, M = F._game()
    M.openCanvas()
    M.crumbtest()
    M.menu()
    M.fStub()
    M.fOpen()
    M.fFill()
    M.fChaos()     # its Quest Finder: rows with a nil, odd or wrong entry, very long and broken lines
    return c


def _om():
    import flow_openmap as F
    from loader import Client, lua_str, read_text
    c = Client([F.STAND_IN, _repo("UADD"), F.module_addon()], None, "enUS")
    c.lua.execute(read_text(os.path.join(F.HERE, "flow_openmap.lua")))
    c.start()
    c.H.pump(60)
    M = c.H.om
    M.open(lua_str("Second Quest"), lua_str("Second Quest"))
    M.wait(0.6)
    c.lua.execute("WorldMapFrame:Show() OpenMapStandIn.Pointer(true)")   # the coordinates bar (Pills.lua) shown, ticking
    M.wait(0.3)
    c.lua.execute("OpenMapStandIn.NodeTip(901, 903)")   # a flight master's tooltip (Nodes.lua): name and From line
    return c


def _ofa():
    """OneForAll: the stand-in (tools/harness/ofa/) with made-up Ukrainian in ns.OFA, its late window and a chat
    line shown, so the module has changed texts. Its tooltip line is filled, then cleared and hidden, as the game does on hide: U.TipLines leaves a
    tooltip already shown as it is until it is shown again (UADD/Lines.lua), which off cannot see.
    First a shake of its small-caps wrap (UADD_OneForAll/Caps.lua) in a game of its own: 300 random acts (odd texts
    through OneForAll.UI.SmallCaps: nil, "", 10 KB, Cyrillic, `|` codes, a number; off, on, the hold key, another
    addon's wrapper set and let go; flow_ofa_pets.lua `capsShake`). A problem (an error such as a stack overflow,
    two twins in one title, its own function not back on off) raises, so chaos.py shows it with the seed."""
    import flow_ofa as F
    from chaos_steps import SEED
    if not F.module_there():
        return None
    c, M, _ = F.game()
    M.inject()
    bad = M.capsShake(SEED)
    if bad:
        raise AssertionError(f"OneForAll small-caps shake (seed {SEED}): {bad[:600]}")
    del c
    c, M, _ = F.game()
    M.inject()
    c.lua.execute("OneForAllStandIn.Late() OneForAllStandIn.Tip() GameTooltip:ClearLines() GameTooltip:Hide() "
                 "OneForAllStandIn.Say(OneForAllStandIn.T.say)")
    M.wait(0.5)
    return c


def _lp():
    """Leatrix Plus: the stand-in (tools/harness/lp/) with made-up Ukrainian in ns.LP: its panels (a late one and a hidden
    page shown), a glued tip hovered then hidden, a print of its own and one with a game name, so the module has
    changed texts. The tooltip is hidden as the game does, because U.TipLines leaves a shown tooltip as it is."""
    import flow_lp as F
    if not F.module_there():
        return None
    c, M, _ = F.game()
    M.inject()
    c.lua.execute("local S = Leatrix_PlusStandIn S.Late() S.Panel() S.ShowPage() S.Hover(S.cb) GameTooltip:ClearLines() "
                  "GameTooltip:Hide() S.Print(S.T.say) S.PrintQuest('Zorp', 1)")
    M.wait(0.5)
    return c


def _lmaps():
    """Leatrix Maps: the stand-in (tools/harness/lm/) with made-up Ukrainian in ns.LM: a late panel, the pins' three tooltips
    filled (glued names, a level tail, a discovery body), the hover label and a print, so the module has changed texts."""
    import flow_lm as F
    if not F.module_there():
        return None
    c, M, _ = F.game()
    M.inject()
    c.lua.execute("local S = Leatrix_MapsStandIn S.Late() S.Panel() S.ShowPage() S.Hover(S.cb) GameTooltip:ClearLines() "
                  "GameTooltip:Hide() S.Print(S.T.say) "
                  "S.TipDungeon('Zorpwood Hollow', 12, 14) S.TipBoat('Zorpwood Hollow', 'Fizzle Marsh') S.TipLevel('Zorp Gardens') "
                  "S.TipDiscovery('Fizzle Marsh', 'Zorp Gardens') S.HoverLabel('Fizzle Marsh', true) S.ZoneLabel('Fizzle Marsh', 1, 10)")
    M.wait(0.5)
    return c


def _repo(name):
    from loader import Addon
    return Addon(name, os.path.join(session.REPO, name), session.FLAVOR)


# (module folder, the addon whose code feeds it, build)
RECIPES = [
    ("UADD_LayerSwap", "LayerSwap", _lsw),
    ("UADD_ForeverXPBar", "ForeverXPbar", _fxpb),
    ("UADD_Auctionator", "Auctionator", _auc),
    ("UADD_AutoPotion", "AutoPotion", _ap),
    ("UADD_DialogueUI", "DialogueUI", _dui),
    ("UADD_Bagnon", "Bagnon", _bgn),
    ("UADD_Mastercraft", "Mastercraft", _mc),
    ("UADD_WhatsTraining", "WhatsTraining", _wt),
    ("UADD_TomTom", "TomTom", _tt),
    ("UADD_WaypointUI", "WaypointUI", _wp),
    ("UADD_ForeverQuestPins", "ForeverQuestPins", _fqp),
    ("UADD_RareScanner", "RareScanner", _rs),
    ("UADD_Pawn", "Pawn", _pawn),
    ("UADD_GatherMate2", "GatherMate2", _gm),
    ("UADD_Scrap", "Scrap", _scrap),
    ("UADD_LiteMount", "LiteMount", _lm),
    ("UADD_SpeedyAutoLoot", "SpeedyAutoLoot", _sal),
    ("UADD_Attune", "Attune", _att),
    ("UADD_OpenMap", "OpenMap", _om),
    ("UADD_WhatTheWhisper", "WhatTheWhisper", _wtw),
    ("UADD_LootTriage", "LootTriage", _lt),
    ("UADD_DeleteCheapestItem", "DeleteCheapestItem", _dci),
    ("UADD_WowheadQuickLink", "WowheadQuickLink", _wql),
    ("UADD_BugSack", "BugSack", _bs),
    ("UADD_RoadToSixty", "RoadToSixty", _rts),
    ("UADD_OneForAll", "OneForAll", _ofa),
    ("UADD_LeatrixPlus", "Leatrix_Plus", _lp),
    ("UADD_LeatrixMaps", "Leatrix_Maps", _lmaps),
    ("UADD_GearQuestForever", "GearQuestForever", _gq),
    ("UADD_LeatrixSounds", "Leatrix_Sounds", _ls),
]


def folders():
    """Every UADD_* folder in the repo with a TOC."""
    return sorted(d for d in os.listdir(session.REPO)
                  if d.startswith("UADD_") and os.path.isfile(os.path.join(session.REPO, d, d + ".toc")))
