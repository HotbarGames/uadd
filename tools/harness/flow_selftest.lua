-- Lua steps for flow_selftest.py: /uadd selftest (UADD/SelfTest*.lua) with the real UADD_OneForAll recipe, on the
-- OneForAll stand-in (tools/harness/ofa) started by flow_ofa.game(widths=True). Run after the game started.
-- The stand-in has no window calls: they are made up here, shaped as OneForAll's (FLT:ToggleUI, FLT:OpenPanel, UI.*),
-- never in the shared Stand.lua. Pages alpha and beta; gamma is a tab the player hid (OneForAllCharDB.tabs).
-- HARNESS.st: setup(), then R[1]..R[4]() each return a list of {name, ok, detail}; they run in order in one game.
local H = HARNESS
local M, R = {}, {}
H.st, M.R = M, R
local O = H.ofa
local Res, Cyr, CyrFont = O.h.Res, O.h.Cyr, O.h.CyrFont
local S, U, ns, F, UI

local function Count(m, kind) return type(m) == "table" and type(m.counts) == "table" and (m.counts[kind] or 0) or -1 end
local function Lines(list) return type(list) == "table" and table.concat(list, " / ") or "" end
local function Chat(from)
    local out = {}
    for i = from + 1, #H.chat do out[#out + 1] = tostring(H.chat[i]) end
    return table.concat(out, " / ")
end

function M.setup()
    S, U, ns, F = OneForAllStandIn, UADD, H.ns.UADD_OneForAll, OneForAll
    UI = F.UI
    OneForAllCharDB = { lastTab = "beta", tabs = { gamma = false } }
    M.active, M.opened, M.pageFrames, M.gen = "alpha", {}, {}, 0
    UI.panels = { { key = "alpha" }, { key = "beta" }, { key = "gamma" } }
    function UI.OrderedPanels() return UI.panels end
    function UI.IsWindowShown() return OneForAllFrame:IsShown() and true or false end
    function UI.ActiveTab() return M.active end
    function UI.IsTabVisible(key) return OneForAllCharDB.tabs[key] ~= false end
    function UI.PrepareWindow(_, done) C_Timer.After(0, done) end       -- a page built over frames: done later
    function F:ToggleUI() if OneForAllFrame:IsShown() then OneForAllFrame:Hide() else OneForAllFrame:Show() end end
    function F:OpenPanel(key)                                            -- as its own: shows a hidden tab, saves it
        OneForAllCharDB.tabs[key] = nil
        OneForAllCharDB.lastTab = key
        M.active = key
        M.opened[#M.opened + 1] = key
        M.ShowPage()
        if not OneForAllFrame:IsShown() then OneForAllFrame:Show() end
    end
    -- a module with no recipe and no window: the sweep finds nothing shown
    U.RegisterModule("stdummy", { title = "stdummy", Status = function() return "on" end, Command = function() end })
    O.inject()
    F:ToggleUI()                                                         -- the window closed, as after login
    H.step(0.05)
end

-- Page frames (step 5): each shown only while its tab is the open one, as OneForAll's kept pages.
function M.ShowPage()
    for key, p in pairs(M.pageFrames) do
        if key == M.active then p:Show() else p:Hide() end
    end
end

-- A label of the test's own, under the map pin prefix (the module leaves it alone), that turns English as `by`
-- says: "off" only with the module off, "hold" only while the key is held, "both" with either, "never" (the
-- player's own text). `late`: it turns that many seconds after its cause began (texts put back over frames). Off,
-- its English goes in a Latin file (the addon's own font back); held, it stays in UADD's file. Polls till M.gen moves.
-- `how`: "lose" (held, its English goes in a Latin file too: UADD's font lost), "family" (never a file of ours: the
-- game family object draws it, as OneForAll's own copies).
function M.Driven(parent, uk, en, by, late, how, isOn)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    local cyr, gen, since, english = U.CyrFontPath(), M.gen, nil, false
    local SetFont = fs.SetFont
    if how == "family" then SetFont = function() end fs:SetFontObject(GameTooltipText) end  -- a family: Cyrillic member
    if how == "member" then SetFont = function() end end    -- its GameFontNormal draws it (family_member.lua)
    SetFont(fs, cyr, 12, "")
    fs:SetText(uk)
    local function Poll()
        if gen ~= M.gen then return end
        local off = not (isOn or ns.On)()
        local cause = by ~= "never" and ((by ~= "hold" and off) or (by ~= "off" and U.originalShown))
        if cause then since = since or GetTime() else since = nil end
        local want = since ~= nil and GetTime() - since >= (late or 0)
        if want ~= english then
            english = want
            if want then
                fs:SetText(en)
                if off or how == "lose" then SetFont(fs, "Fonts\\FRIZQT__.TTF", 12, "") end
            else
                SetFont(fs, cyr, 12, "")
                fs:SetText(uk)
            end
        end
        C_Timer.After(0.05, Poll)
    end
    Poll()
    return fs
end

local function Run(arg)
    SlashCmdList.UADD("selftest" .. (arg and (" " .. arg) or ""))
    H.pump(4000, function() return not U.SelfTestBusy() end, 0.05)
    return U.SelfTestLast()                     -- saved only with /uadd missed on (off here; st 10 turns it on)
end
M.Run, M.Lines = Run, Lines

-- 1: a clean run over the window and its two pages, then all back as it was.
R[1] = function()
    local out, from = {}, #H.chat
    local rec = Run()
    local m = rec.modules.oneforall or {}
    local t = U.SelfTestTotals(rec)
    Res(out, "st 1 the walk ends: done, no error, not stopped", rec.done == true and not rec.err and not m.err
        and not rec.stopped and not m.skip, tostring(rec.err) .. " " .. tostring(m.err) .. " " .. tostring(m.skip))
    Res(out, "st 1 pages: the two the player sees, never the hidden one", m.pages == 2 and table.concat(M.opened, ",")
        :find("gamma") == nil, tostring(m.pages) .. " " .. table.concat(M.opened, ","))
    Res(out, "st 1 a clean window: texts looked at, no boxes, cut or English", (m.checked or 0) >= 3
        and Count(m, "boxes") == 0 and Count(m, "cut") == 0 and Count(m, "english") == 0 and Count(m, "errors") == 0,
        ("checked %s boxes %d cut %d english %d errors %d: %s"):format(tostring(m.checked), Count(m, "boxes"),
        Count(m, "cut"), Count(m, "english"), Count(m, "errors"), Lines(m.english)))
    local h, o = m.hold or {}, m.offon or {}
    Res(out, "st 1 hold: every Ukrainian text English while held, ours again", h.result == "ok" and (h.texts or 0) >= 3,
        tostring(h.result) .. " " .. tostring(h.texts) .. " " .. Lines(h.lines))
    Res(out, "st 1 off/on: English while off, ours again", o.result == "ok" and (o.texts or 0) >= 3,
        tostring(o.result) .. " " .. tostring(o.texts) .. " " .. Lines(o.lines))
    Res(out, "st 1 back: the window hidden again", not OneForAllFrame:IsShown(), "")
    Res(out, "st 1 back: the tab that was open", M.active == "alpha", M.active)
    Res(out, "st 1 back: its saved last tab", OneForAllCharDB.lastTab == "beta", tostring(OneForAllCharDB.lastTab))
    Res(out, "st 1 back: the hidden tab still hidden", OneForAllCharDB.tabs.gamma == false, "")
    Res(out, "st 1 back: the module on, the key not shown, the title ours", ns.On() and not U.originalShown
        and Cyr(S.title:GetText()) and CyrFont(S.title), tostring(S.title:GetText()))
    Res(out, "st 1 a module with no recipe and nothing shown is listed so", type(rec.modules.stdummy) == "table"
        and rec.modules.stdummy.skip == "not shown" and t.none == 1 and t.mods == 1, "")
    local said = Chat(from)
    Res(out, "st 1 one closing chat line with the totals, the checked modules named",
        said:find("модулів 1 (OneForAll), написів", 1, true) ~= nil
        and said:find("не на екрані: 1", 1, true) ~= nil and not rec.restore and rec.back == nil, said)
    from = #H.chat
    H.combat = true
    SlashCmdList.UADD("selftest")
    local busy = U.SelfTestBusy()
    H.combat = false
    said = Chat(from)
    Res(out, "st 1 in combat it refuses, with a chat line", not busy and U.SelfTestLast() == rec
        and said:find("не працює в бою", 1, true) ~= nil, said)
    return out
end

-- 2: problems put in, under a frame the module leaves alone (its map pin prefix), so they stay as made.
R[2] = function()
    local out, quiet = {}, H.boxQuiet
    H.boxQuiet = true                                                    -- these boxes are wanted (lesson 45)
    local cyr = U.CyrFontPath()
    UADD_DB.health = UADD_DB.health or {}
    -- The glyph record as Glyphs.lua writes it: "·" (183) box-wide alone and as a run of 12, so our file lacks it;
    -- «Ч» (1063) box-wide alone, a width tie, but its run of 12 is not (the client's FRIZQT___CYR.TTF, 2026-12-10),
    -- so a real letter. The raw `boxes` list names both, as Glyphs.lua's does.
    UADD_DB.health.glyphs = { done = true, fonts = { [cyr] = { boxes = "183 1063", box = "15.33", runbox = "184.00",
        w = "183:15.33 1063:15.33", run = "183:184.00 1063:172.27" } } }
    U.BoxCharsForget()
    local f = CreateFrame("Frame", "OneForAllMapPin2", OneForAllFrame)
    f:SetSize(200, 100)
    f:Show()
    local function Label(text, file)
        local fs = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        fs:SetFont(file, 12, "")
        fs:SetText(text)
        return fs
    end
    Label("Гаджет · плонк", cyr)
    Label("Широкий гаджет", "Fonts\\FRIZQT__.TTF")                        -- Cyrillic in a Latin file: boxes
    Label("Чистий гаджет", cyr)                                          -- a tied «Ч»: a real letter, no box
    -- Cut labels: each turns English with the key (and off). The client cuts ours only; or both (a cell the addon
    -- made too small: not ours); or both, ours clearly wider (ours).
    local function Cuts(fs, cut, twin)
        local uk = fs:GetText()
        rawset(fs, "IsTruncated", function(self) return cut == "both" or self:GetText() == uk end)
        if twin then                                                     -- its English as wide as ours
            local base, w = fs.GetUnboundedStringWidth, fs:GetUnboundedStringWidth()
            rawset(fs, "GetUnboundedStringWidth", function(self) if self:GetText() == uk then return base(self) end return w end)
        end
    end
    Cuts(M.Driven(f, "Обрізаний гаджет", "Cut gizmo", "both"), "ours")
    Cuts(M.Driven(f, "Обрізаний близнюк", "Cut twin gizmo", "both"), "both", true)
    Cuts(M.Driven(f, "Ширший обрізаний", "Cut", "both"), "both")               -- ours far wider than "Cut"
    Label(S.T.button, "Fonts\\FRIZQT__.TTF")                             -- English the module has Ukrainian for
    M.Driven(f, "Тихий гаджет", "Quiet gizmo", "off")                    -- ours, but the key leaves it
    M.Driven(f, "Сонний гаджет", "Sleepy gizmo", "hold")                 -- ours, but off leaves it
    M.Driven(f, "Власний гаджет", "", "never")                           -- the player's own: neither turns it
    M.Driven(f, "Повільний гаджет", "Slow gizmo", "both", 1.0)           -- ours, put back 1 s late
    M.Driven(f, "Втрачений гаджет", "Lost gizmo", "both", nil, "lose")   -- ours before the key, held in a Latin file
    M.Driven(f, "Родинний гаджет", "Family gizmo", "both", nil, "family") -- the family object draws it: never ours
    local rec = Run("oneforall")
    M.gen = M.gen + 1
    local m = rec.modules.oneforall or {}
    local boxes = Lines(m.boxes)
    Res(out, "st 2 the walk ends, the dummy module not asked for", rec.done == true and rec.only == "oneforall"
        and rec.modules.stdummy == nil and not m.err, tostring(m.err))
    Res(out, "st 2 boxes: a glyph our file lacks (U+00B7)", boxes:find("Гаджет · плонк [U+00B7]", 1, true) ~= nil, boxes)
    Res(out, "st 2 boxes: Cyrillic drawn in a Latin file (by width)", boxes:find("Широкий гаджет", 1, true) ~= nil
        and Count(m, "boxes") == 2, boxes)
    Res(out, "st 2 boxes: a tied «Ч» (a real letter) is no box", boxes:find("Чистий", 1, true) == nil, boxes)
    local cuts = Lines(m.cut)
    Res(out, "st 2 cut: a cut Ukrainian label", cuts:find("Обрізаний гаджет", 1, true) ~= nil, cuts)
    Res(out, "st 2 cut: a twin its English cut too is not ours", cuts:find("близнюк", 1, true) == nil, cuts)
    Res(out, "st 2 cut: ours clearly wider than its cut English", cuts:find("Ширший обрізаний [", 1, true) ~= nil
        and cuts:find("px cut too]", 1, true) ~= nil and Count(m, "cut") == 2, cuts)
    Res(out, "st 2 English: an English label the module has Ukrainian for", Count(m, "english") == 1
        and Lines(m.english):find(S.T.button, 1, true) ~= nil, Lines(m.english))
    local h, o = m.hold or {}, m.offon or {}
    Res(out, "st 2 hold: a label still Ukrainian while held fails the check", h.result == "fail"
        and Lines(h.lines):find("held, still ours: OneForAllMapPin2: Тихий", 1, true) ~= nil, Lines(h.lines))
    Res(out, "st 2 off/on: a label still Ukrainian while off fails the check", o.result == "fail"
        and Lines(o.lines):find("off, still ours: OneForAllMapPin2: Сонний", 1, true) ~= nil, Lines(o.lines))
    Res(out, "st 2 hold: UADD's font lost while held fails, with the fonts before and held", Lines(h.lines):find(
        "held, English not in UADD's font: OneForAllMapPin2: Lost gizmo [before " .. cyr:match("([^\\/]+)$")
        .. "/GameFontNormal, held FRIZQT__.TTF/GameFontNormal]", 1, true) ~= nil, Lines(h.lines))
    Res(out, "st 2 hold: a text UADD never fonted is counted, no failure", (h.never or 0) >= 1
        and Lines(h.lines):find("Family", 1, true) == nil, tostring(h.never) .. " " .. Lines(h.lines))
    local both = Lines(h.lines) .. " / " .. Lines(o.lines)
    Res(out, "st 2 a text neither turns (the player's own) is no failure", both:find("Власний", 1, true) == nil
        and (h.kept or 0) >= 1, tostring(h.kept) .. " " .. both)
    -- kept: the three fixed labels above (·, wide, cut) and the player's own; the slow one turned, so not kept
    Res(out, "st 2 a slow label (turns after 1 s) is waited for", h.kept == 4 and both:find("Повільний", 1, true) == nil,
        tostring(h.kept) .. " " .. both)
    Res(out, "st 2 back: the module on, the window hidden", ns.On() and not OneForAllFrame:IsShown(), "")
    f:Hide()
    UADD_DB.health.glyphs = nil
    U.BoxCharsForget()
    H.step(0.016)
    H.boxQuiet = quiet
    return out
end

-- 3: a fight in the middle of the off check. The client fires REGEN_DISABLED before the lockdown.
R[3] = function()
    local out, from = {}, #H.chat
    SlashCmdList.UADD("selftest oneforall")
    H.pump(2000, function() return ns.db.enabled == false or not U.SelfTestBusy() end, 0.05)
    local offBefore = ns.db.enabled == false and U.SelfTestBusy()
    H.fire("PLAYER_REGEN_DISABLED")
    H.combat = true
    H.step(0.05)
    local rec = UADD_DB.health.selftest
    local closed, restore = not OneForAllFrame:IsShown(), rec.restore
    O.wait(3)
    local stillOff = ns.db.enabled == false
    H.combat = false
    H.fire("PLAYER_REGEN_ENABLED")
    H.pump(2000, function() return not U.SelfTestBusy() end, 0.05)
    O.wait(0.5)
    Res(out, "st 3 the fight comes while the module is off for the check", offBefore, "")
    Res(out, "st 3 the window closes at once", closed, "")
    Res(out, "st 3 the module stays off in the fight, kept for the next login", stillOff and restore == "oneforall",
        tostring(restore))
    Res(out, "st 3 the module on again after the fight", ns.On() and Cyr(S.title:GetText()), tostring(S.title:GetText()))
    local full = U.SelfTestLast() or {}                                     -- rec: the saved mark (missed off)
    Res(out, "st 3 the report: stopped by the fight, nothing left to restore", full.stopped == "combat"
        and not full.done and rec.restore == nil and not U.SelfTestBusy(), tostring(full.stopped))
    Res(out, "st 3 back: the saved last tab, the hidden tab", OneForAllCharDB.lastTab == "beta"
        and OneForAllCharDB.tabs.gamma == false, tostring(OneForAllCharDB.lastTab))
    local said = Chat(from)
    Res(out, "st 3 a chat line says the fight stopped it", said:find("почався бій", 1, true) ~= nil, said)
    return out
end

-- 4: a logout in the middle of the off check: at the next login the module is on again.
R[4] = function()
    local out = {}
    SlashCmdList.UADD("oneforall off")
    O.wait(0.3)
    local off = ns.db.enabled == false
    OneForAllCharDB.lastTab = "alpha"                                    -- a page the walk opened, saved by OneForAll
    UADD_DB.health.selftest = { restore = "oneforall", back = { key = "oneforall", data = { last = "beta" } } }
    H.fire("PLAYER_LOGIN")
    O.wait(6)
    local left = UADD_DB.health.selftest or {}                           -- not opted in: the record is gone too
    Res(out, "st 4 Recover: the module off by selftest is on again at login", off and ns.On()
        and left.restore == nil, tostring(left.restore))
    Res(out, "st 4 Recover: the window's saved last tab back at login", OneForAllCharDB.lastTab == "beta"
        and left.back == nil, tostring(OneForAllCharDB.lastTab))
    return out
end
