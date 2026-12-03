-- Steps 17 and 18 of flow_spf.py: the tooltip lines its files fill from a key name (Words.lua Keyed and the gate
-- W.Maybe), and the Nearby services search box's hint (Screen.lua hints = true, lesson 44).
-- Runs after flow_spf.lua, which lends its helpers (HARNESS.spf.h). SPF is GPL-3.0-or-later: its English may be here.
local H = HARNESS
local M, R = H.spf, H.spf.R
local h = M.h
local UK, Res = h.UK, h.Res

local KT, KT2 = "%s-click to plan a journey here", "%s-right-click the map to mark a road or wall for a report."
local function Tip(en)                      -- one line its files add to the game's tooltip: what is shown
    h.S.KeyTip(en)
    local t = GameTooltipTextLeft1:GetText()
    GameTooltip:Hide()
    return t
end

R[17] = function()
    local out, S, ns, T = {}, h.S, h.ns, h.T
    local W, Key = ns.Words, function(en) return "Code." .. UADD.Hash(en) end
    ns.SPF[Key(KT)], ns.SORT[Key(KT)] = "%s + клік, щоб спланувати сюди подорож", "f"
    ns.SPF[Key(KT2)], ns.SORT[Key(KT2)] = "%s + правий клік по карті, щоб позначити дорогу чи стіну для звіту.", "f"
    W.Forget()
    local a, b = Tip(KT:format("Shift")), Tip(KT2:format("Ctrl"))
    Res(out, "a key-name tooltip line: Ukrainian, the key kept", a == "Shift + клік, щоб спланувати сюди подорож", a)
    Res(out, "a second key-name tooltip line: Ukrainian, the key kept",
        b == "Ctrl + правий клік по карті, щоб позначити дорогу чи стіну для звіту.", b)
    local long = ("Wobbly-" .. string.rep("gizmo plonk ", 8)):sub(1, 100)
    local c, d, e = Tip(long), Tip("Self-Found"), Tip("Gizmo-click to plan a journey here")
    Res(out, "a 100-char Word-line, an unrelated hyphen line and an unknown key stay English",
        c == long and d == "Self-Found" and e == "Gizmo-click to plan a journey here", c .. " | " .. d .. " | " .. e)
    local t0 = os.clock()
    for _ = 1, 20 do W.Maybe(long) W.Maybe("Self-Found") W.Maybe(KT:format("Alt")) end
    Res(out, "the gate on those lines is cheap (under 5 ms each)", (os.clock() - t0) * 1000 / 60 < 5, "")
    -- lesson 12: other code's lines leave the Words cache alone (400 would wipe it)
    local before = W.CacheSize()
    for i = 1, 500 do W.Maybe("Word" .. i .. "-Magic Shell") W.Maybe("Anti-Magic Shell " .. i) end
    Res(out, "other code's hyphen lines leave the Words cache as it was", W.CacheSize() == before,
        before .. " -> " .. W.CacheSize())
    return out
end

R[18] = function()
    local out, S, T = {}, h.S, h.T
    local hint = S.search.Instructions
    Res(out, "the search box's hint is ours", hint:GetText() == UK.search, hint:GetText())
    S.search:SetText(T.search)               -- the player typed the very English of the hint: never ours
    M.wait(0.5)
    Res(out, "a typed text equal to the hint stays as typed", S.search:GetText() == T.search, S.search:GetText())
    S.search:SetText("")
    return out
end
