"""The chaos shake of UADD_ForeverXPBar's «Українська» in ForeverXP Bar's own language menu (docs/LESSONS2.md
lesson 21; UADD_ForeverXPBar/Language.lua, lesson 101), on the menu stand-in of flow_fxpb_lang.py.

`shake()`: 200 random acts (seed from CHAOS_SEED): a pick in the menu (ours, French, its English, "auto"),
/uadd fxpb off and on, combat in and out, and our paint code throwing. After each act, out of combat: its label
is whole (ours when on, its English when aside), one gold frame at most, our flag on its button only while ours;
its saved language is only ever one of its own. Then off and on 100 times: one row of ours, the menu one row
taller, never more. No Lua error of UADD's may reach the game. chaos_mods._fxpb runs it first; a problem raises.
"""
import chaos_cases as K
from chaos_steps import SEED
from loader import txt

LUA = r"""
local M = HARNESS.fxl
local function NS() return HARNESS.ns.UADD_ForeverXPBar end
local real
function M.cthrow(on)
    local L = NS().Lang
    if on and not real then real = L.Paint; L.Paint = function() error("chaos: Lang.Paint throws") end
    elseif not on and real then L.Paint, real = real, nil end
end
"""

ACTS = ["pick uk", "pick fr", "pick en", "pick uk", "pick auto", "off", "on", "combat", "peace", "throw", "unthrow"]
CODES = {"auto", "en", "fr", "es", "ko"}


def shake(seed=SEED):
    """[problem] of the language menu under random picks and states (empty: all fine)."""
    import flow_fxpb_lang as G
    texts = G._texts()
    if not texts:
        return []
    c, M = G.game(texts)
    c.lua.execute(LUA)
    M.open()
    en, ua = txt(M.en or ""), txt(M.ua or "")
    if not en:
        return []
    rnd, bad = K.seeded(seed, "fxpb lang"), []
    fight = False
    for i in range(200):
        a = rnd.choice(ACTS)
        if a.startswith("pick "):
            M.pick(a[5:])
        elif a in ("off", "on"):
            M.uadd("fxpb " + a)
        elif a in ("combat", "peace") and fight != (a == "combat"):
            fight = a == "combat"
            M.combat(fight)
        elif a in ("throw", "unthrow"):
            M.cthrow(a == "throw")
        c.H.pump(1)
        shown, lang, ticks = txt(M.shown()), txt(M.lang()), txt(M.ticks())
        if shown not in (en, ua):
            bad.append(f"{i} {a}: a mix {shown!r}")
        elif lang not in CODES:
            bad.append(f"{i} {a}: ForeverXP Bar saved {lang!r}")
        elif len([t for t in ticks.split(",") if t]) > 1:
            bad.append(f"{i} {a}: gold frames on {ticks}")
        elif not fight and M.on() != (shown == ua):
            bad.append(f"{i} {a}: on {M.on()}, shown {shown!r}")
        elif not fight and txt(M.choice()) == "other" and M.on():
            bad.append(f"{i} {a}: another language chosen, ours still on")
        if len(bad) >= 4:
            break
    M.cthrow(False)
    if fight:
        M.combat(False)
    M.uadd("fxpb on")
    M.pick("uk")
    rows, height = M.rows(), M.height()
    for n in range(100):
        M.uadd("fxpb off")
        M.uadd("fxpb on")
        if M.rows() != rows or M.height() != height:
            bad.append(f"off/on {n}: {M.rows()} rows, height {M.height()} (was {rows}, {height})")
            break
    M.open()
    if not M.on() or txt(M.shown()) != ua or txt(M.ticks()) != "uk":
        bad.append(f"after 100 off/on: on {M.on()}, shown {txt(M.shown())!r}, ticks {txt(M.ticks())}")
    errs = [f"{w}: {m[:120]}" for w, m, tb in c.errors() if "UADD" in (w + m + tb)]
    return bad[:4] + [f"Lua error reached the game: {e}" for e in errs[:2]]


if __name__ == "__main__":
    out = shake()
    print("\n".join(out) or "ok")
