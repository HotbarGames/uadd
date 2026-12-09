-- UADD - Liminal Passage: its chat lines and its tooltip lines, each through a core helper.
--   * Chat: Liminal Passage writes with DEFAULT_CHAT_FRAME:AddMessage (LP:Print), so the shared chat hook reads
--     them (U.ChatLines with its prefix, UADD/Lines.lua; off in an instance, lesson 35). A line that starts with its
--     coloured prefix: the prefix stays, the rest is ours when it is a whole text of ours; else it is left as it is.
--   * Tooltips: U.TipLines on GameTooltip (the minimap button, the World Map button, the map pins, the footer and
--     the list rows of its window). A line is tried only when its whole text is a key of ours (Words.Maybe, a hash:
--     lesson 12) or the title of the list row that owns the tooltip (a game name alone: the routes, RowTitle), and
--     only when the addon's files wrote it (the stack). A row's second line is ours only when it is a whole text of
--     ours; a pin's title (a stop's name) stays English.
-- It has no popups. Any error leaves the English as it was.

local _, ns = ...
local U = UADD
local sub = string.sub

local C = {}
ns.Chat = C

local KEY = "lim"
local PREFIX = "|cffb8a0ffLiminal Passage:|r "                         -- its prefix, as LP:Print writes it
local FROM = "AddOns[/\\]LiminalPassage[/\\]"

local W = ns.Words

-- ── Chat lines ───────────────────────────────────────────────────────────────────────────────

local function Line(text)                        -- the same reading as U.ChatLines', for the checks
    local s = U.Plain(text)                      -- first, before any string op (lesson 35)
    if not s or not ns.WordsWanted() then return nil end
    if #s > #PREFIX and sub(s, 1, #PREFIX) == PREFIX then
        local uk = W.Translate(sub(s, #PREFIX + 1))
        return uk and (PREFIX .. uk) or nil
    end
    return nil
end
local chat = U.ChatLines({ prefix = PREFIX, words = W, wanted = function() return ns.WordsWanted() end })

-- ── Tooltips ─────────────────────────────────────────────────────────────────────────────────

-- A list row's tooltip starts with the row's title: a game name alone (zones, places, the inn finder; Screen.lua
-- NamedRow), routed as the row title is. Cheap first (lesson 12): a hash of ours, else only a line equal to the
-- title of the row that owns GameTooltip now.
local function RowTitle(s)
    local tip = rawget(_G, "GameTooltip")
    if type(tip) ~= "table" or type(s) ~= "string" then return false end
    local ok, owner = pcall(tip.GetOwner, tip)
    local item = ok and type(owner) == "table" and rawget(owner, "item")
    return type(item) == "table" and rawget(item, "title") == s and ns.Screen.NamedRow(owner)
end
local TW = {
    Maybe = function(s) return W.Maybe(s) or RowTitle(U.Plain(s)) end,
    Translate = function(s)
        local uk = W.Translate(s)
        if uk or W.Waited() or not RowTitle(U.Plain(s)) then return uk end
        return W.Named(U.Plain(s))
    end,
    Waited = function() return W.Waited() end,
}

local tips = U.TipLines({
    tips = { "GameTooltip" }, from = FROM, words = TW, wanted = function() return ns.WordsWanted() end, missed = KEY,
})

-- ── On, off, the hold key ────────────────────────────────────────────────────────────────────

function C.Install()
    if not ns.On() then return end
    U.SafeCall(chat.Install)
    U.SafeCall(tips.Install)
end
function C.Sync() end
function C.Remove()
    U.SafeCall(chat.Restore)
    U.SafeCall(tips.Restore)
end

function C.Prints() return chat.Count() end
function C.Tips() return tips.Count() end
C.Line = Line     -- for the checks
