-- Steps 4-12 and 14 of flow_tmw.py (13: flow_tmw_game.lua) (helpers and steps 1-3 are in flow_tmw.lua; they are read through H.tmw).
local H = HARNESS
local M = H.tmw
local R, UK = M.R, M.UK
local Diff, Show, Faults, Res, Fonts, Cyr = M.Diff, M.Show, M.Faults, M.Res, M.Fonts, M.Cyr
local SKIP = { ["C:HEALTH.text"] = true }

-- The game's popups (as flow_bs.lua): StaticPopup1..4 with a text and four buttons; its OKAY global.
OKAY = rawget(_G, "OKAY") or "Okay"
local pops = {}
for i = 1, 4 do
    local d = _G["StaticPopup" .. i]
    if not rawget(d, "button1") then
        d.text = d:CreateFontString("StaticPopup" .. i .. "Text", "ARTWORK", "GameFontHighlight")
        for b = 1, 4 do
            local btn = CreateFrame("Button", "StaticPopup" .. i .. "Button" .. b, d)
            btn:GetFontString():SetFontObject(GameFontNormal)
            d["button" .. b] = btn
        end
    end
    d:Hide()
    pops[i] = d
end
function StaticPopup_Show(which, a1, a2)
    local info = StaticPopupDialogs[which]
    if not info then return end
    local d = pops[1]
    for _, p in ipairs(pops) do if p.which == which or not p:IsShown() then d = p break end end
    d.which = which
    d.text:SetText(string.format(info.text, a1 or "", a2 or ""))
    for b = 1, 4 do d["button" .. b]:SetText(info["button" .. b]) end
    d:Show()
    return d
end
function StaticPopup_Hide(which) for _, p in ipairs(pops) do if p.which == which then p:Hide() end end end

-- 4: the hold key: the whole English, then ours again.
R[4] = function()
    local S, out = TellMeWhenStandIn, {}
    S.OpenMenu({ UK.type, UK.row })
    M.key(true)
    local held, f = S.Snap(), Faults("held")
    M.key(false)
    local back = Diff(M.want(), S.Snap(), SKIP)
    Res(out, "hold key: every word English, exactly as without the module", #Diff(M.en, held) == 0, Show(Diff(M.en, held)))
    Res(out, "hold key: the drawn labels English, never Cyrillic in a font without it", #f == 0, Show(f))
    Res(out, "released: ours again", #back == 0, Show(back))
    S.Close()
    return out
end

-- 5: off and on, three times; off: its own font back on every drawn label; the same on the fourth.
R[5] = function()
    local S, out, bad = TellMeWhenStandIn, {}, {}
    S.OpenMenu({ UK.type, UK.row })
    for i = 1, 3 do
        M.uadd("off")
        local d, f = Diff(M.en, S.Snap()), Faults("off")
        if #d > 0 or #f > 0 then bad[#bad + 1] = "off" .. i .. ":" .. Show(d) .. Show(f) end
        S.OpenMenu({ TMW.L[S.KEYS.type], TMW.L[S.KEYS.row] })        -- opened while off: read from L, English, its own font
        if #Faults("off") > 0 then bad[#bad + 1] = "menu off " .. i .. ":" .. Show(Faults("off")) end
        M.uadd("on")
        local d2 = Diff(M.want(), S.Snap(), SKIP)
        if #d2 > 0 then bad[#bad + 1] = "on" .. i .. ":" .. Show(d2) end
    end
    Res(out, "off x3: English exactly, labels and menu rows English in their own font; on: ours exactly", #bad == 0, table.concat(bad, " "))
    S.OpenMenu({ UK.type, UK.row })
    Res(out, "on again: a menu opened now is ours in a Cyrillic font", M.labels().row1.ours and #Faults() == 0, Show(Faults()))
    S.Close()
    return out
end

-- 6: Options built while off stay English; off while built windows are drawn: English in their own font (lesson 45).
R[6] = function()
    local S, out = TellMeWhenStandIn, {}
    M.uadd("off")
    local o = S.LoadOptions()
    M.wait(0.2)
    Res(out, "Options built while off: English, its own font",
        not Cyr(o.label:GetText()) and not Cyr(o.big:GetText()) and #Faults("off") == 0, Show(Faults("off")))
    M.uadd("on")
    local o2 = S.LoadOptions()
    M.wait(0.2)
    Res(out, "built again after on: ours in a Cyrillic font, and no box on the old ones", o2.label:GetText() == UK.label
        and Fonts(o2.label, "GameFontNormal").ours and #Faults() == 0, Show(Faults()))
    return out
end

-- 7: TMW:Print has no hook of ours: it reads L when it prints. On: ours, its prefix kept, a free name slot kept; held and
-- off: the English; on again: ours.
R[7] = function()
    local S, out = TellMeWhenStandIn, {}
    local function Say(key, ...) local n = #H.chat S.Say(key, ...) return H.chat[n + 1] end
    local P, en = S.PREFIX, M.en["L:" .. S.KEYS.print]
    local mine, named = Say(S.KEYS.print), Say(S.KEYS.printf, "Zorp Group")
    Res(out, "TMW:Print on: its prefix kept, the text ours (no chat hook)", mine == P .. UK.print, mine)
    Res(out, "TMW:Print with a group name: ours, the name kept", named == P .. UK.printf:format("Zorp Group"), named)
    local n = #H.chat
    TMW:Print("Wibble plonk")
    Res(out, "a line it never had in its table is left alone", H.chat[n + 1] == P .. "Wibble plonk", H.chat[n + 1])
    n = #H.chat
    print(en)
    Res(out, "the same English without its prefix (another addon) is left alone", H.chat[n + 1] == en, H.chat[n + 1])
    M.key(true)
    local held = Say(S.KEYS.print)
    M.key(false)
    Res(out, "TMW:Print held: the English line", held == P .. en, held)
    M.uadd("off")
    local off = Say(S.KEYS.print)
    M.uadd("on")
    Res(out, "TMW:Print off: the English line", off == P .. en, off)
    Res(out, "TMW:Print on again: ours", Say(S.KEYS.print) == P .. UK.print, "")
    return out
end

-- 8: on in a fight: nothing breaks, no build or copies walk in the fight (lesson 36), ours when the fight ends.
R[8] = function()
    local S, out, fight, ns = TellMeWhenStandIn, {}, InCombatLockdown, H.ns.UADD_TellMeWhen
    M.uadd("off")
    InCombatLockdown = function() return true end
    M.uadd("on")
    local mid, walked = #Faults(), ns.Copies.Count() + ns.Static.Count()
    InCombatLockdown = fight
    H.fire("PLAYER_REGEN_ENABLED")
    M.wait(0.3)
    local bad = Diff(M.want(), S.Snap(), SKIP)
    Res(out, "turned on in a fight: no box in the fight, ours when it ends", mid == 0 and #bad == 0, mid .. " " .. Show(bad))
    Res(out, "turned on in a fight: the built lines and the copies wait for its end", walked == 0
        and ns.Copies.Count() > 0 and ns.Static.Count() > 0, walked .. " " .. ns.Copies.Count() .. " " .. ns.Static.Count())
    -- Off in a fight with its Options open: the redraw waits for the fight's end, so its labels and its button still
    -- show ours in the fight; they keep a Cyrillic font until the English is back, then their own (chaos, 2026-12-08).
    local o = S.LoadOptions()
    M.wait(0.2)
    InCombatLockdown = function() return true end
    M.uadd("off")
    local still, box = Cyr(o.button:GetText()), Faults()
    InCombatLockdown = fight
    H.fire("PLAYER_REGEN_ENABLED")
    M.wait(0.3)
    local after = Faults("off")
    M.uadd("on")
    Res(out, "turned off in a fight with its Options open: ours in a Cyrillic font in the fight, English in its own font after",
        still and #box == 0 and #after == 0, tostring(still) .. " " .. Show(box) .. " / " .. Show(after))
    return out
end

-- 9: the entry points the module gives: ns.Apply(false) then ns.Apply(true) is the same as off and on.
R[9] = function()
    local S, out, ns = TellMeWhenStandIn, {}, H.ns.UADD_TellMeWhen
    ns.Apply(false)
    local en = Diff(M.en, S.Snap())
    ns.Apply(true)
    local back = Diff(M.want(), S.Snap(), SKIP)
    Res(out, "ns.Apply(false): the English exactly; ns.Apply(true): ours exactly",
        #en == 0 and #back == 0, Show(en) .. " " .. Show(back))
    return out
end

-- 10: an open Options page redrawn in place (Redraw.lua; lessons 67, 71): on -> hold -> release -> off -> on; a page
-- built while held and shown; a page built hidden while held and shown only after the release.
R[10] = function()
    local S, out, K = TellMeWhenStandIn, {}, TellMeWhenStandIn.KEYS
    local en = function(role) return M.en["L:" .. K[role]] end
    local function State(o)
        local l, b, r, t = o.label:GetText(), o.big:GetText(), o.button:GetText(), o.frame.__title
        if l == UK.label and b == UK.type and r == UK.row and t == UK.label then return "ours" end
        if l == en("label") and b == en("type") and r == en("row") and t == en("label") then return "english" end
        return l .. "|" .. b .. "|" .. r .. "|" .. tostring(t)
    end
    local o, seq = S.LoadOptions(), {}
    local function Mark(tag, want, f)
        local got = State(o)
        local ff = f and #Faults(f) > 0 and Show(Faults(f)) or ""
        seq[#seq + 1] = (got == want and ff == "") and "" or (tag .. ":" .. got .. ff .. " ")
    end
    Mark("built", "ours")
    M.key(true) Mark("held", "english", "held")
    M.key(false) Mark("released", "ours")
    M.uadd("off") Mark("off", "english", "off")
    M.uadd("on") Mark("on", "ours")
    Res(out, "an open Options page: ours -> held English -> released ours -> off English -> on ours (labels, tip texts, fonts)",
        table.concat(seq) == "", table.concat(seq))
    local before = o.reloads
    M.key(true) M.key(false)
    Res(out, "the shown page is asked to refresh itself (RequestReload) on a change", o.reloads > before, o.reloads)
    M.key(true)
    local p = S.LoadOptions()                                        -- built and shown while held: English
    local was = p.label:GetText() == en("label")
    local q = S.LoadOptions(true)                                    -- built while held, not shown yet
    M.key(false)
    Res(out, "a page built and shown while held is ours after the release, in a Cyrillic font",
        was and p.label:GetText() == UK.label and p.frame.__title == UK.label and #Faults() == 0, p.label:GetText() .. Show(Faults()))
    q.frame:Show()
    M.wait(0.2)
    Res(out, "a page first shown after the release is ours when shown (OnShow), in a Cyrillic font",
        q.label:GetText() == UK.label and q.big:GetText() == UK.type and Fonts(q.label, "GameFontNormal").ours and #Faults() == 0,
        q.label:GetText() .. Show(Faults()))
    return out
end

-- 11: a copy its options made from L after our swap (built in step 2, while on: ours from the start), keyed by its
-- shown word: held and off give the English (key, text, tip), on and release ours.
R[11] = function()
    local S, out, K = TellMeWhenStandIn, {}, TellMeWhenStandIn.KEYS
    S.LoadOptions()
    M.wait(0.2)
    local en = function(role) return M.en["L:" .. K[role]] end
    local function State()
        local c = S.OptCopy()
        if not c then return "no copy" end
        if c.key == UK.lcType and c.text == UK.lcType and c.desc == UK.lcDesc then return "ours" end
        if c.key == en("lcType") and c.text == en("lcType") and c.desc == en("lcDesc") then return "english" end
        return tostring(c.key) .. "|" .. tostring(c.text) .. "|" .. tostring(c.desc)
    end
    local seq = {}
    local function Mark(tag, want) local got = State() if got ~= want then seq[#seq + 1] = tag .. ":" .. got end end
    Mark("built", "ours")
    M.key(true) Mark("held", "english")
    M.key(false) Mark("released", "ours")
    M.uadd("off") Mark("off", "english")
    M.uadd("on") Mark("on", "ours")
    Res(out, "an options copy keyed by its word: ours -> held English -> released ours -> off English -> on ours",
        #seq == 0, table.concat(seq, " "))
    return out
end

-- 12: its "restart needed" question (Popup.lua, U.Popups): its OKAY button and its text ours, a Cyrillic font on them;
-- English on the hold key and off (its own font), ours on release and on; shown while held: English, ours on release
-- with its file path kept.
R[12] = function()
    local S, out, K = TellMeWhenStandIn, {}, TellMeWhenStandIn.KEYS
    local en = function(role) return M.en["L:" .. K[role]] end
    local ver, okUk = TELLMEWHEN_VERSION_FULL, UADD.Glossary.Text("ui.ok")
    local d
    -- Held, our Cyrillic font may stay on English (U.FontsKept, lesson 32); off: its own font back.
    local function State(role, slotEn, slotUk, off)
        local t, b = d.text:GetText(), d.button1:GetText()
        local cyr = UADD.IsCyrFont((d.text:GetFont())) and UADD.IsCyrFont((d.button1:GetFontString():GetFont()))
        local any = UADD.IsCyrFont((d.text:GetFont())) or UADD.IsCyrFont((d.button1:GetFontString():GetFont()))
        if t == UK[role]:format(ver, slotUk) and b == okUk and cyr then return "ours" end
        if t == en(role):format(ver, slotEn) and b == OKAY and not (off and any) then return "english" end
        return tostring(t) .. "|" .. tostring(b) .. "|" .. tostring(cyr)
    end
    local seq = {}
    local function Mark(tag, want, ...)
        local got = State(...)
        if got ~= want then seq[#seq + 1] = tag .. ":" .. got end
    end
    d = S.MissingFile(true)
    M.wait(0.1)
    local req = { "pop", en("req"), UK.req }
    Mark("shown", "ours", unpack(req))
    M.key(true) Mark("held", "english", unpack(req))
    M.key(false) Mark("released", "ours", unpack(req))
    M.uadd("off") Mark("off", "english", "pop", en("req"), UK.req, true)
    M.uadd("on") Mark("on", "ours", unpack(req))
    StaticPopup_Hide("TMWOPT_RESTARTNEEDED")
    M.key(true)
    d = S.MissingFile(false)
    M.wait(0.1)
    local path = { "popNo", S.PATH, S.PATH }
    Mark("shown held", "english", unpack(path))
    M.key(false) Mark("released", "ours", unpack(path))
    StaticPopup_Hide("TMWOPT_RESTARTNEEDED")
    Res(out, "its restart question: ours (text, OKAY) -> held English -> released ours -> off English -> on ours; shown "
        .. "held: English, ours on release with its file path kept", #seq == 0, table.concat(seq, " "))
    return out
end

-- 13 and 14 are in flow_tmw_game.lua, 15 in flow_tmw_held.lua.
-- 16 (last): five errors turn the module off: English back everywhere.
R[16] = function()
    local S, out, ns, U = TellMeWhenStandIn, {}, H.ns.UADD_TellMeWhen, UADD
    for i = 1, 6 do pcall(U.Fault, "tmw", "planted error " .. i) end
    M.wait(0.3)
    local bad, f = Diff(M.en, S.Snap()), Faults("off")
    Res(out, "5 errors turn the module off: the English back, no box", not ns.On() and #bad == 0 and #f == 0,
        tostring(ns.On()) .. " " .. Show(bad) .. " " .. Show(f))
    return out
end
