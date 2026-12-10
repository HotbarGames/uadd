-- UADD - EllesmereUI: the texts it drew already, when the words change under them. Its own calls (Engine.lua) give
-- each new draw the right words; this walker fixes what it drew before, without a redraw of its own:
--   * the hold key and off: the English back on each text that still shows ours (lesson 23), at once;
--   * release and on again: ours back on each text we turned English (or an English line ours replaced before).
-- Engine knows each line of ours it gave out and its English (a bounded memo, Lf's filled lines too).
-- Off: English first, then the addon's own font (Module's End, lesson 45). A line that still shows our words and
-- cannot be put back (the memo forgot it) keeps UADD's Cyrillic font on that one line (U.CyrFix): never boxes.
-- A window it draws once (its setup wizard, its popups) and drew in English while ours were off gets our word for its
-- exact key on the next walk; the walk runs again when our font goes in (Fonts.lua). Its refresh re-fonts no drawn
-- string, so ours goes on a line only in a font with our letters: UADD's on that line first (U.CyrFix), else English.
-- Which frames: its named frames (the name starts with "EllesmereUI" or "EUI": read once at the first walk, then each new one
-- by U.OnNewFrame), each walked down through U.Regions / U.Children only, counts first, each call under a pcall
-- (lesson 73). A hidden frame is skipped and walked when it shows (lesson 48). Never in a fight (lesson 36): the walk
-- waits for its end and then does the last state once. Text boxes are never touched (the player's own text).
-- No English of EllesmereUI is stored here.

local _, ns = ...
local U = UADD

local S = {}
ns.Screen = S

local PREFIXES = { "^EllesmereUI", "^EUI" }             -- its frames; its popups and setup wizard (lesson 15 again)
local CYR = "[\208-\210][\128-\191]"
local DEPTH, MAX, MAXROOTS = 14, 4000, 2000

local roots, nroots, scanned = {}, 0, false               -- name -> true
local swapped = setmetatable({}, { __mode = "k" })       -- fs -> { English, ours }: turned English by us
local kept = setmetatable({}, { __mode = "k" })          -- fs -> its own font (U.CyrFix): our line left on it
local hooked = setmetatable({}, { __mode = "k" })        -- frames with our OnShow walk
local waiting = false

local function Fault(err)
    err = tostring(err)
    pcall(U.ReportError, err)
    if type(U.Fault) == "function" then pcall(U.Fault, "eui", err) end
end

local function Its(name)
    for i = 1, #PREFIXES do
        if name:find(PREFIXES[i]) then return true end
    end
    return false
end

local function AddRoot(name)
    if roots[name] or nroots >= MAXROOTS then return end
    roots[name], nroots = true, nroots + 1
end

-- Its frames made before ours loaded: their names, read once from the globals (a cheap prefix test per name).
local function Scan()
    if scanned then return end
    scanned = true
    for k, v in pairs(_G) do
        if type(k) == "string" and type(v) == "table" and Its(k) then AddRoot(k) end
    end
end

local function Fighting() return type(InCombatLockdown) == "function" and InCombatLockdown() end

-- "ours": ours on; "back": the English (held, or off); "off": the English, and a line left Cyrillic keeps our font.
local function Mode()
    if not ns.On() then return "off" end
    if not ns.WordsWanted() or not (ns.Fonts and ns.Fonts.Live()) then return "back" end
    return "ours"
end

-- A font with our letters on the line before ours goes on it (lesson 45 again): its refresh re-fonts no drawn string,
-- so a window drawn before our font was in keeps its Latin face. Our font on this line only (U.CyrFix, its own kept
-- for off); none took: false, the English stays.
local function CyrOn(fs)
    local ok, p = pcall(fs.GetFont, fs)
    if ok and U.IsCyrFont(p) then return true end
    local okF, took = pcall(U.CyrFix, fs, kept)
    return okF and took == true
end

local function Text(fs, mode, E)
    if type(fs.GetText) ~= "function" or type(fs.SetText) ~= "function" then return end
    -- its quest tracker's header and lines: Tracker.lua's, by structure (hooked or not yet), never ours here
    if ns.Tracker and (ns.Tracker.Owns(fs) or ns.Tracker.Is(fs)) then return end
    local ok, t = pcall(fs.GetText, fs)
    t = ok and U.Plain(t)                        -- the secret test first: a compare on a secret text throws (lesson 35)
    if not t or t == "" then return end
    -- a name the player typed, known by source (Typed.lua): on its picker's own labels only; the same text on any
    -- other label is the addon's, so hold and off still give its English back (lesson 13 again)
    local typed = ns.Typed and ns.Typed.Row(fs, t)
    if mode == "ours" then
        local r, uk = swapped[fs], nil
        if r and r[1] == t then uk = r[2]               -- this label we turned English: ours back
        elseif typed then return
        else uk = E.Ours(t) end
        -- drawn in English while ours were off (a window it draws once): our word for that exact key, no slots;
        -- E.Tr keeps its English, so hold and off find it again
        if not uk and E.Slots(t) == 0 then uk = E.Tr(t) end
        swapped[fs] = nil
        if uk and CyrOn(fs) then
            if not pcall(fs.SetText, fs, uk) and kept[fs] then U.CyrUnfix(fs, kept) end
        elseif kept[fs] then
            U.CyrUnfix(fs, kept)                 -- English stays: its own font back (FontBack keeps ours on Cyrillic)
        end
        return
    end
    local en = not typed and E.English(t)       -- a typed name keeps its text (only the font below, never boxes)
    if en then
        swapped[fs] = { en, t }
        pcall(fs.SetText, fs, en)
        if kept[fs] then U.CyrUnfix(fs, kept) end   -- held: the core keeps UADD's font on (U.FontsKept)
    elseif mode == "off" and kept[fs] == nil and t:find(CYR) and not U.IsCyrFont((fs:GetFont())) then
        U.CyrFix(fs, kept)                       -- ours, not put back: our font stays on this line only
    end
end

local Walk
local function OnShow(f)
    if Fighting() or not ns.Engine then return end
    local ok, err = pcall(Walk, f, Mode(), ns.Engine, 0, {}, { n = 0 })
    if not ok then Fault(err) end
end

function Walk(f, mode, E, depth, seen, budget)
    if seen[f] or budget.n >= MAX then return end
    seen[f], budget.n = true, budget.n + 1
    local okS, shown = pcall(f.IsShown, f)
    if not okS then return end
    if not shown then
        if not hooked[f] and U.HookScript(f, "OnShow", OnShow) then hooked[f] = true end
        return
    end
    local okN, n = pcall(U.NumKids, f)
    if not okN or type(n) ~= "number" or n == 0 then return end
    local okK, kind = pcall(f.GetObjectType, f)
    if okK and kind == "EditBox" then return end
    for _, r in ipairs(U.Regions(f) or {}) do
        local ok, err = pcall(Text, r, mode, E)
        if not ok then Fault(err) end
    end
    if type(f.GetText) == "function" and not (okK and kind == "Frame") then pcall(Text, f, mode, E) end   -- a button
    if depth >= DEPTH then return end
    for _, c in ipairs(U.Children(f) or {}) do
        local ok = pcall(Walk, c, mode, E, depth + 1, seen, budget)
        if not ok then seen[c] = true end
    end
end

local function All(mode)
    local E = ns.Engine
    if not E then return end
    Scan()
    local seen, budget = {}, { n = 0 }
    for name in pairs(roots) do
        local f = rawget(_G, name)
        if type(f) == "table" and type(f.IsShown) == "function" then
            local ok, err = pcall(Walk, f, mode, E, 0, seen, budget)
            if not ok then Fault(err) end
        end
    end
end

-- Walk now with the state of now, or once when the fight ends (the state of then).
function S.Sync()
    if Fighting() then
        if not waiting then
            waiting = true
            local function Later()
                if U.AfterCombat(Later) then return end
                waiting = false
                S.Sync()
            end
            U.AfterCombat(Later)
        end
        return
    end
    All(Mode())
end

-- Off, before the addon's own font comes back: the English on every drawn line of ours (in a fight: Sync later).
function S.Back()
    if Fighting() then return false end
    All("back")
    return true
end
-- Off, after its own font is back: a line still showing ours keeps our font on that line only.
function S.Left() if not Fighting() then All("off") end end

local frameHook = false
function S.Install()
    if not ns.On() then return end
    if not frameHook then
        frameHook = U.OnNewFrame(function(_, name)
            local n = U.Plain(name)
            if n and Its(n) then AddRoot(n) end
        end)
    end
end
function S.Remove() end                         -- the hooks look at Mode() each time: nothing to take off
-- For U.MissedModule's roots (the name net): its top frames (a named frame whose parent is not one of its own).
function S.Top()
    Scan()
    local out = {}
    for name in pairs(roots) do
        local f = rawget(_G, name)
        if type(f) == "table" and type(f.GetParent) == "function" then
            local ok, p = pcall(f.GetParent, f)
            local pn = ok and type(p) == "table" and type(p.GetName) == "function" and select(2, pcall(p.GetName, p)) or nil
            if type(pn) ~= "string" or not Its(pn) then out[#out + 1] = f end
        end
    end
    return out
end
function S.Count() return nroots end
function S.Kept() local n = 0 for _ in pairs(kept) do n = n + 1 end return n end
