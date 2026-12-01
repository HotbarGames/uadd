-- UADD - Leatrix Sounds: its chat lines, through the core's chat hook.
--   * Chat: Leatrix Sounds writes to the chat window itself (its Print: DEFAULT_CHAT_FRAME:AddMessage in its gold, with
--     no prefix; and its kit line with a count, 3354). So the shared chat hook (U.ChatLines without a prefix,
--     UADD/Lines.lua; off in an instance, lesson 35): a line is tried only when its whole text is a key of ours, or
--     it has the kit line's shape and its kit word's hash (one or two hashes, Words.ChatMaybe: lesson 12), and only
--     when Leatrix Sounds' files wrote it (the stack). Other addons' lines and the game's are never touched. The sound
--     file lines it prints after its kit line are paths: never ours. Its version line (its name and a version) has no
--     key of ours: it stays as it is.
--   * Tooltips: none. It makes a tooltip of its own but never shows a text in it (Leatrix_Sounds.lua 262).
--   * Popups: it has no dialogs of its own.
-- Any error leaves the English as it was.

local _, ns = ...
local U = UADD

local C = {}
ns.Chat = C

local FROM = "AddOns[/\\]Leatrix_Sounds[/\\]"

local W = ns.Words

local function Wanted() return ns.WordsWanted() end

local chatWords = {
    Translate = function(s) return W.Translate(s) end,
    Maybe = function(s) return W.ChatMaybe(s) end,
}
local chat = U.ChatLines({ from = FROM, words = chatWords, wanted = Wanted })

-- For the checks: what the chat hook would make of one line written by Leatrix Sounds (no stack test).
local function Line(text)
    local s = U.Plain(text)                      -- first, before any string op (lesson 35)
    if not s or not ns.WordsWanted() or not W.ChatMaybe(s) then return nil end
    return W.Translate(s)
end

-- ── On, off, the hold key ────────────────────────────────────────────────────────────────────

function C.Install()
    if not ns.On() then return end
    U.SafeCall(chat.Install)
end
-- A chat line is changed once, as it comes in: the hold key and on/off change no line already shown.
function C.Sync() end
function C.Remove()
    U.SafeCall(chat.Restore)
end

function C.Prints() return chat.Count() end
C.Line = Line                                     -- for the checks
