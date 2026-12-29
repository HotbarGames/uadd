-- UADD - BetterBlizzFrames: its chat lines and its tooltip lines, each through a core helper.
--   * Prints: the shared print handler (U.PrintHook; off in an instance, lesson 35). A line that starts with the
--     addon's own mark (BBF.ICON_NAME, then ": " or a space): the mark stays, the rest is ours when it is whole.
--   * The queue timer writes straight to the chat window, behind a picture of the game's: U.ChatLines.
--   * Tooltips: U.TipLines on GameTooltip: only while its owner is the addon's, only lines the addon's files wrote (the
--     stack), and only a text the reader knows (Words.Maybe, which depends on the text alone: so the memo).
--     While its own GUI font setting is on, its tooltip lines stay English on purpose: it notes each line's font and
--     sets it back when the tooltip hides, so our font would be left on the game's lines.
-- Its popups are its own frames: Popups.lua. Any error leaves the English as it was.

local _, ns = ...
local U = UADD
local sub = string.sub

local C = {}
ns.Chat = C

local KEY = "bbf"
local QUEUE = "|A:gmchat-icon-blizz:16:16|a "
local FROM = "AddOns[/\\]BetterBlizzFrames[/\\]"

local W = ns.Words

-- ── Prints ───────────────────────────────────────────────────────────────────────────────────

local function Mark()
    local b = rawget(_G, "BBF")
    local m = type(b) == "table" and rawget(b, "ICON_NAME") or nil
    return type(m) == "string" and m ~= "" and m or nil
end

local function Line(text)
    local s = U.Plain(text)                      -- first, before any string op (lesson 35)
    if not s or not ns.WordsWanted() then return nil end
    local m = Mark()
    if not m or #s <= #m + 1 or sub(s, 1, #m) ~= m then return nil end
    local at = sub(s, #m + 1, #m + 2) == ": " and #m + 2 or sub(s, #m + 1, #m + 1) == " " and #m + 1 or nil
    if not at or #s <= at then return nil end
    local en = sub(s, at + 1)
    local uk = W.Message(en)
    if not uk then ns.Screen.Miss(en) return nil end
    return sub(s, 1, at) .. uk
end
local prints = U.PrintHook({ line = Line })

local queue = U.ChatLines({ prefix = QUEUE, words = W, wanted = function() return ns.WordsWanted() end, from = FROM })

-- ── Tooltips ─────────────────────────────────────────────────────────────────────────────────

local function GuiFont()                         -- its GUI font setting changes something (its size 12 changes nothing)
    local db = rawget(_G, "BetterBlizzFramesDB")
    return type(db) == "table" and db.guiFontEnabled and true or false
end
C.GuiFont = GuiFont

-- A heading it reads from its own text on screen is our Ukrainian already (two headings of the profile strip): the
-- same words again, so the line gets our font (the tooltip's own file has no Cyrillic).
local function Same(s)
    s = U.Plain(s)
    return s and s:find("[\208-\210]") and ns.Turn.English(s) and s or nil
end
local lines = setmetatable({
    Maybe = function(s) return W.Maybe(s) or Same(s) ~= nil end,
    Translate = function(s) return not GuiFont() and (ns.Fit.Full(s) or W.Translate(s)) or Same(s) end,
}, { __index = W })
-- The cheap first test (lessons 12, 84, 110): the tooltip's owner, asked once a fill, at its SetOwner: a widget of its
-- pages and windows, a row of its menus, or one of the two below. Any other tooltip (an item in a bag) is left at once, and U.TipLines goes
-- on the tooltip only at the first one of its own: who never opens its settings pays nothing for each line.
local mine, owned = false, false
local tips = U.TipLines({
    tips = { "GameTooltip" }, from = FROM, words = lines, missed = KEY, memo = ns.BBF,
    wanted = function() return mine and ns.WordsWanted() end,
})
-- Its lines on the game's XP bar: its own part of the bar (no name), and what it adds to the tooltip of the rest mark,
-- whose owner is the mark or, set by the game, the whole screen: then the mouse is on the mark.
local function OnBar(owner, bar, tick)
    if type(bar) == "table" and owner ~= UIParent and U.ParentOf(owner) == bar then return true end
    return type(tick) == "table" and (owner == tick or owner == UIParent and U.Yes(tick:IsMouseOver()))
end
local function XpBar(owner)
    local m = rawget(_G, "StatusTrackingBarManager")
    for _, c in ipairs(type(m) == "table" and m.barContainers or {}) do
        for _, b in pairs(c.bars or {}) do
            if b.isExpBar and OnBar(owner, b.StatusBar, b.ExhaustionTick) then return true end
        end
    end
    return OnBar(owner, rawget(_G, "MainMenuExpBar"), rawget(_G, "ExhaustionTick"))
end
local function Owner(_, owner)
    mine = false
    if U.Secret(owner) or owner == nil then return end
    local screen, b, db = owner == UIParent, BBF, BetterBlizzFramesDB     -- plain reads: each tooltip of the game pays them
    local bar = db and db.questXpBar
    if screen and not bar or not ns.On() then return end
    mine = not screen and (b and owner == b.toggleAuraIcon or ns.Menu.Mine(owner)) or false   -- the hidden auras' button
    if bar and not mine then mine = select(2, pcall(XpBar, owner)) == true end
    if mine then tips.Install() end                -- once a tooltip (its own test); before the fill's first line
end
local function Owners()                        -- once; the hook stays and does nothing while off
    local tip = rawget(_G, "GameTooltip")
    if owned or type(tip) ~= "table" or type(tip.SetOwner) ~= "function" then return end
    owned = true
    hooksecurefunc(tip, "SetOwner", ns.Guard(Owner))
end

-- ── On, off, the hold key ────────────────────────────────────────────────────────────────────

function C.Install()
    if not ns.On() then return end
    U.SafeCall(prints.Start)
    U.SafeCall(queue.Install)
    U.SafeCall(Owners)
end
function C.Remove()
    U.SafeCall(prints.Stop)
    U.SafeCall(queue.Restore)
    U.SafeCall(tips.Restore)
end

function C.Prints() return prints.Count() end
function C.Tips() return tips.Count() end
C.Line, C.QUEUE = Line, QUEUE                     -- for the checks
