-- H2, part 7: step 19 (2026-12-03, the owner's check: "/uadd missed on" noted none of the English left on its
-- Stats tab). Run after flow_rts_mod6.lua.
-- 19: a text of its windows that stays English is noted for "/uadd missed" (UADD_RoadToSixty/Screen.lua: the walker's
--     Lookup notes its miss; the walker itself never does, lesson 57), a header in capitals too (Module.lua's Keep
--     keeps out only short marks); a text of ours is not noted; with missed off nothing is noted.
-- Made-up texts only: no English of Road to Sixty here.
local H = HARNESS
local R = H.rtsmod
local M, U = H.rts, UADD
local Res = R._.Res
local ns = H.ns.UADD_RoadToSixty

local function Look() ns.Screen.Later() M.wait(0.3) ns.Screen.Sync() M.wait(0.1) end
local function Noted(t)
    local db = rawget(_G, "UADD_DB")
    local m = type(db) == "table" and type(db.missed) == "table" and db.missed.mods
    local mod = type(m) == "table" and m.rts
    if type(mod) ~= "table" then return false end
    for _, list in ipairs({ mod.texts or {}, mod.names or {} }) do
        for _, e in pairs(list) do
            if type(e) == "table" and e.t == t then return true end
        end
    end
    return false
end

R[19] = function()
    local out = {}
    local root = rawget(_G, "RoadToSixtyJourneyFrame")
    if type(root) ~= "table" then return Res(out, "the map window is there", false, "no RoadToSixtyJourneyFrame") end
    local LINE, HEAD, OFF = "Wobbly gizmo spun past the lantern", "WOBBLY GIZMO TALLY", "Quiet gizmo hummed on"
    U.MissedCommand("off")
    local fs0 = root:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    fs0:SetText(OFF)
    Look()
    Res(out, "missed off: nothing noted", not Noted(OFF), tostring(Noted(OFF)))
    U.MissedCommand("on")
    local fs1 = root:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    fs1:SetText(LINE)
    local fs2 = root:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    fs2:SetText(HEAD)
    Look()
    Res(out, "an English line of its window: noted", Noted(LINE), tostring(fs1:GetText()))
    Res(out, "a header in capitals: noted", Noted(HEAD), tostring(fs2:GetText()))
    Res(out, "the line stays as it was", fs1:GetText() == LINE, tostring(fs1:GetText()))
    U.MissedCommand("off")
    fs0:Hide() fs1:Hide() fs2:Hide()
    return out
end
