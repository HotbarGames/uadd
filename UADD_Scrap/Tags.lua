-- UADD - Scrap: the names of Scrap2's tags. Its own tags are named by the game's words when it first runs, and those
-- names are saved in its data (Scrap2Account.tags, lesson 14); the player adds tags of their own (id 1000 and up).
--   * One of its own tags is shown with our word. The saved name is only read, never written.
--   * The player's tag stays as they typed it (lesson 13), also when they typed the name of one of Scrap2's own: then
--     a name alone does not say whose it is, and it stays as it is unless the row says the tag (T.Of).
-- Any other name: nil, the text it is in stays English.

local _, ns = ...
local U = UADD
local find = string.find

local G = {}
ns.Tags = G

local CUSTOM, CYR = 1000, "[\208-\210]"
-- id -> the game's global Scrap2 names it by; that global -> our glossary's word or our text ("=")
local OWN = {
    [0] = "NONE", [5] = "MERCHANT", [10] = "ROLL_DISENCHANT", [15] = "AUCTIONS", [20] = "MAIL_LABEL", [25] = "BANK",
    [30] = "ACCOUNT_QUEST_LABEL", [35] = "GUILD",
}
local WORD = {
    NONE = "=Без мітки", MERCHANT = "npc.vendor", ROLL_DISENCHANT = "game.disenchant", AUCTIONS = "=Аукціон",
    MAIL_LABEL = "=Пошта", BANK = "bag.bank", ACCOUNT_QUEST_LABEL = "game.warband", GUILD = "game.guild",
}

local function List()
    local a = rawget(_G, "Scrap2")
    local t = type(a) == "table" and rawget(a, "Tags") or nil
    return type(t) == "table" and t or {}
end

-- Our word for this very tag (a row's), or nil: the player's, or one we have no word for.
function G.Of(tag)
    if type(tag) ~= "table" then return nil end
    local id, name = tag.id, U.Plain(tag.name)      -- its own tags take both from their defaults (a metatable)
    local own = type(id) == "number" and id < CUSTOM and OWN[id]
    if not own or not name or name ~= U.Plain(rawget(_G, own)) or find(name, CYR) then return nil end
    return ns.Words.Word(WORD[own])
end

-- A name alone: ours; or the name itself when it is a tag's that stays as it is; else nil.
function G.Name(name)
    local uk, kept, n = nil, false, 0
    for id, tag in pairs(List()) do
        n = n + 1
        if n > 300 then break end
        if type(tag) == "table" and U.Plain(tag.name) == name then
            local w = type(id) == "number" and id < CUSTOM and G.Of(tag) or nil
            if w then uk = w else kept = true end
        end
    end
    if kept then return name end
    if uk then return uk end
    if name == rawget(_G, "NONE") then return ns.Words.Word(WORD.NONE) end      -- "no tag", with no tag asked
    return nil
end

-- A tag's name as Scrap2 builds it: maybe in |W..|w, with its icon and its colour. All that stays.
function G.Piece(s)
    if type(s) ~= "string" or s == "" or #s > 300 then return nil end
    local uk = G.Name(s)
    if uk then return uk end
    local pre, core, post = ns.Words.Peel(s)
    if not pre then return nil end
    uk = G.Name(core)
    return uk and (pre .. uk .. post) or nil
end
