"""UADD_Pawn/Scales.lua: the scale's name in Pawn's tooltip lines is ours, or the whole line goes English (lessons 6,
13, 15).

The game is flow_pawn_game's (the installed Pawn's locale files under the stand-in), with the module's own data.
The player is a mage; the lines are built as Pawn builds them (flow_pawn_scales.lua: colour, icon, name, ":",
values, then the annotation, all from PawnLocal at run time) and go through the global PawnAddTooltipLine.
UADD.UALL.Text is a stand-in with made-up Ukrainian for the spec names (read from Pawn's spec table at run time):

  1 Pawn's spec scale with a source word: whole Ukrainian, exact; 2 "not now": whole English, ours once known;
  3 the player's scale: its name as typed in our line; 4 a player's and a Pawn scale with one name: English;
  5 another class's "Class: Spec": ours with both words, English with one missing; 6 a word in another sense:
  English (NO_WORD), or ours with the glossary's spec word (SENSE: Frost); 7 the unenchanted word Pawn baked, either way: ours in ours, English in English;
  8 a line of the scale alone: ours on, English held; 9 held: whole English; 10 off gives the function under
  ours back, a later wrapper stays, let go and on and off: the same function back; 11 our part throws: Pawn's
  English line, the error reported; 12 the spec icon kept; 13 the scale selector's lines (W.Selector): Pawn's
  own "Class: Spec" ours in a Cyrillic font, the rest English, held/off English, "not now" asked again.
  --prove: each mutant cuts one fix out of Scales.lua; its step must fail.
Called from flow_pawn.run.
"""
import os
import sys

import session
from flow_pawn_game import HERE, MODULE, TARGET, PawnClient, cyr, installed, module_there
from flow_pawn_room import s14
from flow_pawn_sel import s13                 # step 13 (the selector), split out for the size budget
from loader import Addon, lua_str, read_text, txt

UK = {(8, 1): "Таємна тест", (8, 2): "Вогняна тест", (8, 3): "Морозна тест", (4, 3): "Тінь тест"}
PLUGIN = {"Quixdruid": "Квіксдруїд", "Quixbal": "Квіксбаланс"}
FROST = "Мороз"                           # glossary spec.frost: the spec's word where the route gives a spell's
PLAYER = "Zorbo Frosty"
ICON = "Interface\\Icons\\Quix_Icon"


class G:
    def __init__(self, c, M, P):
        self.c, self.M, self.P = c, M, P
        self.en = {k: txt(M.spec(*k)) for k in UK}

    def show(self, kind, name, value=12.3, base=None, pct=None, icon=None, bw=None):
        return txt(self.M.show(lua_str(kind), lua_str(name), value, base, pct, icon and lua_str(icon),
                               bw and lua_str(bw)))

    def want(self, which, kind, name, value=12.3, base=None, pct=None, icon=None):
        return txt(self.M.want(lua_str(which), lua_str(kind), lua_str(name), value, base, pct, icon and lua_str(icon)))


def game(data, cut=None, cuts=None):
    addons = [Addon(TARGET, os.path.join(HERE, "pawn"), session.FLAVOR)]
    addons += [Addon(n, os.path.join(session.REPO, n), session.FLAVOR) for n in ("UADD", MODULE)]
    c = PawnClient(addons, None, "enUS")
    for f in ("flow_pawn.lua", "flow_pawn_scales.lua"):
        c.lua.execute(read_text(os.path.join(HERE, f)))
    M, P = c.H.pawnsc, c.H.pawn
    for p, (uk, s) in data.items():
        P.put(lua_str(p), lua_str(uk), s)
    for name, (file, old, new, _) in (cuts or {}).items():
        M.addCut(lua_str(name), lua_str(file), lua_str(old), lua_str(new))
    M.cut = lua_str(cut) if cut else None
    c.start()
    c.H.pump(60)
    M.setup()
    g = G(c, M, P)
    for k, uk in UK.items():
        M.say(lua_str(g.en[k]), lua_str(uk))
        M.scale(lua_str("Quix spec %d %d" % k), lua_str("Quix scale %d %d" % k), lua_str("Starter"), *k)
    for en, uk in PLUGIN.items():
        M.say(lua_str(en), lua_str(uk))
    return g


def _arc(g):
    return g.en[(8, 1)]


def s1(check, g):
    got = {k: g.show(k, _arc(g), pct=500) for k in ("up", "big", "best")}
    want = {k: g.want("uk", k, UK[(8, 1)], pct=500) for k in got}
    ok = got == want and all(cyr(v) for v in got.values())
    check("scales 1: Pawn's spec scale with a source word: the line whole Ukrainian, exact", ok, [got, want])
    return ok


def s2(check, g):
    fr = g.en[(8, 2)]
    g.M.say(lua_str(fr), lua_str(UK[(8, 2)]), True)
    a = g.show("up", fr, pct=93)
    g.M.say(lua_str(fr), lua_str(UK[(8, 2)]))
    b = g.show("up", fr, pct=93)
    ok = a == g.want("en", "up", fr, pct=93) and b == g.want("uk", "up", UK[(8, 2)], pct=93)
    check("scales 2: 'not now' gives the whole line English; once known, whole Ukrainian", ok, [a, b])
    return ok


def s3(check, g):
    g.M.scale(lua_str("Quix mine"), lua_str(PLAYER))
    got = [g.show(k, PLAYER, pct=7) for k in ("up", "best")]
    want = [g.want("uk", k, PLAYER, pct=7) for k in ("up", "best")]
    g.M.scale(lua_str("Quix mine"), None)
    ok = got == want
    check("scales 3: the player's scale keeps its name as typed, in our line (lesson 13)", ok, [got, want])
    return ok


def s4(check, g):
    fi = g.en[(8, 2)]
    g.M.scale(lua_str("Quix twin"), lua_str(fi))
    got = g.show("up", fi, pct=93)
    g.M.scale(lua_str("Quix twin"), None)
    ok = got == g.want("en", "up", fi, pct=93)
    check("scales 4: a player's scale named like Pawn's: no knowing which, the line whole English", ok, got)
    return ok


def s5(check, g):
    g.M.scale(lua_str("Quix plug"), lua_str("Quixdruid: Quixbal"), lua_str("Wowhead"), 11, 1)
    g.M.scale(lua_str("Quix plug2"), lua_str("Quixdruid: Quixwob"), lua_str("Wowhead"), 11, 2)
    a, b = g.show("best", "Quixdruid: Quixbal"), g.show("best", "Quixdruid: Quixwob")
    ok = a == g.want("uk", "best", PLUGIN["Quixdruid"] + ": " + PLUGIN["Quixbal"]) \
        and b == g.want("en", "best", "Quixdruid: Quixwob")
    check("scales 5: another class's 'Class: Spec' ours with both words, whole English with one missing", ok, [a, b])
    return ok


def s6(check, g):
    sub = g.en[(4, 3)]
    g.M.scale(lua_str("Quix sub"), lua_str(sub), lua_str("Starter"), 4, 3)
    fr = g.en[(8, 3)]                     # the owner's Frost mage: the route's word is a spell's (UK[(8, 3)])
    got = [g.show("best", sub), g.show("up", fr, pct=500)]
    ok = got == [g.want("en", "best", sub), g.want("uk", "up", FROST, pct=500)]
    check("scales 6: a source word in another sense: the line whole English (NO_WORD), or ours with the spec's "
          "word from the glossary (SENSE)", ok, got)
    return ok


def s7(check, g):
    got = [g.show("up", _arc(g), 12.3, 10.0, 5, bw=w) for w in ("en", "uk")]
    want = g.want("uk", "up", UK[(8, 1)], 12.3, 10.0, 5)
    g.P.key(True)
    held = [g.show("up", _arc(g), 12.3, 10.0, 5, bw=w) for w in ("en", "uk")]
    g.P.key(False)
    en = g.want("en", "up", _arc(g), 12.3, 10.0, 5)
    ok = got == [want, want] and held == [en, en]
    check("scales 7: the unenchanted word Pawn baked, either way: ours in our line, English in English", ok,
          [got, held])
    return ok


def s8(check, g):
    on = g.show("", _arc(g), 12.3, 10.0, bw="uk")
    g.P.key(True)
    held = g.show("", _arc(g), 12.3, 10.0, bw="uk")
    g.P.key(False)
    ok = on == g.want("uk", "", UK[(8, 1)], 12.3, 10.0) and held == g.want("en", "", _arc(g), 12.3, 10.0)
    check("scales 8: a line of the scale alone with our baked word: ours on, whole English held", ok, [on, held])
    return ok


def s9(check, g):
    g.P.key(True)
    got = [g.show(k, _arc(g), pct=500) for k in ("up", "big", "best")]
    g.P.key(False)
    ok = got == [g.want("en", k, _arc(g), pct=500) for k in ("up", "big", "best")] and not any(map(cyr, got))
    check("scales 9: held, every line whole English", ok, got)
    return ok


def s10(check, g):
    M, bad = g.M, []
    g.P.uadd(lua_str("pawn off"))
    M.mark()
    if M.ours() or g.show("up", _arc(g), pct=5) != g.want("en", "up", _arc(g), pct=5):
        bad.append("off: ours still on")
    g.P.uadd(lua_str("pawn on"))
    if not M.ours() or M.same():
        bad.append("on: not wrapped")
    M.foreign(True)
    g.P.uadd(lua_str("pawn off"))
    if M.same() or g.show("up", _arc(g), pct=5) != g.want("en", "up", _arc(g), pct=5):
        bad.append("off under a later wrapper: it went, or ours still works")
    M.foreign(False)
    g.P.uadd(lua_str("pawn on"))
    if not M.ours() or g.show("up", _arc(g), pct=5) != g.want("uk", "up", UK[(8, 1)], pct=5):
        bad.append("let go, on: ours not on top")
    g.P.uadd(lua_str("pawn off"))
    if not M.same():
        bad.append("off: not the function under ours")
    g.P.uadd(lua_str("pawn on"))
    check("scales 10: off gives back the function under ours; a later wrapper stays; let go, on, off: the same",
          not bad, bad)
    return not bad


def s11(check, g):
    g.M.broken(True)
    got = g.show("up", _arc(g), pct=5)
    g.M.broken(False)
    err = txt(g.M.lastError()) or ""
    ok = got == g.want("en", "up", _arc(g), pct=5) and "a broken scale" in err
    check("scales 11: our part throws: Pawn's English line, the error reported", ok, [got, err[:120]])
    return ok


def s12(check, g):
    g.M.scale(lua_str("Quix spec 8 1"), lua_str("x"), lua_str("Starter"), 8, 1, lua_str(ICON))
    got = g.show("best", _arc(g), icon=ICON)
    ok = got == g.want("uk", "best", UK[(8, 1)], icon=ICON)
    check("scales 12: the spec icon before the name is kept", ok, got)
    return ok


STEPS = [s1, s2, s3, s4, s5, s6, s7, s8, s9, s10, s11, s12, s13, s14]
F = "Scales.lua"
SEL_F = "ScaleSelector.lua"
CUTS = {
    "fix": (F, "if type(text) ~= \"string\" or #text > MAX or not text:find(CYR) then return text end",
            "do return text end", s1),
    "install": (F, "    _G.PawnAddTooltipLine = mine\n", "", s1),
    "restore": (F, "        _G.PawnAddTooltipLine = cur\n", "", s10),
    "fallback": (F, "local ok2, eng = pcall(Fix, text, true)", "local ok2, eng = true, text", s11),
    "noword": (F, " or NO_WORD[en] then return nil end", " then return nil end", s6),
    "sense": (F, "    if SENSE[en] then\n", "    if false then\n", s6),
    "ambiguous": (F, "if found and (found ~= name or kind ~= k) then return nil end", "", s4),
    "later": (F, "if not ok or later then return nil end", "if not ok then return nil end", s2),
    "provider": (F, "    if not sc.Provider then return name, false end\n", "", s3),
    "base": (F, "if w == en or w == uk then return a .. (toUk and uk or en) .. c end", "", s7),
    "alone": (F, "    if uk and ns.WordsWanted() then return uk end\n", "", s8),
    "icon": (F, 'local icon, after = body:match("^(|T[^|]*|t )(.*)$")', "local icon, after", s12),
    "plugin": (F, "    return wa and wb and wa .. \": \" .. wb or nil", "    return nil", s5),
    "selector": (SEL_F, "    local uk = pre and Name(name)\n", "    local uk = nil\n", s13),
    "selprovider": (SEL_F, "if type(sc) ~= \"table\" or not sc.Provider then return nil end",
                    "if type(sc) ~= \"table\" then return nil end", s13),
    "selfit": (SEL_F, "local fits = face and (w <= room or w <= enW * 1.05 + 2)", "local fits = face", s13),
    "selenglish": (SEL_F, " or w <= enW * 1.05 + 2)", ")", s14),
    "selunknown": (SEL_F, "            waited = true\n        else", "        else", s14),
    "sellost": (SEL_F, "U.Lost(\"pawn\", U.Plain(cur), \"width\", fs)", "local _ = fs", s14),
    "selback": (SEL_F, "        if rec then fs:SetText(rec.en); drawn[line] = nil end\n", "", s13),
    "selretry": (SEL_F, "    if on and waited and tries < 10 and C_Timer then\n", "    if false then\n", s13),
}


def run(check, data):
    if not module_there() or not installed():
        return
    g = game(data)
    for step in STEPS:
        step(check, g)
    errs = g.c.errors()
    check("scales: no Lua errors", not errs, "; ".join(f"{w}: {m[:160]}" for w, m, _ in errs[:3]))


def prove():
    from flow_pawn_game import test_data
    data, _ = test_data()
    bad = []
    for name, (_, _, _, step) in CUTS.items():
        g = game(data, cut=name, cuts=CUTS)
        ok = step(lambda *_: None, g)
        cut = bool(g.M.wasCut)
        print(("ok    " if cut and ok is False else "FAIL  ") + f"cut {name}: cut={cut}, step {step.__name__} ok={ok}")
        if not (cut and ok is False):
            bad.append(name)
    print(f"{len(CUTS) - len(bad)}/{len(CUTS)} cuts break their step")
    return 1 if bad else 0


if __name__ == "__main__":       # alone: python3 tools/harness/flow_pawn_scales.py [--prove]
    if "--prove" in sys.argv:
        sys.exit(prove())
    from flow_pawn_game import test_data
    out = []
    run(lambda n, ok, d="": out.append((n, bool(ok), str(d))), test_data()[0])
    for n, ok, d in out:
        print(("ok    " if ok else "FAIL  ") + n + (f"  [{d[:400]}]" if d and not ok else ""))
    print(f"{sum(x[1] for x in out)}/{len(out)} passed")
    sys.exit(0 if out and all(x[1] for x in out) else 1)
