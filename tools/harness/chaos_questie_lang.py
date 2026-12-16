"""The chaos shake of UADD_Questie's «Українська» in Questie's own language list (docs/LESSONS2.md lesson 21;
UADD_Questie/Language.lua, lesson 101), on the real Questie of flow_questie_lang.py.

`shake()`: two games (a first install, and one that starts with German picked: the module aside), 150 random acts
each (seed from CHAOS_SEED): a pick in its list (ours, German, its English, "Automatic"; its reload popup answered
yes or no), /uadd questie off and on, combat in and out, no Cyrillic font, our row's name code throwing. After each
act: its saved language is only ever one it knows (never ours); our row never shows Cyrillic in a font without it
(boxes); Questie never speaks ours while our module is not on (no Ukrainian without our fonts); our choice is nil,
"uk" or "other". No Lua error of UADD's may reach the game. UADD_Questie has no chaos.py recipe (chaos_mods.SKIPPED:
it needs the real Questie), so flow_questie_lang.run calls this shake ("ql chaos").
"""
import chaos_cases as K
from chaos_steps import SEED
from loader import txt

LUA = r"""
local M = HARNESS.qlang
local real
function M.cthrow(on)
    local G = HARNESS.ns.UADD_Questie.Lang
    if on and not real then real = G.Name; G.Name = function() error("chaos: Lang.Name throws") end
    elseif not on and real then G.Name, real = real, nil end
end
local font
function M.cfont(on)
    if on and not font then font = UADD.CyrFontPath; UADD.CyrFontPath = function() return nil end
    elseif not on and font then UADD.CyrFontPath, font = font, nil end
end
"""

ACTS = ["pick ukUA", "pick deDE", "pick enUS", "pick auto", "pick ukUA", "no deDE", "no ukUA", "off", "on",
        "combat", "peace", "throw", "unthrow", "nofont", "font"]
UK = "Українська"


def _one(G, saved, seed, name):
    c, M = G.game(saved)
    c.lua.execute(LUA)
    rnd, bad = K.seeded(seed, "questie lang " + name), []
    fight = False
    for i in range(100):
        a = rnd.choice(ACTS)
        if a.startswith("pick ") and txt(M.pick(a[5:])) == "accepted":
            # its popup's yes reloads the game: the /reload played here (its saved data and ours kept)
            errs = [f"{w}: {m[:120]}" for w, m, tb in c.errors() if "UADD" in (w + m + tb)]
            bad += [f"{name}: Lua error reached the game: {e}" for e in errs[:2]]
            c, M = G.game(c.dump_saved())
            c.lua.execute(LUA)
            fight = False
        elif a.startswith("no "):
            M.pick(a[3:], False)
        elif a in ("off", "on"):
            c.slash("questie " + a)
        elif a in ("combat", "peace") and fight != (a == "combat"):
            fight = a == "combat"
            M.combat(fight)
        elif a in ("throw", "unthrow"):
            M.cthrow(a == "throw")
        elif a in ("nofont", "font"):
            M.cfont(a == "nofont")
        c.H.pump(1)
        saved_lang, diff = txt(M.saved()).split("|")
        r = G.row(M)
        state, locale, choice = txt(M.state()), txt(M.locale()), txt(M.choice())
        if saved_lang == "ukUA" and diff == "true":     # "Automatic" (diff false) keeps what it resolved to, unused
            bad.append(f"{name} {i} {a}: Questie saved ours as its pick")
        elif r["label"] not in ("", "Ukrainian", UK):
            bad.append(f"{name} {i} {a}: our row reads {r['label']!r}")
        elif r["label"] == UK and not r["cyr"]:
            bad.append(f"{name} {i} {a}: our row in Cyrillic without our font (boxes)")
        elif locale == "ukUA" and state != "on":
            bad.append(f"{name} {i} {a}: Questie speaks ours while the module is {state}")
        elif choice not in ("nil", "uk", "other"):
            bad.append(f"{name} {i} {a}: choice {choice!r}")
        if len(bad) >= 4:
            break
    if fight:
        M.combat(False)
    M.cthrow(False)
    M.cfont(False)
    errs = [f"{w}: {m[:120]}" for w, m, tb in c.errors() if "UADD" in (w + m + tb)]
    return bad + [f"{name}: Lua error reached the game: {e}" for e in errs[:2]], c


def shake(seed=SEED):
    """[problem] of the language list under random picks and states (empty: all fine)."""
    import flow_questie_lang as G
    bad, c = _one(G, None, seed, "first install")
    c, M = G.game()
    M.pick("deDE")
    more, _ = _one(G, c.dump_saved(), seed, "German")
    return (bad + more)[:6]


if __name__ == "__main__":
    out = shake()
    print("\n".join(out) or "ok")
