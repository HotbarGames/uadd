"""A name cache saved by an older build whose sources lacked names this build asks for (UADD_DungeonJournal).

The owner's game (2026-11-28): the PvP pages' battleground names (PvP.lua's P.Names, through Content.lua's
K.PlaceNames) joined the collector's sources with no version change, so the saved copy kept its signature and
N.Start, which collected only the kinds the copy lacked, never asked for them: the cards stayed English. The
other flows start with no saved copy, so they never saw it. Now each kind's saved copy carries a mark of its
sources (Names.lua's Mark) and a kind whose mark differs is collected again.
Games (the module's game: the journal, UALL Forever, UADD, the module), one after another on the same saved
variables:
  1 the older build (Content.lua's line that adds PvP.lua's names cut out): collected and saved; no battleground
    name in the copy
  2 this build on those saved variables, the same signature: the battlegrounds are asked again (the zones' saved
    mark is now the sources' mark, not the older one); each one UALL names is Ukrainian in the journal, and the
    PvP page's cards show it
  3 one more login on 2's saved variables: N.Start finds nothing to collect again (false, "done": the marks match)
  4 one kind's source list empty (the journal's data half built): N.Start skips it; its saved names and mark stay
--prove: mutant `marks` cuts the mark test out of N.Start and wants step 2 to fail; `stamp` puts a counter in
Mark (a mark that differs on every login) and wants step 3 to fail; `empty` cuts the empty-source skip and wants
step 4 to fail.
Alone: python3 tools/harness/flow_dj_stale.py [--prove]. flow_dj_module.py runs it without --prove.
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
from loader import read_text, txt  # noqa: E402

Check = collections.namedtuple("Check", "name ok detail")

# The older build: PvP.lua's names not in the sources (the line Content.lua's K.PlaceNames has for them).
OLD = ("Content.lua", "    for _, en in ipairs(ns.PvP and ns.PvP.Names() or {}) do out[#out + 1] = en end", "    --")
# Mutants (file, old, new, the step that must fail). marks: N.Start collects only the kinds the copy lacks (the
# code before the fix). stamp: a mark that differs on every login. empty: an empty source list collected and saved.
MUTANTS = {
    "marks": ("Names.lua", "if mark and (all or cache[kind] == nil or marks[kind] ~= mark) then",
              "if mark and (all or cache[kind] == nil) then", 2),
    "stamp": ("Names.lua", '    return #items .. ":" .. h',
              '    N.marked = (N.marked or 0) + 1 return #items .. ":" .. h .. ":" .. N.marked', 3),
    "empty": ("Names.lua", "        if #items == 0 then mark = nil end\n", "", 4),
}

LUA = r'''
local H = HARNESS
local S = {}
H.djstale = S
local function ns() return H.ns.UADD_DungeonJournal end
local function Cyr(t) return type(t) == "string" and t:find("[\208\209\210][\128-\191]") ~= nil end
-- Each battleground: its English, the journal's name now, and UALL's place answer (the route the collector asks).
function S.bgs()
    local fdj, N = ForeverDungeonJournal_NS, ns().Names
    local known, shown, missing = 0, 0, {}
    for _, key in ipairs(fdj.PvPBattlegroundKeys()) do
        local en = fdj.PvPBattlegroundInfo(key)
        local uk = UADD.UALL.Zone(en)
        if Cyr(uk) then
            known = known + 1
            if Cyr(N.Dungeon(en)) then shown = shown + 1 else missing[#missing + 1] = en end
        end
    end
    return known, shown, table.concat(missing, ", ")
end
-- The PvP page's cards, opened through the journal's own calls: how many battlegrounds UALL names show
-- their English as a card title still, and the titles.
function S.cards()
    local fdj = ForeverDungeonJournal_NS
    H.djpvp.openCards()
    local titles, english = {}, 0
    for _, c in ipairs({ _G.ForeverDungeonJournalPvPPanel.cards:GetChildren() }) do
        if c:IsShown() and c.title then titles[tostring(c.title:GetText())] = true end
    end
    for _, key in ipairs(fdj.PvPBattlegroundKeys()) do
        local en = fdj.PvPBattlegroundInfo(key)
        if Cyr(UADD.UALL.Zone(en)) and titles[en] then english = english + 1 end
    end
    return english, H.djpvp.titles()
end
-- One kind's saved mark, and the mark of its sources now.
function S.mark(kind) local c = ns().db.cache return type(c.marks) == "table" and tostring(c.marks[kind]) or "" end
function S.markNow(kind) local N = ns().Names return N.Mark(N.Sources()[kind]) end
-- N.Start once more on the module's saved copy: its answer.
function S.start() local ok, why = ns().Names.Start(ns().db, false) return ok and true or false, tostring(why) end
-- One kind's source list empty (the journal's data half built): N.Start's answer, then that kind's saved names
-- (how many) and mark before and after (collected to the end when it started).
function S.empty(kind)
    local N, db = ns().Names, ns().db
    local function count() local n = 0 for _ in pairs(db.cache[kind] or {}) do n = n + 1 end return n end
    local n0, m0 = count(), S.mark(kind)
    local sources = N.Sources
    N.Sources = function() local out = sources() out[kind] = {} return out end
    local ok, why = N.Start(db, false)
    N.Sources = sources
    if ok then H.djcua.collect() end
    return ok and true or false, tostring(why), n0, count(), m0, S.mark(kind)
end
'''


class _Client(flow_dj_readback._CutClient):
    pass


def game(saved=None, cut=None):
    """The module's game on saved variables, maybe with a cut; its names collected."""
    import flow_dj_module
    old = flow_dj.Client
    _Client.cut = cut
    flow_dj.Client = _Client
    try:
        s = flow_dj_module.ModuleSession(saved=saved)
    finally:
        flow_dj.Client = old
        _Client.cut = None
    s.lua.execute(flow_dj_cua.LUA)
    s.lua.execute(read_text(os.path.join(HERE, "flow_dj_pvp.lua")))
    s.lua.execute(LUA)
    s.Q, s.S = s.H.djcua, s.H.djstale
    s.pump(5)
    done = s.Q.collect()
    return s, bool(s.H.djrbcut.wasCut), done


def steps(cut=None):
    """Yields (step, name, ok, detail). cut: a mutant's cut for games 2 and 3."""
    s, was, done = game(cut=OLD)
    known, shown, missing = s.S.bgs()
    sig, mark1 = txt(s.Q.sig()), txt(s.S.mark("zones"))
    # A battleground some other text names (a quest's place) is in the older copy too; the rest are not.
    ok = was and done and int(known) > 0 and int(shown) < int(known) and mark1 != ""
    yield 1, "the older build: collected, battlegrounds missing from its copy", ok, \
        (was, done, known, shown, txt(missing), sig, mark1)
    saved = s.client.dump_saved()
    del s
    gc.collect()
    s, was2, done = game(saved, cut)
    known, shown, missing = s.S.bgs()
    english, titles = s.S.cards()
    s.pump(10)
    english, titles = s.S.cards()
    sig2, mark2, now2 = txt(s.Q.sig()), txt(s.S.mark("zones")), txt(s.S.markNow("zones"))
    ran = mark2 != mark1 and mark2 == now2           # the zones were collected again and saved with today's mark
    ok = sig2 == sig and done and ran and int(known) > 0 and int(shown) == int(known) and int(english) == 0
    yield 2, "this build on the older copy (same signature): the battlegrounds asked, the cards Ukrainian", ok, \
        {"same_sig": sig2 == sig, "ran": ran, "marks": (mark1, mark2, now2), "known": int(known),
         "shown": int(shown), "missing": txt(missing), "english_cards": int(english), "cards": txt(titles),
         "cut": was2}
    errs = s.new_errors()
    saved = s.client.dump_saved()
    del s
    gc.collect()
    s, was3, _ = game(saved, cut)
    started, why = s.S.start()
    yield 3, "one more login: nothing to collect again (N.Start: false, done)", \
        not started and txt(why) == "done", {"started": started, "why": txt(why), "cut": was3}
    started, why, n0, n1, m0, m1 = s.S.empty("Npc")
    ok = int(n0) > 0 and not started and txt(why) == "done" and n1 == n0 and txt(m1) == txt(m0)
    yield 4, "one kind's source list empty: not collected, its saved names and mark stay", ok, \
        {"started": started, "why": txt(why), "names": (int(n0), int(n1)), "mark": (txt(m0), txt(m1)), "cut": was3}
    errs += s.new_errors()
    yield 5, "no Lua errors", not errs, "; ".join(f"{w}: {str(m)[:160]}" for w, m in errs[:3])
    del s
    gc.collect()


def run(check, facts=None):
    for n, name, ok, detail in steps():
        check(f"stale {n} {name}", ok, "" if ok else detail)


def run_checks(prove=False):
    checks = []

    def check(name, ok, detail=""):
        checks.append(Check("dj stale: " + name, bool(ok), str(detail)))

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
            check(f"mutant {name}: Names.lua cut, step {step} fails", cut and not ok_n, detail)
    return checks


if __name__ == "__main__":
    cs = run_checks("--prove" in sys.argv)
    for x in cs:
        tag = "SKIP  " if x.detail.startswith("SKIP") else ("PASS  " if x.ok else "FAIL  ")
        print(tag + x.name + (f"  [{x.detail[:600]}]" if x.detail and tag != "PASS  " else ""))
    print(f"{sum(x.ok for x in cs)}/{len(cs)} ok")
    sys.exit(0 if all(x.ok for x in cs) else 1)
