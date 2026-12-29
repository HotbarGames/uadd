-- UADD - OneForAll: two labels it puts on game frames, outside every window of its own (no walk root meets them,
-- Lesson 2 again): each caught at birth (U.OnNewFontString, lesson 35), its SetText hooked.
--   map    its zone level on the world map (UI/MapButton.lua zoneLevel): a nameless 1x1 frame on
--          WorldMapFrame.ScrollContainer, its text format(L["Level %s"], "53 - 60" or "60"), set again at each map
--          change, map open and setting toggle. The range is a value (only digits), so ours is the template's own.
--   craft  its craft timer over the cast bar (QoLExtras.lua makeLabel): a nameless 200x16 frame on UIParent, its text
--          format(L["%d left - %d:%02d"], ...) set four times a second.
-- Known by their place: a nameless frame of that size on that game frame, made by OneForAll's own files (the stack,
-- once per frame). Each text read whole: one that is not only its template and numbers stays English.
-- Its nameless windows on UIParent (its lists, menus, the dungeon map settings) are caught here too, by their marks
-- (Top), and handed to Menus.lua. So are its buff reminder cards' own texts (QoL.lua card(i): a nameless frame in
-- "OneForAllBuffReminder", made when that many buffs are due, in a fight too), handed to the walker: its walk comes a
-- frame later or after the fight, and until then a new card showed English (lesson 2 again, the owner's 2026-12-27).
-- Font: ours by U.CyrFix (its object, or its hand-set file at its own size: lessons 44, 45), read back; none: the
-- English. Width (lesson 5): ours within its room (the map's top right third; the timer's 200), else English. Held: the English in our font (lesson 48); off: the English and its own font, only where ours
-- still shows (lesson 23). Every hook is a Guard, not U.Safe (lesson 19): it also puts the English back after an off.

local _, ns = ...
local U = UADD
local find, format = string.find, string.format

local B = {}
ns.Born = B

local KEY = "oneforall"
local FROM = "AddOns[/\\]OneForAll[/\\]"
local CARDS = "OneForAllBuffReminder"           -- its buff cards' holder: only its own cards sit in it
local FEED = "OneForAllLootFeed"                -- its loot feed: a row made in a fight is met at birth too (Feed.lua)

local busy = false              -- our own SetText is running: the hook skips it
-- Plain tables (the client never frees a frame): only frames of these shapes go in, so few.
local seen = {}                 -- frame of their shape -> its kind ("map", "craft", "menu") or false (other code's)
local labels = {}               -- fs -> its kind: hooked
local kept = {}                 -- fs -> its own font (U.CyrFix)
local st = {}                   -- fs -> { en, uk }: ours on it (or held over it)

local function Guard(fn)
    return function(...)
        local ok, err = pcall(fn, ...)
        if ok then return end
        err = tostring(err)
        pcall(U.ReportError, err)
        if type(U.Fault) == "function" then pcall(U.Fault, KEY, err) end
    end
end

local function Wanted() return type(ns.WordsWanted) == "function" and ns.WordsWanted() == true end

local function Template(en, sort)                   -- our text for one of its templates, if its slots are `sort`
    local k = "Code." .. U.Hash(en)
    local t = ns.OFA and ns.OFA[k]
    return type(t) == "string" and ns.SORT[k] == sort and t or nil
end
local function Fill(t, ...)
    local ok, out = pcall(format, t, ...)
    return ok and out or nil
end

-- Its text, read whole: ours, or nil (not only its template and numbers: English).
local READ = {
    map = function(s)
        if #s > 24 then return nil end
        local lo, hi = s:match("^Level (%d+) %- (%d+)$")
        local v = lo and (lo .. " - " .. hi) or s:match("^Level (%d+)$")
        local t = v and Template("Level %s", "v")
        return t and Fill(t, v)
    end,
    craft = function(s)
        if #s > 24 then return nil end
        local n, m, sec = s:match("^(%d+) left %- (%d+):(%d%d)$")
        local t = n and Template("%d left - %d:%02d", "vvv")
        return t and Fill(t, tonumber(n), tonumber(m), tonumber(sec))
    end,
}

-- Its room: the map's top right third (its own map button sits at the top left), the timer frame's width.
local function Room(fs, kind)
    local f = U.ParentOf(fs)
    if kind == "craft" then
        local w = f and tonumber(f:GetWidth())
        return w and w > 0 and w or nil
    end
    local box = U.ParentOf(f)
    local w = box and tonumber(box:GetWidth())
    return w and w > 0 and w / 3 or nil
end

local function SetRaw(fs, text)
    busy = true
    local ok = pcall(fs.SetText, fs, text)
    busy = false
    return ok
end

-- Ours on fs in a font with Cyrillic, read back; else its English and its own font.
local function Put(fs, en, uk, kind)
    -- Fit.Room's rule: within its room, else no wider than an English that would not fit there either; no room known
    -- (its map not laid out): no wider than its English, else English until its next SetText (each map change, each
    -- tick of the timer) asks again (lesson 5 again)
    local F = ns.Fit
    if F and not F.Room(fs, en, uk, Room(fs, kind)) then
        pcall(U.FontsForced, U.CyrUnfix, fs, kept)
        return false
    end
    if not U.CyrFix(fs, kept) then return false end
    if SetRaw(fs, uk) and U.Plain(fs:GetText()) == uk then
        st[fs] = { en = en, uk = uk }
        return true
    end
    SetRaw(fs, en)
    pcall(U.FontsForced, U.CyrUnfix, fs, kept)
    st[fs] = nil
    return false
end

-- Its English back, only while the text is still ours (lesson 23); then its own font (held: ours stays, and so does
-- the record).
local function Give(fs)
    local s = st[fs]
    if not s then return end
    if U.Plain(fs:GetText()) == s.uk then SetRaw(fs, s.en) end
    U.CyrUnfix(fs, kept)
    local ok, on = pcall(U.FontOursOn, fs)
    if not (ok and on) then st[fs] = nil end
end

-- The addon set the text (each map change, each tick of the timer).
local function OnSet(fs)
    if busy then return end
    local en = U.Plain(fs:GetText())
    local uk = en and READ[labels[fs]](en)
    if uk then                                  -- held or off: its English stays (held: in our font, its record kept)
        if Wanted() and not Put(fs, en, uk, labels[fs]) then st[fs] = nil end
        return
    end
    if st[fs] then                              -- English of its own over ours: its own font back
        st[fs] = nil
        pcall(U.FontsForced, U.CyrUnfix, fs, kept)
    end
end

-- One of its nameless windows on UIParent (Menus.lua): its lists keep their rows in `rows` (set before their first
-- text), its dungeon map settings panel is marked `_ofaNoBG`; its gear set note over the game's own question
-- (QoL/SetGuard.lua) has no mark: 320 wide, on the questions' layer, both set before its one text.
local function Top(f, w)
    return rawget(f, "_ofaNoBG") == true or type(rawget(f, "rows")) == "table"
        or ((w or f:GetWidth()) == 320 and f:GetFrameStrata() == "FULLSCREEN_DIALOG" and f:GetObjectType() == "Frame")
end

-- A new FontString: is its frame one of the two labels, or a part of one of its nameless windows on UIParent (up to
-- two nameless frames under it: a row, a row's button)? Cheap tests first (lesson 12): no name, its parent, its size
-- or its window's mark; then who made it (the stack, once per frame of that shape).
local function Shape(f)
    local p = U.ParentOf(f)                     -- none, or one we may not read: not theirs (lesson 98 again)
    if p == nil or f:GetName() ~= nil then return nil end
    local map, ui = rawget(_G, "WorldMapFrame"), rawget(_G, "UIParent")
    if map ~= nil and (p == map or p == rawget(map, "ScrollContainer")) then
        if f:GetWidth() ~= 1 or f:GetHeight() ~= 1 then return nil end
        return f:GetObjectType() == "Frame" and "map" or nil
    elseif p == ui then
        local w = f:GetWidth()
        if w == 200 and f:GetHeight() == 16 and f:GetObjectType() == "Frame" then return "craft" end
        return Top(f, w) and "menu" or nil
    elseif p:GetName() == CARDS or p:GetName() == FEED then
        return "card"
    end
    for _ = 1, 2 do
        if p:GetName() ~= nil then return nil end
        local g = U.ParentOf(p)
        if g == ui then return Top(p) and "menu" or nil end
        if g == nil then return nil end
        p = g
    end
    return nil
end

local function OnNewText(f)
    if not U.CanRead(f) then return end
    local kind = seen[f]
    if kind == false then return end
    if kind == nil then
        local ok, k = pcall(Shape, f)
        if not ok or not k then return end
        if k == "card" then kind = k else kind = U.CalledFrom(FROM) == true and k end
        seen[f] = kind
        if not kind then return end
    end
    if kind == "card" then                      -- the walker's hooks now, its words and fit as ever (Cards.lua)
        local S = ns.Screen
        if not (ns.On() and S and S.W) then return end        -- off: the walk after the "on" meets it
        for _, r in ipairs(U.Regions(f)) do
            if r:GetObjectType() == "FontString" then S.W.Hook(r) end
        end
        return
    end
    if kind == "menu" then                      -- its windows' texts: the walker's (Menus.lua)
        for _, r in ipairs(U.Regions(f)) do
            if r:GetObjectType() == "FontString" then ns.Menus.Take(r) end
        end
        return
    end
    for _, r in ipairs(U.Regions(f)) do
        if not labels[r] and r:GetObjectType() == "FontString" then
            labels[r] = kind
            hooksecurefunc(r, "SetText", Guard(OnSet))
        end
    end
end
B.OnNewText = OnNewText    -- for the checks

-- Each label showing its English: ours (on, the key let go).
local function Again()
    for fs, kind in pairs(labels) do
        local en = U.Plain(fs:GetText())
        local s = st[fs]
        if s and en == s.uk then en = s.en end
        local uk = en and READ[kind](en)
        if uk and U.Plain(fs:GetText()) ~= uk then Put(fs, en, uk, kind) end
    end
end

-- Every label of ours: its English back (`force`: its own font too, also while held).
local function Back(force)
    local list = {}
    for fs in pairs(st) do list[#list + 1] = fs end
    for _, fs in ipairs(list) do
        if force then U.FontsForced(Give, fs) else Give(fs) end
    end
end

-- On, the hold key, off: ours where wanted, else the English.
function B.Sync()
    if Wanted() then Guard(Again)() else Guard(Back)(false) end
    Guard(ns.Menus.Sync)()                      -- its nameless windows (Menus.lua)
end
function B.Remove() Guard(Back)(U.originalShown ~= true) end

local hooked = false
function B.Install()
    if hooked or type(ns.On) ~= "function" or not ns.On() then return end
    hooked = U.OnNewFontString(OnNewText) == true
end
