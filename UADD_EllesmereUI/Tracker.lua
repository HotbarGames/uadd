-- UADD - EllesmereUI: its own quest tracker (the frame EUI_CustomQuestTracker of EllesmereUIQuestTracker).
-- Its rows are reused lines, each a nameless Button under the tracker's scroll child with one FontString (line.text);
-- the tracker sets line.kind and line.id, then line.text:SetText(English), then measures the height. We post-hook
-- SetText on each such FontString (hooksecurefunc on the object only, never the FontString metatable: lesson 12),
-- so ours is on before it measures. Which lines: U.OnNewFontString, a cheap test first (the frame's parent is the
-- tracker's scroll child, or the frame is its header); lines made before we loaded: found once by a walk.
--   * what each line says in ours: TrackerRead.lua (zones, quest titles, objectives by the U.UALL routes; our words
--     for its tags and globals). An unknown part or a "wait" answer: the whole line English (lessons 6, 7, 34, 40).
--     A "wait" asks again later, never kept: up to 5 times an episode (a Sync from Module, or a pass with no "wait",
--     starts a new one).
--   * its strings are ours only: the walker (Screen.lua) skips them by structure (T.Is), so the header is never
--     the walker's Ukrainian when the tracker is first hooked (the module off at login, then on).
--   * the "Quests" header (a Blizzard global): ours only on a line in a font with our letters (lesson 15).
--   * ours goes on a line only in a font with our letters: read back, else UADD's on that line (U.CyrFix), else
--     the English stays (lesson 45).
--   * hold key and off: the English back at once on each line we changed, then the tracker draws again (its own
--     public call) so the heights fit; never in a fight (lesson 36): then once at its end. Off: English first, then
--     the line's own font (U.CyrUnfix).
-- Hooks under a guard (pcall, U.ReportError, U.Fault, lesson 19); they look at the mode each time. No English of
-- EllesmereUI is stored here; the globals are the game's own.

local _, ns = ...
local U = UADD

local T = {}
ns.Tracker = T

local KEY = "eui"
local FRAME = "EUI_CustomQuestTracker"
local CYR = "[\208-\210][\128-\191]"
local MAXLEN, WAITS = 300, 5

local rec = setmetatable({}, { __mode = "k" })     -- fs -> { en = its English, kind, id = its row's, uk = ours or nil }
local kept = setmetatable({}, { __mode = "k" })    -- fs -> its own font (U.CyrFix)
local hooked = setmetatable({}, { __mode = "k" })  -- fs -> true: our SetText hook is on
local busy = false
local waits, waitOn, sawWait = 0, false, false
local sc, scOf, scKids                             -- the scroll child, the frame it was found under, its child count
local redrawWait = false
local fontHook = false

local function Fault(err)
    err = tostring(err)
    pcall(U.ReportError, err)
    if type(U.Fault) == "function" then pcall(U.Fault, KEY, err) end
end

local function Fighting() return type(InCombatLockdown) == "function" and InCombatLockdown() end

local function Mode()
    if not ns.On() then return "off" end
    if not ns.WordsWanted() or not (ns.Fonts and ns.Fonts.Live()) then return "back" end
    local eui = rawget(_G, "EllesmereUI")
    local loc = type(eui) == "table" and eui.LOCALE or nil
    if loc ~= nil and loc ~= "enUS" and loc ~= "enGB" then return "back" end   -- its own language setting wins
    return "ours"
end

local function Frame()
    local f = rawget(_G, FRAME)
    return type(f) == "table" and f or nil
end

-- The tracker's scroll child: the lines' parent (frame -> its ScrollFrame -> the scroll child).
local function ScrollChild(f)
    for _, c in ipairs(U.Children(f) or {}) do
        local okK, kind = pcall(c.GetObjectType, c)
        if okK and kind == "ScrollFrame" and type(c.GetScrollChild) == "function" then
            local ok, sc = pcall(c.GetScrollChild, c)
            if ok and type(sc) == "table" then return sc end
        end
    end
end
-- The same, kept (every CreateFontString in the game asks, lesson 12): found again only under another tracker frame,
-- or, none found yet, once that frame's child count changed; Each (fresh) looks again at each Sync.
local function Child(f, fresh)
    local n
    if scOf == f and not fresh then
        if sc then return sc end
        local ok, k = pcall(U.NumKids, f)
        n = ok and k or nil
        if n ~= nil and n == scKids then return nil end
    end
    sc, scOf, scKids = ScrollChild(f), f, n
    return sc
end

-- What a FontString is to us: "line" (a row's text), "header" (the "Quests" title), or nil (not ours to touch).
local function Role(fs)
    local okP, p = pcall(fs.GetParent, fs)
    if not okP or type(p) ~= "table" then return nil end
    if rawget(p, "text") ~= fs then return nil end
    local f = Frame()
    if not f then return nil end
    local okG, gp = pcall(p.GetParent, p)
    if not okG then return nil end
    if gp == f then return "header", p end
    if type(gp) == "table" and gp == Child(f) then return "line", p end
    return nil
end

-- ── Putting a text on a line ──────────────────────────────────────────────────────────────────

local function CyrOn(fs)
    local ok, p = pcall(fs.GetFont, fs)
    if ok and U.IsCyrFont(p) then return true end
    local okF, took = pcall(U.CyrFix, fs, kept)
    return okF and took == true
end

local function Put(fs, text)
    busy = true
    local ok = pcall(fs.SetText, fs, text)
    busy = false
    return ok
end

local Later
local function Wait()
    if waitOn or waits >= WAITS or not (C_Timer and C_Timer.After) then return end
    waitOn, waits = true, waits + 1
    C_Timer.After(2, function() waitOn = false U.SafeCall(Later) end)
end

-- One line, its English as the tracker set it: ours when the mode wants it and every part is known, else English.
local function Show(fs, role, line, en, mode)
    local kind, id = rawget(line, "kind"), rawget(line, "id")
    local r = rec[fs]
    if not r or r.en ~= en or r.kind ~= kind or r.id ~= id then       -- a reused line: its own row's answer only
        r = { en = en, kind = kind, id = id } rec[fs] = r
    end
    if mode == "ours" then
        local uk, wait = r.uk, nil
        if not uk then uk, wait = ns.TrackerRead(role, line, en) end
        if wait then sawWait = true Wait() end
        if uk and #uk <= MAXLEN * 2 and CyrOn(fs) then
            r.uk = uk
            if not Put(fs, uk) then Put(fs, en) end
            return true
        end
        r.uk = nil
    end
    local ok, t = pcall(fs.GetText, fs)
    if not (ok and U.Plain(t) == en) then Put(fs, en) end
    if kept[fs] then U.CyrUnfix(fs, kept) end      -- held: the core keeps UADD's font on (U.FontsKept)
    return false
end

-- The tracker's own SetText, just done: its English, before it measures the line.
local function After(fs, text)
    if busy then return end
    local en = U.Plain(text)                       -- the secret test first (lesson 35)
    if type(en) ~= "string" or en == "" or #en > MAXLEN or en:find(CYR) then
        rec[fs] = nil                              -- empty, or another addon's Cyrillic: not ours
        if kept[fs] then U.CyrUnfix(fs, kept) end
        return
    end
    local role, line = Role(fs)
    if not role then rec[fs] = nil return end
    Show(fs, role, line, en, Mode())
end
-- Not U.Safe (lesson 19): the hook must still give the English after an off for errors. Errors: reported and
-- counted as U.Safe does (ns.Guard's way; Module.lua loads after this file).
local function Hooked(...)
    local ok, err = pcall(After, ...)
    if not ok then busy = false Fault(err) end
end

local function Hook(fs)
    if hooked[fs] or type(fs) ~= "table" or type(fs.SetText) ~= "function" then return end
    if pcall(hooksecurefunc, fs, "SetText", Hooked) then hooked[fs] = true end
end

-- A frame where the tracker made a FontString: its header or a row (cheap test first: the tracker exists). Off:
-- nothing hooked (lesson 37); the lines made meanwhile are found by the walk at the next on (All).
local function NewFont(frame)
    local f = Frame()
    if not f or type(frame) ~= "table" or not ns.On() or U.GameMade(frame) then return end
    local okP, p = pcall(frame.GetParent, frame)
    if not okP or type(p) ~= "table" or (p ~= f and p ~= Child(f)) then return end
    for _, r in ipairs(U.Regions(frame) or {}) do
        local okK, kind = pcall(r.GetObjectType, r)
        if okK and kind == "FontString" then Hook(r) end
    end
end

-- Lines made before we loaded: hooked, and their text now read.
local function Each(fn)
    local f = Frame()
    if not f then return end
    local list = {}
    for _, c in ipairs(U.Children(f) or {}) do list[#list + 1] = c end
    local child = Child(f, true)
    for _, c in ipairs(child and U.Children(child) or {}) do list[#list + 1] = c end
    for _, c in ipairs(list) do
        local fs = rawget(c, "text")
        if type(fs) == "table" and type(fs.GetText) == "function" then fn(fs, c) end
    end
end

-- Its draw again (its public call), so each changed line is measured again; never in a fight.
local function Redraw(lines)
    for line in pairs(lines) do pcall(rawset, line, "lastText", nil) end
    local eui = rawget(_G, "EllesmereUI")
    local fn = type(eui) == "table" and rawget(eui, "RefreshQuestTrackerRows")
    if type(fn) == "function" then
        local ok, err = pcall(fn)
        if not ok then Fault(err) end
    end
end

-- Every line with the state of now (hold, release, on, off, a "wait" answered).
local function All(mode)
    local lines = {}
    sawWait = false
    Each(function(fs, line)
        if mode ~= "off" then Hook(fs) end        -- an undo installs nothing (lesson 37)
        local okT, t = pcall(fs.GetText, fs)
        t = okT and U.Plain(t)
        if not t or t == "" then return end
        local r = rec[fs]
        local en = (r and (t == r.en or t == r.uk)) and r.en or t
        if en:find(CYR) then return end           -- another addon's Ukrainian: leave it
        local role = Role(fs)
        if not role then return end
        local before = t
        if mode == "ours" and r and t == r.en then r.uk = nil end   -- ask again (a "wait" may be answered)
        Show(fs, role, line, en, mode)
        local okA, after = pcall(fs.GetText, fs)
        if okA and U.Plain(after) ~= before and role == "line" then lines[line] = true end
    end)
    if not sawWait then waits = 0 end             -- no "wait" left: the next one starts a new episode
    if next(lines) then Redraw(lines) end
end

local function Sync()
    if Fighting() then
        if not redrawWait then
            redrawWait = true
            local function Again()
                if U.AfterCombat(Again) then return end
                redrawWait = false
                Sync()
            end
            U.AfterCombat(Again)
        end
        return
    end
    All(Mode())
end
function T.Sync() waits = 0 Sync() end            -- from Module (on, hold, release): a new episode of asks
function Later() if ns.On() then Sync() end end

-- Off, before the addon's own font comes back: the English on each line of ours (in a fight: false, Sync later).
function T.Back()
    if Fighting() then return false end
    All("off")
    return true
end

function T.Install()
    if not ns.On() then return end
    if not fontHook then fontHook = U.OnNewFontString(NewFont) end
end

function T.Owns(fs) return hooked[fs] == true end
function T.Is(fs) return type(fs) == "table" and Role(fs) ~= nil end   -- its header or a row's text, hooked or not
function T.Kept() local n = 0 for _ in pairs(kept) do n = n + 1 end return n end
T.Read = function(fs) local role, line = Role(fs) return role, line end   -- for the checks
