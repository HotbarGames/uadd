-- How Names.lua asks UALL for each kind of name (only through UADD.UALL routes: lessons 20, 25).
-- N.ASK holds one asker per kind (Names.lua's Task calls it through the shared runner); N.WingForm
-- writes a wing UALL spells its own way as the journal does.

local _, ns = ...
local U = UADD
local C = U.Collector
local N = ns.Names

-- "Лютопащ (Схід)" and "Багряний Монастир — Збройова" written the journal's way: "Лютопащ: Схід".
function N.WingForm(uk)
    if type(uk) ~= "string" then return uk end
    local base, wing = uk:match("^(.-) %((.+)%)$")
    if not base then base, wing = uk:match("^(.-) \226\128[\147\148] (.+)$") end   -- en or em dash
    if not base then base, wing = uk:match("^(.-) %- (.+)$") end
    return base and (base .. ": " .. wing) or uk
end

-- A dungeon or wing: the zone route first, then UALLF's UI words (where it keeps "Hall of Thanes"
-- and the Blackrock Spire halves), then, for a wing, the spellings UALLF uses for it there:
-- "Dire Maul (East)", "Scarlet Monastery - Armory".
-- Each fallback goes through its own route: UALL.Zone through "zones", UALL.Text through the
-- bag-title route, gated like "Quest" (interface.storage, Routes.lua). A route switched off says
-- "not now" for ever, so its "not now" counts as a miss here, or the whole kind would wait
-- GIVE_UP seconds and never be saved.
local function AskZone(e)
    local waited = false
    local function Try(fn, route, en)
        local uk, wait = fn(en)
        if wait and not C.RouteOff(route) then waited = true end
        if uk and uk ~= en then return uk end
        return nil
    end
    local uk = Try(U.UALL.Zone, "zones", e.en) or Try(U.UALL.Text, "Quest", e.en)
    if uk then return uk end
    local base, wing = N.Split(e.en)
    if wing then
        uk = Try(U.UALL.Text, "Quest", base .. " (" .. wing .. ")") or Try(U.UALL.Text, "Quest", base .. " - " .. wing)
        if uk then return N.WingForm(uk) end
    end
    return nil, waited
end

-- A quest by the journal's title, then by the game's own title for the ID, then with "..." written
-- ". . ." as the game writes it in some titles ("Oh Brother. . .").
local function AskQuest(e)
    local uk, wait = U.UALL.Quest(e.id, e.en)
    if uk or wait then return uk, wait end
    local tries = {}
    local ok, client = pcall(function()
        return C_QuestLog and C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(e.id)
    end)
    client = ok and UADD.Plain(client)
    if client and client ~= "" and client ~= e.en then tries[#tries + 1] = client end
    if type(e.en) == "string" and e.en:find("%.%.%.") then tries[#tries + 1] = (e.en:gsub("%.%.%.", ". . .")) end
    for _, en in ipairs(tries) do
        uk, wait = U.UALL.Quest(e.id, en)
        if uk or wait then return uk, wait end
    end
    return nil
end

N.ASK = {
    zones = AskZone,
    Npc = function(e) return U.UALL.Npc(e.en) end,
    Quest = AskQuest,
    Item = function(e) return U.UALL.Item(e.en) end,
}
