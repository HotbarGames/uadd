-- UADD - Leatrix Maps: its chat lines and its option tooltips, each through a core helper.
--   * Chat: Leatrix Maps writes to the chat window itself (LeaMapsLC:Print: DEFAULT_CHAT_FRAME:AddMessage in its gold,
--     1/.85/0), with no prefix. So the shared chat hook (U.ChatLines without a prefix, UADD/Lines.lua; off in an
--     instance, lesson 35): a line is tried only when its whole text, or the word before its slash command (its
--     first-run print), is a key of ours (one or two hashes, Words.ChatMaybe: lesson 12), and only when Leatrix Maps'
--     files wrote it (the stack). Other addons' lines and the game's are never touched. Its developer and debug prints
--     (its "/ltm" developer commands, map checks) are not in our data: English.
--   * Tooltips: U.TipLines on GameTooltip (its option tips are the `.tiptext` it puts there at hover: checkboxes,
--     buttons, sliders, its gear and help buttons, its key buttons). A line is tried only when its whole text or its
--     bare first part is a key of ours (Words.Maybe, kept by text: lesson 53), and only when its files wrote it.
--     Its own world map tooltips are Pins.lua's.
--   * Popups: it has no dialogs of its own.
-- Any error leaves the English as it was.

local _, ns = ...
local U = UADD

local C = {}
ns.Chat = C

local KEY = "lm"
local FROM = "AddOns[/\\]Leatrix_Maps[/\\]"

local W = ns.Words

local function Wanted() return ns.WordsWanted() end

-- ── Chat ─────────────────────────────────────────────────────────────────────────────────────

local chatWords = {
    Translate = function(s) return W.Raw(s) end,
    Maybe = function(s) return W.ChatMaybe(s) end,
}
local chat = U.ChatLines({ from = FROM, words = chatWords, wanted = Wanted })

-- For the checks: what the chat hook would make of one line written by Leatrix Maps (no stack test).
local function Line(text)
    local s = U.Plain(text)                      -- first, before any string op (lesson 35)
    if not s or not ns.WordsWanted() or not W.ChatMaybe(s) then return nil end
    return W.Raw(s)
end

-- ── Tooltips ─────────────────────────────────────────────────────────────────────────────────

local tips = U.TipLines({
    tips = { "GameTooltip" }, from = FROM, words = W, memo = W, wanted = Wanted, missed = KEY,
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
C.Line = Line                                     -- for the checks
