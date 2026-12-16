"""The chaos shake of UADD_WhatTheWhisper's «Українська» in WhatTheWhisper's own language list (docs/LESSONS2.md
lesson 21; UADD_WhatTheWhisper/Language.lua, lesson 101), on the stand-in of flow_wtw_lang.py.

`shake()`: 200 random acts (seed from CHAOS_SEED): a pick in the list (ours, German, its English, "auto"),
/uadd wtw off and on, the hold key, combat in and out, and our row's code throwing. After each act its words are
whole: none of ours when the module stands aside, ours when it is on (out of combat, not held); WhatTheWhisper's
saved language is only ever one it knows, never ours. Then off and on 100 times: our row once in the list, never
twice. No Lua error of UADD's may reach the game. chaos_mods2._wtw runs it first; a problem raises, so chaos.py
shows it as "chaos: UADD_WhatTheWhisper ran" FAIL.
"""
import chaos_cases as K
from chaos_steps import SEED
from loader import txt

LUA = r"""
local M = HARNESS.wtwl
local function NS() return HARNESS.ns.UADD_WhatTheWhisper end
local real
function M.cthrow(on)
    local L = NS().Lang
    if on and not real then real = L.AddRow; L.AddRow = function() error("chaos: Lang.AddRow throws") end
    elseif not on and real then L.AddRow, real = real, nil end
end
"""

ACTS = ["pick ukUA", "pick deDE", "pick enUS", "pick ukUA", "pick auto", "off", "on", "hold", "release",
        "combat", "peace", "throw", "unthrow"]


def shake(seed=SEED):
    """[problem] of the language list under random picks and states (empty: all fine)."""
    import flow_wtw as F
    import flow_wtw_lang as G
    if not (F.installed() and F.module_there()):
        return []
    c, W, M = G.game()
    c.lua.execute(LUA)
    known = {"auto"} | {txt(e.code) for e in c.lua.eval("WhatTheWhisper.LOCALES").values()}
    n_own = len(known)
    rnd, bad = K.seeded(seed, "wtw lang"), []
    held = fight = thrown = False
    for i in range(200):
        a = rnd.choice(ACTS)
        if a.startswith("pick "):
            M.pick(a[5:])
        elif a in ("off", "on"):
            W.uadd("wtw " + a)
        elif a in ("hold", "release") and held != (a == "hold"):
            held = a == "hold"
            W.key(held)
        elif a in ("combat", "peace") and fight != (a == "combat"):
            fight = a == "combat"
            W.combat(fight)
        elif a in ("throw", "unthrow"):
            thrown = a == "throw"
            M.cthrow(thrown)
        c.H.pump(1)
        cyr = int(W.cyrL()[0])
        words, saved, choice = M.words(), txt(M.saved()), txt(M.choice())
        if saved not in known:
            bad.append(f"{i} {a}: WhatTheWhisper saved {saved!r}")
        elif not words and cyr > 0:
            bad.append(f"{i} {a}: aside, yet {cyr} of ours")
        elif not fight and not held and words and cyr == 0:
            bad.append(f"{i} {a}: ours on, none shown")
        elif not fight and choice == "other" and words:
            bad.append(f"{i} {a}: another language chosen, ours still on")
        elif not thrown:
            n = G.row(M)["n"]
            if n not in (n_own, n_own + 1):
                bad.append(f"{i} {a}: {n} rows, its own {n_own}")
        if len(bad) >= 4:
            break
    M.cthrow(False)
    if held:
        W.key(False)
    if fight:
        W.combat(False)
    W.uadd("wtw on")
    M.pick("ukUA")
    for n in range(100):
        W.uadd("wtw off")
        W.uadd("wtw on")
        if G.row(M)["n"] != n_own + 1:
            bad.append(f"off/on {n}: {G.row(M)['n']} rows, its own {n_own}")
            break
    c.H.pump(5)
    if not M.words() or int(W.cyrL()[0]) == 0:
        bad.append(f"after 100 off/on: words {M.words()}, Cyrillic {W.cyrL()[0]}")
    errs = [f"{w}: {m[:120]}" for w, m, tb in c.errors() if "UADD" in (w + m + tb)]
    return bad[:4] + [f"Lua error reached the game: {e}" for e in errs[:2]]


if __name__ == "__main__":
    out = shake()
    print("\n".join(out) or "ok")
