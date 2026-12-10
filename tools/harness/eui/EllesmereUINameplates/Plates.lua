-- Harness stand-in, not EllesmereUINameplates: a look-alike of its plate name path. Its namespace is global
-- (EllesmereNameplates_NS), ns.plates[unit] holds each shown plate, a plate's UpdateName asks
-- EllesmereUI.WithSurname(UnitName(unit)) and writes it through the field ns.SetNameElementText (looked up on each
-- call), which draws the name alone, "name level" or the level alone. Its plate text gets the addon's font
-- (EllesmereUI.Font: the fallback when one is set). Units come from the flow's own UnitName stubs.
local _, ns = ...
_G.EllesmereNameplates_NS = ns
ns.plates = {}
local E = EllesmereUI
if type(E.WithSurname) ~= "function" then
    function E.WithSurname(name, surname)
        if type(name) ~= "string" or type(surname) ~= "string" or surname == "" then return name end
        return name .. " " .. surname
    end
end

local LEVEL = "12"
function ns.SetNameElementText(fs, element, name, unit, slotKey, capW)
    if element == "nameLevel" then
        fs:SetFormattedText("%s %s", name, LEVEL)
    elseif element == "level" then
        fs:SetFormattedText("%s", LEVEL)
    else
        fs:SetText(name)
    end
end

local Plate = {}
function Plate:UpdateName()
    local unit = self.unit
    if not unit then return end
    ns.updates = (ns.updates or 0) + 1
    local name = E.WithSurname(UnitName(unit))
    if type(name) == "string" then
        ns.SetNameElementText(self.name, self.element or "enemyName", name, unit, nil, nil)
    end
end

local pool = {}
-- NAME_PLATE_UNIT_ADDED's look-alike: a pooled plate for the unit, its name written.
function ns.StandAdd(unit, element)
    local f = table.remove(pool)
    if not f then
        f = CreateFrame("Frame", nil, UIParent)
        for k, v in pairs(Plate) do f[k] = v end
        f:SetSize(120, 12)
        f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
        f.name = f:CreateFontString(nil, "OVERLAY")
        f.name:SetPoint("BOTTOM", f, "TOP", 0, 4)
        E.Font(f.name, "own", 10)
    end
    f.unit, f.element = unit, element
    ns.plates[unit] = f
    f:Show()
    f:UpdateName()
    return f
end
function ns.StandRemove(unit)
    local f = ns.plates[unit]
    if not f then return end
    ns.plates[unit] = nil
    f.unit = nil
    f:Hide()
    pool[#pool + 1] = f
end
