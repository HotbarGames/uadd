-- The coordinates bar at the bottom of the World Map (OpenMap's Map/Extras.lua, SetUpCoords): two labels,
-- each a name, then its numbers in a box of their own.
--   * bar.player: the game's global PLAYER, set once as the bar is made. Ours is UALL Forever's word for it
--     («Гравець», its UI.lua), only while the label shows PLAYER's English; the global is never written
--     (lesson 1), and a PLAYER another addon made Cyrillic is left as it is.
--   * bar.cursor: the name of the map under the cursor (C_Map.GetMapInfo(id).name, English on Forever), set
--     again every 0.05 s while the mouse is over the map. A game name (lesson 9): asked through U.Place and
--     UADD.UALL.Zone (ClassicUA first, lesson 25), only when it is the name of the map shown, the map under
--     the cursor or one of the shown map's own maps (lesson 34: by source, not by words). No answer: English.
--     A "wait" is never kept: asked again every 3 s, 10 times till a Sync. Each frame keeps the last English and
--     its answer, so an unchanged name costs no look-up (lesson 12).
--   * Both labels have a font set by hand (ns.Look:Font): ns.Fonts.Fix puts UADD's Cyrillic font on, read back
--     (lesson 2); when none took, the English goes back (lesson 46). Held: English in our font; off: English
--     first (Sync), then the old font (Fonts.Restore), lesson 45. Nothing changes in combat.
-- The bar is made the first time the map shows with its coordinates on, so it is looked for on each show.

local _, ns = ...
local U = UADD
local Pl = {}
ns.Pills = Pl

local CYR = "[\208\209]"
local WORD = "Гравець"   -- PLAYER: UALL Forever's own word (UALLF/UI.lua, "Player"); ClassicUA: «гравець»
local hooked = {}        -- a label or the map -> true once hooked
local role = {}          -- label -> "player" or "cursor"
local shown = {}         -- label -> { en = OpenMap's text, uk = ours } while it shows ours
local guard = false      -- up while we set a text ourselves
local lastEn, lastUk     -- the cursor's last name and its answer (nil: none), lesson 12
local waits, nWaits = {}, 0   -- name -> { n = asks, at = time } while the sources said "wait"
local kidsOf, kids       -- the shown map's own maps by name, for the map shown last

local function Put(fs, text)
    guard = true
    local ok, err = pcall(fs.SetText, fs, text)
    guard = false
    if not ok then error(err, 0) end
end

-- name -> map id of every map under the shown one (OpenMap's stitched view names those by its own chain).
local function Kids(shownID)
    if kidsOf == shownID then return kids end
    kidsOf, kids = shownID, {}
    local list = C_Map.GetMapChildrenInfo and C_Map.GetMapChildrenInfo(shownID, nil, true)
    for _, info in ipairs(type(list) == "table" and list or {}) do
        if type(info) == "table" and type(info.name) == "string" and kids[info.name] == nil then
            kids[info.name] = info.mapID
        end
    end
    return kids
end

-- The maps the cursor's name may be named after: the one shown, the one under the cursor, and the shown
-- map's own map of that name.
local function Ids(en)
    local map = rawget(_G, "WorldMapFrame")
    local shownID = map and map.GetMapID and map:GetMapID()
    if type(shownID) ~= "number" or type(C_Map) ~= "table" then return end
    local at
    if C_Map.GetMapInfoAtPosition and map.GetNormalizedCursorPosition then
        local x, y = map:GetNormalizedCursorPosition()
        local info = x and y and C_Map.GetMapInfoAtPosition(shownID, x, y)
        at = type(info) == "table" and info.mapID or nil
    end
    return shownID, at, Kids(shownID)[en]
end

local function Cursor(en)
    if en == lastEn then return lastUk end
    local w = waits[en]
    if w and (w.n >= 10 or GetTime() - w.at < 3) then return nil end
    local ok, a, b, c = pcall(Ids, en)
    if not ok then a, b, c = nil, nil, nil end
    local uk, wait = U.Place(en, U.UALL and U.UALL.Zone, a, b, c)
    if wait then                                   -- not known yet: English now, asked again later
        if not w then
            if nWaits >= 200 then waits, nWaits = {}, 0 end
            w, nWaits = { n = 0 }, nWaits + 1
            waits[en] = w
        end
        w.n, w.at = w.n + 1, GetTime()
        return nil
    end
    lastEn, lastUk = en, uk
    return uk
end

local function OnText(fs)
    if guard then return end
    local rec = shown[fs]   -- kept while the label still shows ours (a Sync pass over it): hold and off need it
    if rec and U.Plain(fs:GetText()) ~= rec.uk then shown[fs] = nil end
    if not ns.WordsWanted() or (InCombatLockdown and InCombatLockdown()) then return end
    local en = U.Plain(fs:GetText())   -- nil for a secret text: left as it is
    if not en or en == "" or en:find(CYR) then return end
    local uk
    if role[fs] == "player" then
        uk = en == rawget(_G, "PLAYER") and WORD or nil
    else
        uk = Cursor(en)
    end
    if not uk then return end
    Put(fs, uk)
    shown[fs] = { en = en, uk = uk }
    U.SafeCall(ns.Fonts.Fix, fs)
    if not U.IsCyrFont((fs:GetFont())) then   -- no Cyrillic font took: the whole English, never boxes
        Put(fs, en)
        shown[fs] = nil
    end
end

local function Hook(fs, kind)
    if type(fs) ~= "table" or type(fs.SetText) ~= "function" then return end
    role[fs] = kind
    if not hooked[fs] then
        hooked[fs] = true
        hooksecurefunc(fs, "SetText", function(self) U.SafeCall(OnText, self) end)
    end
    U.SafeCall(OnText, fs)
end

local function Bar()
    local om = rawget(_G, "OpenMap")
    local get = type(om) == "table" and om.GetModule
    if type(get) ~= "function" then return end
    local mod = get(om, "worldmap")
    return type(mod) == "table" and type(mod.CoordsBar) == "function" and mod.CoordsBar() or nil
end

-- The bar's two labels, hooked once each; the map's show hooked once, to find the bar when it is made.
function Pl.Install()
    if not ns.On() then return end   -- lesson 37
    local map = rawget(_G, "WorldMapFrame")
    if type(map) == "table" and map.HookScript and not hooked[map] then
        hooked[map] = true
        map:HookScript("OnShow", function()
            U.SafeCall(Pl.Install)
            C_Timer.After(0, function() U.SafeCall(Pl.Install) end)   -- the bar is made in OpenMap's own show
        end)
    end
    local ok, bar = pcall(Bar)
    if not ok or type(bar) ~= "table" or hooked[bar] then return end
    hooked[bar] = true
    Hook(bar.player, "player")
    Hook(bar.cursor, "cursor")
end

-- As it should be now (hold key, on, off): ours on both labels, or OpenMap's English back where ours shows.
local function Back(fs, t)
    if U.Plain(fs:GetText()) == t.uk then Put(fs, t.en) end
end

function Pl.Sync()
    lastEn, lastUk = nil, nil
    waits, nWaits = {}, 0           -- a name that ran out of asks gets 10 more after each hold, on, off
    if ns.WordsWanted() then
        Pl.Install()
        for fs in pairs(role) do U.SafeCall(OnText, fs) end
        return
    end
    for fs, t in pairs(shown) do
        U.SafeCall(Back, fs, t)     -- one label's error never keeps the other Ukrainian
        if U.Plain(fs:GetText()) ~= t.uk then shown[fs] = nil end
    end
end

-- For the checks: how many bar labels show our words now.
function Pl.Count()
    local n = 0
    for fs, t in pairs(shown) do if U.Plain(fs:GetText()) == t.uk then n = n + 1 end end
    return n
end
