"""The chaos shake of UADD_Mastercraft's «Українська» in Mastercraft's own language list (docs/LESSONS2.md lesson 21;
UADD_Mastercraft/Language.lua, lesson 101), on the list stand-in of flow_mc_lang.py.

`shake()`: 200 random acts (seed from CHAOS_SEED): a pick in the list (ours, German, its English), its language
set outside the list (its command), /uadd mastercraft off and on, the hold key, combat in and out, and our part
throwing (to 5 errors: off for errors, then back). After each act its three strings are whole: all ours, all its
English or all German, never a mix; out of combat and not held, ours on means ours shown, another language chosen
means no Cyrillic and the module inert; Mastercraft's saved language is only ever one it knows. Then off and on 100
times: our row once in the list, never twice, and ours back after. No Lua error of UADD's may reach the game.
chaos_mods._mc runs it first; a problem raises, so chaos.py shows it as "chaos: UADD_Mastercraft ran" FAIL.
"""
import chaos_cases as K
from chaos_steps import SEED
from loader import txt

LUA = r"""
local M = HARNESS.mcl
local function NS() return HARNESS.ns.UADD_Mastercraft end
local real
function M.cthrow(on)
    local L = NS().Lang
    if on and not real then real = L.Check; L.Check = function() error("chaos: Lang.Check throws") end
    elseif not on and real then L.Check, real = real, nil end
end
"""

ACTS = ["pick uk", "pick de", "pick en", "pick uk", "set de", "set en", "off", "on", "hold", "release",
        "combat", "peace", "throw", "unthrow"]
KNOWN = {"nil", "en", "de"}


def shake(seed=SEED):
    """[problem] of the language list under random picks and states (empty: all fine)."""
    import flow_mastercraft as F
    import flow_mc_lang as G
    src = F.rows()
    p = F.picks(src, *F.shipped()) if src else None
    if not p:
        return []
    en = [p["label"], p["tip"], p["tip2"]]
    c, M = G._game(en)
    c.lua.execute(LUA)
    uk = [F._want(c.H.mc, e) for e in en]
    de = ["[de] " + e for e in en]
    rnd, bad = K.seeded(seed, "mc lang"), []
    held = fight = False

    def shown():
        return [txt(M.shown(i)) for i in range(1, 4)]
    for i in range(200):
        a = rnd.choice(ACTS)
        if a.startswith("pick "):
            M.pick(a[5:])
        elif a.startswith("set "):
            M.setLanguage(a[4:])
        elif a in ("off", "on"):
            M.uadd("mastercraft " + a)
        elif a in ("hold", "release") and held != (a == "hold"):
            held = a == "hold"
            c.H.mc.key(held)
        elif a in ("combat", "peace") and fight != (a == "combat"):
            fight = a == "combat"
            M.combat(fight)
        elif a in ("throw", "unthrow"):
            M.cthrow(a == "throw")
        c.H.pump(1)
        s, choice, on, lang = shown(), txt(M.choice()), M.on(), txt(M.lang())
        if s not in (uk, en, de):
            bad.append(f"{i} {a}: a mix {s}")
        elif lang not in KNOWN:
            bad.append(f"{i} {a}: Mastercraft saved {lang!r}")
        elif not fight and not held and on and s != uk:
            bad.append(f"{i} {a}: ours on, shown {s}")
        elif not fight and choice == "other" and (on or M.cyr() > 0):
            bad.append(f"{i} {a}: another language chosen, on {on}, Cyrillic {M.cyr()}")
        if len(bad) >= 4:
            break
    M.cthrow(False)
    if held:
        c.H.mc.key(False)
    if fight:
        M.combat(False)
    M.uadd("mastercraft on")
    M.pick("uk")
    for n in range(100):
        M.uadd("mastercraft off")
        M.uadd("mastercraft on")
        if M.extra() != 1:
            bad.append(f"off/on {n}: {M.extra()} rows of ours")
            break
    c.H.pump(5)
    if M.on() and shown() != uk:
        bad.append(f"after 100 off/on: shown {shown()}")
    errs = [f"{w}: {m[:120]}" for w, m, tb in c.errors() if "UADD" in (w + m + tb)]
    return bad[:4] + [f"Lua error reached the game: {e}" for e in errs[:2]]
