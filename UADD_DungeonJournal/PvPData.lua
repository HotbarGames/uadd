-- The journal's PvP data (journal 2.1.7, read only) for the names its pages take from the game (lesson 1 again,
-- docs/LESSONS6.md): the factions, the rank titles, the quartermasters (NPCs) and their places. They go to the
-- collector (D.Names through PvP.lua's P.Names, D.Npcs through P.Npcs), so the faction line, the rank title and
-- the quartermaster line (FDJ.LocalizeFreeText) come out whole. We write none of them (lesson 9).

local _, ns = ...
local D = {}
ns.PvPData = D

local function FDJ() return rawget(_G, "ForeverDungeonJournal_NS") end
function D.GameText(name)
    local v = UADD.Plain(rawget(_G, name))
    return type(v) == "string" and v ~= "" and v or nil
end
local GameText = D.GameText
function D.Cyr(t) return type(t) == "string" and t:find("[\208-\210]") ~= nil end

-- Each battleground side's table, each quartermaster or honor vendor.
local SIDES = { "Alliance", "Horde" }
local function Sides()
    local fdj, out = FDJ(), {}
    for _, bg in pairs(fdj and type(fdj.PVP_REWARDS) == "table" and fdj.PVP_REWARDS or {}) do
        for _, side in ipairs(SIDES) do
            local s = type(bg) == "table" and bg[side]
            if type(s) == "table" then out[#out + 1] = s end
        end
    end
    return out
end
local function Vendors()
    local fdj, out = FDJ(), {}
    local function Add(v) if type(v) == "table" then out[#out + 1] = v end end
    for _, s in ipairs(Sides()) do Add(s.vendor) end
    local h = fdj and type(fdj.PVP_HONOR) == "table" and fdj.PVP_HONOR
    if h then
        for _, side in ipairs(SIDES) do Add(type(h.vendors) == "table" and h.vendors[side]) end
        Add(h.fieldOfHonor)
    end
    return out
end

-- The factions' English names: the battleground sides' and the quest pages' (FDJ.PVP_QUEST_FACTIONS).
function D.Factions()
    local fdj, out = FDJ(), {}
    for _, s in ipairs(Sides()) do
        if type(s.factionName) == "string" and s.factionName ~= "" then out[#out + 1] = s.factionName end
    end
    for _, en in pairs(fdj and type(fdj.PVP_QUEST_FACTIONS) == "table" and fdj.PVP_QUEST_FACTIONS or {}) do
        if type(en) == "string" and en ~= "" then out[#out + 1] = en end
    end
    return out
end

-- A vendor's places: its label's parts ("<NPC> — <place>, <place>", split as FDJ.LocalizeFreeText splits it)
-- but the NPC.
local DASH = " \226\128\148 "
local function Places(v, out)
    local rest = type(v.label) == "string" and v.label or ""
    while rest ~= "" do
        local i = rest:find(DASH, 1, true)
        for part in (i and rest:sub(1, i - 1) or rest):gmatch("[^,]+") do
            part = part:gsub("^%s+", ""):gsub("%s+$", "")
            if part ~= "" and part ~= v.targetName then out[#out + 1] = part end
        end
        rest = i and rest:sub(i + #DASH) or ""
    end
end

-- The game's PvP rank titles in English, as the journal reads them (GetText "PVP_RANK_<n>_<side>" by sex).
local MAX_RANK = 14
local function RankBase()
    local enum = rawget(_G, "Enum")
    return type(enum) == "table" and type(enum.PvPRanks) == "table" and tonumber(enum.PvPRanks.Rank_1) or nil
end
function D.RankTitle(level, alliance, sex)
    local base = RankBase()
    if not base or type(GetText) ~= "function" then return nil end
    local key = "PVP_RANK_" .. tostring(base + level - 1) .. "_" .. (alliance and 1 or 0)
    local ok, text = pcall(GetText, key, sex)
    text = ok and UADD.Plain(text)
    return type(text) == "string" and text ~= "" and text ~= key and text or nil
end
local function RankTitles(out)
    out[#out + 1] = GameText("PVP_RANK_0_NAME")
    for level = 1, MAX_RANK do
        for _, alliance in ipairs({ true, false }) do
            for _, sex in ipairs({ 2, 3 }) do
                local t = D.RankTitle(level, alliance, sex)
                if t and not D.Cyr(t) then out[#out + 1] = t end
            end
        end
    end
end

-- More English names to ask for (PvP.lua's P.Names): factions, the vendors' places, the rank titles.
function D.Names(out)
    for _, en in ipairs(D.Factions()) do out[#out + 1] = en end
    for _, v in ipairs(Vendors()) do Places(v, out) end
    RankTitles(out)
end

-- The reward items its rows show by name (lesson 56, docs/LESSONS6.md): each standing's entries ({ name, quality,
-- id, ... }) and the journal's id-to-name table its rows read first (FDJ.PVP_ITEM_NAMES), by id so the collector's
-- mark is the same each login. Names.lua's N.Sources asks them as items; the rows' hook (Screen.lua) reads them.
function D.Items()
    local fdj, out, ids = FDJ(), {}, {}
    local names = fdj and type(fdj.PVP_ITEM_NAMES) == "table" and fdj.PVP_ITEM_NAMES or {}
    for id, en in pairs(names) do
        if type(id) == "number" and type(en) == "string" and en ~= "" then ids[#ids + 1] = id end
    end
    table.sort(ids)
    for _, id in ipairs(ids) do out[#out + 1] = { en = names[id], id = id } end
    local function Entries(list)
        for _, e in ipairs(type(list) == "table" and list or {}) do
            if type(e) == "table" and type(e[1]) == "string" and e[1] ~= "" then
                out[#out + 1] = { en = e[1], id = tonumber(e[3]) }
            end
        end
    end
    for _, s in ipairs(Sides()) do
        for standing = 1, 8 do Entries(s[standing]) end
        Entries(s.questRewards)
        Entries(s.mounts)
        Entries(s.supplies)
    end
    return out
end

-- The quartermasters and honor vendors (Names.lua's N.Sources asks them as NPCs).
function D.Npcs()
    local out = {}
    for _, v in ipairs(Vendors()) do
        if type(v.targetName) == "string" and v.targetName ~= "" then out[#out + 1] = v.targetName end
    end
    return out
end
