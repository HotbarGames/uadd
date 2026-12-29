"""Every text key of the loaded Dungeon Journal is ours, or English with a reason (journal 4.0.3).

The journal's files set many of their keys late (`if t.KEY == nil then t.KEY = ...` as each file loads), so no locale
file lists them. Here the addon is loaded with the module, and its own enUS table is read as it stands then:
  1 every enUS key has our Ukrainian through the journal's own table (fdj.Locales.ukUA), or is in KEPT with a reason
  2 a KEPT key is one of theirs, and not ours too (a stale entry fails)
  3 every key of ours is one of theirs
  4 each late text of ours has the English's shape (%s, |escapes, line breaks: test_dj_strings.shape)
  5 FDJ.L gives ours for a late key while on, its English while held, off, and ours again on
mutants(check) cuts a strings file's merge or one word and wants its step to fail.
Alone: python3 tools/harness/flow_dj_late.py [--prove]. flow_dj_module.py runs it without --prove.
"""
import collections
import gc
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.dirname(HERE))

import flow_dj  # noqa: E402
import flow_dj_readback  # noqa: E402
import test_dj_strings  # noqa: E402
from loader import lua_str, txt  # noqa: E402

Check = collections.namedtuple("Check", "name ok detail")
HELD = flow_dj_readback.HELD

GAME = "a game name, shown as the client or a names source has it (PvP.lua, Content.lua)"
NO_NAME = "names an NPC, item or place no source has (lesson 9)"
REALS = "the currency's name is in no source, so its lines stay English together"
SPEC = "a talent tree or form name: the Tier 0.5 page glues it to other names (ui/strings_tier.lua)"
SETS = "names in the slots come in English (ui/strings_pvp.lua)"
# key, or a start of keys ending in *: why it stays English
KEPT = {
    "ARROW_ROKALIM_PATROL": NO_NAME, "LEGEND_TAL*": NO_NAME, "MAP_BARROW_BROOCH": NO_NAME,
    "MAP_GATE_KROLDOK_KEY": NO_NAME, "MAP_OBJ_DAL_BLOSSOM": NO_NAME, "MAP_OBJ_ROL_EDWARD": NO_NAME,
    "TIER1Q_HEAD": NO_NAME, "MAP_JANDICE": GAME, "MAP_RAS_FROSTWHISPER": GAME, "MAP_RING_OF_LAW": GAME,
    "PVP_ARENA": GAME, "PVP_HALL_*": GAME, "PVP_ZONE_*": GAME, "RFD_KILL_MALCIN": NO_NAME,
    "SLEEPING_BAG": GAME, "SLEEPING_BAG_HOW": GAME, "SLEEPING_BAG_TITLE": GAME,
    "ONYXIA_*": "the attunement icon's lines name an item and a place in a sentence (ui/strings_tier.lua)",
    "OPT_HIDE_ONYXIA*": "the journal shows OPT_SHOW_ONYXIA in its place since 4.0.0",
    "OPT_RPG_ACCOUNT_TIP": "names three dungeons and a game feature in a sentence", "RPG_LEGACY_*":
    "names a game feature no source has", "REALS_*": REALS, "OPT_SHOW_REALS": REALS, "PVP_ARENA_TEXT": SETS,
    "PVP_LEGACY_TEXT": SETS, "PVP_Q_INSIGNIA": SETS, "PVP_STANDING_NOW": SETS,
    "QUEST_RACE_UNAVAILABLE_TIP": "the race in its slot is the client's English word, put in after FDJ.L",
    "TIER05_SPEC_*": SPEC,
}
# the journal sets these at the first on-the-way line, not as it loads (flow_dj_route.py draws one)
LAZY = {"ARROW_ON_WAY", "ARROW_ON_WAY_LATER", "ARROW_ON_WAY_INSIDE"}
LATE = ("ROUTE_FIND_GROUP", "ARROW_KILL", "RAID_WEEK_PROGRESS", "ONY_JAIL_BREAK", "WM_SMALL_MAP", "OPT_BOTH_FACTIONS",
        "TRACK_COMPLETED")

READ = """function()
    local r, fdj = {}, ForeverDungeonJournal_NS
    local uk = fdj.Locales.ukUA
    for k, v in pairs(fdj.Locales.enUS) do
        if type(v) == "string" then r[#r + 1] = { k, v, type(uk) == "table" and uk[k] or false } end
    end
    return r
end"""

# name: (file, old text, new text, the step that must fail)
MUTANTS = {
    "merge": ("ui/strings_late.lua", "        all[k] = v\n", "", 1),
    "word": ("ui/strings_late.lua", "    TRACK_COMPLETED = ", "    TRACK_COMPLETED_X = ", 1),
    "typo": ("ui/strings_late.lua", "    ROUTE_CHAIN_PALADIN = ", "    ROUTE_CHAIN_PALADINS = ", 3),
    "shape": ("ui/strings_late.lua", "Наступні кроки (%d)", "Наступні кроки", 4),
    # the late templates never reach the whole-line guard
    "slots": ("ui/strings_late.lua", "ns.slotKeys[k] = true", "ns.slotKeys[k] = false", 6),
}


def kept(key):
    return any(key == k or k.endswith("*") and key.startswith(k[:-1]) for k in KEPT)


def table(s):
    t = s.lua.eval(READ)()
    out = {}
    for i in range(1, len(t) + 1):
        k, en, uk = t[i][1], t[i][2], t[i][3]
        out[txt(k)] = (txt(en), txt(uk) if uk else None)
    return out


def cyr(t):
    return any("Ѐ" <= c <= "ӿ" for c in t or "")


def say(s, key):
    return txt(s.lua.eval("function(k) return ForeverDungeonJournal_NS.L(k) end")(lua_str(key)))


def hold(s, down):
    s.M.key(down)
    s.M.wait(HELD if down else 0.1)
    s.pump(5)


def steps(s):
    """Yields (step, name, ok, detail) in order."""
    s.M.wait(4)
    s.pump(30)
    t = table(s)
    missing = sorted(k for k, (_, uk) in t.items() if uk is None and not kept(k))
    yield 1, "every key ours or kept English with a reason", len(t) > 900 and not missing, (len(t), missing[:8])
    ours = {txt(k) for k in s.listing(s.lua.eval(
        "function() local r = {} for k in pairs(HARNESS.ns.UADD_DungeonJournal.uiStrings) do r[#r + 1] = k end return r end")())}
    stale = sorted(k for k in KEPT if not any(kept_by(k, x) for x in t) or k in ours)
    yield 2, "no stale reason", not stale, stale
    extra = sorted(k for k in ours - set(t) if k not in LAZY)
    yield 3, "every key of ours is the journal's", not extra, extra[:8]
    shape = test_dj_strings.shape
    bad = [k for k, (en, uk) in sorted(t.items()) if k in ours and uk and shape(en) != shape(uk)]
    yield 4, "each text has the English's shape", not bad, bad[:8]
    on = [say(s, k) for k in LATE]
    hold(s, True)
    held = [say(s, k) for k in LATE]
    hold(s, False)
    rel = [say(s, k) for k in LATE]
    s.uadd("dj off")
    s.pump(10)
    off = [say(s, k) for k in LATE]
    s.uadd("dj on")
    s.pump(20)
    back = [say(s, k) for k in LATE]
    en = [t[k][0] for k in LATE]
    yield 5, "a late key: ours, held English, off English, on ours", (
        all(cyr(x) for x in on) and held == en and off == en and rel == on and back == on), (on, held, off, back)
    made_up = txt(s.lua.eval('function() return ForeverDungeonJournal_NS.L("ARROW_KILL", "wobbly gizmo") end')())
    errs = s.new_errors()
    yield 6, "a made-up name in a slot: whole English, no Lua errors", not cyr(made_up) and not errs, (made_up, errs[:2])


def kept_by(entry, key):
    return key == entry or entry.endswith("*") and key.startswith(entry[:-1])


def reach(step, cut=None):
    """(the step passed, the cut was made, the failing steps up to it)."""
    s, _, box = flow_dj_readback.game(cut)
    bad, ok_step = [], False
    for n, name, ok, detail in steps(s):
        if not ok:
            bad.append(f"{n} {name}: {detail}")
        if n == step:
            ok_step = ok
            break
    was = bool(box.wasCut)
    del s, box
    gc.collect()
    return ok_step, was, bad


def mutants(check):
    broke = 0
    for name, (f, old, new, step) in MUTANTS.items():
        ok, was, bad = reach(step, (f, old, new))
        broke += was and not ok
        check(f"mutant {name}: {f} cut, step {step} fails", was and not ok, f"cut={was}; failing: {bad[:3]}")
    return broke


def run(check, facts=None):
    """The steps in one game, as checks named "late <step> ..."."""
    s, _, _ = flow_dj_readback.game()
    for n, name, ok, detail in steps(s):
        check(f"late {n} {name}", ok, "" if ok else detail)
    del s
    gc.collect()


def run_checks(prove=False):
    checks = []

    def check(name, ok, detail=""):
        checks.append(Check("dj late: " + name, bool(ok), str(detail)))

    if flow_dj.missing_addons():
        check("addons", True, "SKIP: missing " + ", ".join(flow_dj.missing_addons()))
        return checks, None
    run(check)
    broke = mutants(check) if prove else None
    return checks, broke


if __name__ == "__main__":
    cs, broke = run_checks("--prove" in sys.argv)
    for x in cs:
        tag = "SKIP  " if x.detail.startswith("SKIP") else ("PASS  " if x.ok else "FAIL  ")
        print(tag + x.name + (f"  [{x.detail[:700]}]" if x.detail and tag != "PASS  " else ""))
    print(f"{sum(x.ok for x in cs)}/{len(cs)} ok")
    if broke is not None:
        print(f"{broke}/{len(MUTANTS)} cuts break their step")
    sys.exit(0 if all(x.ok for x in cs) else 1)
