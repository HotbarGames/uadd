-- The Tier sets page's class names (journal 3.0.0, its Systems/TierSets.lua). The journal writes each class as
-- the game's own name for it (LOCALIZED_CLASS_NAMES_MALE, English on Forever, else the class token) in the class
-- colour, "|cff<colour><name>|r": on each row's label and on the options of the class menu. Neither goes
-- through FDJ.L, so they stayed English. Each such label is hooked (hooksecurefunc on its SetText, as Screen.lua
-- does for item names) and a whole class name, in its colour, gets the glossary's word. Anything else is left.
-- The journal sets these texts only in its page's Refresh, so the hold key, off and on ask it to draw the page
-- again (T.Redraw, from Redraw.lua's L.Light and Language.lua's L.Redraw): held or off, its English stays.
-- The labels use the journal's font family, which draws Cyrillic letters (Screen.lua's look fixes the rest).

local _, ns = ...
local T = {}
ns.Tier = T

local PANEL = "ForeverDungeonJournalTierPanel"
local CLASSES = { WARRIOR = "warrior", PALADIN = "paladin", HUNTER = "hunter", ROGUE = "rogue", PRIEST = "priest",
    SHAMAN = "shaman", MAGE = "mage", WARLOCK = "warlock", DRUID = "druid" }

local hooked = setmetatable({}, { __mode = "k" })   -- FontString -> true once its SetText is hooked
local guard = false

-- "|cffRRGGBB<class>|r" with the journal's name of a class -> the same with our word; else nil.
function T.Text(text)
    if type(text) ~= "string" or #text > 64 then return nil end
    local open, inner = text:match("^(|c%x%x%x%x%x%x%x%x)([^|]+)|r$")
    if not inner then return nil end
    local names = rawget(_G, "LOCALIZED_CLASS_NAMES_MALE")
    local G = UADD.Glossary
    for token, id in pairs(CLASSES) do
        local en = type(names) == "table" and names[token] or token
        if inner == en then
            local ok, uk = pcall(G.Text, "class." .. id)
            if ok and type(uk) == "string" and uk ~= "" and uk:find("[\208-\210]") and not uk:find("[%a|]") then
                return open .. uk .. "|r"
            end
            return nil
        end
    end
    return nil
end

-- The hook must work again after "/uadd dj on" (lesson 19): a plain pcall that reports and counts its error,
-- never U.Safe (dead for the session once the module went off for errors); OnText checks ns.Lang itself.
-- (PvP.lua's Guard, which loads after this file.)
local function Guard(fn)
    return function(...)
        local ok, err = pcall(fn, ...)
        if ok then return end
        err = tostring(err)
        pcall(UADD.ReportError, err)
        pcall(UADD.Fault, "dj", err)
    end
end

local OnText = Guard(function(fs, text)
    if guard or not (ns.Lang and ns.Lang.Active()) then return end
    local uk = T.Text(UADD.Plain(text))   -- a secret text (combat): left as it is
    if uk then
        guard = true
        local ok, err = pcall(fs.SetText, fs, uk)
        guard = false
        if not ok then error(err, 0) end
    end
end)

local function Hook(fs)
    if type(fs) ~= "table" or not (fs.GetObjectType and fs:GetObjectType() == "FontString") then return end
    if not hooked[fs] then
        hooked[fs] = true
        hooksecurefunc(fs, "SetText", OnText)
    end
    OnText(fs, fs:GetText())
end

-- Screen.lua's look, on the page: every row's label and every class option, shown or not (the menu opens later
-- with no draw of its own).
function T.Look(panel)
    if type(panel) ~= "table" or panel ~= rawget(_G, PANEL) then return end
    for _, row in ipairs(type(panel.rows) == "table" and panel.rows or {}) do
        if type(row) == "table" then Hook(row.label) end
    end
    local menu = type(panel.classes) == "table" and panel.classes.menu
    for _, option in ipairs(type(menu) == "table" and type(menu.options) == "table" and menu.options or {}) do
        if type(option) == "table" and option.token then Hook(option.text) end
    end
end

-- The shown page drawn again by the journal's own Refresh (its OnSizeChanged runs only that on a shown page).
-- Never in combat (lesson 36): once after it, with the state of then.
local waiting = false
function T.Redraw()
    local panel = rawget(_G, PANEL)
    if waiting or type(panel) ~= "table" or not (panel.IsShown and panel:IsShown() and panel.GetScript) then return end
    if UADD.AfterCombat(function() waiting = false UADD.SafeCall(T.Redraw) end) then waiting = true return end
    local fn = panel:GetScript("OnSizeChanged")
    if type(fn) ~= "function" then return end
    local ok, err = pcall(fn, panel)
    ns.Screen.Schedule()
    if not ok then error(err, 0) end
end
