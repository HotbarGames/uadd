-- UADD - Forever UwU: its placing screen (Placer.lua of Forever UwU, since 1.21: /uwu move or the General tab's button),
-- given to the walker of Screen.lua as roots (Screen.lua's Roots asks P.Roots for its list first).
--   * The bar at the top is a named frame made late, on the first placing (lesson 2): ForeverUwUPlacer, with a hint
--     and a button (the game's DONE word, the same English as our row for its own fallback). Its name has the walker's
--     prefix, so its making starts a walk on the next frame, when the four spots below are made too.
--   * The four spots are nameless frames on UIParent made right after the bar (crit, hit taken, tanking, kill), each a
--     label under it in a game font and a sample in the bubble font (Mochiy: never ours, Screen.lua's lock 2). They are
--     looked for among UIParent's children (rawget only, each under a pcall: lesson 73) while the bar shows, once per
--     showing, and kept (the addon reuses them); when all four are known no look is made again.
-- Nothing here is hooked by us but the bar's OnHide (a new look at the next showing); the texts are the walker's.

local _, ns = ...
local U = UADD

local P = {}
ns.Placer = P

local BAR = "ForeverUwUPlacer"
local SPOTS = { crit = true, hurt = true, tank = true, kill = true }     -- its spot names (ns.SPOTS)
local NSPOTS = 4
local spots = setmetatable({}, { __mode = "k" })
local nspots, looked, hooked = 0, false, false

local function FontString(x)
    if type(x) ~= "table" or type(x.GetObjectType) ~= "function" then return false end
    local ok, t = pcall(x.GetObjectType, x)
    return ok and t == "FontString"
end
-- The game's word on the bar's button (DONE or its own fallback of the same English): our row of that fallback, also
-- when the client's word differs from it (Screen.lua's Lookup asks P.Game after the words).
local GAME = { ["DONE"] = "Code.7c84400b" }
function P.Game(en)
    if type(en) ~= "string" then return nil end
    for name, key in pairs(GAME) do
        if rawget(_G, name) == en then return ns.UWU and ns.UWU[key] end
    end
end

-- A spot: no name, its spot name, a label and a sample line (rawget only: no __index of theirs runs).
local function IsSpot(f)
    if type(f) ~= "table" or spots[f] or (f.GetName and f:GetName()) then return false end
    local spot = rawget(f, "spot")
    return type(spot) == "string" and SPOTS[spot] == true and FontString(rawget(f, "label"))
        and FontString(rawget(f, "text"))
end

local function Look()
    looked = true
    if type(UIParent) ~= "table" or type(U.Children) ~= "function" then return end
    for _, f in ipairs(U.Children(UIParent)) do
        local ok, yes = pcall(IsSpot, f)
        if ok and yes then
            spots[f] = true
            nspots = nspots + 1
            if nspots >= NSPOTS then return end
        end
    end
end

-- The bar (when made) and the spots known: a new list each call (Screen.lua adds its own roots to it).
function P.Roots()
    local list = {}
    local bar = rawget(_G, BAR)
    if type(bar) ~= "table" then return list end
    list[1] = bar
    if not hooked then
        hooked = true
        U.HookScript(bar, "OnHide", function() looked = false end)
    end
    local okShown, shown = pcall(bar.IsShown, bar)
    if nspots < NSPOTS and not looked and okShown and shown then
        local ok, err = pcall(Look)
        if not ok then pcall(U.Fault, "uwu", tostring(err)) end
    end
    for f in pairs(spots) do list[#list + 1] = f end
    return list
end
-- For the checks (tools/harness): the spots known now.
function P.Count() return nspots end
