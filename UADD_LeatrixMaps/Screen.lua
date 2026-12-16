-- UADD - Leatrix Maps: its options windows, walked by the core walker (U.Walk): each text of theirs that is a whole
-- text of ours shows our Ukrainian, in UADD's Cyrillic font (lesson 32); off and the hold key give the English back
-- where ours still shows (lesson 23). Its text table, its saved data and the game's globals are never written.
--   * Its windows: Leatrix Maps gives its main panel (PageF) and each option panel (CreatePanel) a random name ("F" and
--     16 letters or digits) and puts that name into the game's UISpecialFrames (the Escape list). Leatrix Plus does
--     the same in the same shape, so a frame of that shape is ours only when it is Leatrix Maps': made by its files
--     (seen at CreateFrame, U.OnNewFrame and the stack), or, made before this module loaded, its main panel (its
--     title is the addon's name) or an option panel in the shape CreatePanel gives (Panel below). A frame it makes
--     later in that shape starts a look again on the next frame, so panels made at login are covered (lesson 2).
--   * Hidden ones (lesson 48): it builds its option panels and keeps them hidden, and its language list. A hidden
--     frame is left out of the walk and gets an OnShow hook (U.HookScript, lesson 49); its show walks only that frame,
--     on the next frame, never in combat (lesson 36). On again, an open one is walked at once (OpenPages).
--   * Left out: its world map parts (Pins.lua: its own tooltips, pins, zone menus), its Settings canvas (names and a
--     web address only: not walked), its arrow tool, its game-style map theme (none of them is a root here). Its key
--     buttons show a key's name in green: not a text of ours, it stays. Its sliders show numbers only.
--   * Words set once at load (lesson 15): the main panel's version line (its brand and version: not ours, it stays),
--     the reload note each option panel copies from the main panel (Copies), the language list's names (language
--     names stay; the automatic setting's name is ours where it shows).
--   * Widths: it sizes a button by its English label once and caps a checkbox label at its English width; this file
--     never sets a size (lesson 5): our words for those places are measured in the data (tools/lm_rules.py).
-- Any error leaves the English as it was (U.Walk runs each hook under a pcall that reports and counts).

local _, ns = ...
local U = UADD
local byte, find = string.byte, string.find

local S = {}
ns.Screen = S

local KEY, TITLE = "lm", "Leatrix Maps"
local FROM = "AddOns[/\\]Leatrix_Maps[/\\]"

-- Its random frame name: 17 bytes, "F" and letters or digits only (its CreateRandomName).
local function Random(name)
    return type(name) == "string" and #name == 17 and byte(name, 1) == 70 and not find(name, "[^%w]")
end

-- Names of its random frames seen made by its files (the stack at CreateFrame).
local made = {}

local function Kind(x, kind)
    return type(x) == "table" and U.WalkFrames.Kind(x) == kind
end
local function TextOf(fs)
    if not Kind(fs, "FontString") then return nil end
    local ok, t = pcall(fs.GetText, fs)
    return ok and U.Plain(t) or nil
end

-- Its main panel, made at its load (before ours): a title text that is the addon's name, a version line under it.
-- An option panel made before ours (only when this module was turned on late): its title, its version-line copy, its
-- close, reset and back buttons, and no help button (Leatrix Plus's panels have one).
local function Panel(f)
    if TextOf(rawget(f, "mt")) == TITLE and Kind(rawget(f, "v"), "FontString") then return true end
    return Kind(rawget(f, "f"), "FontString") and Kind(rawget(f, "v"), "FontString")
        and Kind(rawget(f, "c"), "Button") and Kind(rawget(f, "r"), "Button") and Kind(rawget(f, "b"), "Button")
        and rawget(f, "h") == nil and rawget(f, "mt") == nil
end

local function Its(f, name)
    if made[name] then return true end
    local ok, yes = pcall(Panel, f)
    return ok and yes == true
end

local isRoot = {}                -- frames given to the walker as roots (shown when met); never left out
local waiting = {}               -- hidden frame -> its OnShow script as seen after our hook
local toWalk, queued = {}, false

local function WalkShown()
    queued = false
    if not ns.On() or not S.W then toWalk = {} return end
    if U.AfterCombat(WalkShown) then queued = true return end
    local list = toWalk
    toWalk = {}
    for f in pairs(list) do
        local ok, open = pcall(f.IsShown, f)
        if ok and open then pcall(S.W.Walk, f) end
    end
end
local function OnPageShow(f)
    if not ns.On() or type(f) ~= "table" then return end
    toWalk[f] = true
    if queued then return end
    queued = true
    if C_Timer and C_Timer.After then C_Timer.After(0, WalkShown) else WalkShown() end
end
-- On again (lesson 48): a kept panel open now shows no OnShow; walk each one open now, as its show does.
local function OpenPages()
    for f in pairs(waiting) do
        local ok, open = pcall(f.IsVisible, f)
        if ok and open then OnPageShow(f) end
    end
end

-- A hidden frame (not a root): hooked on its show, left out of this walk. Its own SetScript("OnShow") drops our hook
-- (lesson 2): each look compares the script with the one seen after hooking and hooks again.
local function Hidden(f)
    if isRoot[f] or type(f) ~= "table" or type(f.IsShown) ~= "function" then return false end
    local ok, open = pcall(f.IsShown, f)
    if not ok or open ~= false then return false end
    if U.WalkFrames.Protected(f) then return false end
    local seen = waiting[f]
    if seen == nil or (seen and type(f.GetScript) == "function" and f:GetScript("OnShow") ~= seen) then
        if type(f.HookScript) ~= "function" or not U.HookScript(f, "OnShow", OnPageShow) then return false end
        waiting[f] = type(f.GetScript) == "function" and f:GetScript("OnShow") or false
    end
    return true
end

-- Each candidate: shown, a root; hidden, hooked to walk on its show.
local function Take(list, f)
    if type(f) ~= "table" or type(f.IsShown) ~= "function" then return end
    local ok, open = pcall(f.IsShown, f)
    if not ok then return end
    if open then
        isRoot[f] = true
        list[#list + 1] = f
    else
        isRoot[f] = nil
        Hidden(f)
    end
end

local function Roots()
    local list = {}
    local sf = rawget(_G, "UISpecialFrames")
    if type(sf) == "table" then
        for i = 1, #sf do
            local name = sf[i]
            if Random(name) then
                local f = rawget(_G, name)
                if type(f) == "table" and Its(f, name) then Take(list, f) end
            end
        end
    end
    return list
end

-- A copy of a text of ours (lesson 45). Each option panel it makes copies the main panel's reload note into a new
-- label of its own, in a game font with no Cyrillic. Made after our walk, that copy is our Ukrainian: boxes. The
-- walker leaves Cyrillic as it is, so before it hooks a frame's texts, such a copy (our Ukrainian, in a font with no
-- Cyrillic, not ours on record) gets the English that Ukrainian came from; the walk then makes it ours in our font,
-- and off and the hold key give its English back as for any text of ours. `back` is filled from the walker's own
-- answers (Ukrainian -> its English, the first one kept).
local back, nback = {}, 0
local function Remember(en, uk)
    if back[uk] ~= nil then return end
    if nback >= 2000 then back, nback = {}, 0 end
    back[uk], nback = en, nback + 1
end
local function Copies(f)
    if nback == 0 or not S.W then return end
    for _, r in ipairs(U.Regions(f)) do
        if U.WalkFrames.Kind(r) == "FontString" and not U.WalkFrames.Forbidden(r) then
            local okT, t = pcall(r.GetText, r)
            local en = okT and back[U.Plain(t) or ""]
            if en and not S.W.Ours(r) then
                local okF, path = pcall(r.GetFont, r)
                if okF and not U.IsCyrFont(path) then pcall(r.SetText, r, en) end
            end
        end
    end
end

local function Skip(f)
    if ns.Pick and ns.Pick.IsDrop(f) then return true end    -- its language button: ours or its own text (Lang.lua)
    if Hidden(f) then return true end
    local ok, err = pcall(Copies, f)
    if not ok then                                   -- reported and counted (5: off), the walk goes on
        pcall(U.ReportError, tostring(err))
        if U.Fault then pcall(U.Fault, KEY, tostring(err)) end
    end
    return false
end

local W = U.Walk({
    key = KEY,
    title = TITLE,
    On = function() return ns.On() end,
    Wanted = function() return ns.WordsWanted() end,
    roots = Roots,
    skip = Skip,
    Lookup = function(en)
        local uk, keep = ns.Words.Raw(en)
        if type(uk) == "string" and uk ~= "" then Remember(en, uk) end
        return uk, keep
    end,
    font = true,
    hints = false,                                 -- no text box of its own is ours
    depth = 30,
})
S.W = W

-- A frame made in its random-name shape: by its files, it is one of its windows (noted by name); look for roots again
-- on the next frame (by then it is in UISpecialFrames). The cheapest test first (lesson 12): the name's length and
-- first byte, then the stack, only for that shape. Noted on or off, from this module's load (S.Watch, called by
-- Module.lua's load; lesson 66): turned on later ("/uadd lm off" before a reload), its windows made meanwhile are
-- still known as its own. It only notes a name; the look again is only while on.
local frameHook = false
local function OnNewFrame(_, name)
    if type(name) ~= "string" or #name ~= 17 or byte(name, 1) ~= 70 then return end
    if not Random(name) or made[name] then return end
    if U.CalledFrom(FROM) then
        made[name] = true
        if ns.On() then W.Later() end
    end
end
function S.Watch()
    if not frameHook then frameHook = U.OnNewFrame(ns.Guard(OnNewFrame)) end
end

function S.Install()
    if not ns.On() then return end
    S.Watch()
    W.Install()
end
-- On: walk again (and the kept panels open now); off or held: the English back where ours shows.
function S.Sync()
    W.Sync()
    if ns.On() then OpenPages() end
end
function S.Remove()
    W.Sync()
    W.Remove()
    W.Forget()
end
function S.Later() W.Later() end
function S.Count() return W.Count() end
function S.Roots() return Roots() end               -- Lang.lua: its language drop-down and list are under these
function S.Shown() return W.Shown() end
S.Random, S.Its, S.Panel = Random, Its, Panel      -- for the checks
