-- UADD - Forever UwU: its prints, its tooltip lines and its popups, each through a core helper.
--   * Prints: the shared print handler (U.PrintHook, UADD/Print.lua; off in an instance, lesson 35), started at our
--     ADDON_LOADED, before its login prints. A print that starts with its prefix is ours when the whole line, prefix
--     and all, is a text of ours (its rows keep the prefix); else the line is left as it is (its debug lines and its
--     one-time notices stay English: decision 4).
--   * Tooltips: U.TipLines on GameTooltip. A line of the game is tried only when its whole text is a key of ours
--     (Words.Maybe, a hash: lesson 12), and only when the addon's files wrote it (the stack).
--   * Popups: U.Popups for its dialogs (the text and the buttons), both ways.
-- Any error leaves the English as it was.

local _, ns = ...
local U = UADD
local sub = string.sub

local C = {}
ns.Chat = C

local KEY = "uwu"
local PREFIX = "|cffff80c0Forever UwU|r: "
local FROM = "AddOns[/\\]ForeverUwU[/\\]"
local POPUPS = { FOREVERUWU_RESET_CRITS = true }  -- its one dialog (Options.lua); its buttons are the game's YES / NO

local W = ns.Words

-- ── Prints ───────────────────────────────────────────────────────────────────────────────────

local function Line(text)
    local s = U.Plain(text)                      -- first, before any string op (lesson 35)
    if not s or not ns.WordsWanted() then return nil end
    if #s > #PREFIX and sub(s, 1, #PREFIX) == PREFIX then
        local uk = W.Translate(s)
        return (uk and sub(uk, 1, #PREFIX) == PREFIX) and uk or nil
    end
    return nil
end
local prints = U.PrintHook({ line = Line })

-- ── Tooltips ─────────────────────────────────────────────────────────────────────────────────

local tips = U.TipLines({
    tips = { "GameTooltip" }, from = FROM, words = W, wanted = function() return ns.WordsWanted() end, missed = KEY,
    memo = ns.UWU,                                -- Words.Maybe depends only on the text and these words (lesson 53)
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

-- The popup's font: the core's own (U.Popups: ours on, the old font back on off; lesson 46), as UADD_GTFO does.
local popupsOk = next(POPUPS) ~= nil and type(U.Popups) == "table" and type(U.Popups.Register) == "function"
if popupsOk then
    U.Popups.Register(KEY, {
        names = POPUPS, text = PopText, english = PopEnglish, wanted = function() return ns.WordsWanted() end,
    })
end

-- ── On, off, the hold key ────────────────────────────────────────────────────────────────────

function C.Install()
    if not ns.On() then return end
    U.SafeCall(prints.Start)
    U.SafeCall(tips.Install)
    if popupsOk then U.SafeCall(U.Popups.Sync, KEY) end
end
function C.Sync()
    if popupsOk then U.SafeCall(U.Popups.Sync, KEY) end
end
function C.Remove()
    U.SafeCall(prints.Stop)
    U.SafeCall(tips.Restore)
    if popupsOk then U.SafeCall(U.Popups.Off, KEY) end
    back, nback = {}, 0
end

function C.Prints() return prints.Count() end
function C.Tips() return tips.Count() end
C.Line, C.PopText, C.PopEnglish = Line, PopText, PopEnglish     -- for the checks
