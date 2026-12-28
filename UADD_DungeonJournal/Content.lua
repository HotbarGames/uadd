-- The two tables the journal reads for a language, made for "ukUA":
--   FDJ.Locales.ukUA         its own UI words (ui/strings.lua; a missing key falls back to English
--                            in FDJ.L itself);
--   FDJ.ContentLocales.ukUA  names: dungeons (and where they are), bosses (and our word for the
--                            "Trash Drops" row), quest titles, the loot type words, and quest NPCs
--                            as whole "places" parts (FDJ.LocalizeFreeText).
-- Both are put in by Language.lua when the module is on and taken out again when it is off.
--
-- The names are read when the journal draws, so a name that arrives later shows on the next draw.
-- Each read also asks Screen.lua to look over the window on the next frame (fonts, item rows).
--
-- Long texts (quest objectives, notes, warnings, step descriptions) come from Prose.lua: quest
-- fields, and whole English texts in "places" (FDJ.LocalizeFreeText). No "replacements".

local _, ns = ...
local K = {}
ns.Content = K

-- While Search.lua searches in Ukrainian, names are handed out in lower case (FDJ lowers only
-- A-Z) and K.proper maps them back for the rows that show them.
K.folding = false
K.proper = {}

-- Lower case for Ukrainian and Russian Cyrillic (А-Я, Ѐ-Џ: І Ї Є, and Ґ) and for A-Z.
function K.Fold(s)
    if type(s) ~= "string" then return s end
    s = s:gsub("\208([\144-\159])", function(c) return "\208" .. string.char(c:byte() + 32) end)
    s = s:gsub("\208([\160-\175])", function(c) return "\209" .. string.char(c:byte() - 32) end)
    s = s:gsub("\208([\128-\143])", function(c) return "\209" .. string.char(c:byte() + 16) end)
    s = s:gsub("\210\144", "\210\145")
    return s:lower()
end

local function Show(uk)
    if not K.folding then return uk end
    local f = K.Fold(uk)
    K.proper[f] = uk
    return f
end
K.Show = Show   -- PvP.lua's battleground names, which the search list asks for too

-- A name was read, so the journal draws: a look at its windows soon (Screen.lua), and the note
-- hook once the note exists. Both are skipped while a look is already on its way.
local function Touch()
    local S = ns.Screen
    if S and S.Pending() then return end
    if S then S.Schedule() end
    if ns.Prose then ns.Prose.HookNotes() end
end

local function Proxy(get)
    return setmetatable({}, { __index = function(_, key)
        Touch()
        return get(key)
    end })
end

-- The type line under a loot item, word by word ("Two-Hand, Axe"): the glossary's gear.* and item.*
-- entries, and prof.* for the recipes' professions. "Ring" -> "Каблучка". Plus game.mount (journal 2.1.3
-- types a mount's loot "Mount"; the owner's word «Маунт»), and game.pet for a pet's loot "Pet" («Вихованець»).
-- Journal 3.0.10's raid loot (Systems/Raids.lua): game.spell for a tome's type, item.tier_set for a tier piece.
-- Journal 3.0.14's raid loot: game.toy for a toy's type.
local SLOT_IDS = { ["game.mount"] = true, ["game.pet"] = true, ["game.spell"] = true, ["game.toy"] = true }
local function SlotParts()
    local t = {}
    local G = UADD.Glossary
    for id, e in pairs(G and G.entries or {}) do
        if id:find("^gear%.") or id:find("^item%.") or id:find("^prof%.") or SLOT_IDS[id] then
            for _, en in ipairs(e.en or {}) do t[en] = e.uk end
        end
    end
    return t
end

-- The search list's second line, FDJ.DB[key].location: each comma part is a place name from UALL,
-- or one of the journal's own phrases with a place name in it. A line with a part whose name UALL
-- lacks stays English, whole (docs/LESSONS.md lesson 6). K.PlaceNames: the names to ask UALL for.
-- The phrases are the journal's own words, so they are keyed by the hash of the English (UADD.Hash).
local PHRASES = {
    ["730591e7"] = "Під містом {zone:Ironforge}",
    ["0def0f81"] = "Зруйноване місто {zone:Lordaeron}",
}
local phraseOf = {}       -- English part -> its phrase, or false (each part is hashed once)
local function Phrase(part)
    if phraseOf[part] == nil then phraseOf[part] = PHRASES[UADD.Hash(part) or ""] or false end
    return phraseOf[part] or nil
end

local function Locations()
    local F = rawget(_G, "ForeverDungeonJournal_NS")
    return F and type(F.DB) == "table" and F.DB or {}
end

-- A text's comma parts, trimmed (also Names.lua's quest giver lines).
local function Parts(text)
    local out = {}
    for part in (type(text) == "string" and text or ""):gmatch("[^,]+") do
        part = part:gsub("^%s+", ""):gsub("%s+$", "")
        if part ~= "" then out[#out + 1] = part end
    end
    return out
end
K.Parts = Parts

function K.PlaceNames()
    local out = {}
    for _, d in pairs(Locations()) do
        for _, part in ipairs(Parts(type(d) == "table" and d.location)) do
            local phrase = Phrase(part)
            out[#out + 1] = phrase and phrase:match("{zone:([^{}]+)}") or part
        end
    end
    for _, en in ipairs(ns.PvP and ns.PvP.Names() or {}) do out[#out + 1] = en end   -- PvP.lua's game names
    for _, en in ipairs(ns.Districts and ns.Districts.Names() or {}) do out[#out + 1] = en end   -- the arrow's districts
    return out
end

function K.Location(key)
    local d, N = Locations()[key], ns.Names
    local parts = Parts(type(d) == "table" and d.location)
    local changed = false
    for i, en in ipairs(parts) do
        local phrase = Phrase(en)
        local uk = N.Dungeon(phrase and phrase:match("{zone:([^{}]+)}") or en)
        if uk then
            parts[i] = phrase and ns.Prose.Fill(phrase) or uk
            changed = true
        elseif en:find("%a") then
            return nil
        end
    end
    return changed and table.concat(parts, ", ") or nil
end

function K.Build()
    local N = ns.Names
    local prose, places = ns.Prose.Build()
    -- Zones and towns too: a quest's giver line is "Name, Town, Zone", each part a whole name
    -- (FDJ.LocalizeFreeText); a line with a part UALL has no name for stays whole English (Whole.lua).
    for en, uk in pairs(N.Zones()) do if places[en] == nil then places[en] = uk end end
    for en, uk in pairs(N.Npcs()) do places[en] = uk end
    local trash = UADD.Glossary.Text("game.trash_loot")
    return {
        dungeons = Proxy(function(key)
            local uk, where = N.Dungeon(key), K.Location(key)
            if not uk and not where then return nil end
            return { name = uk and Show(uk) or nil, location = where }
        end),
        bosses = Proxy(function(en)
            local uk = en == "Trash Drops" and trash or N.Boss(en)
            return uk and Show(uk) or nil
        end),
        quests = Proxy(function(id)
            local uk, p = N.Quest(id), prose[id]
            if not uk then return p end
            local e = { name = Show(uk) }
            for field, text in pairs(p or e) do e[field] = text end
            e.name = Show(uk)
            return e
        end),
        slotParts = SlotParts(),
        places = places,
    }
end

-- The UI words: FDJ.L reads active[key], so every read goes through here. A key that is only a game name
-- (PvP.lua's GAME) gets the name from UADD.UALL or nothing (FDJ.L shows its English), never a word of ours.
function K.Strings()
    local S = ns.uiStrings or {}
    return Proxy(function(key)
        local game = ns.PvP and ns.PvP.Game(key)
        if game ~= nil then return game or nil end
        if ns.chatKeys[key] and UADD.ChatBad() then return nil end   -- printed: English (UADD/ChatTable.lua)
        return S[key]
    end)
end
