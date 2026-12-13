-- More steps for flow_gtfo.py (run after flow_gtfo.lua, whose HARNESS.gtfo and helpers it uses): what a busy path
-- costs. 12: the settings tooltip's owner test walks no frame of other code (lessons 12, 84); 13: a refilled menu
-- tooltip keeps its answers by text (lesson 53). No English of GTFO here.
local M = HARNESS.gtfo
local R, Res = M.R, M.Res

R[12] = function()     -- tooltips of other owners, taking turns with its own check box's: no walk, roots kept
    local out, S, ns = {}, GTFOStandIn, HARNESS.ns.UADD_GTFO
    local nset, nparent, rs = 0, 0, ns.Screen.RootSet
    ns.Screen.RootSet = function(...) nset = nset + 1 return rs(...) end
    local other = CreateFrame("Button", "WobblyOtherButton", UIParent)
    local nameless = CreateFrame("Button", nil, UIParent)
    local owners = { other, nameless, UIParent }
    for _, f in ipairs(owners) do
        local gp = f.GetParent
        rawset(f, "GetParent", function(...) nparent = nparent + 1 return gp(...) end)
    end
    local oursOk, otherOk = true, true
    for i = 1, 10 do
        M.hover(S.enabled)
        if M.Tip1() ~= M.UK.tip then oursOk = false end
        local f = owners[i % #owners + 1]
        GameTooltip:SetOwner(f) GameTooltip:SetText(S.T.tip) GameTooltip:Show()
        if M.Tip1() ~= S.T.tip then otherOk = false end
    end
    GameTooltip:Hide()
    for _, f in ipairs(owners) do rawset(f, "GetParent", nil) end
    ns.Screen.RootSet = rs
    Res(out, "its check box's tooltip is ours on each hover", oursOk, M.Tip1())
    Res(out, "the same text on another owner's tooltip stays English", otherOk, "")
    Res(out, "another owner's tooltip walks no parent (lesson 12)", nparent == 0, "GetParent calls: " .. nparent)
    Res(out, "its pages' roots are kept, not rebuilt per tooltip (lesson 84)", nset == 0, "RootSet calls: " .. nset)
    return out
end

R[13] = function()     -- the compartment tooltip filled again: its lines' answers are kept (U.TipLines memo)
    local out, S, U = {}, GTFOStandIn, UADD
    S.MenuTip()
    local n, hash = 0, U.Hash
    U.Hash = function(...) n = n + 1 return hash(...) end
    for _ = 1, 5 do S.MenuTip() end
    U.Hash = hash
    local l2 = M.Tip2()
    GameTooltip:Hide()
    Res(out, "the refilled menu tooltip: its help line is ours", l2 == "|cFFFFFFFF" .. M.UK.menu .. "|r", tostring(l2))
    Res(out, "the refilled menu tooltip asks its words nothing (lesson 53)", n == 0, "hashes over 5 fills: " .. n)
    return out
end
