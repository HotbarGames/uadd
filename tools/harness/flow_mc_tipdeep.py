"""UADD_Mastercraft: its rows on an item's tooltip shown by another addon's page, with many tooltip hooks added after
ours (owner's shot, 2026-12-02: on OneForAll's Characters page Mastercraft's rows stayed English). Tooltip.lua
FromMastercraft looked only 12 frames up the stack; each hook added after ours puts frames between Mastercraft's
call and our hook, so its call fell out of sight. Now the first addon file up the stack that is not UADD's decides.

Here debugstack works as the client's does (start, then at most count frames; the harness's own ignores both), so
the depth counts. Steps, on the Mastercraft stand-in with real texts read from the pinned addon:
  * another addon's page shows an item's tooltip; Mastercraft's post-call adds its rows deep down, 8 hooks after
    ours: its rows ours, the item's own line kept;
  * another addon adds the same texts while Mastercraft's frame is lower on the stack (its tooltip refresh): English;
  * Mastercraft's own tooltip at the usual depth: ours.
The harness tooltip keeps no text of its own (it only counts lines), so a line we leave reads "" here.
Mutants (alone: `python3 tools/harness/flow_mc_tipdeep.py --prove`; also from flow_mastercraft.py --prove): each cuts
one part of the fix in memory; its step must fail. The addon and item names here are made up.
"""
import gc
import os
import sys

import session
from loader import lua_str, read_text, txt

HERE = os.path.dirname(os.path.abspath(__file__))

# As the client: level 1 is debugstack's caller; one line per frame, its file only for a file's code.
STACK = r"""
function debugstack(start, n1)
    start, n1 = start or 1, n1 or 12
    local out = {}
    for level = start + 1, start + n1 do
        local info = debug.getinfo(level, "Sl")
        if not info then break end
        local src = info.source or ""
        src = src:sub(1, 1) == "@" and src:sub(2) or "[C]"
        out[#out + 1] = src .. ":" .. tostring(info.currentline or 0) .. ": in function"
    end
    return table.concat(out, "\n") .. "\n"
end
"""

MC = r"""
local function TipDouble(tip, l, r) tip:AddDoubleLine(l, r, 0.6, 0.6, 0.6, 1, 1, 1) end
local function TipLine(tip, t) tip:AddLine(t, 1, 1, 1) end
local function Value(tip, l, r) TipDouble(tip, l, r) end
local function Section(tip, rows)
    for _, row in ipairs(rows) do
        if row[2] then Value(tip, row[1], row[2]) else TipLine(tip, row[1]) end
    end
end
local function AddLines(tip, rows) Section(tip, rows) end
function MCDeepOnItem(tip, rows) pcall(AddLines, tip, rows) end
function MCDeepRefresh(tip, fill) fill(tip) end
"""
PAGE = r"""
function PageDeepItemTip(rows)
    GameTooltip:SetOwner(UIParent, "ANCHOR_RIGHT")
    pcall(function(tip) tip:AddLine("Wobbly Gizmo Hat") MCDeepOnItem(tip, rows) end, GameTooltip)
    GameTooltip:Show()
end
"""
OTHER = r"""
function OtherDeepAdd(tip, rows)
    for _, row in ipairs(rows) do
        if row[2] then tip:AddDoubleLine(row[1], row[2]) else tip:AddLine(row[1]) end
    end
end
"""
LUA = r"""
local H = HARNESS
local M = H.mc
local function Load(code, path) assert(loadstring(code, "@Interface/AddOns/" .. path))() end
function M.deepSetup(mc, page, other)
    Load(mc, "Mastercraft/TipDeep.lua")
    Load(page, "Wobblepage/UI/TipDeep.lua")
    Load(other, "Wobbletip/TipDeep.lua")
    for _ = 1, 8 do          -- hooks added after ours (other modules, other addons): they run beside ours
        hooksecurefunc(GameTooltip, "AddLine", function() end)
        hooksecurefunc(GameTooltip, "AddDoubleLine", function() end)
    end
end
local function Rows(a, b, c) return { { a, "42" }, { b, "7" }, { c } } end
function M.deepRead()
    local out = {}
    for i = 1, GameTooltip:NumLines() do out[#out + 1] = _G["GameTooltipTextLeft" .. i]:GetText() or "" end
    return table.concat(out, "\t")
end
function M.deepItem(a, b, c) GameTooltip:Hide() PageDeepItemTip(Rows(a, b, c)) M.wait(0.1) end
function M.deepOther(a, b, c)
    GameTooltip:Hide()
    GameTooltip:SetOwner(UIParent, "ANCHOR_NONE")
    MCDeepRefresh(GameTooltip, function(tip) OtherDeepAdd(tip, Rows(a, b, c)) end)
    GameTooltip:Show()
    M.wait(0.1)
end
function M.deepOwn(a, b, c)
    GameTooltip:Hide()
    M.S().Tip(a, "42")
    M.S().TipAdd(c)
    GameTooltip:Show()
    M.wait(0.1)
end
"""

# name: (file in UADD_Mastercraft, the fix's text, what replaces it, the step that must fail)
MUTANTS = {
    "depth": ("Tooltip.lua", "pcall(debugstack, 2, 80, 0)", "pcall(debugstack, 2, 12, 0)",
              "an item's tooltip on another addon's page"),
    "first": ("Tooltip.lua", 'if name:sub(1, 4) ~= "UADD" then return name == "Mastercraft" end',
              'if name == "Mastercraft" then return true end', "another addon's lines under Mastercraft's frame"),
    "uaddskip": ("Tooltip.lua", 'if name:sub(1, 4) ~= "UADD" then', "if true then",
                 "an item's tooltip on another addon's page"),
}


def _pre(cut):
    import flow_mc_hold
    hold = flow_mc_hold._pre(cut)

    def pre(c):
        hold(c)
        c.lua.execute(STACK)
    return pre


def steps(check, F, p, cut=None):
    """All steps on one game; with cut (file, old, new): that fix cut in memory. Returns whether it was cut."""
    c, M = F._game([F._stand_in(), F._addon("UADD"), F._addon(F.MODULE)], "enUS", p, _pre(cut))
    c.lua.execute(LUA)
    M.deepSetup(MC, PAGE, OTHER)
    en = [p["tip2"], p["tip3"], p["tip"]]
    uk = [F._want(M, e) for e in en]
    args = [lua_str(e) for e in en]
    M.deepItem(*args)
    got = txt(M.deepRead()).split("\t")
    check("an item's tooltip on another addon's page, 8 hooks after ours: Mastercraft's rows ours, the item's kept",
          got == [""] + uk and all(uk), got)
    M.deepOther(*args)
    got = txt(M.deepRead()).split("\t")
    check("another addon's lines under Mastercraft's frame (its tooltip refresh): their English",
          got == [""] * len(en), got)
    M.deepOwn(*args)
    got = txt(M.deepRead()).split("\t")
    check("Mastercraft's own tooltip, 8 hooks after ours: ours", got == [uk[0], uk[2]], got)
    boxes = session.cyr_boxes(c)
    check("deep tooltip steps: no boxes", not boxes, boxes[:3])
    errs = c.errors()
    check("deep tooltip steps: no Lua errors", not errs, "; ".join(f"{w}: {m[:160]}" for w, m, _ in errs[:3]))
    was = bool(c.H.mccut.wasCut) if cut else False
    del c, M
    gc.collect()
    return was


def run(check, F, src):
    exact, temps = F.shipped()
    p = F.picks(src, exact, temps)
    if not p:
        check("deep tooltip: real texts read from the pinned Mastercraft", False, len(src))
        return None
    steps(check, F, p)
    return p


def mutants(check, F, src):
    exact, temps = F.shipped()
    p = F.picks(src, exact, temps)
    if not p:
        check("deep tooltip mutants: real texts read from the pinned Mastercraft", False, len(src))
        return
    for name, (f, old, new, step) in MUTANTS.items():
        n = read_text(os.path.join(session.REPO, F.MODULE, f)).count(old)
        if n != 1:
            check(f"mutant deep-{name}: its fix is in {f} once", False, f"found {n} times")
            continue
        got = []
        was = steps(lambda what, ok, detail="": got.append((what, ok)), F, p, (f, old, new))
        bad = [w for w, ok in got if not ok]
        check(f"mutant deep-{name}: {f} fix cut, '{step}' fails", was and any(step in w for w in bad),
              f"cut={was}; failed: {bad}")


if __name__ == "__main__":       # alone: python3 tools/harness/flow_mc_tipdeep.py [--prove]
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
