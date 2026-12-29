-- UADD - Leatrix Plus: the names of the equipment slots its durability tooltip and its durability line show. They are the
-- game's own words (INVTYPE_*), so ours come from the glossary, by the global that holds the English now (lesson 55).
-- Only slots whose items have durability: Leatrix Plus never shows the others.
--   * tooltip: a line of its own that is one slot name (left), the percent or its word for broken (right);
--   * chat: after the overall sentence, up to three worn slots in a colour: "|cAARRGGBB<slot>: <n>%, <slot>: <word>.|r"
--     (Tail). Every slot and word ours, or nil: the whole line stays English (lesson 6).

local _, ns = ...
local U = UADD
local find, sub, byte = string.find, string.sub, string.byte

local S = {}
ns.Slots = S

local WORDS = {
    INVTYPE_HEAD = "gear.head", INVTYPE_SHOULDER = "gear.shoulder", INVTYPE_CHEST = "gear.chest",
    INVTYPE_WRIST = "gear.wrist", INVTYPE_HAND = "gear.hands", INVTYPE_WAIST = "gear.waist",
    INVTYPE_LEGS = "gear.legs", INVTYPE_FEET = "gear.feet", INVTYPE_WEAPONMAINHAND = "gear.main_hand",
    INVTYPE_WEAPONOFFHAND = "gear.off_hand", INVTYPE_RANGED = "gear.ranged",
}
local MAXSLOTS = 3
local names                                       -- English -> ours, made at the first ask

local function Names()
    names = {}
    for global, id in pairs(WORDS) do
        local en = U.Plain(rawget(_G, global))
        local uk = U.Glossary and U.Glossary.Text and U.Glossary.Text(id)
        if en and en ~= "" and not find(en, "[\208-\210]") and type(uk) == "string" and uk ~= "" then names[en] = uk end
    end
    return names
end

-- Our name of one slot, or nil. One table look (lesson 12).
function S.One(en) return (names or Names())[en] end

-- The worn slots after the sentence (above), or nil. word(en): our Ukrainian for the word that stands for broken.
function S.Tail(s, word)
    if sub(s, 1, 2) ~= "|c" or sub(s, -3) ~= ".|r" or #s > 160 then return nil end
    local colour, list = sub(s, 1, 10), sub(s, 11, -4)
    if find(colour, "[^%x]", 3) or list == "" then return nil end
    local out, n, pos = {}, 0, 1
    while pos <= #list do
        local e = find(list, ", ", pos, true) or #list + 1
        local at = find(list, ": ", pos, true)
        n = n + 1
        if n > MAXSLOTS or not at or at >= e then return nil end
        local slot, value = S.One(sub(list, pos, at - 1)), sub(list, at + 2, e - 1)
        if not find(value, "^%d%d?%%$") then value = word(value) end
        if not slot or not value then return nil end
        out[n] = slot .. ": " .. value
        pos = e + 2
    end
    return colour .. table.concat(out, ", ") .. ".|r"
end
