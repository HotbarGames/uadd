-- UADD - Leatrix Sounds: its windows, walked by the core walker (U.Walk): each text of theirs that is a whole text of ours
-- (or a line it glues from texts of ours: Words.lua) shows our Ukrainian, in UADD's Cyrillic font (lesson 32); off and the
-- hold key give the English back where ours still shows (lesson 23). Its text table, its lists (ListData, the kit
-- view's labels and headings), its saved data and the game's globals are never written: ours goes in at the draw
-- (lessons 14, 15).
--   * Its main panel: Leatrix Sounds gives it a random name ("F" and 16 letters or digits, its CreateRandomName) and
--     puts that name into the game's UISpecialFrames (the Escape list). Leatrix Plus and Leatrix Maps do the same in
--     the same shape (lesson 66), so a frame named there in that shape is a root only when it was seen made by its
--     files (U.OnNewFrame and the stack, hooked from this file's load: its panel is made at its login, after). Every window of it but two is a nameless child of that panel (its menus, its settings page and
--     help, its tabs, its kit view, its loading panel). A frame made later in that shape starts a look again on the
--     next frame (U.OnNewFrame), and the walker itself looks again when a nameless frame is made under a frame it
--     knows (lesson 2).
--   * Hidden ones (lesson 48): a hidden frame is left out of the walk and gets an OnShow hook (U.HookScript, lesson
--     49); its show walks only that frame, on the next frame, never in combat (lesson 36).
--   * Its two pop-ups on UIParent, nameless: its language list (made at its login) and its one-row list for a journal
--     entry with no game menu (made on first open) are found as they are made, also while off: a nameless Frame on
--     UIParent made by its file (the stack, only then) arms a look at the next nameless Button made, by its file, on
--     such a frame, until the next frame. The language list is also looked for by its shape (rows that each hold a
--     number value, a tick and a text, in order; neither sibling Leatrix addon has one), should the stack miss it.
--     Both become roots.
--   * Never touched: its sound list rows that hold a sound file (its click reads the row's text back and wants the
--     file's "#"; Lookup refuses any text with "#"), its search box (a text box: never walked), its kit numbers (no
--     key of ours), key names, mob, mount and pet names (game names: no key of ours; a line glued around one stays
--     English, Words.lua). Its Settings canvas holds only its name, a game title, a web address and its command:
--     not walked.
-- Any error leaves the English as it was (U.Walk runs each hook under a pcall that reports and counts).

local _, ns = ...
local U = UADD
local byte, find = string.byte, string.find

local S = {}
ns.Screen = S

local FROM = "AddOns[/\\]Leatrix_Sounds[/\\]"

-- Its random frame name: 17 bytes, "F" and letters or digits only (its CreateRandomName).
local function Random(name)
    return type(name) == "string" and #name == 17 and byte(name, 1) == 70 and not find(name, "[^%w]")
end

local made = {}                  -- names of its random frames seen made by its files (the stack at CreateFrame)
local isRoot = {}                -- frames given to the walker as roots (shown when met); never left out
local waiting = {}               -- hidden frame -> its OnShow script as seen after our hook
local popups, npopups = {}, 0    -- its nameless pop-ups on UIParent, as found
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
-- On again (lesson 15): a kept page open now shows no OnShow; walk each one open now, as its show does.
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
    if type(f) ~= "table" or type(f.IsShown) ~= "function" or U.WalkFrames.Forbidden(f) then return end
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

-- Its language list: a nameless frame on UIParent at the pop-up strata, whose children are rows in order, each with
-- its number value (1, 2, ...), a tick texture and a text (Leatrix_Sounds.lua 1594-1635). Plain reads only.
local function LangList(f)
    if type(f) ~= "table" or U.WalkFrames.Forbidden(f) or U.WalkFrames.Name(f) then return false end
    local okS, strata = pcall(f.GetFrameStrata, f)
    if not okS or strata ~= "FULLSCREEN_DIALOG" then return false end
    local kids = U.Children(f)
    if #kids < 2 then return false end
    local i = 0
    for _, c in ipairs(kids) do
        if not (type(c) == "table" and rawget(c, "uaddLang")) then   -- our «Українська» row (Lang.lua) is not its
            i = i + 1
            if type(c) ~= "table" or rawget(c, "value") ~= i or type(rawget(c, "Check")) ~= "table"
                or type(rawget(c, "Text")) ~= "table" then
                return false
            end
        end
    end
    return i >= 2
end

local function AddPopup(f)
    if popups[f] or npopups >= 8 then return end
    popups[f], npopups = true, npopups + 1
end

-- Looked for among UIParent's children at most 3 times (each walk until found): one pass, cheap tests first.
local scans, langFound = 0, false
local function Scan()
    if langFound or scans >= 3 then return end
    scans = scans + 1
    local up = rawget(_G, "UIParent")
    if type(up) ~= "table" then return end
    for _, f in ipairs(U.Children(up)) do
        if LangList(f) then
            langFound = true
            AddPopup(f)
            return
        end
    end
end

local function Roots()
    local list = {}
    local sf = rawget(_G, "UISpecialFrames")
    if type(sf) == "table" then
        for i = 1, #sf do
            local name = sf[i]
            if Random(name) and made[name] then Take(list, rawget(_G, name)) end
        end
    end
    Scan()
    for f in pairs(popups) do Take(list, f) end
    return list
end

local function Skip(f)
    if ns.Pick and ns.Pick.IsDrop(f) then return true end    -- its language button: ours or its own text (Lang.lua)
    return Hidden(f)
end

local W = U.Walk({
    key = "ls",
    title = "Leatrix Sounds",
    On = function() return ns.On() end,
    Wanted = function() return ns.WordsWanted() end,
    roots = Roots,
    skip = Skip,
    Lookup = function(en)
        if type(en) ~= "string" or find(en, "#", 1, true) then return nil end   -- a sound file row: never ours
        return ns.Words.Translate(en)
    end,
    font = true,
    hints = false,                                 -- its search box: never touched
    depth = 30,
})
S.W = W

-- A frame made: its random-name shape (look for roots again on the next frame, by then it is in UISpecialFrames),
-- or one of its nameless pop-ups on UIParent (see the top). The cheapest tests first (lesson 12): the name's length
-- and first byte; for a nameless frame, its parent is UIParent (a compare) or a look is armed (a flag).
-- A frame in the random-name shape is noted as its own only when its files made it (lesson 66: Leatrix Plus and
-- Leatrix Maps name theirs in the same shape), also while off, so an "on" later knows it.
local armed = false
local function Disarm() armed = false end
local function OnNewFrame(kind, name, parent)
    if name ~= nil then
        if type(name) ~= "string" or #name ~= 17 or byte(name, 1) ~= 70 or not Random(name) then return end
        if not made[name] and U.CalledFrom(FROM) then made[name] = true end
        if made[name] and ns.On and ns.On() then W.Later() end
        return
    end
    -- noted also while off: its language list is made at its login. Both pop-ups found (each is made once): no more look.
    if type(parent) ~= "table" or npopups >= 2 then return end
    local up = rawget(_G, "UIParent")
    if parent == up then
        -- No stack walk here (lesson 12: any addon makes nameless frames on UIParent): a flag only; the stack proof
        -- runs on the rarer nameless Button made on such a frame, below.
        if kind ~= "Frame" or armed then return end
        armed = true
        if C_Timer and C_Timer.After then C_Timer.After(0, Disarm) else armed = false end
        return
    end
    if not armed or popups[parent] then return end
    if kind ~= "Button" or U.WalkFrames.Name(parent) or U.WalkFrames.Forbidden(parent) then return end
    local ok, pp = pcall(parent.GetParent, parent)
    if not ok or pp ~= up or not U.CalledFrom(FROM) then return end
    armed = false
    AddPopup(parent)
    if ns.On and ns.On() then W.Later() end
end

-- Hooked when this file loads (after Leatrix Sounds' file, before its login work makes its main panel), so its panel
-- made at login counts. Not ns.Guard (Module.lua loads later): the same pcall, report and count (5: off).
local function Guarded(kind, name, parent)
    local ok, err = pcall(OnNewFrame, kind, name, parent)
    if ok then return end
    pcall(U.ReportError, tostring(err))
    if U.Fault then pcall(U.Fault, "ls", tostring(err)) end
end
local frameHook = U.OnNewFrame(Guarded)
function S.Install()
    if not ns.On() then return end
    if not frameHook then frameHook = U.OnNewFrame(Guarded) end
    W.Install()
end
-- On: walk again (and the kept pages open now); off or held: the English back where ours shows.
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
S.Random, S.LangList, S.OnNewFrame = Random, LangList, OnNewFrame   -- for the checks
function S.Made(name) return made[name] == true end
function S.Popups() return npopups end
