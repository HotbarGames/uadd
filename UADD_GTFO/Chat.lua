-- UADD - GTFO: its chat lines, its own tooltip lines and its popup, each through a core helper.
--   * Chat: GTFO writes to the chat window itself (DEFAULT_CHAT_FRAME:AddMessage), so the shared chat hook
--     (U.ChatHook, UADD/Lines.lua; off in an instance, lesson 35). Three kinds of its lines, each told by a cheap test
--     first (lesson 12):
--       - "[GTFO] " and a text: the prefix stays, the rest is ours when it is a whole text or template of ours;
--       - its command list: "|cFFEEEE00/gtfo <command>|r -- " and a text: the command stays, the text is ours when
--         it is a whole text of ours;
--       - a line of ours with no prefix (the "suspended" line under the list): its whole text is a key of ours (a
--         hash) and GTFO's files wrote it (the stack).
--     Its debug and scan lines ("[GTFO:New] ", "[GTFO:Scan] ") and its ignore list ("  <id>: <spell link>") stay as
--     they are.
--   * Tooltips: U.TipLines on GameTooltip, for the lines GTFO's own code adds (its minimap menu's line). A line of the
--     game is tried only when its whole text is a key of ours (Words.Maybe, a hash) and GTFO's files wrote it. Its
--     settings pages' tooltips are Tooltip.lua's (the game's template shows them).
--   * Popups: U.Popups for its one dialog (the text and the buttons), both ways.
-- Any error leaves the English as it was.

local _, ns = ...
local U = UADD
local sub, find = string.sub, string.find

local C = {}
ns.Chat = C

local KEY = "gtfo"
local PREFIX = "[GTFO] "                                  -- GTFO_ChatPrint, GTFO_ErrorPrint, its help's first line
local HELP, HELPEND = "|cFFEEEE00/gtfo ", "|r -- "        -- its command list: "|cFFEEEE00/gtfo options|r -- " ..
local FROM = "AddOns[/\\]GTFO[/\\]"
local POPUPS = { GTFO_POPUP_MESSAGE = true }              -- its settings-reset question (GTFO.lua)
local CYR = "[\208-\210]"

local W = ns.Words

-- ── Chat ─────────────────────────────────────────────────────────────────────────────────────

local function Line(msg)
    local s = U.Plain(msg)                       -- first, before any string op (lesson 35)
    if not s or not ns.WordsWanted() or find(s, CYR) then return nil end
    if sub(s, 1, #PREFIX) == PREFIX then
        local uk = W.Translate(sub(s, #PREFIX + 1))
        return uk and (PREFIX .. uk) or nil
    end
    if sub(s, 1, #HELP) == HELP then
        local at = find(s, HELPEND, #HELP + 1, true)
        if not at then return nil end
        local cmd = sub(s, #HELP + 1, at - 1)
        if not find(cmd, "^%w+$") then return nil end            -- one word of a command, nothing else glued in
        local uk = W.Translate(sub(s, at + #HELPEND))
        return uk and (sub(s, 1, at + #HELPEND - 1) .. uk) or nil
    end
    if not W.Maybe(s) or not U.CalledFrom(FROM) then return nil end
    return W.Translate(s)
end

local function Maybe(msg)
    msg = U.Plain(msg)                           -- first, before any string op (lesson 35)
    if not msg then return false end
    if find(msg, "|Hplayer", 1, true) or find(msg, "|Hchannel", 1, true) or find(msg, CYR) then return false end
    return W.Maybe(msg) and true or false
end

local chat = U.ChatHook({ marks = { PREFIX, HELP }, maybe = Maybe, line = Line })

-- ── Tooltips ─────────────────────────────────────────────────────────────────────────────────

local tips = U.TipLines({
    tips = { "GameTooltip" }, from = FROM, words = W, wanted = function() return ns.WordsWanted() end, missed = KEY,
    memo = W,                                     -- W.Maybe reads only the text and ns.GTFO: kept by text (lesson 53)
})

-- ── Popups ───────────────────────────────────────────────────────────────────────────────────

local back, nback = {}, 0                       -- ours -> the English it came from (so a shown popup flips back)
local function PopText(en)
    local s = U.Plain(en)
    if not s then return nil end
    local uk = W.Field(s) or W.Translate(s)
    if uk then
        if nback >= 50 then back, nback = {}, 0 end
        if back[uk] == nil then nback = nback + 1 end
        back[uk] = s
    end
    return uk
end
local function PopEnglish(uk)
    local s = U.Plain(uk)
    return s and back[s] or nil
end

-- The font: no fix/back of ours, so the core's own (U.CyrFix / U.CyrUnfix, UADD/Popups.lua) puts a Cyrillic font on
-- and gives the popup's own back, also after the hold key kept ours (a font record of our own lost it there: off then
-- left the English in our font).
local popupsOk = next(POPUPS) ~= nil and type(U.Popups) == "table" and type(U.Popups.Register) == "function"
if popupsOk then
    U.Popups.Register(KEY, {
        names = POPUPS, text = PopText, english = PopEnglish, wanted = function() return ns.WordsWanted() end,
    })
end

-- ── On, off, the hold key ────────────────────────────────────────────────────────────────────

function C.Install()
    if not ns.On() then return end
    U.SafeCall(chat.Start)
    U.SafeCall(tips.Install)
    if popupsOk then U.SafeCall(U.Popups.Sync, KEY) end
end
function C.Sync()
    if popupsOk then U.SafeCall(U.Popups.Sync, KEY) end
end
function C.Remove()
    U.SafeCall(chat.Stop)
    U.SafeCall(tips.Restore)
    if popupsOk then U.SafeCall(U.Popups.Off, KEY) end
    back, nback = {}, 0
end

function C.Prints() return chat.Count() end
function C.Tips() return tips.Count() end
C.Line, C.PopText, C.PopEnglish = Line, PopText, PopEnglish     -- for the checks
