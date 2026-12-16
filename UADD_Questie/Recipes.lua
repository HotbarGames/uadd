-- UADD - Questie: the tracker's recipe block (the profession recipes the player tracks) in Ukrainian.
--
-- Questie 12.20 draws it under the quests (Modules/Tracker/Sections/RecipeSection.lua): a header (UALL Forever
-- translates it with the other group headers), then per recipe a title line, the recipe's name, and one line per
-- reagent, "<item>: <have>/<need>" (TrackerRecipes.lua: the recipe spell's name, each reagent item's name, both
-- English on Forever). UALL Forever's tracker hook (its QuestieHooks.lua) reads only quest lines (line.Quest), so
-- these lines stayed English (the owner's shot, 2026-12-16).
--
-- Both are game names: asked only through the core routes (ClassicUA first, then UALL Forever; lessons 9, 20, 25):
-- a recipe by its spell's name, else the item of that name; a reagent by the Item route. The name is known by its
-- source, the line's own recipe (line.Recipe, set before its text), never by its words (lesson 56); the counts stay.
-- A name no source has, or "not now", keeps its line whole English; "not now" is asked again by a redraw a few
-- seconds later, never kept (lesson 34).
--
-- How: while RecipeSection.Draw runs, each line TrackerLinePool.GetNextLine hands out gets a post-hook on its
-- label's SetText (once per label). Questie sets the text and measures it right after, so our text goes in between
-- and Questie lays the tracker out for it, as UALL Forever's hook does. Ours runs after UALL Forever's: a line it
-- already made Cyrillic is left as it is. The font follows the text on these labels (lesson 45): Cyrillic gets a
-- Cyrillic font unless it has one, English gets Questie's font back, also with the module off (plain pcall).
-- Held key, off: the tracker is drawn again (QuestieTracker:Update, never in combat), and the hook leaves English.

local _, ns = ...
local U = UADD
local L, T = ns.Locale, ns.Tracker
local R = {}
ns.Recipes = R

local MAX_LEN, RETRY, TRIES = 200, 3, 10
local CYR = "[\208\209][\128-\191]"
local pinned = setmetatable({}, { __mode = "k" })     -- label -> its tracker line
local kept = setmetatable({}, { __mode = "k" })       -- label -> its own font (U.CyrFix)
local memo = setmetatable({}, { __mode = "k" })       -- label -> { en, out }: its last answer (lesson 12)
local drawing, busy, timer, tries, db = false, false, false, 0, nil
R.asked = 0                                           -- route asks, for the harness (a memo hit asks none)

local function Module(name)
    local ok, mod = pcall(function() return QuestieLoader:ImportModule(name) end)
    return ok and type(mod) == "table" and mod or nil
end

local function On()
    return L.state == "on" and db ~= nil and db.enabled ~= false and not U.originalShown
end

-- ua when it is a whole Ukrainian name (no Latin letter, no code, Cyrillic in it), else nil.
local function Whole(en, ua)
    if type(ua) ~= "string" or ua == en or #ua > 4 * MAX_LEN then return nil end
    if ua:find("[%a|\n]") or not ua:find(CYR) then return nil end
    return ua
end

-- Never asks with [ ( | a line break or edge spaces (lesson 25): such a name stays English.
local function Ask(fn, en)
    if en:find("[%[%(|\n]") or en:find("^%s") or en:find("%s$") then return nil end
    R.asked = R.asked + 1
    local ua, wait = fn(en)
    return Whole(en, ua), wait
end

-- A recipe's name: its spell's, else the item of that name. nil, wait. ClassicUA comes first for both (lesson 25):
-- core uall_cua.lua asks ClassicUA by the English alone, whatever the kind, before UALL Forever's spells, so the
-- order is ClassicUA, UALL Forever's spell, UALL Forever's item.
function R.RecipeName(en)
    local ua, w1 = Ask(UADD.UALL.Spell, en)
    if ua then return ua end
    local ua2, w2 = Ask(UADD.UALL.Item, en)
    if ua2 then return ua2 end
    return nil, w1 or w2
end

function R.ReagentName(en) return Ask(UADD.UALL.Item, en) end

-- The line's text with its name in Ukrainian, or nil (and wait: "not now"). A title "|cFFFFFF00<recipe>|r" names
-- the line's recipe; a reagent line "|c<colour><item>: <have>/<need>" one of its item reagents.
function R.Line(text, recipe)
    if type(text) ~= "string" or #text > MAX_LEN or type(recipe) ~= "table" then return nil end
    local lead = text:match("^|c%x%x%x%x%x%x%x%x") or ""
    local body, tail = text:sub(#lead + 1), ""
    if body:sub(-2) == "|r" then body, tail = body:sub(1, -3), "|r" end
    if body == "" or body:find("[|\n]") or body:find(CYR) then return nil end
    if body == recipe.Name then
        local ua, wait = R.RecipeName(body)
        return ua and lead .. ua .. tail, wait
    end
    local list = type(recipe.Reagents) == "table" and recipe.Reagents or {}
    for i = 1, math.min(#list, 20) do
        local r = list[i]
        local name = type(r) == "table" and r.ItemId ~= nil and r.Name
        if type(name) == "string" and name ~= "" and body:sub(1, #name + 2) == name .. ": " then
            local count = body:sub(#name + 3)
            if count:match("^%d+/%d+$") then
                local ua, wait = R.ReagentName(name)
                return ua and lead .. ua .. ": " .. count .. tail, wait
            end
        end
    end
    return nil
end

local function Later()
    if timer or tries >= TRIES then return end
    timer, tries = true, tries + 1
    C_Timer.After(RETRY, function()
        timer = false
        U.SafeCall(R.Redraw)
    end)
end

-- set: the text Questie set. Ours reads what shows now instead: UALL Forever's hook ran first and may have put its own.
local function Translate(fs, set)
    local line = pinned[fs]
    local recipe = line and line.Recipe
    if type(recipe) ~= "table" or not On() then return end
    local text = U.Plain(fs:GetText())          -- not `set`
    if not text or text == "" then return end
    local m = memo[fs]
    local out, wait
    if m and m[1] == text then
        out = m[2]
    else
        out, wait = R.Line(text, recipe)
        if not wait then memo[fs] = { text, out or false } end
        if out then tries = 0 end                     -- a new answer: "not now" may ask again 10 times
    end
    if wait then Later() end
    if not out then return end
    -- The font first (lesson 45, as Coords.lua): no Cyrillic font takes, the English stays (CyrFix put its own back).
    if not U.IsCyrFont((fs:GetFont())) and not U.CyrFix(fs, kept) then
        memo[fs] = nil
        return
    end
    busy = true
    local ok, err = pcall(fs.SetText, fs, out)
    if U.Plain(fs:GetText()) ~= out then              -- lesson 26: what shows counts; the English back, its font
        pcall(fs.SetText, fs, text)
        U.CyrUnfix(fs, kept)
        memo[fs] = nil
    end
    busy = false
    if not ok then error(err, 0) end
end
-- A text hook's guard (lesson 19): not U.Safe, which would stop running once the module is off for errors. An error
-- is reported and counted (5: the module off, so On() is false and Translate leaves the English).
local function Guarded(fs, set)
    local ok, err = pcall(Translate, fs, set)
    if ok then return end
    busy = false
    U.ReportError(err)
    U.Fault("questie", err)
end

-- The font follows the text (lesson 45): Cyrillic gets ours unless its font has the letters, English its own back.
local function Follow(fs)
    local text = U.Plain(fs:GetText())
    if text and text:find(CYR) then
        if not U.IsCyrFont((fs:GetFont())) then U.CyrFix(fs, kept) end
    elseif kept[fs] then
        U.CyrUnfix(fs, kept)
    end
end

-- Cheap test first (lesson 12): a pinned label that shows no recipe now and wears no font of ours is left at once.
local function OnText(fs, set)
    if busy then return end
    local line = pinned[fs]
    if not (line and line.Recipe) and not kept[fs] then return end
    Guarded(fs, set)
    local ok, err = pcall(Follow, fs)                 -- also after off for errors: never boxes (lesson 19)
    if not ok then U.ReportError(err) end
end

local function Pin(line)
    local fs = type(line) == "table" and line.label
    if type(fs) ~= "table" or pinned[fs] then return end
    pinned[fs] = line
    hooksecurefunc(fs, "SetText", OnText)
end

-- Questie draws the tracker again when one of our lines is shown (held key, off, a "not now" answer).
local function Shown()
    for _, line in pairs(pinned) do
        local ok, yes = pcall(function() return line.Recipe ~= nil and line:IsShown() and true or false end)
        if ok and yes then return true end
    end
    return false
end

function R.Redraw()
    if not Shown() or U.AfterCombat(R.Redraw) then return end
    local tracker = Module("QuestieTracker")
    if tracker and type(tracker.Update) == "function" then tracker:Update() end
end

local function Finish(ok, ...)
    drawing = false
    if not ok then error((...), 0) end                -- Questie's own error stays Questie's
    return ...
end

local installed
-- Wraps RecipeSection.Draw and TrackerLinePool.GetNextLine (Questie calls both through the module table).
function R.Install()
    if installed then return end
    local section, pool = Module("RecipeSection"), Module("TrackerLinePool")
    local draw, get = section and section.Draw, pool and pool.GetNextLine
    if type(draw) ~= "function" or type(get) ~= "function" then return end
    installed, db = true, U.DB("questie")
    section.Draw = function(...)
        drawing = true
        return Finish(pcall(draw, ...))
    end
    pool.GetNextLine = function(...)
        local line = get(...)
        if drawing and line and On() then U.SafeCall(Pin, line) end     -- installs only while on (lesson 37)
        return line
    end
    U.OnOriginal(function() U.SafeCall(R.Redraw) end, "Questie")
end

-- Only with the module on (Module.lua calls T.Install then); off draws the English again (lesson 37).
local install = T.Install
function T.Install(...)
    local n = install(...)
    U.SafeCall(R.Install)
    return n
end

local switchOff = L.SwitchOff
function L.SwitchOff(...)
    local done = switchOff(...)
    U.SafeCall(R.Redraw)
    return done
end
