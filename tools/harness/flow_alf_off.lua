-- Steps 3-5 of flow_alf.py: a "not now" route, the hold key, off and on (helpers and steps 1-2 are in flow_alf.lua, read
-- through H.alf; steps 6-12 in flow_alf_steps.lua).
local H = HARNESS
local M = H.alf
local R, LITUK, GAMEUK = M.R, M.LITUK, M.GAMEUK
local Diff, Show, Res = M.Diff, M.Show, M.Res

-- 3: the route says "not now" while a source loads: English at first, ours when it answers; no source at all: every game name
-- English, our own words ours.
R[3] = function()
    local S, out = AtlasLootClassicStandIn, {}
    M.waiting = true
    M.routes(true)
    S.Forget()
    S.Load("Data")
    M.wait(0.2)
    local wait = S.list[3]:GetText()
    M.waiting = false
    M.routes(true)
    M.wait(2.5)
    local after = S.list[3]:GetText()
    Res(out, "a name the route calls \"not now\" is English, never a broken line; asked again, ours", wait == S.T.boss1 and after == GAMEUK.boss1,
        tostring(wait) .. " | " .. tostring(after))
    S.Forget()
    M.routes(false)
    S.Load("Data")
    M.wait(0.3)
    local bad = Diff(M.want(false), S.Snap(), "^G:list[1-8]$")
    Res(out, "no source for game names: every game name English, our own words (content, difficulty) ours", #bad == 0, Show(bad))
    M.routes(true)
    S.Forget()
    S.Load("Data")
    M.wait(0.3)
    return out
end

-- 4: the hold key: the English everywhere drawn, ours on release.
R[4] = function()
    local S, out = AtlasLootClassicStandIn, {}
    S.OpenBis() S.OpenPhases() S.MinimapTip() S.ItemTip()
    M.wait(0.2)
    local ours = S.Snap()
    M.key(true)
    local held = S.Snap()
    local en = Diff(M.en, held, "^[GWB]")
    local f = M.Faults("held")
    M.key(false)
    local back, now = {}, S.Snap()
    for k, v in pairs(ours) do if now[k] ~= v then back[#back + 1] = k end end
    table.sort(back)
    Res(out, "hold key: every drawn word English, exactly as without the module", #en == 0, Show(en))
    Res(out, "hold key: nothing drawn is Cyrillic in a font without it", #f == 0, Show(f))
    Res(out, "released: ours again, exactly as before", #back == 0, Show(back))
    return out
end

-- 5: off x3 and on: English exactly in the stand-in's own font; a folder loaded while off English; ours after on.
R[5] = function()
    local S, out, bad = AtlasLootClassicStandIn, {}, {}
    for i = 1, 3 do
        M.uadd("off")
        local d, f = Diff(M.en, S.Snap(), "^[GWBR]"), M.Faults("off")
        if #d > 0 or #f > 0 then bad[#bad + 1] = "off" .. i .. ":" .. Show(d) .. Show(f) end
        S.Forget() S.Load("Data") S.Fresh("Options")
        S.OpenBis() S.OpenPhases()
        M.wait(0.2)
        local dd = Diff(M.en, S.Snap(), "^[GWBO]")
        if #dd > 0 or #M.Faults("off") > 0 then bad[#bad + 1] = "load off" .. i .. ":" .. Show(dd) .. Show(M.Faults("off")) end
        M.uadd("on")
        M.wait(0.3)
        local d2 = Diff(M.want(true), S.Snap(), "^[GW]")
        if #d2 > 0 then bad[#bad + 1] = "on" .. i .. ":" .. Show(d2) end
    end
    Res(out, "off x3: English exactly (window, copies, BiS labels) in the addon's own font, folders and frames built while off English; on: ours exactly",
        #bad == 0, table.concat(bad, " "))
    S.Forget() S.Load("Data")
    local late = Diff(M.wantData(true), S.Snap(), "^G:")
    S.OpenBis() S.OpenPhases()
    M.wait(0.3)
    Res(out, "on again: a folder loaded now is ours, a window built now is ours in a Cyrillic font",
        #late == 0 and #M.Faults() == 0 and S.bis[#S.bis].show:GetText() == LITUK.show, Show(late) .. Show(M.Faults()))
    return out
end
