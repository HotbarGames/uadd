-- Step 10 of flow_bw.py (flow_bw.lua has the helpers): the options window. BigWigs_Options loads on demand after login,
-- on the real AceGUI and AceConfigDialog of the pinned copy (flow_bw.py loads them first; no pin: the step SKIPs).
-- An AceConfigDialog page, a boss tab built by hand (a label that IS a spell name, a role prefix glued to it), a share
-- window with an import string that stays English, a pooled widget given back, held, off.
-- No English of BigWigs here: the stand-in's texts are read from BigWigsStandIn.T.
local H = HARNESS
local M = H.bw
local R, h = M.R, M.h
local Res, Show, Uadd, CyrFont, Seen, Drawn, UK, SPUK, BOSSUK = h.Res, h.Show, h.Uadd, h.CyrFont, h.Seen, h.Drawn, h.UK, h.SPUK, h.BOSSUK

-- Every text a widget (and its children) draws: { kind, fs }.
local function Texts(w, out)
    out = out or {}
    if type(w) ~= "table" then return out end
    for _, k in ipairs({ "text", "label", "titletext", "statustext", "desc" }) do
        local fs = rawget(w, k)
        if type(fs) == "table" and fs.GetObjectType and fs:GetObjectType() == "FontString" then out[#out + 1] = { w.type or "?", fs } end
    end
    for _, c in ipairs(rawget(w, "children") or {}) do Texts(c, out) end
    for _, t in ipairs(rawget(w, "tabs") or {}) do Texts(t, out) end
    return out
end
local function Draw(list)
    local t = {}
    for _, e in ipairs(list) do local s = Seen(e[2]) if type(s) == "string" and s ~= "" then t[#t + 1] = s end end
    return t
end
local function Has(list, text)
    for _, s in ipairs(list) do if s == text then return true end end
    return false
end
-- Every text drawn under frame f, walked by the client's own lists: { depth, fs, text }.
local function Every(f, d, out)
    out, d = out or {}, d or 0
    if type(f) ~= "table" or d > 40 or type(f.GetRegions) ~= "function" then return out end
    for _, r in ipairs({ f:GetRegions() }) do
        if r.GetObjectType and r:GetObjectType() == "FontString" then
            local s = Seen(r)
            if type(s) == "string" and s ~= "" then out[#out + 1] = { d, r, s } end
        end
    end
    for _, k in ipairs({ f:GetChildren() }) do Every(k, d + 1, out) end
    return out
end
local function Plain(list) local t = {} for i, e in ipairs(list) do t[i] = e[3] end return t end
local function Bad(list)                                          -- Cyrillic in a font that has none
    local bad = {}
    for _, e in ipairs(list) do if h.Cyr(e[3]) and not CyrFont(e[2]) then bad[#bad + 1] = e[3] end end
    return bad
end
local function Fonts(list)
    local bad = {}
    for _, e in ipairs(list) do
        local s = Seen(e[2])
        if type(s) == "string" and h.Cyr(s) and not CyrFont(e[2]) then bad[#bad + 1] = s end
    end
    return bad
end

R[10] = function()
    local out = {}
    local S, ns = M.S, M.ns
    if not H.bwLoad then return Res(out, "the options window", nil, "SKIP: no loader hook") end
    local AceGUI0 = rawget(_G, "LibStub") and LibStub("AceGUI-3.0", true)
    if not AceGUI0 then
        -- the pinned libraries are not there: the step is skipped by name, not passed
    end
    local ok = H.bwLoad("BigWigs_Options")
    if not ok then return Res(out, "the options window", nil, "SKIP: the pinned BigWigs_Options libraries are not installed") end
    M.data()                                                                 -- the options' texts have our data too
    M.wait(0.2)
    local pooled = LibStub("AceGUI-3.0"):Create("CheckBox")                  -- another addon's widget, before ours
    pooled:SetLabel("Wibble plain")
    local plainFont = pooled.text:GetFont()
    LibStub("AceGUI-3.0"):Release(pooled)
    local o = S.OpenOptions()
    M.wait(0.4)
    local all = Texts(o.frame)
    local drawn = Draw(all)
    Res(out, "the window title and status text are ours, in a Cyrillic font", Has(drawn, UK.winTitle) and Has(drawn, UK.status)
        and #Fonts(all) == 0, Show(drawn))
    local tabs = {}
    for _, t in ipairs(o.tabs.tabs or {}) do tabs[#tabs + 1] = Seen(t.text) end
    Res(out, "the four tabs are ours", tabs[1] == UK.tab1 and tabs[2] == UK.tab2 and tabs[3] == UK.tab3 and tabs[4] == UK.tab4, Show(tabs))
    Res(out, "an AceConfigDialog page: the toggle's label and the range label are ours (a description is a tooltip there)",
        Has(drawn, UK.opt1) and Has(drawn, UK.opt2), Show(drawn))
    S.SelectTab("raid")
    M.wait(0.4)
    local boss = S.boss
    local all2 = Texts(o.frame)
    local d2 = Draw(all2)
    local spellName = SPUK.Quixbolt
    Res(out, "the boss tab, built by hand: the heading has the boss name ours", boss and Seen(boss.head.label) == UK.bossHead:format(BOSSUK.Quixrag),
        tostring(boss and Seen(boss.head.label)))
    Res(out, "a label that is a spell name alone is ours (the game's name, through the routes), in a Cyrillic font",
        boss and Seen(boss.spell.text) == spellName and CyrFont(boss.spell.text), tostring(boss and Seen(boss.spell.text)))
    Res(out, "a role prefix glued to the spell name: both ours", boss and Seen(boss.role.text) == UK.rolePre:format(spellName),
        tostring(boss and Seen(boss.role.text)))
    Res(out, "the button and the description are ours, in a Cyrillic font", boss and Seen(boss.btn.text) == UK.button
        and Has(d2, UK.spellDesc) and #Fonts(all2) == 0, Show(d2))
    local okD, dd = pcall(S.Dropdown, o.tabs.children[1], { a = S.SPELLS[1] })
    M.wait(0.3)
    local row = okD and dd.pullout and dd.pullout.items and dd.pullout.items[1]
    Res(out, "an open list's row that is a name the player typed (like a spell's) stays as typed (lesson 13)",
        row and Seen(row.text) == S.SPELLS[1] and ns.Gui.Inside(row.frame) and true or false, okD and tostring(row and Seen(row.text)) or tostring(dd))
    if okD then dd.pullout:Close() end
    local R_, spell0, late = UADD.UALL, UADD.UALL.Spell, true             -- a spell its source does not know yet
    R_.Spell = function(en) if en ~= "Glimbolt" then return spell0(en) end if late then return nil, true end return "Глімболт" end
    S.BossTab(o.tabs.children[1], S.BOSS, "Glimbolt") M.wait(0.3)
    local w1, fs1 = Seen(S.boss.spell.text), S.boss.spell.text
    late = false
    S.BossTab(o.tabs.children[1], S.BOSS, "Glimbolt") M.wait(0.3)
    local w2, same = Seen(S.boss.spell.text), S.boss.spell.text == fs1
    R_.Spell = spell0
    Res(out, "a spell name not known yet ('wait'): English, never kept on its text; ours once the source answers (lesson 40)",
        w1 == "Glimbolt" and w2 == "Глімболт" and CyrFont(S.boss.spell.text), Show({ w1, w2, same and "same text" or "another text" }))
    S.BossTab(o.tabs.children[1], S.NOBOSS, S.NOSPELL)
    M.wait(0.3)
    local un = S.boss
    Res(out, "a boss and a spell no source has: the whole rows stay English", Seen(un.head.label) == S.T.bossHead:format(S.NOBOSS)
        and Seen(un.spell.text) == S.NOSPELL and Seen(un.role.text) == S.T.rolePre:format(S.NOSPELL), Show({ Seen(un.head.label),
        Seen(un.spell.text), Seen(un.role.text) }))
    S.BossTab(o.tabs.children[1], S.BOSS, S.SPELLS[1])
    M.wait(0.3)
    local sh = S.OpenShare()
    M.wait(0.3)
    Res(out, "the share window: title, hint and export button are ours", Seen(sh.frame.titletext) == UK.shareTitle
        and Seen(sh.btn.text) == UK.exportBtn, Show({ Seen(sh.frame.titletext), Seen(sh.btn.text) }))
    Res(out, "the import string in the edit box stays English as it is", sh.edit.editbox:GetText() == S.T.importStr,
        tostring(sh.edit.editbox:GetText()))
    M.key(true)
    local held = { Seen(boss.head.label), Seen(sh.btn.text), Seen(o.frame.titletext) }
    M.key(false)
    Res(out, "hold key: English while held, ours after", held[1] == S.T.bossHead:format(S.BOSS) and held[2] == S.T.exportBtn
        and held[3] == S.T.winTitle and Seen(S.boss.head.label) == UK.bossHead:format(BOSSUK.Quixrag), Show(held))
    Uadd("off")
    local off = Draw(Texts(o.frame))
    Res(out, "off: the whole window English", Has(off, S.T.winTitle) and not Has(off, UK.winTitle) and #Fonts(Texts(o.frame)) == 0, Show(off))
    Uadd("on")
    M.wait(0.3)
    Res(out, "on: ours again", Has(Draw(Texts(o.frame)), UK.winTitle), "")
    -- The real Options tab's shape (2026-12-14: the owner saw it English): a tree app in a SimpleGroup, its pages 13 to
    -- 17 frames down; a tree label is an icon before the word. A text with no word of ours stays English and goes to
    -- the miss path (tools/missed.py), once.
    local U0, T0, missed = UADD, S.T, {}
    local miss0 = U0.Missed
    U0.Missed = function(key, text, ...)
        if key == "bw" and type(text) == "string" then missed[text] = (missed[text] or 0) + 1 end
        return miss0(key, text, ...)
    end
    local apply = H.applyTemplate                             -- the tree's buttons: the game's template, its parts
    H.applyTemplate = function(w, template)
        apply(w, template)
        if template == "OptionsListButtonTemplate" and not rawget(w, "toggle") then
            w.toggle = CreateFrame("Button", nil, w)
            w.text = w:CreateFontString((w:GetName() or "") .. "Text", "OVERLAY", "GameFontNormalSmall")
            w:SetFontString(w.text)
        end
    end
    S.SelectTab("tree")
    M.wait(0.4)
    local g1, deep = Every(o.frame.frame), 0
    for _, e in ipairs(g1) do if e[1] > 12 then deep = deep + 1 end end
    Res(out, "the tree tab: its general page's toggle is ours, in a Cyrillic font (" .. deep .. " texts past 12 frames)",
        Has(Plain(g1), UK.treeOpt) and #Bad(g1) == 0 and deep > 0, Show(Plain(g1)))
    local tree = S.tree.children[1]
    tree.treeframe:SetHeight(400)                             -- the harness lays out no anchors: the tree's height by hand,
    tree:RefreshTree()                                        -- so it makes its buttons (as the game's 660-high window does)
    tree:SelectByPath("page")                                 -- as Options.lua picks a page: its tree, by path
    M.wait(0.4)
    local g2 = Every(o.frame.frame)
    local p2 = Plain(g2)
    Res(out, "a plugin page with tabs (17 frames down): its tabs, toggle, button and description are ours",
        Has(p2, UK.subTab1) and Has(p2, UK.subTab2) and Has(p2, UK.deepOpt) and Has(p2, UK.deepBtn) and Has(p2, UK.deepDesc)
        and #Bad(g2) == 0, Show(p2))
    Res(out, "a tree label with an icon before its word: the icon kept, the word ours",
        S.ACD and Has(p2, T0.ICON .. UK.treePage) and not Has(p2, T0.ICON .. T0.treePage), Show(p2))
    Res(out, "a text with no word of ours stays English, noted once on the miss path; ours are never noted",
        Has(p2, T0.noWord) and missed[T0.noWord] == 1 and not missed[T0.deepOpt] and not missed[T0.treePage]
        and not missed[T0.ICON .. T0.treePage], Show({ tostring(missed[T0.noWord]), tostring(missed[T0.deepOpt]) }))
    U0.Missed, H.applyTemplate = miss0, apply
    S.CloseOptions()
    M.wait(0.2)
    local again = LibStub("AceGUI-3.0"):Create("CheckBox")                   -- a pooled widget reused by another addon
    again:SetLabel("Wibble plain")
    Res(out, "a widget given back to the pool comes out English, in the addon's own font", Seen(again.text) == "Wibble plain"
        and again.text:GetFont() == plainFont, tostring(again.text:GetFont()) .. " | " .. tostring(plainFont))
    LibStub("AceGUI-3.0"):Release(again)
    Res(out, "no mixed line, no Cyrillic in a Latin font", #Drawn() == 0, table.concat(Drawn(), "; "))
    return out
end
