"""The chaos shake of UADD_EllesmereUI's «Українська» in EllesmereUI's own language row (docs/LESSONS2.md lesson 21;
UADD_EllesmereUI/Language.lua, lesson 101), on the row stand-in of flow_eui_lang.py.

`shake()`: 200 random acts (seed from CHAOS_SEED): a pick in the row (ours, German, its English, Automatic), a language
written by its own setup (outside the row; its page built again), the page built again, the panel closed and opened,
/uadd eui off and on, combat in and out, and our Language.Check throwing (to 5 errors: off for errors, then back).
After each act its text is whole (ours or its English, never a mix); out of combat, ours on means ours shown, another
language chosen means inert; its saved language is only ever a code it knows and never our value. Then off and on 100
times: our row once in its list, never twice. No Lua error of UADD's may reach the game.
chaos_mods._eui runs it first; a problem raises, so chaos.py shows it as "chaos: UADD_EllesmereUI ran" FAIL.
"""
import chaos_cases as K
from chaos_steps import SEED
from loader import txt

LUA = r"""
local M = HARNESS.eul
local function NS() return HARNESS.ns.UADD_EllesmereUI end
local real
function M.cthrow(on)
    local L = NS().Lang
    if on and not real then real = L.Check; L.Check = function() error("chaos: Lang.Check throws") end
    elseif not on and real then L.Check, real = real, nil end
end
function M.setup(code) EllesmereUIDB.displayLocale = code end
function M.rebuild() EllesmereUILangStandIn.BuildPage() HARNESS.step(0.05) end
"""

ACTS = ["pick uk", "pick de", "pick en", "pick auto", "pick uk", "setup de", "setup en", "rebuild", "close", "open",
        "off", "on", "combat", "peace", "throw", "unthrow"]
KNOWN = {"nil", "enUS", "deDE"}
OURS = "uadd-ukUA"


def game():
    """For chaos_mods._eui: the row shaken first (a problem raises), then the game with the made-up Ukrainian shown."""
    import flow_eui as F
    if not F.module_there():
        return None
    bad = shake()
    if bad:
        raise AssertionError(f"language row shake ({len(bad)}): " + "; ".join(bad))
    return F.shown()


def shake(seed=SEED):
    """[problem] of the language row under random picks and states (empty: all fine)."""
    import flow_eui_lang as G
    c, M = G._game()
    c.lua.execute(LUA)
    EN, UK = "Plonk speed", "Швидкість плонку"
    rnd, bad = K.seeded(seed, "eui lang"), []
    fight = False
    for i in range(200):
        a = rnd.choice(ACTS)
        if a.startswith("pick "):
            M.pick({"uk": OURS, "de": "deDE", "en": "enUS", "auto": "auto"}[a[5:]])
        elif a.startswith("setup "):
            M.setup({"de": "deDE", "en": "enUS"}[a[6:]])
            M.rebuild()
        elif a == "rebuild":
            M.rebuild()
        elif a in ("close", "open"):
            M.closed(a == "close")
        elif a in ("off", "on"):
            M.uadd("eui " + a)
        elif a in ("combat", "peace") and fight != (a == "combat"):
            fight = a == "combat"
            M.combat(fight)
        elif a in ("throw", "unthrow"):
            M.cthrow(a == "throw")
        c.H.pump(1)
        w, choice, on, disp = txt(M.word()), txt(M.choice()), M.on(), txt(M.disp())
        if w not in (UK, EN):
            bad.append(f"{i} {a}: a mix {w!r}")
        elif disp not in KNOWN or OURS in txt(M.writes()):
            bad.append(f"{i} {a}: its saved language {disp!r}, writes {txt(M.writes())}")
        elif not fight and on and w != UK:
            bad.append(f"{i} {a}: ours on, shown {w!r}")
        elif not fight and choice == "other" and on:
            bad.append(f"{i} {a}: another language chosen, still on")
        if len(bad) >= 4:
            break
    M.cthrow(False)
    M.closed(False)
    if fight:
        M.combat(False)
    M.uadd("eui on")
    M.rebuild()
    M.pick(OURS)
    for n in range(100):
        M.uadd("eui off")
        M.uadd("eui on")
        M.rebuild()
        if M.nvalues() != 13 or M.nitems() != 13:
            bad.append(f"off/on {n}: {M.nvalues()} values, {M.nitems()} rows")
            break
    c.H.pump(5)
    if M.on() and txt(M.word()) != UK:
        bad.append(f"after 100 off/on: shown {txt(M.word())!r}")
    errs = [f"{w}: {m[:120]}" for w, m, tb in c.errors() if "UADD" in (w + m + tb)]
    return bad[:4] + [f"Lua error reached the game: {e}" for e in errs[:2]]
