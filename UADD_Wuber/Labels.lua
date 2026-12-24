-- UADD - Wuber: one label, turned to our words and back to the English. Hover tips: Tips.lua. All of them: Screen.lua.
--
-- Wuber's theme calls T.Fit after each new text of a label, before it measures it. Edit boxes are never touched. A text
-- whose English is not known stays; Wuber's own refresh draws it anew.

local _, ns = ...
local U = UADD

local type, pcall, pairs, find, match, sub = type, pcall, pairs, string.find, string.match, string.sub
local weak = { __mode = "k" }

local src, said = setmetatable({}, weak), setmetatable({}, weak)   -- label -> its text's source; the text it is for
local pair = setmetatable({}, weak)       -- label -> { en, uk, src } while it shows the English we put there

-- Wuber's theme (its table of drawing functions), or nil.
function ns.Theme()
    local T = ns.W and ns.W.Theme
    return type(T) == "table" and T or nil
end

function ns.IsLabel(fs)
    local ok, is = pcall(fs.GetObjectType, fs)
    return ok and is == "FontString"
end

function ns.TextOf(fs)
    local ok, t = pcall(fs.GetText, fs)
    t = ok and U.Plain(t) or nil
    if type(t) ~= "string" or t == "" then return nil end
    return U.Glue.Real(fs, t)                 -- Wuber's own text, not the core's swap of a mark our font lacks (Net.lua)
end
local TextOf = ns.TextOf

-- The game's own SetText, for a label whose own one (Wuber's) must not run.
local function Raw(fs, text)
    local mt = getmetatable(fs)
    local index = type(mt) == "table" and mt.__index
    local raw
    if type(index) == "table" then raw = index.SetText elseif type(index) == "function" then raw = index(fs, "SetText") end
    if type(raw) ~= "function" then return false end
    raw(fs, text)
    return true
end

-- ── "free" ────────────────────────────────────────────────────────────────────────────────────
-- W.Money(0) is the bare word "free". It is sent and read back too, so W.Money stays; the label that shows it turns.

local FREE, DOT = ns.FREE, " \194\183 "

-- A driver's note is the player's own text, and may be this very word.
local function IsNote(fs)
    local f = fs
    for _ = 1, 3 do
        local ok, up = pcall(f.GetParent, f)
        if not ok or type(up) ~= "table" then return false end
        if up.note == fs then return true end
        f = up
    end
    return false
end

-- The label is the price and nothing else: "free", coloured or not, or "free - 5g".
local function Price(t)
    if t == "free" then return FREE end
    local open, close = match(t, "^(|c%x%x%x%x%x%x%x%x)free(|r)$")
    if open then return open .. FREE .. close end
    local more = match(t, "^free( %- %d[%dgsc ]*)$")
    return more and FREE .. more or nil
end

-- "Bob · Orgrimmar · free": ours only when no other piece is English that we know as English (no half lines). Not a
-- driver's line "To <place> · <his note>".
local function Glued(t)
    if not find(t, DOT, 1, true) then return nil end
    local to = match(ns.T["To %s"] or "", "^(.-)%%s") or ""
    if sub(t, 1, 3) == "To " or to ~= "" and sub(t, 1, #to) == to then return nil end
    local out, from, hit = {}, 1, false
    while from do
        local a, b = find(t, DOT, from, true)
        local piece = sub(t, from, a and a - 1 or nil)
        local place = match(piece, "^(.*[\208-\211].*) free$")       -- the minimap button's tip: place and price
        if piece == "free" then
            piece, hit = FREE, true
        elseif place then
            piece, hit = place .. " " .. FREE, true
            local en = ns.English(place)
            if en then ns.Same(piece, en .. " free") end
        elseif not ns.Cyr(piece) and (ns.IsMissed(piece) or ns.T[piece]) then
            return nil
        end
        out[#out + 1] = piece
        from = b and b + 1
    end
    return hit and table.concat(out, DOT) or nil
end

local function Free(fs, t, glued)
    if not find(t, "free", 1, true) then return nil end
    local new = Price(t) or glued and Glued(t) or nil
    if not new or IsNote(fs) then return nil end
    ns.Same(FREE, "free")
    return new
end

-- The pill on the map panel shows the player's zone as the game names it, not by W.PlaceLabel (UI/Rider/HomeMap.lua:452).
local function ZoneTag(fs, t)
    if ns.Cyr(t) then return nil end
    local ok, tag = pcall(fs.GetParent, fs)
    if not ok or type(tag) ~= "table" or type(tag.SetTag) ~= "function" then return nil end
    local f = tag
    for _ = 1, 2 do
        ok, f = pcall(f.GetParent, f)
        if not ok or type(f) ~= "table" then return nil end
        if f.zone == tag then
            local uk = ns.W.PlaceLabel(t)
            return type(uk) == "string" and ns.Cyr(uk) and uk or nil
        end
    end
    return nil
end

-- After Wuber set a label's text: what that text was made of, kept as long as the label.
local function Noted(_, fs)
    if type(fs) ~= "table" then return false end
    local t = fs.wuberText
    if t == said[fs] or type(t) ~= "string" then return false end
    if ns.Wanted() then
        local new = Free(fs, t, true) or ZoneTag(fs, t)
        if new and Raw(fs, new) then
            fs.wuberText = new
            t = new
        end
    end
    if ns.Cyr(t) then
        said[fs], src[fs] = t, ns.Source(t)
    elseif said[fs] then
        said[fs], src[fs] = nil, nil
    end
    return false
end

-- ── One label ─────────────────────────────────────────────────────────────────────────────────

-- A row of a card lays its words out from its own copy of them (Theme/Forms.lua Group:Row), so that copy turns too. Its
-- title and second line hand a new text to the row, which draws it only when it is shown: then the game's own SetText.
local COPIES = { "titleText", "subText", "valueText", "markLineText" }

local function Put(fs, was, text)
    local ok, row = pcall(fs.GetParent, fs)
    row = ok and type(row) == "table" and type(row.titleText) == "string" and row or nil
    fs:SetText(text)
    if row then
        for i = 1, #COPIES do
            if row[COPIES[i]] == was then row[COPIES[i]] = text end
        end
    end
    if TextOf(fs) == was then Raw(fs, text) end
end

local function ToEnglish(fs, last)
    local t = TextOf(fs)
    if not t or not ns.Cyr(t) then return end
    local s = said[fs] == t and src[fs] or nil
    local en = ns.English(t, s, last)
    if not en or en == t then return end
    Put(fs, t, en)
    pair[fs] = { en = en, uk = t, src = s }
end

local contexts                            -- texts that have a second meaning: a bare text does not say which
local function FromKey(t)
    local uk = ns.T[t]
    if not uk or uk == t or not ns.Cyr(uk) or uk:find("%%[%d%.sdf]") then return nil end
    if not contexts then
        contexts = {}
        for key in pairs(ns.T) do
            local at = key:find(": ", 1, true)
            if at and ns.CONTEXTS[key:sub(1, at - 1)] then contexts[key:sub(at + 2)] = true end
        end
    end
    return not contexts[t] and uk or nil
end
ns.FromKey = FromKey

-- A paragraph Wuber glued of two whole texts with a space (UI/Settings/Rows.lua:921) while the key was held.
local function TwoTexts(t)
    local at = #t <= 4000 and find(t, ". ", 1, true) or nil
    for _ = 1, 40 do
        if not at then return nil end
        local a = FromKey(sub(t, 1, at))
        local b = a and FromKey(sub(t, at + 2))
        if b then return a .. " " .. b end
        at = find(t, ". ", at + 1, true)
    end
    return nil
end

-- The same with " · " (the legend of a chart, UI/Driver/Earnings.lua:261): every piece ours, or nothing turns.
local function Dotted(fs, t)
    if #t > 400 or not find(t, DOT, 1, true) or IsNote(fs) then return nil end
    local out = {}
    for piece in (t .. DOT):gmatch("(.-)" .. DOT) do
        local uk = ns.Ukrainian(piece) or FromKey(piece)
        if not uk then return nil end
        out[#out + 1] = uk
    end
    return table.concat(out, DOT)
end

local function ToOurs(fs, fresh)
    local t = TextOf(fs)
    local p = pair[fs]
    pair[fs] = nil
    if p and p.en ~= t then p = nil end
    if not t or not p and ns.Cyr(t) then return end
    local uk = p and p.uk or ns.Ukrainian(t) or Free(fs, t) or ZoneTag(fs, t) or TwoTexts(t) or Dotted(fs, t)
        or fresh and FromKey(t)
    if not uk then return end
    Put(fs, t, uk)
    said[fs], src[fs] = uk, p and p.src or ns.Source(uk)
end

-- The label still shows a text of ours.
function ns.ShowsOurs(fs)
    local t = TextOf(fs)
    return t and said[fs] == t and ns.Cyr(t) and t or nil
end

-- A hidden row has a copy but no text on its label yet: the copy turns by itself, after the label.
local OWN, copies = { title = "titleText", sub = "subText", markLine = "markLineText" }, setmetatable({}, weak)
local function Copy(fs, ours, how)
    local ok, row = pcall(fs.GetParent, fs)
    if not ok or type(row) ~= "table" then return end
    for name, field in pairs(OWN) do
        if row[name] == fs then
            local list = ours and copies[fs] or {}
            ns.TurnSlot(list, row, field, ours, how)
            if ours then copies[fs] = nil elseif list[1] then copies[fs] = list end
        end
    end
end

-- how: to ours, also a text Wuber drew before we were on; to English, any true English of a Ukrainian that has two.
function ns.TurnLabel(fs, ours, how)
    if type(fs) ~= "table" or not ns.IsLabel(fs) then return end
    local bare = not TextOf(fs)
    if ours then ToOurs(fs, how) else ToEnglish(fs, how) end
    if bare or copies[fs] then Copy(fs, ours, how) end      -- else Put has turned the copy with the label
end

function ns.LabelsIn()
    local T = ns.Theme()
    if not T then return end
    ns.NetIn(T)                           -- first: our fields lie over its hooks
    ns.Field(T, "Fit", Noted)
    ns.Field(T, "TipHook", ns.TipMade)
end
