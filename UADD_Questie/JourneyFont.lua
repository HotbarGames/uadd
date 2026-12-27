-- Our Cyrillic font on the labels of Questie's Journey windows (Questie 12.22).
--
-- The Journey, its note window and its import window draw every label in a game font (GameFontNormal, GameFontHighlight
-- and their sizes). Whether such a font has a Cyrillic member is the client's business, and two records of ours
-- disagree (lesson 32, lesson 70 again), so a label there that shows Ukrainian gets our own font: ControlFont.lua's
-- C.Label, which hooks the label's SetText and font once, and lets the font follow the text.
--   * A label made in code is met at its birth (core U.OnNewFontString), before its first text. Rows are used again
--     with other fonts and texts: C.Label's hooks decide each time.
--   * A text the game's template makes passes no Lua call: the window's title is met when the window is made, a search
--     box's hint and a picker's text when their frame is (core U.OnNewFrame).
--   * Questie's own controls there (QuestieOptionsControls.Create): a button puts its game font back at each SetText,
--     so HeaderButtons.lua has it from the moment Create is done with it.
-- Every new frame and font string of the game passes here (lesson 35): before a Journey window exists it leaves at a
-- flag; after that any other frame looks up its parents once. Installed with the module on, it stays after an off:
-- Questie keeps the names we gave it until /reload, and a label it makes then shows them too. What a player types (an edit box's own text) and the
-- item tooltips Questie parents to the window are left alone.

local _, ns = ...
local U = UADD
local J = {}
ns.JourneyFont = J

local ROOTS = { QuestieJourneyFrame = true, QuestieJourneyNoteFrame = true, QuestieImportJourneyFrame = true }
local TEMPLATE = { EditBox = true, DropdownButton = true, CheckButton = true, Slider = true }  -- kinds with its texts
local DEPTH = 30

local any = false                                       -- a Journey window exists
local inside = setmetatable({}, { __mode = "k" })       -- frame -> is it in a Journey window
local seen = setmetatable({}, { __mode = "k" })         -- FontString or child frame -> true once taken

local function Find(f)
    for _ = 1, DEPTH do
        if type(f) ~= "table" or f == UIParent or type(f.GetParent) ~= "function" then return false end
        local known = inside[f]
        if known ~= nil then return known end
        local name = type(f.GetName) == "function" and U.Plain(f:GetName())
        if name and ROOTS[name] and rawget(_G, name) == f then return true end
        f = f:GetParent()
    end
    return false
end

local function Inside(f)
    if type(f) ~= "table" then return false end
    local yes = inside[f]
    if yes == nil then
        local ok, found = pcall(Find, f)
        yes = ok and found or false
        inside[f] = yes
    end
    return yes
end

local function Label(r)
    if type(r) ~= "table" or seen[r] or type(r.GetObjectType) ~= "function" or r:GetObjectType() ~= "FontString" then return end
    seen[r] = true
    ns.ControlFont.Label(r)
    ns.GameHints.Born(r)                                -- "Show Map", the game's word
end

local function Kind(f) return type(f) == "table" and type(f.GetObjectType) == "function" and f:GetObjectType() or nil end

-- The texts of one frame.
local function Take(f)
    local kind = Kind(f)
    if not kind or kind == "GameTooltip" then return end
    if kind == "EditBox" then return Label(rawget(f, "Instructions")) end
    for _, r in ipairs(U.Regions(f)) do Label(r) end
    if kind == "DropdownButton" then ns.ControlFont.Dropdown(f) end
end

local function Button(control)
    local b = type(control) == "table" and rawget(control, "widget")
    if Kind(b) == "Button" then ns.HeaderButtons({ controls = { control } }) end
end

local function Walk(f, depth)
    if depth > DEPTH then return end
    Take(f)
    for _, child in ipairs(U.Children(f)) do Walk(child, depth + 1) end
end

local function OnNewText(f)
    if not any or not Inside(f) then return end
    Take(f)
end

local function OnNewFrame(kind, name, parent)
    if parent == UIParent then
        if type(name) == "string" and U.Plain(name) and ROOTS[name] then
            any = true
            Walk(rawget(_G, name), 0)
        end
        return
    end
    if not any or not TEMPLATE[kind] or not Inside(parent) then return end
    for _, child in ipairs(U.Children(parent)) do
        if not seen[child] and TEMPLATE[Kind(child)] then
            seen[child] = true
            Take(child)
        end
    end
end

local function OnControl(parent)
    if not any or not Inside(parent) then return end
    for _, child in ipairs(U.Children(parent)) do
        if not seen[child] and rawget(child, "widget") ~= nil then
            seen[child] = true
            Button(child)
        end
    end
end

local hooked, hookedControls = false, false
-- At each start of the module (HeaderFont.lua's H.Start; the second one once Questie's own modules are ready).
function J.Install()
    if not hooked then
        hooked = true
        U.OnNewFontString(OnNewText)
        U.OnNewFrame(OnNewFrame)
    end
    local ok, controls = pcall(function() return QuestieLoader:ImportModule("QuestieOptionsControls") end)
    if not hookedControls and ok and type(controls) == "table" and type(controls.Create) == "function" then
        hookedControls = true
        hooksecurefunc(controls, "Create", function(parent) U.SafeCall(OnControl, parent) end)
    end
end
