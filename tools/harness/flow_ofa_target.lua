-- Part of step 13 of flow_ofa.py (flow_ofa_tips.lua calls it): "Target: <name>" known by the tooltip's unit.
-- 2026-12-04 missed log ("Target: Cutekitty"): QoL.lua:2742 addTargetLine (6.7.1; 6.8.0 the same) writes a pet's
-- or a player's plain name (no class colour known) after "Target:". Kept as it is (lesson 13) when the game
-- tooltip's unit's target has that name and is a player. A pet, a totem, a Water Elemental (under a player's
-- control, not a player) is asked first and kept as it is only when no source knows it. The answer depends on the
-- unit shown now, so it is never kept by the line's words (lesson 53): an NPC's answer is not served to a player
-- of that name, and a line seen with no unit is not kept as a miss.
local H = HARNESS
local M = H.ofa

M.h.TargetUnit = function(Want, target)
    local ns, A = H.ns.UADD_OneForAll, UADD.UALL
    local gu, un, uip, upc, npc = rawget(GameTooltip, "GetUnit"), rawget(_G, "UnitName"), rawget(_G, "UnitIsPlayer"),
        rawget(_G, "UnitPlayerControlled"), A.Npc
    local who, name, unit = "pet", "Wobbly Gizmo", "mouseover"
    rawset(GameTooltip, "GetUnit", function() return "Zorp", unit end)
    UnitName = function(u) if u == "mouseovertarget" then return name end return un(u) end
    UnitIsPlayer = function(u) return u == "mouseovertarget" and who == "player" end
    -- a player is under a player's control too, as in the game
    UnitPlayerControlled = function(u) return u == "mouseovertarget" and who ~= "npc" end
    A.Npc = function(n) if n == "Cogwhirl" then return "Зубчаковир" end return npc(n) end
    ns.Words.Forget()
    Want("target: a pet's name no source has: kept, known by the unit", "Target: Wobbly Gizmo", target .. " Wobbly Gizmo")
    who = "player"
    Want("target: a player's plain name kept, known by the unit", "Target: Wobbly Gizmo", target .. " Wobbly Gizmo")
    who = "npc"
    Want("target: an NPC's name no source has: whole English", "Target: Wobbly Gizmo", "Target: Wobbly Gizmo")
    who = "pet"
    Want("target: another name than the unit's: whole English", "Target: Wobbly Plonk", "Target: Wobbly Plonk")
    -- the review of 2026-12-04: an NPC's answer first, then the same line on a unit whose target is a player
    who, name = "npc", "Cogwhirl"
    Want("target: an NPC the sources know", "Target: Cogwhirl", target .. " Зубчаковир")
    who = "player"
    Want("target: a player named as that NPC: kept, not the NPC's answer", "Target: Cogwhirl", target .. " Cogwhirl")
    who = "pet"
    Want("target: a pet (a totem) the sources know: ours, asked before kept", "Target: Cogwhirl", target .. " Зубчаковир")
    who = "player"
    Want("target: the player again after the pet", "Target: Cogwhirl", target .. " Cogwhirl")
    -- no unit on the tooltip: whole English, and not kept as a miss for the next fill that has one
    unit, name = nil, "zorpy"
    Want("target: no unit on the tooltip: whole English", "Target: zorpy", "Target: zorpy")
    unit, who = "mouseover", "pet"
    Want("target: the same line with the unit: kept, no miss kept", "Target: zorpy", target .. " zorpy")
    -- a name too long for a player's or a pet's (over 48 bytes) is only asked: a "not now" from the sources is never
    -- kept by Ask itself (mutant npcwait), the next fill is ours
    local far, wait = "High Overseer Wobbly Gizmo of the Sprocket Plonk Hold", true
    A.Npc = function(n) if n == far then if wait then return nil, true end return "Верховний наглядач" end return npc(n) end
    ns.Words.Forget()
    Want("target: a long NPC name that must wait: whole English", "Target: " .. far, "Target: " .. far)
    wait = false
    Want("target: the same long name on the next fill: ours", "Target: " .. far, target .. " Верховний наглядач")
    rawset(GameTooltip, "GetUnit", gu)
    UnitName, UnitIsPlayer, UnitPlayerControlled, A.Npc = un, uip, upc, npc
    ns.Words.Forget()
end

M.h.BuffList = function(out, Res, Plain, Key)
    local ns = H.ns.UADD_OneForAll
    -- the list under its "Add a buff" box (the owner's shot, 2026-12-28): not a tooltip's line, asked as the walker asks
    local ICON, GREY = "|TInterface\\Plonk\\buff:14:14|t ", "  |cff9d9d9d("
    local function Row(what, en, uk)
        local got = ns.Words.Translate(en) or en
        Res(out, "buff list: " .. what, got == uk, Plain(got))
    end
    Row("a buff on you now", ICON .. "Plonk Shield" .. GREY .. "active now)|r",
        ICON .. "Щит плонку" .. GREY .. ns.OFA[Key("active now")] .. ")|r")
    Row("a class buff", ICON .. "Plonk Shield" .. GREY .. "class buff)|r",
        ICON .. "Щит плонку" .. GREY .. ns.OFA[Key("class buff")] .. ")|r")
    Row("an item's buff, none in the bags", ICON .. "Sprocket Hat" .. GREY .. "none in bags)|r",
        ICON .. "Капелюх зубчика" .. GREY .. ns.OFA[Key("none in bags")] .. ")|r")
    Row("an oil on a hand", ICON .. "Sprocket Hat (main hand)" .. GREY .. "active now)|r",
        ICON .. "Капелюх зубчика (" .. ns.OFA[Key("main hand")] .. ")" .. GREY .. ns.OFA[Key("active now")] .. ")|r")
    Row("a buff alone", ICON .. "Plonk Shield", ICON .. "Щит плонку")
    for _, line in ipairs({ ICON .. "Wobbly Gizmo" .. GREY .. "active now)|r", ICON .. "Plonk Shield" .. GREY .. "wobbly)|r",
        ICON .. "Wobbly Gizmo", ICON .. "Wobbly Gizmo (main hand)" .. GREY .. "active now)|r", ICON }) do
        Row("an unknown part, whole English: " .. Plain(line), line, line)
    end
end
