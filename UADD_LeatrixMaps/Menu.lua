-- UADD - Leatrix Maps: the two menu buttons on the World Map's title bar (its zone menus option).
--
-- Leatrix Maps makes them at login: nameless Buttons under a nameless holder, under its nameless title bar on
-- WorldMapFrame. They are no root of Screen.lua's walk (only its "F"+16 windows are) and no tooltip of Pins.lua's, so
-- each label (a plain child FontString, not the button's own font string: no state fonts, a grey button changes only
-- its colour, lesson 46) gets its SetText hooked at birth (U.OnNewFontString, lesson 35), on or off.
-- Ours only for the addon's own two words there (by hash, KEYS): its zone button's word for "the whole continent" and
-- its continent button's dungeon list. Every other text on them is a game name (a continent, a zone): never touched.
-- The addon sets each label, then measures it and sizes the button (its own fit): the hook runs inside that set, before
-- the measure, so the button fits ours (lesson 5). Our own switches (hold, release, off, on) size the zone button the
-- same way after the switch (its fit is a local of the addon, out of reach); the continent button keeps the fixed
-- width the addon measured over all its names.
-- Font: ours by U.CyrFix, its own back by U.CyrUnfix (lessons 18, 32, 45); held, the English in our font (lesson 48);
-- off, forced back. A game name set over ours gives its font back at once, before the addon's measure.
-- Every hook is a Guard, not U.Safe (lesson 19): it also puts the English back after an off for errors.

local _, ns = ...
local U = UADD

local Menu = {}
ns.Menu = Menu

local KEY = "lm"
local FROM = "AddOns[/\\]Leatrix_Maps[/\\]"
local KEYS = { ["0e9a5cf4"] = "fit", ["73a63428"] = "fixed" }   -- by hash: the zone button's word, the dungeon list
local MAXW, PAD = 200, 12                                         -- the addon's own fit: text up to 200, button +12

local active = false            -- On has run and Off has not
local busy = false              -- our own SetText is running: the hook skips it
local seen = setmetatable({}, { __mode = "k" })     -- frame -> true once looked at (its menu button or not)
local labels = setmetatable({}, { __mode = "k" })   -- fs -> true: a menu button's label, hooked
local kept = setmetatable({}, { __mode = "k" })     -- fs -> its own font (U.CyrFix)
local st = setmetatable({}, { __mode = "k" })       -- fs -> { en, uk, fit }: ours on it (or held over it)

local function Wanted() return active and type(ns.WordsWanted) == "function" and ns.WordsWanted() == true end

local function Guard(fn)
    return function(...)
        local ok, err = pcall(fn, ...)
        if ok then return end
        err = tostring(err)
        pcall(U.ReportError, err)
        if type(U.Fault) == "function" then pcall(U.Fault, KEY, err) end
    end
end

local function SetRaw(fs, text)
    busy = true
    local ok = pcall(fs.SetText, fs, text)
    busy = false
    return ok
end

-- The addon's fit, on the zone button after our own switch: the label as wide as its text (up to 200), the button 12
-- more, and the holder by the same change (the addon sizes it from the two buttons).
local function Refit(fs, fit)
    if fit ~= "fit" then return end
    local b = fs:GetParent()
    if type(b) ~= "table" or type(b.SetWidth) ~= "function" then return end
    local old = b:GetWidth()
    fs:SetWidth(0)
    local w = fs:GetStringWidth()
    if type(w) ~= "number" then return end
    if w > MAXW then w = MAXW end
    fs:SetWidth(w)
    b:SetWidth(w + PAD)
    local holder = b:GetParent()
    if type(old) == "number" and b:IsShown() and type(holder) == "table" and type(holder.SetWidth) == "function" then
        holder:SetWidth(holder:GetWidth() + (w + PAD - old))
    end
end

-- One of our two words on fs now, its English and ours; else nil.
local function Ours(fs)
    local t = U.Plain(fs:GetText())
    if not t or t == "" or #t > 40 then return nil end
    local s = st[fs]
    if s and (t == s.en or t == s.uk) then return s.en, s.uk, s.fit end
    local fit = KEYS[U.Hash(t) or ""]
    if not fit then return nil end
    local uk = ns.Words and ns.Words.Raw(t)
    if type(uk) ~= "string" or uk == "" or uk == t then return nil end
    return t, uk, fit
end

-- Ours on fs, in a font with Cyrillic, read back; else its English and its own font.
local function Put(fs, en, uk, fit)
    if not U.CyrFix(fs, kept) then return false end
    local ok = SetRaw(fs, uk)
    if ok and U.Plain(fs:GetText()) == uk then
        st[fs] = { en = en, uk = uk, fit = fit }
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

-- The addon set a label (inside its own fit, before its measure).
local function OnSet(fs)
    if busy then return end
    local en, uk, fit = Ours(fs)
    if en then
        if Wanted() and U.Plain(fs:GetText()) == en then Put(fs, en, uk, fit) end
        return
    end
    if st[fs] then                                  -- a game name over ours: its own font back, before the measure
        st[fs] = nil
        pcall(U.FontsForced, U.CyrUnfix, fs, kept)
    end
end

-- A new FontString: is its frame one of the menu buttons? Cheap tests first (lesson 12): a nameless Button, a
-- nameless holder, a nameless title bar on WorldMapFrame; then who made it (the stack, once per button).
local function MenuButton(f)
    if f:GetObjectType() ~= "Button" or f:GetName() ~= nil then return false end
    local holder = f:GetParent()
    if type(holder) ~= "table" or holder:GetName() ~= nil then return false end
    local bar = holder:GetParent()
    if type(bar) ~= "table" or bar:GetName() ~= nil then return false end
    local map = rawget(_G, "WorldMapFrame")
    if map == nil or bar:GetParent() ~= map then return false end
    return U.CalledFrom(FROM) == true
end

local function OnNewText(f)
    if type(f) ~= "table" or seen[f] == false then return end
    if seen[f] == nil then
        local ok, yes = pcall(MenuButton, f)
        seen[f] = ok and yes == true
        if not seen[f] then return end
    end
    for _, r in ipairs(U.Regions(f)) do
        if not labels[r] and r:GetObjectType() == "FontString" then
            labels[r] = true
            hooksecurefunc(r, "SetText", Guard(OnSet))
        end
    end
end
Menu.OnNewText = OnNewText    -- for the checks

-- Each label showing one of our two words: ours (on, the key let go).
local function Again()
    if not Wanted() then return end
    for fs in pairs(labels) do
        local en, uk, fit = Ours(fs)
        if en and U.Plain(fs:GetText()) ~= uk and Put(fs, en, uk, fit) then Refit(fs, fit) end
    end
end

-- Every label of ours: its English back (`force`: its own font too, also while held).
local function Back(force)
    local list = {}
    for fs, s in pairs(st) do list[#list + 1] = { fs, s } end
    for _, p in ipairs(list) do
        local fs, s = p[1], p[2]
        if force then U.FontsForced(Give, fs) else Give(fs) end
        if U.Plain(fs:GetText()) == s.en then Refit(fs, s.fit) end
    end
end

function Menu.On()
    if type(ns.On) == "function" and not ns.On() then return end
    active = true
    Guard(Again)()
end

function Menu.Off()
    active = false
    Guard(Back)(U.originalShown ~= true)
end

U.OnNewFontString(OnNewText)

-- The hold key: English while held (our font stays, lesson 48), ours again when let go.
if U.OnOriginal then
    U.OnOriginal(Guard(function()
        if not active then return end
        if U.originalShown then Back(false) else Again() end
    end), "Leatrix Maps menus")
end

-- For the checks (tools/harness).
function Menu.Count() local n = 0 for _ in pairs(st) do n = n + 1 end return n end
