-- UADD - Wuber: the last net, where Wuber draws. It keeps words of ours aside (a hidden row, a closure, a tip) and may draw
-- one after off or under the hold key. Then the label turns to the English at that very moment; no English known: it gets a
-- font with our letters, and its own font back with its next English text.
--
-- These three hooks stay after off on purpose (that is when they are needed). While our words are wanted they do nothing.

local _, ns = ...
local U = UADD
local state = ns.state

local type, pcall, ipairs = type, pcall, ipairs
local kept = setmetatable({}, { __mode = "k" })      -- label -> its own font, while ours is on it (U.CyrFix)
local busy = false                                   -- our own SetText or SetFont comes back here

-- Off only: with the module on, held or not, Wuber's theme draws in Arial Narrow (Fonts.lua).
local function Font(fs)
    if state.on or type(fs) ~= "table" then return end
    local t = ns.TextOf(fs)
    if t and ns.Cyr(t) then
        -- "+50s from Вася. Tonight: 5g · 2 riders": our file has no such dot, the core swaps it while that file draws
        if U.IsCyrFont((fs:GetFont())) or U.CyrFix(fs, kept) then U.Glue.Watch(fs, "wub") end
    elseif kept[fs] then
        U.CyrUnfix(fs, kept)
    end
end

-- "How to earn: <ours>": after off Wuber fills its English line with a kept word of ours. Only that part turns (it may end
-- after its last Cyrillic letter: at a full stop), and no half line stays.
local function Lifted(t)
    local a, b = t:find("[\208-\211]"), t:match(".*[\208-\211][\128-\191]()")
    for _ = 1, 4 do
        if not a or not b then return nil end
        local en = ns.English(t:sub(a, b - 1), nil, true)
        if en then return t:sub(1, a - 1) .. en .. t:sub(b) end
        b = t:match("^[^%.\n]*[%.\n]()", b)
    end
    return nil
end

local function Text(fs)
    if type(fs) ~= "table" then return end
    local t = ns.TextOf(fs)
    if t and ns.Cyr(t) then
        ns.TurnLabel(fs, false, true)
        t = not state.on and ns.TextOf(fs)
        t = t and ns.Cyr(t) and Lifted(t)
        if t then fs:SetText(t) end
    end
    Font(fs)
end

-- The hover card's labels are bare font strings; it measures them by .words (Theme/Widgets.lua sizeTip).
local function Tip()
    local card = _G.WuberTip
    for _, fs in ipairs(type(card) == "table" and type(card.shown) == "table" and card.shown or {}) do
        Text(fs)
        fs.words = ns.TextOf(fs) or fs.words
    end
end

local function Net(fn)
    local run = ns.Guard(fn)
    return function(fs)
        if busy or state.on and not state.held then return end
        busy = true
        run(fs)
        busy = false
    end
end

ns.FontFollows = Font

local done = false
function ns.NetIn(T)
    if done then return end
    done = true
    for name, fn in pairs({ Fit = Text, SetFont = Font, TipShow = Tip }) do
        if type(T[name]) == "function" then pcall(hooksecurefunc, T, name, Net(fn)) end
    end
end
