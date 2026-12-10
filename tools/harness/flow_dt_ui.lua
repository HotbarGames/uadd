-- Steps 7, 8, 9, 11, 13, 14, 15 of flow_dt.py (options window, report window, box cases, dropdown rows), added to
-- HARNESS.dt of flow_dt.lua (run after it). The helpers come from M.h, the stand-in and module from M.S, M.T ... (set by inject).
local H = HARNESS
local M = H.dt
local R = M.R
local CyrFont, Res, Show, Uadd, Cyr, Same, Drawn, Backs, Key, UK =
    M.h.CyrFont, M.h.Res, M.h.Show, M.h.Uadd, M.h.Cyr, M.h.Same, M.h.Drawn, M.h.Backs, M.h.Key, M.h.UK
local S, T, Loc, ns
local function Ctx() S, T, Loc, ns = M.S, M.T, M.Loc, M.ns end

local function Page(i)
    local o = S.opt
    local p = { o.buttons[1].fs:GetText(), o.buttons[2].fs:GetText(), o.buttons[3].fs:GetText(), o.title:GetText() }
    if i == 1 then p[#p + 1] = o.toggle.widget:GetText()
    elseif i == 2 then p[#p + 1] = o.drop.label.widget:GetText() p[#p + 1] = o.drop.text:GetText()
    else p[#p + 1] = o.slider.label.widget:GetText() end
    return p
end
local function PageWant(i, w)
    local p = { w.sec1, w.sec2, w.sec3, w.title }
    if i == 1 then p[#p + 1] = w.toggle
    elseif i == 2 then p[#p + 1] = w.dropdown p[#p + 1] = w.modeA
    else p[#p + 1] = w.slider end
    return p
end

R[7] = function()
    Ctx()
    local out = {}
    S.OpenOptions() M.wait(0.4)
    Res(out, "options built at the first open: page 1 ours", Same(Page(1), PageWant(1, UK)), Show(Page(1)))
    Res(out, "options: a Cyrillic font on the page", CyrFont(S.opt.toggle.widget) and CyrFont(S.opt.buttons[1].fs), "")
    S.Select(2) M.wait(0.4)
    Res(out, "a hidden page shown later: label and dropdown choice ours", Same(Page(2), PageWant(2, UK)), Show(Page(2)))
    S.Select(3) M.wait(0.4)
    S.opt.slider:Set(8) M.wait(0.2)
    Res(out, "slider: label ours, the value text a plain number", Same(Page(3), PageWant(3, UK)) and S.opt.slider.amt:GetText() == "8"
        and not CyrFont(S.opt.slider.amt), Show(Page(3)) .. " | " .. tostring(S.opt.slider.amt:GetText()))
    Res(out, "a player's own text on a page stays", S.opt.text3:GetText() == S.NAME .. "'s profile" and not CyrFont(S.opt.text3), S.opt.text3:GetText())
    S.Select(1)
    local hit = S.opt.toggle.tipFrame
    hit:GetScript("OnEnter")(hit) M.wait(0.3)
    Res(out, "the option's tip, filled at hover, is ours", S.Cool.lines[1].L:GetText() == UK.desc and CyrFont(S.Cool.lines[1].L), S.Cool.lines[1].L:GetText())
    hit:GetScript("OnLeave")(hit)
    Res(out, "no mixed line, no Cyrillic in a Latin font", #Drawn() == 0, table.concat(Drawn(), "; "))
    return out
end

R[8] = function()
    Ctx()
    local out = {}
    S.Select(2) S.opt.drop:Open() M.wait(0.2)
    M.key(true)
    Res(out, "options held: English on the pages", Same(Page(2), PageWant(2, T)) and S.opt.drop.rows[1]:GetText() == T.modeA, Show(Page(2)))
    S.Select(3) M.wait(0.3)
    Res(out, "options held: a page shown now is English", Same(Page(3), PageWant(3, T)), Show(Page(3)))
    M.key(false)
    Res(out, "options: ours on the shown page on release", Same(Page(3), PageWant(3, UK)), Show(Page(3)))
    S.Select(2) M.wait(0.4)
    Res(out, "options: ours on a page shown after release", Same(Page(2), PageWant(2, UK)), Show(Page(2)))
    Uadd("off")
    Res(out, "options off: English and the addon's font on every page", Same(Page(2), PageWant(2, T)) and #Backs() == 0,
        Show(Page(2)) .. " | " .. table.concat(Backs(), "; "))
    S.Select(1) M.wait(0.3)
    Res(out, "options off: a page shown now is English", Same(Page(1), PageWant(1, T)), Show(Page(1)))
    Uadd("on") M.wait(0.3)
    Res(out, "options on: ours on the shown page again", Same(Page(1), PageWant(1, UK)), Show(Page(1)))
    S.CloseOptions()
    return out
end

local sent
local function Capture(on)
    if on then sent = {} S.realSend = SendChatMessage SendChatMessage = function(m) sent[#sent + 1] = m end
    else SendChatMessage = S.realSend end
end
R[9] = function()
    Ctx()
    local out = {}
    S.OpenReport() M.wait(0.4)
    Res(out, "report window: title and button ours, in a Cyrillic font", S.rep.title:GetText() == UK.report and S.rep.send:GetText() == UK.send
        and CyrFont(S.rep.title), S.rep.title:GetText() .. " | " .. S.rep.send:GetText())
    local function Send(name)
        Capture(true) S.SendReport() Capture(false)
        local bad = {}
        for _, l in ipairs(sent) do if Cyr(l) then bad[#bad + 1] = l end end
        Res(out, name .. ": a sent report is English, no Ukrainian", #sent == 5 and #bad == 0 and sent[1] == T.report and sent[2] == "1. Quix1 100" and sent[5] == T.total .. " 400", tostring(sent[1]) .. " | " .. Show(bad))
    end
    Send("report on")
    M.key(true) Send("report held") M.key(false)
    Uadd("off") Send("report off") Uadd("on")
    Res(out, "report on: Loc is never written", Loc.report == T.report, Loc.report)
    return out
end

R[11] = function()
    Ctx()
    local out, bad = {}, {}
    local cases = {}
    for _, t in ipairs(M.BOX_MARKS) do cases[#cases + 1] = t end
    cases[#cases + 1] = M.BOX_LONG
    for i, text in ipairs(cases) do
        local en = "Wobbly boxcase " .. i
        ns.DT[Key(en)] = text
        ns.Words.Forget() ns.Screen.W.Forget()
        S.title:SetText(en)
        S.Cool:Reset() S.Cool:SetHost(S.rows[1]) S.Cool:AddLine(en, "") S.Cool:ShowCooltip()
        S.tab.fs:SetText(en)
        M.wait(0.3)
        for what, fs in pairs({ title = S.title, cool = S.Cool.lines[1].L, label = S.tab.fs }) do
            local t = fs:GetText()
            if not (type(t) == "string" and Cyr(t) and not t:find("[A-Za-z]") and CyrFont(fs)) then
                bad[#bad + 1] = i .. " " .. what .. ": " .. tostring(t)
            end
        end
    end
    Res(out, "box cases (marks, one long text) in the title, a Cooltip line and a label: whole Ukrainian, a Cyrillic font", #bad == 0, Show(bad))
    S.Redraw() S.Cool:Reset()
    -- Texts it glues around ours (its title with a clock or a segment number, a window list row, a key hint, a label
    -- with a colon): ours inside, the glue kept; one part not ours: the whole line English.
    local tr, wrong = ns.Words.Translate, {}
    local glued = {
        { "00:32 " .. T.title, "00:32 " .. UK.title }, { "[01:25] " .. T.title, "[01:25] " .. UK.title },
        { T.title .. " [2]", UK.title .. " [2]" }, { "#1 " .. T.title .. " - " .. T.tab, "#1 " .. UK.title .. " - " .. UK.tab },
        { "Details! " .. T.title, "Details! " .. UK.title }, { T.title .. ":", UK.title .. ":" },
        { "|Tx:12|t" .. T.title, "|Tx:12|t" .. UK.title },
        { "00:32 wobbly gizmo nonsense", nil }, { T.title .. " - wobbly nonsense", nil },
    }
    for _, c in ipairs(glued) do
        local got = tr(c[1])
        if got ~= c[2] then wrong[#wrong + 1] = c[1] .. " -> " .. tostring(got) end
    end
    Res(out, "glued texts: ours inside, the glue kept; one part not ours: English", #wrong == 0, Show(wrong))
    return out
end

-- Run on a fresh game: the options window and report window built while the hold key is down (lesson 71).
R[13] = function()
    M.inject() Ctx()
    local out = {}
    M.key(true)
    S.OpenOptions() S.OpenReport() M.wait(0.4)
    Res(out, "built while held: English on page 1 and the report window", Same(Page(1), PageWant(1, T)) and S.rep.title:GetText() == T.report,
        Show(Page(1)))
    M.key(false)
    Res(out, "built while held: ours on page 1 and the report window after release", Same(Page(1), PageWant(1, UK)) and S.rep.title:GetText() == UK.report,
        Show(Page(1)) .. " | " .. tostring(S.rep.title:GetText()))
    S.Select(2) M.wait(0.4)
    S.Select(3) M.wait(0.4)
    Res(out, "built while held: the hidden pages are ours when shown", Same(Page(3), PageWant(3, UK)), Show(Page(3)))
    S.Select(2) M.wait(0.4)
    Res(out, "built while held: the second page is ours too", Same(Page(2), PageWant(2, UK)), Show(Page(2)))
    return out
end

-- Run on a fresh game: dropdown rows are made when the list opens, after the page was walked (a late font string).
R[14] = function()
    M.inject() Ctx()
    local out = {}
    S.OpenOptions() M.wait(0.4)
    S.Select(2) M.wait(0.4)
    S.opt.drop:Open() M.wait(0.4)
    Res(out, "dropdown rows made at the open are ours, in a Cyrillic font", S.opt.drop.rows[1]:GetText() == UK.modeA
        and S.opt.drop.rows[2]:GetText() == UK.modeB and CyrFont(S.opt.drop.rows[1]), tostring(S.opt.drop.rows[1]:GetText()))
    return out
end

-- Run on a fresh game: the tools window's Spell List (its list page made at a click) and its status bar lines.
R[15] = function()
    M.inject() Ctx()
    local out = {}
    local fo = S.Forge() M.wait(0.4)
    local pg = S.ForgePage() M.wait(0.4)
    local function Got() return { fo.title:GetText(), fo.button:GetText(), pg.head:GetText() } end
    local want = { UK.forgeTitle, UK.forgeButton, UK.forgeHead }
    Res(out, "the Spell List: its title, a list button and a column head made later are ours, in a Cyrillic font",
        Same(Got(), want) and CyrFont(fo.title) and CyrFont(pg.head), Show(Got()))
    Res(out, "the Spell List: a row's text box keeps its English", pg.box:GetText() == T.forgeHead, tostring(pg.box:GetText()))
    local by, chan = fo.by:GetText(), fo.chan:GetText()
    local byWant = "Гаджет від: |cFFFFFFFF" .. S.NAME .. "|r"
    Res(out, "the status bar: the author line ours with the name as it was; the label before the link ours",
        by == byWant and chan == UK.chanLabel and CyrFont(fo.by) and CyrFont(fo.chan), tostring(by) .. " | " .. tostring(chan))
    Uadd("off")
    local off = { fo.title:GetText(), pg.head:GetText(), fo.by:GetText(), fo.chan:GetText() }
    Res(out, "off: the Spell List and the status bar in English", Same(off, { T.forgeTitle, T.forgeHead,
        T.authorBy .. "|cFFFFFFFF" .. S.NAME .. "|r", T.chanLabel }), Show(off))
    Uadd("on")
    Res(out, "on: ours again", Same(Got(), want) and fo.by:GetText() == byWant, Show(Got()))
    return out
end
