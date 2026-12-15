-- More of flow_wfit.lua (split for the size budget): the box cases and steps 9-15 and 8. flow_wfit.py runs it right
-- after flow_wfit.lua; the stand-in, UADD, the module and its texts come from M.ctx() (set by M.inject()), the helpers
-- from M.lib. No English of WoW Fitness here: the stand-in's texts are read from WoWFitnessStandIn.T.
local H = HARNESS
local M = H.wfit
local R, UK, L = M.R, M.UK, M.lib
local Res, CyrFont, Key, Uadd, HasCyr, Half = L.Res, L.CyrFont, L.Key, L.Uadd, L.HasCyr, L.Half
local AllIs, Texts, Show = L.AllIs, L.Texts, L.Show
local S, U, ns, T
local function Ctx() S, U, ns, T = M.ctx() return S end

-- Box cases: texts with marks our fonts may lack, and one 250-character text, each through the stand-in's path of the
-- risk (scan_addon --kind boxes): the text is first English, our data gives it as the case, and it is read back drawn.
M.BOX_MARKS = { "Гаджет « 5", "Гаджет » 5", "Гаджет ’ 5", "Гаджет № 5", "Гаджет … 5", "Гаджет ʼ 5", "Гаджет · 5", "Гаджет − 5" }
M.BOX_LONG = ("Хитка дошка гаджетів плонкає «тихо» — №5… "):rep(5) .. "Хитка дошка гаджетів плонкає «тихо» — №5"
M.BOX_CASES = {}
local boxn = 0
-- risk -> the stand-in's own place for that kind of text
local PLACE = {
    cut = function() return S.alines[2] end,                 -- an alert line (no width limit; the real cut is ASCII)
    input = function() return S.edit.hint end,               -- the placeholder of an edit box
    mark = function() return S.title end,                    -- a label with a mark (U+00B7 and the like)
    setfont = function() return S.check.text end,            -- a label whose SetFontObject comes after its text
    long = function() return S.hof end,
}
function M.boxcase(risk, text)
    if not Ctx() then M.inject() Ctx() end
    boxn = boxn + 1
    local en = "Boxcase wibble " .. boxn
    ns.WFIT[Key(en)] = text
    ns.Words.Forget()
    if risk == "menu" then      -- the module's menu hook (Menu.lua) turns the title row into the case
        ns.WFIT[Key(T.menutitle)] = text
        ns.Words.Forget()
        S.Menu()
        local fs = H.compositor.rows()[1]
        local got, cyr = fs and fs:GetText(), fs and CyrFont(fs)
        local ok, fixed = pcall(U.CharFix.Fix, text, fs and (fs:GetFont()), true)    -- the row's look-alike (U.MenuRow)
        H.compositor.close()
        ns.WFIT[Key(T.menutitle)] = UK.menutitle
        ns.Words.Forget()
        return (got == text or ok and got == fixed) and text or false, cyr
    end
    local fs = (PLACE[risk] or PLACE.mark)()
    ns.Screen.W.Hook(fs)
    fs:SetText(en)
    if risk == "setfont" then fs:SetFontObject("GameFontHighlightSmall") end
    local got, cyr = fs:GetText(), CyrFont(fs)
    S.Redraw()
    -- A mark the drawn file lacks gets the core's swap (U.Glue, lesson 51) or look-alike (U.CharFix, lesson 76): that
    -- is the text whole, with no box.
    local swapped = U.Glue.Swap(text) or text
    local ok, fixed = pcall(U.CharFix.Fix, swapped, (fs:GetFont()), true)
    if got ~= text and ok and got == fixed then got = text end
    return got, cyr
end
-- Where each risk of tools/scan_addon.py --kind boxes is covered (the real file:line is in the hand-off, section 5).
for _, c in ipairs({ { "cut", "Core.lua:389" }, { "cut", "UI/QuickPanel.lua:148" }, { "input", "UI/SettingsTab.lua:301" },
    { "input", "UI/SettingsTab.lua:409" }, { "input", "UI/Widgets.lua:183" }, { "mark", "Locales.lua:258" },
    { "mark", "Locales.lua:556" }, { "mark", "UI/Challenges.lua:228" }, { "mark", "UI/StatsTab.lua:140" },
    { "mark", "UI/SettingsTab.lua:497" }, { "mark", "UI/SummaryTab.lua:213" }, { "menu", "Share.lua:268" },
    { "menu", "UI/QuickPanel.lua:65" }, { "menu", "UI/Widgets.lua:159" }, { "setfont", "UI/SettingsTab.lua:571" },
    { "setfont", "UI/Widgets.lua:119" } }) do
    M.BOX_CASES[#M.BOX_CASES + 1] = { risk = c[1], at = c[2], text = M.BOX_LONG }
end

-- ── steps 9-15 and 8 ────────────────────────────────────────────────────────────────────────

-- The quick panel: title, glued line, preset button (a saved name), quote.
R[9] = function()
    Ctx()
    local out = {}
    S.Redraw() M.wait(0.1)
    local line = S.qline:GetText()
    Res(out, "quick panel: title and quote are ours", S.qtitle:GetText() == UK.qtitle and S.qquote:GetText() == UK.quote,
        tostring(S.qtitle:GetText()) .. " | " .. tostring(S.qquote:GetText()))
    -- The glued exercise-line splitter (label, " + ", unit letters, note, word order) is in the runtime's Words.lua.
    Res(out, "line: the glued exercise line is whole Ukrainian with every piece ours", HasCyr(line) and line:find(UK.ev, 1, true)
        and line:find(UK.ex1, 1, true) and line:find(UK.ex2, 1, true) and not Half(line), line)
    Res(out, "the glued exercise line is never a half line", not Half(line), line)
    return out
end

-- The alert: 3 huge lines, a glued line, held and off.
R[10] = function()
    Ctx()
    local out = {}
    local fs = S.Alert()
    M.wait(0.2)
    local on, font = fs:GetText(), CyrFont(fs)
    M.key(true)
    local held, heldFont = fs:GetText(), CyrFont(fs)
    M.key(false)
    local back = fs:GetText()
    Res(out, "alert: the glued line is not half, in a Cyrillic font", not Half(on) and (not HasCyr(on) or font), on)
    Res(out, "alert: held gives the exact English in our font", held == S.Standard() and (heldFont or not HasCyr(on)), held)
    Res(out, "alert: ours again on release", back == on, back)
    return out
end

-- Glued line shapes: an unknown piece, a custom exercise name typed by the player (never changed), odd amounts.
R[11] = function()
    Ctx()
    local out = {}
    local fs, custom = S.alines[3], S.CUSTOM
    local function Put(parts)
        local line = S.Line(T.ev, parts)
        fs:SetText(line)
        M.wait(0.1)
        return line, fs:GetText()
    end
    local line, got = Put({ S.Part(20, "s", T.ex1), S.Part(3, "", custom) })
    Res(out, "a custom name typed by the player stays as typed in a glued line", got:find(custom, 1, true) ~= nil and not Half(got, custom), got)
    line, got = Put({ S.Part(20, "s", "Wibble unknown thing") })
    Res(out, "a line with a piece we have no row for: whole English or no half line", got == line or not Half(got), got)
    local huge = 2 ^ 53
    line, got = Put({ S.Part(string.format("%d", huge), "m", T.ex2), S.Part(0, "", T.ex1), S.Part(-1, "s", T.ex2) })
    Res(out, "huge, zero and negative amounts: no half line", got == line or not Half(got), got)
    line, got = Put({ S.Part(1, "", T.ex1), S.Part(2, "", T.ex2), S.Part(3, "", T.ex1), S.Part(4, "", T.ex2) })
    Res(out, "4 parts: no half line", got == line or not Half(got), got)
    fs:SetText("")
    return out
end

-- Player text: a custom exercise name, one equal to a word of ours, an edit box, a saved preset name (lessons 13, 14).
R[12] = function()
    Ctx()
    local out = {}
    S.Custom("Sprocket spin")
    M.wait(0.1)
    Res(out, "a custom exercise name is shown as typed", S.crow:GetText() == "Sprocket spin", S.crow:GetText())
    -- Place-based PlayerLabel (Screen.lua): the same text as one of ours, in the custom-exercise row, stays as typed.
    S.Custom(T.button)
    M.wait(0.1)
    local same = S.crow:GetText()
    -- Lesson 13 in a plain label (no Place row): the Settings event dropdown's button shows the bare name.
    S.evdrop.fs:SetText(T.button)
    M.wait(0.1)
    local plain = S.evdrop.fs:GetText()
    S.Custom("Sprocket spin")
    Res(out, "player: a custom name equal to one of our words stays as typed", same == T.button, same)
    Res(out, "custom: that name in a plain label (the event dropdown) stays as typed", plain == T.button, plain)
    -- A line kept English before its custom name existed is asked again once the player adds it (Words Names).
    local fs, newname = S.alines[3], "Gear grind"
    local line = S.Line(T.ev, { S.Part(3, "", newname) })
    fs:SetText(line) M.wait(0.1)
    local before = fs:GetText()
    S.Custom(newname)
    fs:SetText(line) M.wait(0.1)
    local after = fs:GetText()
    S.Custom("Sprocket spin")
    fs:SetText("")
    Res(out, "custom: a line kept English before the name was added is ours after", before == line and HasCyr(after)
        and after:find(UK.ev, 1, true) and after:find(newname, 1, true) and not Half(after, newname),
        tostring(before) .. " | " .. tostring(after))
    S.edit:SetText(T.button)
    M.wait(0.1)
    Res(out, "an edit box never changes what is typed in it", S.edit:GetText() == T.button, S.edit:GetText())
    S.edit:SetText("")
    Res(out, "the saved preset name is never written back", WoWFitnessDB.presets[1].name == T.preset, WoWFitnessDB.presets[1].name)
    -- A preset the player named like one of our words, on the preset dropdown (by its place: the row's .dd).
    S.preset.fs:SetText(T.button) M.wait(0.1)
    local named = S.preset.fs:GetText()
    S.preset.fs:SetText(WoWFitnessDB.presets[1].name) M.wait(0.1)
    Res(out, "preset: a preset named like one of our words stays as typed", named == T.button, named)
    local p1, p2 = S.preset.fs:GetText(), S.qpreset.fs:GetText()
    Res(out, "the preset button shows the saved name whole (English, or ours in no half form)", (p1 == T.preset or p1 == UK.preset)
        and (p2 == T.preset or p2 == UK.preset), tostring(p1) .. " | " .. tostring(p2))
    return out
end

-- Popups: the 12 WOWFITNESS_* names in Chat.lua POPUPS (the stand-in has WOWFITNESS_RESET).
R[13] = function()
    Ctx()
    local out = {}
    S.Popup()
    M.wait(0.2)
    local shown, font = StaticPopup1.text:GetText(), CyrFont(StaticPopup1.text)
    M.key(true)
    local held = StaticPopup1.text:GetText()
    M.key(false)
    local back = StaticPopup1.text:GetText()
    Uadd("off")
    local off, offFont = StaticPopup1.text:GetText(), CyrFont(StaticPopup1.text)
    Uadd("on")
    StaticPopup_Hide("WOWFITNESS_RESET")
    Res(out, "popup: its text is ours in a Cyrillic font", shown == UK.popup and font, tostring(shown))
    Res(out, "popup: English while the hold key is held, ours on release", held == T.popup and back == UK.popup,
        tostring(held) .. " | " .. tostring(back))
    Res(out, "its popup: off gives the English and its font back", off == T.popup and not offFont, tostring(off))
    return out
end

-- The menu hook (Menu.lua: a post-hook on Menu.PopulateDescription for its windows' menus, lessons 38, 72).
R[14] = function()
    Ctx()
    local out = {}
    local bad0 = #H.compositor.bad
    S.Menu()
    M.wait(0.2)
    local rows = H.compositor.rows()
    local got = { rows[1] and rows[1]:GetText(), rows[2] and rows[2]:GetText(), rows[3] and rows[3]:GetText() }
    local want = { UK.menutitle, UK.menu1, UK.menu2 }
    local ours = got[1] == want[1] and got[2] == want[2] and got[3] == want[3]
    local cyr = rows[1] and rows[2] and rows[3] and CyrFont(rows[1]) and CyrFont(rows[2]) and CyrFont(rows[3])
    Res(out, "menu: the rows are ours in a Cyrillic font", ours and cyr, Show(got))
    Res(out, "the game's menu forbids SetFont and CreateFontString: the module touches none", #H.compositor.bad == bad0,
        H.compositor.bad[bad0 + 1])
    H.compositor.close()
    Uadd("off")
    S.Menu()
    local off = H.compositor.rows()
    Res(out, "menu: off gives the English", off[1] and off[1]:GetText() == T.menutitle and off[2]:GetText() == T.menu1,
        off[1] and off[1]:GetText())
    H.compositor.close()
    Uadd("on")
    return out
end

-- Toggles many times, odd values, no Lua error (lesson 21).
R[15] = function()
    Ctx()
    local out, errs = {}, #H.errors
    for _ = 1, 40 do Uadd("off") Uadd("on") end
    Res(out, "off/on 40 times: ours at the end, no Lua error", AllIs(false) and #H.errors == errs, Show(Texts()) .. " | errors " .. (#H.errors - errs))
    errs = #H.errors
    local odd = { 0, 1e308, -1e308, 0 / 0, true, {}, function() end, ("wobble "):rep(400), "", " ", "%s %d", "|cffff0000", "\n\n" }
    for _, v in ipairs(odd) do
        pcall(ns.Words.Translate, v)
        pcall(S.title.SetText, S.title, v)
        pcall(S.alines[2].SetText, S.alines[2], v)
        pcall(S.Say, v)
    end
    pcall(S.title.SetText, S.title, nil)
    M.wait(0.2)
    S.title:SetText(T.title)
    S.alines[2]:SetText("")
    M.wait(0.2)
    Res(out, "nil, huge, NaN, tables, functions, long and odd texts: no Lua error of ours", #H.errors == errs,
        (H.errors[errs + 1] or {}).msg)
    Res(out, "after the odd values the title is ours again, in a Cyrillic font", S.title:GetText() == UK.title and CyrFont(S.title),
        S.title:GetText())
    return out
end

R[8] = function()
    Ctx()
    local mt = getmetatable(ns.WFIT)
    setmetatable(ns.WFIT, { __index = function() error("wfit: planted error") end })
    for i = 1, 6 do pcall(ns.Words.Translate, "Plonk wibble " .. i) end
    setmetatable(ns.WFIT, mt)
    M.wait(0.3) S.Redraw() M.wait(0.1)
    local ok, bad = AllIs(true)
    return Res({}, "5 errors turn the module off, English back", not ns.On() and ok, tostring(ns.On()) .. " | " .. tostring(bad))
end
