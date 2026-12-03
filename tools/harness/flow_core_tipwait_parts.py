"""The made-up game of flow_core_tipwait.py: its texts, its UALL Forever stand-in, its module (UADD_Probe), and the
made-up addons that add lines to GameTooltip (Wobbleaddon, a "!" folder, a library, Gizmoaddon, the game's own code).
All names here are made up (no addon's English).
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import hashtext  # noqa: E402

ZONE_EN, ZONE_UK = "Wobblemoor Vale", "Долина Хитавиці"
LINE_EN, LINE_UK = ZONE_EN + ", wobble 3", ZONE_UK + ", хитавиця 3"
ZONE2_EN, ZONE2_UK = "Gizmo Hollow", "Улоговина Ґізмо"     # never asked before step 4 (uall.lua keeps answers)
LINE2_EN, LINE2_UK = ZONE2_EN + ", wobble 5", ZONE2_UK + ", хитавиця 5"
ZONE3_EN, ZONE3_UK = "Sprocket Fen", "Багно Шестерні"         # never asked before step 7
LINE3_EN, LINE3_UK = ZONE3_EN + ", wobble 7", ZONE3_UK + ", хитавиця 7"
# Two list templates (sorts l and o: the addon joins game names with ", " or " or "; What's Training?'s zone lines).
DATA = hashtext.write_lua({}, [hashtext.template("%s, wobble %d", "%s, хитавиця %d", sort=["n", "v"]),
                               hashtext.template("Found in %s", "Знайдено: %s", sort=["l"]),
                               hashtext.template("Hidden in %s", "Сховано: %s", sort=["o"])], "TIPWAIT")
FROM = 'AddOns[/\\\\]Wobbleaddon[/\\\\]'

# Before the game starts: AddLine writes its line, as in the client (the harness's only counts lines). And the
# game's own fill of a spell (SetSpellByID) in a file of the game's Blizzard_ folder, as the client's
# TooltipDataHandler: it clears the tooltip, adds the spell's lines, then lets addons add theirs (WOBBLE_FILL).
PRE = r'''
local tip = GameTooltip
local add = tip.AddLine
tip.AddLine = function(self, text, ...)
    add(self, text, ...)
    local fs = _G[self:GetName() .. "TextLeft" .. self:NumLines()]
    if fs and type(text) == "string" then fs:SetText(text) end
end
WOBBLE_FILL = {}
assert(loadstring([[
GameTooltip.SetSpellByID = function(self, id)
    self:ClearLines()
    self:AddLine("Wobble Bolt")
    self:AddLine("Hurls a wobbly bolt at the gizmo.")
    for _, f in ipairs(WOBBLE_FILL) do f(self, id) end
end
]], "@Interface/AddOns/Blizzard_SharedXMLGame/Tooltip/TooltipDataHandler.lua"))()
'''
FILL_EN = ("Wobble Bolt", "Hurls a wobbly bolt at the gizmo.")
# UALL Forever stand-in: its zone names through ZoneTextString's SetText (uall.lua asks that hook chain).
UALLF = r'''
UALLFSettingsDB = { enabled = true, ["world.zones"] = true, originalKey = "SHIFT" }
local ZONES = { ["Elwynn Forest"] = "Елвінський ліс", ["Durotar"] = "Дуротар", ["Stormwind City"] = "Штормвінд",
                ["%s"] = "%s", ["%s"] = "%s", ["%s"] = "%s" }
local busy = false
hooksecurefunc(ZoneTextString, "SetText", function(self, t)
    if busy or type(t) ~= "string" or not ZONES[t] then return end
    busy = true self:SetText(ZONES[t]) busy = false
end)
''' % (ZONE_EN, ZONE_UK, ZONE2_EN, ZONE2_UK, ZONE3_EN, ZONE3_UK)
MODULE = r'''
local _, ns = ...
PROBE = { missed = {} }
local real = UADD.Missed
UADD.Missed = function(key, text, ...)
    if key == "tipwait" then PROBE.missed[#PROBE.missed + 1] = text end
    return real(key, text, ...)
end
UADD.MissedOn = function() return true end
PROBE.W = UADD.NewWords(ns.TIPWAIT)
PROBE.T = UADD.TipLines({ tips = { "GameTooltip" }, from = "%s", words = PROBE.W,
    wanted = function() return true end, missed = "tipwait" })
PROBE.T.Install()
''' % FROM
ADDON = r'''
function WobbleShow(text)
    GameTooltip:Hide()
    GameTooltip:SetOwner(UIParent, "ANCHOR_RIGHT")
    GameTooltip:AddLine(text)
    GameTooltip:Show()
end
function WobbleShowGame(text)
    GameTooltip:Hide()
    GameTooltip:SetOwner(UIParent, "ANCHOR_RIGHT")
    GameWobbleAdd(GameTooltip, text)
    GameTooltip:Show()
end
function WobbleShowLib(text)
    GameTooltip:Hide()
    GameTooltip:SetOwner(UIParent, "ANCHOR_RIGHT")
    WobbleFixAdd(GameTooltip, text)
    GameTooltip:Show()
end
-- A spell's tooltip: the game fills it (and calls the addon's fill handler), then the addon adds a line of its own.
function WobbleShowSpell(id, text)
    GameTooltip:Hide()
    GameTooltip:SetOwner(UIParent, "ANCHOR_RIGHT")
    GameTooltip:SetSpellByID(id)
    GameTooltip:AddLine(text)
    GameTooltip:Show()
end
WOBBLE_FILL[#WOBBLE_FILL + 1] = function(tip) tip:AddLine("Wobbly fill note here") end
'''
# A "!" folder and a library in a folder of its own between the addon's call and the tooltip (as Ace3, LibQTip).
FIX = r'''
function WobbleFixAdd(tip, text)
    LibWobbleAdd(tip, text)
    return true
end
'''
LIB = r'''
function LibWobbleAdd(tip, text)
    tip:AddLine(text)
    return true
end
'''
# Another addon that shows the same English line (the memo knows it as Wobbleaddon's from an earlier fill).
OTHER = r'''
function GizmoShow(text)
    GameTooltip:Hide()
    GameTooltip:SetOwner(UIParent, "ANCHOR_RIGHT")
    GameTooltip:AddLine(text)
    GameTooltip:Show()
end
WOBBLE_FILL[#WOBBLE_FILL + 1] = function(tip) tip:AddLine("Gizmo sprocket rating high") end
'''
GIZMO_IN_FILL = "Gizmo sprocket rating high"
IN_FILL, AFTER_FILL = "Wobbly fill note here", "Wobbly after note here"     # Wobbleaddon's own lines: misses
MISS_LIB = "Wobbly library note here"                                         # through a library: a miss next frame
ZONES_EN = ("Elwynn Forest", "Durotar", "Stormwind City", ZONE_EN, ZONE2_EN)
ZONES_UK = ("Елвінський ліс", "Дуротар", "Штормвінд", ZONE_UK, ZONE2_UK)
UNKNOWN = "Zorp Marsh"                                                        # no source knows it
# The game's own code (a file under Interface/, not AddOns) that adds a line of its own; the addon calls it.
GAME = r'''
assert(loadstring([[
function GameWobbleAdd(tip, text)
    tip:AddLine(text)
    return true
end
]], "@Interface/SharedXML/WobbleTooltip.lua"))()
'''
MISS_ADDON, MISS_GAME = "Wobbly sprocket gizmo", "Sprocket wobble gizmo"     # no Ukrainian for either: a miss
HOOKS = r'''
for _ = 1, 8 do hooksecurefunc(GameTooltip, "AddLine", function() end) end
'''
# The files each made-up addon runs, in order: (addon, file, code).
FILES = (("UALLF", "Stand.lua", UALLF), ("UADD_Probe", "Data.lua", DATA), ("UADD_Probe", "Module.lua", MODULE),
         ("Wobbleaddon", "Tip.lua", ADDON), ("!WobbleFix", "Fix.lua", FIX), ("LibWobble-1.0", "LibWobble-1.0.lua", LIB),
         ("Gizmoaddon", "Tip.lua", OTHER))
