"""The game's own words in Questie's windows (UADD_Questie/GameWords.lua, GameNames.lua, GameHints.lua, GameMenus.lua).

Questie 12.22 draws OVERVIEW, WORLD, REWARDS, SHOW_MAP... from the client's global strings, not from its l10n table, so
they stayed English in the game (the owner's shots, 2026-12-27; lesson 1 again). Here, in the real windows: the overview,
a quest's page (quest 364: rewards, the map label, a faction, its goal), the side tabs' tooltips, the History dates,
a hint's button, a question's buttons. Each in Ukrainian, in English while the key is held, Ukrainian after, and English
once the module is off; no text on the screen may be a game global of the list in English; no global is ever written.

Alone: python3 tools/harness/flow_questie_gamewords.py [--prove] (each mutant cuts one fix, and its step must fail).
"""
import os
import re

import flow_questie_lines
from loader import read_text, txt

HERE = os.path.dirname(os.path.abspath(__file__))
LUA = ("flow_questie_lists.lua", "flow_questie_journey.lua", "flow_questie_gamewords.lua")
OTHER = "Wobbly gizmo tip"
QUEST, GOAL_EN = 364, "Shadow Priest Sarvis wants you to kill 8 Mindless Zombies and 8 Wretched Zombies."
OVERVIEW = {"Overview": "Огляд", "World": "Світ", "Character": "Персонаж", "Other": "Інше", "Class": "Клас",
            "Reputation": "Репутація", "Dungeons": "Підземелля"}
PAGE = {"Rewards": "Нагороди", "Show Map": "На карті", "Reputation Reward: +100 Undercity": "Нагорода репутацією: +100 Андерсіті"}
OKAY_OURS, OKAY_HELD = ", ".join(["Гаразд ours 12"] * 3), ", ".join(["Okay ours 12"] * 3)
OKAY_OFF = "Okay GameFontNormal 12, Okay GameFontHighlight 12, Okay GameFontDisable 12"
MONTHS = "January|February|March|April|May|June|July|August|September|October|November|December"
DAYS = "Sunday|Monday|Tuesday|Wednesday|Thursday|Friday|Saturday"


def _cyr(s):
    return bool(re.search("[\u0400-\u04ff]", s))


def _lines(x):
    return [s for s in txt(x).split("\n") if s]


def _miss(lines, want):
    return [w for w in want if w not in lines]


class Page:
    """What a window shows: checked in Ukrainian, held, let go."""
    def __init__(self, f, c, step):
        self.f, self.c, self.step = f, c, step

    def texts(self):
        return _lines(self.c.F.GW.Texts())

    def boxes(self):
        return int(self.c.F.J.Texts()[2])

    def held(self, on):
        self.c.F.key("SHIFT", on)
        self.c.F.wait(1.2 if not on else 1.0)

    def three(self, name, words):
        """words: {English: ours}"""
        f, step = self.f, self.step
        first = self.texts()
        left = [w for w in words if w in first]
        f.check(f"{step}: {name}: Ukrainian, no boxes", not _miss(first, words.values()) and not left and not self.boxes(),
                f"missing {_miss(first, words.values())}, English {left}, {self.boxes()} boxes")
        self.held(True)
        held = self.texts()
        uk = [x for x in held if _cyr(x)]
        f.check(f"{step}: {name}: held: English", not _miss(held, words) and not uk,
                f"missing {_miss(held, words)}, Ukrainian {uk[:5]}")
        self.held(False)
        back = self.texts()
        f.check(f"{step}: {name}: let go: as before", back == first and not self.boxes(),
                f"{[x for x in back if x not in first][:5]} / {[x for x in first if x not in back][:5]}")
        return first, held


def run(f, c, step="gamewords"):
    for name in LUA:
        c.lua.execute(read_text(os.path.join(HERE, name)))
    F, J, G = c.F, c.F.J, c.F.GW
    p = Page(f, c, step)
    f.check(f"{step}: the harness has each global we name, in the glossary's sense", txt(G.Unknown()) == "", txt(G.Unknown()))
    G.Goal(QUEST)

    # A hint's button: Questie's own hint, the same button on another addon's.
    J.Entry()
    J.Other(OTHER)
    J.Update()
    text, box, _ = G.Hint(False)
    other = txt(G.Hint(True)[0])
    f.check(f"{step}: a hint's button Ukrainian, no boxes; another addon's as it was",
            txt(text) == "Зрозуміло" and not int(box) and other == "Got It", f"{txt(text)}, {int(box)} / {other}")
    p.held(True)
    held = txt(G.Hint(False)[0])
    p.held(False)
    back = txt(G.Hint(False)[0])
    f.check(f"{step}: a hint's button: English while held, ours after", (held, back) == ("Got It", "Зрозуміло"), f"{held} / {back}")
    gone, text, font = G.Lend()
    f.check(f"{step}: a hint gone: its button is the game's again, word and font", gone and txt(text) == "Got It"
            and txt(font) == txt(G.Hint(True)[2]), f"{gone} {txt(text)} {txt(font)} / {txt(G.Hint(True)[2])}")
    J.Update()

    # The overview: its tiles, dividers and banner.
    f.check(f"{step}: Questie's window opens", J.Open("quests"))
    G.Source("overview:good")
    p.three("the overview", OVERVIEW)
    G.Source("faction:68")
    p.three("a faction's page", {"Undercity": "Андерсіті", "Reputation": "Репутація", "Faction": "Фракція", "Overview": "Огляд"})

    # A quest's page.
    G.Quest(QUEST)
    p.three("a quest's page", {**PAGE, GOAL_EN: txt(G.GOAL)})
    wide, room = G.Map()
    f.check(f"{step}: the map label fits its button", txt(G.mapText) == "На карті" and 0 < wide <= room + 1, f"{wide} in {room}")

    # The side tabs, and the tooltips of links: a quest with its goal, a giver with its level.
    tabs, quest, npc = _lines(G.Tabs()), txt(G.LinkTip("quest", QUEST)), txt(G.LinkTip("npc", 1569))
    p.held(True)
    held, hquest, hnpc = _lines(G.Tabs()), txt(G.LinkTip("quest", QUEST)), txt(G.LinkTip("npc", 1569))
    p.held(False)
    f.check(f"{step}: a quest's tooltip: its goal ours, English while held", txt(G.GOAL) in quest.replace("\n", " ")
            and GOAL_EN not in quest and "Shadow Priest Sarvis wants" in hquest.replace("\n", " "), f"{quest!r} / {hquest!r}")
    f.check(f"{step}: a giver's tooltip: its level ours, English while held", re.search(r"^Рівень \d", npc, re.M)
            and not re.search("^Level", npc, re.M) and re.search(r"^Level \d", hnpc, re.M), f"{npc!r} / {hnpc!r}")
    f.check(f"{step}: the side tabs' tooltips: ours, English while held", "Історія" in tabs and "History" not in tabs
            and "History" in held and not any(_cyr(x) for x in held), f"{tabs} / {held}")

    # The History tab: its title and dates.
    J.SeenAllBut("settings")
    J.Open("history")
    J.Live(5)
    J.Refresh()
    shown = p.texts()
    english = [x for x in shown if re.search(rf"\b({MONTHS}|{DAYS})\b", x)]
    f.check(f"{step}: the History: its title and dates Ukrainian, no boxes", "Історія" in shown and "History" not in shown
            and not english and any(re.search("листопад", x, re.I) for x in shown) and not p.boxes(), f"{english[:4]} / {shown[:12]}")
    p.held(True)
    held = p.texts()
    p.held(False)
    f.check(f"{step}: the History: held: English", "History" in held and not [x for x in held if _cyr(x)]
            and any(re.search(rf"\b({MONTHS})\b", x) for x in held), f"{[x for x in held if _cyr(x)][:5]} / {held[:8]}")
    f.check(f"{step}: the History: let go: as before", p.texts() == shown, f"{[x for x in p.texts() if x not in shown][:5]}")

    # A question's buttons, a menu's values.
    ask, fit = G.Ask("QUESTIE_DELETE_NOTE_CONFIRM")
    p.held(True)
    held = txt(G.Answers()[0])
    p.held(False)
    back = txt(G.Answers()[0])
    f.check(f"{step}: a question's buttons: ours, English while held, ours after", (txt(ask), held, back)
            == ("Так / Ні", "Yes / No", "Так / Ні") and fit, f"{txt(ask)} / {held} / {back}")
    n, english, bad = G.Questions()
    p.held(True)
    held = txt(G.Questions()[2])
    p.held(False)
    f.check(f"{step}: every question of Questie's: its text ours, no boxes, held too", n >= 8 and not txt(english) and not txt(bad) and not held,
            f"{n} asked, English: {txt(english)}, boxes: {txt(bad)} / held: {held}")
    G.Ask("QUESTIE_DELETE_NOTE_CONFIRM")
    ours = txt(G.Ok())
    p.held(True)
    held = txt(G.Ok())
    p.held(False)
    back = txt(G.Ok())
    f.check(f"{step}: OKAY beside a text box: ours in our font in every state of the button, only the word English while held",
            ours == back == OKAY_OURS and held == OKAY_HELD, f"{ours} / {held} / {back}")
    values = txt(G.Values())
    f.check(f"{step}: a menu's values: the game's words ours, a name as it is", values == "Немає / Контур / Close / Звукові ефекти / Wobbly gizmo"
            or (values.count("Close") == 1 and "Wobbly gizmo" in values and not re.search("None|Outline|Effects", values)), values)
    flow_questie_lines.lines(f, c, p, step)
    f.check(f"{step}: no game global written",txt(G.Globals()) == "", txt(G.Globals()))
    f.no_errors(c, step)


def off(f, c, step="gamewords, off"):
    """After "/uadd questie off": the shown window, the hint and the question are English again."""
    F, J, G = c.F, c.F.J, c.F.GW
    J.Open("quests")
    G.Quest(QUEST)
    c.slash("questie off")
    F.wait(1.2)
    texts = _lines(G.Texts())
    left = [w for w in [*PAGE.values(), txt(G.GOAL)] if w in texts]
    f.check(f"{step}: a quest's page: the game's words English", not left and not _miss(texts, [*PAGE, GOAL_EN]),
            f"{left} / missing {_miss(texts, [*PAGE, GOAL_EN])}")
    G.Source("overview:good")
    texts = _lines(G.Texts())
    left = [w for k, w in OVERVIEW.items() if w in texts]
    f.check(f"{step}: the overview: the game's words English", not left and not _miss(texts, OVERVIEW),
            f"{left} / missing {_miss(texts, OVERVIEW)}")
    J.Update()
    hint, ask = txt(G.Hint(False)[0]), txt(G.Answers()[0])
    f.check(f"{step}: a hint's button, a question's buttons: English", hint in ("Got It", "none") and ask == "Yes / No", f"{hint} / {ask}")
    f.check(f"{step}: every question of Questie's: no boxes", not txt(G.Questions()[2]), txt(G.Questions()[2]))
    okay = txt(G.Ok())
    f.check(f"{step}: OKAY beside a text box: English, each state the game's own font", okay == OKAY_OFF, okay)
    flow_questie_lines.off_on(f, c, step)
    f.no_errors(c, step)


WORDS, NAMES, HINTS, MENUS = "GameWords.lua", "GameNames.lua", "GameHints.lua", "GameMenus.lua"
SPOTS = "GameSpots.lua"
MUTANTS = {
    "list": ('OVERVIEW = "ui.overview", ', "", "gamewords: the overview: Ukrainian", WORDS),
    "banner": ('{ "GetBanner", "GetSection", "GetLabel" }', '{ "GetSection", "GetLabel" }', "gamewords: the overview: Ukrainian", SPOTS),
    "dividers": ('{ "GetBanner", "GetSection", "GetLabel" }', '{ "GetBanner", "GetSection" }', "gamewords: the overview: Ukrainian", SPOTS),
    "group": ("return type(en) == \"string\" and name ~= \"\" and l10n(en) or name", "return name", "gamewords: the overview: held", SPOTS),
    "rewards": ('a[2] = W.At(a[2], "REWARDS")', "", "gamewords: a quest's page: Ukrainian", SPOTS),
    "key": ('return L.state == "on" and L.IsActive() and not O.held and true or false', 'return L.state == "on"',
            "gamewords: a quest's page: held", WORDS),
    "tab": ("tab.titleIsTranslated = nil", "tab.titleIsTranslated = true", "gamewords: the side tabs", SPOTS),
    "off": ("    U.SafeCall(O.JourneyKey)", "", "gamewords, off: a quest's page", WORDS),
    "faction": ("if reading then out[1] = N.Rewards(out[1]) end", "", "gamewords: a quest's page: Ukrainian", NAMES),
    "goal": ("        Goal(out, a)\n", "", "gamewords: a quest's page: Ukrainian", NAMES),
    "dates": ('    W.Around("JourneyTree", "SetNodes", History)\n', "", "gamewords: the History: its title", NAMES),
    "label": ("if met or U.Plain(text)", "if true or U.Plain(text)", "gamewords: a quest's page: Ukrainian", HINTS),
    "back": ("    W.Free(button)\n", "", "gamewords: a hint gone", HINTS),
    "hint": ("    if W.Fix(button, ", "    if false and W.Fix(button, ", "gamewords: a hint's button Ukrainian", HINTS),
    "ask": ('    W.Around("QuestiePopup", "Show", nil, Popup)\n', "", "gamewords: a question's", MENUS),
    "asktext": ("    ns.ControlFont.Label(frame.Text)\n", "", "gamewords: every question of Questie's", MENUS),
    "unlisted": ("then l10n.translations[key] = { enUS = true } end", "then end", "gamewords: every question of Questie's", "Locale.lua"),
    "okay": ('W.Around("QuestieOptionsControls", "Create", Item, Okay)', 'W.Around("QuestieOptionsControls", "Create", Item)',
             "gamewords: OKAY beside", MENUS),
    # A hint's button: OKAY's own label also gets ours from ControlFont.lua, so it shows no box without this.
    "buttonfont": ("not U.ButtonCyr(w) then", "false then", "gamewords: a hint's button Ukrainian", WORDS),
    "okayback": ("        return U.FontsForced(U.ButtonBack, w)\n", "        return\n", "gamewords, off: OKAY beside", WORDS),
    "name": ("value == text and text or Value(text)", "Value(text)", "gamewords: a menu's values", MENUS),
    **flow_questie_lines.MUTANTS,
}


def run_checks():
    import flow
    f = flow.Flow()
    c = f.start()
    f.collect(c)
    c.seen_errors = len(c.errors())
    run(f, c)
    off(f, c)
    return f.checks, f.facts


def prove():
    import loader
    from flow_controls import _cut
    good = True
    for name, (old, new, step, where) in MUTANTS.items():
        plain, loader.read_text = _cut(old, new, where)
        try:
            cs, _ = run_checks()
        finally:
            loader.read_text = plain
        failed = [f"{x.name[:60]} [{str(x.detail)[:120]}]" for x in cs if x.name.startswith(step) and not x.ok]
        good = good and bool(failed)
        print(("proof ok  " if failed else "PROOF BAD ") + f"questie gamewords {name}: " + "; ".join(failed)[:300])
    return good


if __name__ == "__main__":
    import sys
    import boxes
    import flow
    cs, _ = run_checks()
    cs += boxes.segment("qgame", flow.Check)            # run.py does it for the segment (lesson 96)
    for x in cs:
        print(("ok    " if x.ok else "FAIL  ") + x.name + (f"  [{x.detail}]" if x.detail else ""))
    print(f"{sum(x.ok for x in cs)}/{len(cs)} passed")
    good = all(x.ok for x in cs) and ("--prove" not in sys.argv or prove())
    sys.exit(0 if good else 1)
