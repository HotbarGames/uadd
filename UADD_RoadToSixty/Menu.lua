-- UADD - Road to Sixty: the rows of its map's replay menu (alone, or together by real or played time). The menu is
-- the game's own (MenuUtil.CreateContextMenu, Blizzard_Menu): the window walk never sees its rows, and the menu lends
-- them out locked (docs/LESSONS3.md lesson 38: never SetFont on one). The addon gives it no tag, so it is known by
-- its rows: every row one of its three modes (hashes), at most MAXROWS rows, one of them a timed mode.
--   * Every menu is built by Menu.PopulateDescription: a post-hook there adds our initializer to each such row. The
--     row's own initializer has set its English by then, and the menu measures its width only after them all, so
--     our longer words fit. Ours only in our font: U.CyrOnLocked, read back; else the row keeps its English.
--   * Held key: a shown row of ours shows its English (in our font) and ours again on release, only while our font
--     is still on it. Off: its English back. Text only, so safe in combat.
-- Any error leaves the English as it was.

local _, ns = ...
local U = UADD

local Mn = {}
ns.Menu = Mn

local KEY = "rts"
local SOLO = "Code.7c8c7982"
local ROWS = { [SOLO] = true, ["Code.a122cfd8"] = true, ["Code.4c49d02a"] = true }
local MAXROWS = 4

local hooked, drawn = false, 0
local shown = setmetatable({}, { __mode = "k" })      -- a row's FontString -> { en, uk }, for the open menu only

local function GetText(d)
    if MenuUtil and type(MenuUtil.GetElementText) == "function" then
        local ok, t = pcall(MenuUtil.GetElementText, d)
        if ok then return t end
    end
    return type(d) == "table" and rawget(d, "text") or nil
end

local function Put(fs, t)
    if type(fs.SetTextToFit) == "function" then fs:SetTextToFit(t) else fs:SetText(t) end
end

local function Cyr(t) return type(t) == "string" and t:find("[\208\209][\128-\191]") ~= nil end
local function CyrFont(fs) return U.IsCyrFont((fs:GetFont())) end

-- One drawn row: our font first, read back, then our word.
local function Draw(button, en, uk)
    local fs = type(button) == "table" and button.fontString or nil
    if type(fs) ~= "table" then return end
    local ok, took = pcall(U.CyrOnLocked, fs)
    if not (ok and took and CyrFont(fs)) then return end      -- no Cyrillic font: the row's English
    Put(fs, uk)
    if U.Plain(fs:GetText()) ~= uk then return Put(fs, en) end  -- not ours as read back: whole English
    shown[fs] = { en, uk }
    drawn = drawn + 1
end

-- Our initializer: after the row's own, before the menu measures its width. An error counts and the row shows its
-- English (never our word in a font without our letters).
local function Drawer(en, uk)
    return function(button)
        local ok, err = pcall(Draw, button, en, uk)
        if ok then return end
        pcall(U.ReportError, tostring(err))
        if U.Fault then pcall(U.Fault, KEY, tostring(err)) end
        pcall(function()
            local fs = button.fontString
            if Cyr(U.Plain(fs:GetText())) and not CyrFont(fs) then Put(fs, en) end
        end)
    end
end

-- The post-hook: cheap first (lesson 12): the first row that is not one of the three modes ends it.
local function OnMenu(_, _, root)
    if not ns.WordsWanted() or type(root) ~= "table" or type(root.EnumerateElementDescriptions) ~= "function" then
        return
    end
    local rows, n, timed = {}, 0, false
    for _, d in root:EnumerateElementDescriptions() do
        n = n + 1
        if n > MAXROWS then return end
        local t = U.Plain(GetText(d))
        local h = t and U.Hash(t)
        local k = h and ("Code." .. h)
        if not (k and ROWS[k]) or type(d) ~= "table" or type(d.AddInitializer) ~= "function" then return end
        if k ~= SOLO then timed = true end
        rows[n] = { d, t }
    end
    if not timed then return end
    for fs in pairs(shown) do shown[fs] = nil end          -- a new menu: the old one's rows went back to the pool
    for i = 1, n do
        local d, en = rows[i][1], rows[i][2]
        local uk = ns.Words.Translate(en)
        if uk then d:AddInitializer(Drawer(en, uk)) end
    end
end

-- Only while ns.On() (Module.lua's Begin); once. The hook stays (hooksecurefunc); off, it does nothing.
function Mn.Install()
    if hooked or not ns.On() or type(Menu) ~= "table" or type(Menu.PopulateDescription) ~= "function"
        or type(hooksecurefunc) ~= "function" then
        return
    end
    hooked = true
    hooksecurefunc(Menu, "PopulateDescription", ns.Guard(OnMenu))
end

-- The hold key and off: a shown row of ours shows its English; ours again only while wanted and our font is on.
function Mn.Sync()
    local want = ns.WordsWanted()
    for fs, r in pairs(shown) do
        local ok = pcall(function()
            local t = U.Plain(fs:GetText())
            if want and t == r[1] and CyrFont(fs) then Put(fs, r[2])
            elseif not want and t == r[2] then Put(fs, r[1]) end
        end)
        if not ok then shown[fs] = nil end
    end
end

function Mn.Remove()
    Mn.Sync()
    for fs in pairs(shown) do shown[fs] = nil end
end

function Mn.Count() return drawn end
