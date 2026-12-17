-- Step 14 of flow_bw.py: LittleWigs (BigWigs' dungeon boss pack; on Forever its LittleWigs_Forever folder) runs on BigWigs'
-- own runtime, so UADD_BigWigs covers it the same way. A stand-in boss module (tools/harness/bw/LittleWigs_Forever) loads on
-- demand; its texts are the real ones, read from the installed addons by flow_bw_lw.py (never written here) and checked
-- against our real data: the warmup bar's common word, the option's name and description. The boss name is a game name:
-- the name routes give its word (a made-up one here), no source: English.
local H = HARNESS
local M = H.bw
local R, h = M.R, M.h
local Res, Show, Uadd, CyrFont, Seen, Key, Cyr, BOSSUK = h.Res, h.Show, h.Uadd, h.CyrFont, h.Seen, h.Key, h.Cyr, h.BOSSUK
local BOSS_UK = "Плонкострож"                                    -- the route's made-up word for the real boss name

R[14] = function()
    local out = {}
    local S, ns = M.S, M.ns
    if S.LWERR then return Res(out, "LittleWigs: its real texts read from the installed addons", false, S.LWERR) end
    local W = S.LW
    if not W then return Res(out, "LittleWigs", nil, "SKIP: LittleWigs_Forever or BigWigs is not installed: no LittleWigs boss checked") end
    if not ns.On() then Uadd("on") end                              -- step 13 turned the module off (5 errors)
    local loaded = H.bwLoad("LittleWigs_Forever")
    local mod = S.lw
    Res(out, "the pack loads on demand, its boss module is BigWigs' kind", loaded and mod ~= nil and mod.isLittleWigs == true and ns.On(), "")
    if not mod then return out end
    local want = { ns.BW[Key(W.active)], ns.BW[Key(W.option)], ns.BW[Key(W.optionDesc)] }
    Res(out, "our data has the pack's words: the bar's common word, the option's name and description", Cyr(want[1]) and Cyr(want[2])
        and Cyr(want[3]), Show(want))
    local bar = mod:Warmup()
    M.wait(0.1)
    local drawn, read = Seen(bar.candyBarLabel), bar:GetLabel()
    Res(out, "the warmup bar of a LittleWigs boss: ours drawn, in a Cyrillic font, English read back", drawn == want[1]
        and CyrFont(bar.candyBarLabel) and read == W.active, Show({ drawn, read }))
    Res(out, "the bar is stopped by its English label while ours is drawn", S.Bars:Stop(W.active), "")
    if not H.bwLoad("BigWigs_Options") or not S.AceGUI then
        return Res(out, "the dungeon tab", nil, "SKIP: the pinned BigWigs_Options libraries are not installed")
    end
    BOSSUK[W.boss] = BOSS_UK
    local o = S.OpenOptions()
    S.SelectTab("options") S.SelectTab("dungeon")
    M.wait(0.4)
    local d = S.dungeon
    local row, opt = d and Seen(d.row.label), d and d.warmup
    Res(out, "the dungeon tab: the boss row is the name route's word (a game name), in a Cyrillic font", row == BOSS_UK and CyrFont(d.row.label),
        tostring(row))
    Res(out, "the boss's warmup option: name and description ours", opt and Seen(opt.text) == want[2] and Seen(opt.desc) == want[3]
        and CyrFont(opt.text), Show({ opt and Seen(opt.text), opt and Seen(opt.desc) }))
    M.key(true)
    local held = { Seen(d.row.label), Seen(opt.text) }
    M.key(false)
    Res(out, "hold key: the boss row and the option English while held", held[1] == W.boss and held[2] == W.option, Show(held))
    Uadd("off")
    local off = { Seen(d.row.label), Seen(opt.text), CyrFont(opt.text) }
    Uadd("on")
    Res(out, "off: English and the addon's font back", off[1] == W.boss and off[2] == W.option and not off[3], Show(off))
    mod.displayName = S.NOBOSS                                      -- a boss no source has
    S.SelectTab("options") S.SelectTab("dungeon")
    M.wait(0.4)
    local un = S.dungeon and Seen(S.dungeon.row.label)
    mod.displayName = W.boss
    Res(out, "a boss name no source has stays English", un == S.NOBOSS and not CyrFont(S.dungeon.row.label), tostring(un))
    BOSSUK[W.boss] = nil
    S.CloseOptions()
    M.wait(0.2)
    Res(out, "no mixed line, no Cyrillic in a Latin font", #h.Drawn() == 0, table.concat(h.Drawn(), "; "))
    return out
end
