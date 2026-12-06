"""Tooltips the journal fills on hover (lesson 15 again, docs/LESSONS10.md), in its own game.

The journal fills GameTooltip once, in its frame's OnEnter, through its own FDJ.L; the module fills it again while
it shows (UADD_DungeonJournal/Redraw.lua, L.MapTip: from the light redraw and the full one). Stand-ins
(flow_dj_maptip.lua) with the journal's own keys; the words are read from its locale at run time. A map mark:
  1 hovered: our three lines and the journal's walk hook line, the title (a made-up name) kept
  2 held while shown: the journal's English, the hook's line too (ExecuteFrameScript: base and hooks)
  3 released: ours again
  4 hovered while held: English; released: ours
  5 off while shown: English; on: ours
  6 combat: held in combat leaves it; when combat ends it is English; released: ours; off in combat leaves it too,
    a second after combat it is English; on: ours
  7 left: hidden, and the redraws leave a tip of another owner alone
  8 a journal button (no fields; its file set the owner): held English, released ours
  9 the minimap button (LibDBIcon's, by the journal's name): held English, released ours
  10 another addon's button with the journal's words: its OnEnter never runs again, its tip as it was
  11 SetOwner: the stack once per owner, none for a second time, a nameplate or UIParent
  12 an OnEnter that leads back to the redraw runs once; no ExecuteFrameScript: the tip left as it is
  13 no Lua errors
mutants(check) cuts each call out of UADD_DungeonJournal in memory and wants its step to fail.
Alone: python3 tools/harness/flow_dj_maptip.py [--prove]. flow_dj_module.py runs it without --prove.
"""
import collections
import gc
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import flow_dj  # noqa: E402
import flow_dj_readback  # noqa: E402
import session  # noqa: E402
from loader import read_text, txt  # noqa: E402

Check = collections.namedtuple("Check", "name ok detail")
MODULE = "UADD_DungeonJournal"
HELD = flow_dj_readback.HELD

# name: (file, old text, new text, the step that must fail)
MUTANTS = {
    # the light redraw (the hold key) leaves a shown mark's tip as it was filled
    "maptiplight": ("Redraw.lua", "    UADD.SafeCall(L.MapTip)                 -- a shown tooltip FDJ", "    --", 2),
    # the full redraw (off, on) leaves it
    "maptipredraw": ("Language.lua", "    UADD.SafeCall(L.MapTip)            -- a shown tooltip FDJ", "    --", 5),
    # only map marks: the journal's other frames (known by the stack at SetOwner) keep the words of the hover
    "tipmade": ("Redraw.lua", "made[owner] = UADD.MadeBy(FOLDER) and true or false", "made[owner] = false", 8),
    # the minimap button, whose OnEnter is LibDBIcon's (maybe another addon's copy), known by its name
    "tipmini": ("Redraw.lua", ' or o == rawget(_G, "LibDBIcon10_ForeverDungeonJournal")', "", 9),
    # any owner taken for the journal's: another addon's OnEnter runs again
    "tipother": ("Redraw.lua", "made[owner] = UADD.MadeBy(FOLDER) and true or false", "made[owner] = true", 10),
    # the tip filled again in combat
    "maptipcombat": ("Redraw.lua",
                     "    if UADD.AfterCombat(function() tipWaiting = false UADD.SafeCall(L.MapTip) end) then",
                     "    if false then", 6),
    # the base script alone (GetScript): the journal's HookScript line is lost
    "tipexec": ("Redraw.lua", '    local ok, err = pcall(run, o, "OnEnter")',
                '    local ok, err = pcall(o:GetScript("OnEnter"), o)', 2),
    # no memo before the call: the stack walked at every SetOwner
    "tipmemo": ("Redraw.lua", '        if type(owner) ~= "table" or made[owner] ~= nil then return end',
                '        if type(owner) ~= "table" then return end', 11),
    # a game family's frame walked too
    "tipgame": ("Redraw.lua", "    if UADD.GameMade(owner) then made[owner] = false return end", "    if false then end", 11),
    # an OnEnter that leads back here runs again and again
    "tiprunning": ("Redraw.lua", "    tipRunning = true", "    tipRunning = false", 12),
}


def state(s, kind="mark"):
    shown, uk, en, n, title, boxes, sample, runs = (list(s.H.djmt.state(kind)) + [None] * 8)[:8]
    return {"shown": bool(shown), "uk": int(uk or 0), "en": int(en or 0), "n": int(n or 0), "title": bool(title),
            "boxes": int(boxes or 0), "sample": txt(sample), "runs": int(runs or 0)}


def kind_steps(s, M):
    """Steps 8-12: the other kinds, each hovered, held and released; the stack walks; a loop back."""
    for step, kind in ((8, "button"), (9, "mini")):
        M.hover(kind)
        hold(s, True)
        held = state(s, kind)
        hold(s, False)
        rel = state(s, kind)
        M.leave(kind)
        yield step, f"{kind}: held English, released ours", english(held) and ours(rel), (held, rel)
    M.hover("other")
    first = state(s, "other")
    hold(s, True)
    held = state(s, "other")
    hold(s, False)
    s.uadd("dj off")
    s.pump(10)
    s.uadd("dj on")
    s.pump(20)
    last = state(s, "other")
    M.leave("other")
    yield 10, "another addon's button: its OnEnter never again, its tip as it was", (
        ours(first) and ours(held) and ours(last) and last["runs"] == 1), (first, held, last)
    walks = list(M.walks())
    yield 11, "SetOwner: the stack once per owner; none again, for a nameplate, for UIParent", (
        walks == [1, 0, 0, 0]), walks
    M.hover("loop")
    M.loopOn = True
    before = state(s, "loop")
    hold(s, True)
    held = state(s, "loop")
    M.loopOn = False
    M.noExec(True)
    hold(s, False)
    gone = state(s, "loop")
    M.noExec(False)
    M.leave("loop")
    yield 12, "an OnEnter back into the redraw runs once; no ExecuteFrameScript: left as it is", (
        ours(before) and english(held) and held["runs"] == before["runs"] + 1 and english(gone)
        and gone["runs"] == held["runs"]), (before, held, gone)


def ours(c):
    return c["shown"] and c["n"] > 0 and c["uk"] == c["n"] and c["title"] and c["boxes"] == 0


def english(c):
    return c["shown"] and c["n"] > 0 and c["en"] == c["n"] and c["title"]


def combat(s, on):
    s.lua.execute(f"HARNESS.combat = {'true' if on else 'false'}")
    if not on:
        s.H.fire("PLAYER_REGEN_ENABLED")
    s.pump(5)


def hold(s, down):
    s.M.key(down)
    s.M.wait(HELD if down else 0.1)
    s.pump(5)


def steps(s):
    """Yields (step, name, ok, detail) in order."""
    M = s.H.djmt
    s.M.wait(4)
    s.pump(10)
    M.make()
    M.hover()
    c = state(s)
    yield 1, "hovered: ours", ours(c), c
    hold(s, True)
    c = state(s)
    yield 2, "held while shown: English", english(c), c
    hold(s, False)
    c = state(s)
    yield 3, "released: ours", ours(c), c
    M.leave()
    hold(s, True)
    M.hover()
    held = state(s)
    hold(s, False)
    rel = state(s)
    yield 4, "hovered while held: English; released: ours", english(held) and ours(rel), (held, rel)
    s.uadd("dj off")
    s.pump(10)
    off = state(s)
    s.uadd("dj on")
    s.pump(20)
    on = state(s)
    yield 5, "off while shown: English; on: ours", english(off) and ours(on), (off, on)
    combat(s, True)
    hold(s, True)
    inside = state(s)
    combat(s, False)
    s.M.wait(1.2)
    s.pump(5)
    after = state(s)
    hold(s, False)
    rel = state(s)
    combat(s, True)
    s.uadd("dj off")
    s.pump(10)
    offin = state(s)
    combat(s, False)
    s.M.wait(1.2)
    s.pump(10)
    offafter = state(s)
    s.uadd("dj on")
    s.pump(20)
    on = state(s)
    yield 6, "combat: held or off leave it; after it English; released, on: ours", (
        ours(inside) and english(after) and ours(rel) and ours(offin) and english(offafter) and ours(on)), (
        inside, after, rel, offin, offafter, on)
    M.leave()
    s.lua.execute("GameTooltip:SetOwner(UIParent) GameTooltip:SetText('Zorp') GameTooltip:Show()")
    hold(s, True)
    hold(s, False)
    other = s.lua.eval("GameTooltip:GetOwner() == UIParent and GameTooltipTextLeft1:GetText() == 'Zorp'")
    s.lua.execute("GameTooltip:Hide()")
    c = state(s)
    yield 7, "left: hidden; another owner's tip untouched", (not c["shown"]) and bool(other), (c, other)
    yield from kind_steps(s, M)
    errs = s.new_errors()
    yield 13, "no Lua errors", not errs, errs


def game(cut=None):
    s, _, box = flow_dj_readback.game(cut)
    # a harness path, not "[string]": the game's own code on the stack would hide the journal's file (U.MadeBy)
    s.lua.eval("function(c, n) return assert(loadstring(c, n))() end")(
        read_text(os.path.join(HERE, "flow_dj_maptip.lua")), "@harness/flow_dj_maptip.lua")
    return s, box


def reach(step, cut=None):
    """(the step passed, the cut was made, the failing steps up to it)."""
    s, box = game(cut)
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
    base = {}
    for name, (f, old, new, step) in MUTANTS.items():
        src = read_text(os.path.join(session.REPO, MODULE, f))
        if src.count(old) != 1:
            check(f"mutant {name}: its fix is in {f} once", False, f"found {src.count(old)} times")
            continue
        if step not in base:
            base[step] = reach(step)
        if not base[step][0]:
            check(f"mutant {name}: the base passes step {step}", False, base[step][2][:3])
            continue
        ok, was, bad = reach(step, (f, old, new))
        check(f"mutant {name}: {f} fix cut, step {step} fails", was and not ok, f"cut={was}; failing: {bad[:3]}")


def run(check, facts=None):
    """The steps in one game, as checks named "maptip <step> ..."."""
    s, _ = game()
    for n, name, ok, detail in steps(s):
        check(f"maptip {n} {name}", ok, "" if ok else detail)
    del s
    gc.collect()


def run_checks(prove=False):
    checks = []

    def check(name, ok, detail=""):
        checks.append(Check("dj maptip: " + name, bool(ok), str(detail)))

    if flow_dj.missing_addons():
        check("addons", True, "SKIP: missing " + ", ".join(flow_dj.missing_addons()))
        return checks
    run(check)
    if prove:
        mutants(check)
    return checks


if __name__ == "__main__":
    cs = run_checks("--prove" in sys.argv)
    for x in cs:
        tag = "SKIP  " if x.detail.startswith("SKIP") else ("PASS  " if x.ok else "FAIL  ")
        print(tag + x.name + (f"  [{x.detail[:400]}]" if x.detail and tag != "PASS  " else ""))
    print(f"{sum(x.ok for x in cs)}/{len(cs)} ok")
    sys.exit(0 if all(x.ok for x in cs) else 1)
