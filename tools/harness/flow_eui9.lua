-- Step 17 for flow_eui.py: names on its enemy nameplates (Plates.lua, stand-in eui/EllesmereUINameplates, loaded
-- after UADD). A mob's name a source gives: ours, in a Cyrillic font; a player's and a pet's name as it is, also when a
-- source knows that word (lesson 13); no source, a wait, a name cut by its Name Format: English; held and off:
-- English (off: its own function back, lesson 37); a plate still in a Latin face: English (no boxes); the same name
-- written 50 times asks the names core once. Made-up names only.
local H = HARNESS
local M = H.eui
local R = M.R

local function Res(out, name, ok, d) out[#out + 1] = { name, ok, d ~= nil and tostring(d) or "" } return out end

-- unit -> { name, player, controlled }
local UNITS = {
    nameplate1 = { "Gizmo Brute" }, nameplate2 = { "Plonkfist", true }, nameplate3 = { "Wobble Hound", false, true },
    nameplate4 = { "Nobody Brute" }, nameplate5 = { "Gizmo Brute" }, nameplate6 = { "Waiting Brute" },
    nameplate7 = { "Gizmo Brute" }, nameplate8 = { "Gizmo Brute" }, nameplate9 = { "Late Brute" },
}
local NPC = { ["Gizmo Brute"] = "Гаджетний громило", Plonkfist = "Плонкокулак", ["Wobble Hound"] = "Хиткий пес",
    Brute = "Громило", ["Waiting Brute"] = "Громило чекання", ["Late Brute"] = "Пізній громило" }
local NPC_UK = NPC["Gizmo Brute"]
M.PLATE_UNITS, M.PLATE_NPC = UNITS, NPC

local stubbed = false
local open = false
M.plateAsks = 0
-- The units and an Npc route for them (kept for the chaos game too); "player" as before.
function M.platesSetup()
    if stubbed then return end
    stubbed = true
    local name, isPlayer, pc = UnitName, UnitIsPlayer, rawget(_G, "UnitPlayerControlled")
    UnitName = function(u) local x = UNITS[u] if x then return x[1], nil end return name(u) end
    UnitIsPlayer = function(u) local x = UNITS[u] if x then return x[2] == true end return isPlayer(u) end
    UnitPlayerControlled = function(u)
        local x = UNITS[u]
        if x then return x[2] == true or x[3] == true end
        return pc and pc(u) or u == "player"
    end
    local UA = UADD.UALL
    local npc = UA.Npc
    UA.Npc = function(en, ...)
        if NPC[en] ~= nil or en == "Nobody Brute" then
            M.plateAsks = M.plateAsks + 1
            if en == "Waiting Brute" and not open then return nil, true end
            if M.plateNone then return nil, true end      -- no source at all yet: the core keeps no "no"
            return NPC[en]
        end
        if npc then return npc(en, ...) end
    end
    UA.IsAvailable = function() return not M.plateNone end
end

function M.plates(list)
    M.platesSetup()
    local NS = EllesmereNameplates_NS
    for _, u in ipairs(list or { "nameplate1", "nameplate2", "nameplate3", "nameplate4" }) do NS.StandAdd(u) end
end

R[17] = function()
    local out = {}
    local U, ns, NS = UADD, H.ns.UADD_EllesmereUI, rawget(_G, "EllesmereNameplates_NS")
    if not NS then return Res(out, "its nameplates stand-in loaded", false, "no EllesmereNameplates_NS") end
    if not ns.On() then SlashCmdList.UADD("eui on") M.wait(0.3) end
    local own = NS.SetNameElementText
    M.platesSetup()
    pcall(U.NameForget)
    pcall(ns.Forget)
    local p = {}
    for _, u in ipairs({ "nameplate1", "nameplate2", "nameplate3", "nameplate4", "nameplate6" }) do
        p[u] = NS.StandAdd(u)
    end
    p.nameplate5 = NS.StandAdd("nameplate5", "nameLevel")
    local function T(u) return p[u].name:GetText() end
    local function Cyr(u) return U.IsCyrFont((p[u].name:GetFont())) end
    Res(out, "a mob's name a source gives: ours", T("nameplate1") == NPC_UK, T("nameplate1"))
    Res(out, "ours in a Cyrillic font", Cyr("nameplate1"), tostring((p.nameplate1.name:GetFont())))
    Res(out, "name and level: ours in its own template", T("nameplate5") == NPC_UK .. " 12", T("nameplate5"))
    Res(out, "a player named like a known word: as it is (lesson 13)", T("nameplate2") == "Plonkfist", T("nameplate2"))
    Res(out, "a player's pet: as it is", T("nameplate3") == "Wobble Hound", T("nameplate3"))
    Res(out, "a name no source has: English", T("nameplate4") == "Nobody Brute", T("nameplate4"))
    Res(out, "a wait: English", T("nameplate6") == "Waiting Brute", T("nameplate6"))
    open = true
    p.nameplate6:UpdateName()
    Res(out, "a wait is not kept: asked again, ours", T("nameplate6") == NPC["Waiting Brute"], T("nameplate6"))
    -- its Name Format cut the name ("Brute"): the source knows that word, but it is not the unit's name
    NS.SetNameElementText(p.nameplate1.name, "enemyName", "Brute", "nameplate1")
    Res(out, "a name its Name Format cut: English", T("nameplate1") == "Brute", T("nameplate1"))
    -- the same name written 50 times: the names core asked once at most
    local calls, nt = 0, U.NameText
    U.NameText = function(...) calls = calls + 1 return nt(...) end
    for _ = 1, 50 do p.nameplate1:UpdateName() end
    U.NameText = nt
    Res(out, "the same name 50 times: ours, the names core asked at most once", calls <= 1 and T("nameplate1") == NPC_UK,
        calls .. " asks, " .. tostring(T("nameplate1")))
    -- a plate still in a Latin face (made before our font): English, no boxes
    local latin = NS.StandAdd("nameplate7")
    latin.name:SetFont("Fonts\\FRIZQT__.TTF", 10, "")
    latin:UpdateName()
    Res(out, "a plate in a Latin face: English", latin.name:GetText() == "Gizmo Brute", latin.name:GetText())
    NS.StandRemove("nameplate7")
    local list = H.cyrBoxes(20)
    Res(out, "no Cyrillic in a font without it", #list == 0, table.concat(list, " | "):sub(1, 300))
    -- held: English (in our font), ours on release
    M.key(true)
    Res(out, "held: English", T("nameplate1") == "Gizmo Brute" and T("nameplate5") == "Gizmo Brute 12",
        T("nameplate1") .. " / " .. T("nameplate5"))
    M.key(false)
    Res(out, "released: ours", T("nameplate1") == NPC_UK, T("nameplate1"))
    -- off: its own function back, English; on: ours
    SlashCmdList.UADD("eui off") M.wait(0.3)
    Res(out, "off: English", T("nameplate1") == "Gizmo Brute" and T("nameplate5") == "Gizmo Brute 12",
        T("nameplate1") .. " / " .. T("nameplate5"))
    Res(out, "off: its own SetNameElementText back", NS.SetNameElementText == ns.Plates.Original(),
        tostring(NS.SetNameElementText))
    p.nameplate1:UpdateName()
    Res(out, "off: a later write English", T("nameplate1") == "Gizmo Brute", T("nameplate1"))
    SlashCmdList.UADD("eui on") M.wait(0.3)
    Res(out, "on again: ours", T("nameplate1") == NPC_UK, T("nameplate1"))
    -- a plate reused for a player of the same name: as it is
    NS.StandRemove("nameplate1")
    UNITS.nameplate8 = { "Gizmo Brute", true }
    local reused = NS.StandAdd("nameplate8")
    Res(out, "a reused plate, now a player with that name: as it is", reused.name:GetText() == "Gizmo Brute",
        reused.name:GetText())
    UNITS.nameplate8 = { "Gizmo Brute" }
    -- a "no" the core does not keep (no source at all yet): the plate asks again later, not never
    M.plateNone = true
    EllesmereUI.Font(latin.name, "own", 10)        -- the pooled Latin-face plate gets its font back first
    local late = NS.StandAdd("nameplate9")
    Res(out, "no source yet: English", late.name:GetText() == "Late Brute", late.name:GetText())
    M.plateNone = false
    M.wait(6)
    late:UpdateName()
    Res(out, "a source came: the plate asks again, ours", late.name:GetText() == NPC["Late Brute"], late.name:GetText())
    NS.StandRemove("nameplate9")
    for u in pairs(p) do NS.StandRemove(u) end
    NS.StandRemove("nameplate8")
    Res(out, "on again: ours is the field", NS.SetNameElementText == own and ns.Plates.Wrapped(), tostring(own))
    return out
end

-- Step 18 (lesson 85): another addon wraps the field over ours, then off and on 3 times: no loop, English off, ours
-- on through its wrap, its wrap stays the field; one that took ours at load and puts its wrap in after our off (ours
-- then over it: ours -> it -> ours): no stack overflow; "on" makes each plate write its name once.
R[18] = function()
    local out = {}
    local ns, NS = H.ns.UADD_EllesmereUI, rawget(_G, "EllesmereNameplates_NS")
    if not NS then return Res(out, "its nameplates stand-in loaded", false, "no EllesmereNameplates_NS") end
    if not ns.On() then SlashCmdList.UADD("eui on") M.wait(0.3) end
    M.platesSetup()
    local hostOwn = ns.Plates.Original()
    local p = NS.StandAdd("nameplate1")
    local function T() return tostring(p.name:GetText()) end
    local under, xCalls = NS.SetNameElementText, 0
    local X = function(...) xCalls = xCalls + 1 return under(...) end
    NS.SetNameElementText = X
    local okAll, good, why = true, true, ""
    for i = 1, 3 do
        SlashCmdList.UADD("eui off") M.wait(0.3)
        local ok, err = pcall(p.UpdateName, p)
        if not ok then okAll, why = false, why .. " off " .. i .. ": " .. tostring(err):sub(1, 80) end
        if T() ~= "Gizmo Brute" then good, why = false, why .. " off " .. i .. ": " .. T() end
        SlashCmdList.UADD("eui on") M.wait(0.3)
        ok, err = pcall(p.UpdateName, p)
        if not ok then okAll, why = false, why .. " on " .. i .. ": " .. tostring(err):sub(1, 80) end
        if T() ~= NPC_UK then good, why = false, why .. " on " .. i .. ": " .. T() end
    end
    Res(out, "a wrap over ours, off and on x3: no stack overflow", okAll, why)
    Res(out, "a wrap over ours, off and on x3: English off, ours on, through its wrap", good and xCalls > 0,
        xCalls .. " calls;" .. why)
    Res(out, "its wrap stays the field", NS.SetNameElementText == X, tostring(NS.SetNameElementText))
    -- it leaves (its own function back: ours); "on" makes each shown plate write its name once
    NS.SetNameElementText = under
    SlashCmdList.UADD("eui off") M.wait(0.3)
    local shownN = 0
    for _ in pairs(NS.plates) do shownN = shownN + 1 end
    local u0 = NS.updates or 0
    SlashCmdList.UADD("eui on") M.wait(0.3)
    local n = (NS.updates or 0) - u0
    Res(out, "on: each plate writes its name once", n == shownN, n .. " writes, " .. shownN .. " plates")
    -- a stale wrap: it took ours at load and goes in after our off; our "on" goes over it (ours -> it -> ours)
    local zUnder = NS.SetNameElementText
    SlashCmdList.UADD("eui off") M.wait(0.3)
    NS.SetNameElementText = function(...) return zUnder(...) end
    SlashCmdList.UADD("eui on") M.wait(0.3)
    local ok, err = pcall(p.UpdateName, p)
    Res(out, "a stale wrap that calls ours, under ours: no stack overflow", ok and ns.On(), tostring(err):sub(1, 120))
    SlashCmdList.UADD("eui off") M.wait(0.3)
    NS.SetNameElementText = hostOwn
    SlashCmdList.UADD("eui on") M.wait(0.3)
    NS.StandRemove("nameplate1")
    Res(out, "after: ours is the field again", ns.Plates.Wrapped() and ns.Plates.Original() == hostOwn, "")
    -- the same in Fonts.lua: a wrap over its font pick, off and on x3; one call runs that wrap once (no loop)
    local E = EllesmereUI
    local fUnder, fCalls = E.GetBlizzardFontPath, 0
    local FX = function(...) fCalls = fCalls + 1 return fUnder(...) end
    E.GetBlizzardFontPath = FX
    for _ = 1, 3 do
        SlashCmdList.UADD("eui off") M.wait(0.3)
        SlashCmdList.UADD("eui on") M.wait(0.3)
    end
    fCalls = 0
    local okF, path = pcall(E.GetBlizzardFontPath)
    Res(out, "a wrap over its font pick, off and on x3: one call, no loop, ours", okF and fCalls == 1
        and E.GetBlizzardFontPath == FX and UADD.IsCyrFont(path), fCalls .. " calls, " .. tostring(path))
    E.GetBlizzardFontPath = fUnder
    return out
end
