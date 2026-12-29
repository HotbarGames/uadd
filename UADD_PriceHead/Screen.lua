-- UADD - PriceHead: its own frames, by the core walker (U.Walk): each text that is a whole text of ours shows our
-- Ukrainian in UADD's Cyrillic font; off and the hold key give the English back where ours still shows (lesson 23).
--   * Its window (0.32.0) and the save button, by name. Both are made on first use, a page of the window when it is first
--     opened: a new frame with its name prefix, or a nameless one in a frame known here, starts a walk (lesson 2). It
--     fills a page again and again: each text goes through the walker's SetText hook. The first cell of a table's row
--     and the note beside a counter's icon hold an item's name: they are known by that place (lesson 56), and go to
--     WindowWords.lua. What it measures on a text is measured again on ours: Fit.lua.
--   * The line under a recipe in the profession window: a frame with no name, made when that window first opens. It is
--     looked for among the recipe form's children by what it shows (a text our words know), and only its one text is
--     given to the walker. PriceHead sets that text's font and then its text at each recipe: the walker's SetText hook
--     puts ours on again over the new font (lessons 83, 95).
-- Any error leaves the English as it was (U.Walk runs each hook under a pcall that reports and counts).

local _, ns = ...
local U = UADD

local S = {}
ns.Screen = S

local ROOTS = { "PriceHeadWindow", "PriceHeadSaveButton" }
local RETRY, TRIES = 1, 5                          -- a name not known yet: asked again, seconds and times

local craft, formHooked                            -- the line's FontString; the form we hooked

-- A text with a name that is not known yet is asked for again, a few times; all such texts share one timer. What was
-- given up (in a fight the names wait for its end) starts anew after the next fight: S.Fresh, Module.lua.
local weak = { __mode = "k" }
local waits, asks, asked = setmetatable({}, weak), setmetatable({}, weak), setmetatable({}, weak)
local timer = false
local W
local function Again()
    timer = false
    local list = waits
    waits = setmetatable({}, weak)
    if not ns.WordsWanted() then return end
    for fs in pairs(list) do W.Apply(fs) end
end
local function Wait(fs, en)
    if asked[fs] ~= en then asked[fs], asks[fs] = en, TRIES end
    waits[fs] = nil
    if asks[fs] <= 0 or not (C_Timer and C_Timer.After) then return end
    asks[fs] = asks[fs] - 1
    waits[fs] = true
    if timer then return end
    timer = true
    C_Timer.After(RETRY, ns.Guard(Again))
end
function S.Fresh()
    local any = false
    for fs, n in pairs(asks) do
        if n <= 0 then asks[fs], waits[fs], any = TRIES, true, true end
    end
    if any then Again() end
end

-- Does this text hold an item's name by its place: a row's first cell, the note beside a counter's icon?
-- (A frame or a field that addons may not read tells nothing: lesson 98.)
local function Place(fs)
    local f = U.ParentOf(fs)
    if not f then return nil end
    local cells = rawget(f, "cells")
    if U.CanRead(cells) then return cells[1] == fs and "cell" or nil end
    local icon = rawget(f, "note") == fs and rawget(f, "icon")
    return U.CanRead(icon) and icon:IsShown() and "name" or nil
end

local function Ours(en, fs)
    ns.Words.Fresh()
    local s = U.Plain(en)
    if not s or string.find(s, "^[%d+<\226][^|%a]*|c") then return nil end        -- a sum: no words in it
    local place = Place(fs)
    if not place then return ns.Words.Translate(s) end
    local V = ns.WindowWords
    return (place == "cell" and V.Cell or V.Name)(s)
end

-- A text it makes later on a frame already walked (a fourth line beside the chart): no new frame tells of it, so one walk
-- on the next frame. Heard only once its window is there (lesson 84).
local heard = false
local function NewText(owner) if ns.On() and W.Known(owner) then W.Later() end end
local function Hear()
    if rawget(_G, "PriceHeadWindow") == nil or not U.OnNewFontString then return end
    heard = true
    U.OnNewFontString(NewText)
end

W = U.Walk({
    key = "ph",
    title = "PriceHead",
    On = function() return ns.On() end,
    Wanted = function() return ns.WordsWanted() end,
    roots = ROOTS,
    Lookup = function(en, fs)
        local uk = Ours(en, fs)
        if not heard then Hear() end
        ns.Fit.Meet(fs)
        if uk or not ns.Words.Waited() then
            asked[fs], asks[fs], waits[fs] = nil, nil, nil
            return uk
        end
        Wait(fs, en)
        return nil, false
    end,
    prefix = "PriceHead",
    font = true,
    Mixed = function(t) return ns.WindowWords.Tail(t) ~= nil end,      -- the settings page's loot line, by the game's words
})
S.W = W

-- ── The profession window's line ─────────────────────────────────────────────────────────────

local function Form()
    local f = rawget(_G, "ProfessionsFrame")
    f = type(f) == "table" and f.CraftingPage
    f = type(f) == "table" and f.SchematicForm
    return type(f) == "table" and type(f.GetChildren) == "function" and f or nil
end

local function IsLine(frame)
    if type(frame) ~= "table" or type(frame.text) ~= "table" or type(frame.text.GetText) ~= "function" then return nil end
    if type(frame.GetName) == "function" and frame:GetName() ~= nil then return nil end
    local t = U.Plain(frame.text:GetText())
    if not t or t == "" then return nil end
    return ns.Words.IsCraft(t) and frame.text or nil
end

local function Find()
    if craft or not ns.On() then return end
    local form = Form()
    if not form then return end
    for _, child in ipairs(U.Children(form)) do
        local fs = IsLine(child)
        if fs then
            craft = fs
            W.Hook(fs)
            return
        end
    end
end
local function SafeFind() U.SafeCall(Find) end

local function Soon()
    if craft or not ns.On() then return end
    if C_Timer and C_Timer.After then C_Timer.After(0, SafeFind) else SafeFind() end
end

-- No price on the first recipe: no text to know the line by. So each recipe shown asks again, until it is found.
local function Opened()
    Soon()
    local form = Form()
    if craft or not form or formHooked == form or type(form.Init) ~= "function" then return end
    formHooked = form
    hooksecurefunc(form, "Init", ns.Guard(Soon))
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("TRADE_SKILL_SHOW")
ev:SetScript("OnEvent", function() if ns.On() then U.SafeCall(Opened) end end)

-- ── On, off, the hold key ────────────────────────────────────────────────────────────────────

function S.Install()
    if not ns.On() then return end
    W.Install()
    U.SafeCall(Opened)
end
-- On: walk again; off or held: the English back where ours shows.
function S.Sync()
    W.Sync()
    ns.Fit.All()
end
function S.Remove()
    W.Sync()
    W.Remove()
    W.Forget()
    ns.Fit.All()
end
function S.Later() W.Later() end
function S.Count() return W.Count() end
function S.Shown() return W.Shown() end
function S.Craft() return craft end                 -- for the checks
