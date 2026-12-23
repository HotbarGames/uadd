"""UADD_GearQuestForever/Score.lua: a player's score line (tooltip, character window, inspect window) is whole
Ukrainian or whole English. The installed addon's own PlayerScore.lua and Spec.lua run in the game stand-in (read at
test time, flow_gq_score.lua); templates and spec names are found by hash, the sources' words are made up.

  1 a spec with a word: the tooltip line ours, one line, no font touched. 2 a spec with none, or any other text a
  player's addon sends: whole English. 3 a custom spec: ours, or English when its base has no word. 4 hold key, off
  and on: the shown tooltip line and both rows follow; off gives its own functions back. 5 what it sends to other
  players is English, ours in force. 6 the tooltip line used for another text, or a secret one: left alone.
  7 our part throws: English, the error reported.
  Mutants (--prove): each step fails with its fix cut out.
"""
import os
import sys

import flow_gq as F
import session
from flow_pawn_game import errors

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import gq_source as G  # noqa: E402
import hashtext  # noqa: E402
from loader import Addon, Client, lua_str, read_text, txt  # noqa: E402

HERE = F.HERE
TIP, TIP0, ROW, CUSTOM = "L.daf617f6", "L.3dd7482d", "L.c1d4274d", "L.13d94645"
WORDS = {"Arms": "Зброя", "Protection": "Захист", "Fury": "Лють"}
NONE = "Subtlety"                                       # a source's word in another sense (Specs.lua NO_WORD)


def there():
    return F.module_there() and F.installed() and os.path.isfile(os.path.join(str(G.addon_dir()), "PlayerScore.lua"))


class Game:
    def __init__(self, cut=None):
        addons = [Addon(F.TARGET, os.path.join(HERE, "gearquest", F.TARGET), session.FLAVOR)]
        addons += [Addon(n, os.path.join(session.REPO, n), session.FLAVOR) for n in ("UADD", F.MODULE)]
        self.c = c = Client(addons, None, "enUS")
        for f in ("flow_gq.lua", "flow_gq_menu.lua", "flow_gq_score.lua"):
            c.lua.execute(read_text(os.path.join(HERE, f)))
        self.M, self.P = c.H.gq, c.H.gqsc
        a = str(G.addon_dir())
        ens = set(G.code_uses(G.addon_dir())) | set(G.dynamic_uses(G.addon_dir()))
        by = {"L." + hashtext.djb2(en): en for en in ens}
        self.K, self.T = {k: by[k] for k in (TIP, TIP0, ROW, CUSTOM)}, F.ours()
        own = ",".join("[%s] = %s" % (F._q(f), F._q(read_text(os.path.join(a, f))))
                       for f in ("Spec.lua", "PlayerScore.lua"))
        for code in (F.locale_src(), F.feed(), "GearQuestScoreFeed = {%s}" % own):
            self.M.feed(lua_str(code))
        for name, (file, old, new, _) in CUTS.items():
            self.M.addCut(lua_str(name), lua_str(file), lua_str(old), lua_str(new))
        self.M.cut = lua_str(cut) if cut else None
        self.P.label = c.lua.eval("{ 'Fury', %s }" % F._q(WORDS["Fury"]))
        c.start()
        c.H.pump(20)
        self.P.stub()
        for en, uk in WORDS.items():
            self.P.say(lua_str(en), lua_str(uk))

    def word(self, en):
        """Ours for a spec: its own label's Ukrainian in our data, else the sources' word."""
        if en.startswith("Custom-"):
            return self.T[CUSTOM] % self.word(en[7:])
        return self.T.get("L." + hashtext.djb2(en)) or WORDS[en]

    def hover(self, name, payload=None):
        if payload:
            self.P.answer(lua_str(name), lua_str(payload))
        return txt(self.P.hover(lua_str(name)))

    def tip(self, which, name, n, spec):
        t = self.T[TIP] % (n, self.word(spec)) if which == "uk" else self.K[TIP] % (n, spec)
        return name + "\n" + t

    def rows(self, which, mine, his):
        """Both rows without the score's colour code: (n, spec) of the character, of the inspected player."""
        def one(n, spec):
            v = "%d/100" % n
            return self.T[ROW] % (v, self.word(spec)) if which == "uk" else self.K[ROW] % (v, spec)
        return one(*mine) + "\n" + one(*his)

    def shown(self):
        import re
        return re.sub(r"\|c[0-9a-f]{8}|\|r", "", txt(self.P.rows()))


def sc1(check, g):
    before = txt(g.P.fonts())
    got = g.hover("Annaquix", "S87|Arms")
    plain = g.hover("Bobquix", "S40")
    after = txt(g.P.fonts())
    ok = (got == g.tip("uk", "Annaquix", 87, "Arms") and plain == "Bobquix\n" + g.T[TIP0] % 40
          and before == after and "nil" in after and "FRIZQT" in after)
    check("score 1: a player's tooltip line: ours, one line, the game's own font", ok, [got, plain, before, after])
    return ok


def sc2(check, g):
    got = [g.hover("Cquix", "S55|" + NONE), g.hover("Dquix", "S56|Wobbly gizmo"), g.hover("Equix", "S57|Beast Mastery")]
    want = [g.tip("en", "Cquix", 55, NONE), g.tip("en", "Dquix", 56, "Wobbly gizmo"),
            g.tip("en", "Equix", 57, "Beast Mastery")]
    ok = got == want
    check("score 2: a spec with no word of ours, or another text it was sent: the line whole English", ok, got)
    return ok


def sc3(check, g):
    got = [g.hover("Fquix", "S61|Custom-Protection"), g.hover("Gquix", "S62|Custom-" + NONE)]
    ok = got == [g.tip("uk", "Fquix", 61, "Custom-Protection"), g.tip("en", "Gquix", 62, "Custom-" + NONE)]
    check("score 3: a custom spec: ours; whole English when its base has no word", ok, got)
    return ok


def sc4(check, g):
    P, M = g.P, g.M
    P.score(87)
    P.answer(lua_str("Hquix"), lua_str("S70|Protection"))
    P.windows(lua_str("Hquix"))
    g.hover("Hquix")

    def now():
        return [txt(P.tip()), g.shown(), txt(P.faces())]
    got, shows = [now()], P.shows
    M.key(True)
    got.append(now())
    resized = P.shows > shows
    M.key(False)
    got.append(now())
    M.uadd("gq off")
    got.append(now())
    own = bool(P.own())
    M.uadd("gq on")
    got.append(now())
    want = {w: [g.tip(w, "Hquix", 70, "Protection"), g.rows(w, (87, "Arms"), (70, "Protection")), "ours ours"]
            for w in ("uk", "en")}
    off = want["en"][:2] + ["own own"]                  # held: ours stays (owner, 2026-11-27); off: its own font back
    ok = got == [want["uk"], want["en"], want["uk"], off, want["uk"]] and resized and own and not P.own()
    P.close()
    check("score 4: hold key, off and on: the shown line and both rows follow, no boxes; off: its own functions and font back",
          ok, [own, resized, got])
    return ok


def sc5(check, g):
    P = g.P
    P.pick(lua_str("fury"))                             # its label is ours in its own lists now (Locale.lua)
    P.score(87)
    got = [txt(P.asked())]
    P.windows(lua_str("Nobody"))
    own = [g.shown().split("\n")[0]]
    g.M.key(True)
    own.append(g.shown().split("\n")[0])
    g.M.key(False)
    P.close()
    want = [g.rows(w, (87, "Fury"), (0, "Fury")).split("\n")[0] for w in ("uk", "en")]
    P.pick(lua_str("mine"), lua_str("mine"), lua_str("protection"), lua_str("Моя"))
    P.score(66)
    got.append(txt(P.asked()))
    P.pick(lua_str("arms"))
    label = txt(g.c.lua.eval("GearQuest.Spec:GetSpecLabel('fury', 'WARRIOR')"))
    ok = got == ["Them: S87|Fury", "Them: S66|Custom-Protection"] and label == WORDS["Fury"] and own == want
    check("score 5: what it sends to other players: English, ours in force (also a label ours in its lists)", ok,
          [got, own, "its label now: " + str(label)])
    return ok


def sc6(check, g):
    g.hover("Iquix", "S71|Arms")
    g.P.reuse(lua_str("Wobbly gizmo"))
    g.M.key(True)
    a = txt(g.P.tip())
    g.M.key(False)
    b = txt(g.P.tip())
    c0 = g.hover("Jquix", "S72|Arms")
    n = len(g.c.errors())
    g.P.secret(True)
    g.M.key(True)
    c = txt(g.P.tip())
    g.P.secret(False)
    g.M.key(False)
    quiet = len(g.c.errors()) == n
    ok = a == b == "Iquix\nWobbly gizmo" and quiet and c == c0 == g.tip("uk", "Jquix", 72, "Arms")
    check("score 6: its tooltip line used for another text, or a secret one: left alone, no error", ok, [a, b, c, quiet])
    return ok


def sc7(check, g):
    g.P.boom(True)
    got = g.hover("Kquix", "S73|Protection")
    g.P.boom(False)
    err = txt(g.P.lastError()) or ""
    ok = got == g.tip("en", "Kquix", 73, "Protection") and "a spec word broke" in err
    check("score 7: our part throws: the line whole English, the error reported", ok, [got, err[:120]])
    return ok


STEPS = [sc1, sc2, sc3, sc4, sc5, sc6, sc7]


def run(check):
    if not there():
        check("score: skipped (GearQuest Forever, its PlayerScore.lua or the module not there)", True)
        return
    g = Game()
    for step in STEPS:
        step(check, g)
    errors(g.c, check, "score")


SC, MD = "Score.lua", "Module.lua"
CUTS = {
    "install": (MD, "    U.SafeCall(ns.Score.Install)\n", "", "sc1"),
    "single": (SC, "    for _, l in ipairs(uk or en) do", "    for _, l in ipairs(en) do tip:AddLine(l[1]) end\n"
               "    for _, l in ipairs(uk or {}) do", "sc1"),
    "whole": (SC, "        if not uk then return nil end\n        out[key] = uk", "        out[key] = uk", "sc2"),
    "custom": (SC, 'h == CUSTOM and "custom"', "false", "sc3"),
    "sync": (MD, "    U.SafeCall(ns.Score.Sync, on) ", " ", "sc4"),
    "swap": (SC, "    U.SafeCall(Swap, on)\n", "", "sc4"),
    "resize": (SC, "    s.tip:Show()  ", "  ", "sc4"),
    "stats": (SC, 'UpdateStatsLine = Row("EnsureStatsRow"),', "", "sc4"),
    "inspect": (SC, '    UpdateInspectLine = Row("EnsureInspectRow") }', "}", "sc4"),
    "font": (SC, "        if not U.CyrFix(fs, kept) then return end\n", "", "sc4"),
    "fontback": (SC, "    for fs in pairs(kept) do U.SafeCall(U.CyrUnfix, fs, kept) end\n", "", "sc4"),
    "restore": (MD, "    U.SafeCall(ns.Score.Restore)\n", "", "sc4"),
    "sent": ("Locale.lua", "e.label = want end", "e.label, e.en = want, want end", "sc5"),
    "taken": (SC, "    if U.Plain(s.fs:GetText()) ~= was then return end", "", "sc6"),
    "secret": (SC, "U.Plain(s.fs:GetText())", "s.fs:GetText()", "sc6"),
    "caught": (SC, "        local good, map = pcall(Resolve)\n        if good and map",
               "        local good, map = true, Resolve()\n        if good and map", "sc7"),
}


def prove():
    bad = []
    for name, (_, _, _, step) in CUTS.items():
        g = Game(cut=name)
        try:
            ok = getattr(sys.modules[__name__], step)(lambda *_: None, g)
        except Exception as e:                              # the flow itself stopped: no proof
            ok = repr(e)[:200]
        cut = bool(g.M.wasCut)
        print(("ok    " if cut and ok is False else "FAIL  ") + f"cut {name}: cut={cut}, step {step} ok={ok}")
        if not (cut and ok is False):
            bad.append(name)
    print(f"{len(CUTS) - len(bad)}/{len(CUTS)} cuts break their step")
    return 1 if bad else 0


if __name__ == "__main__":       # alone: python3 tools/harness/flow_gq_score.py [--prove]
    if "--prove" in sys.argv:
        sys.exit(prove())
    res = []
    run(lambda name, ok, detail="": res.append((name, bool(ok), str(detail))))
    for n, ok, d in res:
        print(("ok    " if ok else "FAIL  ") + n + (f"  [{d[:900]}]" if d and not ok else ""))
    print(f"{sum(ok for _, ok, _ in res)}/{len(res)} passed")
    sys.exit(0 if all(ok for _, ok, _ in res) else 1)
