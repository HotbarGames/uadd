"""UADD_Mastercraft: the recipe lines Mastercraft 2.3.3 builds in code (`/uadd missed`, 2026-12-02), on the stand-in:
"<recipe> |cff8a93a6(<profession>[ <skill>])|r" (Tooltip.lua's unknown recipes and Teaches row), and in Codex >
Materials with "  |cff5c6373<where>|r" after it. Glue.lua Recipe: the recipe through UALL Forever's item and spell
routes, the profession the glossary's word, the skill kept, the where a text of ours; all or none (lesson 6 again).
The real "where" text is read from the pinned addon by key (never kept here); the game names are made up.
Alone: python3 tools/harness/flow_mc_recipe.py [--prove]; --prove also runs MUTANTS, each must fail its step.
"""
import gc
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import session  # noqa: E402
from flow_mc_glue import _game  # noqa: E402
import hashtext  # noqa: E402
from loader import lua_str, read_text, txt  # noqa: E402

SOLD = "15:d2c5d02f"                       # the vendor and its zone (Tabs/ProfExtra.lua CodexUnknownWhere)
# the learn source (MiniGuide.lua): learn from, learn the recipe, the recipe item, learn it first
KEYS = {"from": "14:a3f8b21d", "learn": "20:1c82e162", "item": "15:4809687e", "first": "18:645a7b0e"}
GREY, WHERE = " |cff8a93a6(", "  |cff5c6373"
RECIPE, RECIPE_UK = "Wobbly Gizmo Blade", "Хиткий клинок-штуковина"
LATIN = "Mixed Gizmo Blade"                # a route's answer with Latin left in it (lesson 68 again)
PLAYER, PLAYER_UK = "Zorbik", "Зорбік"     # a player named as a game name (lesson 13)
NPC, NPC_UK, ZONE, ZONE_UK = "Quaxxa Snapjaw", "Кваксса Клацощелепа", "Blorpwood Reach", "Блорпвудський Плес"
PROF, PROF_UK = "Blacksmithing", "Ковальство"

CALL = "NetTip(s) or Recipe(s) or Owner(s)"
# name: (file in UADD_Mastercraft, the fix's text, what replaces it, the step that must fail)
MUTANTS = {
    "recipe": ("Glue.lua", CALL, "NetTip(s) or Owner(s)", "recipe and profession with its skill"),
    "recipelatin": ("Glue.lua", "if not rn or HasLatin(rn) then return nil end", "if not rn then return nil end",
                    "Latin left in the recipe"),
    "recipeplayer": ("Glue.lua", "if not skill and (not name:find(\" \", 1, true) or name:find(\", \", 1, true)) "
                     "then return nil end", "", "a player's name"),
    "recipewhere": ("Glue.lua", "if not t or HasLatin(t) then return nil end",
                    "if not t then t = rest:sub(#WHERE + 1, -3) end", "an unknown where"),
    "step": ("Glue.lua", "\n            or Step(s)", "", "numbered step"),
    "stepname": ("Glue.lua", " or One(rest, NAMES)", "", "a bare name after the number"),
}


def steps(check, F, src, cut=None):
    en = {hashtext.key(e): e for e, _ in src}
    miss = [k for k in [SOLD] + list(KEYS.values()) if k not in en]
    check("recipe: each text read from the pinned Mastercraft by its key", not miss, miss)
    if miss:
        return False
    c, C, _ = _game(F, cut)
    C.names(lua_str(RECIPE), lua_str(RECIPE_UK), "Item")
    C.names(lua_str(LATIN), lua_str("Змішаний Gizmo Blade"), "Spell")
    C.names(lua_str(PLAYER), lua_str(PLAYER_UK))
    C.names(lua_str(NPC), lua_str(NPC_UK))
    C.names(lua_str(ZONE), lua_str(ZONE_UK))
    latin = lambda s: re.search(r"[A-Za-z]", re.sub(r"\|c[0-9a-fA-F]{8}|\|r", "", s)) is not None
    n = [0]

    def put(text):
        n[0] += 1
        C.text(lua_str(f"recipe{n[0]}"))
        return txt(C.set(lua_str(f"recipe{n[0]}"), lua_str(text)))

    def tip(text):
        return txt(C.tip(lua_str(text))) or text      # "" = the module left the line as it is

    line = "    " + RECIPE + GREY + PROF + " 100)|r"
    want = "    " + RECIPE_UK + GREY + PROF_UK + " 100)|r"
    got = (put(line), tip(line))
    check("recipe and profession with its skill: both ours, on a screen string and on the tooltip",
          got == (want, want), got)
    line = RECIPE + GREY + "First Aid)|r"
    got = tip(line)
    check("recipe and profession, no skill (the Teaches row): both ours", got == RECIPE_UK + GREY + "Перша допомога)|r",
          got)
    for odd in ("    Wobbly Unknown Thing" + GREY + PROF + " 100)|r", "    " + RECIPE + GREY + "Basket Weaving 100)|r"):
        got = (put(odd), tip(odd))
        check("recipe: an unknown recipe or profession keeps the whole line English", got == (odd, odd), (odd, got))
    odd = "    " + LATIN + GREY + PROF + " 100)|r"
    got = (put(odd), tip(odd))
    check("recipe: Latin left in the recipe's answer keeps the whole line English", got == (odd, odd), got)
    odd = PLAYER + GREY + PROF + ")|r"
    got = (put(odd), tip(odd))
    check("recipe: a player's name before a profession stays as typed (whole line English)", got == (odd, odd), got)

    # Codex > Materials: the where after it, a text of ours with a vendor and its zone
    sold = en[SOLD] % (NPC, ZONE)
    sold_uk = txt(C.fill(lua_str(SOLD), lua_str(NPC_UK), lua_str(ZONE_UK)))
    check("recipe: our data has the vendor template", sold_uk != "", SOLD)
    line = "  " + RECIPE + GREY + PROF + " 125)|r" + WHERE + sold + "|r"
    want = "  " + RECIPE_UK + GREY + PROF_UK + " 125)|r" + WHERE + sold_uk + "|r"
    got = put(line)
    check("recipe in Codex with its where: all ours", got == want and not latin(got), got)
    odd = "  " + RECIPE + GREY + PROF + " 125)|r" + WHERE + en[SOLD] % ("Unknown Vendorman", ZONE) + "|r"
    got = put(odd)
    check("recipe in Codex: an unknown where keeps the whole line English", got == odd, got)

    # the learn-source lines (mc_rules OVERRIDE T): a text of ours with an item inside, or a bare NPC
    item, item_uk = "Pattern: " + RECIPE, "Викрійка: " + RECIPE_UK
    C.names(lua_str(item), lua_str(item_uk), "Item")
    inner = en[KEYS["item"]] % item
    inner_uk = txt(C.fill(lua_str(KEYS["item"]), lua_str(item_uk)))
    for k in ("from", "learn"):
        want = txt(C.fill(lua_str(KEYS[k]), lua_str(inner_uk)))
        got = put(en[KEYS[k]] % inner)
        check("learn source: our text with an item inside, all ours", want != "" and inner_uk != "" and got == want,
              (k, got))
    want = txt(C.fill(lua_str(KEYS["first"]), lua_str(NPC_UK)))
    got = put(en[KEYS["first"]] % NPC)
    check("learn source: a bare NPC through its route", want != "" and got == want, got)
    want = txt(C.fill(lua_str(KEYS["learn"]), lua_str(inner_uk)))
    got = put("1. " + en[KEYS["learn"]] % inner)
    check("learn source: the mini guide's numbered step (\"1. \" before it)", got == "1. " + want, got)
    odd = "1. " + NPC
    check("numbered step: a bare name after the number stays as it is (lesson 13)", put(odd) == odd, put(odd))
    for odd in ("1. " * 90 + en[KEYS["first"]] % NPC, (RECIPE + GREY + PROF + " 1)|r" + WHERE) * 12 + "|r",
                GREY + PROF + ")|r", RECIPE + GREY + ")|r" + WHERE + "|r"):
        got = put(odd)
        check("recipe and step: odd and nested lines stay English, no deep calls", got == odd, got[:80])
    odd = en[KEYS["learn"]] % (en[KEYS["item"]] % "Pattern: Unknown Thing")
    check("learn source: an unknown item keeps the whole line English", put(odd) == odd, put(odd))
    errs = c.errors()
    check("recipe steps: no Lua errors", not errs, "; ".join(f"{w}: {m[:160]}" for w, m, _ in errs[:3]))
    was = bool(c.H.mccut.wasCut) if cut else True
    del c, C
    gc.collect()
    return was


def run(check, F, src):
    steps(check, F, src)
    gc.collect()


def mutants(check, F, src):
    for name, (f, old, new, step) in MUTANTS.items():
        k = read_text(os.path.join(session.REPO, F.MODULE, f)).count(old)
        if k != 1:
            check(f"mutant recipe-{name}: its fix is in {f} once", False, f"found {k} times")
            continue
        got = []
        was = steps(lambda what, ok, detail="": got.append((what, ok)), F, src, (f, old, new))
        bad = [w for w, ok in got if not ok]
        check(f"mutant recipe-{name}: {f} fix cut, '{step}' fails", was and any(step in w for w in bad),
              f"cut={was}; failed: {bad}")


if __name__ == "__main__":       # alone: python3 tools/harness/flow_mc_recipe.py [--prove]
    import flow_mastercraft as F
    out = []

    def check(name, ok, detail=""):
        out.append((name, bool(ok), str(detail)))
    rows = F.rows()
    if not rows:
        print("skipped: Mastercraft is not installed")
        sys.exit(1)
    run(check, F, rows)
    if "--prove" in sys.argv:
        mutants(check, F, rows)
    for name, ok, detail in out:
        print(("ok    " if ok else "FAIL  ") + "mc: " + name + (f"  [{detail}]" if detail else ""))
    print(f"{sum(ok for _, ok, _ in out)}/{len(out)} passed")
    sys.exit(0 if all(ok for _, ok, _ in out) else 1)
