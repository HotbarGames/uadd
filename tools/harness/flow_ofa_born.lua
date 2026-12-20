-- Step 29 of flow_ofa.py (lesson 2 again, 5, 45, 48): two labels OneForAll puts on game frames, outside its windows
-- (UADD_OneForAll/Born.lua), built by the stand-in as the pinned code builds them (flow_ofa.py born_shapes checks it):
--   UI/MapButton.lua zoneLevel   a nameless 1x1 frame on WorldMapFrame.ScrollContainer, its font set by hand
--                                (outlined), format(L["Level %s"], "53 - 60" or "60") at each map change
--   QoLExtras.lua makeLabel      a nameless 200x16 frame on UIParent, format(L["%d left - %d:%02d"], ...) each tick
-- Ours whole, in a Cyrillic font, in its room; held, off: the English (off: in its own font); on again: ours. Made-up
-- English in its slot, too narrow a room, or the same shape made by other code: English.
local H = HARNESS
local M = H.ofa
local R, h = M.R, M.h
local Plain, CyrFont, Res, Key, Uadd = h.Plain, h.CyrFont, h.Res, h.Key, h.Uadd

local LEVEL, LEFT = "Level %s", "%d left - %d:%02d"

R.born = function()
    local out = {}
    M.inject()
    local S, ns = OneForAllStandIn, H.ns.UADD_OneForAll
    local box = WorldMapFrame.ScrollContainer
    box:SetSize(1002, 668)
    WorldMapFrame:Show()
    local t = ns.OFA[Key(LEVEL)]
    local function Want(v) return t and string.format(t, v) end
    local function Flags(fs) return select(3, fs:GetFont()) or "" end
    local function Say(fs) return Plain(fs:GetText()) .. " / " .. tostring(fs:GetFont()) .. " " .. Flags(fs) end
    local fs = S.ZoneLevel(LEVEL, 53, 60)
    Res(out, "map: a level range is ours, in a Cyrillic font, outlined as it set it", fs:GetText() == Want("53 - 60")
        and CyrFont(fs) and Flags(fs):find("OUTLINE") ~= nil, Say(fs))
    Res(out, "map: ours within its room (the map's top right third)", (fs:GetStringWidth() or 0) <= 1002 / 3, fs:GetStringWidth())
    S.ZoneLevel(LEVEL, 60, 60)
    Res(out, "map: another zone, one level: ours", fs:GetText() == Want("60") and CyrFont(fs), Say(fs))
    S.ZoneLevel(LEVEL, nil)
    S.ZoneLevel(LEVEL, "wobbly gizmo", "wobbly gizmo")
    Res(out, "map: made-up English in its slot: English", fs:GetText() == "Level wobbly gizmo", Say(fs))
    S.ZoneLevel(LEVEL, 10, 20)
    M.key(true)
    Res(out, "map held: the English", fs:GetText() == "Level 10 - 20", Say(fs))
    S.ZoneLevel(LEVEL, 30, 40)
    Res(out, "map held, the map changed: the English", fs:GetText() == "Level 30 - 40", Say(fs))
    M.key(false)
    Res(out, "map released: ours", fs:GetText() == Want("30 - 40") and CyrFont(fs), Say(fs))
    Uadd("off")
    Res(out, "map off: the English in its own font", fs:GetText() == "Level 30 - 40" and not CyrFont(fs)
        and Flags(fs):find("OUTLINE") ~= nil, Say(fs))
    S.ZoneLevel(LEVEL, 1, 10)
    Res(out, "map off, the map changed: the English", fs:GetText() == "Level 1 - 10" and not CyrFont(fs), Say(fs))
    Uadd("on")
    Res(out, "map on again: ours", fs:GetText() == Want("1 - 10") and CyrFont(fs), Say(fs))
    box:SetSize(30, 30)
    S.ZoneLevel(LEVEL, 53, 60)
    Res(out, "map: ours past a narrow room and its English: English in its own font",
        fs:GetText() == "Level 53 - 60" and not CyrFont(fs), Say(fs))
    box:SetSize(1002, 668)
    S.ZoneLevel(LEVEL, 53, 60)
    Res(out, "map: room again: ours", fs:GetText() == Want("53 - 60") and CyrFont(fs), Say(fs))
    -- the same shape made by other code (this file is not OneForAll's)
    local f = CreateFrame("Frame", nil, box)
    f:SetSize(1, 1)
    local other = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    other:SetText("Level 53 - 60")
    Res(out, "map: the same label made by other code stays English", other:GetText() == "Level 53 - 60", Say(other))
    -- its craft timer
    local c = ns.OFA[Key(LEFT)]
    local function Left(n, m, s) return c and string.format(c, n, m, s) end
    local ct = S.CraftLeft(LEFT, 3, 65)
    Res(out, "craft timer: ours, in a Cyrillic font", ct:GetText() == Left(3, 1, 5) and CyrFont(ct), Say(ct))
    S.CraftLeft(LEFT, 2, 44)
    Res(out, "craft timer: the next tick ours", ct:GetText() == Left(2, 0, 44), Say(ct))
    M.key(true)
    S.CraftLeft(LEFT, 2, 43)
    Res(out, "craft timer held: the English", ct:GetText() == "2 left - 0:43", Say(ct))
    M.key(false)
    Res(out, "craft timer released: ours", ct:GetText() == Left(2, 0, 43), Say(ct))
    Uadd("off")
    Res(out, "craft timer off: the English in its own font", ct:GetText() == "2 left - 0:43" and not CyrFont(ct), Say(ct))
    Uadd("on")
    S.CraftLeft(LEFT, 1, 9)
    Res(out, "craft timer on again: ours", ct:GetText() == Left(1, 0, 9) and CyrFont(ct), Say(ct))
    WorldMapFrame:Hide()
    return out
end
