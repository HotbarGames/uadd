"""The --prove cuts of flow_mc_lang.py: each is a module file with one fix taken out, in memory only."""
import os

import flow_mastercraft as F
import session

LANG = os.path.join(session.REPO, F.MODULE, "Language.lua")
SCREEN = os.path.join(session.REPO, F.MODULE, "Screen.lua")
CODES = os.path.join(session.REPO, F.MODULE, "LangCodes.lua")
ROW = os.path.join(session.REPO, F.MODULE, "LangRow.lua")


def _replace(*pairs):
    """Language.lua with each (old, new) replaced: replace(old, new[, old2, new2 ...])."""
    with open(LANG, encoding="utf-8") as f:
        text = f.read()
    for old, new in zip(pairs[::2], pairs[1::2]):
        assert old in text, old
        text = text.replace(old, new)
    return os.path.basename(LANG), text


def _edit(path, pairs):
    """That module file with each (old, new) replaced."""
    with open(path, encoding="utf-8") as f:
        name, text = os.path.basename(path), f.read()
    for old, new in pairs:
        assert old in text, old
        text = text.replace(old, new)
    return name, text


def _screen(*pairs):
    """Screen.lua with each (old, new) replaced."""
    return _edit(SCREEN, pairs)


def _codes(*pairs):
    """LangCodes.lua (which language Mastercraft draws in) with each (old, new) replaced."""
    return _edit(CODES, pairs)


# Screen.lua's Restore as it was: its English always put back with the game's setter.
OLD_RESTORE = (('local still = type(wrote) == "string" and type(raw) == "string" and U.Plain(fs:GetText()) == wrote',
                'local still = type(raw) == "string"'),
               ("if not ns.Lang or ns.Lang.MastercraftEnglish() then", "if true then"))


def proofs():
    """(step, (file, its text with that step's fix taken out))."""
    return [
        ("mcl 7", _screen(*OLD_RESTORE)),
        ("mcl 8", _screen(OLD_RESTORE[1])),
        ("mcl 1", _replace('pcall(self.HookScript, self, "OnShow", OnShow)', "local _ = OnShow")),
        ("mcl 1", _replace("    if Add(menu, rows, en) then L.Redraw() end\n", "")),
        # the list made on the first click (2.4.2): no hook on that click; the button not painted by us at once
        ("mcl 11", _replace('    b:HookScript("OnClick", Safe(function() Adopt(b) end))', "")),
        ("mcl 11", _replace("    pcall(b.Paint, b)\n    -- its codes", "    -- its codes")),
        ("mcl 12", _edit(ROW, [("top:SetColorTexture(L.FLAG_TOP", "top:SetColorTexture(L.FLAG_BOTTOM")])),
        ("mcl 12", _edit(ROW, [("bottom:SetSize(fw, fh / 2)", "bottom:SetSize(fw, fh)")])),
        # our name left in the game's font (boxes on an English client); its font not read back
        ("mcl 12", _edit(ROW, [("    local ok, took = pcall(U.CyrOnLocked, fs)\n", "    local ok, took = true, true\n")])),
        ("mcl 16", _edit(ROW, [("if ok and took and U.IsCyrFont((fs:GetFont())) then", "if true then")])),
        ("mcl 13", _replace('    db.choice = "uk"\n', "    db.choice = nil\n")),
        # a pick refused in combat (a guard the list does not need: none of it is protected)
        ("mcl 14", _replace("local function Pick(menu, en)\n",
                            "local function Pick(menu, en)\n    if InCombatLockdown() then return end\n")),
        ("mcl 15", _replace("    Adopt(b)                                                  -- a list made", "    -- ")),
        # (its rows' PreClick and L.Check both see another language picked: both taken out)
        ("mcl 2", _replace('for _, r in ipairs(rows) do r:HookScript("PreClick", Guard(Other)) end', "",
                           'if db and db.choice ~= "other" and sure and lang ~= "en" then', "if false then")),
        ("mcl 3", _replace('local ok = pcall(fn, en, "LeftButton", false)', "local ok = true")),
        ("mcl 4", _replace("    if ns.Begin then ns.Begin() end\n    L.Redraw()",
                           '    MastercraftDB.settings.lang = "uk"\n    if ns.Begin then ns.Begin() end\n    L.Redraw()')),
        ("mcl 5", _replace('        if r.code == "uk" then return end', "", "    if not en then return end\n", "")),
        ("mcl 6", _codes(('db.choice ~= "other" and L.MastercraftEnglish()', 'db.choice == "uk" and L.MastercraftEnglish()'))),
        ("mcl 9", _codes(("    local k = Known()\n", "    local k = nil\n"),
                         ("if not k and drawnFor == lang then", "if false then"))),
        # before the first click only the button's own code tells (2.4.2)
        ("mcl 9", _replace("L.Drawn(x.code:GetText()) ", "")),
        # (no proof for mcl 10: its stand-in's own SetText for German sets its own font, so End unforced
        # passes too; the forced End is kept for strings and tooltip lines whose font it does not set)
    ]
