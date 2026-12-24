-- UADD - Wuber: game names (places, zones, a spell, the Mage's food) from ClassicUA, else UALL Forever; else English.
--
-- We write no game name. Wuber asks W.PlaceLabel for a place's shown name and keeps the English name itself for what
-- it saves, sends and compares, so only that answer is ours. Eats.ItemName is also compared with the trade window's
-- names, so it stays English there and is ours only in the lines made for the screen.

local _, ns = ...
local U = UADD
local R = U.UALL

local type, pcall, pairs, ipairs = type, pcall, pairs, ipairs

local known = {}                          -- route .. English -> the last answer, for a "wait" (combat, before login)
local places                              -- Wuber's own list: English name -> true
local items = {}                          -- the conjured items' names Wuber read from the game
local ours = {}                           -- our name -> true (a chip cuts its label at 16 bytes: 8 of our letters)
local waited = false

local function Keep(kind, en, uk, wait)
    local id = kind .. en
    if type(uk) == "string" and uk ~= "" and uk ~= en and ns.Cyr(uk) and not U.HasLatin(uk) then
        known[id] = uk
        ours[uk] = true
        ns.Read(uk, en)
        return uk
    end
    if not wait then known[id] = nil return nil end
    waited = true
    return known[id]
end

local function Ask(kind, route, en)
    if type(route) ~= "function" then return nil end
    local ok, uk, wait = pcall(route, en)
    if not ok then return nil end
    return Keep(kind, en, uk, wait)
end

local function Listed(name)
    if not places then
        places = {}
        for _, p in ipairs(type(ns.W.PLACES) == "table" and ns.W.PLACES or {}) do
            if type(p) == "table" then
                if type(p.name) == "string" then places[p.name] = true end
                if type(p.zone) == "string" then places[p.zone] = true end
            end
        end
    end
    return places[name] == true
end

-- The name of a place: from Wuber's list by itself; any other text only when it names the player's map or a map above.
local function PlaceName(en, mapID)
    if Listed(en) then return Ask("zone ", R.Zone, en) end
    if type(U.Place) ~= "function" then return nil end
    local ok, uk, wait = pcall(U.Place, en, R.Zone, mapID)
    if not ok then return nil end
    return Keep("zone ", en, uk, wait)
end

-- For a value in a line: its name or nil, and whether it is a place or an item at all.
function ns.NameOf(text)
    if Listed(text) then return Ask("zone ", R.Zone, text), true end
    if items[text] then return Ask("item ", R.Item, text), true end
    return nil, false
end

-- Wuber's words that are a game name whole.
local GAME = {
    ["zone: Winterspring"] = "Zone", ["Azeroth"] = "Zone", ["Eastern Kingdoms"] = "Zone", ["Kalimdor"] = "Zone",
    ["Ritual of Summoning"] = "Spell", ["Ritual"] = "Spell",
}
function ns.GameWord(key, en)
    local route = GAME[key]
    if route == "Zone" then return Ask("zone ", R.Zone, en) end
    if route == "Spell" then return Ask("spell ", R.Spell, en) end
    return nil
end

-- true once after a name was not ready: Wuber's kept word lists are read again at login.
function ns.NamesWaited()
    local was = waited
    waited = false
    return was
end

local state = ns.state

local function Label(_, place)
    if not state.on or state.deep > 0 then return false end
    local en = place
    if type(place) == "table" then en = place.name end
    if type(en) ~= "string" or en == "" or ns.Cyr(en) then return false end
    local uk = PlaceName(en, type(place) == "table" and place.mapID or nil)
    if state.held then                    -- the English now; ours for the release
        if uk then ns.ReadHeld(en, uk) end
        return false
    end
    if uk then return true, uk end
    ns.MissedWord(en)
    return true, en
end

local function ZoneName(orig, map)
    local en = orig(map)
    if type(en) ~= "string" or not ns.Wanted() then return true, en end
    local uk = PlaceName(en, map)
    if not uk then ns.MissedWord(en) end
    return true, uk or en
end

local drawn = 0                           -- inside a line made for the screen
local function ItemName(orig, id)
    local en = orig(id)
    if type(en) ~= "string" or ns.Cyr(en) or ns.T[en] then return true, en end
    items[en] = true
    if drawn == 0 or not ns.Wanted() then return true, en end
    return true, ns.NameOf(en) or en
end

local function closed(ok, ...)
    drawn = drawn - 1
    if not ok then error((...), 0) end
    return true, ...
end
local function Drawn(orig, ...)
    drawn = drawn + 1
    return closed(pcall(orig, ...))
end

-- The place search lower-cases А-Я but not Є І Ї Ґ, so our own labels are missed: ask again with those as capitals.
local UP = { ["є"] = "Є", ["і"] = "І", ["ї"] = "Ї", ["ґ"] = "Ґ" }
local function FromWords(orig, text, ...)
    if not ns.Wanted() or type(text) ~= "string" or not ns.Cyr(text) then return false end
    local big, n = (" " .. text):gsub("(%s)([\209\210][\128-\191])", function(space, letter)
        return UP[letter] and space .. UP[letter] or nil
    end)
    if n == 0 or big == " " .. text then return false end
    local p, list, line = orig(text, ...)
    if p or type(list) == "table" and list[1] then return true, p, list, line end
    return true, orig(big:sub(2), ...)
end

-- Room for 16 letters, not 16 bytes, for a place's shown name.
local function Clean(orig, text, max)
    if max ~= 16 or not ours[text] then return false end
    return true, orig(text, 32)
end

function ns.NamesIn()
    local W = ns.W
    ns.Field(W, "PlaceLabel", Label)
    ns.Field(W, "PlaceFromWords", FromWords, "many")
    ns.Field(W, "Clean", Clean)
    ns.Field(ns.Mod("Eats.Order"), "zoneName", ZoneName)
    if type(W.Eats) == "table" then
        ns.Field(W.Eats, "ItemName", ItemName)
        ns.Field(W.Eats, "RowsText", Drawn, "many")
        ns.Field(W.Eats, "OfferText", Drawn, "many")
    end
end

function ns.ForgetNames()
    known, items, ours, waited = {}, {}, {}, false
end
