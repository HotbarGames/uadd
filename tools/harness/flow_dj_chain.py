"""Quest chain steps, breadcrumbs and the dungeon map's two boxes (UADD_DungeonJournal, journal 2.1.9).

The journal draws each step of a quest chain, and the breadcrumb quests it puts before a chain's first step
(Data/Breadcrumbs.lua, new in 2.1.9), by the quest's id through FDJ.LocalizeQuestField. Names.lua's collector
asked UALL only for the dungeons' own quests and the quests in the long texts, so a step or breadcrumb that is
neither stayed English while UALL had its title. Now N.Sources adds every step and breadcrumb (docs/LESSONS.md
lesson 20, docs/LESSONS3.md lesson 34); a title no source has stays whole English.
The dungeon map's boss-icon size box and its hide-quests box (Systems/MapBossSize.lua) take their labels from
tables of their own with no ukUA: Map.lua puts ours on after FDJ's own call, and FDJ's own call draws the
English back held and off (docs/LESSONS2.md lessons 15, 23).
The module's game (the journal, UALL Forever, UADD, the module), names collected:
  1 every chain step and breadcrumb (id and English) is in the collector's quest sources
  2 each one UALL names: the journal's title is Cyrillic; each one it lacks: the journal's title is its English
  3 the map's two boxes, drawn by FDJ's own call: our words, in a Cyrillic font, each box as wide as FDJ makes it
  4 the hold key: both boxes English; let go: ours again
  5 "/uadd dj off": English, FDJ's own two functions back; "/uadd dj on": ours again
  6 no Lua errors
  7 off for errors (5 faults), then "/uadd dj on": the two boxes ours again (lesson 19: its hooks are not U.Safe)
--prove: mutant `chains` cuts the step and breadcrumb lists from N.Sources and wants step 1 to fail; `crumbs`
keeps only the chains (no breadcrumbs) and wants step 1 to fail; `map` cuts Map.lua's install and wants step 3
to fail; `hold` cuts Map.lua's redraw from the light redraw and wants step 4 to fail; `off` cuts Map.lua's
uninstall and wants step 5 to fail; `safe` puts the boss box's hook back under U.Safe and wants step 7 to fail.
Alone: python3 tools/harness/flow_dj_chain.py [--prove]. flow_dj_module.py runs it without --prove.
"""
import collections
import gc
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import flow_dj  # noqa: E402
import flow_dj_cua  # noqa: E402
import flow_dj_readback  # noqa: E402
from loader import txt  # noqa: E402

Check = collections.namedtuple("Check", "name ok detail")

MUTANTS = {
    "chains": ("Names.lua", 'for _, field in ipairs({ "QUEST_PREREQ_CHAINS", "QUEST_BREADCRUMBS" }) do',
               "for _, field in ipairs({}) do", 1),
    "crumbs": ("Names.lua", 'for _, field in ipairs({ "QUEST_PREREQ_CHAINS", "QUEST_BREADCRUMBS" }) do',
               'for _, field in ipairs({ "QUEST_PREREQ_CHAINS" }) do', 1),
    "map": ("Language.lua", "    ns.Map.Install(fdj)", "    --", 3),
    "hold": ("Redraw.lua", "    UADD.SafeCall(ns.Map.Labels)", "    --", 4),
    "off": ("Language.lua", "    ns.Map.Uninstall(fdj)", "    --", 5),
    "safe": ("Map.lua", "local AfterSizer = Guard(function(", 'local AfterSizer = UADD.Safe("dj", function(', 7),
}

LUA = r'''
local H = HARNESS
local C = {}
H.djchain = C
local function ns() return H.ns.UADD_DungeonJournal end
local function Cyr(t) return type(t) == "string" and t:find("[\208\209\210][\128-\191]") ~= nil end
local function First(list) return table.concat(list, ",", 1, math.min(#list, 8)) end

-- Every chain step and breadcrumb the journal has, once each.
local function Steps()
    local fdj, out, seen = ForeverDungeonJournal_NS, {}, {}
    for _, field in ipairs({ "QUEST_PREREQ_CHAINS", "QUEST_BREADCRUMBS" }) do
        for _, list in pairs(fdj[field] or {}) do
            for _, st in ipairs(list) do
                if type(st) == "table" and type(st.id) == "number" and type(st.name) == "string" and st.name ~= ""
                    and not seen[st.id] then
                    seen[st.id] = true
                    out[#out + 1] = { id = st.id, name = st.name, crumb = field == "QUEST_BREADCRUMBS" }
                end
            end
        end
    end
    return out
end

-- How many steps and breadcrumbs, and which are not in the collector's quest sources.
function C.sources()
    local have = {}
    for _, e in ipairs(ns().Names.Sources().Quest) do have[e.id] = true end
    local steps, crumbs, missing = 0, 0, {}
    for _, st in ipairs(Steps()) do
        if st.crumb then crumbs = crumbs + 1 else steps = steps + 1 end
        if not have[st.id] then missing[#missing + 1] = st.id end
    end
    return steps, crumbs, #missing, First(missing)
end

-- A Tier 0.5 title FDJ glues " (<item or boss>)" onto, whole English (Whole.lua's Title: a name in the
-- brackets no source has, lesson 6).
local function Glued(out, name)
    return not Cyr(out) and out ~= name and out:sub(1, #name + 2) == name .. " ("
end

-- The journal's title of each: UALL names it (known), shown Cyrillic, English kept whole, the rest wrong.
function C.titles()
    local fdj = ForeverDungeonJournal_NS
    local known, shown, english, crumbs, crumbsShown, bad = 0, 0, 0, 0, 0, {}
    for _, st in ipairs(Steps()) do
        local uk = UADD.UALL.Quest(st.id, st.name)
        local out = fdj.LocalizeQuestField(st.id, "name", st.name)
        if Cyr(uk) then
            known = known + 1
            if st.crumb then crumbs = crumbs + 1 end
            if Cyr(out) or Glued(out, st.name) then
                shown = shown + 1
                if st.crumb then crumbsShown = crumbsShown + 1 end
            else
                bad[#bad + 1] = st.id
            end
        elseif out == st.name then
            english = english + 1
        else
            bad[#bad + 1] = st.id
        end
    end
    return known, shown, english, crumbs, crumbsShown, #bad, First(bad)
end

-- The map's two boxes drawn by FDJ's own call, as its map draw makes it.
function C.draw()
    local fdj = ForeverDungeonJournal_NS
    local f = _G.ForeverDungeonJournalFrame
    if not (f and f:IsShown()) then fdj.ToggleJournal() end
    f = _G.ForeverDungeonJournalFrame
    if not (f and f.dungeonMapPanel and f.dungeonMapArtHolder) then return false end
    fdj.UpdateMapBossSizer(f.dungeonMapPanel, f.dungeonMapArtHolder, f.dungeonMapFloorButtons)
    return true
end

-- The boxes now: "uk" (our words, Cyrillic font), "en" (both show the English we have words for), "none",
-- or "other"; the two texts; does each box fit its label as FDJ sizes it.
function C.map()
    local f = _G.ForeverDungeonJournalFrame
    local panel = f and f.dungeonMapPanel
    local c, q = panel and panel.fdjBossSizer, panel and panel.fdjQuestToggle
    if not (c and q) then return "none", "", false end
    local words = ns().Map.WORDS
    local ct, qt = c.label:GetText(), q.label:GetText()
    local fits = c:GetWidth() + 0.5 >= c.label:GetStringWidth() + 14
        and q:GetWidth() + 0.5 >= 4 + 22 + q.label:GetStringWidth() + 10
    local state = "other"
    if words[UADD.Hash(ct) or ""] and words[UADD.Hash(qt) or ""] then
        state = "en"
    elseif Cyr(ct) and Cyr(qt) then
        local cf, qf = UADD.IsCyrFont((c.label:GetFont())), UADD.IsCyrFont((q.label:GetFont()))
        state = (cf and qf) and "uk" or "uk-no-font"
    end
    return state, tostring(ct) .. " | " .. tostring(qt), fits
end

-- Are the two functions FDJ's own (the file they were made in)?
function C.own()
    local fdj = ForeverDungeonJournal_NS
    for _, name in ipairs({ "UpdateMapBossSizer", "UpdateMapQuestToggle" }) do
        local info = debug.getinfo(fdj[name], "S")
        if not (info and tostring(info.source):find("MapBossSize", 1, true)) then
            return false, name .. " from " .. tostring(info and info.source)
        end
    end
    return true, ""
end
'''


class _Client(flow_dj_readback._CutClient):
    pass


def game(cut=None):
    """The module's game, maybe with a cut; its names collected."""
    import flow_dj_module
    old = flow_dj.Client
    _Client.cut = cut
    flow_dj.Client = _Client
    try:
        s = flow_dj_module.ModuleSession()
    finally:
        flow_dj.Client = old
        _Client.cut = None
    s.lua.execute(flow_dj_cua.LUA)
    s.lua.execute(LUA)
    s.Q, s.C = s.H.djcua, s.H.djchain
    s.pump(5)
    done = s.Q.collect()
    return s, bool(s.H.djrbcut.wasCut), done


def look(s, secs=1, frames=10):
    s.M.wait(secs)
    s.pump(frames)
    state, texts, fits = s.C.map()
    return txt(state), txt(texts), bool(fits)


def steps(cut=None):
    """Yields (step, name, ok, detail). cut: a mutant's cut."""
    s, was, done = game(cut)
    chains, crumbs, missing, which = s.C.sources()
    ok = done and int(chains) > 0 and int(crumbs) > 0 and int(missing) == 0
    yield 1, "every chain step and breadcrumb in the collector's quest sources", ok, \
        {"steps": int(chains), "breadcrumbs": int(crumbs), "missing": int(missing), "first": txt(which),
         "collected": done, "cut": was}
    known, shown, english, ck, cs, bad, which = s.C.titles()
    ok = int(known) > 0 and int(ck) > 0 and int(shown) == int(known) and int(cs) == int(ck) and int(bad) == 0
    yield 2, "a title UALL names: Cyrillic in the journal; one it lacks: its English", ok, \
        {"known": int(known), "shown": int(shown), "english": int(english), "breadcrumbs": (int(ck), int(cs)),
         "wrong": int(bad), "first": txt(which), "cut": was}
    drawn = s.C.draw()
    seen = {"drawn": look(s)}
    ok = bool(drawn) and seen["drawn"][0] == "uk" and seen["drawn"][2]
    yield 3, "the map's two boxes: our words, Cyrillic font, as wide as FDJ makes them", ok, \
        {"drawn": bool(drawn), "seen": seen, "cut": was}
    s.M.key(True)
    seen["held"] = look(s, flow_dj_readback.HELD)
    s.M.key(False)
    seen["released"] = look(s)
    ok = seen["held"][0] == "en" and seen["held"][2] and seen["released"][0] == "uk" and seen["released"][2]
    yield 4, "the hold key: both boxes English; let go: ours", ok, {"seen": seen, "cut": was}
    s.uadd("dj off")
    seen["off"] = look(s)
    own, why = s.C.own()
    s.uadd("dj on")
    seen["on"] = look(s, 1, 20)
    ok = seen["off"][0] == "en" and bool(own) and seen["on"][0] == "uk" and seen["on"][2]
    yield 5, "off: English and FDJ's own functions back; on: ours", ok, \
        {"seen": seen, "own": (bool(own), txt(why)), "cut": was}
    errs = s.new_errors()
    yield 6, "no Lua errors", not errs, "; ".join(f"{w}: {str(m)[:160]}" for w, m in errs[:3])
    s.M.wait(4)                                  # past the settle time: each error counts
    s.lua.execute('for _ = 1, 5 do UADD.Fault("dj", "flow") end')
    s.M.wait(0.3)                                # U.TurnOff runs the module's off one frame later
    gone = bool(s.lua.execute('return UADD.IsTurnedOff("dj")'))
    s.uadd("dj on")
    drawn = s.C.draw()
    seen["again"] = look(s, 1, 20)
    ok = gone and bool(drawn) and seen["again"][0] == "uk" and seen["again"][2]
    yield 7, "off for errors, then on: the map's two boxes ours again (lesson 19)", ok, \
        {"off for errors": gone, "seen": seen, "cut": was}
    del s
    gc.collect()


def run(check, facts=None):
    for n, name, ok, detail in steps():
        check(f"chain {n} {name}", ok, "" if ok else detail)


def run_checks(prove=False):
    checks = []

    def check(name, ok, detail=""):
        checks.append(Check("dj chain: " + name, bool(ok), str(detail)))

    if flow_dj.missing_addons():
        check("addons", True, "SKIP: missing " + ", ".join(flow_dj.missing_addons()))
        return checks
    run(check)
    if prove:
        for name, mutant in MUTANTS.items():
            step = mutant[3]
            got = {n: (ok, d) for n, _, ok, d in steps(mutant)}
            ok_n, detail = got.get(step, (True, f"no step {step}"))
            cut = isinstance(detail, dict) and detail.get("cut")
            check(f"mutant {name}: {mutant[0]} cut, step {step} fails", cut and not ok_n, detail)
    return checks


if __name__ == "__main__":
    cs = run_checks("--prove" in sys.argv)
    for x in cs:
        tag = "SKIP  " if x.detail.startswith("SKIP") else ("PASS  " if x.ok else "FAIL  ")
        print(tag + x.name + (f"  [{x.detail[:600]}]" if x.detail and tag != "PASS  " else ""))
    print(f"{sum(x.ok for x in cs)}/{len(cs)} ok")
    sys.exit(0 if all(x.ok for x in cs) else 1)
