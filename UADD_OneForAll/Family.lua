-- UADD - OneForAll: another Ukrainian addon that already translates OneForAll (lesson 28): Quillshade (MIT, 1.5.0).
--
-- Its "Переклад OneForAll" module wraps OneForAll's own label maker, its chat line, its names and its title maker at
-- login, and gives the English back by a key and a switch of its own. Two translators on one label: whoever hooked it
-- first wins, our hold key's English is translated again at once, and its UA / EN switch leaves our texts in place. So
-- while that module is on, OneForAll is Quillshade's and this module changes nothing for the session (as UADD_Questie
-- does with an addon that already translates Questie). Off there, it is ours at the next login: it hooks at login only.
--   * Its switch: QuillshadeDB.mod_ofa, on unless saved as false (read, never written).
--   * An older version without that part names no OneForAll in its optional dependencies: ours. Not readable: its.

local _, ns = ...
local U = UADD
local Fam = {}
ns.Family = Fam

local NAME, TARGET = "Quillshade", "OneForAll"
-- Quillshade's own saved table and switch, not OneForAll's (tools/drift_hooks.py looks in OneForAll only).
local SAVED, SWITCH = "QuillshadeDB", "mod_ofa"

local function Api(name)
    local C = rawget(_G, "C_AddOns")
    local fn = type(C) == "table" and rawget(C, name) or rawget(_G, name)
    return type(fn) == "function" and fn or nil
end

local function Loaded()
    local fn = Api("IsAddOnLoaded")
    if not fn then return false end
    local ok, yes = pcall(fn, NAME)
    return ok and U.Yes(yes)
end

local function HasPart()                           -- its version has a OneForAll part
    local fn = Api("GetAddOnOptionalDependencies")
    if not fn then return true end
    local got = { pcall(fn, NAME) }
    if not got[1] then return true end
    for i = 2, #got do
        if got[i] == TARGET then return true end
    end
    return false
end

-- The addon that translates OneForAll this session, or nil. Asked once, at login (Module.lua Ready).
function Fam.Other()
    if not Loaded() then return nil end
    local db = rawget(_G, SAVED)
    if type(db) == "table" and rawget(db, SWITCH) == false then return nil end
    return HasPart() and NAME or nil
end
