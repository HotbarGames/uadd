-- UADD - GTFO: the tooltips over its settings pages (its check boxes and sliders). Their tooltip text is a field of
-- the box (.tooltip) that the game's own template shows (GameTooltip:SetText from Blizzard's code, so the call stack
-- never names GTFO and U.TipLines cannot tell them apart). Here the owner decides: while GameTooltip is owned by a
-- frame inside one of its pages (Screen.RootSet, up the parent chain), each line that is a whole text of ours gets
-- our words and UADD's Cyrillic font object (that one line only), and the tooltip is laid out again. The field
-- itself is never written. The same way as UADD_AutoPotion/Tooltip.lua.
--   * Off and the hold key: the English back on a shown tooltip; the font object goes back when the tooltip is
--     cleared or hidden (lesson 18; held: ours stays until then, U.FontsKept). Other tooltips are never touched.
--   * Nothing is changed in combat. Any error leaves the English as it was (each hook under ns.Guard: a pcall that
--     reports and counts, alive after an off for errors, lesson 19).

local _, ns = ...
local U = UADD
local T = {}
ns.Tooltip = T

local CYR = "[\208-\210]"
local hooked, guard = false, false
local lines = {}          -- line FontString -> { en = English, uk = ours } on the shown tooltip
local fonts = {}          -- line FontString -> its own font (U.SaveFont), saved before ours went on
local tip                 -- GameTooltip

-- Our object on the line, read back (lessons 2, 18, 44); it did not take: its own back and the English again.
local function FontOn(fs, l)
    if not fonts[fs] then
        if U.IsCyrFont((fs:GetFont())) then return end
        fonts[fs] = U.SaveFont(fs)
    end
    if U.CyrOnLocked(fs) or U.CyrOnOwn(fs, fonts[fs]) then return end
    U.FontBack(fs, fonts[fs])
    fonts[fs] = nil
    if l then pcall(fs.SetText, fs, l.en) end
    lines[fs] = nil
end

-- A record goes only once ours is off the line (held, U.FontBack leaves ours: the clear after the release finds it).
local function FontsBack()
    for fs, was in pairs(fonts) do
        pcall(U.FontBack, fs, was)
        local ok, on = pcall(U.FontOursOn, fs)
        if not (ok and on) then fonts[fs] = nil end
    end
end

-- Every tooltip of the game passes here (SetText, Show): the cheapest test first (lessons 12, 84). The same owner as
-- last time: its answer again. Then its name: each frame of its pages that has a tooltip is a named "GTFO_..." frame
-- (Classic/GTFO_Classic.lua: its check boxes, buttons and sliders), so an owner of another name or none is never
-- walked. Its pages' roots are kept once both are made (its Special Alerts page can come later).
local NAMEPRE = "GTFO_"
local roots, nroots, lastOwner, lastAns = nil, 0, nil, false

local function Roots()
    if nroots < 2 then
        roots, nroots = ns.Screen.RootSet(), 0
        for _ in pairs(roots) do nroots = nroots + 1 end
        lastOwner = nil
    end
    return roots
end

local function Walk(owner)
    local set, f = Roots(), owner
    for _ = 1, 30 do
        if type(f) ~= "table" then return false end
        if set[f] then return true end
        local ok, p = pcall(function() return f.GetParent and f:GetParent() or nil end)
        f = ok and p or nil
    end
    return false
end

local function Ours(owner)
    if type(owner) ~= "table" then return false end
    if owner == lastOwner and nroots >= 2 then return lastAns end
    local ok, name = pcall(owner.GetName, owner)
    name = ok and U.Plain(name) or nil
    local ans = name ~= nil and name:sub(1, #NAMEPRE) == NAMEPRE and Walk(owner) or false
    lastOwner, lastAns = owner, ans
    return ans
end

local function Layout()
    guard = true
    pcall(tip.Show, tip)
    guard = false
end

local function Each(fn)
    local name = tip:GetName()
    if type(name) ~= "string" then return end
    for i = 1, (tip.NumLines and tip:NumLines()) or 0 do
        for _, side in ipairs({ "Left", "Right" }) do
            local fs = rawget(_G, name .. "Text" .. side .. i)
            if type(fs) == "table" and fs.GetText then fn(fs) end
        end
    end
end

-- Our words on every line we know (the tooltip is over one of its pages, and shown).
local function Translate()
    local any = false
    Each(function(fs)
        local t = U.Plain(fs:GetText())
        local had = lines[fs]
        if had and t == had.uk then return end
        local en = (had and t == had.en) and had.en or t
        local uk = en and ns.Words.Translate(en) or nil
        if uk then
            fs:SetText(uk)
            lines[fs], any = { en = en, uk = uk }, true
        else
            lines[fs] = nil
        end
        local now = U.Plain(fs:GetText())
        if now and now:find(CYR) and lines[fs] then FontOn(fs, lines[fs]) end
    end)
    return any
end

local function OnShow(self)
    if guard or not ns.WordsWanted() or (InCombatLockdown and InCombatLockdown()) then return end
    if not Ours(self.GetOwner and self:GetOwner()) then return end
    if Translate() then Layout() end
end

function T.Stop()
    if guard then return end
    wipe(lines)
    FontsBack()
end

-- The hold key or off on a shown tooltip: English back (show) or our words again.
function T.Sync(show)
    if not tip or not tip:IsVisible() then return end
    if show then
        if next(lines) == nil then return end
        guard = true
        for fs, l in pairs(lines) do
            if U.Plain(fs:GetText()) == l.uk then pcall(fs.SetText, fs, l.en) end
        end
        guard = false
        wipe(lines)
        FontsBack()
        Layout()
    elseif ns.WordsWanted() and Ours(tip:GetOwner()) then
        if Translate() then Layout() end
    end
end

-- Hooks go on only while on (lesson 37); off they find WordsWanted false and only give back.
function T.Install()
    if not ns.On() then return end
    tip = rawget(_G, "GameTooltip")
    if hooked or type(tip) ~= "table" or not tip.HookScript then return end
    hooked = true
    -- ns.Guard, not U.Safe (lesson 19): the hooks that give the English and the font back stay alive after an off
    -- for errors; OnShow asks ns.WordsWanted() (ns.On()) itself.
    local show, stop = ns.Guard(OnShow), ns.Guard(T.Stop)
    hooksecurefunc(tip, "SetText", show)
    hooksecurefunc(tip, "Show", show)
    pcall(tip.HookScript, tip, "OnTooltipCleared", stop)
    pcall(tip.HookScript, tip, "OnHide", stop)
end

-- For the checks: tooltip lines in our words, and in our font, now.
function T.Count()
    local n = 0
    for fs, l in pairs(lines) do if U.Plain(fs:GetText()) == l.uk then n = n + 1 end end
    local f = 0
    for fs in pairs(fonts) do if U.IsCyrFont((fs:GetFont())) then f = f + 1 end end
    return n, f
end
