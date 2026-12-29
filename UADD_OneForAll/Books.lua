-- UADD - OneForAll: its 6.13.0 lines, each with a reader of its own (lessons 6, 9, 31, 56). Loaded after Readers.lua.
--   W.BookRow: a Library Books row's name (UI/Books.lua): the row's own book entry (row.book), its item name through
--     the Item route (ClassicUA first); the same name on a label that is no book row stays English
--   its book tooltip (UI/Books.lua showBookTooltip), only lines its book data builds (OneForAll.BOOKS, by exact text):
--     "<zone> - <subzone>" (ZoneSub: whole through the Zone route, else each side; one side unknown: whole English);
--     on the tooltip only (Chat.lua's words, W.BookTip): the book's name (Item route), a zone alone (a book with no
--     subzone) and a subzone alone (its map pin). Any other dashed line (another addon's "Thrall - Mograine") is no book line: no route asked (lesson 12)
--   its dungeon lines (UI/QuestPrep.lua title, UI/Search.lua hits, UI/TrackerQuests.lua title "Quests - <dungeon>"):
--     the dungeon one of its own (W.Dungeon) or a wing ("Scarlet Monastery: Armory", Joined.lua's Place)
--   its quest tracker's lines (UI/TrackerQuests.lua): "Ready to turn in" with a grey " - <place>", and
--     "Accept: <quest>" with its place on a second line (W.Tracked, called by Words.lua's Look)
--   its quest prep window's zone headers (UI/QuestPrep.lua): "Here: <zone>" and the zone alone, known by their row
--     (W.PrepZone: a header row of its list, r.e nil), through the Zone route
-- Every game name through its route; one unknown: the whole line English (lesson 9). A line its book data builds
-- that missed is not asked again for MISS_FOR seconds (a refilled tooltip asks nothing; a "wait" is asked again later).
-- Ours, false (a part unknown: the whole line English), or nil (not one of these lines).

local _, ns = ...
local U = UADD
local find, sub = string.find, string.sub
local W = ns.Words
local P = W.P
local J = W.Pieces
local ROUTED = W.ROUTED
local CYR = "[\208-\210]"
local DASH = " - "
local MISS_FOR, MAXMEMO = 30, 300

local function Bare(n)                              -- a name we may ask: short, one line, no marks or edge spaces
    return type(n) == "string" and n ~= "" and #n <= 80 and not find(n, "[|%[%(%)\n]") and not find(n, "^%s")
        and not find(n, "%s$")
end

local function Good(uk, en)
    return type(uk) == "string" and uk ~= en and find(uk, CYR) ~= nil and not find(uk, "|", 1, true)
end

-- A bare game name through one UADD.UALL route (lessons 20, 25).
local function Ask(p, route, ...)
    if not Bare(p) or not find(p, "^%u") then return nil end
    P.asked = true                                  -- a game name: a miss now may be an answer later
    if type(route) ~= "function" then return nil end
    local ok, uk = W.Late(pcall(route, ...))
    if ok and Good(uk, p) then return uk end
    return nil
end
local function Route(name) return UADD.UALL and UADD.UALL[name] end
local function Npc(p) return Ask(p, Route("Npc"), p) end
local function Quest(p) return Ask(p, Route("Quest"), nil, p) end
local function Item(p) return Ask(p, Route("Item"), p) end

-- Its book data: the exact place lines and names its book tooltip draws, rebuilt only when OneForAll.BOOKS changes.
local booksT, PLACES, NAMES
local function Books()
    local F = rawget(_G, "OneForAll")
    local list = type(F) == "table" and rawget(F, "BOOKS")
    if type(list) ~= "table" then return nil end
    if list ~= booksT then
        local places, names = {}, {}
        for _, b in pairs(list) do
            if type(b) == "table" then
                local z, sz, n = rawget(b, "zone"), rawget(b, "subzone"), rawget(b, "name")
                if type(sz) ~= "string" or sz == "" then sz = nil end
                if type(z) == "string" and z ~= "" then places[sz and (z .. DASH .. sz) or z] = true end
                if sz then places[sz] = true end      -- its map pin's tooltip draws the subzone alone (MapLandmarks.lua)
                if type(n) == "string" and n ~= "" then names[n] = true end
            end
        end
        booksT, PLACES, NAMES = list, places, names
    end
    return PLACES, NAMES
end

-- Answers for book lines, by text: a hit kept, a miss kept MISS_FOR seconds (bounded; W.Forget empties it).
local memo, nmemo = {}, 0
local function Now() local ok, t = pcall(GetTime) return ok and type(t) == "number" and t or 0 end
local function Memo(s)
    local m = memo[s]
    if m == nil then return nil end
    if m.uk then return m.uk end
    if Now() - m.at < MISS_FOR then return false end
    memo[s] = nil
    return nil
end
local function Keep(s, uk)
    if nmemo >= MAXMEMO then memo, nmemo = {}, 0 end
    if memo[s] == nil then nmemo = nmemo + 1 end
    memo[s] = { uk = uk or nil, at = Now() }
    return uk or false
end
local Forget = W.Forget
function W.Forget(...)
    memo, nmemo, booksT, PLACES, NAMES = {}, 0, nil, nil, nil
    return Forget(...)
end

function W.BookRow(fs, s)
    local r = U.ParentOf(fs)
    local book = r and rawget(r, "book")
    if type(book) ~= "table" or rawget(r, "statusText") == fs then return nil end
    local name = rawget(book, "name")
    if type(name) ~= "string" or name ~= s then return nil end   -- its name column only (the zone column has more)
    if not Bare(name) then return false end
    P.asked = true
    local ok, uk = pcall(P.Item, name)
    if not ok or not Good(uk, name) then return false end
    return uk
end

-- A Library Books row's name label (its row.book's name, not its status), for Fit.lua's room (lesson 5).
function W.IsBookName(fs, s)
    local r = U.ParentOf(fs)
    local book = r and rawget(r, "book")
    return type(book) == "table" and rawget(r, "statusText") ~= fs and rawget(book, "name") == s
end

local function Sub(r)                               -- a subzone: the Zone route, the Text route, or "A, B" each part
    local uk = J.Zone(r) or J.Text(r)
    if uk or not find(r, ", ", 1, true) then return uk end
    local c = find(r, ", ", 1, true)
    local a, b = J.Zone(sub(r, 1, c - 1)), J.Zone(sub(r, c + 2))
    return a and b and (a .. ", " .. b) or nil
end

local function ZoneSub(s)
    if #s > 120 or find(s, "[|%d\n]") then return nil end
    local at = find(s, DASH, 1, true)
    if not at or at < 2 then return nil end
    local places = Books()
    if not places or not places[s] then return nil end   -- only a line its book data builds: others ask nothing
    local m = Memo(s)
    if m ~= nil then return m end
    local whole = J.Zone(s)
    if whole then return Keep(s, whole) end
    local l, r = sub(s, 1, at - 1), sub(s, at + #DASH)
    local lk = not find(r, DASH, 1, true) and J.Zone(l)
    local rk = lk and Sub(r)
    return Keep(s, rk and (lk .. DASH .. rk))
end

-- The book tooltip's name and zone-alone lines (Chat.lua's tooltip words only: on its window a name alone is known
-- by its row, W.BookRow, never by its words, lesson 56).
function W.BookTip(en)
    local s = U.Plain(en)
    if not s or #s > 120 or find(s, CYR) then return nil end
    local places, names = Books()
    if not places then return nil end
    local name, place = names[s], places[s] and not find(s, DASH, 1, true)
    if not name and not place then return nil end
    local m = Memo(s)
    if m ~= nil then return m or nil end
    return Keep(s, (name and Item(s)) or (place and Sub(s)) or nil) or nil
end

-- A dungeon of its own, or one wing of one (Joined.lua's Place: the wing asked whole, never split).
local function Dun(name)
    if not Bare(name) then return nil end
    local uk = W.Dungeon(name)
    if not uk and find(name, ": ", 1, true) and J.Place then uk = J.Place(name) end
    return Good(uk, name) and uk or nil
end

local DUNGEON_HEADS = { "Quest preparation: ", "Quest, ", "Key, " }

local function Dungeoned(s)
    if #s > 120 then return nil end
    for i = 1, #DUNGEON_HEADS do
        local h = DUNGEON_HEADS[i]
        if sub(s, 1, #h) == h then
            local t = ns.OFA["Code." .. U.Hash(h .. "%s")]
            local name = sub(s, #h + 1)
            if type(t) ~= "string" or not Bare(name) then return nil end
            local uk = Dun(name)                       -- nil: no dungeon of its own ("Quest, level 5"), not this line
            if not uk then return nil end
            local ok, out = pcall(string.format, t, uk)
            return ok and out or false
        end
    end
    return nil
end

-- UI/TrackerQuests.lua:145: L["Quests"] .. " - " .. <dungeon>.
local QUESTS = "Quests" .. DASH
local function Quests(s)
    if sub(s, 1, #QUESTS) ~= QUESTS or #s > 120 then return nil end
    local head = P.Exact("Quests")
    if not head then return nil end
    local uk = Dun(sub(s, #QUESTS + 1))
    return uk and (head .. DASH .. uk) or false
end

-- A place as FLT.PlaceText takes it: "<who>, <zone>", "<who>, inside <dungeon>", or a zone or NPC alone.
-- A tail in brackets ("(upstairs)") is its own English: the whole line stays English.
local INSIDE = "inside "
local function Place(x)
    if x == "" or #x > 100 or find(x, "[|%(\n]") then return nil end
    local c = find(x, ", ", 1, true)
    if not c then return J.Zone(x) or Npc(x) end
    local who, zone = sub(x, 1, c - 1), sub(x, c + 2)
    local wk = Npc(who)
    if not wk then return nil end
    if sub(zone, 1, #INSIDE) == INSIDE then
        local t, d = ns.OFA["Code." .. U.Hash("inside %s")], Dun(sub(zone, #INSIDE + 1))
        if type(t) ~= "string" or not d then return nil end
        local ok, out = pcall(string.format, t, d)
        return ok and (wk .. ", " .. out) or nil
    end
    local zk = J.Zone(zone)
    return zk and (wk .. ", " .. zk) or nil
end

-- Its tracker's sub lines (UI/TrackerQuests.lua:163, :166), each as one text in its own colours.
local READY, GREY, BLUE = "|cff59ff66", "|r|cffb0b0b0 - ", "|cff66ccff"
function W.Tracked(s)
    local lead = sub(s, 1, 10)
    if lead ~= READY and lead ~= BLUE then return nil end
    if #s > 300 or sub(s, -2) ~= "|r" then return nil end
    if lead == READY then
        local g = find(s, GREY, 11, true)
        if not g then return nil end
        local head = P.Exact(sub(s, 11, g - 1))
        if not head then return nil end
        local pk = Place(sub(s, g + #GREY, -3))
        return pk and (READY .. head .. GREY .. pk .. "|r") or false
    end
    local body = sub(s, 11, -3)
    local ACCEPT = "Accept: "
    if sub(body, 1, #ACCEPT) ~= ACCEPT then return nil end
    local t = ns.OFA["Code." .. U.Hash("Accept: %s")]
    if type(t) ~= "string" then return nil end
    local nl = find(body, "\n", 1, true)
    local q, place = sub(body, #ACCEPT + 1, (nl or #body + 1) - 1), nl and sub(body, nl + 1) or nil
    local qk = Quest(q)
    if not qk then return false end
    local pk = place and Place(place)
    if place and not pk then return false end
    local ok, out = pcall(string.format, t, qk)
    if not ok then return false end
    return BLUE .. out .. (pk and ("\n" .. pk) or "") .. "|r"
end

-- Its quest prep window's zone headers (UI/QuestPrep.lua:338): a header row (r.e nil) of its list, its title.
local HERE = "Here: "
function W.PrepZone(fs, s)
    local r = U.ParentOf(fs)
    if not r or rawget(r, "title") ~= fs or rawget(r, "e") ~= nil then return nil end
    local qp = rawget(_G, "OneForAllQuestPrep")
    local child = U.CanRead(qp) and rawget(qp, "child")
    if not child or U.ParentOf(r) ~= child then return nil end
    if #s > 100 or find(s, "[|\n]") then return nil end
    if sub(s, 1, #HERE) == HERE then
        local head = P.Exact("Here")
        local zk = head and J.Zone(sub(s, #HERE + 1))
        return zk and (head .. ": " .. zk) or false
    end
    if not find(s, "^%u[%a' %-]+$") then return nil end   -- ours ("Without a place on the map"): Translate's
    if P.Exact(s) then return nil end
    return J.Zone(s) or false
end

-- Its Library Books page's second NPC (UI/Books.lua :118, 6.23.0), the NPC through the Npc route.
local FOUR = "Set 4 and the 35 book reward: "
local function Four(s)
    if sub(s, 1, #FOUR) ~= FOUR then return nil end
    local who, t = Npc(sub(s, #FOUR + 1)), ns.OFA["Code." .. U.Hash(FOUR .. "%s")]
    if not who or type(t) ~= "string" then return false end
    local ok, uk = pcall(string.format, t, who)
    return ok and uk or false
end

ROUTED[#ROUTED + 1] = Four
ROUTED[#ROUTED + 1] = ZoneSub
ROUTED[#ROUTED + 1] = Dungeoned
ROUTED[#ROUTED + 1] = Quests

local Headed = W.Headed
function W.Headed(s)
    if Headed(s) then return true end
    if type(s) ~= "string" or #s > 120 then return false end
    local places, names = Books()
    return places ~= nil and (places[s] or names[s]) == true
end
