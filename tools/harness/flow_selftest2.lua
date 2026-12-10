-- Lua steps 5-7 for flow_selftest.py, after flow_selftest.lua (its HARNESS.st, its setup and helpers).
-- 5: the key and off/on run on the page with the most Ukrainian, not on the last one visited.
-- 6: while the module is off the record names it, and while the window is open it keeps what OneForAll saved.
-- 7: a new /uadd selftest first puts back what a run cut short left (its module off), before a new record.
local H = HARNESS
local M = H.st
local R = M.R
local O = H.ofa
local Res = O.h.Res
local U, ns = UADD, H.ns.UADD_OneForAll

local function Page(key)
    local p = CreateFrame("Frame", "OneForAllMapPin" .. key, OneForAllFrame)
    p:SetSize(200, 100)
    M.pageFrames[key] = p
    return p
end

-- 5: alpha holds more Ukrainian than beta (visited last); a label on alpha only the module's off turns.
R[5] = function()
    local out = {}
    local a, b = Page("alpha"), Page("beta")
    M.Driven(a, "Сторінковий гаджет", "Paged gizmo", "off")
    M.Driven(a, "Перший гаджет", "First gizmo", "both")
    M.Driven(a, "Другий гаджет", "Second gizmo", "both")
    M.Driven(b, "Третій гаджет", "Third gizmo", "both")
    M.ShowPage()
    local rec = M.Run("oneforall")
    M.gen = M.gen + 1
    local m = rec.modules.oneforall or {}
    local h = m.hold or {}
    Res(out, "st 5 the walk ends, the page with most Ukrainian chosen", rec.done == true and not m.err
        and m.page == "alpha" and m.pages == 2, tostring(m.page) .. " " .. tostring(m.pages) .. " " .. tostring(m.err))
    Res(out, "st 5 the key is checked on that page, not the last one", h.result == "fail"
        and M.Lines(h.lines):find("held, still ours: OneForAllMapPinalpha: Сторінковий", 1, true) ~= nil,
        tostring(h.result) .. " " .. M.Lines(h.lines))
    Res(out, "st 5 back: the tab that was open", M.active == "alpha" and not OneForAllFrame:IsShown(), M.active)
    for _, p in pairs(M.pageFrames) do p:Hide() end
    M.pageFrames = {}
    H.step(0.016)
    return out
end

-- 6: in the middle of a run, what Recover needs is in the record; at the end nothing is left in it.
R[6] = function()
    local out = {}
    SlashCmdList.UADD("selftest oneforall")
    local rec = UADD_DB.health.selftest
    local back = rec.back
    H.pump(2000, function() return ns.db.enabled == false or not U.SelfTestBusy() end, 0.05)
    local off, restore = ns.db.enabled == false, rec.restore
    H.pump(4000, function() return not U.SelfTestBusy() end, 0.05)
    Res(out, "st 6 off: the record names the module while it is off", off and restore == "oneforall", tostring(restore))
    Res(out, "st 6 open: the record keeps the window's saved last tab", type(back) == "table"
        and back.key == "oneforall" and type(back.data) == "table" and back.data.last == "beta",
        type(back) == "table" and tostring(back.key) or tostring(back))
    local done = (U.SelfTestLast() or {}).done                              -- rec: the saved mark (missed off)
    Res(out, "st 6 the end: nothing left to put back", done == true and rec.restore == nil and rec.back == nil
        and ns.On() and OneForAllCharDB.lastTab == "beta", tostring(rec.restore) .. " " .. tostring(rec.back))
    return out
end

-- 7: the module left off by a run cut short (no login since): a new run turns it on first, then checks it.
R[7] = function()
    local out = {}
    SlashCmdList.UADD("oneforall off")
    O.wait(0.3)
    local off = ns.db.enabled == false
    UADD_DB.health.selftest = { restore = "oneforall" }
    local rec = M.Run("oneforall")
    local m = rec.modules.oneforall or {}
    Res(out, "st 7 a new run puts the cut-short one back first, then checks the module", off and m.skip == nil
        and rec.done == true and ns.On() and rec.restore == nil and (m.checked or 0) > 0,
        tostring(off) .. " " .. tostring(m.skip) .. " " .. tostring(rec.restore))
    return out
end
