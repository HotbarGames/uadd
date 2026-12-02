-- UADD - Pawn: Pawn's redraws (W.Refresh) and the hooks on its header, selector, scales tab and late labels, which
-- show our words only on screen (Swap.lua's DISPLAY: the "no scale" text). Split out of Swap.lua (it loads first:
-- W.One, W.Scan, W.Shown, W.Back, W.NoScaleShown).

local _, ns = ...
local U = UADD
local W = ns.Swap
local One, NoScaleShown = W.One, W.NoScaleShown

-- Labels Pawn fills once from a UI global with format (the player's name; Pawn's version).
local LABELS = {
    { "PawnUIFrame_ShowScaleCheck_Label", "PawnUIFrame_ShowScaleCheck_Label_Text",
        function() return UnitName and UnitName("player") or "" end },
    { "PawnUIFrame_AboutVersionLabel", "PawnUIFrame_AboutVersionLabel_Text",
        function() return U.Meta and U.Meta("Pawn", "Version") or "" end },
}

-- Pawn's redraws, each with the page that must show for it to run (lesson 67: words only, never tab or stat). Not
-- the selector's: it makes every line anew (new hooks per key press); W.Scan swaps their words in place (lesson 60).
local REDRAW = { { "PawnUI_ScalesTab_Refresh", "PawnUIScalesTabPage" },
    { "PawnUI_ValuesTab_Refresh", "PawnUIValuesTabPage" }, { "PawnUI_CompareTab_Refresh", "PawnUICompareTabPage" },
    { "PawnUIUpdateHeader" } }

-- The labels Pawn formats once, then what it shows now (its own refresh code reads PawnLocal again).
function W.Refresh()
    for _, l in ipairs(LABELS) do
        local fs, g = rawget(_G, l[1]), rawget(_G, l[2])
        if fs and fs.SetText and type(g) == "string" then pcall(function() fs:SetText(format(g, l[3]())) end) end
    end
    local ui = rawget(_G, "PawnUIFrame")
    if not (ui and ui.IsShown and ui:IsShown()) then return end
    for _, t in ipairs(REDRAW) do
        local page = t[2] and rawget(_G, t[2])
        if not t[2] or (page and page.IsVisible and page:IsVisible()) then U.SafeCall(rawget(_G, t[1])) end
    end
    -- Its refresh may make new rows (the stats list) that showed our words before any hook saw them.
    if ns.Fonts and ns.Fonts.Scan then U.SafeCall(ns.Fonts.Scan) end
end

-- ── Hooks (once; they act only while our words are wanted) ────────────────────────────────────

local function OnHeader()
    if not ns.WordsWanted() or not NoScaleShown() then return end
    local list, tab, hdr = rawget(_G, "PawnUIHeaders"), rawget(_G, "PawnUICurrentTabNumber"), rawget(_G, "PawnUIHeader")
    local fmt = type(list) == "table" and list[tab]
    if hdr and type(fmt) == "string" and W.Back(fmt) == nil and fmt:find("[\208-\210]") then
        hdr:SetText(format(fmt, W.Shown("NoScale")))
    end
end

-- Selector lines are made anew per refresh; Pawn's count is a file LOCAL (lesson 60): read to the first nil. Header: ours+font.
local function OnLines()
    if not ns.WordsWanted() then return end
    for i = 1, 500 do
        local line = rawget(_G, "PawnUIScaleLine" .. i)
        if type(line) ~= "table" then break end
        if line.ScaleName == nil and line.GetFontString and line:GetFontString() then
            One(line:GetFontString(), true)
            if ns.Fonts and ns.Fonts.Look then U.SafeCall(ns.Fonts.Look, line) end
        end
    end
    if ns.Scales and ns.Scales.Selector then U.SafeCall(ns.Scales.Selector, true) end   -- the scale lines
end

local function OnScales()
    local fs = rawget(_G, "PawnUIFrame_ScaleNameLabel")
    if ns.WordsWanted() and fs and NoScaleShown() then One(fs, true) end
end

local function OnLoaded()
    if not ns.WordsWanted() then return end
    local fs = rawget(_G, "PawnUIFrame_MrRobotLabel")
    if fs then One(fs, true) end
end

local hooked = false
function W.Install()
    if hooked then return end
    hooked = true
    local hooks = { PawnUIUpdateHeader = OnHeader, PawnUIFrame_ScaleSelector_Refresh = OnLines,
        PawnUI_ScalesTab_Refresh = OnScales, PawnUI_EnsureLoaded = OnLoaded }
    for name, fn in pairs(hooks) do
        if type(rawget(_G, name)) == "function" then hooksecurefunc(name, function() U.SafeCall(fn) end) end
    end
    local ui = rawget(_G, "PawnUIFrame")
    if ui and ui.HookScript then
        ui:HookScript("OnShow", function() if ns.WordsWanted() then U.SafeCall(W.Scan, true) end end)
    end
end
