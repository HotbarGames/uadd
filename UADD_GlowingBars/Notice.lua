-- UADD - Glowing Bars: its on-screen messages (the big text at the top: a missing buff, "running low" on a reagent, a
-- proc). Two kinds of FontString, both on a nameless frame on UIParent, in GameFontNormalHuge:
--   * the shared one (global WowkitNotices.text): the author's addons share it; one SetText draws every owner's
--     entry (WowkitNotices.entries: { owner, text }) joined by "\n". Only Glowing Bars' entries are read
--     (NoticeRead.lua); any other owner's line stays exactly as it is;
--   * its faded line (one per service, not shared): one line of its own.
-- What a line holds and how it is read: NoticeRead.lua. One part unknown: the whole line stays English (no half
-- lines); a "not now" is asked again later (every 2 s, 5 times, never in combat; lesson 34).
-- Off and the hold key: the English back where ours shows, then its own font (held: ours stays; lessons 23, 45).
-- Hooked at birth (Screen.lua Born hands each new text of its nameless frames here first), so its first draw is ours.
-- The shared text made by another addon of its author (at that addon's first message, any time): Screen.lua Born sees
-- that addon's nameless top frame and calls N.Soon(), which looks for the global on the next frame (no polling).

local _, ns = ...
local U = UADD

local N = {}
ns.Notice = N

local KEY = "gb"
local AGAIN, TRIES = 2, 5
local find = string.find
local CYR = "[\208\209][\128-\191]"

local Rd = ns.NoticeRead
local owned = setmetatable({}, { __mode = "k" })    -- fs -> "shared" or "faded"
local shown = setmetatable({}, { __mode = "k" })    -- fs -> { en, uk } while ours shows on it
local kept = setmetatable({}, { __mode = "k" })     -- fs -> its own font (U.CyrFix)
local tries = setmetatable({}, { __mode = "k" })    -- fs -> { en, n } while a name is "not now"
local putting = false

local function Get(fs)
    local ok, t = pcall(fs.GetText, fs)
    return ok and U.Plain(t) or nil
end
local function Put(fs, t)
    putting = true
    pcall(fs.SetText, fs, t)
    putting = false
    return Get(fs) == t
end

-- ── Drawing ─────────────────────────────────────────────────────────────────────────────────────

local function Draw(fs, en, uk)
    if not U.CyrFix(fs, kept) then return false end
    if Put(fs, uk) then return true end
    Put(fs, en)
    U.CyrUnfix(fs, kept)
    return false
end

local Look
local function Again(fs)
    local r = tries[fs]
    if not r or Get(fs) ~= r[1] then tries[fs] = nil return end
    if U.AfterCombat(function() U.SafeCall(Again, fs) end) then return end
    Look(fs)
end

Look = function(fs)
    local t, r = Get(fs), shown[fs]
    if r and t == r[2] then return end              -- ours already
    shown[fs] = nil
    if not t or t == "" or find(t, CYR) then
        if kept[fs] and not (t and find(t, CYR)) then U.CyrUnfix(fs, kept) end
        return
    end
    if not ns.On() then
        if kept[fs] then U.CyrUnfix(fs, kept) end
        return
    end
    Rd.Reset()
    local uk
    if owned[fs] == "shared" then uk = Rd.Shared(t) else uk = Rd.Ours(t) end
    if not uk then
        if kept[fs] then U.CyrUnfix(fs, kept) end
        if Rd.Waited() then
            local w = tries[fs]
            if not w or w[1] ~= t then w = { t, 0 } tries[fs] = w end
            if w[2] < TRIES and C_Timer and C_Timer.After then
                w[2] = w[2] + 1
                C_Timer.After(AGAIN, function() U.SafeCall(Again, fs) end)
            end
        end
        return
    end
    tries[fs] = nil
    shown[fs] = { t, uk }
    if ns.WordsWanted() then Draw(fs, t, uk) end
end

-- The post-hook: a plain pcall, not U.Safe, so it still gives the English back after an off for errors (lesson 19).
local Kind
local function OnText(fs)
    if putting then return end
    if owned[fs] == "faded" then Kind() end         -- the shared one: its global is set before its first SetText
    local ok, err = pcall(Look, fs)
    if ok then return end
    pcall(U.ReportError, tostring(err))
    if U.Fault then pcall(U.Fault, KEY, tostring(err)) end
end

local function Hook(fs, kind)
    if type(fs) ~= "table" or owned[fs] or type(fs.SetText) ~= "function" then return end
    owned[fs] = kind
    hooksecurefunc(fs, "SetText", OnText)
    OnText(fs)                                       -- drawn before the hook
end

-- The shared text, wherever it was made: hooked once it is there.
local function SharedNow()
    local g = rawget(_G, "WowkitNotices")
    local fs = type(g) == "table" and rawget(g, "text") or nil
    if type(fs) == "table" and not owned[fs] and ns.On() then Hook(fs, "shared") end
end

-- Is the shared text there and hooked? Cheap (one global read).
local function Hooked()
    local g = rawget(_G, "WowkitNotices")
    local fs = type(g) == "table" and rawget(g, "text") or nil
    return type(fs) == "table" and owned[fs] ~= nil
end

-- From Screen.lua Born: a text just made on a nameless frame of its file. A notice's own text (GameFontNormalHuge on
-- a frame on UIParent) is taken here; true: it is ours, the walker leaves it.
function N.Take(fs, frame)
    if owned[fs] then return true end
    local okO, o = pcall(fs.GetFontObject, fs)
    if not okO or o == nil or o ~= rawget(_G, "GameFontNormalHuge") then return false end
    local okP, p = pcall(frame.GetParent, frame)
    if not okP or p ~= rawget(_G, "UIParent") then return false end
    if not ns.On() then return true end
    Hook(fs, "faded")
    -- the shared text sets its global after this call returns: look again on the next frame
    if C_Timer and C_Timer.After then C_Timer.After(0, function() U.SafeCall(SharedNow) end) end
    return true
end

-- From Screen.lua Born: another addon made a nameless FULLSCREEN_DIALOG frame with a text (the author's other addons
-- make the shared text so, and set the global after): one look on the next frame, only while it is not hooked.
local soon = false
function N.Soon()
    if soon or Hooked() or not ns.On() or not (C_Timer and C_Timer.After) then return end
    soon = true
    C_Timer.After(0, function() soon = false U.SafeCall(SharedNow) end)
end

function N.Owns(fs) return owned[fs] ~= nil end

-- The shared one is "faded" until its global names it.
Kind = function()
    local g = rawget(_G, "WowkitNotices")
    local fs = type(g) == "table" and rawget(g, "text") or nil
    if type(fs) == "table" and owned[fs] == "faded" then owned[fs] = "shared" end
end

function N.Install()
    if not ns.On() then return end
    SharedNow()
    Kind()
    for fs in pairs(owned) do OnText(fs) end
end

-- The hold key and off: the English where ours shows; ours again only while wanted.
function N.Sync()
    Kind()
    local want = ns.WordsWanted()
    for fs, r in pairs(shown) do
        local ok = pcall(function()
            local t = Get(fs)
            if want and t == r[1] then Draw(fs, r[1], r[2])
            elseif not want and t == r[2] then Put(fs, r[1]) U.CyrUnfix(fs, kept) end
        end)
        if not ok then shown[fs] = nil end
    end
    if want then for fs in pairs(owned) do if not shown[fs] then OnText(fs) end end end
end

function N.Remove()
    N.Sync()
    for fs in pairs(shown) do shown[fs] = nil end
    Rd.Forget()
end

function N.Count() local n = 0 for _ in pairs(shown) do n = n + 1 end return n end
N.Line, N.Lines, N.Shared, N.Look, N.Hook = Rd.Line, Rd.Lines, Rd.Shared, Look, Hook      -- for the checks
