-- UADD - OneForAll: its small windows outside the main one, each label known by its own frame and field (lessons 31,
-- 56), never by its words. Called by Screen.lua's walker (ours, false: whole English, nil: not one of these).
--   its buff reminder cards (QoL.lua `card`, 6.7.1 and 6.8.0): `c.title` is the card's buff (`c.spell`): a spell
--     through the Spell route; a weapon key "<item>@mh|oh" shows the item, through the Item route with its id
--     (ClassicUA's API first).
--     `c.sub` of a weapon card (`paintCard`): "<Hand>  run out|Running out  <clock>[  <charges>][  none in bags]":
--     each part ours, the clock kept; one unknown: whole English. Its wide gaps ("  ") are its layout, not words:
--     ours reads as one sentence, single-spaced («<Рука>: <стан>[ <годинник>][, <заряди>][, <немає в сумках>]»; the
--     owner's shot of 2026-12-16 showed «Основна рука  сплив»)
--   its loot feed's skill-up line (QoL.SkillMessage): "<skill> <rank>": a profession from the glossary (UALL
--     Forever's word, lesson 17), else the Spell route; the rank kept
--   its flight bar's place (Flights.lua `paint`, `bar.dest`): a flight stop's name, short: J.Stop (the Zone route)
--   its flight bar's line below (`bar.next`): "Next: <stop>" in white, "Landing at <stop>", or the zone alone; with no
--     time under its clock, up to its button (FlightRoom.lua)
-- Each must fit (lesson 5 again, Fit.Room): within its real room, else no wider than an English that would not fit
-- either; its room not known yet (its card or bar not laid out): asked again (Fit.Again), never a final no. A name no
-- source has: English.

local _, ns = ...
local U = UADD
local find, sub = string.find, string.sub
local W = ns.Words
local P = W.P
local J = W.Pieces
local CYR = "[\208-\210]"

local function Bad(s)                              -- not a bare game name (lessons 20, 25)
    return #s == 0 or #s > 80 or find(s, "[|%[%(%)\n]") or find(s, "^%s") or find(s, "%s$")
end
local function Good(uk, en)
    return type(uk) == "string" and uk ~= en and find(uk, CYR) and not find(uk, "|", 1, true)
end

local function Named(f, name)                      -- f is the addon's frame of that global name
    local ok, n = pcall(f.GetName, f)
    return ok and n == name
end

-- fs's parent, when fs is its field `field` and the parent sits in the frame named `root` (two levels at most)
local function Own(fs, field, root)
    local okp, c = pcall(fs.GetParent, fs)
    if not okp or type(c) ~= "table" or rawget(c, field) ~= fs then return nil end
    if Named(c, root) then return c end
    local okh, h = pcall(c.GetParent, c)
    return okh and type(h) == "table" and Named(h, root) and c or nil
end

local function Width(f)
    local ok, w = pcall(f.GetWidth, f)
    return ok and tonumber(w) or 0
end
local function Self(fs) local w = Width(fs) return ns.Fit.Known(w, w) end   -- its own width, nil while 0

-- Buff reminder: the room a card's label has, from where it starts (its icon 10 + 46, then 12) to the card's
-- right edge; the title's row also holds the snooze button (18 wide, 6 from the edge), only while it shows: it is
-- off by default (QoL.lua buffSnoozeBtn = false; the owner's shot of 2026-12-20: «Слабка чарівна олія» about 180 of
-- the 176 left beside a hidden button, so "width", English).
local LEFT, ZZ = 68, 26

local function Zz(c)                               -- the snooze button's share of the title's row: 0 while hidden
    local b = rawget(c, "zz")
    if type(b) ~= "table" then return ZZ end
    local ok, shown = pcall(b.IsShown, b)
    return (ok and shown == false) and 0 or ZZ
end

local function Card(fs, field)     -- nil: not a card's; false: no buff now (a spare, hidden), never kept (lesson 53)
    local c = Own(fs, field, "OneForAllBuffReminder")
    local spell = c and rawget(c, "spell")
    if type(spell) ~= "string" or spell == "" or #spell > 120 then return c and false end
    return c, spell
end

-- its title's game name: the item's id for ClassicUA's API, a "not now" asked again (CardWait.lua)
local T = W.CardWait local NotNow, Later, ItemId = T.NotNow, T.Later, T.ItemId

function W.BuffTitle(fs, s)
    local c, spell = Card(fs, "title")
    if c == false then return T.No(fs, s, "nobuff") end   -- no buff now: English, not kept; T.No: why (lesson 108)
    if not c or spell == "Example buff" then return nil end   -- its sample card: its own word (Translate)
    if not W.Index then W.Index = T.Hovered end    -- its tooltip (Chat.lua); not before a card: asked on every line (84)
    local item = spell:match("^(.+)@%a%a$")
    if s ~= (item or spell) then return T.No(fs, s, "other") end   -- not its buff (yet): asked again at its next SetText
    if Bad(s) then return T.No(fs, s, "odd") end
    P.asked = true                                 -- a game name: a miss now may be an answer later
    local uk, id
    if item then
        id = ItemId(spell, s)
        local ok, v = pcall(P.Item, s, id)
        uk = ok and v or nil
    else
        uk = J.Spell(s)
    end
    if not Good(uk, s) then
        local later = NotNow(item, s, id)
        if later then Later(fs, s, true) end
        U.Lost("oneforall", s, later and "later" or "route", fs)   -- why, while /uadd missed on (lesson 108)
        return false
    end
    -- QoL.lua checkBuffs sets the title before it lays the card out and shows or hides its snooze button: a "too wide" is
    -- asked again (CardWait.lua: T.Zz at that call, T.Later). Fit.Room records the "width" (lesson 108).
    local cw = Width(c)
    if T.Zz(c, fs, s, uk, cw - LEFT - ZZ) then return false end
    if ns.Fit.Room(fs, s, uk, ns.Fit.Known(cw, cw - LEFT - Zz(c))) then T.Done(fs) return uk end
    Later(fs, s)
    return false
end

local HANDS = { mh = "main hand", oh = "off hand" }
local RUNNING, CLOCK = "Running out  |cffffd100", "|r"
local EXTRA = { ["|cff9d9d9d"] = true, ["|cffff6040"] = true }   -- its charges (grey), none in bags (red)

local function Upper(uk)                           -- its hand word starts the line: a capital, as its English
    local n = find(uk, "^[\208-\210]") and 2 or 1
    return U.UpperUk(sub(uk, 1, n)) .. sub(uk, n + 1)
end

-- its state after our colon: a small first letter («Спливає» -> «спливає»); a letter we do not know: as it is
local LOWER = { ["\208\132"] = "\209\148", ["\208\134"] = "\209\150", ["\208\135"] = "\209\151",
    ["\210\144"] = "\210\145" }
local function Lower(uk)
    local b1, b2 = uk:byte(1, 2)
    if b1 ~= 208 and b1 ~= 210 or not b2 then return uk end
    local low = LOWER[sub(uk, 1, 2)]
    if not low and b1 == 208 and b2 >= 144 and b2 <= 159 then low = "\208" .. string.char(b2 + 32)
    elseif not low and b1 == 208 and b2 >= 160 and b2 <= 175 then low = "\209" .. string.char(b2 - 32) end
    return low and (low .. sub(uk, 3)) or uk
end

function W.BuffSub(fs, s)
    local c, spell = Card(fs, "sub")
    local hand = c and HANDS[spell:match("^.+@(%a%a)$") or ""]
    if not hand then return c and nil end          -- a buff's line: its own words (Translate); no buff now: false
    if #s > 200 then return false end
    local head = string.upper(sub(hand, 1, 1)) .. sub(hand, 2) .. "  "
    if sub(s, 1, #head) ~= head then return false end
    local handUk = P.Exact(hand)
    if not handUk then return false end
    local rest, state, clock = sub(s, #head + 1), nil, ""
    if sub(rest, 1, 7) == "run out" then
        state, rest = P.Exact("run out"), sub(rest, 8)
    elseif sub(rest, 1, #RUNNING) == RUNNING then
        local m = rest:match("^%d+:%d%d", #RUNNING + 1)
        if not m or sub(rest, #RUNNING + #m + 1, #RUNNING + #m + 2) ~= CLOCK then return false end
        state, clock = P.Exact("Running out"), " |cffffd100" .. m .. CLOCK
        rest = sub(rest, #RUNNING + #m + 3)
    end
    if not state then return false end
    local out, n = { Upper(handUk), ": ", Lower(state), clock }, 4
    while rest ~= "" do
        local code, piece, tail = rest:match("^  (|c%x%x%x%x%x%x%x%x)([^|]+)|r(.*)$")
        if not code or not EXTRA[code] or n > 12 then return false end
        local uk = W.Atom(piece)
        if not Good(uk, piece) then return false end
        out[n + 1], out[n + 2], out[n + 3], out[n + 4] = ", ", code, uk, "|r"
        n, rest = n + 4, tail
    end
    local line = table.concat(out)
    local cw = Width(c)                            -- a card laid out after its SetText: asked again (Fit.Take)
    return ns.Fit.Take(fs, s, line, ns.Fit.Known(cw, cw - LEFT - 4))
end

-- Loot feed: a skill-up "<skill> <rank>" (QoL.SkillMessage: the game's skill name, then its new rank).
function W.FeedSkill(fs, s)
    local e = Own(fs, "text", "OneForAllLootFeed")
    if not e then return nil end
    local name, rank = s:match("^(%u[%a' %-]-) (%d+)$")
    if not name then return nil end                -- its loot and money lines: as before
    if Bad(name) then return false end
    local G, uk = U.Glossary, nil
    local id = "prof." .. (string.lower(name):gsub("[ %-']", "_"))
    -- only a profession the glossary has: another skill (a weapon, a language) asks the Spell route, and no
    -- unknown id fills the glossary's missing list
    if type(G) == "table" and type(G.Text) == "function" and type(G.entries) == "table" and G.entries[id] then
        local ok, v = pcall(G.Text, id)
        if ok and Good(v, name) then uk = v end
    end
    uk = uk or J.Spell(name)
    if not Good(uk, name) then return false end
    return ns.Fit.Take(fs, s, uk .. " " .. rank, Self(fs))
end

-- A flight master's place, a part of its taxi name ("Crossroads" of "Crossroads, The Barrens": its flight bar and
-- its tooltip, Flights.lua). The Zone route; then the place as the game names its area, "The " before it ("The
-- Crossroads"): ClassicUA keeps both forms as one name, UALL Forever only the area's (in its zones, or only in its
-- UI words), so with UALL Forever alone that stop stayed English (the owner's shot, 2026-12-10; lesson 50 again).
-- Asked, never written (lessons 9, 20, 25); a miss stays English. Also Routed.lua's Node (J.Stop, called at run time).
local THE = "The "
local function Stop(p)
    local uk = J.Zone(p)
    if uk or sub(p, 1, #THE) == THE or #p > 50 or not find(p, "^%u[%a' %-]*%a$") then return uk end
    return J.Zone(THE .. p) or J.Text(THE .. p)
end
J.Stop = Stop

-- Flight bar: where the flight lands, a flight stop's name without its zone (Flights.lua `short`).
function W.FlightDest(fs, s)
    if not Own(fs, "dest", "OneForAllFlightTimer") then return nil end
    if Bad(s) or find(s, ",", 1, true) then return false end
    local uk = J.Stop(s)
    if not Good(uk, s) then return false end
    -- Flights.lua paint sets the text before the width (bar.dest:SetText, then SetWidth(room)): the room read now is the
    -- last second's (or none, at its first paint), so a "no" is asked again after its SetWidth (Fit.Again)
    return ns.Fit.Take(fs, s, uk, Self(fs))
end

-- Flight bar, its line below (Flights.lua `paint`, `bar.next`), one of: its next stop in white
-- (string.format(L["Next: %s"], "|cffffffff" .. short(name) .. "|r")), where it lands after "Request stop"
-- (L["Landing at %s"] with short(name); its "...the next flight master" is a whole text: Translate), or the
-- destination's zone alone (zoneOf). Its template is known by hash only (no English here): our text of sort "n"
-- with one %s, which gets the place (J.Stop) in the same colour; one unknown: whole English (lessons 6, 9, 31).
-- Its %s n slot never worked through Shapes: that asks only the Item route, and the white run is in the slot.
local WHITE, MAXHEAD = "|cffffffff", 4
local function Template(t, name, lead, tail)
    local k = "Code." .. U.Hash(t)
    local uk = ns.OFA[k]
    if type(uk) ~= "string" or ns.SORT[k] ~= "n" or find(uk, "{", 1, true) then return nil end
    local a, b = find(uk, "%s", 1, true)
    if not a or find(uk, "%s", b + 1, true) then return nil end
    if Bad(name) or find(name, ",", 1, true) then return false end
    local place = J.Stop(name)
    if not Good(place, name) then return false end
    return sub(uk, 1, a - 1) .. lead .. place .. tail .. sub(uk, b + 1)
end
function W.FlightNext(fs, s)
    local bar = Own(fs, "next", "OneForAllFlightTimer")
    if not bar then return nil end
    if #s > 160 or P.Exact(s) then return nil end  -- a whole text of ours: Translate
    local out
    local a = find(s, WHITE, 1, true)
    if a then
        local r = find(s, "|r", a + #WHITE, true)
        if not r then return false end
        out = Template(sub(s, 1, a - 1) .. "%s" .. sub(s, r + 2), sub(s, a + #WHITE, r - 1), WHITE, "|r")
    elseif not find(s, "|", 1, true) then
        local at = 1
        for _ = 1, MAXHEAD do                      -- "<head> %s": its first 1..MAXHEAD words, a hash each
            local p = find(s, " ", at, true)
            if not p then break end
            out = Template(sub(s, 1, p) .. "%s", sub(s, p + 1), "", "")
            if out ~= nil then break end
            at = p + 1
        end
        if out == nil and not Bad(s) and not find(s, ",", 1, true) then   -- the destination's zone alone
            out = J.Zone(s)
            if not Good(out, s) then out = nil end
        end
    end
    if not out then return false end
    -- no time under its clock on this line (no white run): the room up to its button (FlightRoom.lua)
    local R = W.FlightRoom
    local room = not a and R.Room(bar)
    if room and ns.Fit.Verdict(ns.Fit.Measure(fs, (out:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))), room) then
        R.Note(fs, bar, out)
        return out
    end
    return ns.Fit.Take(fs, s, out, Self(fs))       -- its own room, set after its SetText as bar.dest's
end

-- Its dock window's rows (MapLandmarks.lua dockLine: "OneForAllDockTimer" .lines, 222 wide, one line): "To <stop>,
-- <zone>" with the glossary's short word (map.transport_to_short «Рейс: %s»): of its 16 rows «Напрямок: » fits 10 (UALL
-- Forever's words; 8 with ClassicUA's), «Рейс: » 15 (14) (PIL, 2026-12-10). Its shared "To %s" keeps «Напрямок: %s» (also its zone border pins: not a voyage).
-- Only where the full line is ours (Translate), so a row is ours exactly when it was; no short word: the full one.
-- Fit.lua still measures it (W.IsTo).
local DOCK = "OneForAllDockTimer"
local function DockRow(fs)
    local okp, c = pcall(fs.GetParent, fs)
    if not okp or type(c) ~= "table" or not Named(c, DOCK) then return false end
    local lines = rawget(c, "lines")
    if type(lines) ~= "table" then return false end
    for i = 1, 40 do                               -- a few rows (two per stop); never a long walk
        local l = lines[i]
        if l == nil then return false end
        if l == fs then return true end
    end
    return false
end
function W.DockTo(fs, s)
    if sub(s, 1, 3) ~= "To " or not DockRow(fs) then return nil end
    local full = W.Translate(s)
    if not full then return false end
    local G = U.Glossary
    local ok, short = pcall(G and G.Text, "map.transport_to_short")
    local place = W.ToPlace and W.ToPlace(sub(s, 4))
    if not ok or type(short) ~= "string" or not find(short, "%s", 1, true) or not Good(place, sub(s, 4)) then
        return full
    end
    local okf, out = pcall(string.format, short, place)
    return okf and out or full
end

function W.Cards(fs, s)
    local uk = W.DockTo(fs, s)
    if uk == nil then uk = W.BuffTitle(fs, s) end
    if uk == nil then uk = W.BuffSub(fs, s) end
    if uk == nil then uk = W.FeedSkill(fs, s) end
    if uk == nil then uk = W.FlightDest(fs, s) end
    if uk == nil then uk = W.FlightNext(fs, s) end
    return uk
end
