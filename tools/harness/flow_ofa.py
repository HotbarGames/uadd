"""UADD_OneForAll on a stand-in for OneForAll (tools/harness/ofa: made-up English), steps in flow_ofa.lua
(13 in flow_ofa_tips.lua, 14 in flow_ofa_pages.lua).

Steps: 1 the walk is ours, in a Cyrillic font  2 the hold key gives the English, ours on release  3 off: English
(a redraw and a chat line too), on: ours  4 a window made later  5 a chat line with its prefix (OneForAll writes
to the chat window, not print)  6 a tooltip line from its files, the same line from other code stays English
7 a profile named like a word of ours stays as typed (lesson 13)  8 a map pin stays as it is  9 up to 5 real texts
of the installed addon (read at run time, never written down) show the module's own Ukrainian  10 OneForAll set to
another language: the module is off and says so  11 its Gear Planner and setup end page, made up (lesson 44):
labels set by hand at its own size, the search box's hint, a body signed "- Name"  12 texts it joins in code
(dots, money in a paragraph, a zone and coordinates): whole Ukrainian or whole English  13 its tooltip lines with a
head, a name or its OFA mark, a History row, the dungeon tracker: the same, English from other code and off
14 its kept hidden pages over the walker's 4000 frames, labels with a colon or in one colour, its tab bar laid
out again for our names (lesson 48)  15 its 6.3.0 pages (flow_ofa_gather.lua: Skill-Up Helper, Trainers, Favor
calculator): glued lines on a kept page shown later and its tooltip lines, whole Ukrainian or whole English; held the
English in our font, off in its own.  16 off, then on, with its window open (flow_ofa_reopen.lua): a kept page
walked from its own OnShow and a view built shown deep under the root are ours again by the module's own on, never
in combat.  18 (flow_ofa_pets2.lua) a small-caps title wider than its English, a zone too wide for its label, a Where to
tame row, a family list: ours whole or English whole.
mutants(check) cuts one fix out of the module in memory (CUT_LUA, as flow_rts_mod.py) and wants its step to fail;
they run with --prove (run.py runs the steps only).
"""
import gc
import os
import sys

import session
from loader import Addon, Client, lua_str, read_text, txt

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from flow import Check  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
MODULE, TARGET = "UADD_OneForAll", "OneForAll"
STAND_IN = Addon(TARGET, os.path.join(HERE, "ofa", TARGET), session.FLAVOR)
LAST = 8                                     # the steps in the main game; 9 real texts; 10 its own game
OTHER = 'OneForAllDB = { language = "deDE", profiles = { Zorp = {} } }'

CUT_LUA = r"""
local H, cut = HARNESS, { wasCut = false }
H.ofacut = cut
local runFile = H.runFile
function H.runFile(addon, path, code)
    if (addon == "UADD_OneForAll" or addon == "UADD") and cut.file and path:sub(-#cut.file) == cut.file then
        local a, b = code:find(cut.old, 1, true)
        if a then code, cut.wasCut = code:sub(1, a - 1) .. cut.new .. code:sub(b + 1), true end
    end
    return runFile(addon, path, code)
end
"""

# name: (file, old text, new text, the step that must fail)
MUTANTS = {
    "font": ("Screen.lua", "font = true,", "font = false,", 1),
    "remove": ("Module.lua", "    U.SafeCall(Screen.Remove)\n", "", 3),
    "late": ("Screen.lua", 'prefix = "OneForAll",', 'prefix = "NoSuchPrefix",', 4),
    "chat": ("Chat.lua", "    U.SafeCall(Chat().Install)\n", "", 5),
    "from": ("Chat.lua", "from = FROM,", "", 6),
    "profile": ("Screen.lua", "if not s or ProfileName(s) then", "if not s then", 7),
    "skip": ("Screen.lua", 'local SKIP_PREFIX = { "OneForAllMapPin", "OneForAllTrainerScanTip", "OneForAllWhatsNew", '
             '"OneForAllNewsShot" }',
             "local SKIP_PREFIX = {}", 8),
    "lang": ("Module.lua", 'ofaEnglish = OfaLanguage() == "enUS"', "ofaEnglish = true", 10),
    "hints": ("Screen.lua", "    hints = true,", "    hints = false,", 11),
    "signed": ("Words.lua", " or Signed(one) then", " then", 11),
    "joined": ("Words.lua", "return Atom(s) or (W.Joined and W.Joined(s))\n", "return Atom(s)\n", 12),
    "routed": ("Words.lua", "    if W.Routed then\n", "    if false then\n", 13),
    "unknown": ("Words.lua", "if uk ~= nil then return uk or nil end", "if uk then return uk end", 13),
    "spell": ("Routed.lua", "Decide(s, #CAST + 1, #s, Spell)", "Decide(s, #CAST + 1, #s, P.Item)", 13),
    "players": ("Joined.lua", ', ["Guild:"] = Players, ["Twinks:"] = Players }', " }", 13),
    "levelhead": ("Routed.lua", "    return LevelHead(s)\n", "    return false\n", 13),
    "heads": ("Words.lua", " or (W.Headed ~= nil and W.Headed(s))", "", 13),
    "named": ("Joined.lua", "return Named(s) or Tag(s)", "return Tag(s)", 13),
    # a "not now" from the name sources is never kept (step 13 "target: an NPC that must wait")
    "npcwait": ("Joined.lua", 'find(p, "%s$") then return nil end\n    P.asked = true',
                'find(p, "%s$") then return nil end\n    local _ = true', 13),
    "tag": ("Joined.lua", " or Tag(s) or Slash(s)", " or Slash(s)", 13),
    "slash": ("Joined.lua", " or Slash(s) or Joined(s)", " or Joined(s)", 13),
    "age": ("Joined.lua", " or Age(s) or Spot(s) end", " or Spot(s) end", 13),
    "spot": ("Joined.lua", " or Spot(s) end", " end", 13),
    "worn": ("Joined.lua", "Atom(last) or Worn(last)", "Atom(last)", 13),
    "hidden": ("Screen.lua", "    return Hidden(f)\n", "    return false\n", 14),
    "showwalk": ("Screen.lua", "if f:IsShown() then pcall(S.W.Walk, f) end", "if f:IsShown() then pcall(S.W.Later) end", 14),
    "rehook": ("Screen.lua", 'if seen == nil or (seen and f:GetScript("OnShow") ~= seen) then', "if seen == nil then", 14),
    "typed": ("Screen.lua", "        if Typed(s) then return nil, false end\n", "", 14),
    "tabhold": ("Screen.lua", 'U.OnOriginal(function() if ns.On() then Queue() end end, "OneForAll tabs")', "local _ = 0", 14),
    "dressed": ("Words.lua", "P.Exact(s) or Dressed(s)", "P.Exact(s)", 14),
    "tabs": ("Screen.lua", "        if uk then TabName(fs) end\n", "", 14),
    # 6.3.0 pages (step 15): the tooltip heads, and each route of Routed.lua for their glued lines
    "gatherheads": ("Routed.lua", '"Needs skill ", "Keep about ", "Apprentice (", "Journeyman (", "Expert (", "Artisan (",',
                    "", 15),
    "cook": ("Routed.lua", "Recipe, Cook, Beasts, Rank, Hint, Coins }", "Recipe, Beasts, Rank, Hint, Coins }", 15),
    "beasts": ("Routed.lua", "Recipe, Cook, Beasts, Rank, Hint, Coins }", "Recipe, Cook, Rank, Hint, Coins }", 15),
    "rank": ("Routed.lua", "Beasts, Rank, Hint, Coins }", "Beasts, Hint, Coins }", 15),
    "hint": ("Routed.lua", "Beasts, Rank, Hint, Coins }", "Beasts, Rank, Coins }", 15),
    "coins": ("Routed.lua", "Beasts, Rank, Hint, Coins }", "Beasts, Rank, Hint }", 15),
    # core UADD/Font.lua (lesson 44): a label set by hand gets the Cyrillic file by hand
    "own": ("Font.lua", 'if type(was) ~= "table" or U.Locked(fs) or (U.BoxBad and U.BoxBad(fs)) then return false end',
            "do return false end", 11),
    # core UADD/FontReadBack.lua (lesson 48): its LayoutTabs set our file read back; off and held still give its own
    # off, then on, with the page open (step 16): the deeper walk, and a walk of the open kept pages on each on
    "depth": ("Screen.lua", "    depth = 30,\n", "", 16),
    "onwalk": ("Screen.lua", "    if ns.On() then OpenPages() end\n", "", 16),
    # Hunter Pets > Rare Tames (step 16): its glued row, its zone label
    "tame": ("Tames.lua", "ROUTED[#ROUTED + 1] = Tame\n", "", 16),
    "tamezone": ("Pets.lua", "ROUTED[#ROUTED + 1] = PetZone\n", "", 16),
    # Hunter Pets > Families (step 17, the owner's shot 2026-11-28): small-caps titles, families, abilities, diets,
    # tame rows, every zone of its pet data with its tag
    "smallcaps": ("Caps.lua", "        ui.SmallCaps = t.by[cur] or Make(t, cur)\n", "", 17),
    "capsfont": ("Caps.lua", "        if not U.CyrFix(fs, kept) then r.bad = true return nil end\n", "", 17),
    "capshold": ("Module.lua", "        U.SafeCall(Caps.Sync)                       -- its small-caps", "        --", 17),
    "capsoff": ("Caps.lua", "            tbl.SmallCaps = m.under\n", "", 17),
    # install/undo in any order (step 17 capsOrder): the swapped UI table, a call back through a wrapper set
    # after ours (without it: a stack overflow), off gives back what was right under ours, a wrapper that let go
    # of ours while on (one record for all our wraps: off gave theirs back), a base that leads back into ours
    "capstable": ("Caps.lua", "        local m = mine[tbl.SmallCaps]\n",
                  "        local m = tbl == UI() and mine[tbl.SmallCaps]\n", 17),
    "capsloop": ("Caps.lua", "        if depth > 0 or not ns.On() then\n", "        if not ns.On() then\n", 17),
    "capsback": ("Caps.lua", "            tbl.SmallCaps = m.under\n", "            tbl.SmallCaps = m.t.base\n", 17),
    "capsletgo": ("Caps.lua", "    local m = { t = t, under = under }\n",
                  "    local m = t.m or { t = t } t.m, m.under = m, under\n", 17),
    "capsbase": ("Caps.lua", "        if not t.base or not t.inside then t.base = cur end\n", "        t.base = cur\n", 17),
    "family": ("Pets.lua", "ROUTED[#ROUTED + 1] = Family\n", "", 17),
    "ability": ("Pets.lua", "ROUTED[#ROUTED + 1] = Ability\n", "", 17),
    "diet": ("Pets.lua", "ROUTED[#ROUTED + 1] = Diet\n", "", 17),
    "petzones": ("Pets.lua", "        if k == \"zone\" and type(v) == \"string\" then into[v] = true\n",
                 "        if false then\n", 17),
    "zonetag": ("Pets.lua", "    local word = TAGS[tag] and P.Exact(tag)\n", "    local word = nil\n", 17),
    "petgate": ("Pets.lua", "    return t ~= nil and t ~= false and (t.family[s] or t.ability[s]) == true\n",
                "    return false\n", 17),
    # the 2026-11-28 review (step 18): a twin wider than its English, its Where to tame row
    "capswide": ("Caps.lua", "    if Fit.Wider(twin:GetWidth() - pre + Fit.Sum(pieces), holder:GetWidth()) then r.bad = true"
                 " return nil end\n", "", 18),
    "where": ("Pets.lua", "table.insert(ROUTED, 1, Where)\n", "", 18),
    "families": ("Pets.lua", "ROUTED[#ROUTED + 1] = Families\n", "", 18),
    "fitzone": ("Screen.lua", "        if uk and not ns.Fit.Label(fs, s, uk) then return nil end", "        if false then", 18),
    "tamelevel": ("Routed.lua", '    if not x and find(inner, "^%d+%-?%d*$") then x = inner end\n', "", 17),
    "tametag": ("Tames.lua", "    local word = tag and TagWord(tag)\n", "    local word = nil\n", 16),
    # the 2026-11-28 missed log (step 16): its trainer tooltip, a zone and coordinates, a dungeon wing, the gate
    "trainer": ("Tames.lua", "ROUTED[#ROUTED + 1] = Trainer\n", "", 16),
    "zonexy": ("Tames.lua", "ROUTED[#ROUTED + 1] = ZoneXY\n", "", 16),
    "wing": ("Joined.lua", "    return Zone(p) or Ask(p, UADD.UALL and UADD.UALL.Text)\n", "    return nil\n", 16),
    "tails": ("Routed.lua", '    if sub(s, -8) == " trainer" then return true end\n', "", 16),
    "about": ("Routed.lua", '    "About ", "Current size: " }', "}", 16),
    "readback": ("FontReadBack.lua", "    for _, was in ipairs(take) do was.size, was.flags = size, flags end\n",
                 "", 14),
}
CORE_CUTS = {"Font.lua", "FontReadBack.lua"}  # files cut in the core UADD folder, not the module's


def module_there():
    return os.path.isfile(os.path.join(session.REPO, MODULE, MODULE + ".toc"))


def _addon(name):
    return Addon(name, os.path.join(session.REPO, name), session.FLAVOR)


def game(saved=None, cut=None):
    """The stand-in, UADD and the module, started; saved: OneForAll's saved data as Lua. Returns (c, M, cut box)."""
    c = Client([STAND_IN, _addon("UADD"), _addon(MODULE)], {TARGET: saved} if saved else None, "enUS")
    c.lua.execute(CUT_LUA)
    box = c.H.ofacut
    if cut:
        box.file, box.old, box.new = (lua_str(x) for x in cut[:3])
    c.lua.execute(read_text(os.path.join(HERE, "flow_ofa.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_ofa_tips.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_ofa_pages.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_ofa_gather.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_ofa_reopen.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_ofa_pets.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_ofa_pets2.lua")))
    c.start()
    c.H.pump(20)
    return c, c.H.ofa, box


def results(M, n):
    f = M.R.lang if n == 10 else M.R.gear if n == 11 else M.R.joined if n == 12 else M.R.tips if n == 13 \
        else M.R.pages if n == 14 else M.R.gather if n == 15 \
        else M.R.reopen if n == 16 else M.R.pets if n == 17 \
        else M.R.pets2 if n == 18 else M.R[n]
    return [(txt(r[1]), r[2], txt(r[3]) if r[3] is not None else "") for r in f().values()]


def real_keys(check, M):
    name = "9 real texts of the addon show our data"
    try:
        import ofa_source
        rows, why = ofa_source.source(ofa_source.addon_dir())
    except Exception as e:  # noqa: BLE001
        return check(name, None, f"SKIP: addon not readable ({type(e).__name__})")
    n, bad = 0, []
    for row in rows or []:
        en = row[1]
        if any(ch in en for ch in "%|\n") or not en.strip():
            continue
        shown, want = M.real(lua_str(en))
        if not want:
            continue
        n += 1
        if txt(shown) != txt(want):
            bad.append(row[0])
        if n >= 5:
            break
    M.real(None)
    if not n:
        return check(name, None, f"SKIP: no plain real text ({why})")
    check(name, not bad, f"{n} real texts; wrong: {bad}")


def steps(check):
    c, M, _ = game()
    for n in range(1, LAST + 1):
        try:
            res = results(M, n)
        except Exception as e:  # noqa: BLE001
            check(f"{n} the step ran", False, str(e)[:300])
            continue
        for name, ok, detail in res:
            check(f"{n} {name}", ok, detail)
    real_keys(check, M)
    for name, ok, detail in results(M, 11):
        check(f"11 {name}", ok, detail)
    for n in (12, 13, 14, 15, 16, 17, 18):
        for name, ok, detail in results(M, n):
            check(f"{n} {name}", ok, detail)
    del c
    c, M, _ = game(OTHER)
    for name, ok, detail in results(M, 10):
        check(f"10 {name}", ok, detail)


def reach(step, cut=None):
    """Steps 1..step on a fresh game (step 10: its own game); returns (all passed, cut applied, failing names)."""
    c, M, box = game(OTHER if step == 10 else None, cut)
    bad = []
    try:
        for n in ((step,) if step >= 10 else range(1, step + 1)):
            bad += [f"{n} {name}" for name, ok, _ in results(M, n) if ok is False]
    except Exception as e:  # noqa: BLE001
        bad.append(str(e)[:120])
    was = bool(box.wasCut)
    del c
    gc.collect()
    return not bad, was, bad


def mutants(check):
    src, base = {}, {}
    for name, (f, old, new, step) in MUTANTS.items():
        if f not in src:
            src[f] = read_text(os.path.join(session.REPO, "UADD" if f in CORE_CUTS else MODULE, f))
        if src[f].count(old) != 1:
            check(f"mutant {name}: its fix is in {f} once", False, f"found {src[f].count(old)} times")
            continue
        if step not in base:
            base[step] = reach(step)
        if not base[step][0]:
            check(f"mutant {name}: the base passes to step {step}", False, base[step][2][:3])
            continue
        ok, was, bad = reach(step, (f, old, new))
        check(f"mutant {name}: {f} fix cut, step {step} fails", was and not ok, f"cut={was}; failing: {bad[:3]}")


def run_checks(prove=False):
    """Every check of this file. Returns (checks, facts)."""
    checks = []

    def check(name, ok, detail=""):
        skip = ok is None
        checks.append(Check("ofa: " + name, True if skip else bool(ok),
                            ("SKIP: " if skip and not str(detail).startswith("SKIP") else "") + str(detail)))
    if not module_there():
        check("module", None, f"SKIP: {MODULE} folder missing")
        return checks, {"module": False}
    steps(check)
    if prove:
        mutants(check)
    return checks, {"module": True}


if __name__ == "__main__":       # alone: python3 tools/harness/flow_ofa.py [--prove]
    cs, fs = run_checks("--prove" in sys.argv)
    for x in cs:
        tag = "SKIP  " if x.detail.startswith("SKIP") else ("PASS  " if x.ok else "FAIL  ")
        print(tag + x.name + (f"  [{x.detail[:300]}]" if x.detail and tag != "PASS  " else ""))
    print(fs)
    print(f"{sum(x.ok for x in cs)}/{len(cs)} ok")
    sys.exit(0 if all(x.ok for x in cs) else 1)
