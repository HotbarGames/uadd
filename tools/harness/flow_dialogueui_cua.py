"""UADD_DialogueUI, game H: game names on Dialogue UI's quest window with ClassicUA and no UALL Forever
(UADD_DialogueUI/Names.lua; docs/LESSONS12.md "Lesson 56 again, in Dialogue UI").

  * The header title, a quest button's title (its level kept) and a reward item's name in ClassicUA's word
    (stubbed UADD.UALL routes, made-up names), in a Cyrillic font.
  * Known by source: the same words on a gossip button, and an item button whose text is not its item's
    name, stay English; an unknown title stays English.
  * "Not now" (ClassicUA not settled): English, asked again while the window shows, then Ukrainian.
  * The hold key, off and on; UALL Forever loaded: nothing asked, English (its layer names these);
    a route that throws: English, no Lua errors.
  * --prove: each cut takes one fix out of the module in memory and wants the steps to fail.
"""
import gc
import os

from loader import Client, lua_str, read_text, txt

CUTS = {
    # Texts.lua never asks Names.lua: every game name stays English.
    "names": ("Texts.lua", "if not uk and not body then uk = ns.Names.Text(fs, orig[fs]) end", ""),
    # Names.lua asks with UALL Forever loaded too (over its layer).
    "gate": ("Names.lua", 'function N.Wanted() return not Loaded("UALLF")', "function N.Wanted() return true or not Loaded(\"UALLF\")"),
    # Names.lua takes any button with a questID for a quest button (by words, not source).
    "source": ("Names.lua", "if QUEST_BUTTON[rawget(b, \"type\")] and type(qid) == \"number\" then",
               "if type(en) == \"string\" and QUEST_BUTTON[\"availableQuest\"] then qid = qid or 4242"),
    # Names.lua takes an item button's text for its item's name without comparing.
    "itemsource": ("Names.lua", "if ItemName(iid) ~= en or not N.Wanted() then return nil end",
                   "if not N.Wanted() then return nil end"),
    # Names.lua does not know the portrait: the NPC's name under it stays English.
    "portrait": ("Names.lua", "if IsPortrait(b) then", "if false then"),
    # Names.lua cuts after one space only: the real line has two after the level ("|r " + "%s %s"), so the title is
    # asked with an edge space, the sources refuse it, and every quest button with a level stays English.
    "onespace": ("Names.lua", 'text:match("^(|c%x%x%x%x%x%x%x%x[^|]*|r +)([^ ].*)$")',
                 'text:match("^(|c%x%x%x%x%x%x%x%x[^|]*|r )(.+)$")'),
}

UA = {"title": "Хиткий ґаджет", "quest": "|cffffff0012|r  Хиткий ґаджет", "plain": "    Хиткий ґаджет",
      "item": "Іржавий ґаджет", "portrait": "Хиткий коваль"}
STAY = ("late", "gossip", "stale")


def _game(F, cut=None):
    c = Client([F.STAND_IN, F._uadd(), F._module()], None, "enUS")
    c.lua.execute(read_text(os.path.join(F.HERE, "flow_dialogueui.lua")))
    c.lua.execute(read_text(os.path.join(F.HERE, "flow_dialogueui_cua.lua")))
    M = c.H.dui
    if cut:
        file, old, new = CUTS[cut]
        M.addCut(lua_str(cut), lua_str(file), lua_str(old), lua_str(new))
        M.cut = lua_str(cut)
    c.start()
    c.H.pump(60)
    M.cuaSetup()
    M.showAll()
    M.cuaShow()
    M.wait(F.WAIT)
    return c, M


def steps(F, c, M, check):
    ok = [True]

    def chk(name, good, detail=""):
        ok[0] = ok[0] and bool(good)
        check(name, good, detail)

    def en_all(step):
        bad = [n for n in ("title",) + tuple(M.CUA_EN.keys()) if n != "title" and txt(M.cuaText(n)) != txt(M.CUA_EN[n])]
        chk(f"cua: {step}: every name exactly the English", not bad, bad)

    ua, stay_names = dict(UA), list(STAY)

    def ua_all(step):
        bad = [(n, txt(M.cuaText(n))) for n in ua if txt(M.cuaText(n)) != ua[n]]
        chk(f"cua: {step}: title, quest buttons and reward item in ClassicUA's word", not bad, bad[:3])
        stay = [n for n in stay_names if txt(M.cuaText(n)) != txt(M.CUA_EN[n])]
        chk(f"cua: {step}: unknown title, gossip words, stale item button stay English", not stay, stay)
        fonts = [txt(x) for x in c.lines(M.fontsCyr())]
        chk(f"cua: {step}: Ukrainian in a Cyrillic font", not fonts, fonts[:3])

    ua_all("shown")
    M.cuaLate()
    M.wait(F.WAIT)
    chk("cua: 'not now' asked again while shown, then Ukrainian", txt(M.cuaText("late")) == "|cff40c04011|r  Пізня шестірня",
        txt(M.cuaText("late")))
    ua["late"] = "|cff40c04011|r  Пізня шестірня"
    stay_names.remove("late")
    M.hold(True, F.HELD)
    en_all("hold key")
    M.hold(False, F.HELD)
    M.cuaShow()
    M.wait(F.WAIT)
    ua_all("let go, page again")
    M.uadd("dialogueui off")
    M.wait(F.WAIT)
    en_all("off")
    M.uadd("dialogueui on")
    M.cuaShow()
    M.wait(F.WAIT)
    ua_all("on again")
    M.cuaUallf(True)
    n0 = int(M.cuaAsked())
    M.cuaShow()
    M.wait(F.WAIT)
    title = txt(M.cuaText("title"))
    chk("cua: UALL Forever loaded: the names stay English, nothing asked",
        title == "The Wobbly Gizmo" and int(M.cuaAsked()) == n0, [title, int(M.cuaAsked()) - n0])
    chk("cua: UALL Forever loaded: the portrait's name its layer left English is ours",
        txt(M.cuaText("portrait")) == UA["portrait"], txt(M.cuaText("portrait")))
    M.cuaUallf(False)
    M.cuaMode("throw")
    M.cuaShow()
    M.wait(F.WAIT)
    title = txt(M.cuaText("title"))
    chk("cua: a route that throws: English", title == "The Wobbly Gizmo", title)
    M.cuaMode("answer")
    errs = c.errors()
    chk("cua: no Lua errors", not errs, "; ".join(f"{w}: {m[:160]}" for w, m, _ in errs[:3]))
    return ok[0]


def game_h(F, check):
    c, M = _game(F)
    steps(F, c, M, check)
    del c, M
    gc.collect()


def prove(F):
    bad = []
    for name in CUTS:
        c, M = _game(F, name)
        ok = steps(F, c, M, lambda *_: None)
        cut = bool(M.wasCut)
        print(("ok    " if cut and ok is False else "FAIL  ") + f"cut {name}: cut={cut}, steps cua ok={ok}")
        if not (cut and ok is False):
            bad.append(name)
        del c, M
        gc.collect()
    print(f"{len(CUTS) - len(bad)}/{len(CUTS)} cuts break their step")
    return 1 if bad else 0


if __name__ == "__main__":
    import sys
    import flow_dialogueui as F_
    if "--prove" in sys.argv:
        sys.exit(prove(F_))
    res = []
    game_h(F_, lambda n, ok, d="": res.append((n, bool(ok), str(d))))
    for n, ok, d in res:
        print(("ok    " if ok else "FAIL  ") + n + (f"  [{d}]" if d and not ok else ""))
    print(f"{sum(ok for _, ok, _ in res)}/{len(res)} passed")
    sys.exit(0 if all(ok for _, ok, _ in res) else 1)
