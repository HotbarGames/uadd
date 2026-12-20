"""UADD_Mastercraft: the owner's shots of 2026-12-16, on the stand-in (tools/harness/mastercraft), in a game of their own.

  tt     a material's source tooltip (its magnifier on a recipe's reagent row): the title, the item's
         name in Mastercraft's gold, through the Item route (TipTitle.lua); a name no source has, a "not now",
         another addon's gold line and a line of another colour stay as they are; the hold key and off give its
         English back; its Ukrainian kept by text for refills (lesson 53), never a "no"; a colour or line
         count the client keeps secret leaves it English with no error (lesson 98 again, 2026-12-20).
  share  the recipe card's share button (the game's own button, Share.lua): one short word of ours, no longer
         than its English, in our font; the hold key and off give its English back. As the real one (2026-12-20,
         lesson 104 again): the card is a named window made after login, the button is made from a template a
         second later, and its label passes no CreateFontString hook (H.quietTemplates), so only Find.lua's
         new-frame watch reaches it.
  mat    the recipe card's cost line with "(you paid)" in its first slot (Glue.lua Paid; the slot a value now,
         tools/mc_rules.py): whole Ukrainian, or whole English when the brackets are not ours.
The item names are made up; the button's English is read from the installed Mastercraft by its key.
Mutants (alone: `python3 tools/harness/flow_mc_shot1216.py --prove`; also from flow_mastercraft.py --prove): each
cuts one part of a fix in memory; its step must fail.
"""
import gc
import sys

from loader import lua_str, txt

ITEM, ITEM_UK, NONE = "Wobbly Gizmo Thread", "Хитка нитка", "Quaxy Gizmo Dust"
LATE = "Wobbly Gizmo Cord"
SHARE_KEY = "15:6c42ece1"
SILVER = "73|TInterface\\MoneyFrame\\UI-SilverIcon:0:0:2:0|t"
GOLD = "1|TInterface\\MoneyFrame\\UI-GoldIcon:0:0:2:0|t 20|TInterface\\MoneyFrame\\UI-SilverIcon:0:0:2:0|t"

LUA = r"""
local H = HARNESS
local M = H.mc
local function L1() return GameTooltipTextLeft1 end
function M.ttShow(name, other, r, g, b)
    GameTooltip:Hide()
    L1():SetText("")
    if other then
        GameTooltip:SetOwner(UIParent, "ANCHOR_RIGHT")
        GameTooltip:AddLine(name, 1, 0.82, 0.25)
        GameTooltip:Show()
    else
        M.S().WhereTip(name, nil, r, g, b)
    end
    M.wait(0.1)
    return M.ttRead()
end
function M.ttRead() return L1():GetText() or "", UADD.IsCyrFont((L1():GetFont())) and true or false end
function M.ttKept(en) return HARNESS.ns.UADD_Mastercraft.Tooltip.TitleMemo.Get(en) or "" end
-- The client's secret numbers (lesson 98 again, UADD 1.6.2, 2026-12-20): a tooltip line's colour, and the line
-- count, handed over as secret. type() still says "number" there (the owner's error was arithmetic, past the
-- type test), so while a step runs, type() says "number" for the harness's secret value too; any sum, compare,
-- `..` on it throws (H.SecretValue). n gold lines with a secret colour, then one with a secret line count.
-- Returns: the title's text after each, whether the module is still on, and the errors of ours raised meanwhile.
function M.ttSecret(name, n)
    local rawtype, tip = type, GameTooltip
    local before = #H.errorList()
    type = function(v)
        if rawtype(v) == "table" and issecretvalue(v) then return "number" end
        return rawtype(v)
    end
    local ok, err = pcall(function()
        for _ = 1, n do
            tip:Hide()
            L1():SetText("")
            tip:SetOwner(UIParent, "ANCHOR_RIGHT")
            tip:AddLine(name, H.SecretValue(), 0.82, 0.25)
            tip:AddLine(name, 1, H.SecretValue(), 0.25)
            tip:AddLine(name, 1, 0.82, H.SecretValue())
            tip:Show()
        end
    end)
    local colour = L1():GetText() or ""
    tip:Hide()
    L1():SetText("")
    rawset(tip, "NumLines", function() return H.SecretValue() end)
    local ok2, err2 = pcall(M.S().WhereTip, name)
    rawset(tip, "NumLines", nil)
    local count = L1():GetText() or ""
    type = rawtype
    local mine = {}
    local errs = H.errorList()
    for i = before + 1, #errs do
        local e = errs[i]
        local s = tostring(e.where) .. " " .. tostring(e.msg)
        if s:find("UADD_Mastercraft", 1, true) then mine[#mine + 1] = s end
    end
    if not ok then mine[#mine + 1] = tostring(err) end
    if not ok2 then mine[#mine + 1] = tostring(err2) end
    return colour, count, not UADD.IsTurnedOff("mastercraft"), table.concat(mine, " | ")
end
-- The card first, the button a second later (a later event), its label as the client makes a template's.
function M.shareMake(en)
    H.quietTemplates = true
    M.S().RecipePanel()
    M.wait(1)
    M.S().ShareButton(en)
    H.quietTemplates = nil
    M.wait(1)
    return M.shareRead()
end
function M.shareRead()
    local fs = M.S().share.label
    return fs:GetText() or "", UADD.IsCyrFont((fs:GetFont())) and true or false
end
"""

# name: (file in UADD_Mastercraft, the fix's text, what replaces it, the step that must fail)
MUTANTS = {
    "tt-put": ("TipTitle.lua", "    T.inner.Put(tip, fs, ua, text)\n", "    local _ = ua\n", "tt 1"),
    "tt-source": ("TipTitle.lua", "    if not T.inner.From() then return end\n", "", "tt 4"),
    "tt-gold": ("TipTitle.lua", "if not ns.On() or not Gold(r, g, b) then return end", "if not ns.On() then return end",
                "tt 5"),
    "tt-memo": ("TipTitle.lua", "        memo.Put(text, ua)\n", "", "tt 8"),
    # the owner's line of 1.6.2 back: a sum on the colour before asking if it is secret
    "tt-secret": ("TipTitle.lua", "    if U.Secret(r) or math.abs(r - 1) >= 0.005 then return false end\n"
                  "    if U.Secret(g) or U.Secret(b) then return false end\n",
                  "    if math.abs(r - 1) >= 0.005 then return false end\n", "tt 9"),
    "tt-count": ("TipTitle.lua", "    if not name or type(n) ~= \"number\" or U.Secret(n) then return end\n",
                 "    if not name then return end\n", "tt 9"),
    "share-look": ("Share.lua", "    if type(f) == \"table\" then Share(f) end\n", "", "share 1"),
    "share-short": ("Share.lua", "if t == en then return SHARE, false end", "local _ = t", "share 1"),
    # the owner's shot of 2026-12-20 (lesson 104 again): a card made after login, its template button made later
    "share-frame": ("Find.lua", "    U.OnNewFrame(OnNewFrame)\n", "", "share 1"),
    "share-root": ("Find.lua", "        if n and ROOT_SET[n] then key = n end\n", "", "share 1"),
    "share-late": ("Find.lua", "    if parent ~= nil and rooted[parent] then\n        key = parent\n    elseif name ~= nil then",
                   "    if name ~= nil then", "share 1"),
    "mat-paid": ("Glue.lua", "or Step(s) or Paid(s)", "or Step(s)", "mat 1"),
    "mat-sort": ("data/text13.lua", '"33:3abb9270", len = { 10, 19, 0 }, hash = { "0e1ff567", "a661961e", "00001505" }, '
                 'kinds = { "s", "s" }, uk = { "Матеріали ", 1, "  -  торговець платить ", 2 }, sort = { "v", "v" }',
                 '"33:3abb9270", len = { 10, 19, 0 }, hash = { "0e1ff567", "a661961e", "00001505" }, '
                 'kinds = { "s", "s" }, uk = { "Матеріали ", 1, "  -  торговець платить ", 2 }, sort = { "n", "v" }',
                 "mat 1"),
}


def _share_en(F):
    from flow_mc_sources import code_label
    return code_label(F.addon_dir(), SHARE_KEY)


def steps(check, F, cut=None):
    """All steps on one game; with cut (file, old, new): that fix cut in memory. Returns whether it was cut."""
    import flow_mc_hold
    c, M = F._game([F._stand_in(), F._addon("UADD"), F._addon(F.MODULE)], "enUS", None, flow_mc_hold._pre(cut))
    c.lua.execute(LUA)
    C = c.H.mcCode
    C.names(lua_str(ITEM), lua_str(ITEM_UK), lua_str("Item"))
    cyr = lambda s: any("Ѐ" <= ch <= "ӿ" for ch in s)

    def tt(*a):
        t, f = M.ttShow(*a)
        return txt(t), bool(f)
    got = tt(lua_str(ITEM))
    check("tt 1 a material's tooltip: its gold title through the Item route, in our font", got == (ITEM_UK, True), got)
    got = tt(lua_str(NONE))
    check("tt 2 a name no source has: the title as it was", not cyr(got[0]), got)
    kept = (txt(M.ttKept(lua_str(ITEM))), txt(M.ttKept(lua_str(NONE))))
    check("tt 8 refills (lesson 53): ours kept by its text, a 'no' never kept (it may be a 'not now')",
          kept == (ITEM_UK, ""), kept)
    # a name not asked before (a name answered once stays answered in the game; its Ukrainian is kept, lesson 53)
    C.names(lua_str(LATE), lua_str(ITEM_UK), lua_str("Item"))
    C.hold(lua_str(LATE), True)
    got = tt(lua_str(LATE))
    C.hold(lua_str(LATE), False)
    check("tt 3 a source says not now: the title as it was", not cyr(got[0]), got)
    got = tt(lua_str(ITEM), True)
    check("tt 4 another addon's gold line with the same name: as it was", not cyr(got[0]), got)
    got = tt(lua_str(ITEM), False, 1, 1, 1)
    check("tt 5 Mastercraft's line in another colour: as it was (only its gold title is a name)", not cyr(got[0]), got)
    tt(lua_str(ITEM))
    M.key(True)
    held = txt(M.ttRead()[0])
    M.key(False)
    back = txt(M.ttRead()[0])
    check("tt 6 the hold key on the shown title: its English, then ours on release", held == ITEM and back == ITEM_UK,
          (held, back))
    M.uadd("mastercraft off")
    off = txt(M.ttRead()[0])
    M.uadd("mastercraft on")
    check("tt 7 off: the title's English back", off == ITEM, off)
    colour, count, alive, errs = M.ttSecret(lua_str(ITEM), 6)
    got = (txt(colour), txt(count), bool(alive), txt(errs))
    check("tt 9 secret numbers (lesson 98 again): a secret colour or line count leaves the title English, "
          "no error, the module stays on", not cyr(got[0]) and not cyr(got[1]) and got[2:] == (True, ""), got)
    got = tt(lua_str(ITEM))
    check("tt 10 after the secret numbers: the gold title ours again", got == (ITEM_UK, True), got)

    en = _share_en(F)
    if not en:
        check("share: its English read from the installed Mastercraft by its key", False, SHARE_KEY)
    else:
        t, f = M.shareMake(lua_str(en))
        t = txt(t)
        check("share 1 its share button: one word of ours, no longer than its English, in our font",
              cyr(t) and f and len(t) <= len(en) and " " not in t, (t, f))
        M.key(True)
        held = txt(M.shareRead()[0])
        M.key(False)
        back = txt(M.shareRead()[0])
        M.uadd("mastercraft off")
        off, off_font = M.shareRead()
        M.uadd("mastercraft on")
        check("share 2 hold key: its English, ours on release; off: its English in its own font",
              held == en and back == t and txt(off) == en and not off_font, (held, back, txt(off), off_font))

    line = f"Materials {SILVER} (you paid)  -  a vendor pays {GOLD}"
    got = txt(M.uk(lua_str(line)) or "")
    check("mat 1 the cost line with (you paid): whole Ukrainian, the money as it was",
          cyr(got) and SILVER in got and GOLD in got and "Materials" not in got and "paid" not in got, got)
    odd = f"Materials {SILVER} (wobbly gizmo)  -  a vendor pays {GOLD}"
    got = txt(M.uk(lua_str(odd)) or "")
    check("mat 2 brackets that are not ours: the whole line English", got == "", got)
    errs = c.errors()
    check("shot 2026-12-16 steps: no Lua errors", not errs, "; ".join(f"{w}: {m[:160]}" for w, m, _ in errs[:3]))
    was = bool(c.H.mccut.wasCut) if cut else False
    del c, M
    gc.collect()
    return was


def run(check, F, src=None):
    steps(check, F)


def mutants(check, F, src=None):
    import os
    import session
    from loader import read_text
    for name, (f, old, new, step) in MUTANTS.items():
        n = read_text(os.path.join(session.REPO, F.MODULE, f)).count(old.encode("utf-8").decode("latin-1"))
        if n != 1:
            check(f"mutant {name}: its fix is in {f} once", False, f"found {n} times")
            continue
        got = []
        # (the game reads a TOC path with either slash: the file's own name matches both)
        was = steps(lambda what, ok, detail="": got.append((what, ok)), F, (os.path.basename(f), old, new))
        bad = [w for w, ok in got if not ok]
        check(f"mutant {name}: {f} fix cut, '{step}' fails", was and any(w.startswith(step) for w in bad),
              f"cut={was}; failed: {bad}")


if __name__ == "__main__":       # alone: python3 tools/harness/flow_mc_shot1216.py [--prove]
    import flow_mastercraft as F
    out = []

    def check(name, ok, detail=""):
        out.append((name, bool(ok), str(detail)))
    run(check, F)
    if "--prove" in sys.argv:
        mutants(check, F)
    for name, ok, detail in out:
        print(("ok    " if ok else "FAIL  ") + name + ("" if ok else f"  [{detail[:300]}]"))
    sys.exit(0 if all(ok for _, ok, _ in out) else 1)
