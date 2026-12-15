-- UADD - WoW Forever Fitness: its prints, its tooltip lines and its popups, each through a core helper.
--   * Prints: the shared print handler (U.PrintHook, UADD/Print.lua; off in an instance, lesson 35). Its lines start
--     with "[WFF]" in one of its colours ("|cff" + 6 hex + "[WFF]|r "): the prefix stays, the rest is ours when it is
--     a whole text of ours (or pieces of ours, Words.lua), else the line stays English whole. Its data keys hold the
--     prefix, so the whole line is asked first, then the text after the prefix alone. Its /wff help lines
--     ("/wff <command> - <what it does>") keep the command as typed. Other prints of it (lists of names, debug
--     lines, its skin's own tagged errors) stay English.
--   * Tooltips: U.TipLines on GameTooltip. A line of the game is tried only when a hash says it may be ours
--     (Words.Maybe, kept by text: lessons 12, 53), and only when the addon's files wrote it (the stack). Filled on enter
--     only: at off and the hold key a shown line gets its English back from the noted answers (lesson 88).
--   * Popups: U.Popups for its dialogs (the text and the buttons), both ways. Its patch notes and its "WoW Forever
--     Keeps" notice stay English (news, lesson 43): they are not in the list. Fonts: U.CyrFix / U.CyrUnfix (lesson 46).
--   * What it sends to the guild (its news, addon messages) is never touched: other players read it.
-- Any error leaves the English as it was.

local _, ns = ...
local U = UADD
local sub, find = string.sub, string.find

local C = {}
ns.Chat = C

local KEY = "wff"
local FROM = "AddOns[/\\]WoWForeverFitness[/\\]"
local POPUPS = {
    WFF_ROLE_SELECT = true, WFF_IDENTITY_CRISIS = true, WFF_FIXMAIN = true, WFF_REST_DAY = true,
    WFF_WEEKLY_RECAP = true, WFF_CONFIRM_RESETACH = true, WFF_CONFIRM_RESETALL = true,
    WFF_OUTDATED_VERSION = true, WFF_GUILD_ANNOUNCE = true, WFF_BANKRUPTCY = true,
}

local W = ns.Words

-- ── Prints ───────────────────────────────────────────────────────────────────────────────────

-- Its prefix as it prints it: a colour, "[WFF]", "|r " (18 bytes).
local PRE = "^|c[fF][fF]%x%x%x%x%x%x%[WFF%]|r "
local NPRE = 18

-- Its help lines: "/wff<name> - <what it does>" or "/wff <name> - ...". The command stays as typed; the line is ours
-- only when what it does is ours (lessons 6, 7).
local function Help(s)
    if sub(s, 1, 4) ~= "/wff" then return nil end
    local dash = find(s, " - ", 5, true)
    if not dash or dash > 40 then return nil end
    local cmd = sub(s, 1, dash - 1)
    if find(cmd, "[^%w_ /|]") then return nil end
    local uk = W.Translate(sub(s, dash + 3))
    return uk and (cmd .. " - " .. uk) or nil
end

local function Line(text)
    local s = U.Plain(text)                      -- first, before any string op (lesson 35)
    if not s or not ns.WordsWanted() then return nil end
    local b1 = string.byte(s, 1)
    if b1 == 47 then                             -- "/": its help line, keyed whole, else its command kept
        if sub(s, 1, 4) ~= "/wff" then return nil end
        return W.Translate(s) or Help(s)
    end
    if b1 ~= 124 or #s <= NPRE or not find(s, PRE) then return nil end   -- "|"
    local pre = sub(s, 1, NPRE)
    local uk = W.Translate(s)                    -- its data keys hold the prefix: the whole line first
    if uk and find(uk, PRE) then return pre .. sub(uk, NPRE + 1) end     -- the prefix kept as it was
    uk = W.Translate(sub(s, NPRE + 1))           -- else the text after it alone
    return uk and (pre .. uk) or nil
end
local prints = U.PrintHook({ line = Line })

-- ── Tooltips ─────────────────────────────────────────────────────────────────────────────────

-- Each answer noted on its own line (line -> { its English, ours }): its tooltip is filled once on enter, so at off
-- and at the hold key a shown line gets its English back here; U.TipLines alone keeps a line that still shows ours
-- (lesson 88). Kept per line, not per Ukrainian: one Ukrainian of two Englishes still finds each line's own, and the
-- table holds at most the tooltip's lines (never reset while one shows). U.TipLines asks right after the addon wrote
-- the line, so it shows the English now: the last line first, else any shown line with that text.
local TIPS, SIDES = { "GameTooltip" }, { "Left", "Right" }
local noted = setmetatable({}, { __mode = "k" })
local function Note(en, uk)
    local tip = rawget(_G, TIPS[1])
    local n = tip and tip:NumLines()
    if type(n) ~= "number" then return end
    for i = n, 1, -1 do
        local any = false
        for _, side in ipairs(SIDES) do
            local fs = rawget(_G, TIPS[1] .. "Text" .. side .. i)
            if type(fs) == "table" and U.Plain(fs:GetText()) == en then noted[fs] = { en, uk } any = true end
        end
        if any then return end
    end
end
local TW = {
    Maybe = W.Maybe,
    Translate = function(s)
        local uk = W.Translate(s)
        local en = uk and U.Plain(s)
        if en then pcall(Note, en, uk) end
        return uk
    end,
    Waited = W.Waited,
}

local tips = U.TipLines({
    tips = TIPS, from = FROM, words = TW, memo = W,
    wanted = function() return ns.WordsWanted() end, missed = KEY,
})

-- Off or the hold key over a shown tooltip: each line that still shows ours gets its English back now; on release
-- ours comes back only on a line that still shows that English in a Cyrillic font (else English until shown again).
local backed = setmetatable({}, { __mode = "k" })       -- line -> { en, uk } we put English on
local function EachLine(fn)
    for _, name in ipairs(TIPS) do
        local tip = rawget(_G, name)
        local ok, shown = pcall(function() return tip and tip:IsShown() and tip:NumLines() end)
        if ok and type(shown) == "number" then
            local any = false
            for i = 1, shown do
                for _, side in ipairs(SIDES) do
                    local fs = rawget(_G, name .. "Text" .. side .. i)
                    if type(fs) == "table" and fn(fs, U.Plain(fs:GetText())) then any = true end
                end
            end
            if any then pcall(tip.Show, tip) end                 -- its size again
        end
    end
end
local function TipBack(fs, t)
    local r = t and noted[fs]
    if not r or r[2] ~= t then return false end      -- only ours as this line was given it
    fs:SetText(r[1]) backed[fs] = r
    return true
end
local function TipAgain(fs, t)
    local r = backed[fs]
    if not r then return false end
    backed[fs] = nil
    if t ~= r[1] or not U.IsCyrFont((fs:GetFont())) then return false end
    fs:SetText(r[2])
    return true
end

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

-- U.CyrFix tries our object, then the Cyrillic file by hand, and says false when none took, so U.Popups puts the
-- English back. Held, U.CyrUnfix leaves ours and keeps the record until ours is off (only the text changes).
local saved = setmetatable({}, { __mode = "k" })
local function Fix(fs)
    if type(fs) == "table" then return U.CyrFix(fs, saved) end
    return false
end
local function Back(fs)
    if type(fs) == "table" then U.CyrUnfix(fs, saved) end
end

local popupsOk = type(U.Popups) == "table" and type(U.Popups.Register) == "function"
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
function C.Sync()                                -- the hold key and on (Module.lua): a shown tooltip follows it
    if ns.WordsWanted() then
        if next(backed) then U.SafeCall(EachLine, TipAgain) wipe(backed) end
    else
        U.SafeCall(EachLine, TipBack)
    end
    if popupsOk then U.SafeCall(U.Popups.Sync, KEY) end
end
function C.Remove()
    U.SafeCall(EachLine, TipBack) wipe(backed)   -- English first: then U.TipLines gives each line its font back
    U.SafeCall(prints.Stop)
    U.SafeCall(tips.Restore)
    if popupsOk then U.SafeCall(U.Popups.Off, KEY) end
    back, nback = {}, 0
end

function C.Prints() return prints.Count() end
function C.Tips() return tips.Count() end
function C.Popups() return popupsOk and type(U.Popups.Count) == "function" and U.Popups.Count(KEY) or 0 end
C.Line, C.PopText, C.PopEnglish, C.Help = Line, PopText, PopEnglish, Help     -- for the checks
