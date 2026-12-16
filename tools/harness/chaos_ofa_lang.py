"""The chaos shake of UADD_OneForAll's «Українська» in OneForAll's own language list (docs/LESSONS2.md lesson 21;
UADD_OneForAll/Language.lua, lesson 101), on the list stand-in of flow_ofa_lang.py.

`shake()`: 200 random acts (seed from CHAOS_SEED): a pick in the list (ours, German, its English), another of its lists
on the same frame, /uadd oneforall off and on, the hold key, combat in and out, our part throwing, and a /reload.
After each act its window's texts are whole (all ours or all its English, never a mix); out of combat and not held,
ours on means ours shown; another language chosen means no Cyrillic and the module inert; OneForAll's saved
language is only ever one it knows, written by its own code. Then off and on 100 times: one row of ours in its list.
No Lua error of UADD's may reach the game. chaos_mods3._ofa runs it first; a problem raises.
"""
import chaos_cases as K
from chaos_steps import SEED
from loader import txt

LUA = r"""
local M = HARNESS.ofl
local real
function M.cthrow(on)
    local L = HARNESS.ns.UADD_OneForAll.Lang
    if on and not real then real = L.Label; L.Label = function() error("chaos: Lang.Label throws") end
    elseif not on and real then L.Label, real = real, nil end
end
function M.texts() local S = OneForAllStandIn return S.title:GetText() or "", S.T.title end
function M.ours() return #({ HARNESS.ns.UADD_OneForAll.Lang.Entry() }) end
"""

ACTS = ["pick uk", "pick deDE", "pick enUS", "pick uk", "other list", "off", "on", "hold", "release",
        "combat", "peace", "throw", "unthrow", "reload"]
KNOWN = {"nil", "enUS", "deDE"}


def _cyr(s):
    return any(0x400 <= ord(ch) <= 0x4FF for ch in s)


def shake(seed=SEED):
    """[problem] of the language list under random picks and states (empty: all fine)."""
    import flow_ofa_lang as G
    c, M = G.game()
    c.lua.execute(LUA)
    uk = txt(M.texts()[0])                  # a first install: ours on its title
    rnd, bad = K.seeded(seed, "ofa lang"), []
    held = fight = False
    for i in range(200):
        a = rnd.choice(ACTS)
        if a.startswith("pick "):
            M.pick(a[5:])
        elif a == "other list":
            M.otherList()
            M.close()
        elif a in ("off", "on"):
            M.uadd("oneforall " + a)
        elif a in ("hold", "release") and held != (a == "hold"):
            held = a == "hold"
            c.H.ofa.key(held)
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
        if lang not in KNOWN:
            bad.append(f"{i} {a}: OneForAll saved {lang!r}")
        elif shown not in (uk, en):
            bad.append(f"{i} {a}: a mix {shown}")
        elif not fight and not held and on and not _cyr(shown):
            bad.append(f"{i} {a}: ours on, shown {shown}")
        elif not fight and choice == "other" and (on or M.cyr() > 0):
            bad.append(f"{i} {a}: another language chosen, on {on}, Cyrillic {M.cyr()}")
        if len(bad) >= 4:
            break
    M.cthrow(False)
    if held:
        c.H.ofa.key(False)
    if fight:
        M.combat(False)
    M.uadd("oneforall on")
    for n in range(100):
        M.uadd("oneforall off")
        M.uadd("oneforall on")
    M.open()
    if not M.entry():
        bad.append("after 100 off/on: no row of ours in its list")
    M.close()
    errs = [f"{w}: {m[:120]}" for w, m, tb in c.errors() if "UADD" in (w + m + tb)]
    return bad[:4] + [f"Lua error reached the game: {e}" for e in errs[:2]]
