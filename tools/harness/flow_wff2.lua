-- Steps 8-12 of flow_wff.py (helpers and steps 1-7, 13 are in flow_wff.lua; they are read through HARNESS.wff).
-- The stand-in and the module are looked up when a step runs (M.inject sets M.S, M.T, M.U).
-- No English of WoW Forever Fitness here: the stand-in's texts are read from WoWForeverFitnessStandIn.T.
local H = HARNESS
local M = H.wff
local R, UK = M.R, M.UK
local CyrFont, Res, Uadd, Latin = M.CyrFont, M.Res, M.Uadd, M.Latin

-- 8: boxes. Our words with each mark our font may lack, and a 250-character text: whole, in a Cyrillic font, never English
-- half-and-half; the mark itself may be swapped (U.Glue / U.CharFix), the letters stay.
R[8] = function()
    local out, bad = {}, {}
    for i, uk in ipairs(M.BOX_MARKS) do
        local en = "Wobbly mark case " .. i
        local got, cyr = M.boxcase(en, uk)
        if type(got) ~= "string" or got == "" or got == en or not cyr or not got:find("Гаджет", 1, true) then bad[#bad + 1] = i end
    end
    Res(out, "each mark text is ours, whole, in a Cyrillic font", #bad == 0, "bad: " .. table.concat(bad, ","))
    local long, cyr = M.boxcase("Wobbly long case", M.BOX_LONG)
    Res(out, "a 250-character text is ours or whole English, in a Cyrillic font when ours",
        (long == M.BOX_LONG and cyr) or long == "Wobbly long case", tostring(long):sub(1, 40))
    M.inject()
    return out
end

-- 9: the addon's latin-only font title (the History row), drawn from the SAVED English debt Type.
R[9] = function()
    local S, T, out = M.S, M.T, {}
    S.Rows() M.wait(0.1)
    local ours = S.rowTitle:GetText()
    Res(out, "History row title (FRIZQT, saved Type): ours, in a Cyrillic font", ours == UK.debtType and CyrFont(S.rowTitle),
        tostring(ours) .. " | " .. tostring(S.rowTitle:GetFont()))
    Res(out, "the saved debt Type is still the English (never rewritten)", WFF_GlobalDB.debts[1].Type == S.STORED,
        WFF_GlobalDB.debts[1].Type)
    M.key(true)
    local held, hfont = S.rowTitle:GetText(), Latin(S.rowTitle)
    M.key(false)
    Res(out, "hold key: the row is English in the addon's font", held == T.debtType and hfont, tostring(held))
    Res(out, "the row is ours again on release", S.rowTitle:GetText() == UK.debtType and CyrFont(S.rowTitle), "")
    Uadd("off")
    local off, ofont = S.rowTitle:GetText(), Latin(S.rowTitle)
    S.Rows() M.wait(0.1)
    local again, afont = S.rowTitle:GetText(), Latin(S.rowTitle)
    Uadd("on")
    Res(out, "off: the row is English and the addon's font back", off == T.debtType and ofont, tostring(off))
    Res(out, "off: the row drawn again stays English in its font", again == T.debtType and afont, tostring(again))
    S.Rows() M.wait(0.1)
    Res(out, "on: a row drawn again is ours in a Cyrillic font", S.rowTitle:GetText() == UK.debtType and CyrFont(S.rowTitle), "")
    return out
end

-- 10: a header made with string.upper (the English is upper-case, ours is its own upper-case word), a stat template
-- with a value slot, a line with a free name slot, a bullet line (the mark may be swapped, the words are ours).
R[10] = function()
    local S, T, out = M.S, M.T, {}
    S.Rows() M.wait(0.1)
    Res(out, "an upper-case header is our upper-case word", S.header:GetText() == UK.headUp, S.header:GetText())
    Res(out, "a template with a value slot: ours, the number kept", S.stat:GetText() == string.format(UK.stat, 12), S.stat:GetText())
    Res(out, "a line with a free name (a player): ours around it", S.named:GetText() == string.format(UK.named, "Quix"), S.named:GetText())
    Res(out, "a bullet line is ours, in a Cyrillic font", S.bullet:GetText() == UK.bullet and CyrFont(S.bullet), S.bullet:GetText())
    S.stat:SetText("Plonked: wibble gizmos")
    S.named:SetText("Gizmo of the wobbly kind")
    M.wait(0.1)
    Res(out, "a template filled with other English stays whole English", S.stat:GetText() == "Plonked: wibble gizmos" and
        S.named:GetText() == "Gizmo of the wobbly kind", S.stat:GetText() .. " | " .. S.named:GetText())
    S.Rows() M.wait(0.1)
    M.key(true)
    local hh = S.header:GetText() .. " | " .. S.stat:GetText() .. " | " .. S.bullet:GetText()
    local held = S.header:GetText() == S.Upper and S.stat:GetText() == string.format(T.stat, 12) and S.bullet:GetText():find("Plonk a gizmo first", 1, true) ~= nil  -- the mark may be swapped: the held English stays in our font (no boxes)
    M.key(false)
    Res(out, "hold key: header, stat and bullet are English", held, hh)
    Res(out, "on release: ours", S.header:GetText() == UK.headUp and S.bullet:GetText() == UK.bullet, "")
    -- The F.A.Q. search's orange is also an orange the addon writes in its own texts (keyed with it): the text as it
    -- is first, ours whole; a body the search marked has no answer as it is, so it is asked with the mark out.
    local ns, U = H.ns.UADD_WoWForeverFitness, UADD
    local orange, body = "|cffff8000Wobbly orange motto|r", "Wobbly gizmo body"
    ns.WFF["Code." .. U.Hash(orange)] = "|cffff8000Хиткий помаранчевий девіз|r"
    ns.WFF["Code." .. U.Hash(body)] = "Тіло хиткого гаджета"
    ns.Words.Forget()
    S.title:SetText(orange) M.wait(0.1)
    local o = S.title:GetText()
    S.title:SetText("Wobbly |cffff8000giz|rmo body") M.wait(0.1)
    local b = S.title:GetText()
    S.Redraw() M.wait(0.1)
    Res(out, "an orange text of its own (keyed with the colour) is ours", o == "|cffff8000Хиткий помаранчевий девіз|r", o)
    Res(out, "a body the F.A.Q. search marked is ours", b == "Тіло хиткого гаджета", b)
    return out
end

-- 11: a popup (made by the addon's own StaticPopupDialogs entry): the text with bullets and a mid-sentence break.
R[11] = function()
    local S, T, out = M.S, M.T, {}
    S.Pop("3") M.wait(0.2)
    local want = string.format(UK.pop, "3")
    Res(out, "a popup text with its slot and line breaks is ours, whole", M.popup() == want, tostring(M.popup()))
    M.key(true)
    local held = M.popup()
    M.key(false)
    Res(out, "hold key: the popup text is English", held == string.format(T.pop, "3"), tostring(held))
    Res(out, "on release: ours again", M.popup() == want, tostring(M.popup()))
    Uadd("off")
    local off = M.popup()
    S.Pop("3") M.wait(0.2)
    local shown = M.popup()
    Uadd("on")
    StaticPopup_Hide("WFF_BANKRUPTCY")
    Res(out, "off: the popup is English, a new one too", off == string.format(T.pop, "3") and shown == off, tostring(shown))
    return M.picker(out)
end

-- 11 (on): the daily picker, made late as the addon makes it (its skin's post-hook lays it out again: every text set
-- again). Title, help line and both buttons ours, in a Cyrillic font; hold, off and on.
local PICK = { pickTitle = "Хитка добірка сьогодні?", pickHelp = "Кожен гаджет сьогодні — з цієї добірки.",
    pickSide = "Бік плонку", pickNever = "Більше не плонкати — випадкові гаджети" }
function M.picker(out)
    local S, T, U, ns = M.S, M.T, UADD, H.ns.UADD_WoWForeverFitness
    for k, uk in pairs(PICK) do ns.WFF["Code." .. U.Hash(T[k])] = uk end
    ns.Words.Forget()
    -- As at login: a roots walk over its kept hidden pages (3000 frames) still goes on when the picker is made.
    local bulk = CreateFrame("Frame", nil, S.main)
    bulk:Hide()
    for _ = 1, 3000 do CreateFrame("Frame", nil, bulk) end
    ns.Screen.W.Later() M.wait(0.05)
    local f = S.Picker() M.wait(0.2)
    bulk:SetParent(UIParent)          -- out of the roots again: the later steps walk as before
    local function Get() return { f.title:GetText(), f.help:GetText(), f.buttons[1]:GetText(), f.buttons[2]:GetText() } end
    local function Is(list, src)
        for i, k in ipairs({ "pickTitle", "pickHelp", "pickSide", "pickNever" }) do if list[i] ~= src[k] then return false end end
        return true
    end
    local function Cyr() return CyrFont(f.title) and CyrFont(f.help) and CyrFont(f.buttons[2]:GetFontString()) end
    local got = Get()
    Res(out, "picker made late, laid out again by its skin: title, help, buttons ours, in a Cyrillic font",
        Is(got, PICK) and Cyr(), table.concat(got, " | "))
    f:Hide() S.Picker() M.wait(0.2)
    Res(out, "picker shown again: ours", Is(Get(), PICK), table.concat(Get(), " | "))
    M.key(true)
    local held = Get()
    M.key(false)
    Res(out, "picker, hold key: English", Is(held, T), table.concat(held, " | "))
    Res(out, "picker, release: ours", Is(Get(), PICK), table.concat(Get(), " | "))
    Uadd("off")
    local off = Get()
    f:Relayout() M.wait(0.2)
    local again = Get()
    Uadd("on")
    Res(out, "picker, off: English, laid out again too", Is(off, T) and Is(again, T), table.concat(again, " | "))
    Res(out, "picker, on: ours", Is(Get(), PICK), table.concat(Get(), " | "))
    f:Hide()
    return out
end

-- 12: the player's own text (an edit box) is never changed, even when it equals one of our keys.
R[12] = function()
    local S, T, out = M.S, M.T, {}
    S.note:SetText(T.say) S.note:ClearFocus() M.wait(0.1)
    Res(out, "an edit box with the player's text is not changed", S.note:GetText() == T.say, S.note:GetText())
    S.note:SetText("Wibble plonk") S.note:ClearFocus() M.wait(0.1)
    Res(out, "any other player's text stays as typed", S.note:GetText() == "Wibble plonk", S.note:GetText())
    return out
end
