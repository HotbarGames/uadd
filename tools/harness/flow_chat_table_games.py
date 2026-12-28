"""The games of flow_chat_table.py: how each module's addon is started (by the module's own flow), where its word table is,
and the addons' own code its steps run, read from the pinned addons (not kept here). Nothing runs from here."""
import os
import re

import session
from loader import Addon, Client, lua_str, read_text

ACE = 'local A = LibStub("AceLocale-3.0", true) return A.apps["%s"]'


def _addon(name):
    return Addon(name, os.path.join(session.REPO, name), session.FLAVOR)


def pin(name):
    return os.path.join(session.addons_dir(), name)


# ── Each module's own flow starts its addon ──────────────────────────────────────────────────────────────────────

def bagnon():
    import flow_bagnon as f
    return f._game([f._stand_in("Bagnon"), f._addon("UADD"), f._addon("UADD_Bagnon"), f._stand_in("Bagnon_Config")])[0]


def bugsack():
    import flow_bs as f
    return f.game()[0]


def questpins():
    import flow_fqp as f
    return f._game()[0]


def gathermate():
    import flow_gm as f
    return f.game(f.words()[0], {})[0]


def litemount():
    import flow_litemount as f
    return f._game()[0]


def openmap():
    import flow_openmap as f
    c = Client([f.STAND_IN, _addon("UADD"), f.module_addon()], None, "enUS")
    c.start()
    c.H.pump(60)
    return c


def pawn():
    import flow_pawn_game as f
    return f.game({})[0]


def rarescanner():
    import flow_rarescanner as f
    return f._game([f.TARGET])[0]


def scrap():
    import flow_scrap as f
    return f.game(f.words()[0])[0]


def tellmewhen():
    import flow_tmw as f
    return f.game(real=True)[0]


def tomtom():
    import extract_chat_keys
    import flow_tomtom as f
    import flow_tomtom_texts as t
    import hashtext
    import tt_rules
    src = t.rows()
    p = t.picks(src, *t.shipped()[:3])
    titles = [r[0] for r in src if hashtext.key(r[0]) in tt_rules.TITLES]
    p["stay"] = list(p["stay"]) + titles + sorted(extract_chat_keys.module("TomTom")[0])     # the stand-in's table gets them
    return f._game(p)[0]


def whisper():
    import flow_wtw as f
    return f.game()[0]


def ellesmere():
    import flow_eui as f
    return f.game()[0]


def journal():
    from flow_dj import DJSession
    return DJSession(addons=[Addon("ForeverDungeonJournal", pin("ForeverDungeonJournal"), session.FLAVOR), _addon("UADD"),
                             _addon("UADD_DungeonJournal")]).client


def wuber():
    import flow_wub as f
    return f.game()[0]


# module -> (its game, its /uadd key, the Lua that gives its table, hashed keys, looks at every window, the least of ours,
# the addons it needs)
TABLES = {
    "Bagnon": (bagnon, "bagnon", ACE % "Bagnon", False, False, 10, ("BagBrother",)),
    "BugSack": (bugsack, "bs", "return BugSack.L", True, False, 7, ("BugSack",)),
    "ForeverQuestPins": (questpins, "foreverquestpins", "return HARNESS.ns.ForeverQuestPins.L", False, False, 75,
                         ("ForeverQuestPins",)),
    "GatherMate2": (gathermate, "gathermate2", ACE % "GatherMate2", True, False, 6, ("GatherMate2",)),
    "LiteMount": (litemount, "litemount",
                  "return LiteMount.LM and LiteMount.LM.L or HARNESS.ns.LiteMount.L", False, True, 3, ("LiteMount",)),
    "OpenMap": (openmap, "openmap", "return OpenMap.L", False, False, 60, ("OpenMap",)),
    "Pawn": (pawn, "pawn", "return PawnLocal", False, False, 1, ("Pawn",)),
    "RareScanner": (rarescanner, "rarescanner", ACE % "RareScanner", False, True, 95, ("RareScanner",)),
    "Scrap": (scrap, "scrap", ACE % "Scrap", False, True, 3, ("Scrap",)),
    "TellMeWhen": (tellmewhen, "tmw", ACE % "TellMeWhen", False, False, 25, ("TellMeWhen",)),
    "TomTom": (tomtom, "tomtom", "return TomTom.L", True, False, 40, ("TomTom",)),
    "WhatTheWhisper": (whisper, "wtw", "return WhatTheWhisper.LocaleData.enUS", True, True, 25, ("WhatTheWhisper",)),
}
GATES = {
    "EllesmereUI": (ellesmere, ("EllesmereUI", "EllesmereUIOptions")),
    "DungeonJournal": (journal, ("ForeverDungeonJournal",)),
    "Wuber": (wuber, ("Wuber",)),
}


# ── The addons' own code ─────────────────────────────────────────────────────────────────────────────────────────

def real_code(c, name):
    """What a module's steps run of its addon: put into M before the game starts."""
    M = c.H.btn
    if name == "TomTom":                                         # its functions that save, print, send or draw a title
        M.real = c.lua.table()
        for rel, names in (("core/waypoints.lua", ("TomTom:GetKey", "TomTom:GetKeyArgs", "TomTom:AddWaypoint",
                                                   "TomTom:SetClosestWaypoint", "TomTom:ReloadWaypoints", "TomTom:UIDIsSaved",
                                                   "_both_tooltip_show")),
                           ("modules/comm.lua", ("TomTom:CHAT_MSG_ADDON", "TomTom:SendWaypoint")),
                           ("modules/crazy_arrow/crazy_arrow.lua", ("TomTom:SetCrazyArrow", "private.GetCrazyArrowTarget")),
                           ("core/pins.lua", ("private.Pin_OnEnter",))):
            code = read_text(os.path.join(pin("TomTom"), rel))
            for n in names:                                      # a local one becomes a field of the steps' own globals
                M.real[n] = lua_str(re.search(r"^(?:local )?(function %s\(.*?^end)" % re.escape(n), code, re.M | re.S).group(1))
    elif name == "TellMeWhen":                                   # its list of warnings, up to the end of TMW:Warn
        code = read_text(os.path.join(pin("TellMeWhen"), "Components", "Core", "Utils.lua"))
        M.warnCode = lua_str(re.search(r"^local warn = \{\}.*?^function TMW:Warn\(.*?^end", code, re.M | re.S).group(0))
    elif name == "RareScanner":
        import chat_keys_by_hand
        M.logCode = lua_str(read_text(os.path.join(pin("RareScanner"), "Core", "Libs", "RSLogger.lua")))
        M.logKeys = c.lua.table_from([lua_str(k) for k in sorted(chat_keys_by_hand.straight("RareScanner"))])
