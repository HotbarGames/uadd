-- A font with Ukrainian letters for our words in RareScanner (lesson 2).
--   * Its texts use the game's font objects (Latin letters only on an English client). A FontString
--     that shows Cyrillic gets UADD's Cyrillic font object (or, where that does not take, its file at the
--     label's own size), on that one FontString; its settings pages go through UADD/AceFont.lua. Shared
--     font objects are never changed.
--   * Each FontString is hooked once (SetText, SetFormattedText) and decides again on each new text: Cyrillic
--     gets ours, anything else its own font back (a rare's name: Names.lua, Explorer.lua first). Held (U.FontsKept) the
--     English stays in our font, the record too; off (in U.FontsForced) gives its own back (LESSONS5.md).
--   * Where: its settings pages (AceFont.Register per app), the page names in the game's settings list, its own
--     frames (the scanner button, the explorer, the export window made late, its named tooltips; looked at when
--     they show), its pop-ups (when spawned) and its LibQTip tooltips. Only RareScanner's own frames and library
--     copies are hooked: nothing game-wide (lesson 12).
--   * Read back: F.Count counts only FontStrings whose font file really is ours now.

local _, ns = ...
local U = UADD
local F = { Typed = setmetatable({}, { __mode = "k" }) }       -- Typed: labels of the player's text (Window.lua), as typed
ns.Fonts = F

local APP = "RareScanner"
local PREFIX = "^RareScanner"
local CYR = "[\208-\210]"                      -- the first byte of a Cyrillic letter in UTF-8
local ROOTS = { "RARESCANNER_BUTTON", "RSExplorerFrame", "RareScannerTelemetryExportFrame",
    "RSButtonTooltip", "LootBarToolTip", "RSMapItemToolTip", "RSMapInfoToolTip", "ExplorerTooltip",
    "RareScanner_AddonCompartimentTooltip" }
F.ROOT_NAMES = ROOTS                                  -- for U.MissedModule's roots (the name net)
local hooked, hookedRoot, seen, registered = {}, {}, {}, {}
local dialogHooked, qtipHooked, panelHooked = false, false, false

-- Its own frames' labels (lesson 44): UADD's Cyrillic font object first; where it does not take (a file set by hand),
-- the Cyrillic file by hand at its own size (U.CyrOnOwn). U.FontBack with that record puts its object back, its file
-- only when we set one by hand. Saved before ours goes on, never while ours is on (lesson 32); read back (lesson 2).
local own, fontHooked = {}, {}                 -- FontString -> its own font (U.SaveFont); hooked once
local busy = false                             -- up while we set a font ourselves
local Decide

local function OnFont(fs)                      -- a font set by someone else: theirs now, decide again
    if busy then return end
    own[fs] = nil
    if not (InCombatLockdown and InCombatLockdown()) then U.SafeCall(Decide, fs) end
end

local function FontOn(fs)
    if U.Locked(fs) or not fs.GetFont then return end
    if not fontHooked[fs] then
        fontHooked[fs] = true
        hooksecurefunc(fs, "SetFont", OnFont)
        hooksecurefunc(fs, "SetFontObject", OnFont)
        if U.GuardWatch then U.GuardWatch(fs) end
    end
    local p = fs:GetFont()
    if not p or U.OwnCyr(fs) then return end        -- ours already, or a font with our letters
    local was = U.SaveFont(fs)
    own[fs] = was
    busy = true
    local ok, took = pcall(function() return U.CyrOnLocked(fs) or U.CyrOnOwn(fs, was) end)
    if not (ok and took) then
        pcall(U.FontsForced, U.FontBack, fs, was)   -- no font took: whole English font, also while held
        own[fs] = nil
    end
    busy = false
end

local function FontOff(fs)
    local was = own[fs]
    if not was then return end
    own[fs] = nil
    busy = true
    pcall(U.FontBack, fs, was)
    busy = false
    -- The font follows the text: U.FontBack keeps ours while the label shows Cyrillic, and while held (U.FontsKept),
    -- so keep the record; its own font goes back on the next Decide once English and the key up, or on off (Forced).
    local ok, p = pcall(fs.GetFont, fs)
    if ok and p and U.IsCyrFont(p) then own[fs] = was end
end

Decide = function(fs)
    if type(fs) ~= "table" or not fs.GetText then return end
    local t = U.Plain(fs:GetText())
    if t and ns.Names.Swap(fs, t) then return end            -- a rare's name: ours went in, its SetText decided
    if t and ns.Explorer.Swap(fs, t) then return end         -- an Explorer row's name (Explorer.lua), the same way
    if ns.On() and t and t:find(CYR) then FontOn(fs) else FontOff(fs) end
end
F.Decide = Decide

local function HookFs(fs)
    if not hooked[fs] then
        hooked[fs] = true
        hooksecurefunc(fs, "SetText", Decide)
        hooksecurefunc(fs, "SetFormattedText", Decide)
    end
    Decide(fs)
end
F.Hook = HookFs                                -- Names.lua: its LibQTip cells, as the library makes them

-- Every FontString of frame f and its shown children. Fonts only: protected frames are walked too
-- (the scanner button is secure), but nothing on them is called but GetRegions and GetChildren.
local function Walk(f)
    if seen[f] or type(f) ~= "table" or not f.GetObjectType then return end
    seen[f] = true
    local kind = f:GetObjectType()
    if kind == "EditBox" then return end                    -- what the player types: never ours
    if kind == "FontString" then return HookFs(f) end
    if f.GetFontString then
        local fs = f:GetFontString()
        if fs then HookFs(fs) end
    end
    if f.GetRegions then
        for _, g in ipairs(U.Regions(f)) do
            if g.GetObjectType and g:GetObjectType() == "FontString" then HookFs(g) end
        end
    end
    if f.GetChildren and f:IsVisible() then
        for _, c in ipairs(U.Children(f)) do Walk(c) end
    end
end

local function Look(f)
    if not ns.On() or type(f) ~= "table" then return end
    wipe(seen)
    local ok, err = pcall(Walk, f)
    wipe(seen)
    if not ok then error(err, 0) end
end
F.Look = Look
local function OnRoot(f) U.SafeCall(Look, f) end

local function AddRoot(f)          -- refused or failed: false, a root F.Scan looks at, never tried again
    if type(f) ~= "table" or hookedRoot[f] ~= nil then return end
    hookedRoot[f] = U.HookScript(f, "OnShow", OnRoot) or false
end

-- Its LibQTip tooltips (map pins) refuse HookScript and report it (lesson 49): the library's Acquire is hooked. A tooltip
-- is looked at next frame while lent under its last key (a pooled one may be lent again in that frame); not shown yet:
-- again, up to 3 times. SetText hooks (cells: from their making, Names.lua) see later changes; F.Scan the shown ones.
local tips, pending = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })

local function TipNow(tip)                                  -- true: looked at; false: lent, not shown; nil: gone
    if tips[tip] == nil or tip.key ~= tips[tip] then return nil end
    if not (tip.IsVisible and tip:IsVisible()) then return false end
    Look(tip) return true
end

local function Queue(tip, tries, wait)
    if pending[tip] then return end
    C_Timer.After(wait, function()
        pending[tip] = nil local ok, r = U.SafeCall(TipNow, tip)
        if ok and r == false and tries > 0 then U.SafeCall(Queue, tip, tries - 1, 0.1) end
    end)
    pending[tip] = true                                     -- only once After took it: a throw never blocks it
end

local function Acquired(qt, key)
    local tip = key ~= nil and type(qt.activeTooltips) == "table" and qt.activeTooltips[key]
    if type(tip) ~= "table" then return end                 -- off: kept for F.Scan; Look waits for on
    tips[tip] = key
    Queue(tip, 3, 0)
end

local function Collect()
    for _, name in ipairs(ROOTS) do AddRoot(rawget(_G, name)) end
    local reg = LibStub and LibStub("AceConfigRegistry-3.0", true)
    for app in pairs(reg and type(reg.tables) == "table" and reg.tables or {}) do
        if type(app) == "string" and app:find(PREFIX) and not registered[app] then
            registered[app] = true
            UADD.AceFont.Register(app, ns.On)
        end
    end
end

local function OnPanel()
    local p = rawget(_G, "SettingsPanel")
    local list = p and p.CategoryList
    if list and list.IsVisible and list:IsVisible() then U.SafeCall(Look, list) end
end

function F.Install()
    Collect()
    local dlg = LibStub and LibStub("LibDialog-1.0RS", true)
    if not dialogHooked and dlg and type(dlg.Spawn) == "function" then
        dialogHooked = true
        hooksecurefunc(dlg, "Spawn", function()
            for _, d in ipairs(type(dlg.active_dialogs) == "table" and dlg.active_dialogs or {}) do OnRoot(d) end
        end)
    end
    local qt = LibStub and LibStub("LibQTip-1.0RS", true)
    if not qtipHooked and qt and type(qt.Acquire) == "function" then
        qtipHooked = true
        hooksecurefunc(qt, "Acquire", function(_, key) U.SafeCall(Acquired, qt, key) end)   -- lesson 49
    end
    local p = rawget(_G, "SettingsPanel")
    if not panelHooked and p and p.HookScript then
        panelHooked = true
        p:HookScript("OnShow", function() C_Timer.After(0, OnPanel) end)
        if type(p.SelectCategory) == "function" then hooksecurefunc(p, "SelectCategory", OnPanel) end
    end
end

-- Our font on every shown text of its shown frames (the export window is found once it exists).
function F.Scan()
    if not ns.On() then return end
    Collect()
    for f in pairs(hookedRoot) do
        if f.IsVisible and f:IsVisible() then U.SafeCall(Look, f) end
    end
    for tip in pairs(tips) do U.SafeCall(TipNow, tip) end   -- lent and shown ones only
end

-- A label it drew once with our whole text (a pop-up, the explorer's notice): held or off, its English back (only while
-- it shows exactly ours, lesson 23), ours after. Our number-only templates (wanted countdown) flip too (lesson 15).
local flipped = setmetatable({}, { __mode = "k" })   -- FontString -> { English, ours, template key }

-- The numbers that fill template `tpl` (only %d slots) to make `t`, or nil. One anchored pattern, no `.-`.
local function Nums(tpl, t)
    if type(tpl) ~= "string" or type(t) ~= "string" or not t:find("%d") then return nil end
    local parts, i = {}, 1
    while true do
        local a = tpl:find("%d", i, true)
        if not a then break end
        parts[#parts + 1], i = tpl:sub(i, a - 1), a + 2
    end
    if #parts == 0 then return nil end
    parts[#parts + 1] = tpl:sub(i)
    for n, p in ipairs(parts) do
        if p:find("%", 1, true) then return nil end    -- another slot kind or a %%: not this way
        parts[n] = (p:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"))
    end
    local got = { t:match("^" .. table.concat(parts, "(%-?%d+)") .. "$") }
    if #got ~= #parts - 1 then return nil end
    for n, v in ipairs(got) do got[n] = tonumber(v) end
    return got
end

-- `t` drawn from one of our number templates: (key, its numbers) by the text in `side` ("uk" or "en").
local function Template(t, side, only)
    for key in pairs(only and { [only] = true } or ns.Templates or {}) do
        local nums = Nums(side == "uk" and ns.AL[key] or ns.English(key), t)
        if nums then return key, nums end
    end
end

local function Flip(wanted)
    if wanted then
        for fs, p in pairs(flipped) do
            flipped[fs] = nil
            local t = fs:GetText()
            if t == p[1] then
                fs:SetText(p[2])
            elseif p[3] and (ns.Templates or {})[p[3]] then      -- drawn again in English while held
                local key, nums = Template(t, "en", p[3])
                if key then fs:SetText(ns.AL[key]:format(unpack(nums))) end
            end
        end
        return
    end
    local back = {}
    for en, uk in pairs(ns.Reverse or {}) do back[uk] = back[uk] == nil and en end   -- 2 English: false, never a guess
    for fs in pairs(own) do
        local t = not F.Typed[fs] and fs:GetText()
        local en = t and back[t]
        if en then
            flipped[fs] = { en, t }
            fs:SetText(en)
        elseif t then
            local key, nums = Template(t, "uk")
            local ok, line = pcall(string.format, key and ns.English(key) or "", unpack(nums or {}))
            if key and ok then
                flipped[fs] = { line, t, key }
                fs:SetText(line)
            end
        end
    end
end

-- Decide again for every FontString hooked so far (after the words changed: hold key, on, off).
function F.Sync()
    U.SafeCall(ns.Names.Back)                       -- held or off: a rare's name line English again
    U.SafeCall(ns.Explorer.Sync)                    -- Explorer rows' names English again (held, off), the game's words
    U.SafeCall(Flip, ns.WordsWanted())              -- after them: they know their English by the label, Flip by its words
    for fs in pairs(hooked) do U.SafeCall(Decide, fs) end
    if ns.On() then U.SafeCall(F.Scan) end
end

-- Every font back as RareScanner had it.
function F.Restore()
    local list = {}
    for fs in pairs(own) do list[#list + 1] = fs end
    for _, fs in ipairs(list) do FontOff(fs) end
    UADD.AceFont.Stop(APP)                          -- its settings pages (AceFont.Register)
end

-- For the checks: does fs still have a record of its own font (ours on it, its own kept for later)?
function F.Has(fs) return own[fs] ~= nil or UADD.AceFont.Original(fs) ~= nil end

-- FontStrings in our font now, read back from the game.
function F.Count()
    local n = UADD.AceFont.Count(APP)
    for fs in pairs(own) do if U.IsCyrFont((fs:GetFont())) then n = n + 1 end end
    return n
end
