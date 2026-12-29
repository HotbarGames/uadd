-- UADD - Scrap: its chat lines (sold, put away, repaired, an item's tag). Scrap2 prints them by its own
-- Scrap2:Print(channel, text), to every chat window that shows that kind of line, so the core's one-window chat wrap
-- (U.ChatLines) would leave the other windows English. While the module is on, that one field holds our function:
-- it hands Scrap2's own Print our line instead of its English, and nothing else changes.
--   * Ours only as a whole line, while our words are wanted, and only when every chat window draws Ukrainian
--     (U.ChatBad, lesson 114); else the line as it came. A line about a destroyed item carries the item's link and
--     stays English (its key has no text of ours).
--   * Off: Scrap2's own function goes back, if ours is still there. If another addon wrapped it since, ours stays under
--     theirs and passes each line on as it is.
-- An error passes the line on as it came, once.

local _, ns = ...
local U = UADD

local C = {}
ns.Chat = C

local orig, count = nil, 0
local waiting = false

local function Ours(text)
    if not ns.WordsWanted() then return nil end
    local s = U.Plain(text)
    local uk = s and (ns.Words.Translate(s))
    if not uk or U.ChatBad(true) then return nil end
    return uk
end

local function Print(self, channel, text, ...)
    local ok, uk = pcall(Ours, text)
    if not ok then
        pcall(U.ReportError, tostring(uk))
        if U.Fault then pcall(U.Fault, "scrap", tostring(uk)) end
    elseif uk then
        text, count = uk, count + 1
    end
    return orig(self, channel, text, ...)
end

local function Addon()
    local a = rawget(_G, "Scrap2")
    return type(a) == "table" and a or nil
end

function C.Install()
    local a = Addon()
    if not ns.On() or not a then return end
    local now = rawget(a, "Print")
    if now == Print or type(now) ~= "function" then return end
    if waiting then return end                         -- ours is still in the chain, under a later wrap
    orig = now
    a.Print = Print
end

function C.Remove()
    local a = Addon()
    if not a or not orig then return end
    if rawget(a, "Print") == Print then a.Print = orig waiting = false else waiting = true end
end

function C.Count() return count end
