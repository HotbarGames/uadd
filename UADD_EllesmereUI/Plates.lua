-- UADD - EllesmereUI: a mob's or an NPC's name on its enemy nameplates (EllesmereUINameplates) in Ukrainian, from the
-- name sources (U.NameText "npc": ClassicUA first, then UALL Forever; lessons 9, 20, 25). We write no name.
-- Where: its plates write the name through one field of their namespace, ns.SetNameElementText(fs, element, name,
-- unit, slot, capW) (EUI_Nameplates_Layout.lua; called from EUI_Nameplates_Name.lua UpdateName and
-- WriteNameLevelText), and that namespace is global (_G.EllesmereNameplates_NS, EllesmereUINameplates.lua). The
-- field is looked up on each call, so a wrap of it reaches every plate, made before us or after. The unit is known
-- there, so a player's or a pet's name is never changed (lesson 13): ours only for a unit that is no player and no
-- player's (UnitIsPlayer, UnitPlayerControlled) and whose UnitName is the text as given (a Name Format that cut it
-- leaves it English).
-- Cheap (lessons 12, 35, 84): plates write their name on every unit swap in a fight. Each call: one flag test; a
-- plate keeps its last English and ours (one compare when the text did not change); answers are kept by text in
-- the names core (U.TextMemo); no frame walk, no ticker, no per-frame work. A "not now" answer is never kept; a "no"
-- is kept on a plate for NO_KEEP seconds only, as the core does not keep every "no" (no source yet, a route that
-- threw) and forgets all on U.NameForget.
-- Another addon may wrap the field over ours (lesson 85): ours stays in its chain after our off, so "on" again leaves
-- the field to it and keeps the first function under ours (never takes the wrap that calls ours: a loop); a call that
-- comes back into ours while ours runs goes to the function under ours once, never deeper.
-- The font (lessons 32, 45): ours only while the plate's text is drawn in a Cyrillic file (its own font setting
-- gives UADD's through the fallback of Fonts.lua); a plate still in a Latin face keeps the English.
-- Held key, off: its own redraw (each plate's UpdateName, its plates table: no walk) writes what it would now;
-- held gives the English (lesson 67), off unwraps first (lesson 37) and leaves only its own field (lesson 23).
-- Any error of ours: the English through its own function (lesson 19).

local _, ns = ...
local U = UADD

local P = {}
ns.Plates = P

local HOST_ADDON = "EllesmereUINameplates"
local WHOLE = { whole = true }
local NO_KEEP = 5                                  -- seconds a plate keeps a "no" answer
local orig = nil                                   -- its SetNameElementText under ours
local mine = nil
local inChain = false                              -- ours went in and was not taken out (maybe under another's wrap)
local depth = 0                                    -- ours running now (a call back into ours: a loop)
local served = 0
local lastEn = setmetatable({}, { __mode = "k" })  -- fs -> the English last asked on it
local lastUk = setmetatable({}, { __mode = "k" })  -- fs -> ours for it, or false (none)
local noUntil = setmetatable({}, { __mode = "k" }) -- fs -> when its "no" is asked again
local fontWas = setmetatable({}, { __mode = "k" })  -- fs -> the font file last read on it
local fontCyr = setmetatable({}, { __mode = "k" })  -- fs -> that file has Cyrillic (U.IsCyrFont)

local function Host()
    local t = rawget(_G, "EllesmereNameplates_NS")
    return type(t) == "table" and t or nil
end

local function Fault(err)
    err = tostring(err)
    pcall(U.ReportError, err)
    if type(U.Fault) == "function" then pcall(U.Fault, "eui", err) end
end

-- A mob or an NPC whose drawn name is its whole name; any secret or odd value throws in the caller's pcall: false.
local function Mob(unit, name)
    if UnitIsPlayer(unit) then return false end
    local pc = rawget(_G, "UnitPlayerControlled")
    if type(pc) == "function" and pc(unit) then return false end
    return UnitName(unit) == name
end

-- Ours for this name on this plate, or nil (English).
local function Ours(fs, name, unit)
    if not ns.WordsWanted() or type(unit) ~= "string" then return nil end
    name = U.Plain(name)
    if not name or name == "" then return nil end
    local uk
    if lastEn[fs] == name then uk = lastUk[fs] end
    if uk == false and GetTime() >= (noUntil[fs] or 0) then uk = nil end
    if uk == nil then
        local got, wait = U.NameText(name, "npc", WHOLE)
        if wait then return nil end                -- not now: asked again on its next write
        uk = got or false
        lastEn[fs], lastUk[fs] = name, uk
        if not uk then noUntil[fs] = GetTime() + NO_KEEP end
    end
    if not uk then return nil end
    local fonts = ns.Fonts
    if not (fonts and fonts.Live()) then return nil end
    local path = fs:GetFont()
    if path ~= fontWas[fs] then fontWas[fs], fontCyr[fs] = path, U.IsCyrFont(path) end
    if not fontCyr[fs] then return nil end
    local ok, yes = pcall(Mob, unit, name)
    if not ok or yes ~= true then return nil end
    return uk
end

local function Body(fn, fs, element, name, unit, slotKey, capW)
    if element ~= "level" and fs ~= nil then
        local ok, uk = pcall(Ours, fs, name, unit)
        if not ok then
            Fault(uk)
        elseif uk then
            local okSet, err = pcall(fn, fs, element, uk, unit, slotKey, capW)
            if okSet then served = served + 1 return end
            Fault(err)                             -- its own setter threw on ours: its English below
        end
    end
    return fn(fs, element, name, unit, slotKey, capW)
end

local function Wrapped(fs, element, name, unit, slotKey, capW)
    local fn = orig
    if depth > 0 then                              -- back into ours while ours runs (lesson 85): under ours once
        if depth > 1 then return end               -- a loop: it ends here, never a stack overflow
        depth = depth + 1
        local ok, err = pcall(fn, fs, element, name, unit, slotKey, capW)
        depth = depth - 1
        if not ok then Fault(err) end
        return
    end
    depth = 1
    local ok, err = pcall(Body, fn, fs, element, name, unit, slotKey, capW)
    depth = 0
    if not ok then error(err, 0) end               -- its own setter's error on its English, as it threw
end

-- Its plates write their name again, its own way (held, released, on, off). Its plates table only: no walk.
function P.Sync()
    local host = Host()
    local plates = host and rawget(host, "plates")
    if type(plates) ~= "table" then return end
    local n = 0
    for _, plate in pairs(plates) do
        n = n + 1
        if n > 200 then break end
        local fn = type(plate) == "table" and plate.UpdateName
        if type(fn) == "function" then
            local ok, err = pcall(fn, plate)
            if not ok then Fault(err) end
        end
    end
end

function P.Install()
    if not ns.On() then return end                -- lesson 37
    local host = Host()
    if not host then return end
    local cur = rawget(host, "SetNameElementText")
    if type(cur) ~= "function" or cur == mine then return end
    if inChain then return end                     -- another addon's wrap over ours calls ours: ours is in (lesson 85)
    orig = cur
    mine = mine or function(...) return Wrapped(...) end
    host.SetNameElementText = mine
    inChain = true
end

-- Off: its own function back while ours is still the field (another addon's wrap over ours stays; ours then
-- passes the English, as ns.WordsWanted() is false, and stays in its chain), then its plates write their English.
function P.Remove()
    local host = Host()
    if host and mine and rawget(host, "SetNameElementText") == mine and type(orig) == "function" then
        host.SetNameElementText = orig
        inChain = false
    end
    P.Sync()
end

function P.Forget()
    for fs in pairs(lastEn) do lastEn[fs], lastUk[fs], noUntil[fs] = nil, nil, nil end
    for fs in pairs(fontWas) do fontWas[fs], fontCyr[fs] = nil, nil end
end

function P.Served() return served end
function P.Original() return orig end
function P.Wrapped() local host = Host() return host ~= nil and mine ~= nil and rawget(host, "SetNameElementText") == mine end

-- Its plates may load after us (its own folder): installed when it loads.
local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:SetScript("OnEvent", function(_, _, name)
    if name == HOST_ADDON and ns.On() then U.SafeCall(P.Install) end
end)
