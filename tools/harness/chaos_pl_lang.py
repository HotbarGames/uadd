"""The chaos shake of UADD_Plater's «Українська» in Plater's own language list (docs/LESSONS2.md lesson 21;
UADD_Plater/Language.lua, lesson 101), on the list stand-in of flow_pl_lang.py.

`shake()`: 200 random acts (seed from CHAOS_SEED): a pick in the list (ours, German, Spanish, its English), its language
set outside the list (its own call), /uadd pl off and on, the hold key, combat in and out, and our Check throwing (to 5
errors: off for errors, then back). After each act its window text is whole: all ours or all its English, never a mix;
out of combat and not held, ours on means ours shown, another language chosen means no Cyrillic and the module inert;
Plater's saved language is only ever one it knows (never our code). Then off and on 100 times: our row once in the list,
never twice, and ours back after. No Lua error of UADD's may reach the game.
chaos_mods._pl runs it first; a problem raises, so chaos.py shows it as "chaos: UADD_Plater ran" FAIL.
"""
import chaos_cases as K
from chaos_steps import SEED
from loader import txt

LUA = r"""
local M = HARNESS.pll
local function NS() return HARNESS.ns.UADD_Plater end
local real
function M.cthrow(on)
    local L = NS().Lang
    if on and not real then real = L.Check; L.Check = function() error("chaos: Lang.Check throws") end
    elseif not on and real then L.Check, real = real, nil end
end
function M.count() return #PlaterStandIn.LangRows() end
function M.listed()
    local n = 0
    local S = PlaterStandIn
    S.LangClick()
    local menu = S.langObj.menu
    for i = 1, menu.count do if menu.rows[i].table.value == NS().Lang.VALUE then n = n + 1 end end
    S.LangClick()
    return n
end
"""

ACTS = ["pick uk", "pick deDE", "pick esES", "pick enUS", "pick uk", "set deDE", "set enUS", "off", "on", "hold",
        "release", "combat", "peace", "throw", "unthrow"]
KNOWN = {"nil", "enUS", "deDE", "esES"}


def recipe():
    """chaos_mods._pl: the list shaken (a problem raises), then the game with the made-up Ukrainian shown."""
    import flow_pl as F
    if not F.module_there():
        return None
    bad = shake()
    if bad:
        raise AssertionError(f"language list shake ({len(bad)}): " + "; ".join(bad))
    return F.shown()


def shake(seed=SEED):
    """[problem] of the language list under random picks and states (empty: all fine)."""
    import flow_pl as F
    import flow_pl_lang as G
    if not F.module_there():
        return []
    c, M = G._game()
    c.lua.execute(LUA)
    en = txt(c.ev("PlaterStandIn.T.label"))
    uk = txt(M.wantUk())
    rnd, bad = K.seeded(seed, "pl lang"), []
    held = fight = False
    for i in range(200):
        a = rnd.choice(ACTS)
        if a.startswith("pick "):
            M.pick(a[5:] if a != "pick uk" else "uadd-ukUA")
        elif a.startswith("set "):
            M.set(a[4:])
        elif a in ("off", "on"):
            M.cmd("pl " + a)
        elif a in ("hold", "release") and held != (a == "hold"):
            held = a == "hold"
            c.H.pl.key(held)
        elif a in ("combat", "peace") and fight != (a == "combat"):
            fight = a == "combat"
            M.combat(fight)
        elif a in ("throw", "unthrow"):
            M.cthrow(a == "throw")
        c.H.pump(1)
        s, choice, on, lang = txt(M.label()), txt(M.choice()), M.on(), txt(M.saved())
        if s not in (uk, en):
            bad.append(f"{i} {a}: a mix {s!r}")
        elif lang not in KNOWN:
            bad.append(f"{i} {a}: Plater saved {lang!r}")
        elif not fight and not held and on and s != uk:
            bad.append(f"{i} {a}: ours on, shown {s!r}")
        elif not fight and choice == "other" and (on or M.cyr() > 0):
            bad.append(f"{i} {a}: another language chosen, on {on}, Cyrillic {M.cyr()}")
        if len(bad) >= 4:
            break
    M.cthrow(False)
    if held:
        c.H.pl.key(False)
    if fight:
        M.combat(False)
    M.set("enUS")
    M.cmd("pl on")
    M.pick("uadd-ukUA")
    for n in range(100):
        M.cmd("pl off")
        M.cmd("pl on")
        if M.listed() != 1:
            bad.append(f"off/on {n}: {M.listed()} rows of ours")
            break
    c.H.pump(5)
    if M.on() and txt(M.label()) != uk:
        bad.append(f"after 100 off/on: shown {txt(M.label())!r}")
    errs = [f"{w}: {m[:120]}" for w, m, tb in c.errors() if "UADD" in (w + m + tb)]
    return bad[:4] + [f"Lua error reached the game: {e}" for e in errs[:2]]
