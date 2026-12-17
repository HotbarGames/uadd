-- UADD - Syndicator: the keys of the pieces our readers look for (Replies.lua, Menu.lua, Words.lua's chip), by the
-- name Syndicator gives each in its locale table (L.<NAME>). A key is the hash of what its table holds now, read only
-- (its table is frozen and its search reads it: never written), so an update of its English moves the key too. Until
-- its table is there: the hashes of today's English (tools/syn_rules.py names them).

local _, ns = ...
local U = UADD

local N = {}
ns.Names = N

local NAMES = {
    WARBAND = "1754f9c4", SEARCHED_EVERYWHERE_COLON = "3e3ecd44", NO_RESULTS_FOUND = "2ca3ca50", AUCTION_LOWER = "46bd1758",
    -- where an item is, in a /syns result line
    BAGS_LOWER = "7c947702", BANK_LOWER = "7c9477e1", MAIL_LOWER = "7c9a7f68", EQUIPPED_LOWER = "c4b80ac2",
    VOID_LOWER = "7c9faa57", AUCTIONS_LOWER = "1e6002cb", GUILD_LOWER = "0f88d15a", WARBAND_LOWER = "b69c91e4",
    -- its search builder's menu rows (Menu.lua)
    ANY_UPPER = "0b87d1cd", ALL_UPPER = "0b87d17e", NOT_UPPER = "0b880936", CUSTOM_SEARCH = "1c63f7d6",
    ITEM_LEVEL = "741a214c", ITEM_LEVEL_LESS = "066af44f", ITEM_LEVEL_MORE = "0a24a70d", ITEM_LEVEL_RANGE = "5bb1f20b",
    ITEM_LEVEL_EQUALS = "34896e49", AUCTION_VALUE = "f9497475", INSERT = "ba2eee7a", WRAP_WITH = "f050a8fb",
    UNWRAP = "d62f3ca2", COPY = "7c83b400", CUT = "0b87df71", PASTE = "0dddd1c2", NO_MATCHING_KEYWORDS = "6988b8e5",
    GROUP_ARMOR_TYPE = "20ae4fc8", GROUP_HOUSING = "b5936142", GROUP_BATTLE_PET = "f967e50c", GROUP_EXPANSION = "ae49273a",
    GROUP_ITEM_DETAIL = "9a0ec7e7", GROUP_ITEM_TYPE = "96dcb016", GROUP_GLYPH = "0d411669", GROUP_QUALITY = "76f0b7ee",
    GROUP_SLOT = "d80c435f", GROUP_SOCKET = "d18bef0e", GROUP_STAT = "7c8c8d61", GROUP_TRADE_GOODS = "960a76d1",
    GROUP_WEAPON_TYPE = "b9959531", GROUP_RECIPE = "ce81ca3d", GROUP_CONSUMABLE = "f7f07e2e",
    GROUP_BINDING_TYPE = "d4caa542", GROUP_PROFESSION_TOOL = "fa0217eb", GROUP_DAMAGE_TYPE = "e4b35c06",
}
local keys, sets = nil, {}

function N.Key(s) return "Code." .. U.Hash(s) end

-- name -> key: from its locale table once it is there (kept), else today's hashes (not kept).
local function Keys()
    if keys then return keys end
    local okL, L = pcall(function()
        local host = rawget(_G, "Syndicator")
        return type(host) == "table" and host.Locales or nil
    end)
    local out, got = {}, false
    for name, h in pairs(NAMES) do
        local v
        if okL and type(L) == "table" then
            local ok, x = pcall(function() return L[name] end)
            if ok and type(x) == "string" and x ~= "" then v = x end
        end
        if v then out[name], got = N.Key(v), true else out[name] = "Code." .. h end
    end
    if got then keys, sets = out, {} end
    return out
end

function N.Name(name) return Keys()[name] end

-- A set of keys for a list of names (kept per list once its table is there).
function N.Set(list)
    local k = Keys()
    local s = sets[list]
    if s then return s end
    s = {}
    for _, name in ipairs(list) do if k[name] then s[k[name]] = true end end
    if keys then sets[list] = s end
    return s
end

-- The texts themselves for a list of names, as its locale table holds them now (a set: text -> true; only those with
-- Ukrainian of ours), kept once that table is there; nil before. Its English is read at run time, never written in a
-- file of ours. N.Gen(): a new number each time a set is made (the tooltip memo's Index).
local texts, gen = {}, 0
function N.Texts(list)
    local t = texts[list]
    if t then return t end
    local okL, L = pcall(function()
        local host = rawget(_G, "Syndicator")
        return type(host) == "table" and host.Locales or nil
    end)
    if not okL or type(L) ~= "table" then return nil end
    t = {}
    for _, name in ipairs(list) do
        local ok, x = pcall(function() return L[name] end)
        if ok and type(x) == "string" and x ~= "" and ns.SYN[N.Key(x)] ~= nil then t[x] = true end
    end
    texts[list], gen = t, gen + 1
    return t
end
function N.Gen() return gen end
