"""Chaos for RareScanner's own settings window (the real one, rarescanner_real.py), run by chaos_rs.py before the module's
chaos game. 100 random acts (CHAOS_SEED): another page, its menus opened, the window closed and shown, the hold key,
off and on, a fight, a text typed and left unsaved, an odd text put on one of its labels (a 10 KB one, colour codes,
"%", Cyrillic of another addon) and our own part throwing. After each: an odd text is still what was put there. At the
end, everything let go: off and held each page is RareScanner's own, on it is ours, as in a game with no chaos; then
off and on 100 times and the same again. No Lua error and no box in any of it.
"""
import chaos_cases as K
import flow_rarescanner_settings as F
from chaos_steps import SEED
from loader import lua_str, txt

LUA = r"""
local S, H = HARNESS.rss, HARNESS
local real
function S.cthrow(on)
    local E = H.ns.UADD_RareScanner.Explorer
    if on and not real then real = E.Game; E.Game = function() error("chaos: Explorer throws") end
    elseif not on and real then E.Game, real = real, nil end
end
-- Label n of those drawn gets text t, the window is looked at again, the label gets its own text back: what it showed.
function S.codd(n, t)
    local all = {}
    S.each(function(fs) all[#all + 1] = fs end)
    if #all == 0 then return t end
    local fs = all[n % #all + 1]
    local was = fs:GetText()
    fs:SetText(t)
    H.call("look", H.ns.UADD_RareScanner.Window.Look)
    H.pump(2)
    local got = fs:GetText()
    if got == t then fs:SetText(was) end           -- else the window wrote there itself: its own text stays
    return got
end
"""
ACTS = ["page"] * 5 + ["menus", "close", "show", "hold", "release", "off", "on", "fight", "peace", "type", "leave",
                       "odd", "odd", "throw", "unthrow"]
ODD = ["%s %d %%", "Zorp " * 2000, "|cffff0000Wobbly|r gizmo", " ", "|r|r|c", "Wobbly\n\ngizmo"]


def _end(S, ref, fonts, on):
    """[problem]: the pages off, held and on against those of a game with no chaos."""
    S.slash(False)
    bad = ["off: " + d for d in (F._other(F._pages(S, F.FEW, True), fonts), F._other(F._pages(S, F.FEW), ref)) if d]
    S.slash(True)
    got = F._other(F._pages(S, F.FEW), on)
    S.hold(True)
    held = F._other(F._pages(S, F.FEW), ref)
    S.hold(False)
    return bad + ["on: " + got] * bool(got) + ["held: " + held] * bool(held)


def shake(seed=SEED, acts=100, cut=None):
    """[problem]; empty: all fine, or no pinned RareScanner here."""
    if not F.real.folder():
        return []
    ref, fonts = F._reference()
    c, S = F._start(cut)
    c.lua.execute(LUA)
    C = c.lua.globals().CHAOS                      # chaos_more builds the recipe again with a hook of ours refused:
    if C and C.hookFail:                           # what stays English then is not this shake's to judge
        return [f"Lua error: {w}: {m[:160]}" for w, m, _ in c.errors()[:2]]
    S.start()
    S.open()
    S.all(False, False, F.FEW)
    F._open_list(S)
    on = F._pages(S, F.FEW)
    rnd, bad = K.seeded(seed, "rs window"), []
    pages = txt(S.sections()).split()
    fight = False
    for i in range(acts):
        a = rnd.choice(ACTS)
        if a == "page" and not fight:
            S.show()
            S.go(rnd.choice(pages))
        elif a == "menus":
            S.sig(False, True)
        elif a == "close":
            S.close()
        elif a == "show" and not fight:
            S.show()
        elif a in ("hold", "release"):
            S.hold(a == "hold")
        elif a in ("off", "on"):
            S.slash(a == "on")
        elif a in ("fight", "peace"):
            fight = a == "fight"
            S.fight(fight)
        elif a == "type":
            S.typeIn(lua_str(rnd.choice(ODD)))
        elif a == "leave":
            S.leaveBox()
        elif a in ("throw", "unthrow"):
            S.cthrow(a == "throw")
        elif a == "odd":
            text = rnd.choice(ODD)
            got = txt(S.codd(rnd.randrange(1000), lua_str(text)))
            if got != text and any("Ѐ" <= ch <= "ӿ" for ch in got) and any(w in got for w in ("obbly", "Zorp")):
                bad.append(f"{i} odd {text[:30]!r}: half a line {got[:60]!r}")
    S.cthrow(False)
    S.leaveBox()
    S.hold(False)
    S.fight(False)
    S.slash(True)
    S.close()                                      # a text typed and not saved goes with its page
    S.show()
    bad += _end(S, ref, fonts, on)
    for _ in range(100):
        c.lua.execute('SlashCmdList.UADD("rarescanner off") SlashCmdList.UADD("rarescanner on")')
    S.wait(1)
    bad += ["after 100 off/on: " + b for b in _end(S, ref, fonts, on)]
    bad += [f"box: {txt(h.name)} {txt(h.sample)[:60]}" for h in list(c.H.boxHits.values())[:2]]
    return bad[:5] + [f"Lua error: {w}: {m[:160]}" for w, m, _ in c.errors()[:2]]
