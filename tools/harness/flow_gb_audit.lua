-- Steps 11 to 13 of flow_gb.lua (combat, the audit recipe, errors), split off for the file budget. Run right after
-- flow_gb.lua; it adds R[11], R[12], R[13] and uses that file's helpers (M._).
local H = HARNESS
local M = H.gb
local R, X = M.R, M._

R[11] = function()
    local out, fight = {}, InCombatLockdown
    X.Uadd("off")
    InCombatLockdown = function() return true end
    X.Uadd("on")
    InCombatLockdown = fight
    H.fire("PLAYER_REGEN_ENABLED")
    M.wait(1.3)                                    -- the core's after-combat retry is a 1 s timer (U.AfterCombat)
    local all = {}
    for _, e in ipairs(X.Login()) do all[#all + 1] = e end
    for _, e in ipairs(X.Later()) do all[#all + 1] = e end
    local ok, why = X.Check(all, true)
    X.Res(out, "turned on in a fight: ours when the fight ends", ok, why)
    return out
end

-- The audit recipe (UADD_GlowingBars/SelfTest.lua) run by /uadd audit gb: every page, nothing clicked outside its
-- allow-list (the trap: a button on the settings window that must never be clicked; the What's New tab), all put back.
-- The run ends on the page with the most Ukrainian (the table's help tab: the stand-in shows the most rows there), so a
-- table tab not put back at close shows, and a window left shown shows.
R[12] = function()
    local out, S, U = {}, X.S, X.U
    local news = S.tabs[2]
    local clicks = 0
    local was = news:GetScript("OnClick")
    news:SetScript("OnClick", function(...) clicks = clicks + 1 return was(...) end)
    S.OpenOptions() S.SelectTab(3)
    if S.looks and S.looks:IsShown() then S.looks:Hide() end
    S.main:Hide()
    for _, w in ipairs({ S.prof or false, S.added or false, S.late or false }) do if w then w:Hide() end end
    S.state.tableTab, S.state.advanced, S.resets = 1, false, 0
    SlashCmdList.UADD("audit gb")
    H.pump(6000, function() return not U.SelfTestBusy() end, 0.05)
    local rec = U.SelfTestLast() or {}
    local m = (rec.modules or {}).gb or {}
    X.Res(out, "audit: the run ends, no error, not skipped", rec.done == true and not rec.err and not m.err and not m.skip,
        tostring(rec.err) .. " " .. tostring(m.err) .. " " .. tostring(m.skip))
    X.Res(out, "audit: pages visited", (m.pages or 0) >= 6, tostring(m.pages))
    X.Res(out, "audit: What's New never clicked, the trap button never clicked", clicks == 0 and S.resets == 0,
        clicks .. " " .. S.resets)
    X.Res(out, "audit: the last page is the one with most rows, so the close has a tab to put back",
        type(m.page) == "string" and m.page:find("table tab 3", 1, true) ~= nil, tostring(m.page))
    X.Res(out, "audit: no window of the addon left shown, none of its table's tabs or view changed",
        not S.main:IsShown() and not S.looks:IsShown() and not S.prof:IsShown() and not S.added:IsShown(),
        tostring(S.main:IsShown()) .. tostring(S.looks:IsShown()) .. tostring(S.prof:IsShown()) .. tostring(S.added:IsShown()))
    X.Res(out, "audit: the settings window on its tab, the table on its tab and view as they were",
        S.state.tab == 3 and S.state.tableTab == 1 and not S.state.advanced
        and GlowingBarsDB.isTableAdvanced == false and GlowingBarsDB.tableTab == "buffs",
        tostring(S.state.tab) .. S.state.tableTab .. tostring(S.state.advanced) .. tostring(GlowingBarsDB.tableTab))
    local un = type(m.unopened) == "table" and #m.unopened or 0
    X.Res(out, "audit: what it may not open is listed", un >= 3, tostring(un))
    news:SetScript("OnClick", was)
    return out
end

R[13] = function()
    local ns = X.ns
    local mt = getmetatable(ns.GB)
    setmetatable(ns.GB, { __index = function() error("gb: planted error") end })
    for i = 1, 6 do pcall(ns.Words.Translate, "Plonk wibble " .. i) end
    setmetatable(ns.GB, mt)
    M.wait(0.3) X.S.Redraw() M.wait(0.1)
    local list = X.Login()
    local ok, why = X.Check(list, false)
    return X.Res({}, "5 errors turn the module off, English back", not ns.On() and ok, tostring(ns.On()) .. " | " .. why)
end
