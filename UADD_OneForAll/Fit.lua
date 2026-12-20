-- UADD - OneForAll: does a text of ours fit where its English sits (lesson 5)? Never a font made smaller: a text of
-- ours that would run over its neighbour, or be cut, stays English.
-- One rule for every site (lesson 5 again, 2026-12-20: 16 of its 28 small-caps titles stayed English for good, each
-- held to "no wider than its English" with hundreds of pixels free beside it):
--   * ours fits its REAL room (what the addon leaves it now; a neighbour counts only while shown): ours;
--   * else the English would not fit there either and ours is no wider than it (5% and 2 pixels: rounding and
--     hinting): ours, never worse than the English;
--   * else (ours would be cut or run over where the English would not): the English, recorded with its numbers
--     (U.Lost "width", ours / room / English px, while /uadd missed on: lesson 108);
--   * its room not known yet (nil, 0: the addon lays it out after its SetText) and ours wider than its English: not
--     a final no (nil): asked again (F.Again: its next SetWidth, a few timed tries), never kept as an answer.
--   * F.Room(fs, s, uk, room): that rule; true, false or nil (above). Its buff cards, loot feed, flight bar
--     (Cards.lua), its labels on game frames (Born.lua), its trainer window (Trained.lua), Caps.lua's small caps
--     (F.Verdict on widths it measured itself).
--   * F.Label(fs, s, uk): the same for the walker's labels with a box of their own: its pet zone labels (Hunter Pets
--     > Rare Tames: 120 wide, no wrap, UI/HunterPets.lua), its rare tame rows (a name box 300 wide that wraps: ours
--     on one line, else no wider than its English), Library Books rows, "To <stop>" rows, its trainer window
--     (W.TrainedFit, Trained.lua). Measured in UADD's Cyrillic font at the label's own size (a hidden probe of our
--     own, U.CyrFix). Not measurable: ours.

local _, ns = ...
local U = UADD
local W = ns.Words
local F = {}
ns.Fit = F

local TOL, PX = 1.05, 2
local KEY = "oneforall"

local function Width(fs)
    local ok, w = pcall(fs.GetStringWidth, fs)
    return ok and tonumber(w) or 0
end

function F.Sum(list)                               -- the widths of its pieces, as drawn now
    local n = 0
    for _, fs in ipairs(list) do n = n + Width(fs) end
    return n
end

function F.Wider(ours, theirs)
    return type(ours) == "number" and type(theirs) == "number" and ours > theirs * TOL + PX
end

-- The rule on widths already measured: true (ours), false (the English), nil (room unknown: ask again).
function F.Verdict(w, room, en)
    if type(w) ~= "number" then return true end
    if type(room) ~= "number" then room = nil end  -- nil: not known (a host not laid out: its caller says so)
    if room and w <= room + PX then return true end
    if type(en) == "number" and not F.Wider(w, en) and (not room or en > room + PX) then return true end
    if not room then return nil end
    return false
end

-- room when its host is laid out (a width over 0), else nil (not known yet)
function F.Known(hostW, room)
    return type(hostW) == "number" and hostW > 0 and room or nil
end

-- A refusal, with its numbers, while /uadd missed on (lesson 108); room nil: not known
function F.Lost(fs, s, w, room, en)
    if U.Lost then U.Lost(KEY, s, "width", fs, { w, room, en }) end
end

-- Hidden probes of our own, in UADD's Cyrillic font: one per font object of the labels measured (the label's own size,
-- so no scaling from another size: hinting makes small sizes relatively wider), else one at GameFontNormal's size,
-- scaled. Its objects are those the labels get anyway (one per file, size and flags: Font.lua).
-- own: a probe left in its object's own font, for the English as the addon draws it (lesson 5 again, 2026-12-20: the
-- English measured in our Cyrillic file came out narrower than drawn, so "the English fits too" refused ours).
local probes, kept, holder = {}, {}, nil
local function Probe(name, own)
    local key = own and name .. "|own" or name
    local p = probes[key]
    if p ~= nil then return p or nil end
    probes[key] = false
    if not holder then holder = CreateFrame("Frame") holder:Hide() end
    local ok, fs = pcall(holder.CreateFontString, holder, nil, "BACKGROUND", name)
    if ok and type(fs) == "table" and (own or U.CyrFix(fs, kept)) then probes[key] = fs return fs end
    return nil
end

local function ObjectName(fs)
    if type(fs.GetFontObject) ~= "function" then return nil end
    local ok, o = pcall(fs.GetFontObject, fs)
    if not ok or type(o) ~= "table" or type(o.GetName) ~= "function" then return nil end
    local okn, n = pcall(o.GetName, o)
    return okn and type(n) == "string" and rawget(_G, n) == o and n or nil
end

-- t's width in UADD's font at fs's size, plus `icons` pictures one line high (|T...:0:0|t: as wide as the font's
-- size); nil: not measurable
local function Measure(fs, t, icons, own)
    local _, size = fs:GetFont()
    if type(size) ~= "number" then return nil end
    local name = ObjectName(fs)
    local p = name and Probe(name, own)
    if p then
        local _, ps = p:GetFont()
        if type(ps) ~= "number" or math.abs(ps - size) > 0.05 then p = nil end   -- a size set by hand: scaled
    end
    p = p or Probe("GameFontNormal", own)
    if not p then return nil end
    local _, psize = p:GetFont()
    p:SetText(t)
    local w = p.GetUnboundedStringWidth and p:GetUnboundedStringWidth() or p:GetStringWidth()
    p:SetText("")
    if type(w) ~= "number" or type(psize) ~= "number" or psize <= 0 then return nil end
    return w * size / psize + (tonumber(icons) or 0) * size
end
F.Measure = Measure

-- its colour codes out; its pictures (money coins: its trainer footer) out and counted, so a code's path never
-- counts as letters (the measured text and the number of pictures: Measure's last two arguments)
local function Bare(t)
    t = t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    local n
    t, n = t:gsub("|T[^|]*|t", "")
    return t, n
end

-- F.Room(fs, s, uk, room): the rule above for uk (one line) on fs, room in pixels (nil: not known yet; a caller whose
-- host has no width yet passes nil, F.Known).
function F.Room(fs, s, uk, room)
    if type(uk) ~= "string" or type(s) ~= "string" or type(fs) ~= "table" or type(fs.GetFont) ~= "function" then
        return true
    end
    local w = Measure(fs, Bare(uk))
    if not w then return true end
    local en = Measure(fs, Bare(s), nil, true)
    local v = F.Verdict(w, room, en)
    if v ~= true then F.Lost(fs, s, w, room, en) end
    return v
end

-- Asked again (a "no" that hangs on a room the addon sets after its SetText, or not known yet): fs's next SetWidth (a
-- post-hook, once per label), and every RETRY s up to TRIES times (CardWait.lua's), never in combat; only while fs
-- still shows that English. redo(fs): asks it (default: the walker's Apply, Screen.lua; its answer was never kept).
local again, hooked = {}, {}
local function Redo(fs)
    local a = again[fs]
    if not a or not ns.On() then return end
    local ok, t = pcall(fs.GetText, fs)
    if not ok or t ~= a.en then again[fs] = nil return end
    if U.AfterCombat(function() Redo(fs) end) then return end
    again[fs] = nil
    if a.redo then a.redo(fs) return end
    local S = ns.Screen
    if type(S) == "table" and type(S.W) == "table" and type(S.W.Apply) == "function" then S.W.Apply(fs) end
end
local function OnWidth(fs) if again[fs] then U.SafeCall(Redo, fs) end end
function F.Again(fs, en, redo)
    if type(fs) ~= "table" or type(en) ~= "string" then return end
    again[fs] = { en = en, redo = redo }
    if not hooked[fs] and type(fs.SetWidth) == "function" and type(hooksecurefunc) == "function" then
        hooked[fs] = true
        pcall(hooksecurefunc, fs, "SetWidth", OnWidth)
    end
    local T = W.CardWait
    if not redo and type(T) == "table" and T.Later then T.Later(fs, en) end
end
function F.Done(fs) again[fs] = nil end

-- ours (uk) when it fits room (F.Room); else false, asked again once its host sets its width (F.Again)
function F.Take(fs, s, uk, room)
    if F.Room(fs, s, uk, room) then return uk end
    F.Again(fs, s)
    return false
end

function F.Label(fs, s, uk)
    if type(uk) ~= "string" or type(fs) ~= "table" or type(fs.GetWidth) ~= "function" then return true end
    -- its trainer window's title, footer and rows (Trained.lua; mine: one of its labels, trained its answer)
    local trained, mine = nil, false
    if W.TrainedFit then trained, mine = W.TrainedFit(fs, s, uk) end
    if mine then return trained end
    -- a Library Books row's name: a box 300 wide with no wrap (UI/Books.lua) that cuts with "..." (the self-test of
    -- 2026-12-11: ours 327 px where its English took 291). A game name (UALL Forever's, ClassicUA's: lesson 9) has no
    -- shorter word of ours.
    if W.IsBookName and W.IsBookName(fs, s) then
        if type(fs.CanWordWrap) == "function" and fs:CanWordWrap() ~= false then return true end
        local box = tonumber(fs:GetWidth())
        if not box or box <= 0 then return true end
        return F.Room(fs, s, uk, box)
    end
    -- a rare tame's row (its name box, 300 wide, wraps: owner's shot 2026-11-29): ours on one line, or no longer than
    -- its English (that wraps as well)
    if W.IsTameRow and W.IsTameRow(s) then
        local box = tonumber(fs:GetWidth())
        if not box or box <= 0 then return true end
        local w, en = Measure(fs, Bare(uk)), Measure(fs, Bare(s), nil, true)
        if not (w and en) then return true end
        if w <= box + PX or not F.Wider(w, en) then return true end
        F.Lost(fs, s, w, box, en)
        return false
    end
    -- "To <stop>, <zone>" on a one-line label of a fixed width (its dock window, 222 wide: MapLandmarks.lua dockLine;
    -- its search rows): «Напрямок: ...» is about 60 px longer than "To ", so the rule above (cut with "..." otherwise)
    if W.IsTo and W.IsTo(s) then
        if type(fs.CanWordWrap) ~= "function" or fs:CanWordWrap() ~= false then return true end
        local box = tonumber(fs:GetWidth())
        if not box or box <= 0 then return true end
        return F.Room(fs, s, uk, box)
    end
    if not (W.IsPetZone and W.IsPetZone(s)) then return true end
    if type(fs.CanWordWrap) ~= "function" or fs:CanWordWrap() ~= false then return true end
    local box = tonumber(fs:GetWidth())
    if not box or box <= 0 then return true end
    return F.Room(fs, s, uk, box)
end
