-- UADD - WoW Fitness: its prints, its tooltip lines and its popups, each through a core helper.
--   * Prints: the shared print handler (U.PrintHook, UADD/Print.lua; off in an instance, lesson 35). A print of one
--     text that starts with its prefix: the prefix stays, the rest is ours when it is a whole text of ours. Its help
--     lines (/wf with no word after it) are bare prints with two leading spaces: ours with the spaces kept, only when
--     the addon's own file printed them (the stack, looked at only for such a line). Else the line is left as it is.
--     What it sends to other players (Share) goes by SendChatMessage, never through here: it stays English.
--   * Tooltips: U.TipLines on GameTooltip. A line of the game is tried only when its whole text is a key of ours
--     (Words.Maybe, a hash: lesson 12), and only when the addon's files wrote it (the stack). Maybe's answers are
--     kept by text (memo = W, lesson 53): a refilled tooltip asks the words nothing again.
--   * Popups: U.Popups for its 12 dialogs (the text; the buttons are the game's words), both ways.
-- Any error leaves the English as it was.

local _, ns = ...
local U = UADD
local sub, find = string.sub, string.find

local C = {}
ns.Chat = C

local KEY = "wfit"
local PREFIX = "|cffF2C44CWoW Fitness:|r "        -- its ns:Print: the name and colon in its colour, then a space
local HELP = "  "                                  -- its help lines: two spaces, no prefix
local FROM = "AddOns[/\\]WoWFitness[/\\]"
local POPUPS = {
    WOWFITNESS_RESET = true, WOWFITNESS_COMPLETE_ALL = true, WOWFITNESS_KOFI = true,
    WOWFITNESS_RESET_SETTINGS = true, WOWFITNESS_SHARE_PLAN = true, WOWFITNESS_IMPORT_PLAN = true,
    WOWFITNESS_RELOAD_LANGUAGE = true, WOWFITNESS_DELETE_EXERCISE = true, WOWFITNESS_NEW_PRESET = true,
    WOWFITNESS_RENAME_PRESET = true, WOWFITNESS_DELETE_PRESET = true, WOWFITNESS_SHARE_WHISPER = true,
}

local W = ns.Words

-- ── Prints ───────────────────────────────────────────────────────────────────────────────────

-- A help line: the whole line is a key of ours with its spaces (lesson 80), else the rest after the spaces is.
local function Help(s)
    if #s <= #HELP + 1 or sub(s, 1, #HELP) ~= HELP or find(s, "^%s", #HELP + 1) then return nil end
    if not U.CalledFrom(FROM) then return nil end
    local uk = W.Translate(s)
    if uk and sub(uk, 1, #HELP) == HELP then return uk end
    uk = W.Translate(sub(s, #HELP + 1))
    return uk and (HELP .. uk) or nil
end

local function Line(text)
    local s = U.Plain(text)                      -- first, before any string op (lesson 35)
    if not s or not ns.WordsWanted() then return nil end
    if #s > #PREFIX and sub(s, 1, #PREFIX) == PREFIX then
        local uk = W.Translate(sub(s, #PREFIX + 1))
        return uk and (PREFIX .. uk) or nil
    end
    return Help(s)
end
local prints = U.PrintHook({ line = Line })

-- ── Tooltips ─────────────────────────────────────────────────────────────────────────────────

local tips = U.TipLines({
    tips = { "GameTooltip" }, from = FROM, words = W, wanted = function() return ns.WordsWanted() end, missed = KEY,
    memo = W,                                   -- W.Maybe reads only the text and our hash table: kept (lesson 53)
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

-- The popup's fonts only through the core (docs/LESSONS5.md "Lesson 46 again, a popup font that did not take"):
-- U.CyrFix tries our object, then the Cyrillic file by hand, and says false when none took, so U.Popups puts the
-- English back. Held, U.CyrUnfix leaves ours and keeps the record until ours is off (only the text changes).
local saved = setmetatable({}, { __mode = "k" })
local function Fix(fs)
    if type(fs) == "table" then return U.CyrFix(fs, saved) end
end
local function Back(fs)
    if type(fs) == "table" then U.CyrUnfix(fs, saved) end
end

local popupsOk = next(POPUPS) ~= nil and type(U.Popups) == "table" and type(U.Popups.Register) == "function"
if popupsOk then
    U.Popups.Register(KEY, {
        names = POPUPS, text = PopText, english = PopEnglish, wanted = function() return ns.WordsWanted() end,
        fix = Fix, back = Back,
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
