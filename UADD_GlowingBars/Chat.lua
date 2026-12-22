-- UADD - Glowing Bars: its chat lines and its tooltip lines, each through a core helper.
--   * Chat: it writes with DEFAULT_CHAT_FRAME:AddMessage, never print, each line as "<its prefix><message>": the
--     shared chat hook (U.ChatLines with its prefix, UADD/Lines.lua; off in an instance, lesson 35). The prefix stays
--     (its title, kept English); the rest is ours when it is a whole text of ours, else the line is as it was.
--     Installed at our load (before its PLAYER_LOGIN greeting), only while on.
--   * Tooltips: U.TipLines on GameTooltip (its options' tips, its minimap button's tip). A line of the game is tried
--     only when its whole text is a key of ours (Words.Maybe, a hash: lesson 12), and only when the addon's files
--     wrote it (the stack); answers by text through Words' memo (lesson 53).
--   * A tooltip filled once on enter (its minimap button's): each answer is noted (ours -> its English; at most 200;
--     one Ukrainian with two Englishes is never put back). At the hold key and at off, each shown line still showing
--     such a Ukrainian gets its English first, then U.TipLines gives the font back; on release ours comes back on a
--     line that still shows that English (lesson 88).
--   * It has no popups of the game's (StaticPopup): nothing for U.Popups.
-- Any error leaves the English as it was.

local _, ns = ...
local U = UADD

local C = {}
ns.Chat = C

local KEY = "gb"
local PREFIX = "|cff66ccffGlowing Bars|r: "      -- its own, as it builds it (its title stays English)
local FROM = "AddOns[/\\]GlowingBars[/\\]"
local MAXNOTED = 200
local TIP = "GameTooltip"

local W = ns.Words

-- ── Chat ─────────────────────────────────────────────────────────────────────────────────────────

local chat = U.ChatLines({ prefix = PREFIX, words = W, wanted = function() return ns.WordsWanted() end })

local function Line(text)                            -- the same reading as the hook's, for the checks
    local s = U.Plain(text)
    if not s or not ns.WordsWanted() or #s <= #PREFIX or s:sub(1, #PREFIX) ~= PREFIX then return nil end
    local uk = W.Translate(s:sub(#PREFIX + 1))
    return uk and (PREFIX .. uk) or nil
end

-- ── Tooltips ─────────────────────────────────────────────────────────────────────────────────────

local noted, nnoted = {}, 0                          -- ours -> its English (false: two Englishes, never put back)
local function Note(en, uk)
    local was = noted[uk]
    if was == nil then
        if nnoted >= MAXNOTED then noted, nnoted = {}, 0 end
        noted[uk], nnoted = en, nnoted + 1
    elseif was and was ~= en then
        noted[uk] = false
    end
end
local function TipTranslate(s)
    local uk = W.Translate(s)
    if uk then local en = U.Plain(s) if en then Note(en, uk) end end
    return uk
end
local TW = { Translate = TipTranslate, Maybe = W.Maybe, Waited = W.Waited }   -- what U.TipLines reads of its words

-- wanted runs on each line of every game tooltip (lesson 84): U.TipLines reads o.wanted at each line, so C.Install
-- puts Module.lua's own function there (loaded after this file), one call fewer a line than this wrapper.
local TO
local function Keep(o) TO = o return o end   -- the literal stays in the call (test_tip_memo_all reads memo there)
local tips = U.TipLines(Keep({ tips = { TIP }, from = FROM, words = TW, memo = W,
    wanted = function() return ns.WordsWanted() end, missed = KEY }))

-- Each shown line of the tooltip: fn(fs, text).
local function EachLine(fn)
    local tip = rawget(_G, TIP)
    if type(tip) ~= "table" then return end
    local okS, vis = pcall(tip.IsShown, tip)
    if not okS or not U.Yes(vis) then return end
    local okN, n = pcall(tip.NumLines, tip)
    if not okN or U.Secret(n) or type(n) ~= "number" then return end
    for i = 1, math.min(n, 40) do
        for _, side in ipairs({ "Left", "Right" }) do
            local fs = rawget(_G, TIP .. "Text" .. side .. i)
            if type(fs) == "table" then
                local ok, t = pcall(fs.GetText, fs)
                t = ok and U.Plain(t) or nil
                if t then pcall(fn, fs, t) end
            end
        end
    end
end

local back = setmetatable({}, { __mode = "k" })     -- fs -> { en, uk } given back at the hold key, for the release
local function Back()
    EachLine(function(fs, t)
        local en = noted[t]
        if en then fs:SetText(en) back[fs] = { en, t } end
    end)
end
local function Again()
    EachLine(function(fs, t)
        local r = back[fs]
        if r and t == r[1] then
            local okF, path = pcall(fs.GetFont, fs)
            if okF and U.IsCyrFont(path) then fs:SetText(r[2]) end
        end
    end)
    for fs in pairs(back) do back[fs] = nil end
end

-- ── On, off, the hold key ────────────────────────────────────────────────────────────────────────

function C.Install()
    if not ns.On() then return end
    if type(ns.WordsWanted) == "function" then TO.wanted = ns.WordsWanted end
    U.SafeCall(chat.Install)
    U.SafeCall(tips.Install)
end
function C.Sync()
    if ns.WordsWanted() then U.SafeCall(Again) else U.SafeCall(Back) end
end
function C.Remove()
    U.SafeCall(Back)
    U.SafeCall(chat.Restore)
    U.SafeCall(tips.Restore)
    for fs in pairs(back) do back[fs] = nil end
end

function C.Prints() return chat.Count() end
function C.Tips() return tips.Count() end
C.Line, C.TipTranslate, C.Back, C.Again = Line, TipTranslate, Back, Again     -- for the checks
