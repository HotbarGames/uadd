-- UADD - Syndicator: its prints, its /syns result lines and its tooltip lines, each through a core helper.
--   * Prints of one text (U.PrintHook, UADD/Print.lua; off in an instance, lesson 35): its messages start with its
--     name in a colour and ": " (the prefix stays, the rest is ours when it is a whole text of ours, or a /syn reply
--     around the name the player typed, W.Reply); the /syns header is our word in a colour, then the term the player
--     typed, kept (W.Head). Anything else is left as it is.
--   * /syns result lines are prints of several values, so they reach the chat window joined (U.ChatHook, one core wrap):
--     only a line that starts with its indent is looked at (a byte compare, lesson 12); W.Syns swaps where the item is
--     and "no results", keeps counts, names and links.
--   * Tooltips: U.TipLines on the tooltips its post-call fills. A line is tried only when its text could be ours
--     (Words.Maybe: a count text's shape or one of its few tooltip texts, no hash of each line: lesson 12; kept by
--     text: lesson 53), and only when its files wrote it (the stack).
--     Count texts are read part by part (Words.Counts, lesson 31); character, guild and realm names are kept.
--     Its hover tips (options list buttons, builder operators) are GameTooltip:SetText of a whole text of ours.
-- Off and the hold key: new lines stay English; a tooltip shown gets its English back when it is filled again.
-- Any error leaves the English as it was.

local _, ns = ...
local U = UADD
local sub, byte, find = string.sub, string.byte, string.find

local C = {}
ns.Chat = C

local KEY = "syn"
local NAME = "Syndicator|r: "                     -- its message prefix after the colour code (its name, a brand)
local FROM = "AddOns[/\\]Syndicator[/\\]"
local INDENT = "       "                          -- a /syns result line's indent

local W = ns.Words

-- ── Prints ───────────────────────────────────────────────────────────────────────────────────

local function Line(text)
    local s = U.Plain(text)                      -- first, before any string op (lesson 35)
    if not s or byte(s, 1) ~= 124 or not ns.WordsWanted() then return nil end
    if sub(s, 11, 10 + #NAME) == NAME and find(s, "^|c%x%x%x%x%x%x%x%x") then
        local uk = W.Reply(sub(s, 11 + #NAME))
        return uk and (sub(s, 1, 10 + #NAME) .. uk) or nil
    end
    return W.Head(s)
end
local prints = U.PrintHook({ line = Line })

local function Result(msg)
    local s = U.Plain(msg)
    if not s or not ns.WordsWanted() then return nil end
    return W.Syns(s)
end
local results = U.ChatHook({ marks = { INDENT }, line = Result })

-- ── Tooltips ─────────────────────────────────────────────────────────────────────────────────

local tips = U.TipLines({
    tips = { "GameTooltip", "ItemRefTooltip" }, from = FROM, words = W, memo = W,
    wanted = function() return ns.WordsWanted() end, missed = KEY,
})

-- ── On, off, the hold key ────────────────────────────────────────────────────────────────────

function C.Install()
    if not ns.On() then return end
    U.SafeCall(prints.Start)
    U.SafeCall(results.Start)
    U.SafeCall(tips.Install)
end
function C.Sync() end
function C.Remove()
    U.SafeCall(prints.Stop)
    U.SafeCall(results.Stop)
    U.SafeCall(tips.Restore)
end

function C.Prints() return prints.Count() + results.Count() end
function C.Tips() return tips.Count() end
C.Line, C.Result = Line, Result                   -- for the checks
