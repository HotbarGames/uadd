"""UADD_Mastercraft: lines Mastercraft 2.3.2 glues in code (`/uadd missed`, 2026-12-02), on the stand-in. The real
texts are read from the pinned addon by key (never kept here); our Ukrainian for them is set by key for these
checks only (whatever the data has today); the game names are made up. docs/LESSONS8.md, lesson 6 again.

  * Its guide modes on one tooltip line, "<mode> / <mode>" (Tabs/Professions.lua): Glue.lua Slash, each part alone;
    on a screen string and on the tooltip; one part with no Ukrainian keeps the whole line English.
  * A guide tip, three spaces, then this session's pace in grey (Tabs/Professions.lua): Glue.lua Gap, both or none.
  * A trainer's line "<teacher> - <zone>" (TrainerData.lua, mc_rules IN_CODE): both names through their routes,
    ours only when our data has the template; an unknown teacher or a faction tag keeps the whole text English.
Alone: python3 tools/harness/flow_mc_glue.py [--prove]; --prove also runs MUTANTS, each must fail its step.
"""
import gc
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import hashtext  # noqa: E402
import session  # noqa: E402
from loader import Client, lua_str, read_text, txt  # noqa: E402

KEYS = {"std": "8:e0b24476", "adapt": "24:8cca295a", "tip": "129:f814b4c4", "pace": "34:f452407c",
        "taught": "17:27b1f6aa"}
UK = {"std": "Стандартний", "adapt": "Динамічний (ціни аукціону наживо)", "tip": "Власний посібник Mastercraft."}
GREY = "|cff8a93a6"
NPC, NPC_UK, ZONE, ZONE_UK = "Quaxxa Snapjaw", "Кваксса Клацощелепа", "Blorpwood Reach", "Блорпвудський Плес"

LUA = r"""
local H = HARNESS
local G = {}
H.mcGlue = G
local function NS() return H.ns.UADD_Mastercraft end
-- our Ukrainian for one real text, by its key, for these checks only
function G.word(key, uk)
    local ix = NS().Words.Index()
    local len, h = key:match("^(%d+):(%x+)$")
    len = tonumber(len)
    ix.byLen[len] = ix.byLen[len] or {}
    ix.byLen[len][tonumber(h, 16)] = uk
    NS().Words.Forget()
end
"""

CALL = "or Row(s) or Slash(s) or Gap(s)"
# name: (file in UADD_Mastercraft, the fix's text, what replaces it, the step that must fail)
MUTANTS = {
    "slash": ("Glue.lua", CALL, "or Row(s) or Gap(s)", "modes joined with a slash"),
    "slashhalf": ("Glue.lua", "if t then any = true elseif HasLatin(part) then return nil end",
                  "if t then any = true end", "slash: one part unknown"),
    "slashname": ("Glue.lua", "local t = H.Ours(part)", "local t = Translate(part)", "names a route knows"),
    "gap": ("Glue.lua", CALL, "or Row(s) or Slash(s)", "tip and session pace"),
    "slashtip": ("Tooltip.lua", "    if #s <= 400 and s:find(\" / \", 1, true) then\n",
                 "    if false then\n", "on a screen string and on the tooltip"),
}


def _game(F, cut=None):
    c = Client([F._stand_in(), F._addon("UADD"), F._addon(F.MODULE)], None, "enUS")
    c.lua.execute(read_text(os.path.join(HERE, "flow_mastercraft.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_mc_code.lua")))
    if cut:
        import mc_prove
        c.lua.execute(mc_prove.CUT_LUA)
        m = c.H.mccut
        m.addon, m.file, m.old, m.new = map(lua_str, (F.MODULE,) + tuple(cut))
        c.H.boxQuiet = True
    c.start()
    c.H.pump(60)
    c.lua.execute(LUA)
    return c, c.H.mcCode, c.H.mcGlue


def steps(check, F, src, cut=None):
    en = {hashtext.key(e): e for e, _ in src}
    miss = [k for k, key in KEYS.items() if key not in en]
    check("glue: each text read from the pinned Mastercraft by its key", not miss, miss)
    if miss:
        return False
    E = {k: en[key] for k, key in KEYS.items()}
    c, C, G = _game(F, cut)
    for k, uk in UK.items():
        G.word(lua_str(KEYS[k]), lua_str(uk))
    latin = lambda s: re.search(r"[A-Za-z]", re.sub(r"\|c[0-9a-fA-F]{8}|\|r", "", s)) is not None
    n = [0]

    def put(text):
        n[0] += 1
        C.text(lua_str(f"glue{n[0]}"))
        return txt(C.set(lua_str(f"glue{n[0]}"), lua_str(text)))

    def tip(text):
        got = txt(C.tip(lua_str(text)))
        return got or text                   # "" = the module left the line as it is

    # the guide modes: each part alone, all or none
    line, want = E["std"] + " / " + E["adapt"], UK["std"] + " / " + UK["adapt"]
    got = (put(line), tip(line))
    check("modes joined with a slash: each part ours, on a screen string and on the tooltip", got == (want, want), got)
    three = line + " / " + E["std"]
    got = put(three)
    check("modes joined with a slash: three parts, each ours", got == want + " / " + UK["std"], got)
    for odd in (E["std"] + " / " + F.UNKNOWN, F.UNKNOWN + " / " + E["adapt"]):
        got = (put(odd), tip(odd))
        check("slash: one part unknown keeps the whole line English", got == (odd, odd), (odd, got))
    C.names(lua_str(NPC), lua_str(NPC_UK))
    C.names(lua_str(ZONE), lua_str(ZONE_UK))
    names = NPC + " / " + ZONE + " / " + E["std"]
    got = put(names)
    check("slash: names a route knows stay as they are (players may be named as NPCs, lesson 13)", got == names, got)

    # a guide tip, then this session's pace in grey
    pace = E["pace"] % (3, 36)
    pace_uk = txt(C.fill(lua_str(KEYS["pace"]), lua_str("3"), lua_str("36")))
    check("glue: our data has the session pace template", pace_uk != "", KEYS["pace"])
    line = E["tip"] + "   " + GREY + pace + "|r"
    got = (put(line), tip(line))
    want = UK["tip"] + "   " + GREY + pace_uk + "|r"
    check("tip and session pace: both ours, the grey kept", got == (want, want) and pace_uk != "", got)
    odd = F.UNKNOWN + "   " + GREY + pace + "|r"
    check("tip and session pace: an unknown tip keeps the whole line English", put(odd) == odd, put(odd))

    # a trainer's line: both names through their routes; ours only with our template
    line = E["taught"] % (NPC, ZONE)
    filled = txt(C.fill(lua_str(KEYS["taught"]), lua_str(NPC_UK), lua_str(ZONE_UK)))
    got = put(line)
    ok = got == filled and not latin(got) if filled else got == line
    check("trainer line: teacher and zone through their routes (ours once the data has it, else whole English)",
          ok, (filled != "", got))
    for odd in (E["taught"] % (F.UNKNOWN, ZONE), E["taught"] % (NPC + " (Horde)", ZONE),
                line + "\n" + E["taught"] % (F.UNKNOWN, ZONE)):
        got = put(odd)
        check("trainer line: an unknown teacher or a faction tag keeps the whole text English", got == odd, (odd, got))
    errs = c.errors()
    check("glue steps: no Lua errors", not errs, "; ".join(f"{w}: {m[:160]}" for w, m, _ in errs[:3]))
    was = bool(c.H.mccut.wasCut) if cut else True
    del c, C, G
    gc.collect()
    return was


def run(check, F, src):
    steps(check, F, src)
    gc.collect()


def mutants(check, F, src):
    for name, (f, old, new, step) in MUTANTS.items():
        k = read_text(os.path.join(session.REPO, F.MODULE, f)).count(old)
        if k != 1:
            check(f"mutant glue-{name}: its fix is in {f} once", False, f"found {k} times")
            continue
        got = []
        was = steps(lambda what, ok, detail="": got.append((what, ok)), F, src, (f, old, new))
        bad = [w for w, ok in got if not ok]
        check(f"mutant glue-{name}: {f} fix cut, '{step}' fails", was and any(step in w for w in bad),
              f"cut={was}; failed: {bad}")


if __name__ == "__main__":       # alone: python3 tools/harness/flow_mc_glue.py [--prove]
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
