-- UADD - Road to Sixty: a bare value its windows show alone in a label, with no text of its own around it: a
-- duration in its English units (the Social screen's summary cells and a person card's tiles; the shapes of its
-- FormatDuration, read by JournalParts.Dur) or a day with English month and weekday names (Lately's day heads, the
-- summary's one day; UADD.DateUk). Screen.lua asks it last, after every reader of whole texts.
--   * Only a short text (at most MAXLEN bytes) with a digit and a letter, no code (no "|") and no Cyrillic yet.
--   * A duration only in exactly those shapes; a day only when every word is a month or a weekday (UADD.DateUk
--     gives nil for any other word) and ours has no Latin letter left.
-- Anything else: nil, the English stays (no half lines, lesson 27). Errors: nil.

local _, ns = ...
local U = UADD
local find = string.find

local B = {}
ns.Bare = B

local MAXLEN = 40

local function Read(s)
    local JP = ns.JournalParts
    local uk = JP and JP.Dur(s)
    if uk then return uk end
    local h = s:match("^(%d+)h$")                    -- a chart axis mark in whole hours
    if h then return h .. " год" end
    uk = U.DateUk(s)
    if type(uk) ~= "string" or uk == s or not find(uk, "[\208-\210]") or find(uk, "%a") then return nil end
    return uk
end

function B.Read(en)
    local s = U.Plain(en)
    if not s or #s > MAXLEN or not find(s, "%d") or not find(s, "%a") or find(s, "[|\128-\255]") then return nil end
    local ok, uk = pcall(Read, s)
    if ok and type(uk) == "string" then return uk end
    return nil
end
