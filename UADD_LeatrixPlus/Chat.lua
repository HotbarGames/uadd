-- UADD - Leatrix Plus: its chat lines, its tooltip lines and its on-screen messages, each through a core helper.
--   * Chat: Leatrix Plus writes to the chat window itself (LeaPlusLC:Print: DEFAULT_CHAT_FRAME:AddMessage in its gold),
--     with no prefix. So the shared chat hook (U.ChatLines without a prefix, UADD/Lines.lua; off in an instance, lesson
--     35): a line is tried only when its whole text, or the text before ": " and a white value, is a key of ours (one
--     or two hashes, Words.ChatMaybe: lesson 12), and only when Leatrix Plus's files wrote it (the stack). Other
--     addons' lines and the game's are never touched. Its "/ltp" test prints are raw English, not in our data: English.
--   * Tooltips: U.TipLines on GameTooltip (its tips are the `.tiptext` it puts there at hover). A line is tried only
--     when its whole text or its bare first part is a key of ours (Words.Maybe, kept by text: lesson 53), and only
--     when its files wrote it.
--   * On-screen messages: it shows a few of its own through the game's ActionStatus (LeaPlusLC:DisplayMessage). A
--     message from its files that is a whole text of ours is ours there, in UADD's Cyrillic font (U.CyrFix); the next
--     message, the hold key and off give the English and the frame's own font back.
--   * Popups: it has no dialogs of its own. The game's delete popup it fills with a pet's name and level is a game
--     name line: English.
-- Any error leaves the English as it was.

local _, ns = ...
local U = UADD

local C = {}
ns.Chat = C

local KEY = "lp"
local FROM = "AddOns[/\\]Leatrix_Plus[/\\]"

local W = ns.Words

local function Wanted() return ns.WordsWanted() end

-- ── Chat ─────────────────────────────────────────────────────────────────────────────────────

local chatWords = {
    Translate = function(s) return W.Translate(s) end,
    Maybe = function(s) return W.ChatMaybe(s) end,
}
local chat = U.ChatLines({ from = FROM, words = chatWords, wanted = Wanted })

-- For the checks: what the chat hook would make of one line written by Leatrix Plus (no stack test).
local function Line(text)
    local s = U.Plain(text)                      -- first, before any string op (lesson 35)
    if not s or not ns.WordsWanted() or not W.ChatMaybe(s) then return nil end
    return W.Translate(s)
end

-- ── Tooltips ─────────────────────────────────────────────────────────────────────────────────

local tips = U.TipLines({
    tips = { "GameTooltip" }, from = FROM, words = W, memo = W, wanted = Wanted, missed = KEY,
})

-- ── On-screen messages (ActionStatus) ────────────────────────────────────────────────────────

local kept = setmetatable({}, { __mode = "k" })  -- its text -> its own font (U.CyrFix)
local shown                                       -- { fs, en, uk } while a message of ours is on it

local function StatusText()
    local a = rawget(_G, "ActionStatus")
    if type(a) ~= "table" then return nil end
    local fs = rawget(a, "Text") or rawget(_G, "ActionStatusText")
    if type(fs) == "table" and type(fs.SetText) == "function" and type(fs.GetText) == "function" then return fs end
    return nil
end

local function Now(fs)
    local ok, t = pcall(fs.GetText, fs)
    return ok and U.Plain(t) or nil
end

-- Ours on fs for en, in a Cyrillic font, read back; else the English stays.
local function PutOurs(fs, en, uk)
    if not U.CyrFix(fs, kept) then return false end
    local ok = pcall(fs.SetText, fs, uk)
    if not ok or Now(fs) ~= uk then
        pcall(fs.SetText, fs, en)                 -- lesson 26: what shows counts
        U.CyrUnfix(fs, kept)
        return false
    end
    shown = { fs = fs, en = en, uk = uk }
    return true
end

local function CyrIn(s) return type(s) == "string" and s:find("[\208-\210]") ~= nil end

-- Its English back where ours still shows, then the frame's own font (held: U.CyrUnfix keeps ours, lesson 32).
local function Back()
    local st = shown
    if not st then return end
    if Now(st.fs) == st.uk then pcall(st.fs.SetText, st.fs, st.en) end
    if not CyrIn(Now(st.fs)) then U.CyrUnfix(st.fs, kept) end
end

-- After the game's DisplayMessage drew its text: a new message over ours first gives the frame its own font back.
local function OnStatus(_, text)
    local fs = StatusText()
    if not fs then return end
    if shown and shown.fs == fs then
        shown = nil
        if not CyrIn(Now(fs)) then U.FontsForced(U.CyrUnfix, fs, kept) end
    end
    local s = U.Plain(text)
    if not s or not ns.WordsWanted() or not W.ChatMaybe(s) then return end
    if not U.CalledFrom(FROM) then return end
    local uk = W.Translate(s)
    if uk then PutOurs(fs, s, uk) end
end

local statusHooked = false
local function HookStatus()
    if statusHooked then return end
    local a = rawget(_G, "ActionStatus")
    if type(a) ~= "table" or type(a.DisplayMessage) ~= "function" or type(hooksecurefunc) ~= "function" then return end
    -- ns.Guard, not U.Safe (lesson 19): it also gives the English back after an off for errors.
    if pcall(hooksecurefunc, a, "DisplayMessage", ns.Guard(OnStatus)) then statusHooked = true end
end

-- The hold key, on and off: the English where ours shows; ours again on release while its English still shows.
local function SyncStatus()
    local st = shown
    if not st then return end
    if ns.WordsWanted() then
        if Now(st.fs) == st.en then PutOurs(st.fs, st.en, st.uk) end
    else
        Back()
        if not ns.On() then shown = nil end
    end
end

-- ── On, off, the hold key ────────────────────────────────────────────────────────────────────

function C.Install()
    if not ns.On() then return end
    U.SafeCall(chat.Install)
    U.SafeCall(tips.Install)
    U.SafeCall(HookStatus)
end
function C.Sync()
    U.SafeCall(SyncStatus)
end
function C.Remove()
    U.SafeCall(chat.Restore)
    U.SafeCall(tips.Restore)
    U.SafeCall(U.FontsForced, function() Back() shown = nil end)
end

function C.Prints() return chat.Count() end
function C.Tips() return tips.Count() end
C.Line, C.OnStatus = Line, OnStatus               -- for the checks
