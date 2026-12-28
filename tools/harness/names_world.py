"""The small Lua world for UADD/Names.lua and UADD/NameCells.lua (tools/test_names_core.py), made-up names only.

Font.lua, FontObject.lua and FontReadBack.lua load for real, so U.CyrFix, U.CyrUnfix, U.FontStale, U.FontsKept and
U.FontsForced are the shipped ones; under them RESTUB stands in for the client's fonts: "CYR" draws Cyrillic, anything
else boxes. A text with `nofont` takes no font of ours; with `liar` the font call says yes and sets nothing (only a
read back sees it).
The routes (UADD.UALL) answer from NAMES; WAIT says "not now", BOOM throws. Each ask with [ ( | a control code or
an edge space counts in STATS.badask (lesson 25). STEPS(fn, ...) counts Lua VM steps (lesson 22, the cost)."""

WORLD = r'''
UADD = {}
local U = UADD
STATS = { faults = 0, errors = 0, asks = 0, badask = 0, hooks = 0, glue = 0 }
OFF, WAIT, BOOM = {}, {}, { Boom = true, ["Boom Bolt"] = true }
function U.Plain(v) return type(v) == "string" and v or nil end
function U.Secret() return false end                       -- Core.lua's, on a client with no secret values
function U.Yes(v) return v and true or false end
function U.IsSecret() return false end
function U.ReportError() STATS.errors = STATS.errors + 1 end
function U.Fault() STATS.faults = STATS.faults + 1 end
function U.IsTurnedOff(key) return OFF[key] == true end
function U.LabelButton() return nil end
function U.FontRemember() end
function U.FontWatch() end
function U.FontUnwatch() end
function U.BoxWatch() end
U.Glue = { Real = function(_, t) return t end, Busy = function() return false end,
    Watch = function() STATS.glue = STATS.glue + 1 end }
local timers = {}
C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
function TICK() local list = timers timers = {} for _, fn in ipairs(list) do fn() end end
INCOMBAT = false
function U.AfterCombat(fn) if INCOMBAT then STATS.deferred = fn return true end return false end
function U.OnOriginal(fn) STATS.original = fn end
function HOLD(down) U.originalShown = down STATS.original(down) end      -- Original.lua: the flag, then each fn
function hooksecurefunc(t, name, fn)
    STATS.hooks = STATS.hooks + 1
    local old = t[name]
    t[name] = function(self, ...) local r = old(self, ...) fn(self, ...) return r end
end
function FS(text)
    local fs = { text = text, font = "LATIN" }
    function fs:GetText() return self.text end
    function fs:SetText(t) self.text = t end
    function fs:SetFormattedText(f, ...) self.text = string.format(f, ...) end
    function fs:GetFont() return self.font end
    function fs:GetFontObject() return nil end
    function fs:SetFontObject(o) self.font = o end
    function fs:IsVisible() return true end
    function fs:GetParent() return self.parent end
    function fs:GetObjectType() return "FontString" end
    return fs
end
function Button(label)                                   -- its SetText draws into the label: no label SetText
    local b = { label = label }
    label.parent = b
    function b:GetObjectType() return "Button" end
    function b:GetFontString() return self.label end
    function b:SetText(t) self.label.text = t end
    return b
end
NAMES = {
    Item = { ["Gizmo Bolt"] = "Гвинт-штука", ["Wobbly Cog"] = "Хиткий зубець", ["Rusty Key"] = "Іржавий ключ",
        ["Odd Gear II"] = "Дивна шестерня II", ["Half Bad"] = "Пів Bad" },
    Npc = { ["Old Grub"] = "Старий Груб", ["Fizzle - The Brave"] = "Фіззл — Хоробрий" },
    Zone = { ["Fogmarsh"] = "Туманні болота", ["Bleakfen, Upper"] = "Похмурі болота, верхні" },
    Spell = { ["Zap Ray"] = "Промінь удару" },
    Text = { ["Gizmo Bolt"] = "Гвинт-штука" },
    Quest = { ["Lost Socks"] = "Загублені шкарпетки" },
}
local function Route(kind)
    return function(a, b)
        local en = kind == "Quest" and b or a
        STATS.asks = STATS.asks + 1
        if type(en) ~= "string" or en:find("[%[%(|%c]") or en:find("^ ") or en:find(" $") then
            STATS.badask = STATS.badask + 1
        end
        if kind == "Quest" then STATS.questid = a end
        if BOOM[en] then error("boom") end
        if WAIT[en] then return nil, true end
        return NAMES[kind][en]
    end
end
U.UALL = {}
for kind in pairs(NAMES) do U.UALL[kind] = Route(kind) end
function STEPS(fn, ...)
    local n = 0
    debug.sethook(function() n = n + 1 end, "", 1)
    fn(...)
    debug.sethook()
    return n
end
'''

RESTUB = r'''
local U = UADD
U.fontPath = "CYR"                                         -- ours, as U.CyrFontPath found it
function U.IsCyrFont(p) return p == "CYR" end
function U.SaveFont(fs) return { path = fs.font } end
function U.CyrHolds(fs) return fs.font == "CYR" end
function U.CyrOnOwn() return false end
function U.CyrOnLocked(fs)
    if fs.nofont then return false end
    if not fs.liar then fs:SetFontObject("CYR") end
    return true
end
function U.FontBack(fs, was) if not U.FontsKept(fs) then fs:SetFontObject(was.path or "LATIN") end end
'''

# TOC order (UADD/UADD.toc), RESTUB right after the real font files.
FILES = ["HashTwins.lua", "Hash.lua", "FontLocked.lua", "FontObject.lua", "Font.lua", "FontReadBack.lua",
         "RESTUB", "Memo.lua", "CodeText.lua", "Dates.lua", "Shapes.lua", "WalkFrames.lua", "Names.lua", "NameCells.lua"]

# The cost: VM steps of each call (the routes here are stubs; a cached real route adds ~100-150).
COST = r'''
local U = UADD
local res = {}
local function m(name, fn, ...) res[#res + 1] = name .. "=" .. STEPS(fn, ...) end
local L1 = "|cff1eff00|Hitem:4711::::::::60:::::|h[Gizmo Bolt]|h|r"
U.NameText("Gizmo Bolt", "item")
m("memo hit", U.NameText, "Gizmo Bolt", "item")
m("gate Cyrillic", U.NameText, "Old Гвинт", "item")
m("gate no letter", U.NameText, "12:30", "item")
U.NameForget()
m("cold name", U.NameText, "Gizmo Bolt", "item")
m("cold miss", U.NameText, "Nope Thing Here", "item")
m("cold link", U.NameText, L1, "item")
m("cold count", U.NameText, "3x Rusty Key", "item")
m("cold list of 3", U.NameText, "Gizmo Bolt, Wobbly Cog, Rusty Key", "item")
m("cold a - b, 2 kinds", U.NameText, "Old Grub - Fogmarsh", { "npc", "zone" })
local fs = FS("Gizmo Bolt")
U.NameCell(fs, "item", { key = "m" })
U.NameText("Wobbly Cog", "item")
m("cell same text", fs.SetText, fs, "Gizmo Bolt")
m("cell new text, kept answer", fs.SetText, fs, "Wobbly Cog")
U.NameForget()
m("cell new text, cold", fs.SetText, fs, "Rusty Key")
m("cell no name", fs.SetText, fs, "Nope Thing")
m("cell no name again", fs.SetText, fs, "Nope Thing")
return res
'''
