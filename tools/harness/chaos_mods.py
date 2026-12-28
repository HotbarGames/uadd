"""The chaos test's modules: for each UADD_* folder with a harness flow, how to build its game with the flow's
own builder (the stand-in, UADD, the module) and show the addon's windows, so the module has changed texts.

RECIPES: [(module folder, the addon its code is, build)]; build() -> Client, or None when the flow cannot run
here (the addon is not installed). Questie and the Dungeon Journal need the real addons and UALL Forever
(flow.py, flow_dj_module.py): they are left to those flows and named in SKIPPED.
The builders from RareScanner on are in chaos_mods2.py; OneForAll and the Leatrix ones in chaos_mods3.py.
"""
import os

import session
from chaos_mods2 import _att, _bbf, _bs, _bw, _dbm, _dci, _gm, _gq, _lm, _ls, _lt, _pawn, _rts, _sal, _scrap, _wql, _wtw
from chaos_mods3 import _gb, _gtfo, _lmaps, _lp, _ltg, _ofa, _ph, _uwu, _wub  # OneForAll, Leatrix, GTFO, UwU, Glowing Bars, PriceHead, Wuber, Last Target
import chaos_bgt, chaos_fcr, chaos_fpf, chaos_syn, chaos_wff, chaos_wfit  # noqa: E401  one module each
from chaos_rs import _rs      # with a shake of its wanted-rare wrap first (Wanted.lua)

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
    import chaos_fxpb_lang                  # its language menu shaken first (Language.lua, lesson 101)
    bad = chaos_fxpb_lang.shake()
    if bad:
        raise AssertionError(f"language menu shake ({len(bad)}): " + "; ".join(bad))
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
    import chaos_mc_lang                    # its language list shaken first (Language.lua, lesson 101)
    bad = chaos_mc_lang.shake()
    if bad:
        raise AssertionError(f"language list shake ({len(bad)}): " + "; ".join(bad))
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


def _spf():
    import flow_spf as F
    return F.shown() if F.module_there() else None


def _eui():
    import chaos_eui_lang                       # its language row shaken first (Language.lua, lesson 101)
    return chaos_eui_lang.game()


def _dt():
    import flow_dt as F
    return F.shown() if F.module_there() else None


def _pl():
    import chaos_pl_lang                    # its language list shaken first (Language.lua, lesson 101), then the game
    return chaos_pl_lang.recipe()


def _tmw():
    import flow_tmw as F
    return F.shown() if F.module_there() else None


def _lim():
    import flow_lim as F
    return F.shown() if F.module_there() and F.pinned_there() else None


def _sao():
    """SpellActivationOverlay: the stand-in panel with its first open done (class labels, dropdown) and both popups asked,
    so the module has changed texts on every kind of surface."""
    import flow_sao as F
    if not F.module_there():
        return None
    c = F.shown()
    c.lua.execute("local S = SpellActivationOverlayStandIn S.Open() S.Ask('SAO_DISABLE_GAME_ALERT') "
                  "for _, cb in pairs(S.boxes) do S.Toggle(cb, false) S.Toggle(cb, true) end")
    c.H.sao.wait(0.3)
    return c


def _repo(name):
    from loader import Addon
    return Addon(name, os.path.join(session.REPO, name), session.FLAVOR)

def _alf():
    import flow_alf as F
    return F.shown() if F.module_there() else None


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
    ("UADD_ShortestPathForever", "ShortestPathForever", _spf),
    ("UADD_EllesmereUI", "EllesmereUI", _eui),
    ("UADD_Details", "Details", _dt),
    ("UADD_Plater", "Plater", _pl),
    ("UADD_TellMeWhen", "TellMeWhen", _tmw),
    ("UADD_LiminalPassage", "LiminalPassage", _lim),
    ("UADD_DBM", "DBM-Core", _dbm),
    ("UADD_GTFO", "GTFO", _gtfo),
    ("UADD_FitCraft", "FitCraft", chaos_fcr._fcr),
    ("UADD_WoWForeverFitness", "WoWForeverFitness", chaos_wff._wff),
    ("UADD_FlightPathFitness", "FlightPathFitness", chaos_fpf._fpf),
    ("UADD_WoWFitness", "WoWFitness", chaos_wfit._wfit),
    ("UADD_SpellActivationOverlay", "SpellActivationOverlay", _sao),
    ("UADD_AtlasLoot", "AtlasLootClassic", _alf),
    ("UADD_ForeverUwU", "ForeverUwU", _uwu),
    ("UADD_BigWigs", "BigWigs", _bw),
    ("UADD_Baganator", "Baganator", chaos_bgt._bgt),
    ("UADD_Syndicator", "Syndicator", chaos_syn._syn),
    ("UADD_GlowingBars", "GlowingBars", _gb),
    ("UADD_PriceHead", "PriceHead", _ph),
    ("UADD_Wuber", "Wuber", _wub),
    ("UADD_BetterBlizzFrames", "BetterBlizzFrames", _bbf),
    ("UADD_LastTarget", "LastTarget", _ltg),
]


def folders():
    """Every UADD_* folder in the repo with a TOC."""
    return sorted(d for d in os.listdir(session.REPO)
                  if d.startswith("UADD_") and os.path.isfile(os.path.join(session.REPO, d, d + ".toc")))
