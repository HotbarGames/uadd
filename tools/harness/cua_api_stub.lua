-- A stand-in for ClassicUA's public API (ClassicUA_API: local/addons-pinned/ClassicUA/scripts/api.lua) for small
-- worlds and the chaos test (tools/test_classicua.py, tools/harness/chaos_cua_api.py). Made-up names only.
--
--   CUA_STUB.Make(version)  a table shaped like the real one (version 1 if nil; any value may be given: "1", a secret)
--   CUA_STUB.odd            what every function answers instead of its word; nil: the word. One of ODD below.
--   CUA_STUB.calls          calls made to its functions; CUA_STUB.throws: calls that threw
--
-- Like the real one it checks ClassicUA_Options on each call (disable_all_translation, translate_<kind>), keeps no
-- answer, and gives nil for an unknown name. Unlike the real one it can throw and answer odd values on purpose.

CUA_STUB = { calls = 0, throws = 0, odd = nil }
local S = CUA_STUB

S.WORDS = {
    zone = { ["Wobbly Gizmo Vale"] = "Хиткий Ґизмо-дол", ["Rusty Cog Hills"] = "Іржаві Зубчасті пагорби" },
    npc = { [101] = "Ґизмо Бурчун" },
    item = { [201] = "Хиткий ґаджет", [202] = "Скрипучий важіль (Ранг 2)" },
    spell = { [301] = "Іржавий вогник" },
    quest = { [401] = "Пошук ґаджета" },
}
S.LINES = { ["Wobbly Grunter"] = "Хиткий бурчун", ["Zorbel Medic"] = "Зорбельський лікар" }   -- by the NPC's English
S.OPTION = { zone = "translate_zone", npc = "translate_npc", item = "translate_item", spell = "translate_spell",
             quest = "translate_quest" }

local function Secret()
    local H = rawget(_G, "HARNESS")
    if H and H.SecretValue then return H.SecretValue() end
    return rawget(_G, "SECRET")          -- a small world sets its own
end
S.Secret = Secret

S.ODD = {
    number = function() return 42 end,
    table = function() return { "Хиткий ґаджет" } end,
    empty = function() return "" end,
    latin = function() return "Wobbly Gizmo" end,
    template = function() return "{1} ґаджет" end,
    hash = function() return "ґаджет#gadget" end,
    pipe = function() return "|cffff0000ґаджет|r" end,
    long = function() return ("ґ"):rep(250) end,       -- 500 bytes
    secret = function() return Secret() end,
    two = function() return "Хиткий ґаджет", "Wobbly" end,
    throw = function() S.throws = S.throws + 1 error("stub API broke") end,
}

local function Off(kind)
    local o = rawget(_G, "ClassicUA_Options")
    return type(o) == "table" and (o.disable_all_translation or o[S.OPTION[kind]] == false)
end

local function Answer(kind, key)
    S.calls = S.calls + 1
    if S.odd then return S.ODD[S.odd]() end
    if Off(kind) then return nil end
    return S.WORDS[kind][key]
end

function S.Make(version)
    if version == nil then version = 1 end
    return {
        version = version,
        GetZoneName = function(en) return Answer("zone", en) end,
        GetNpcName = function(id, unit, en) return Answer("npc", id) end,
        GetItemName = function(id, en) return Answer("item", id) end,
        GetSpellName = function(id, en) return Answer("spell", id) end,
        GetQuestTitle = function(id) return Answer("quest", id) end,
        GetQuestObjective = function(id, en) return Answer("quest", id), false end,
        -- Any whole positive id, as the real one (an unknown quest: the name by its English): "<name>: 0/4 вбито".
        GetQuestObjectiveLine = function(id, en)
            local n, name = tostring(en):match("^(%d+/%d+) (.-) slain$")
            local ua = Answer("quest", id)
            if S.odd then return ua end
            if Off("quest") or type(id) ~= "number" or id < 1 then return nil end
            return name and S.LINES[name] and (S.LINES[name] .. ": " .. n .. " вбито") or nil
        end,
    }
end
