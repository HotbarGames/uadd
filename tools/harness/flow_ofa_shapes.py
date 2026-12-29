"""flow_ofa.py's checks that the pinned OneForAll code still builds what its steps feed (lesson 60): step 13's BiS
rows (QoL/Tooltips.lua), step 29's labels on game frames (MapButton.lua, QoLExtras.lua) and step 32's tooltip lines."""
import os

from loader import read_text

# Step 13 feeds its BiS rows in these shapes (lesson 60: from the pinned code): QoL.BisLines, 6.7.1.
BIS_SHAPES = ('L["BiS"] .. "  " .. FLT.DOT .. "  " .. label', 'string.format(L["%s - all specs"], cname)',
              '(L[e[2]] .. " " .. cname)', 'names[e[1]] or e[1]')


def bis_shapes(check):
    name = "13 its BiS rows are built as the flow feeds them (the pinned QoL/Tooltips.lua)"
    try:
        import ofa_source
        path = os.path.join(ofa_source.addon_dir(), "QoL", "Tooltips.lua")   # QoL.lua until 6.23.0
    except Exception as e:  # noqa: BLE001
        return check(name, None, f"SKIP: OneForAll not found ({type(e).__name__})")
    if not os.path.isfile(path):
        return check(name, None, "SKIP: OneForAll is not installed (no QoL/Tooltips.lua)")
    code = read_text(path)
    missing = [s for s in BIS_SHAPES if s not in code]
    check(name, not missing, f"not in QoL/Tooltips.lua any more: {missing}")


# Step 34 builds its 6.23.0 surfaces in these shapes (lesson 60: from the pinned code; SetWords.lua, Born.lua).
SET_SHAPES = {
    "QoL/Tooltips.lua": ('tt:AddLine("|cffffd100" .. L["Set:"] .. "|r " .. names, 1, 1, 1, true)',),
    "QoL/SetGuard.lua": ('note = CreateFrame("Frame", nil, UIParent); note:SetFrameStrata("FULLSCREEN_DIALOG"); '
                         'note:SetWidth(320)',
                         'string.format(L["This item is in your gear set: %s"], names)',
                         'f.text:GetText() == offerText and "ours" or "other"',
                         'string.format(L["Sold from your gear set: %s. Buy it back?"], table.concat(offer, ", "))'),
    "UI/GearSwitch.lua": ('head:SetText(L["Gear Sets"] .. " - " .. L["Auto switch"])', "win.rows[i] = r",
                          'r.set:SetLabel(cur and cur.set or ("|cff9a9a9a" .. L["Off"] .. "|r"))',
                          '(off and ("\\n|cff9a9a9a" .. L["Not learned yet"] .. "|r") or "")', "function GS.Toggle()"),
    "UI/Widgets.lua": ("f.text:SetText(text); f.yes:SetLabel(",),
}


def set_shapes(check):
    name = "34 its 6.23.0 texts are built as the flow builds them (the pinned SetGuard, GearSwitch, Tooltips, Widgets)"
    try:
        import ofa_source
        root = ofa_source.addon_dir()
    except Exception as e:  # noqa: BLE001
        return check(name, None, f"SKIP: OneForAll not found ({type(e).__name__})")
    missing = []
    for f, shapes in SET_SHAPES.items():
        path = os.path.join(root, *f.split("/"))
        if not os.path.isfile(path):
            return check(name, None, f"SKIP: OneForAll is not installed (no {f})")
        code = read_text(path)
        missing += [f"{f}: {s}" for s in shapes if s not in code]
    check(name, not missing, f"not in the addon any more: {missing}")


# Step 31's buttons are the pinned GoldButton itself, not a copy of it: a stand-in once had a field the real one lacks,
# so our fix ran only there (2026-12-28). Its plate, its colours and its pictures are left out.
GOLD_LUA = """
local ASSET_ROOT, MapIcon = "", nil
local FLT = { SetTex = function() end, Desat = function() end, TextC = function(...) return ... end,
    NewFS = function(p, ...) return p:CreateFontString(...) end }
local function Plate() return {} end
%s
HARNESS.ofaGold = GoldButton
"""


def gold_code():
    """The pinned UI/Widgets.lua GoldButton as Lua that sets HARNESS.ofaGold; "" when the addon is not there."""
    try:
        import ofa_source
        code = read_text(os.path.join(ofa_source.addon_dir(), "UI", "Widgets.lua"))
    except Exception:  # noqa: BLE001
        return ""
    a = code.find("local function GoldButton(")
    z = code.find("\nend\n", a)
    return GOLD_LUA % code[a:z + 4] if a >= 0 and z > a else ""


# Step 29 builds its labels on game frames in these shapes (lesson 60: from the pinned code; Born.lua).
BORN_SHAPES = {
    "UI/MapButton.lua": ('local parent = WorldMapFrame.ScrollContainer or WorldMapFrame',
                         'local f = CreateFrame("Frame", nil, parent); f:SetSize(1, 1)',
                         'zoneText:SetText(string.format(L["Level %s"], rangeText(lo, hi)))',
                         'return lo == hi and tostring(lo) or (lo .. " - " .. hi)'),
    "QoLExtras.lua": ('label = CreateFrame("Frame", nil, UIParent); label:SetSize(200, 16)',
                      'self.text:SetText(string.format(L["%d left - %d:%02d"], leftN or 0, math.floor(left / 60), '
                      'math.floor(left % 60)))'),
}


def born_shapes(check):
    name = "29 its labels on game frames are built as the flow builds them (the pinned MapButton.lua, QoLExtras.lua)"
    try:
        import ofa_source
        root = ofa_source.addon_dir()
    except Exception as e:  # noqa: BLE001
        return check(name, None, f"SKIP: OneForAll not found ({type(e).__name__})")
    missing = []
    for f, shapes in BORN_SHAPES.items():
        path = os.path.join(root, *f.split("/"))
        if not os.path.isfile(path):
            return check(name, None, f"SKIP: OneForAll is not installed (no {f})")
        code = read_text(path)
        missing += [f"{f}: {s}" for s in shapes if s not in code]
    check(name, not missing, f"not in the addon any more: {missing}")


# Step 32's player lines are written by the pinned GearScore.lua itself: how a spec reads, a line new or written over,
# the two lines of a player. Loaded under its file's name, so the stack says OneForAll. Its options are all on.
TIP_LUA = """
local FLT = setmetatable({}, { __index = function(_, k) return OneForAll[k] end })   -- made later
local GS, floor = { Color = function() return 1, 1, 1 end }, math.floor
local L = setmetatable({}, { __index = function(_, k) return k end })
local function opt() return true end
%s
HARNESS.ofaAddLines = addLines
"""
TIP_SHAPES = {
    "GearScore.lua": ("local _, u = tt:GetUnit()", "and addLines(tt, guid, hit) then tt:Show() end"),
    "MapLandmarks.lua": ('("  |cffb0b0b0" .. d.level .. "|r") or ""',
                         "if b.subzone then GameTooltip:AddLine(L[b.subzone], 1, 1, 1, true) end"),
    "UI/TrainerSpells.lua": ('string.format(L["Learned from the quest %s, not at the trainer."], self.questName)',),
}


def tip_code():
    """The pinned GearScore.lua's tooltip code as Lua that sets HARNESS.ofaAddLines; "" when the addon is not there."""
    try:
        import ofa_source
        code = read_text(os.path.join(ofa_source.addon_dir(), "GearScore.lua"))
    except Exception:  # noqa: BLE001
        return ""
    a = code.find("  function GS.SpecText(")
    z = code.find("\n  end\n", code.find("  local function addLines(", a))
    if a < 0 or z < a:
        return ""
    return 'assert(loadstring([==[%s]==], "@AddOns/OneForAll/GearScore.lua"))()' % (TIP_LUA % code[a:z + 7])


def tip_shapes(check):
    name = "32 its tooltip lines are built as the flow builds them (the pinned GearScore, MapLandmarks, TrainerSpells)"
    try:
        import ofa_source
        root = ofa_source.addon_dir()
    except Exception as e:  # noqa: BLE001
        return check(name, None, f"SKIP: OneForAll not found ({type(e).__name__})")
    if not os.path.isfile(os.path.join(root, "GearScore.lua")):
        return check(name, None, "SKIP: OneForAll is not installed (no GearScore.lua)")
    missing = [f"{f}: {s}" for f, shapes in TIP_SHAPES.items()
               for s in shapes if s not in read_text(os.path.join(root, *f.split("/")))]
    if not tip_code():
        missing.append("GearScore.lua: GS.SpecText ... addLines")
    check(name, not missing, f"not in the addon any more: {missing}")
