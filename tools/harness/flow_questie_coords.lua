-- Lua helpers for flow_questie_coords.py: Questie's map coordinates on the World Map title. Reached from Python as
-- HARNESS.qcoords. Run before the game starts.
local H = HARNESS
local M = {}
H.qcoords = M

-- The proof that the flow has teeth: with M.cut set, UADD_Questie's Coords.lua runs without its WriteCoords hook
-- (in memory only), so the title keeps Questie's English.
local CUTS = {
    hook = { "Coords.lua", "    hooksecurefunc(mod, \"WriteCoords\", Hook)", "\n", "\n" },
}
M.cut, M.wasCut = nil, false
local runFile = H.runFile
function H.runFile(addon, path, code)
    local c = M.cut and CUTS[M.cut]
    if addon == "UADD_Questie" and c and path == c[1] then
        local a = code:find(c[2], 1, true)
        local b = a and select(2, code:find(c[3], a + #c[2], true))
        if a and b then code, M.wasCut = code:sub(1, a - 1) .. c[4] .. code:sub(b + 1), true end
    end
    return runFile(addon, path, code)
end

local function Q() return QuestieLoader:ImportModule("QuestieCoords") end
local function C() return H.ns.UADD_Questie.Coords end
local function Own(fs)
    local p = fs:GetFont()
    return { path = p, obj = fs:GetFontObject() }
end

-- The World Map as Questie finds it. shape "regions": the old border (its first region with SetText is the title);
-- "title": a border with SetTitle and GetTitleText (newer clients). Both with a mini map title.
-- The cursor sits at 58.9 X, 34.7 Y of the canvas (GetCursorPosition is 0, 0 here); the player at 32.2 X, 27.9 Y.
function M.setup(shape)
    if rawget(_G, "WORLD_MAP") == nil then WORLD_MAP = "World Map" end
    if rawget(_G, "MAP_AND_QUEST_LOG") == nil then MAP_AND_QUEST_LOG = "Map & Quest Log" end
    local map = WorldMapFrame
    if shape == "title" then
        local b = CreateFrame("Frame", nil, map)
        b.TitleText = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        function b:GetTitleText() return self.TitleText end
        function b:SetTitle(t)
            self.TitleText:SetText(t)
            if M.throw and type(t) == "string" and t:byte(1) == 208 then error("boom: the title drew, then threw") end
        end
        map.BorderFrame = b
        M.title = b.TitleText
    else                                                -- Questie's pick: the first region with SetText
        for _, r in ipairs({ map.BorderFrame:GetRegions() }) do
            if r.SetText then M.title = r break end
        end
        M.title = M.title or map.BorderFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    end
    map.MiniBorderFrame = CreateFrame("Frame", nil, map)
    M.mini = map.MiniBorderFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    M.own = { [M.title] = Own(M.title), [M.mini] = Own(M.mini) }
    map:Show()
    local canvas = map:GetCanvas()
    canvas.GetEffectiveScale = function() return 1 end
    canvas.GetWidth = function() return 1000 end
    canvas.GetHeight = function() return 1000 end
    canvas.GetLeft = function() return -589 end
    canvas.GetTop = function() return 347 end
    M.pos = { x = 0.322, y = 0.279 }
    Q().GetPlayerMapPosition = function() return M.pos, 1453 end
    Q()._lastX, Q()._lastY = nil, nil
    Questie.db.profile.mapCoordinatesEnabled = true
    Questie.db.profile.mapCoordinatePrecision = 1
    local first
    if shape ~= "title" then
        for _, r in ipairs({ map.BorderFrame:GetRegions() }) do
            if r.SetText then first = r break end
        end
    end
    return shape == "title" or first == M.title, map:IsVisible() and true or false
end

-- title text, mini text, ours drawn on the title, on the mini, each one's own font back (path and object).
local function Back(fs)
    local o = M.own[fs]
    return fs:GetFont() == o.path and fs:GetFontObject() == o.obj
end
function M.state()
    return tostring(M.title:GetText()), tostring(M.mini:GetText()), UADD.FontOursOn(M.title) and true or false,
        UADD.FontOursOn(M.mini) and true or false, Back(M.title), Back(M.mini)
end

-- Questie's own write (its ticker calls this every 0.5 s), at a precision when given.
function M.write(precision)
    if precision then Questie.db.profile.mapCoordinatePrecision = precision end
    Q():WriteCoords()
    return M.state()
end

-- The same line n times: how often UADD read it anew (lesson 12: an unchanged line costs a compare).
function M.ticks(n)
    local before = C().looks
    for _ = 1, n do Q():WriteCoords() end
    return C().looks - before
end

function M.hold(down)
    H.flow.key(UADD.OriginalKey() or "SHIFT", down)
    H.flow.wait(0.5)
    return M.state()
end

-- An odd text on the title, then a Questie write that reaches our hook without touching the title
-- (ResetMiniWorldMapText): the title stays exactly as set.
function M.odd(text)
    M.title:SetText(text)
    Q():ResetMiniWorldMapText()
    return tostring(M.title:GetText()), UADD.FontOursOn(M.title) and true or false
end

-- The zone name on the mini title and the map's own title back (Questie's ResetMiniWorldMapText, ResetMapText).
function M.reset()
    Q():ResetMiniWorldMapText()
    Q():ResetMapText()
    local info = C_Map.GetMapInfo(WorldMapFrame:GetMapID())
    return tostring(info and info.name), M.state()
end

-- NaN for the player: Questie writes "nan" (or "-nan"); the line stays whole English.
function M.nan()
    M.pos = { x = 0 / 0, y = 0 / 0 }
    Q().GetPlayerMapPosition = function() return M.pos, 1453 end
    Q():WriteCoords()
    local t = tostring(M.title:GetText())
    M.pos = { x = 0.322, y = 0.279 }
    Q().GetPlayerMapPosition = function() return M.pos, 1453 end
    Q()._lastX, Q()._lastY = nil, nil
    return t
end

-- Game time passes (the core turns a module off on the next frame).
function M.wait(seconds)
    H.flow.wait(seconds)
    return M.state()
end

function M.moduleState()
    local ns = H.ns.UADD_Questie
    return tostring(ns and ns.Locale and ns.Locale.state)
end
