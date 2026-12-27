-- UADD - Questie: where the Journey draws the game's own words (GameWords.lua knows them and how to swap one).
-- Each spot is a function Questie calls through its module table; nothing is looked for on the screen.

local _, ns = ...
local L = ns.Locale
local W = ns.GameWords
local S = {}
ns.GameSpots = S

local HEAD = { "OVERVIEW", "WORLD", "CHARACTER", "OTHER", "CLASS", "REPUTATION", "BUG_CATEGORY4" }

local function Head(a) a[1] = W.At(a[1], unpack(HEAD)) end

local function Zone(a)
    local zone = a[1]
    local show = type(zone) == "table" and zone.showTooltip
    if type(show) ~= "function" then return end
    zone.showTooltip = function(...)
        show(...)
        local ok, err = pcall(W.TipLine, function(text) return W.At(text, "QUEST_LOG") end)
        if not ok then W.Fault(err) end
    end
end

-- A list: its own first entries (the log's group, a faction's overview, "other" zones).
local function Node(node)
    if node.value == "log" then
        W.Put(node, "text", function(en) return W.At(en, "QUEST_LOG") end)
    elseif node.kind == "faction" then
        W.Put(node, "text", function(en) return W.At(en, "OVERVIEW") end)
    elseif node.value == 0 then
        W.Put(node, "text", function(en) return W.At(en, "OTHER") end)
    end
end

local function Nodes(a)
    for _, node in ipairs(type(a[2]) == "table" and a[2] or {}) do
        Node(node)
        for _, child in ipairs(type(node.children) == "table" and node.children or {}) do Node(child) end
    end
end

-- "Requires Level 12": one number in the game's own words.
local function Requires(text)
    local en, uk = W.Pair("ITEM_MIN_LEVEL")
    if not en or not W.Ours() then return text end
    local head, tail = en:match("^(.-)%%d(.*)$")
    if not head then return text end
    local a, b = text:find(head, 1, true)
    if not a or head == "" then return text end
    local n, rest = text:sub(b + 1):match("^(%d+)(.*)$")
    if not n or rest:sub(1, #tail) ~= tail then return text end
    return text:sub(1, a - 1) .. uk:gsub("%%d", n) .. rest:sub(#tail + 1)
end

local function Status(out)
    if type(out[1]) ~= "string" then return end
    out[1] = Requires(W.Inside(out[1], "QUEST_WATCH_QUEST_READY", "QUEST_TOOLTIP_ACTIVE"))
end

-- A category ("Dungeons"): Questie asks l10n for its name once, at the login. Asked again it follows the key; the
-- swap of shown labels cannot ("Dungeon" and "Dungeons" are one word of ours, lesson 23).
local function Group(id, name)
    local l10n = L.Questie_l10n()
    local J = W.Module("QuestieJourney")
    local en = l10n and type(l10n.continentLookup) == "table" and l10n.continentLookup[id]
    if J and id == J.questCategoryKeys.CLASS then return W.At(name, "CLASS") end
    if J and id == J.questCategoryKeys.RAIDS then en = "Raids" end
    return type(en) == "string" and name ~= "" and l10n(en) or name
end

function S.Install()
    W.Around("JourneyOverviewRows", "GetTiles", function(a)
        for _, tile in ipairs(a[1]) do W.Put(tile, "text", function(en) return W.At(en, unpack(HEAD)) end) end
    end)
    for _, fn in ipairs({ "GetBanner", "GetSection", "GetLabel" }) do W.Around("JourneyOverviewRows", fn, Head) end
    W.Around("JourneyOverviewRows", "GetZone", Zone)
    W.Around("JourneyDetails", "AddSection", function(a) a[2] = W.At(a[2], "REWARDS") end)
    W.Around("JourneyDetails", "GetFactText", function(a) a[1] = W.At(a[1], "COMBAT_XP_GAIN") end)
    W.Around("JourneyFactions", "GetRows", nil, function(out)
        for _, row in ipairs(out[1]) do row.text = W.At(row.text, "REPUTATION", "QUEST_LOG", "OTHER") end
    end)
    W.Around("JourneyPlaces", "GetGroupName", nil, function(out, a) out[1] = Group(a[1], out[1]) end)
    W.Around("JourneyPlaces", "GetGroups", nil, function(out)
        for _, group in ipairs(out[1]) do group.name = Group(group.id, group.name) end
    end)
    W.Around("JourneyQuestCategories", "GetStatus", nil, Status)
    W.Around("JourneyTree", "SetNodes", Nodes)
    W.Around("JourneyTabBar", "SetTabs", function(a)
        for _, tab in ipairs(a[2]) do
            W.Put(tab, "label", function(en)
                return W.At(en, "FACTION", "LFG_TYPE_DUNGEON", "BATTLEGROUND", "ZONE", "CLASS")
            end)
        end
    end)
    -- "The client translated it already", says Questie's list of its tabs; not into ours. Without that mark Questie
    -- asks l10n, each time it shows the title: our word, its English while held or off.
    W.Around("QuestieOptionsWindow", "CreateSideTab", function(a)
        local tab, en, uk = a[3], W.Pair("HISTORY")
        if type(tab) ~= "table" or not en or tab.title ~= en then return end
        L.AddZone(en, uk)                           -- here, not at the login: Questie empties our column after it
        tab.titleIsTranslated = nil
    end)
end
