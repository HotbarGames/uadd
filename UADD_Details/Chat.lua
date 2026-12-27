-- UADD - Details! Damage Meter: its prints, its tooltip lines and its popups, each through a core helper.
--   * Its messages: one call, Details:Msg (boot.lua), prints its prefix and the text with five more values, mostly
--     empty. The shared print handler (U.PrintHook) takes only a print of one value, so Msg itself is wrapped: when
--     it is the core's own call (not a plugin's), every value after the text is empty, and the text is a whole text
--     of ours, Msg gets ours instead; else exactly what it was given. A value after the text (a profile name): the
--     line stays English (no half line). Off: the function under ours goes back, only while ours is on top (lesson
--     37); under another wrap, ours stays and passes all through. Each call reaches its Msg exactly once.
--   * Prints of one value with its prefix (U.PrintHook, off in an instance, lesson 35): the prefix and any blanks
--     at the end stay, the rest is ours when whole. It writes to no chat window of its own.
--   * Tooltips: U.TipLines on GameTooltip. A line of the game is tried only when its whole text is a key of ours
--     (Words.Maybe, a hash: lesson 12), and only when the addon's files wrote it (the stack).
--   * Popups: U.Popups for its dialogs (the text and the buttons), both ways.
-- Any error leaves the English as it was.

local _, ns = ...
local U = UADD
local sub = string.sub

local C = {}
ns.Chat = C

local KEY = "dt"
local PREFIX = "|cffffaeaeDetails!:|r "            -- its print prefix (boot.lua), as it prints it
local FROM = "AddOns[/\\]Details[/\\]"
local POPUPS = {}                                 -- none: its core has no StaticPopup (its yes/no panel: Screen.lua)

local W = ns.Words

-- ── Prints ───────────────────────────────────────────────────────────────────────────────────

local function Line(text)
    local s = U.Plain(text)                      -- first, before any string op (lesson 35)
    if not s or not ns.WordsWanted() then return nil end
    if #s > #PREFIX and sub(s, 1, #PREFIX) == PREFIX then
        local body = sub(s, #PREFIX + 1)
        local e = #body                                    -- the empty arguments' blanks, counted from the end
        while e > 0 and sub(body, e, e) == " " do e = e - 1 end
        local text, blanks = sub(body, 1, e), sub(body, e + 1)
        if text == "" then return nil end
        local uk = W.Translate(text)
        return uk and (PREFIX .. uk .. blanks) or nil
    end
    return nil
end
local prints = U.PrintHook({ line = Line })

-- ── Its messages (Details:Msg) ───────────────────────────────────────────────────────────────

local under, ours, nmsg = nil, nil, 0           -- the Msg under our wrap; our wrap; messages made ours

local function Addon() local D = rawget(_G, "Details") return type(D) == "table" and D or nil end

-- Ours for one Msg call, or nil (the call goes on as it came).
local function MsgText(self, str, ...)
    if not ns.WordsWanted() then return nil end
    if self ~= Addon() and self ~= rawget(_G, "_detalhes") then return nil end    -- a plugin's: its own name first
    local s = U.Plain(str)                       -- first, before any string op (lesson 35)
    if not s or s == "" then return nil end
    for i = 1, select("#", ...) do
        local a = select(i, ...)
        if a ~= nil and a ~= "" then return nil end    -- a value after the text: the line stays English
    end
    return W.Translate(s)
end
C.MsgText = MsgText

local function WrapMsg()
    local D = Addon()
    if ours or not D then return end             -- ours already in its chain (maybe under another wrap)
    local fn = rawget(D, "Msg")
    if type(fn) ~= "function" then return end
    under = fn
    ours = function(self, str, ...)
        local ok, uk = pcall(MsgText, self, str, ...)
        if not ok then
            pcall(U.ReportError, tostring(uk))
            if type(U.Fault) == "function" then pcall(U.Fault, KEY, tostring(uk)) end
            uk = nil
        end
        if type(uk) == "string" then
            nmsg = nmsg + 1
            return under(self, uk, ...)
        end
        return under(self, str, ...)
    end
    D.Msg = ours
end

local function UnwrapMsg()
    local D = Addon()
    if not ours or not D or rawget(D, "Msg") ~= ours then return end     -- not ours on top: ours passes all through
    D.Msg = under
    ours, under = nil, nil
end

-- ── Tooltips ─────────────────────────────────────────────────────────────────────────────────

local tips = U.TipLines({
    tips = { "GameTooltip" }, from = FROM, words = W, wanted = function() return ns.WordsWanted() end, missed = KEY,
    memo = W,                                     -- W.Maybe reads only the text and ns.DT: kept by text (lesson 53)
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
        names = POPUPS, text = PopText, english = PopEnglish, wanted = function() return ns.WordsWanted() end,
        fix = Fix, back = Back,
    })
end

-- ── On, off, the hold key ────────────────────────────────────────────────────────────────────

function C.Install()
    if not ns.On() then return end
    U.SafeCall(prints.Start)
    U.SafeCall(WrapMsg)
    U.SafeCall(tips.Install)
    if popupsOk then U.SafeCall(U.Popups.Sync, KEY) end
end
function C.Sync()
    if popupsOk then U.SafeCall(U.Popups.Sync, KEY) end
end
function C.Remove()
    U.SafeCall(prints.Stop)
    U.SafeCall(UnwrapMsg)
    U.SafeCall(tips.Restore)
    if popupsOk then U.SafeCall(U.Popups.Off, KEY) end
    back, nback = {}, 0
end

function C.Prints() return prints.Count() + nmsg end
function C.Tips() return tips.Count() end
C.Line, C.PopText, C.PopEnglish = Line, PopText, PopEnglish     -- for the checks
