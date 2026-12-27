-- UADD - Baganator: its prints, its tooltip lines and its popups, each through a core helper.
--   * Prints: the shared print handler (U.PrintHook, UADD/Print.lua; off in an instance, lesson 35). A print of one
--     text that starts with its prefix: the prefix stays, the rest is ours when it is a whole text of ours; else the
--     line is left as it is. It writes the chat only through print (Utilities.Message, Core/Utilities.lua): no
--     AddMessage of its own, so no U.ChatLines. Its few UIErrorsFrame lines (no room, a merchant who wants nothing)
--     go to the game's own frame and stay English, as in UADD_ShortestPathForever.
--   * Tooltips: U.TipLines on GameTooltip, with Tips.lua's words (one colour code kept; a header of ours copied into
--     the title gets our font). Only a tooltip over one of its frames is looked at (Tips.lua ns.TipWanted, the owner:
--     lesson 12); there a line is tried only when its text, or its text inside one colour code, is a key of ours (a
--     hash), and only when the addon's files wrote it (the stack: its .lua and its XML scripts).
--   * Popups: none in StaticPopupDialogs. Its own dialogs (Core/Dialogs.lua, "BaganatorDialog" .. n) are frames the
--     walker reaches (Screen.lua roots, its name prefix).
-- Any error leaves the English as it was.

local _, ns = ...
local U = UADD
local sub = string.sub

local C = {}
ns.Chat = C

local KEY = "bgt"
-- Its prefix as Utilities.Message builds it: LINK_FONT_COLOR around its name, then ": ", built the same way once at
-- load (Baganator needs that colour too: without it, it prints nothing).
local PREFIXES = {}
do
    local c = rawget(_G, "LINK_FONT_COLOR")
    local ok, p = pcall(function() return c:WrapTextInColorCode("Baganator") .. ": " end)
    if ok and type(p) == "string" and p ~= "" then PREFIXES[1] = p end
end
local FROM = "AddOns[/\\]Baganator[/\\]"
local POPUPS = {}                                 -- none: it has no StaticPopupDialogs of its own (874)

local W = ns.Words

-- ── Prints ───────────────────────────────────────────────────────────────────────────────────

local function Line(text)
    local s = U.Plain(text)                      -- first, before any string op (lesson 35)
    if not s or not ns.WordsWanted() then return nil end
    for i = 1, #PREFIXES do
        local p = PREFIXES[i]
        if #s > #p and sub(s, 1, #p) == p then
            local uk = W.Translate(sub(s, #p + 1))
            return uk and (p .. uk) or nil
        end
    end
    return nil
end
local prints = U.PrintHook({ line = Line })

-- ── Tooltips ─────────────────────────────────────────────────────────────────────────────────

local tips = U.TipLines({
    tips = { "GameTooltip" }, from = FROM, words = ns.TipWords(), wanted = ns.TipWanted, missed = KEY,   -- its frames only
    memo = W,                                     -- Tips' Maybe reads the text, ns.BGT and W.Made (W.Index): kept by text (lesson 53)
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
    U.SafeCall(ns.TipOwnerHook)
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
