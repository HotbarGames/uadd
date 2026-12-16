-- UADD - Leatrix Plus: its windows, walked by the core walker (U.Walk): each text of theirs that is a whole text of
-- ours shows our Ukrainian, in UADD's Cyrillic font (lesson 32); off and the hold key give the English back where
-- ours still shows (lesson 23). Its text table, its saved data and the game's globals are never written.
--   * Its windows: Leatrix Plus gives its main panel, each option panel, its recent chat window and its flight
--     report a random name ("F" and 16 letters or digits) and puts that name into the game's UISpecialFrames (the
--     Escape list). Leatrix Maps and Leatrix Sounds do the same in the same shape (lesson 66), so a frame named there
--     in that shape is a root only when it is Leatrix Plus's: seen made by its files (U.OnNewFrame and the stack,
--     from this file's load on, so its panels made at login count), or its main panel, made when its file loads,
--     before ours (its title is the addon's name). Also its fixed LeaPlusGlobal* frames (the help panel, the mute
--     panel, the minimap button bar, its small buttons). A frame it makes later in that shape starts a look again on
--     the next frame, so panels made at login or on first open are covered (lesson 2).
--   * Hidden ones (lesson 48): it builds about a hundred option panels and keeps them hidden, and the main panel
--     keeps its ten pages hidden. A hidden frame is left out of the walk and gets an OnShow hook (U.HookScript,
--     lesson 49); its show walks only that frame, on the next frame, never in combat (lesson 36).
--   * Left out: its info card (LeaPlusGlobalInfoCard: game names and values) and its secure flare buttons. The Media
--     page's sound names stay English through the data (tools/lp_rules.py). Its Settings canvas holds only names
--     and a web address: not walked. Its search box: only its hint label (lesson 44), never the typed text.
--   * The player's own texts stay as typed (lesson 13): the rows of its minimap button list show other addons'
--     titles (a row with `entryName`) or names the player typed (`entryToken`), never ours, told by where they are;
--     a text box's typed text is never touched (only a hint label in it whose text differs from the typed one).
--   * A label it copies from a text of ours (lesson 45) gets the English back before the walk makes it ours (Copies).
-- Any error leaves the English as it was (U.Walk runs each hook under a pcall that reports and counts).

local _, ns = ...
local U = UADD
local sub, byte, find = string.sub, string.byte, string.find

local S = {}
ns.Screen = S

local FIXED = { "LeaPlusGlobalHelpPanel", "LeaPlusGlobalMutePanel", "LeaPlusGlobalMinimapCombinedButtonFrame",
    "LeaPlusGlobalInfoButton", "LeaPlusGlobalVolumeButton", "LeaPlusGlobalTrainAllButton",
    "LeaPlusGlobalDressupAnim", "LeaPlusGlobalTransmogAnim" }
local PREFIX = "LeaPlusGlobal"
-- Frames of its prefix the walker leaves alone: the info card (game names), the secure flares, the key buttons.
local SKIP_PREFIX = { "LeaPlusGlobalInfoCard", "LeaPlusGlobalFlare", "LeaPlusGlobalKey" }

-- Its random frame name: 17 bytes, "F" and letters or digits only (its CreateRandomName).
local function Random(name)
    return type(name) == "string" and #name == 17 and byte(name, 1) == 70 and not find(name, "[^%w]")
end

local TITLE, FROM = "Leatrix Plus", "AddOns[/\\]Leatrix_Plus[/\\]"
local made = {}                  -- names of its random frames seen made by its files (the stack at CreateFrame)

-- Its main panel (made before ours): a title text that is the addon's name.
local function Main(f)
    local t = rawget(f, "mt")
    if type(t) ~= "table" or U.WalkFrames.Kind(t) ~= "FontString" then return false end
    return U.Plain(t:GetText()) == TITLE
end
local function Its(f, name)
    if made[name] then return true end
    local ok, yes = pcall(Main, f)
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

local function Skipped(name)
    if type(name) ~= "string" then return false end
    for i = 1, #SKIP_PREFIX do
        local p = SKIP_PREFIX[i]
        if sub(name, 1, #p) == p then return true end
    end
    return false
end

-- Each candidate: shown, a root; hidden, hooked to walk on its show.
local function Take(list, f, name)
    if type(f) ~= "table" or Skipped(name) or type(f.IsShown) ~= "function" then return end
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
    for _, name in ipairs(FIXED) do Take(list, rawget(_G, name), name) end
    local sf = rawget(_G, "UISpecialFrames")
    if type(sf) == "table" then
        for i = 1, #sf do
            local name = sf[i]
            if Random(name) then
                local f = rawget(_G, name)
                if type(f) == "table" and Its(f, name) then Take(list, f, name) end
            end
        end
    end
    return list
end

-- Lesson 13: a row of its minimap button list shows another addon's title (`entryName`) or, under "not loaded", a
-- name the player typed (`entryToken`), in the row's `text`: never ours, told by where it is.
local typed, ntyped = {}, 0
local function PlayerLabel(fs)
    if type(fs) ~= "table" or type(fs.GetParent) ~= "function" then return false end
    local ok, row = pcall(fs.GetParent, fs)
    if not ok or type(row) ~= "table" or rawget(row, "text") ~= fs
        or (rawget(row, "entryName") == nil and rawget(row, "entryToken") == nil) then
        return false
    end
    local t = U.Plain(fs.GetText and fs:GetText())
    if t and not typed[t] then
        if ntyped >= 400 then typed, ntyped = {}, 0 end
        typed[t], ntyped = true, ntyped + 1
    end
    return true
end
-- For U.Missed: a text seen on such a row.
function S.Typed(s) return type(s) == "string" and typed[s] == true end

-- A copy of a text of ours (lesson 45). Each option panel it makes on a first click copies the main panel's reload
-- note into a new label of its own, in a game font with no Cyrillic. Made after our walk, that copy is our
-- Ukrainian: boxes. The walker leaves Cyrillic as it is, so before it hooks a frame's texts, such a copy (our
-- Ukrainian, in a font with no Cyrillic, not ours on record, not the player's) gets the English that Ukrainian came
-- from; the walk then makes it ours in our font, and off and the hold key give its English back as for any text of
-- ours. `back` is filled from the walker's own answers (Ukrainian -> its English, the first one kept: two English
-- texts with one Ukrainian are both whole English of the addon).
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
            if en and not S.W.Ours(r) and not PlayerLabel(r) then
                local okF, path = pcall(r.GetFont, r)
                if okF and not U.IsCyrFont(path) then pcall(r.SetText, r, en) end
            end
        end
    end
end

local function Skip(f, name)
    if Skipped(name) then return true end
    if ns.Pick and ns.Pick.IsDrop(f) then return true end    -- its language button: ours or its own text (Lang.lua)
    if Hidden(f) then return true end
    local ok, err = pcall(Copies, f)
    if not ok then                                   -- reported and counted (5: off), the walk goes on
        pcall(U.ReportError, tostring(err))
        if U.Fault then pcall(U.Fault, "lp", tostring(err)) end
    end
    return false
end

local W = U.Walk({
    key = "lp",
    title = "Leatrix Plus",
    On = function() return ns.On() end,
    Wanted = function() return ns.WordsWanted() end,
    roots = Roots,
    skip = Skip,
    Lookup = function(en, fs)
        if type(fs) == "table" and PlayerLabel(fs) then return nil, false end
        local uk, keep = ns.Words.Translate(en)
        if type(uk) == "string" and uk ~= "" then Remember(en, uk) end
        return uk, keep
    end,
    prefix = PREFIX,
    font = true,
    hints = true,                                  -- a text box: its hint label only, never the typed text (lesson 44)
    depth = 30,
})
S.W = W

-- A frame made in its random-name shape: by its files, it is one of its windows (noted by name, also while off, so an
-- "on" later knows it); look for roots again on the next frame (by then it is in UISpecialFrames). The cheapest test
-- first (lesson 12): the name's length and first byte, then the stack, only for that shape. Hooked when this file
-- loads (after Leatrix Plus's, before its login work makes its panels); an error is reported and counted (5: off).
local function Seen(name)
    if not Random(name) then return end
    if not made[name] and U.CalledFrom(FROM) then made[name] = true end
    if made[name] and ns.On and ns.On() then W.Later() end
end
local function OnNewFrame(_, name)
    if type(name) ~= "string" or #name ~= 17 or byte(name, 1) ~= 70 then return end
    local ok, err = pcall(Seen, name)
    if not ok then
        pcall(U.ReportError, tostring(err))
        if U.Fault then pcall(U.Fault, "lp", tostring(err)) end
    end
end
local frameHook = U.OnNewFrame(OnNewFrame)

function S.Install()
    if not ns.On() then return end
    if not frameHook then frameHook = U.OnNewFrame(OnNewFrame) end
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
S.Random, S.PlayerLabel, S.Its = Random, PlayerLabel, Its   -- for the checks
