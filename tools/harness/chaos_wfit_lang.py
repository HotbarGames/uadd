"""The chaos shake of UADD_WoWFitness's «Українська» in WoW Fitness's own language list (docs/LESSONS2.md lesson 21;
UADD_WoWFitness/Language.lua, lesson 101), on the dropdown stand-in of flow_wfit_lang.py.

`shake()`: 200 random acts (seed from CHAOS_SEED): a pick in the list (ours, German, its English, its game-language
row), another of its dropdowns, /uadd wfit off and on, the hold key, combat in and out, our part throwing, and a
/reload. After each act its window's title is whole (all ours or all its English, never a mix); out of combat and not
held, ours on means ours shown; another language chosen means no Cyrillic and the module inert; at most one row
ticked; WoW Fitness's saved language is only ever one it knows, written by its own code. Then off and on 100 times:
one row of ours in its list. No Lua error of UADD's may reach the game. chaos_wfit._wfit runs it first; a problem
raises.
"""
import chaos_cases as K
from chaos_steps import SEED
from loader import txt

LUA = r"""
local M = HARNESS.wfl
local real
function M.cthrow(on)
    local U = UADD
    if on and not real then real = U.MenuRow; U.MenuRow = function() error("chaos: MenuRow throws") end
    elseif not on and real then U.MenuRow, real = real, nil end
end
function M.texts() local S = WoWFitnessStandIn return S.title:GetText() or "", S.T.title end
"""

ACTS = ["pick uadd", "pick deDE", "pick enUS", "pick auto", "pick uadd", "other dd", "off", "on", "hold", "release",
        "combat", "peace", "throw", "unthrow", "reload"]
KNOWN = {"nil", "enUS", "deDE", "auto"}


def _cyr(s):
    return any(0x400 <= ord(ch) <= 0x4FF for ch in s)


def shake(seed=SEED):
    """[problem] of the language list under random picks and states (empty: all fine)."""
    import flow_wfit_lang as G
    c, M = G.game()
    c.lua.execute(LUA)
    # Ours on its title, from the module's own words, not read off the screen: with a hook refused part-way
    # (chaos_more.install_partway builds every game of this recipe so) the first title may still be its English.
    en0 = M.texts()[1]
    uk = txt(c.H.ns.UADD_WoWFitness.Words.Translate(en0) or M.texts()[0])
    rnd, bad = K.seeded(seed, "wfit lang"), []
    held = fight = False
    for i in range(200):
        a = rnd.choice(ACTS)
        if a.startswith("pick "):
            M.pick(a[5:])
        elif a == "other dd":
            M.otherDD()
        elif a in ("off", "on"):
            M.uadd("wfit " + a)
        elif a in ("hold", "release") and held != (a == "hold"):
            held = a == "hold"
            c.H.wfit.key(held)
        elif a in ("combat", "peace") and fight != (a == "combat"):
            fight = a == "combat"
            M.combat(fight)
        elif a in ("throw", "unthrow"):
            M.cthrow(a == "throw")
        elif a == "reload" and not fight and not held:
            saved = c.dump_saved()
            c, M = G.game(saved=saved)
            c.lua.execute(LUA)
        c.H.pump(1)
        shown, en = (txt(x) for x in M.texts())
        on, choice, lang = M.on(), txt(M.choice()), txt(M.saved())
        _, _, _, ticked = M.ticks(None)
        if lang not in KNOWN:
            bad.append(f"{i} {a}: WoW Fitness saved {lang!r}")
        elif shown not in (uk, en):
            bad.append(f"{i} {a}: a mix {shown}")
        elif ticked > 1:
            bad.append(f"{i} {a}: {ticked} rows ticked")
        elif not fight and not held and on and not _cyr(shown):
            bad.append(f"{i} {a}: ours on, shown {shown}")
        elif not fight and choice == "other" and (on or M.cyr() > 0):
            bad.append(f"{i} {a}: another language chosen, on {on}, Cyrillic {M.cyr()}")
        if len(bad) >= 4:
            break
    M.cthrow(False)
    if held:
        c.H.wfit.key(False)
    if fight:
        M.combat(False)
    M.uadd("wfit on")
    for _ in range(100):
        M.uadd("wfit off")
        M.uadd("wfit on")
    n, _, _, _ = M.ticks(None)
    if n != G.ROWS + 1:
        bad.append(f"after 100 off/on: {n} rows in its list")
    errs = [f"{w}: {m[:120]}" for w, m, tb in c.errors() if "UADD" in (w + m + tb)]
    return bad[:4] + [f"Lua error reached the game: {e}" for e in errs[:2]]
