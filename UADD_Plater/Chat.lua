-- UADD - Plater: its prints, its tooltip lines and its popups, each through a core helper.
--   * Its messages: one call, Plater:Msg (the framework's Msg, copied into its table), prints its prefix and the text
--     with any more values. The shared print handler (U.PrintHook) takes only a print of one value, so Msg itself is
--     wrapped, as UADD_Details does: when it is Plater's own call, no value comes after the text, and the text is a
--     whole text of ours, Msg gets ours instead; else exactly what it was given. A value after the text: the line
--     stays English (no half line). Off: the function under ours goes back, only while ours is on top (lesson 37);
--     under another wrap, ours stays and passes all through, and "on" again takes no new function (lesson 85).
--     Each call reaches its Msg exactly once.
--   * Prints of one value with its prefix (U.PrintHook, off in an instance, lesson 35): the prefix and the blanks
--     round the text stay, the rest is ours when whole. Its plain prints (patch notes) have no prefix: left.
--   * Tooltips: U.TipLines on GameTooltip only (never its hidden scan tooltips). A line of the game is tried only
--     when its whole text is a key of ours (Words.Maybe, a hash: lesson 12), and only when its files wrote it.
--   * Popups: U.Popups for its dialog (the text and the buttons), both ways.
-- Any error leaves the English as it was.

local _, ns = ...
local U = UADD
local sub = string.sub

local C = {}
ns.Chat = C

local KEY = "pl"
local PREFIX = "|cFFFFFFAAPlater|r "               -- the framework's Msg prefix, as it prints it
local FROM = "AddOns[/\\]Plater[/\\]"
local POPUPS = { PLATER_PATCHWERK_CONFLICT = true }

local W = ns.Words

-- ── Prints ───────────────────────────────────────────────────────────────────────────────────

local function Line(text)
    local s = U.Plain(text)                      -- first, before any string op (lesson 35)
    if not s or not ns.WordsWanted() then return nil end
    if #s > #PREFIX and sub(s, 1, #PREFIX) == PREFIX then
        local body = sub(s, #PREFIX + 1)
        local b = 1                                        -- the blank print puts between its values
        while b <= #body and sub(body, b, b) == " " do b = b + 1 end
        local e = #body                                    -- empty values' blanks, counted from the end
        while e >= b and sub(body, e, e) == " " do e = e - 1 end
        local text = sub(body, b, e)
        if text == "" then return nil end
        local uk = W.Translate(text)
        return uk and (PREFIX .. sub(body, 1, b - 1) .. uk .. sub(body, e + 1)) or nil
    end
    return nil
end
local prints = U.PrintHook({ line = Line })

-- ── Its messages (Plater:Msg) ────────────────────────────────────────────────────────────────

local under, ours, nmsg = nil, nil, 0           -- the Msg under our wrap; our wrap; messages made ours
local inside = false                            -- a call that comes back into ours goes under once (lesson 85)

local function Addon() local P = rawget(_G, "Plater") return type(P) == "table" and P or nil end

-- Ours for one Msg call, or nil (the call goes on as it came).
local function MsgText(self, str, ...)
    if not ns.WordsWanted() then return nil end
    if self ~= Addon() then return nil end            -- another addon's copy of the framework's Msg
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
    local P = Addon()
    if ours or not P then return end             -- ours already in its chain (maybe under another wrap)
    local fn = rawget(P, "Msg")
    if type(fn) ~= "function" then return end
    under = fn
    ours = function(self, str, ...)
        if inside then return under(self, str, ...) end
        local ok, uk = pcall(MsgText, self, str, ...)
        if not ok then
            pcall(U.ReportError, tostring(uk))
            if type(U.Fault) == "function" then pcall(U.Fault, KEY, tostring(uk)) end
            uk = nil
        end
        inside = true
        local okC, err
        if type(uk) == "string" then
            nmsg = nmsg + 1
            okC, err = pcall(under, self, uk, ...)
        else
            okC, err = pcall(under, self, str, ...)
        end
        inside = false
        if not okC then error(err, 0) end
    end
    P.Msg = ours                                  -- the one field of Plater's table we write (UnwrapMsg puts it back)
end

local function UnwrapMsg()
    local P = Addon()
    if not ours or not P or rawget(P, "Msg") ~= ours then return end     -- not ours on top: ours passes all through
    P.Msg = under
    ours, under = nil, nil
end

-- ── Tooltips ─────────────────────────────────────────────────────────────────────────────────

local tips = U.TipLines({
    tips = { "GameTooltip" }, from = FROM, words = W, wanted = function() return ns.WordsWanted() end, missed = KEY,
    memo = W,                                     -- W.Maybe reads only the text and ns.PL: kept by text (lesson 53)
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
C.Wrapped = function() return ours end                          -- for the checks
