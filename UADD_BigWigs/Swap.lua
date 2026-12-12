-- UADD - BigWigs: the texts of a fight, on the FontStrings BigWigs draws into (its timer bars' labels, its messages,
-- its emphasized message, the info box, the countdown, the anchors' titles). BigWigs keeps every object of its own
-- private (its core, its plugins, its message list are file locals; its globals are proxies that take no write), so
-- nothing of BigWigs is wrapped: Find.lua finds those FontStrings, and each gets here, as in UADD_DBM, two post-hooks
-- (SetText, SetFont) and, while ours may show on it, one field of ours: GetText.
--   * Sending stays English. BigWigs finds and stops a bar by reading its label back (the bar library's GetLabel
--     reads the label's GetText; its restyle reads it and sets it again). Our GetText gives the English the addon set
--     whenever ours, or any other Cyrillic, shows over it, and the drawn text otherwise (new English, a secret value,
--     no string). Ours goes on a FontString only while that field is ours (Cover); a field someone else put there
--     first leaves that FontString English. Nothing BigWigs sends reads a drawn text.
--   * A bar of the shared bar library may later serve another addon: ours goes on a label only while its bar holds
--     BigWigs' data (Mine).
--   * Off: the English back where ours still shows (lesson 23), its own font after it (lesson 45), then the field
--     taken away (rawset nil: the FontString's own method again, lesson 37).
--   * Cheap in a fight (lesson 12): one table look-up for a text not ours; each FontString keeps its last English and
--     ours; the words keep a cache.
--   * Ours only in UADD's Cyrillic font (U.CyrFix, read back); no font: the English. The addon's SetFont after ours (its
--     profile update, a bar's style): ours goes on over it (lesson 83). Held: the English, in our font.
-- Any error leaves the English as it was.

local _, ns = ...
local U = UADD
local find = string.find
local CYR = "[\208-\210]"

local S = {}
ns.Swap = S

local W = ns.Words
local method = {}                                    -- fs -> its own GetText (its hooks are on for good)
local rec = setmetatable({}, { __mode = "k" })      -- fs -> { en, uk } while ours shows
local last = setmetatable({}, { __mode = "k" })     -- fs -> { en, uk or false }: the last text asked
local kept = setmetatable({}, { __mode = "k" })     -- fs -> its own font (U.CyrFix)
local barOf = setmetatable({}, { __mode = "k" })    -- a bar's label -> its bar
local plug = {}                                      -- the plugins' FontStrings (a few dozen, for good)
local busy, fixing, installed, pending = false, false, false, false
local count = 0

local function Report(err)
    pcall(U.ReportError, tostring(err))
    if type(U.Fault) == "function" then pcall(U.Fault, "bw", tostring(err)) end
end

local function Own(fs)
    local ok, mt = pcall(getmetatable, fs)
    local t = ok and type(mt) == "table" and rawget(mt, "__index")
    local g = type(t) == "table" and rawget(t, "GetText")
    return type(g) == "function" and g or nil
end

-- What the FontString really draws.
local function Drawn(fs)
    local g = method[fs] or Own(fs)
    if not g then return nil end
    local ok, t = pcall(g, fs)
    if not ok then return nil end
    return U.Plain(t)
end

-- What the addon reads (GetLabel, its restyle): its own English while ours shows, else what is drawn. Never throws.
local function EnGet(fs)
    local g = method[fs] or Own(fs)
    if not g then return nil end
    local ok, t = pcall(g, fs)
    if not ok then return nil end
    local r, s = rec[fs], U.Plain(t)
    if not r or not s then return t end              -- not ours, no string or a secret one: as it is (lesson 35)
    if s == r.uk or find(s, CYR) then return r.en end -- ours, or other Cyrillic over it: the English
    return t                                         -- new English the addon set: as it is
end

local function Covered(fs) return rawget(fs, "GetText") == EnGet end
local function Cover(fs)
    if rawget(fs, "GetText") == nil then rawset(fs, "GetText", EnGet) end
    return Covered(fs)
end
local function Uncover(fs)
    if Covered(fs) then rawset(fs, "GetText", nil) end
end

local function Put(fs, t)
    busy = true
    local ok, err = pcall(fs.SetText, fs, t)
    busy = false
    if not ok then Report(err) end
    return Drawn(fs) == t
end

-- A bar's label is ours only while its bar holds BigWigs' data; a plugin's FontString always.
local function Mine(fs)
    local bar = barOf[fs]
    if not bar then return plug[fs] == true end
    local ok, mod = pcall(bar.Get, bar, "bigwigs:module")
    return ok and mod ~= nil
end

-- Ours for a drawn text; an emphasized message in capitals: ours for its English, in capitals (Find.lua).
local function Ask(t)
    local uk = W.Text(t)
    if uk then return uk end
    local F = ns.Find
    local en = F and F.English(t)
    if not en then return nil end
    uk = W.Text(en)
    return uk and F.Upper(uk) or nil
end

local function Look(fs, t)
    local l = last[fs]
    if l and l.en == t then return l.uk or nil end
    local uk = Ask(t)
    if uk == "" or uk == t then uk = nil end
    if not W.Waited() then last[fs] = { en = t, uk = uk or false } end
    return uk
end

local function Unfix(fs)
    if kept[fs] then pcall(U.CyrUnfix, fs, kept) end
end

-- One text as it should be now: ours (font read back) or the addon's English.
local function Apply(fs)
    if busy then return end
    local t = Drawn(fs)
    local r = rec[fs]
    local want = installed and ns.WordsWanted() and Mine(fs)
    if r and t == r.uk then
        if want and Covered(fs) then
            local ok, took = pcall(U.CyrFix, fs, kept)
            if ok and took then return end
        end
        Put(fs, r.en)                                -- off, held, a bar lent to another addon, or no font: English
        rec[fs] = nil
        Unfix(fs)
        return
    end
    rec[fs] = nil
    if not want or not t or t == "" or find(t, CYR) then Unfix(fs) return end
    local uk = Look(fs, t)
    if not uk or not Cover(fs) then Unfix(fs) return end
    if Put(fs, uk) then
        local ok, took = pcall(U.CyrFix, fs, kept)
        if ok and took then
            rec[fs] = { en = t, uk = uk }
            count = count + 1
            if plug[fs] then W.Note(t, uk) end       -- a message drawn ours: its chat copy shows the same (Chat.lua)
            return
        end
    end
    if Drawn(fs) ~= t then Put(fs, t) end
    Unfix(fs)
end

local OnSet = ns.Guard(function(fs)
    if busy or fixing then return end
    if not rec[fs] and not kept[fs] and not (installed and ns.WordsWanted()) then return end
    Apply(fs)
end)

-- The addon set its font again while ours shows (Messages' profile update, a bar's style): ours over it (lesson 83).
local OnFont = ns.Guard(function(fs)
    if busy or fixing or not rec[fs] then return end
    if type(U.Hooks) == "table" and type(U.Hooks.Busy) == "function" and U.Hooks.Busy() then return end
    local ok, path = pcall(fs.GetFont, fs)
    if ok and U.IsCyrFont(path) then return end
    fixing = true
    local okF, took = pcall(U.CyrFix, fs, kept)
    fixing = false
    if okF and took then return end
    local r = rec[fs]
    rec[fs] = nil
    if r and Drawn(fs) == r.uk then Put(fs, r.en) end
    Unfix(fs)
end)

local function Hook(fs)
    if type(fs) ~= "table" or method[fs] then return method[fs] ~= nil end
    local g = Own(fs)
    if not g or type(fs.SetText) ~= "function" then return false end
    if not pcall(hooksecurefunc, fs, "SetText", OnSet) then return false end
    pcall(hooksecurefunc, fs, "SetFont", OnFont)
    method[fs] = g
    return true
end

-- ── For Find.lua ─────────────────────────────────────────────────────────────────────────────

-- A bar BigWigs just started or moved (its label set by now): hooked, covered, ours on it.
function S.Bar(bar)
    if not installed or type(bar) ~= "table" then return end
    local fs = rawget(bar, "candyBarLabel")
    if type(fs) ~= "table" or not Hook(fs) then return end
    barOf[fs] = bar
    if Cover(fs) then Apply(fs) end
end
-- A FontString of a plugin's frame: hooked for good; covered while on.
function S.Plug(fs)
    if plug[fs] or not Hook(fs) then return end
    plug[fs] = true
    if installed then Cover(fs) Apply(fs) end
end
-- An emphasized message's capitals became known after they were drawn: asked again where they show.
function S.Again(up)
    for fs in pairs(plug) do
        local l = last[fs]
        if l and l.en == up and not l.uk then
            last[fs] = nil
            Apply(fs)
        end
    end
end
function S.Installed() return installed end

-- ── On, off ──────────────────────────────────────────────────────────────────────────────────

local function SyncNow()
    for fs in pairs(method) do U.SafeCall(Apply, fs) end
end
local function Later()                               -- U.AfterCombat polls: still in a fight, it waits again
    pending = false
    S.Sync()
end

function S.Install()
    if not ns.On() then return end
    installed = true
    if ns.Find then U.SafeCall(ns.Find.Install) end
    for fs in pairs(plug) do Cover(fs) end
    for fs in pairs(barOf) do Cover(fs) end
    S.Sync()
end

-- On, held, back: each text as it should be. A redraw waits for the fight's end (lesson 36), once.
function S.Sync()
    if pending then return end
    if U.AfterCombat(Later) then pending = true return end
    SyncNow()
end

-- Off: the English back where ours shows, its own font, then our field and Find's listeners off (at once, also in a
-- fight).
function S.Remove()
    installed, pending = false, false
    if ns.Find then U.SafeCall(ns.Find.Remove) end
    for fs in pairs(method) do
        local r = rec[fs]
        if r and Drawn(fs) == r.uk then Put(fs, r.en) end
        rec[fs] = nil                                -- its last English and ours stay: on again asks no word anew
        Unfix(fs)
        Uncover(fs)
    end
end

function S.Count() return count end
-- For the checks: what the addon reads from fs, what fs draws, and whether our field is on.
S.Said, S.Drawn, S.Hook, S.EnGet = function(fs) return fs:GetText() end, Drawn, Hook, EnGet
function S.Covered(fs) return type(fs) == "table" and Covered(fs) end
function S.Ours(fs) return rec[fs] end
