-- Tooltips over LayerSwap's frames (the panel's layer rows, the settings menu, the options window,
-- its minimap button): their lines come from SetText / AddLine with the addon's English. While
-- GameTooltip is owned by one of its frames (Screen.RootSet, up the parent chain), each line we know
-- is set to our words when the tooltip shows, gets UADD's Cyrillic font object (that one line only),
-- and the tooltip is laid out again. The hold key puts the English back on a shown tooltip; the font
-- object goes back exactly when the tooltip is cleared or hidden. Other tooltips are never touched.
-- Nothing is changed in combat.

local _, ns = ...
local T = {}
ns.Tooltip = T

local CYR = "[\208-\210]"
local hooked, guard = false, false
local lines = {}          -- line FontString -> { en = English, uk = ours } on the shown tooltip
local fonts = {}          -- line FontString -> its own font (UADD.SaveFont), saved before ours went on
local tip                 -- GameTooltip

-- A game tooltip line is never given a file by hand (lesson 18 again, lesson 44): UADD's Cyrillic font
-- object goes on with SetFontObject, read back. When it does not take, the line gets its object back and
-- its English again: whole English, never boxes. A line that keeps a file set by hand before us (lesson 44)
-- has no family left to lose: our file goes on by hand (U.CyrOnOwn, read back), and U.FontBack puts that
-- same file back. Never a test of our object's name after U.CyrOnLocked: it gives the line's own object
-- back at once when ours did not take (U.FontUndo; tools/harness/tiphand.py).
local function FontOn(fs, l)
    if not fonts[fs] then
        if UADD.OwnCyr(fs) then return end
        fonts[fs] = UADD.SaveFont(fs)
    end
    if UADD.CyrOnLocked(fs) or UADD.CyrOnOwn(fs, fonts[fs]) then return end
    UADD.FontBack(fs, fonts[fs])
    fonts[fs] = nil
    if l then pcall(fs.SetText, fs, l.en) end
    lines[fs] = nil
end

-- A record goes only once ours is off the line: held, U.FontBack leaves ours (U.FontsKept), and the line's
-- clear or hide after the release must still find its own font (docs/LESSONS5.md, the hold key keeps our font).
local function BackOne(fs, was)
    pcall(UADD.FontBack, fs, was)
    local ok, on = pcall(UADD.FontOursOn, fs)
    if not (ok and on) then fonts[fs] = nil end
end
local function FontsBack()
    for fs, was in pairs(fonts) do BackOne(fs, was) end
end

-- The owner, or one of its parents, is one of LayerSwap's frames.
local function Ours(owner)
    local set, f, CanRead = ns.Screen.RootSet(), owner, UADD.CanRead
    for _ = 1, 30 do
        if not CanRead(f) then return false end
        if set[f] then return true end
        f = f.GetParent and f:GetParent() or nil
    end
    return false
end

local function Layout()
    guard = true
    pcall(tip.Show, tip)
    guard = false
end

local function Each(fn)
    local name = tip:GetName()
    for i = 1, (tip.NumLines and tip:NumLines()) or 0 do
        for _, side in ipairs({ "Left", "Right" }) do
            local fs = rawget(_G, name .. "Text" .. side .. i)
            if type(fs) == "table" and fs.GetText then fn(fs) end
        end
    end
end

-- Our words on every line we know (the tooltip is LayerSwap's and shown).
local function Translate()
    local any = false
    Each(function(fs)
        local t = UADD.Plain(fs:GetText())
        local had = lines[fs]
        if had and t == had.uk then return end
        local en = (had and t == had.en) and had.en or t
        local uk = ns.Words.Text(en)
        if uk then
            fs:SetText(uk)
            lines[fs], any = { en = en, uk = uk }, true
        else
            lines[fs] = nil
            UADD.Missed("layerswap", en, fs)
        end
        local now = UADD.Plain(fs:GetText())
        if now and now:find(CYR) then FontOn(fs, lines[fs]) end
    end)
    return any
end

local function OnShow(self)
    if guard or not ns.WordsWanted() or (InCombatLockdown and InCombatLockdown()) then return end
    if not Ours(self.GetOwner and self:GetOwner()) then return end
    if Translate() then Layout() end
end

-- Every tooltip line back to its own font; what we put in is forgotten (the lines are reused).
function T.Stop()
    if guard then return end
    wipe(lines)
    FontsBack()
end

-- ── The minimap button's tooltip (LibDBIcon) ────────────────────────────────────────────────────
-- LibDBIcon fills its own tooltip (LibDBIconTooltip, one frame lent to every addon's button) through the
-- data object's OnTooltipShow, then shows it. That frame is the library's: no HookScript, no hook on it
-- (lesson 49). The data object's OnTooltipShow is wrapped instead, only while on; our part runs after the
-- addon's, under U.SafeCall, and only on the lines it added: each one ours whole or left English (the
-- layer line glues its name and the host mark with a wide gap: Words.lua's JOINED template, lesson 7).
-- Our font goes on as above (FontOn). A watch every WATCH s while that tooltip is shown and the button
-- still owns it gives each line its own font back once it hides or another owner takes it.
-- Off puts back the function right under ours when ours is on top; a later wrapper is left alone, and ours
-- under it passes every call through (lesson 37). An older LibDBIcon that lends GameTooltip: the Show
-- hook above does it (the button is one of Screen's owners).
local DATA = "LayerSwap"
local WATCH = 0.25
local under = setmetatable({}, { __mode = "k" })   -- our wrapper -> the function right under it
local mini, minifs = {}, {}   -- minimap line -> { en, uk } shown now; lines whose font record may be ours
local mtip, mowner, wobj      -- the tooltip it was given and its owner then; the data object we wrapped
local busy, watching = false, false

local function DataObject()
    local LS = rawget(_G, "LibStub")
    if LS == nil then return nil end
    local ok, LDB = pcall(LS, "LibDataBroker-1.1", true)
    if not ok or type(LDB) ~= "table" or type(LDB.GetDataObjectByName) ~= "function" then return nil end
    local ok2, obj = pcall(LDB.GetDataObjectByName, LDB, DATA)
    return ok2 and type(obj) == "table" and obj or nil
end

-- Each minimap line back to its own font (the caller forces it: a hidden or lent line is not ours to keep).
local function MiniBack()
    for fs in pairs(minifs) do
        if fonts[fs] then BackOne(fs, fonts[fs]) end
        if not fonts[fs] then minifs[fs] = nil end
    end
    wipe(mini)
    if next(minifs) == nil then mtip, mowner = nil, nil end
end

local Watch
local function Look()
    watching = false
    if not mtip then return end
    local ok, still = pcall(function() return mtip:IsShown() and mtip:GetOwner() == mowner end)
    if ok and still then return Watch() end
    UADD.FontsForced(MiniBack)
end
Watch = function()
    if watching or not (C_Timer and C_Timer.After) then return end
    watching = pcall(C_Timer.After, WATCH, function() UADD.SafeCall(Look) end)   -- pending only once taken
end

-- Our words on the lines the addon's OnTooltipShow added (after the first `from`).
local function MiniFill(tt, from)
    if type(tt) ~= "table" or not tt.NumLines or not tt.GetName then return end
    if tt == tip and Ours(tt.GetOwner and tt:GetOwner()) then return end   -- GameTooltip: OnShow does it
    local name = tt:GetName()
    if type(name) ~= "string" then return end
    mtip, mowner = tt, tt.GetOwner and tt:GetOwner()
    for i = (from or 0) + 1, tt:NumLines() or 0 do
        local fs = rawget(_G, name .. "TextLeft" .. i)
        local t = type(fs) == "table" and fs.GetText and UADD.Plain(fs:GetText())
        if t and t ~= DATA and t:find("%a") and not t:find(CYR) then   -- its name stays as it is
            local uk = ns.Words.Text(t)
            if uk then
                fs:SetText(uk)
                mini[fs], minifs[fs] = { en = t, uk = uk }, true
                FontOn(fs, mini[fs])
                if UADD.Plain(fs:GetText()) ~= uk then mini[fs] = nil end
            else
                UADD.Missed("layerswap", t, fs)
            end
        end
    end
    if next(minifs) then Watch() end
end

local function After(tt, from, ok, ...)
    busy = false
    if not ok then error((...), 0) end           -- the addon's own error, as it was
    UADD.SafeCall(MiniFill, tt, from)
    return ...
end

local function Wrapped(fn, tt, ...)
    local base = under[fn]
    if busy or not ns.WordsWanted() or (InCombatLockdown and InCombatLockdown()) then return base(tt, ...) end
    UADD.SafeCall(UADD.FontsForced, MiniBack)    -- the last show's lines: the library cleared them
    local ok, from = pcall(tt.NumLines, tt)
    busy = true
    return After(tt, ok and from or 0, pcall(base, tt, ...))
end

-- Ours on top of the data object's OnTooltipShow (again after another addon let go of its wrapper).
function T.Wrap()
    if not ns.On() then return end
    local obj = DataObject()
    local cur = obj and obj.OnTooltipShow
    if type(cur) ~= "function" or under[cur] then return end
    local fn
    fn = function(tt, ...) return Wrapped(fn, tt, ...) end
    under[fn], wobj = cur, obj
    obj.OnTooltipShow = fn
end

-- Off: the addon's own function back where ours is on top; the minimap lines English and their fonts back.
function T.Unwrap()
    local obj = wobj
    if obj and under[obj.OnTooltipShow] then
        local f = obj.OnTooltipShow
        while under[f] do f = under[f] end
        obj.OnTooltipShow = f
    end
    for fs, l in pairs(mini) do
        if UADD.Plain(fs:GetText()) == l.uk then pcall(fs.SetText, fs, l.en) end
    end
    UADD.FontsForced(MiniBack)
end

-- The hold key on the shown minimap tooltip.
local function MiniSync(show)
    if not mtip or next(mini) == nil then return end
    local ok, vis = pcall(mtip.IsVisible, mtip)
    if not (ok and vis) then return end
    local any = false
    for fs, l in pairs(mini) do
        local t = UADD.Plain(fs:GetText())
        if show and t == l.uk then
            any = pcall(fs.SetText, fs, l.en) or any
        elseif not show and t == l.en and ns.WordsWanted() then
            any = pcall(fs.SetText, fs, l.uk) or any
            FontOn(fs, l)
        end
    end
    if any then guard = true pcall(mtip.Show, mtip) guard = false end
end

-- The hold key on a shown tooltip: English back (show) or our words again.
function T.Sync(show)
    UADD.SafeCall(MiniSync, show)
    if not tip or not tip:IsVisible() or next(lines) == nil and show then return end
    if show then
        guard = true
        for fs, l in pairs(lines) do
            if UADD.Plain(fs:GetText()) == l.uk then pcall(fs.SetText, fs, l.en) end
        end
        guard = false
        FontsBack()
        Layout()
    elseif ns.WordsWanted() and Ours(tip:GetOwner()) then
        if Translate() then Layout() end
    end
end

function T.Install()
    UADD.SafeCall(T.Wrap)
    tip = rawget(_G, "GameTooltip")
    if hooked or type(tip) ~= "table" or not tip.HookScript then return end
    hooked = true
    hooksecurefunc(tip, "Show", function(self) UADD.SafeCall(OnShow, self) end)
    pcall(tip.HookScript, tip, "OnTooltipCleared", function(...) UADD.SafeCall(T.Stop, ...) end)
    tip:HookScript("OnHide", function(...) UADD.SafeCall(T.Stop, ...) end)
end

-- For the checks: tooltip lines in our words, and in our font, now.
function T.Count()
    local n = 0
    for fs, l in pairs(lines) do if UADD.Plain(fs:GetText()) == l.uk then n = n + 1 end end
    local f = 0
    for fs in pairs(fonts) do if UADD.IsCyrFont((fs:GetFont())) then f = f + 1 end end
    return n, f
end
