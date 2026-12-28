-- Steps 6-12 of flow_alf.py (helpers and steps 1-5 are in flow_alf.lua; they are read through H.alf).
local H = HARNESS
local M = H.alf
local R, UK, LITUK = M.R, M.UK, M.LITUK
local Diff, Show, Res, Cyr, Latin, CyrFont = M.Diff, M.Show, M.Res, M.Cyr, M.Latin, M.CyrFont
local function S() return AtlasLootClassicStandIn end

-- 6: the BiS GUI layer (literal labels set by path), built late: ours in a Cyrillic font; RefreshFonts and a dropdown whose
-- rows set their font at each open keep it; English and its own font on the hold key and off.
R[6] = function()
    local s, out, seq = S(), {}, {}
    local o = s.OpenBis()
    s.OpenPhases()
    M.wait(0.3)
    local function Mark(tag, ours)
        local bad = {}
        -- The dropdown rows (the game's UIDropDownMenu list, DropDownList1Button<n>) stay English by design (hand-off, Lead
        -- decision: v1 gap): English in their own font, no box, on, held and off, though our data has their words.
        for _, r in ipairs({ { o.show, s.LIT.show, LITUK.show }, { o.mine, s.LIT.mine, LITUK.mine }, { o.hide.text, s.LIT.hide, LITUK.hide },
            { o.honor, s.LIT.honor .. "55", string.format(M.HONOR_UK, 55) }, { s.rows[1].text, s.LIT.phase1, s.LIT.phase1 },
            { s.rows[2].text, s.LIT.phase2, s.LIT.phase2 } }) do
            local fs, en, uk = r[1], r[2], r[3]
            if fs:GetText() ~= (ours and uk or en) then bad[#bad + 1] = tostring(fs:GetText()) end
        end
        local f = M.Faults(tag == "off" and "off" or (tag == "held" and "held" or nil))
        if #bad > 0 or #f > 0 then seq[#seq + 1] = tag .. ":" .. Show(bad) .. Show(f) .. " " end
    end
    Mark("built", true)
    for i = 1, 3 do
        s.OpenPhases()
        s.RefreshFonts()
        M.wait(0.1)
        Mark("refresh" .. i, true)
    end
    M.key(true) Mark("held", false)
    s.OpenPhases() Mark("held reopen", false)
    M.key(false) Mark("released", true)
    M.uadd("off") Mark("off", false)
    s.RefreshFonts() s.OpenPhases() Mark("off refresh", false)
    M.uadd("on") Mark("on", true)
    local rowFont = not CyrFont(s.rows[1].text) and not CyrFont(s.rows[2].text)
    if not rowFont then seq[#seq + 1] = "rows: not in their own font " end
    Res(out, "BiS GUI labels (SetFont by path), a two-line button, the honor line with its number (dropdown rows English): ours in a Cyrillic font ->"
        .. " the path font set again keeps it -> held English -> released ours -> off English in its own font -> on ours", #seq == 0,
        table.concat(seq))
    return out
end

-- 7: the item tooltip's BiS lines (a post-call): ours; the item's name and a line nobody knows stay; English held and off.
R[7] = function()
    local s, out = S(), {}
    local function Lines()
        s.ItemTip()
        M.wait(0.1)
        return M.tip()
    end
    local en = { "Quixsword|", " |", string.format(s.LIT.tipHead, s.LIT.tipPhase) .. "|" .. s.LIT.tipRank, "|TInterface\\Icons\\x:14|t " .. s.LIT.spec .. " |1" }
    local uk = { "Quixsword|", " |", string.format(LITUK.tipHead, LITUK.tipPhase) .. "|" .. LITUK.tipRank,
        "|TInterface\\Icons\\x:14|t " .. LITUK.spec .. " |1" }
    local function Same(got, want)
        for i = 1, #want do if got[i] ~= want[i] then return false, tostring(got[i]) end end
        return true, ""
    end
    local ok1, d1 = Same(Lines(), uk)
    Res(out, "BiS tooltip lines are ours (header with the phase word, rank, spec with its icon), the item's name untouched", ok1, d1)
    M.key(true)
    local ok2, d2 = Same(Lines(), en)
    M.key(false)
    Res(out, "BiS tooltip lines on the hold key: English", ok2, d2)
    M.uadd("off")
    local ok3, d3 = Same(Lines(), en)
    M.uadd("on")
    Res(out, "BiS tooltip lines off: English", ok3, d3)
    s.ItemTip("Wibble")
    local t = M.tip()
    Res(out, "a spec word nobody knows leaves its line English (no half line)", not (Cyr(t[4]) and Latin(t[4])), t[4])
    GameTooltip:SetOwner(UIParent) GameTooltip:AddLine(s.LIT.tipRank) GameTooltip:Show()
    local o1 = GameTooltipTextLeft1:GetText()           -- the left text alone (M.tip() glues the right one with "|")
    Res(out, "the same words from other code than the BiS lines are still ours or left whole (never broken)",
        o1 == s.LIT.tipRank or o1 == LITUK.tipRank, o1)
    s.MinimapTip()
    local m = { GameTooltipTextLeft1:GetText() or "", GameTooltipTextLeft2:GetText() or "" }
    Res(out, "the minimap tip: the header copied at load and the entry built at each draw are ours", m[1] == "|cff00FF00" .. UK.head .. "|r"
        and m[2] == string.format("|cFFCFCFCF%s:|r %s", UK.click, UK.rate), m[1] .. " " .. m[2])
    M.key(true)
    s.MinimapTip()
    local held = { GameTooltipTextLeft1:GetText() or "", GameTooltipTextLeft2:GetText() or "" }
    M.key(false)
    Res(out, "the minimap tip on the hold key: English", held[1] == s.mm.head
        and held[2] == string.format("|cFFCFCFCF%s:|r %s", s.T.click, s.T.rate), held[1] .. " " .. held[2])
    GameTooltip:Hide()
    return out
end

-- 8: a print with its prefix: ours, the prefix and a free name kept; English held and off.
R[8] = function()
    local s, out = S(), {}
    local function Say() local n = #H.chat s.Say("module", "Zorp Board") return H.chat[n + 1] end
    local P, en = s.PREFIX, string.format(s.T.module, "Zorp Board")
    -- The module has no chat hook (by design): its prints and the /al help stay English, on, held, off; no throw, no box.
    Res(out, "a print of the addon (chat) stays English by design, its prefix and free name kept", Say() == P .. string.format(s.T.module, "Zorp Board"), Say())
    local n = #H.chat
    print(en)
    Res(out, "the same English from another addon (no prefix) is left alone", H.chat[n + 1] == en, H.chat[n + 1])
    M.key(true)
    local held = Say()
    M.key(false)
    M.uadd("off")
    local off = Say()
    M.uadd("on")
    Res(out, "a print held and off: the English line", held == P .. en and off == P .. en, held .. " | " .. off)
    return out
end

-- 9: a fight: on in a fight builds nothing and breaks nothing; a folder asked to load in a fight loads after it with ours
-- (no English copy first); off in a fight.
R[9] = function()
    local s, out, fight = S(), {}, InCombatLockdown
    M.uadd("off")
    InCombatLockdown = function() return true end
    M.uadd("on")
    local mid = #M.Faults()
    s.Forget()
    local started = s.Load("Data")
    InCombatLockdown = fight
    local waiting = s.data == nil
    H.fire("PLAYER_REGEN_ENABLED")
    M.wait(0.4)
    local bad = Diff(M.wantData(true), s.Snap(), "^G:")
    Res(out, "on in a fight: no box in the fight; a folder asked in the fight loads when it ends, ours from its first copy",
        mid == 0 and not started and waiting and #bad == 0 and #Diff(M.want(true), s.Snap(), "^[GWA]") == 0,
        mid .. " " .. tostring(started) .. tostring(waiting) .. Show(bad))
    s.OpenBis() M.wait(0.2)
    local ours = s.bis[#s.bis].show:GetText() == LITUK.show
    InCombatLockdown = function() return true end
    M.uadd("off")
    -- The walker gives the English back at once, even in a fight (SetText on its labels: nothing protected), so in the
    -- fight it is all English in its own font, or all still ours in a Cyrillic font: never a mix, never a box.
    local mid, en = Diff(M.en, s.Snap(), "^[GWB]"), M.Faults("off")
    local whole = (#mid == 0 and #en == 0) or (Cyr(s.bis[#s.bis].show:GetText()) and #M.Faults() == 0)
    InCombatLockdown = fight
    H.fire("PLAYER_REGEN_ENABLED")
    M.wait(0.4)
    local after, done = M.Faults("off"), Diff(M.en, s.Snap(), "^[GWB]")
    M.uadd("on")
    Res(out, "off in a fight with the BiS frame open: whole English or whole ours in the fight, no box; English in its own font after",
        ours and whole and #after == 0 and #done == 0, tostring(ours) .. " " .. Show(mid) .. Show(en) .. " / " .. Show(after) .. Show(done))
    return out
end

-- 10: odd values: nil, numbers, a very long text, marks, format characters, control bytes, a made-up Cyrillic line already
-- ours, through the places it draws; nothing throws, the state after is the same.
R[10] = function()
    local s, out, bad = S(), {}, {}
    local odd = { "", " ", "\n", "%s", "%d %s", "|", "||", "|cff", "|T|t", "\0", "a\0b", string.rep("Wibble ", 400), string.rep("|", 300),
        "\208", "\208\154", "Wibble\255", "5", "0.5", "-1", "1e9", "Хитка", s.LIT.show .. "\n" .. s.LIT.mine, s.LIT.show .. " ", " " .. s.LIT.show }
    local o = s.bis[#s.bis] or s.OpenBis()
    for i, text in ipairs(odd) do
        for _, fs in ipairs({ o.show, s.bar, s.rows[1] and s.rows[1].text or o.mine }) do
            local ok, err = pcall(fs.SetText, fs, text)
            if not ok then bad[#bad + 1] = "SetText" .. i .. ":" .. tostring(err):sub(1, 40) end
        end
        local ok = pcall(s.Say, "module", text)
        if not ok then bad[#bad + 1] = "Say" .. i end
    end
    for _, v in ipairs({ 0, 5, -1, 1e300, true, false }) do
        if not pcall(o.show.SetText, o.show, v) then bad[#bad + 1] = "value " .. tostring(v) end
    end
    pcall(o.show.SetText, o.show, nil)
    for i = 1, 40 do pcall(s.ItemTip, odd[i % #odd + 1]) end
    o.show:SetText(s.LIT.show) s.Bar("")
    s.OpenPhases()
    M.wait(0.3)
    Res(out, "odd values (empty, marks, format and control bytes, 2800-character texts, numbers, booleans, nil) throw nothing", #bad == 0, Show(bad))
    Res(out, "after them: ours as before, no box", o.show:GetText() == LITUK.show and #M.Faults() == 0, tostring(o.show:GetText()) .. Show(M.Faults()))
    return out
end

-- 11: off and on 100 times (every second in a fight): English exactly after off, ours exactly after on, nothing piles up.
R[11] = function()
    local s, out, fight = S(), {}, InCombatLockdown
    s.Forget() s.Load("Data") s.Fresh("Options") s.OpenBis() s.OpenPhases()
    -- The harness's own log of every SetText (H.textLog, about 9 KB a round here) is not the module's memory.
    local function Logs() if type(H.textLog) == "table" then wipe(H.textLog) end end
    Logs()
    collectgarbage()
    local before = collectgarbage("count")
    local bad
    local fav, favBad = s.favText, {}
    local function Fav(tag) if fav:GetText() ~= s.T.head then favBad[#favBad + 1] = tag .. ":" .. tostring(fav:GetText()) end end
    Fav("on")
    for i = 1, 100 do
        Logs()
        if i % 2 == 0 then InCombatLockdown = function() return true end end
        M.uadd("off")
        InCombatLockdown = fight
        if i % 2 == 0 then H.fire("PLAYER_REGEN_ENABLED") end
        M.uadd("on")
        if i % 25 == 0 then
            M.wait(0.1)
            Fav("round" .. i)
            local d = Diff(M.want(true), s.Snap(), "^[GWA]")
            if #d > 0 and not bad then bad = "round " .. i .. " on: " .. Show(d) end
        end
    end
    InCombatLockdown = fight
    M.wait(0.5)
    local d = Diff(M.want(true), s.Snap(), "^[GWA]")
    local f = M.Faults()
    Logs()
    collectgarbage()
    Res(out, "off/on x100 (half of them in a fight): ours exactly at the end, no box", not bad and #d == 0 and #f == 0, tostring(bad) .. Show(d) .. Show(f))
    Fav("end")
    M.uadd("off")
    local e = Diff(M.en, s.Snap(), "^[AGKOWBR]")
    Fav("off")
    M.uadd("on")
    M.wait(0.3)
    Fav("on again")
    Res(out, "the favourites list window's drop-down text (the player's list name, equal to a word of ours) stays as typed: on, after walks, off, on again",
        #favBad == 0, Show(favBad))
    Res(out, "after x100, one more off: English exactly", #e == 0, Show(e))
    Logs()
    collectgarbage()      -- else the last off and on's garbage (about 2 MB) is what this counts, not what stays (61 KB)
    local grown = collectgarbage("count") - before
    Res(out, "memory after x100 on and off grows by less than 256 KB", grown < 256, grown)
    return out
end

-- 12 (last): 5 errors turn the module off: English back everywhere.
R[12] = function()
    local s, out, ns, U = S(), {}, H.ns.UADD_AtlasLoot, UADD
    for i = 1, 6 do pcall(U.Fault, "alf", "planted error " .. i) end
    M.wait(0.3)
    local bad, f = Diff(M.en, s.Snap(), "^[AGKOWBR]"), M.Faults("off")
    Res(out, "5 errors turn the module off: the English back, no box", not ns.On() and #bad == 0 and #f == 0,
        tostring(ns.On()) .. " " .. Show(bad) .. " " .. Show(f))
    return out
end
