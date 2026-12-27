-- UADD - SpellActivationOverlay 3.1.5: its prints, its tooltip lines and its popups, each through a core helper.
--   * Prints: the shared print handler (U.PrintHook, UADD/Print.lua; off in an instance, lesson 35). A print of one
--     text that starts with its prefix: the prefix stays, the rest is ours when it is a whole text of ours; else the
--     line is left as it is. It writes to the chat only through print (SAO:Info, Warn, Error in its util.lua).
--   * Tooltips: U.TipLines on GameTooltip. A line of the game is tried only when its whole text is a key of ours
--     (Words.Maybe, a hash: lesson 12), and only when the addon's files wrote it (the stack).
--   * Popups: U.Popups for its dialogs (the text and the buttons), both ways.
-- Any error leaves the English as it was.

local _, ns = ...
local U = UADD
local sub = string.sub

local C = {}
ns.Chat = C

local KEY = "sao"
-- Its player lines (SAO:Info) print the whole line in one colour: "|c" 8 hex digits, "SAO: ", the text, "|r".
-- Its developer lines (SAO:Warn "!SAO! -<part>- ", SAO:Error "**SAO** -<part>- ") and the raw old-library warning
-- ("[SpellActivationOverlay] ...") stay English: they are its checks, not words for the player.
local NAME = "SAO: "
local FROM = "AddOns[/\\]SpellActivationOverlay[/\\]"
-- Its dialogs: the game-alerts question (MoP and later only), its text ours and the game's YES / NO buttons ours with it.
-- The reset question (SAO_RESET_SETTINGS) is left out on purpose: its text is the game's CONFIRM_RESET_SETTINGS, a word
-- no glossary entry of ours has, so its OKAY / CANCEL buttons stay English with it (whole or nothing).
local POPUPS = { SAO_DISABLE_GAME_ALERT = true }
local BUTTONS = { YES = "ui.yes", NO = "ui.no" }

local W = ns.Words
local find = string.find

-- ── Prints ───────────────────────────────────────────────────────────────────────────────────

local HEAD = 10 + #NAME                          -- "|cAARRGGBB" and its name
local function Line(text)
    local s = U.Plain(text)                      -- first, before any string op (lesson 35)
    if not s or #s <= HEAD + 2 or sub(s, 1, 2) ~= "|c" or sub(s, 11, HEAD) ~= NAME then return nil end
    if sub(s, -2) ~= "|r" or not find(sub(s, 3, 10), "^%x%x%x%x%x%x%x%x$") or not ns.WordsWanted() then return nil end
    local body = sub(s, HEAD + 1, -3)            -- whole text of ours only (a coloured build name inside: a value slot)
    local uk = W.Translate(body)
    return uk and (sub(s, 1, HEAD) .. uk .. "|r") or nil
end
local prints = U.PrintHook({ line = Line })

-- ── Tooltips ─────────────────────────────────────────────────────────────────────────────────

local tips = U.TipLines({
    tips = { "GameTooltip" }, from = FROM, words = W, memo = W, wanted = function() return ns.WordsWanted() end, missed = KEY,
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
        names = POPUPS, globals = BUTTONS, text = PopText, english = PopEnglish,
        wanted = function() return ns.WordsWanted() end, fix = Fix, back = Back,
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
