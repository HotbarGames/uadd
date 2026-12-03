-- A font with Ukrainian letters for our words in TomTom (the same way as the other modules).
--   * TomTom's texts use the game's font objects (Latin letters only on an English client). A FontString that
--     shows Cyrillic gets UADD's Cyrillic file at its size and flags now (UADD/AceFont.lua); shared objects never.
--   * Each FontString is hooked once (SetText, SetFormattedText; a button's own setters too) and decides again on
--     each new text: Cyrillic gets ours, anything else its own font back.
--   * Where: TomTom's frames (arrow, coordinate block, the paste window made late), its settings pages, the game's
--     settings category list, its pop-ups and menus, and the tooltip lines that hold Ukrainian (TomTomTooltip,
--     GameTooltip from TomTom's code or over ours, SettingsTooltip): UADD's font object on, its own when it clears.
--   * The tooltip lines, F.Has and F.Count are in FontTips.lua. Read back: F.Count counts only the FontStrings
--     whose font file really is ours now (lesson 2).
--   * "/uadd tomtom off" puts back exactly what TomTom had. While the hold key is held (U.FontsKept) the English
--     stays in our font and every record stays, for a later off (docs/LESSONS5.md, "the hold key keeps our font").

local _, ns = ...
local U = UADD
local F = {}
ns.Fonts = F

local APP = "TomTom"
local CYR = "[\208-\210]"                      -- the first byte of a Cyrillic letter in UTF-8
local ROOTS = { "TomTomCrazyArrow", "TomTomBlock", "TomTomPaste" }
F.ROOT_NAMES = ROOTS                                  -- for U.MissedModule's roots (the name net)
local LATE = { TomTomPaste = true }             -- made when first opened
local hooked, own, hookedRoot, roots, seen = {}, {}, {}, {}, {}
local tipHooked, menuHooked, popupHooked, frameHooked, panelHooked = false, false, false, false, false
local lateLeft = 1

-- Was this called from TomTom's code? (Our hooks run right after it.)
local function FromTomTom()
    local ok, st = pcall(debugstack, 2, 20, 0)
    return ok and type(st) == "string" and st:find(ns.FROM) ~= nil
end
F.FromTomTom = FromTomTom

-- A text we have Ukrainian for, seen English only for a moment (the arrow's distance drawn before our hook, or
-- again on the hold key's release before TomTom's next draw): not a missed text. Asked only while missed texts
-- are collected; the last answer is kept (the arrow redraws often).
local knownEn, knownYes
local function Known(t)
    if t == knownEn then return knownYes end
    local ok, uk = pcall(ns.Words.Translate, t)
    knownEn, knownYes = t, ok and type(uk) == "string" and uk ~= t
    return knownYes
end
F.Known = Known

local Decide
Decide = function(fs)
    if type(fs) ~= "table" or not fs.GetText then return end
    local t = U.Plain(fs:GetText())
    if ns.On() and t and t:find(CYR) then
        UADD.AceFont.Set(fs, APP, Decide)
    elseif ns.On() then
        UADD.AceFont.Back(fs)                  -- held: our font and its record stay (U.FontsKept)
        if own[fs] and t and ns.WordsWanted() and t:find("%a%a%a") and U.MissedOn() and not Known(t) then
            U.Missed("tomtom", t, fs)
        end
    else
        -- Off: a row that still showed ours at the off kept our font (the font follows the text); TomTom drawing
        -- it English now, also while held, is the rest of that off: its own font back (by its record's object).
        U.FontsForced(UADD.AceFont.Back, fs)
    end
end
F.Decide = Decide                              -- what a hooked SetText runs (the harness times it)

local mine = false                             -- walking one of TomTom's own frames (for U.Missed)

local function HookFs(fs)
    if mine then own[fs] = true end
    if hooked[fs] or U.Locked(fs) then return end   -- a game menu's row: lent out, left unhooked (lesson 38)
    hooked[fs] = true
    hooksecurefunc(fs, "SetText", Decide)
    hooksecurefunc(fs, "SetFormattedText", Decide)
end

local function OnButton(b)
    local fs = b.GetFontString and b:GetFontString()
    if fs then HookFs(fs) Decide(fs) end
end

local function HookButton(b)
    if hooked[b] then return end
    hooked[b] = true
    -- a button draws its new label without the label's SetText; its states' fonts are the core's (ButtonFont.lua)
    for _, m in ipairs({ "SetText", "SetFormattedText" }) do
        if b[m] then hooksecurefunc(b, m, OnButton) end
    end
end

local function Walk(f)
    if seen[f] or type(f) ~= "table" or not f.GetObjectType then return end
    seen[f] = true
    if f.IsProtected and f:IsProtected() then return end
    local kind = f:GetObjectType()
    if kind == "EditBox" then return end                    -- what the player types: never ours
    if kind == "FontString" then HookFs(f) Decide(f) return end
    if (kind == "Button" or kind == "CheckButton") and f.GetFontString then HookButton(f) OnButton(f) end
    if f.GetRegions then
        for _, g in ipairs({ f:GetRegions() }) do
            if g.GetObjectType and g:GetObjectType() == "FontString" then HookFs(g) Decide(g) end
        end
    end
    if f.GetChildren and f:IsVisible() then
        for _, c in ipairs({ f:GetChildren() }) do Walk(c) end
    end
end

-- Our font on every shown text of frame f. isOwn: f is TomTom's (its English left is reported missed).
local function Look(f, isOwn)
    if not ns.On() or type(f) ~= "table" then return end
    wipe(seen)
    mine = isOwn and true or false
    local ok, err = pcall(Walk, f)
    mine = false
    wipe(seen)
    if not ok then error(err, 0) end
end
F.Look = Look
function F.LookOwn(f) return Look(f, true) end

local function OnRoot(f) U.SafeCall(Look, f, true) end

-- A frame of ours (Settings.lua adds its pages): looked at whenever it shows.
function F.AddRoot(f)
    if type(f) ~= "table" then return end
    roots[f] = true
    if not hookedRoot[f] and f.HookScript then
        hookedRoot[f] = true
        f:HookScript("OnShow", OnRoot)
    end
end

local function Collect()
    for _, name in ipairs(ROOTS) do
        local f = rawget(_G, name)
        if type(f) == "table" and f.GetObjectType then
            if LATE[name] and not roots[f] then lateLeft = lateLeft - 1 end
            F.AddRoot(f)
        end
    end
end

-- Is frame f (or one of its parents) ours?
local function Ours(f)
    for _ = 1, 30 do
        if type(f) ~= "table" then return false end
        if roots[f] then return true end
        local n = f.GetName and f:GetName()
        if type(n) == "string" and n:find("^TomTom") then return true end
        f = f.GetParent and f:GetParent()
    end
    return false
end
F.Ours = Ours

-- ── Pop-ups, menus, the settings category list (tooltips: FontTips.lua) ───────────────────────

local function OnMenu(owner)
    if not ns.On() or not (Ours(owner) or FromTomTom()) then return end
    local m = Menu and Menu.GetManager and Menu.GetManager()
    local open = m and m.GetOpenMenu and m:GetOpenMenu()
    if open then U.SafeCall(Look, open) end
end

local function OnPopup(which)
    if not ns.On() or not ns.Popups.Ours(which) then return end
    for i = 1, (STATICPOPUP_NUMDIALOGS or 4) do
        local d = _G["StaticPopup" .. i]
        if d and d.IsShown and d:IsShown() and d.which == which then U.SafeCall(Look, d) end
    end
end

-- The game's settings window: the left list holds our page names.
local function OnPanel()
    local p = rawget(_G, "SettingsPanel")
    local list = p and p.CategoryList
    if list and list.IsVisible and list:IsVisible() then U.SafeCall(Look, list) end
end

function F.Install()
    Collect()
    if not tipHooked then
        tipHooked = true
        local tt = rawget(_G, "TomTomTooltip")
        if tt then F.HookTip(tt, true) end
        if GameTooltip then F.HookTip(GameTooltip, false) end
        local st = rawget(_G, "SettingsTooltip")
        if st then F.HookTip(st, false) end
    end
    if not menuHooked and MenuUtil and type(MenuUtil.CreateContextMenu) == "function" then
        menuHooked = true
        hooksecurefunc(MenuUtil, "CreateContextMenu", function(owner) U.SafeCall(OnMenu, owner) end)
    end
    if not popupHooked and type(StaticPopup_Show) == "function" then
        popupHooked = true
        hooksecurefunc("StaticPopup_Show", function(which) U.SafeCall(OnPopup, which) end)
    end
    -- A window TomTom makes late (the paste window): found by its name when it is made.
    if not frameHooked and lateLeft > 0 then
        frameHooked = true
        U.OnNewFrame(function(_, name)                -- the core hook, under U.SafeCall (lesson 35)
            if lateLeft > 0 and type(name) == "string" and LATE[name] then
                C_Timer.After(0, function() U.SafeCall(Collect) U.SafeCall(F.Scan) end)
            end
        end)
    end
    local p = rawget(_G, "SettingsPanel")
    if not panelHooked and p and p.HookScript then
        panelHooked = true
        p:HookScript("OnShow", function() C_Timer.After(0, OnPanel) end)
        if type(p.SelectCategory) == "function" then hooksecurefunc(p, "SelectCategory", OnPanel) end
    end
end

-- Our font on every shown text of the shown frames of ours.
function F.Scan()
    if not ns.On() then return end
    Collect()
    for f in pairs(roots) do
        if f.IsVisible and f:IsVisible() then U.SafeCall(Look, f, true) end
    end
end

-- Decide again for every FontString hooked so far (after the words changed: hold key, on, off).
function F.Sync()
    for fs in pairs(hooked) do
        if fs.GetObjectType and fs:GetObjectType() == "FontString" then U.SafeCall(Decide, fs) end
    end
end

function F.Restore()                           -- every font back as TomTom had it
    UADD.AceFont.Stop(APP)
    F.TipBack()                                -- FontTips.lua
end
