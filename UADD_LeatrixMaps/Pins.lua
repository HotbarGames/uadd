-- UADD - Leatrix Maps: its map pins' tooltips and the discovery area label under the pointer, on screen.
--
-- Leatrix Maps fills three tooltips of its own (the pin, dungeon and discovery tooltips: fixed global names) and one
-- label on the World Map (no name: found by its place and shape). We never touch its data (its L, the pin tables, the
-- dungeon map lists, the map link prefixes: it compares them). After it fills and shows a tooltip, each drawn line
-- (TextLeftN / TextRightN) is swapped, whole, for ours (lead decision 5); PinText.lua says which lines are ours.
-- English on purpose: the World Map's zone label with its levels (ClassicUA and UALL Forever write it each frame,
-- lesson 28), anything in combat (lesson 36).
-- Fonts: the tooltip and label fonts have no Cyrillic in Forever, so each swapped line gets ours by U.CyrFix and its
-- own back by U.CyrUnfix (lessons 18, 32, 45); held: the font stays (lesson 48), off: forced back.

local _, ns = ...
local U = UADD
local find = string.find

local Pins = {}
ns.Pins = Pins

local KEY = "lm"
local CYR = "[\208\209]"
local MAXLINE, MAXLINES = 300, 40
local TIPS = { "LeaMapsPOITooltip", "LeaMapsDungeonTooltip", "LeaMapsDiscoveryTooltip" }
local SIDES = { "TextLeft", "TextRight" }

local active = false            -- On has run and Off has not
local busy = false              -- our own SetText / Show is running: the hooks skip it
local hookedTip, hookedMap, hoverFs = {}, false, nil
local kept = setmetatable({}, { __mode = "k" })   -- fs -> its own font (U.CyrFix)
local st = setmetatable({}, { __mode = "k" })     -- fs -> { en, uk, tip }: the last English and ours on it

local function InCombat() return type(InCombatLockdown) == "function" and InCombatLockdown() end
local function Wanted() return active and type(ns.WordsWanted) == "function" and ns.WordsWanted() == true end
local function Text() return ns.PinText end

-- Not U.Safe (lesson 19): a path that puts the English back runs after an off for errors too.
local function Guard(fn)
    return function(...)
        local ok, err = pcall(fn, ...)
        if ok then return end
        err = tostring(err)
        pcall(U.ReportError, err)
        if type(U.Fault) == "function" then pcall(U.Fault, KEY, err) end
    end
end

local function SetRaw(fs, text)
    busy = true
    local ok = pcall(fs.SetText, fs, text)
    busy = false
    return ok
end

-- Ours on fs, in a font with Cyrillic, read back; else its English and its own font (lesson 46).
local function Put(fs, en, uk, tip)
    if not U.CyrFix(fs, kept) then return false end
    local ok = SetRaw(fs, uk)
    if ok and U.Plain(fs:GetText()) == uk then
        st[fs] = { en = en, uk = uk, tip = tip }
        return true
    end
    SetRaw(fs, en)
    pcall(U.FontsForced, U.CyrUnfix, fs, kept)
    return false
end

-- Its English back, only while the text is still ours (lesson 23); then its own font (held: ours stays). The record
-- goes only once ours is off the line (lessons 45, 48): held, it stays, so a later give-back still has it.
local function Give(fs)
    local s = st[fs]
    if not s then return end
    if U.Plain(fs:GetText()) == s.uk then SetRaw(fs, s.en) end
    U.CyrUnfix(fs, kept)
    local ok, on = pcall(U.FontOursOn, fs)
    if not (ok and on) then st[fs] = nil end
end

local function Resize(tip)
    if not tip or not tip:IsShown() then return end
    busy = true
    pcall(tip.Show, tip)
    busy = false
end

-- After the addon filled and showed a tooltip: each drawn line we know.
local function Swap(tip)
    local P = Text()
    if busy or not P or not Wanted() or InCombat() then return end
    local name = tip:GetName()
    local n = tip:NumLines()
    if type(name) ~= "string" or type(n) ~= "number" or n < 1 then return end
    if n > MAXLINES then n = MAXLINES end
    local changed = false
    for i = 1, n do
        for _, side in ipairs(SIDES) do
            local fs = rawget(_G, name .. side .. i)
            if type(fs) == "table" and fs:IsShown() then
                local t = U.Plain(fs:GetText())
                if t and t ~= "" and #t <= MAXLINE and find(t, "%a") and not find(t, CYR) then
                    local uk = P.Tip(t)
                    if uk and Put(fs, t, uk, tip) then changed = true end
                end
            end
        end
    end
    if changed then Resize(tip) end
end

-- The tooltip is cleared for its next fill: our lines are the game's again.
local function Clear(tip)
    for fs, s in pairs(st) do
        if s.tip == tip then U.FontsForced(Give, fs) end
    end
end

-- The label's text was set (only when the area or its state changes): ours if we know it.
local function OnLabelSet(fs)
    local P = Text()
    if busy or not P or not Wanted() or InCombat() then return end
    local t = U.Plain(fs:GetText())
    if not t or t == "" or #t > MAXLINE or find(t, CYR) then return end
    local s = st[fs]
    local uk
    if s and s.en == t then uk = s.uk else uk = P.Label(t) end   -- lesson 12: the last English and ours
    if uk then Put(fs, t, uk, nil) end
end

-- The label: an unnamed child of the map's scroll frame with a text and a backdrop, no mouse.
local function FindLabel()
    if hoverFs or InCombat() then return end
    local sc = WorldMapFrame and WorldMapFrame.ScrollContainer
    if type(sc) ~= "table" then return end
    for _, c in ipairs(U.Children(sc)) do
        local fs, bg = rawget(c, "text"), rawget(c, "bg")
        if type(fs) == "table" and type(bg) == "table" and not c:GetName() and not c:IsMouseEnabled()
            and fs.GetObjectType and fs:GetObjectType() == "FontString"
            and bg.GetObjectType and bg:GetObjectType() == "Texture" then
            hoverFs = fs
            hooksecurefunc(fs, "SetText", Guard(OnLabelSet))
            return
        end
    end
end

local function Install()
    for _, name in ipairs(TIPS) do
        local tip = rawget(_G, name)
        if type(tip) == "table" and not hookedTip[tip] and type(tip.Show) == "function" then
            hookedTip[tip] = true
            hooksecurefunc(tip, "Show", Guard(Swap))
            U.HookScript(tip, "OnTooltipCleared", Guard(Clear))
        end
    end
    FindLabel()
end

-- Everything shown now: ours again (on, the key let go).
local function Again()
    if not Wanted() or InCombat() then return end
    for _, name in ipairs(TIPS) do
        local tip = rawget(_G, name)
        if type(tip) == "table" and hookedTip[tip] and tip:IsShown() then Swap(tip) end
    end
    if hoverFs and hoverFs:IsShown() then OnLabelSet(hoverFs) end
end

-- Every line of ours: its English back (`force`: its own font too, also while held).
local function Back(force)
    local tips = {}
    for fs, s in pairs(st) do
        if force then U.FontsForced(Give, fs) else Give(fs) end
        if s.tip then tips[s.tip] = true end
    end
    for tip in pairs(tips) do Resize(tip) end
end

-- Installs only while on (lesson 37); the hooks stay, each one asks `active` and ns.WordsWanted() first. The
-- tooltips and the label may be made after us: looked for again on each show of the map and once a second later.
-- Every hook is a Guard, not U.Safe (lesson 19): U.Safe stays dead after an off for errors, and these must work
-- again after "on".
function Pins.On()
    if type(ns.On) == "function" and not ns.On() then return end
    active = true
    U.SafeCall(Install)
    if not hookedMap and type(WorldMapFrame) == "table" then
        hookedMap = true
        U.HookScript(WorldMapFrame, "OnShow", Guard(function()
            if active then Install() end
        end))
    end
    if C_Timer and C_Timer.After then
        C_Timer.After(1, Guard(function() if active then Install() Again() end end))
    end
    U.SafeCall(Again)
end

-- Off or held by the module: the English back where it is still ours; the fonts too, but not while held (lesson 48).
function Pins.Off()
    active = false
    Guard(Back)(U.originalShown ~= true)
    local P = Text()
    if P then pcall(P.Wipe) end
end

-- The hold key: English while held (our font stays, lesson 48), ours again when let go.
if U.OnOriginal then
    U.OnOriginal(Guard(function()
        if not active then return end
        if U.originalShown then Back(false) else Again() end
    end), "Leatrix Maps pins")
end

-- For the checks (tools/harness).
function Pins.Count() local n = 0 for _ in pairs(st) do n = n + 1 end return n end
