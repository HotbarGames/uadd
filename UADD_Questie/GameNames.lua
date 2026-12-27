-- UADD - Questie: the game's names, quest goals and dates in the Journey, which Questie takes from the client.
--
--   * A faction ("+100 Undercity", a faction's page and tile): a name of the game, asked only through the core routes
--     (ClassicUA first, then UALL Forever; lessons 9, 20). No source: it stays English, and so does its whole line.
--   * A quest's goal text (its page and its tooltip): ClassicUA has it by the quest's id (UADD.UALL.QuestGoal). With UALL
--     Forever alone it stays English: UALL Forever gives no other addon its quest texts.
--   * A standing ("Friendly"): the glossary's word, in the player's own gender, as the game's GetText does.
--   * A date Questie builds from the game's CALENDAR_* names: the core's U.DateUk, whole or not at all.
-- Key held, module off: W.Ours() says no and Questie's English goes through; its Refresh draws the rows again.

local _, ns = ...
local U = UADD
local L, O, W = ns.Locale, ns.Original, ns.GameWords
local N = {}
ns.GameNames = N

-- ── Factions ──────────────────────────────────────────────────────────────────────────────────

local factions = {}                                 -- factions[English] = ours; false: no source has it

local function Whole(en, ua)
    if not W.Cyr(ua) or ua == en or #ua > 200 or ua:find("[%a|\n%%]") then return nil end
    return ua
end

function N.Faction(en)
    if type(en) ~= "string" or en == "" or not W.Ours() or W.Cyr(en) then return nil end
    local known = factions[en]
    if known ~= nil then return known or nil end
    if en:find("[%[%(|%c]") then return nil end     -- lesson 25: never asked
    local l10n = L.Questie_l10n()
    local entry = l10n and type(l10n.translations) == "table" and rawget(l10n.translations, en)
    local ua, waitZone, waitText = Whole(en, type(entry) == "table" and rawget(entry, L.LOCALE)), nil, nil
    if not ua then ua, waitZone = ns.UALL.Zone(en); ua = Whole(en, ua) end
    if not ua then ua, waitText = ns.UALL.Text(en); ua = Whole(en, ua) end
    if ua then
        W.Keep(en, ua)
    elseif waitZone or waitText then
        return nil                                  -- not now: asked again by the next Refresh
    end
    factions[en] = ua or false
    return ua
end

local function Name(en) return N.Faction(en) or en end

-- "+100 Undercity / -50 Booty Bay": every name ours, or the whole text English.
function N.Rewards(text)
    if type(text) ~= "string" or text == "" or not W.Ours() then return text end
    local out = {}
    for part in (text .. " / "):gmatch("(.-) / ") do
        local n, en = part:match("^([+%-]?[%d%.]+) (.+)$")
        local ua = en and N.Faction(en)
        if not ua then return text end
        out[#out + 1] = n .. " " .. ua
    end
    return table.concat(out, " / ")
end

-- ── Standings ─────────────────────────────────────────────────────────────────────────────────

local STANDING = { "rep.hated", "rep.hostile", "rep.unfriendly", "rep.neutral", "rep.friendly", "rep.honored",
    "rep.revered", "rep.exalted" }
local HERS = { "Ненависна", "Ворожа", "Недружня", "Нейтральна", "Дружня", "Почесна", "Шанована", "Возвеличена" }

local back = {}                                     -- our standing -> its English

local function Standing(id, en)
    local e = STANDING[id] and U.Glossary.entries[STANDING[id]]
    if type(e) ~= "table" or type(en) ~= "string" then return nil end
    for _, x in ipairs(type(e.en) == "table" and e.en or { e.en }) do
        if x == en then
            local uk = UnitSex("player") == 3 and HERS[id] or U.Glossary.Text(STANDING[id])
            W.Keep(en, uk)
            back[uk] = en
            return uk
        end
    end
end

local function At(out)
    local standing = out[1]
    if type(standing) == "table" and W.Ours() then standing.name = Standing(standing.id, standing.name) or standing.name end
end

-- What Questie's l10n puts before and after the one slot of `en`.
local function Around(en) return L.Questie_l10n()(en, "\1"):match("^(.-)\1(.*)$") end

-- "Undercity: Friendly + 200", "Undercity: below Friendly": whole in Ukrainian, or whole in English when no source names
-- the faction or the glossary does not know the standing.
local function Fact(a)
    local label, value = a[1], a[2]
    if not W.Ours() or type(label) ~= "string" or W.Cyr(label) then return end
    local ua = N.Faction(label)
    if type(value) ~= "string" then a[1] = ua or label return end
    local head, tail = Around("below %s")
    local below = head and value:sub(1, #head) == head and value:sub(#value - #tail + 1) == tail
    if below then value = value:sub(#head + 1, #value - #tail) end
    local name, more = value:match("^(.-)( %+ .*)$")
    name, more = name or value, more or ""
    if ua and (back[name] or not name:find("%a")) and (not below or W.Cyr(head)) then
        a[1] = ua
    else
        a[2] = (below and "below " or "") .. (back[name] or name) .. more
    end
end

-- "With all quests you can do now: Friendly  500 / 6,000": a standing the glossary does not know keeps it English.
local REACH = "With all quests you can do now: %s"
local function Reach(out)
    local head = W.Ours() and Around(REACH)
    if not head or not W.Cyr(head) then return end
    for _, row in ipairs(out[1]) do
        local text = row.type == "text" and row.text
        if type(text) == "string" and text:sub(1, #head) == head then
            local rest = text:sub(#head + 1)
            if rest:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):find("%a") then row.text = REACH:sub(1, -3) .. rest end
        end
    end
end

-- ── The goal of a quest ───────────────────────────────────────────────────────────────────────

local function English(quest)
    local utils = W.Module("QuestieJourneyUtils")
    if type(quest) ~= "table" or not quest.Description or not utils then return nil end
    return strtrim(utils.CreateObjectiveText(quest.Description))
end

local reading = false                               -- a quest's page is being built

local function Goal(out, a)
    local quest = a[1]
    if type(quest) ~= "table" or type(out[1]) ~= "table" or not W.Ours() then return end
    local en = English(quest)
    local ua = en and ns.UALL.QuestGoal(quest.Id, en)
    if not ua then return end
    for _, row in ipairs(out[1]) do
        if row.type == "text" and row.text == en then row.text = ua return end
    end
end

-- Questie's tooltip wraps the text it reads from the quest: it reads ours, for this one call.
local function WrapTooltip()
    local J, DB = W.Module("JourneyLinks"), W.Module("QuestieDB")
    local original = J and J.FillTooltip
    if type(original) ~= "function" or N.tooltip then return end
    N.tooltip = true
    local function Quest(id)
        if not W.Ours() then return nil end
        local quest = DB.GetQuest(id)
        local en = English(quest)
        local ua = en and ns.UALL.QuestGoal(id, en)
        return ua and quest, ua
    end
    local function Level(text)
        local en, uk = W.Pair("TOOLTIP_UNIT_LEVEL")
        local head = en and en:match("^(.-)%%s$")
        if not head or head == "" or text:sub(1, #head) ~= head or not text:find("^%d", #head + 1) then return text end
        return uk:match("^(.-)%%s$") .. text:sub(#head + 1)
    end
    J.FillTooltip = function(kind, id, ...)
        local ok, quest, ua = true, nil, nil
        if kind == "quest" then ok, quest, ua = pcall(Quest, id) end
        if not ok then W.Fault(quest); quest = nil end
        if not quest then
            original(kind, id, ...)
        else
            local own = quest.Description
            quest.Description = { ua }
            local done, err = pcall(original, kind, id, ...)
            quest.Description = own
            if not done then error(err, 0) end
        end
        if kind == "npc" then
            local fine, err = pcall(W.TipLine, Level)
            if not fine then W.Fault(err) end
        end
    end
end

-- ── Dates ─────────────────────────────────────────────────────────────────────────────────────

-- "Monday, December 25", "December 2023", "Dec 25"
local function Date(en)
    local uk = type(en) == "string" and en:find("%a") and U.DateUk(en)
    if not W.Cyr(uk) then return en end
    uk = ns.UALL.cua.Cap(en, uk)                    -- a month at the start of a line
    W.Keep(en, uk)
    return uk
end

-- "Monday, December 25, 2023 at 14:03" -> "Понеділок, 25 грудня 2023, 14:03". Questie cuts the time off for its line
-- "... since <date>": there ours is the date alone, without the weekday, as "з" wants it ("з 25 грудня 2023").
local since = false
local function Stamp(out)
    local en = out[1]
    local short = since and O.Listing()
    since = false
    if type(en) ~= "string" or not W.Ours() then return end
    local day, clock = en:match("^(.-) at (%d%d?:%d%d)$")
    if not day then return end
    local uk = U.DateUk(short and day:gsub("^%a+, ", "") or day)
    if W.Cyr(uk) then out[1] = short and uk or uk .. ", " .. clock end
end

-- The History list: months and their days are Questie's; the entries under a day are the player's journey.
local function History(a)
    if O.Listing() then since = true end
    for _, month in ipairs(type(a[2]) == "table" and a[2] or {}) do
        if type(month.value) == "string" and month.value:find("^%d%d%d%d%-%d%d$") then
            W.Put(month, "text", Date)
            for _, day in ipairs(month.children or {}) do W.Put(day, "text", Date) end
        end
    end
end

-- ─────────────────────────────────────────────────────────────────────────────────────────────

local function Before(x, y) return x.name < y.name end

function N.Install()
    W.Around("JourneyPlaces", "GetFactions", nil, function(out)
        if not W.Ours() then return end
        for _, faction in ipairs(out[1]) do faction.name = Name(faction.name) end
        table.sort(out[1], Before)
    end)
    W.Around("JourneyPlaces", "GetFactionName", nil, function(out) out[1] = Name(out[1]) end)
    W.Around("QuestieReputation", "GetReputationRewardString", nil, function(out)
        if reading then out[1] = N.Rewards(out[1]) end          -- not the map's tooltip: its rows are UALL Forever's too
    end)
    W.Around("JourneyFactions", "GetStandingAt", nil, At)
    W.Around("JourneyFactions", "GetRows", nil, Reach)
    W.Around("JourneyDetails", "GetFactText", Fact)
    W.Around("JourneyQuestCategories", "GetShortDate", nil, function(out)
        if W.Ours() then out[1] = Date(out[1]) end
    end)
    W.Around("JourneyQuestDetails", "GetRows", function() reading = true end, function(out, a)
        reading = false
        Goal(out, a)
    end)
    W.Around("QuestieLib", "FormatDate", nil, Stamp)
    W.Around("JourneyTree", "SetNodes", History)
    WrapTooltip()
end
