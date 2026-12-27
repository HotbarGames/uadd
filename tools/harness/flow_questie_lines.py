"""Whole lines around the game's words in Questie's windows: a part of flow_questie_gamewords.py (run that one).

A standing ("Friendly") sits in two lines of Questie's own words, and after a faction's name. Each such line is whole
Ukrainian, or whole English when no source names the faction or the glossary does not know the standing. Also the level
a quest asks for, Cancel in Questie's menus, and "Show Map" after the key was held.
The Lua side is flow_questie_gamewords.lua (G.Asks and below).
"""
import re

from loader import txt

QUEST = 364
OURS = ["Андерсіті: Дружній + 200", "Андерсіті: нижче, ніж «Дружній»"]
ENGLISH = ["Undercity: Friendly + 200", "Undercity: below Friendly"]
GIZMO = ["Wobbly Gizmo: Friendly + 200", "Wobbly Gizmo: below Friendly"]
CHUMMY = ["Undercity: Chummy + 200", "Undercity: below Chummy"]
PAGE = ["Дружній   400 / 6000", "З усіма доступними зараз завданнями: Дружній  575 / 6000"]
PAGE_ENGLISH = ["Friendly   400 / 6000", "With all quests you can do now: Friendly  575 / 6000"]
PAGE_CHUMMY = [x.replace("Friendly", "Chummy") for x in PAGE_ENGLISH]


def _picked(text):
    """The lines with a standing in them, whole and in their order."""
    return [x for x in txt(text).split("\n") if re.search("Дружн|Friendly|Chummy", x)]


def lines(f, c, p, step):
    G = c.F.GW
    G.Asks(QUEST)
    ours, page = _picked(G.Asked(QUEST, True)), _picked(G.Faction())
    boxes = p.boxes()
    p.held(True)
    held = _picked(G.Texts())
    p.held(False)
    back = _picked(G.Texts())
    f.check(f"{step}: a faction's page: its standing lines whole ours, whole English while held, no boxes",
            page == back == PAGE and held == PAGE_ENGLISH and not boxes, f"{page} / {held} / {back}, {boxes} boxes")
    G.Asked(QUEST, True)
    p.held(True)
    held = _picked(G.Texts())
    p.held(False)
    back = _picked(G.Texts())
    f.check(f"{step}: a quest's reputation lines: whole ours, whole English while held",
            ours == back == OURS and held == ENGLISH, f"{ours} / {held} / {back}")
    gizmo = _picked(G.Asked(QUEST, False))
    f.check(f"{step}: a faction no source names: its lines whole English", gizmo == GIZMO, f"{gizmo}")
    G.Chummy(True)
    quest, page = _picked(G.Asked(QUEST, True)), _picked(G.Faction())
    G.Chummy(False)
    f.check(f"{step}: a standing the glossary does not know: a quest's lines whole English", quest == CHUMMY, f"{quest}")
    f.check(f"{step}: a standing the glossary does not know: a faction's lines whole English", page == PAGE_CHUMMY, f"{page}")

    tip, menu = txt(G.LinkTip("quest", QUEST)), txt(G.Cancel())
    p.held(True)
    htip, hmenu = txt(G.LinkTip("quest", QUEST)), txt(G.Cancel())
    p.held(False)
    f.check(f"{step}: the level a quest asks for: ours, English while held", "Потрібен рівень 1" in tip and "Requires" not in tip
            and "Requires Level 1" in htip, f"{tip!r} / {htip!r}")
    f.check(f"{step}: Cancel in a menu: ours, English while held",
            (menu, hmenu) == ("Wobbly gizmo / Скасувати", "Wobbly gizmo / Cancel"), f"{menu} / {hmenu}")

    G.Asked(QUEST, True)
    G.Narrow()
    seen = []
    for down in (True, False, True, False):
        p.held(down)
        G.Map()
        seen.append(txt(G.mapText))
    f.check(f"{step}: the map label: English while held, ours again after, twice, never given up as too wide",
            seen == ["Show Map", "На карті"] * 2 and not G.lost, f"{' / '.join(seen)}, given up {G.lost}")


def off_on(f, c, step):
    """The module is off: the same lines whole English; on again it works after /reload, until then they stay so."""
    G = c.F.GW
    quest, page = _picked(G.Asked(QUEST, True)), _picked(G.Faction())
    f.check(f"{step}: standing lines whole English", quest == ENGLISH and page == PAGE_ENGLISH, f"{quest} / {page}")
    c.slash("questie on")
    c.F.wait(1.2)
    quest, page = _picked(G.Asked(QUEST, True)), _picked(G.Faction())
    f.check(f"{step}: on again, before /reload: standing lines still whole English", quest == ENGLISH and page == PAGE_ENGLISH,
            f"{quest} / {page}")


NAMES, WORDS = "GameNames.lua", "ui/strings.lua"
MUTANTS = {
    "reachword": ('    ["With all quests you can do now: %s"] = "З усіма доступними зараз завданнями: %s",\n', "",
                  "gamewords: a faction's page: its standing", WORDS),
    "belowword": ('    ["below %s"] = "нижче, ніж «%s»",\n', "", "gamewords: a quest's reputation lines", WORDS),
    "standing": ('    W.Around("JourneyFactions", "GetStandingAt", nil, At)\n', "", "gamewords: a quest's reputation lines", NAMES),
    "unnamed": ('.. (back[name] or name) .. more', ".. name .. more", "gamewords: a faction no source names", NAMES),
    "unknown": ('(back[name] or not name:find("%a"))', "true",
                "gamewords: a standing the glossary does not know: a quest's", NAMES),
    "reach": ('    W.Around("JourneyFactions", "GetRows", nil, Reach)\n', "",
              "gamewords: a standing the glossary does not know: a faction's", NAMES),
    "level": ("Requires(W.Inside(", "(W.Inside(", "gamewords: the level", "GameSpots.lua"),
    "cancel": ('entry.text = W.At(entry.text, "CANCEL")', "entry.text = entry.text", "gamewords: Cancel", "GameMenus.lua"),
    # As it was before: the room taken again at each SetText of the English, ours too.
    "maproom": ("+ SLACK) end)\n", "+ SLACK) end)\n        met = false\n", "gamewords: the map label: English while held", "GameHints.lua"),
}
