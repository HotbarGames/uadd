-- UADD guard: puts right three kinds of game-wide breakage, if any UADD code ever causes them, and
-- says so once per kind a session (a chat line, UADD_DB.health.guard, /uadd).
--   * A tooltip line pinned to the Latin file of its own font object. The game's tooltip lines use
--     font FAMILIES (one file per alphabet). fs:SetFont(<that same file>) pins the line to the Latin
--     file, and UALL Forever's Ukrainian on it shows boxes (docs/LESSONS2.md lesson 18). Nobody pins
--     a line to the file it already had on purpose, so such a pin gets its font object back, then a
--     Cyrillic font object, and the Cyrillic file by hand only when that object does not take (the
--     client keeps a hand-set file over SetFontObject, lesson 44). Read back; "tipfail" / "linefail"
--     when neither took. A line set to another file (ours, or another addon's font) is left alone.
--   * The same pin on any FontString that UADD ever gave its font (AceFont.Set calls U.GuardWatch):
--     once it shows Cyrillic while pinned to its own object's Latin file (an old "put back" by path,
--     the boxes seen in TomTom's arrow title), it gets the same repair.
--   * A shared font object (GameFontNormal, GameTooltipText, ...) changed by UADD's code: it gets its
--     own font back from a copy made when UADD loaded. Changes made by other addons are theirs.
--   * The keyboard held by a text box nobody can see (hidden, or with no parent and no size): Enter
--     would not open chat (lesson 16). The box lets go of it.
-- Cheap: the tooltip lines are looked at one frame after a tooltip is cleared (once per frame at
-- most, up to 40 lines each); a font object is looked at only when someone sets its font; the
-- keyboard and the pinned watched FontStrings once a second. Nothing runs per frame. Each step is under pcall: the guard never throws.

local U = UADD
local TIPS = { "GameTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2" }
local OBJECTS = { "GameFontNormal", "GameFontHighlight", "GameFontNormalSmall", "GameFontHighlightSmall",
    "GameFontNormalLarge", "GameFontDisable", "GameTooltipText", "GameTooltipHeaderText", "GameTooltipTextSmall",
    "ChatFontNormal", "NumberFontNormal", "SystemFont_Shadow_Med1", "QuestFont" }
local MAX_LINES = 40
local SAY = {
    tip = "підказка показувала б квадрати замість літер: шрифт рядка виправлено.",
    line = "напис показував квадрати замість літер: його шрифт виправлено.",
    tipfail = "підказка може показувати квадрати замість літер: шрифт з українськими літерами не вдалося поставити.",
    linefail = "напис може показувати квадрати замість літер: шрифт з українськими літерами не вдалося поставити.",
    box = "напис показував квадрати замість літер: його шрифт виправлено.",
    boxfail = "напис показував квадрати замість літер: шрифт не допоміг, напис лишено англійською.",
    font = "код UADD змінив спільний шрифт гри: його повернуто.",
    focus = "клавіатуру тримало невидиме поле вводу: її звільнено, Enter знову відкриває чат.",
}
local pin = setmetatable({}, { __mode = "k" })     -- tooltip line -> file set by SetFont since its last object
local hookedLine = setmetatable({}, { __mode = "k" })
local failed = setmetatable({}, { __mode = "k" })     -- lines whose Cyrillic file did not take: not tried again
local watched = setmetatable({}, { __mode = "k" })    -- FontStrings UADD gave its font (AceFont.Set)
local keep, fixedObj = {}, {}                    -- font object name -> its copy at load / true once put back
local fixed, said = {}, {}                       -- kind -> times put right / reported this session
local queued, stuck = false, nil

local function SamePath(a, b)
    return type(a) == "string" and type(b) == "string" and (a:gsub("/", "\\"):lower()) == (b:gsub("/", "\\"):lower())
end

-- health.guard counts over all sessions, so a count alone never says whether a kind still happens: guardLast keeps
-- when it last did, in which UADD version, and one sample (which line or text, U.BoxSample).
local function Note(kind, sample)
    fixed[kind] = (fixed[kind] or 0) + 1
    if type(UADD_DB) == "table" then
        local h = U.DB().health
        if type(h) ~= "table" then h = {} U.DB().health = h end
        h.guard = type(h.guard) == "table" and h.guard or {}
        h.guard[kind] = (tonumber(h.guard[kind]) or 0) + 1
        h.guardLast = type(h.guardLast) == "table" and h.guardLast or {}
        h.guardLast[kind] = { at = type(time) == "function" and time() or nil, version = U.version, sample = sample }
    end
    if said[kind] then return end
    said[kind] = true
    U.Print("|cffffd200вартовий:|r " .. SAY[kind] .. " Повідомте автору UADD, будь ласка.")
end
U.GuardNote = Note

-- A secret answer: forbidden (lesson 98). On every walked frame (U.Regions, U.Children, U.NumKids), so the client's
-- issecretvalue is asked straight (it takes any value), not through U.Secret's pcall; callers pcall this.
local isSecret = rawget(_G, "issecretvalue")
local function Forbidden(f)
    if type(f) ~= "table" then return true end
    if not f.IsForbidden then return false end
    local no = f:IsForbidden()
    if isSecret and isSecret(no) then return true end
    return no and true or false
end

-- A frame's regions / child frames as a list; empty for a forbidden frame (any call on one throws).
-- Module walks over the game's frames use these (tools/test_shared_state.py, kind "walk").
-- Count first, list under pcall (lesson 73 again): past about 8000 values the client's list call throws a bare
-- "stack overflow" (a map layer of thousands of lines). Over U.MAX_KIDS, or on a throw: an empty list, so the
-- texts there stay English and the walk goes on (tools/test_walk_overflow.py).
U.MAX_KIDS = 4000
-- One we may not read is left out (its first index would throw in the module's walk, lesson 98 again).
local CanRead = U.CanRead
local function Readable(list)
    local out = {}
    for i = 1, #list do if CanRead(list[i]) then out[#out + 1] = list[i] end end
    return out
end
local function Pack(ok, ...)
    if not ok then return {} end
    local list = { ... }
    for i = 1, #list do if not CanRead(list[i]) then return Readable(list) end end
    return list
end
local function Reader(f, count, read)
    if Forbidden(f) then return nil end
    local get = f[read]
    if type(get) ~= "function" then return nil end
    local num = f[count]
    if type(num) == "function" then
        local n = num(f)
        if type(n) == "number" and n > U.MAX_KIDS then return nil end
    end
    return get
end
local function List(f, count, read)
    local ok, get = pcall(Reader, f, count, read)
    if not ok or not get then return {} end
    return Pack(pcall(get, f))
end
function U.Regions(f) return List(f, "GetNumRegions", "GetRegions") end
function U.Children(f) return List(f, "GetNumChildren", "GetChildren") end
-- How many regions and child frames f has: by its counts (never a list), else the guarded lists' length.
local function Count(f, count)
    if Forbidden(f) then return 0 end
    local get = f[count]
    if type(get) == "function" then return get(f) end
end
local function Num(f, count, read)
    local ok, n = pcall(Count, f, count)
    if ok and type(n) == "number" then return n end
    return ok and n == nil and #List(f, count, read) or 0
end
function U.NumKids(f) return Num(f, "GetNumChildren", "GetChildren") + Num(f, "GetNumRegions", "GetRegions") end

-- ── Tooltip lines ─────────────────────────────────────────────────────────────────────────────

local function OnSetFont(fs, path) pin[fs] = path end
local function OnSetObject(fs) pin[fs] = nil end

-- Each cleared tooltip sends all its lines here: a hooked line with no pinned file leaves at the first look (lesson 84).
local function Line(fs, kind)
    if not hookedLine[fs] then
        if type(fs) ~= "table" or U.Locked(fs) or not fs.SetFont then return end   -- a menu region: lesson 38
        hookedLine[fs] = true
        hooksecurefunc(fs, "SetFont", OnSetFont)
        hooksecurefunc(fs, "SetFontObject", OnSetObject)
        return
    end
    local p = pin[fs]
    if not p or failed[fs] or (U.IsCyrFont and U.IsCyrFont(p)) or U.Locked(fs) then return end
    local o = fs.GetFontObject and fs:GetFontObject()
    if type(o) ~= "table" or not o.GetFont or not SamePath((o:GetFont()), p) then return end
    local _, size, flags = fs:GetFont()
    U.FontsForced(U.FontBack, fs, { object = o })   -- its object again (also while held), colour and the rest kept
    -- A game line gets a Cyrillic font OBJECT first (SetFontObject, like menu rows: right whether or not
    -- the client drops a hand-set file then). Only when that does not take (the client keeps a file set
    -- by hand over SetFontObject, lesson 44) the Cyrillic file goes on by hand at the line's own size (it
    -- draws Latin too). Read back: a repair that did not take is its own kind, never counted as fixed,
    -- and that line is not tried again.
    local took = U.CyrOnLocked(fs)
    if not took then
        -- Its own object again, even while the line shows Cyrillic (U.FontBack would keep ours then): the
        -- Cyrillic file goes on by hand at once. `own`: the pin proves the line keeps a hand-set file, so
        -- U.CyrOnOwn puts no object of ours on first; the line stays on its own object (a family) for good.
        U.ObjectOn(fs, o)
        took = U.CyrOnOwn(fs, { size = size, flags = flags, own = true })
    end
    pin[fs] = nil
    if not took then failed[fs] = true end
    Note((kind or "tip") .. (took and "" or "fail"), U.BoxSample(fs))
end

-- A FontString UADD gave its font: its pins are seen from now on (hooked before ours is set).
function U.GuardWatch(fs)
    if type(fs) ~= "table" or watched[fs] then return end
    watched[fs] = true
    pcall(Line, fs)
end

local function ShowsCyr(fs)
    local t = fs.GetText and fs:GetText()
    return type(t) == "string" and t:find("[\208\209\210][\128-\191]") ~= nil
end

-- Once a second: only watched FontStrings pinned (by SetFont since their last object) to a Latin file.
local function Watched()
    local list = {}
    for fs, p in pairs(pin) do
        if watched[fs] and not U.IsCyrFont(p) then list[#list + 1] = fs end
    end
    for _, fs in ipairs(list) do
        if ShowsCyr(fs) then pcall(Line, fs, "line") end
    end
end

-- Its lines found once (no name built per line on each clear); a tooltip that grew more lines: the new ones added.
local tipLines = {}
local function Lines()
    queued = false
    for _, name in ipairs(TIPS) do
        local tip = rawget(_G, name)
        if not Forbidden(tip) then
            local L = tipLines[name] or {}
            tipLines[name] = L
            for i = #L / 2 + 1, MAX_LINES do
                local l = rawget(_G, name .. "TextLeft" .. i)
                if not l then break end
                local n = #L
                L[n + 1], L[n + 2] = l, rawget(_G, name .. "TextRight" .. i) or false
            end
            for i = 1, #L do Line(L[i]) end
        end
    end
end

local function SafeLines() pcall(Lines) end
local function OnCleared()
    if queued then return end
    queued = true
    C_Timer.After(0, SafeLines)
end

-- ── Shared font objects ───────────────────────────────────────────────────────────────────────

-- Did UADD's code make the call? The first addon file on the stack that is not this one decides.
local function Ours(st)
    for line in st:gmatch("[^\n]+") do
        local folder = not line:find("Guard%.lua") and line:match("AddOns[/\\]([^/\\]+)[/\\]")
        if folder then return folder:find("^UADD") ~= nil end
    end
    return false
end

local function OnObjectFont(name)
    if fixedObj[name] then return end           -- put back once; again means someone wants it so
    local ok, st = pcall(debugstack, 3, 8, 0)
    if not ok or type(st) ~= "string" or not Ours(st) then return end
    fixedObj[name] = true
    C_Timer.After(0, function()
        pcall(function()
            local o, copy = rawget(_G, name), keep[name]
            o:CopyFontObject(copy)
            Note("font", name)
        end)
    end)
end

for i, name in ipairs(OBJECTS) do
    local o = rawget(_G, name)
    if type(o) == "table" and o.SetFont and o.CopyFontObject and CreateFont then
        local ok, copy = pcall(CreateFont, "UADDGuardFont" .. i)
        if ok and copy and pcall(copy.CopyFontObject, copy, o) then
            keep[name] = copy
            hooksecurefunc(o, "SetFont", function() pcall(OnObjectFont, name) end)
        end
    end
end

-- ── Keyboard ──────────────────────────────────────────────────────────────────────────────────

-- A secret or throwing answer counts as seen: the box keeps its focus (lesson 98: a guard that throws is worse
-- than none, and one that clears a live box's focus breaks typing).
local function Unseen(f)
    local ok, v = pcall(f.IsVisible, f)
    if not ok or U.Secret(v) then return false end
    if not v then return true end
    local ok2, w, h, p = pcall(function() return f.GetWidth and f:GetWidth() or 1, f.GetHeight and f:GetHeight() or 1,
        f:GetParent() end)
    if not ok2 or U.Secret(w) or U.Secret(h) or U.Secret(p) then return false end
    return p == nil and ((w or 0) < 1 or (h or 0) < 1)
end

local function Keyboard()
    local f = GetCurrentKeyBoardFocus and GetCurrentKeyBoardFocus()
    if not CanRead(f) or Forbidden(f) or not f.ClearFocus or not Unseen(f) then stuck = nil return end
    if stuck ~= f then stuck = f return end      -- the same box on two looks in a row
    stuck = nil
    f:ClearFocus()
    Note("focus")
end

-- ── Start ─────────────────────────────────────────────────────────────────────────────────────

function U.GuardLines()
    local out = {}
    for kind, n in pairs(fixed) do out[#out + 1] = ("  вартовий: %s (%d раз)"):format(SAY[kind], n) end
    return out
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function()
    for _, name in ipairs(TIPS) do
        local tip = rawget(_G, name)
        if not Forbidden(tip) and tip.HookScript then pcall(tip.HookScript, tip, "OnTooltipCleared", OnCleared) end
    end
    SafeLines()                                   -- hooks the lines there are now
    if C_Timer and C_Timer.NewTicker then C_Timer.NewTicker(1, function()
        pcall(Keyboard)
        pcall(Watched)
        pcall(U.FontTick)
        pcall(U.BoxTick)
    end) end
end)
