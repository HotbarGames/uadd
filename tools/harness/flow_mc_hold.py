"""UADD_Mastercraft: the hold key, off and on while a tooltip with our lines shows (owner's report, 2026-12-02:
Shift did not switch Mastercraft's step tooltip to English). docs/LESSONS8.md, lesson 32 again.

Steps, on the Mastercraft stand-in (flow_mastercraft.py's game, real texts read from the pinned addon):
  * shown: each line of ours in UADD's font;
  * key down: each line its exact English, still in UADD's font (owner, 2026-11-27), no boxes; a line Mastercraft
    adds then keeps ours their font; key up: our Ukrainian again;
  * a tooltip shown while the key is held stays English; let go: ours on it;
  * "/uadd mastercraft off" on a shown tooltip, also while held: its exact English in its own font, still so after
    the release; "on" and a new tooltip: ours again;
  * held, a line's font put back by the addon: on release it stays English (never boxes); a tooltip cleared and
    filled by the game while held: its lines stay English on release;
  * a Pick Pocket row (made-up route answers): both sides switch together; one side's font gone while held: the
    whole row stays English on release; shown while held: both ours on release.
Mutants (run alone with `python3 tools/harness/flow_mc_hold.py --prove`, or from flow_mastercraft.py --prove): each
cuts one part of the fix in the module's files in memory; its step must fail.
"""
import gc
import os
import sys

import session
from loader import lua_str, read_text, txt

HERE = os.path.dirname(os.path.abspath(__file__))

LUA = r"""
local H = HARNESS
local M = H.mc
local tip = GameTooltip
local SIDES = { { 1, "Left" }, { 1, "Right" }, { 2, "Left" } }
local own = {}
local function Side(s) return _G["GameTooltipText" .. s[2] .. s[1]] end
function M.holdBase()                     -- each line's own font object, before any tooltip of ours
    for i, s in ipairs(SIDES) do own[i] = Side(s):GetFontObject() end
end
function M.holdShow(a, b, c)              -- a step tooltip of Mastercraft's: a double line, then a line
    M.S().Tip(a, b)
    M.S().TipAdd(c)
    tip:Show()
    M.wait(0.1)
end
function M.holdAdd(text) M.S().TipAdd(text) tip:Show() M.wait(0.1) end
-- Each side: its text, then "cyr" (UADD's Cyrillic font), "own" (its own font object) or "other".
function M.holdRead()
    local out = {}
    for i, s in ipairs(SIDES) do
        local fs = Side(s)
        out[#out + 1] = fs:GetText() or ""
        out[#out + 1] = UADD.IsCyrFont((fs:GetFont())) and "cyr" or (fs:GetFontObject() == own[i] and "own" or "other")
    end
    return table.concat(out, "\t")
end
function M.holdHide() tip:Hide() M.wait(0.1) end
-- The addon's own font object put back on one side (its own code, a skin): our font is gone from that line.
function M.holdReset(i) Side(SIDES[i]):SetFontObject(own[i]) end
-- The same texts filled by the game or another addon (not Mastercraft's code): never ours.
function M.holdGame(a, b, c)
    tip:SetOwner(UIParent, "ANCHOR_NONE")
    tip:AddDoubleLine(a, b)
    tip:AddLine(c)
    tip:Show()
    M.wait(0.1)
end
"""

# name: (file in UADD_Mastercraft, the fix's text, what replaces it, the step that must fail)
MUTANTS = {
    "sync": ("Module.lua", "        U.SafeCall(ns.Tooltip.Sync)", "",
             "hold key down on a shown tooltip"),
    "pending": ("Tooltip.lua", "        pending[tip][fs] = { en = en, uk = uk }\n", "",
                "let go: ours on it"),
    "offenglish": ("TooltipHold.lua", "            if pcall(fs.SetText, fs, en) then t = en end", "",
                   "off on a shown tooltip"),
    "addheld": ("TooltipHold.lua", "local held = how == \"add\" and U.originalShown and", "local held = false and",
                "a line Mastercraft adds while held"),
    "ours": ("TooltipHold.lua", "        if not (okf and ours) then return nil end", "",
             "a line whose font the addon reset while held"),
    "pendclear": ("TooltipHold.lua", "    if how ~= \"add\" then pending[tip] = nil end", "",
                  "cleared and filled by the game while held"),
    "mate": ("Tooltip.lua", "if ok and both then mate[lf], mate[rf] = rf, lf end", "",
             "a held Pick Pocket row, one side's font gone"),
}


def _read(M):
    parts = txt(M.holdRead()).split("\t")
    return [(parts[i], parts[i + 1]) for i in range(0, len(parts) - 1, 2)]


def _pre(cut):
    import mc_prove

    def pre(c):
        c.lua.execute(read_text(os.path.join(HERE, "flow_mc_code.lua")))     # C.names: made-up route answers
        if not cut:
            return
        c.lua.execute(mc_prove.CUT_LUA)
        c.H.mccut.addon = "UADD_Mastercraft"
        c.H.mccut.file, c.H.mccut.old, c.H.mccut.new = map(lua_str, cut[:3])
        c.H.boxQuiet = True                  # a mutant's boxes are wanted here, not in the segment's check
    return pre


def _more(check, c, M, show, ours, held, theirs):
    """Held, a line's font reset; cleared and filled by the game while held; a Pick Pocket row (its two sides
    switch together; one side's font gone on release: both English). Starts with a tooltip shown, not held."""
    from flow_mc_missed import NPC, NPC_UK
    from flow_mc_pick import PICK, PICK_UK
    M.holdShow(*show)
    M.key(True)
    M.holdReset(3)
    M.key(False)
    got, boxes = _read(M), session.cyr_boxes(c)
    check("a line whose font the addon reset while held, let go: it stays its English in its own font, no boxes",
          got == ours[:2] + [(held[2][0], "own")] and not boxes, (got, boxes[:3]))
    M.key(True)
    M.holdShow(*show)
    M.holdGame(*show)
    M.key(False)
    got = _read(M)
    check("cleared and filled by the game while held, let go: the game's lines stay English", got == theirs, got)
    C = c.H.mcCode
    C.names(lua_str(PICK), lua_str(PICK_UK), lua_str("Spell"))
    C.names(lua_str(NPC), lua_str(NPC_UK), lua_str("Npc"))
    row = [lua_str(PICK), lua_str(f"{NPC} 31%"), show[2]]
    en = [(PICK, "cyr"), (f"{NPC} 31%", "cyr"), held[2]]
    uk = [(PICK_UK, "cyr"), (f"{NPC_UK} 31%", "cyr"), ours[2]]
    M.holdShow(*row)
    got = _read(M)
    check("a Pick Pocket row: both sides ours", got == uk, got)
    M.key(True)
    got = _read(M)
    check("a Pick Pocket row, key down: both sides English in our font", got == en, got)
    M.holdReset(2)
    M.key(False)
    got, boxes = _read(M), session.cyr_boxes(c)
    check("a held Pick Pocket row, one side's font gone, let go: the whole row English, no boxes",
          got == [en[0], (en[1][0], "own"), uk[2]] and not boxes, (got, boxes[:3]))
    M.holdHide()
    M.key(True)
    M.holdShow(*row)
    got = _read(M)
    check("a Pick Pocket row shown while held: both sides English", [t for t, _ in got] == [t for t, _ in en], got)
    M.key(False)
    got = _read(M)
    check("a Pick Pocket row shown while held, let go: both sides ours", got == uk, got)


def steps(check, F, p, cut=None):
    """All steps on one game; with cut (file, old, new): that fix cut in memory. Returns whether it was cut."""
    c, M = F._game([F._stand_in(), F._addon("UADD"), F._addon(F.MODULE)], "enUS", p, _pre(cut))
    c.lua.execute(LUA)
    en = [p["tip2"], p["tip3"], p["tip"]]
    uk = [F._want(M, e) for e in en]
    ours = [(u, "cyr") for u in uk]
    held = [(e, "cyr") for e in en]
    theirs = [(e, "own") for e in en]
    show = [lua_str(e) for e in en]
    M.holdBase()
    M.holdShow(*show)
    got = _read(M)
    check("hold: shown tooltip, each line of ours in our font", got == ours and all(uk), got)
    M.key(True)
    got, boxes = _read(M), session.cyr_boxes(c)
    check("hold key down on a shown tooltip: each line its exact English, in UADD's font, no boxes",
          got == held and not boxes, (got, boxes[:3]))
    M.holdAdd(lua_str(F.UNKNOWN))
    got, boxes = _read(M), session.cyr_boxes(c)
    check("a line Mastercraft adds while held: our lines keep UADD's font, English", got == held and not boxes,
          (got, boxes[:3]))
    M.key(False)
    got = _read(M)
    check("hold key up on a shown tooltip: our Ukrainian again, in our font", got == ours, got)
    M.holdHide()
    M.key(True)
    M.holdShow(*show)
    got, boxes = _read(M), session.cyr_boxes(c)
    check("tooltip shown while held: each line its exact English, no boxes",
          [t for t, _ in got] == en and not boxes, (got, boxes[:3]))
    M.key(False)
    got = _read(M)
    check("tooltip shown while held, let go: ours on it, in our font", got == ours, got)
    M.uadd("mastercraft off")
    got = _read(M)
    check("/uadd mastercraft off on a shown tooltip: its exact English in its own font", got == theirs, got)
    M.uadd("mastercraft on")
    M.holdShow(*show)
    got = _read(M)
    check("/uadd mastercraft on, a new tooltip: ours again", got == ours, got)
    M.key(True)
    M.uadd("mastercraft off")
    got, boxes = _read(M), session.cyr_boxes(c)
    check("/uadd mastercraft off while held, tooltip shown: its exact English in its own font, no boxes",
          got == theirs and not boxes, (got, boxes[:3]))
    M.key(False)
    got = _read(M)
    check("off while held, let go: still its exact English in its own font", got == theirs, got)
    M.uadd("mastercraft on")
    _more(check, c, M, show, ours, held, theirs)
    errs = c.errors()
    check("hold steps: no Lua errors", not errs, "; ".join(f"{w}: {m[:160]}" for w, m, _ in errs[:3]))
    was = bool(c.H.mccut.wasCut) if cut else False
    del c, M
    gc.collect()
    return was


def run(check, F, src):
    exact, temps = F.shipped()
    p = F.picks(src, exact, temps)
    if not p:
        check("hold: real texts read from the pinned Mastercraft", False, len(src))
        return None
    steps(check, F, p)
    return p


def mutants(check, F, src):
    exact, temps = F.shipped()
    p = F.picks(src, exact, temps)
    if not p:
        check("hold mutants: real texts read from the pinned Mastercraft", False, len(src))
        return
    for name, (f, old, new, step) in MUTANTS.items():
        n = read_text(os.path.join(session.REPO, F.MODULE, f)).count(old)
        if n != 1:
            check(f"mutant hold-{name}: its fix is in {f} once", False, f"found {n} times")
            continue
        got = []
        was = steps(lambda what, ok, detail="": got.append((what, ok)), F, p, (f, old, new))
        bad = [w for w, ok in got if not ok]
        check(f"mutant hold-{name}: {f} fix cut, '{step}' fails", was and any(step in w for w in bad),
              f"cut={was}; failed: {bad}")


if __name__ == "__main__":       # alone: python3 tools/harness/flow_mc_hold.py [--prove]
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
