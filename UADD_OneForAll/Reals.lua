-- UADD - OneForAll: its Undermine Reals (6.11.0: Reals.lua, shown by UI/Armory.lua's Reputation page; lessons 6, 9,
-- 31, 56). Reals.lua shows no text itself; its token is a game item, so its name only through the Item route.
--   W.RealsName (Screen.lua's Lookup): the token's name drawn alone (the page's row and title, Armory.lua :929,
--     :1030: the client's name for its item id, else its own English name): ClassicUA first, else English.
--   Its row's second line (Armory.lua :930) "<You have N>  <dot>  <M rewards>": the head a whole text of ours with its
--     number (Words.lua Atom), the count a number; one part unknown: the whole line English.

local _, ns = ...
local U = UADD
local find = string.find
local W = ns.Words
local P = W.P
local CYR = "[\208-\210]"
local NAME = "Tarnished Undermine Real"            -- Armory.lua's own name for the token, while not a German client

local function Template(en, sort)
    local k = "Code." .. U.Hash(en)
    local t = ns.OFA[k]
    return type(t) == "string" and ns.SORT[k] == sort and t or nil
end

local function Token(s)                            -- s is the token's name: the client's for its id, or Armory's own
    if s == NAME then return true end
    local F = rawget(_G, "OneForAll")
    local R = type(F) == "table" and rawget(F, "Reals")
    local id = type(R) == "table" and rawget(R, "ITEM")
    if type(id) ~= "number" or type(GetItemInfo) ~= "function" then return false end
    local ok, n = pcall(GetItemInfo, id)
    return ok and n == s
end

function W.RealsName(fs, s)
    if #s > 80 or find(s, "[|\n]") or not Token(s) then return nil end
    P.asked = true                                 -- a game name: a miss now may be an answer later
    local uk = P.Item(s)
    if type(uk) ~= "string" or uk == s or not find(uk, CYR) then return false end
    return uk
end

local DOT = "  \194\183  "
local function Rewards(s)
    if #s > 120 then return nil end
    local head, n = s:match("^(.-)" .. DOT .. "(%d+) rewards$")
    if not head or head == "" then return nil end
    local t = Template("%s" .. DOT .. "%d rewards", "tv")
    if not t then return nil end
    local uk = W.Atom(head)
    if not uk then return false end
    local ok, out = pcall(string.format, t, uk, tonumber(n))
    return ok and U.Plural(out, true) or false
end
W.ROUTED[#W.ROUTED + 1] = Rewards
