-- UADD - Deadly Boss Mods: its chat lines, its tooltip lines and its popups, each through a core helper.
--   * Chat: it writes to the chat window itself (DBM:AddMsg, frame:AddMessage), so the shared chat wrap
--     (U.ChatHook, UADD/Lines.lua; off in an instance, lesson 35). A line with its tag ("<DBM> ..."): the tag stays,
--     the rest is ours when it is a whole text of ours; a boss mod's tag (its name) comes from UALL Forever or
--     ClassicUA, else the whole line stays English. A line with no tag (its lists): U.ChatLines, only when its files
--     wrote it (the stack) and the hash says it may be ours. Only the main chat window (DBM may print to another).
--   * Tooltips: U.TipLines on GameTooltip. A line of the game is tried only when its whole text is a key of ours
--     (Words.Maybe, a hash: lesson 12), and only when the addon's files wrote it (the stack).
--   * Popups: U.Popups for its dialogs (the text and the buttons), both ways.
-- What it sends to other players never passes here (it sends with SendChatMessage, not the chat window).
-- Any error leaves the English as it was.

local _, ns = ...
local U = UADD
local sub, find = string.sub, string.find

local C = {}
ns.Chat = C

local KEY = "dbm"
local MARK = "|cffff7d0a<|r|cffffd200"            -- its tag's start, as DBM:AddMsg prints it
local SHUT = "|r|cffff7d0a>|r "                   -- its tag's end
local FROM = "AddOns[/\\]DBM%-[%a]+[/\\]"
local POPUPS = { DBM_CONFIRM_RESET_SETTINGS = true, DBM_CONFIRM_RESET_STATS = true,
    DBM_CONFIRM_DELETE_MOD_PROFILE = true, IMPORTPROFILE_ERROR = true, DBM_IMPORT_INSTANCE_FROM_MOD = true }
local TAG = "DBM"                                 -- its own tag: its name, kept as it is

local W = ns.Words

-- ── Chat lines ───────────────────────────────────────────────────────────────────────────────

local function Line(msg)
    if not ns.WordsWanted() then return nil end
    local s = U.Plain(msg)                       -- first, before any string op (lesson 35)
    if not s or sub(s, 1, #MARK) ~= MARK then return nil end
    local a, b = find(s, SHUT, #MARK + 1, true)
    if not a or a - #MARK > 80 then return nil end
    local tag, rest = sub(s, #MARK + 1, a - 1), sub(s, b + 1)
    local uk = W.Text(rest)
    if not uk then return nil end
    if tag ~= TAG and find(tag, "%a") then
        local ok, ua = pcall(U.UALL and U.UALL.Npc, tag)            -- the route, never UADD's root (lesson 20)
        if not ok or type(ua) ~= "string" or ua == "" or not find(ua, "[\208-\210]") then return nil end
        tag = ua
    end
    return MARK .. tag .. SHUT .. uk
end
local tagged = U.ChatHook({ marks = { MARK }, line = Line })
local bare = U.ChatLines({ words = W, from = FROM, wanted = function() return ns.WordsWanted() end })
local prints = {
    Start = function() tagged.Start() bare.Install() end,
    Stop = function() tagged.Stop() bare.Restore() end,
    Count = function() return tagged.Count() + bare.Count() end,
}

-- ── Tooltips ─────────────────────────────────────────────────────────────────────────────────

local tips = U.TipLines({
    tips = { "GameTooltip" }, from = FROM, words = W, wanted = function() return ns.WordsWanted() end, missed = KEY,
    memo = W,
})

-- ── Popups ───────────────────────────────────────────────────────────────────────────────────

local back, nback = {}, 0                       -- ours -> the English it came from (so a shown popup flips back)
local function PopText(en)
    local s = U.Plain(en)
    if not s then return nil end
    local uk = W.Field(s) or W.Text(s)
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

local saved = setmetatable({}, { __mode = "k" })
local function Fix(fs)
    if type(fs) ~= "table" then return end
    local ok, path = pcall(fs.GetFont, fs)
    if ok and U.IsCyrFont(path) then U.OwnCyr(fs) return end
    if not saved[fs] then
        local okS, was = pcall(U.SaveFont, fs)
        if okS and type(was) == "table" then saved[fs] = was end
    end
    pcall(U.CyrOnLocked, fs)
end
local function Back(fs)
    local was = type(fs) == "table" and saved[fs]
    if not was then return end
    saved[fs] = nil
    pcall(U.FontBack, fs, was)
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
C.Active = function() return tagged.Active() end
