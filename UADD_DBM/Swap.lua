-- UADD - Deadly Boss Mods: the texts of a fight: its warnings (DBMWarning1-3), its special warnings
-- (DBMSpecialWarning1-2) and the name on each timer bar (DBT_Bar_<n>BarName). Each such FontString gets two
-- post-hooks (SetText, SetFont) and, while ours may show on it, one field of ours: GetText.
--   * Sending stays English. A bar's Shift+click (its Announce) and the core's announce hook read the bar's name with
--     GetText and send it to the group; the warnings' rotation reads one line and sets it on the next. Our GetText gives
--     them the English the addon set whenever ours, or any other Cyrillic, shows over it (and the drawn text otherwise:
--     new English, a secret value, no string), so they send, compare and copy only English. Ours goes on a FontString only while that field is ours (Cover); a field someone else put
--     there first leaves that FontString English.
--   * Off: the English back where ours still shows (lesson 23), its own font after it (lesson 45), then the field
--     taken away (rawset nil: the FontString's own method again, lesson 37).
--   * Cheap in a fight (lesson 12): one table look-up for a text not ours; each FontString keeps its last English and
--     ours; the words keep a cache. Bars are found by name when the game makes their label (U.OnNewFontString), with
--     a byte test first.
--   * Ours only in UADD's Cyrillic font (U.CyrFix, read back); no font: the English. The addon's SetFont after ours (its
--     style refresh): ours goes on over it (lesson 83). Held: the English, in our font (U.CyrUnfix keeps it then).
-- Any error leaves the English as it was.

local _, ns = ...
local U = UADD
local find, sub, byte = string.find, string.sub, string.byte
local CYR = "[\208-\210]"

local S = {}
ns.Swap = S

local W = ns.Words
local method = {}                                    -- fs -> its own GetText (its hooks are on for good)
local rec = setmetatable({}, { __mode = "k" })      -- fs -> { en, uk } while ours shows
local last = setmetatable({}, { __mode = "k" })     -- fs -> { en, uk or false }: the last text asked
local kept = setmetatable({}, { __mode = "k" })     -- fs -> its own font (U.CyrFix)
local busy, fixing, installed, newHooked, pending = false, false, false, false, false
local count = 0

local NAMES = { "DBMWarning1", "DBMWarning2", "DBMWarning3", "DBMSpecialWarning1", "DBMSpecialWarning2" }
local BAR = "DBT_Bar_"

local function Report(err)
    pcall(U.ReportError, tostring(err))
    if type(U.Fault) == "function" then pcall(U.Fault, "dbm", tostring(err)) end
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

-- What the addon reads (and sends): its own English while ours shows, else what is drawn. Never throws.
local function EnGet(fs)
    local g = method[fs] or Own(fs)
    if not g then return nil end
    local ok, t = pcall(g, fs)
    if not ok then return nil end
    local r, s = rec[fs], U.Plain(t)
    if not r or not s then return t end              -- not ours, no string or a secret one: as it is (lesson 35)
    if s == r.uk or find(s, CYR) then return r.en end -- ours, or other Cyrillic over it: never sent, the English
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

local function Look(fs, t)
    local l = last[fs]
    if l and l.en == t then return l.uk or nil end
    local uk = W.Text(t)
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
    if r and t == r.uk then
        if installed and ns.WordsWanted() and Covered(fs) then
            local ok, took = pcall(U.CyrFix, fs, kept)
            if ok and took then return end
        end
        Put(fs, r.en)                                -- off, held, or our font cannot draw it now: the English
        rec[fs] = nil
        Unfix(fs)
        return
    end
    rec[fs] = nil
    if not installed or not ns.WordsWanted() or not t or t == "" or find(t, CYR) then Unfix(fs) return end
    local uk = Look(fs, t)
    if not uk or not Cover(fs) then Unfix(fs) return end
    if Put(fs, uk) then
        local ok, took = pcall(U.CyrFix, fs, kept)
        if ok and took then
            rec[fs] = { en = t, uk = uk }
            count = count + 1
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

-- The addon set its font again while ours shows (its style refresh): ours goes on over it (lesson 83).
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

-- A bar's label: made right after its timer label, on the bar's StatusBar (DBT_Bar_<n>Bar).
local function NewFont(f)
    if not installed or type(f) ~= "table" then return end
    local get = f.GetName
    if type(get) ~= "function" then return end
    local ok, name = pcall(get, f)
    if not ok or type(name) ~= "string" or byte(name, 1) ~= 68 or sub(name, 1, 8) ~= BAR then return end
    local fs = rawget(_G, name .. "Name")
    if type(fs) == "table" and Hook(fs) then Cover(fs) end
end

local function Each(fn)
    for _, n in ipairs(NAMES) do
        local fs = rawget(_G, n)
        if type(fs) == "table" then fn(fs) end
    end
    for i = 1, 500 do
        local fs = rawget(_G, BAR .. i .. "BarName")
        if type(fs) ~= "table" then break end
        fn(fs)
    end
end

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
    if not newHooked and type(U.OnNewFontString) == "function" then newHooked = U.OnNewFontString(NewFont) and true end
    Each(function(fs) if Hook(fs) then Cover(fs) end end)
    S.Sync()
end

-- On, held, back: each text as it should be. A redraw waits for the fight's end (lesson 36), once.
function S.Sync()
    if pending then return end
    if U.AfterCombat(Later) then pending = true return end
    SyncNow()
end

-- Off: the English back where ours shows, its own font, then our field off (at once, also in a fight).
function S.Remove()
    installed, pending = false, false
    for fs in pairs(method) do
        local r = rec[fs]
        if r and Drawn(fs) == r.uk then Put(fs, r.en) end
        rec[fs] = nil                                -- its last English and ours stay: on again asks no word anew
        Unfix(fs)
        Uncover(fs)
    end
end

function S.Count() return count end
-- For the checks: what the addon reads (and sends) from fs, what fs draws, and whether our field is on.
S.Said, S.Drawn, S.Hook = function(fs) return fs:GetText() end, Drawn, Hook
function S.Covered(fs) return type(fs) == "table" and Covered(fs) end
function S.Ours(fs) return rec[fs] end
S.NewFont, S.EnGet = NewFont, EnGet
