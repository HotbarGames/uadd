-- Lua step 15 for flow_selftest.py, after flow_selftest.lua (its HARNESS.st, setup and helpers): the owner's run of
-- 2026-12-21 (`/uadd audit bgt shots`, then rts, then mastercraft) saved only the last module's audit, as one slot
-- held one run. Now UADD_DB.health.audits keeps each module's newest audit (UADD/SelfTest.lua, KeepAudit):
--   * an audit of one module, then of another: both kept, each its own run (time, version);
--   * an audit of a module that is off (skipped) leaves its earlier real audit; a plain selftest leaves all;
--   * the old one-run slot (health.audit) moves in at the next audit, and is gone after.
local H = HARNESS
local M = H.st
local R = M.R
local O = H.ofa
local Res = O.h.Res
local U = UADD

local function Audit(arg)
    SlashCmdList.UADD("audit " .. arg)
    H.pump(6000, function() return not U.SelfTestBusy() end, 0.05)
    return U.SelfTestLast()
end

local function Entry(db, key)
    local e = type(db.audits) == "table" and db.audits[key]
    return type(e) == "table" and type(e.modules) == "table" and e.modules[key] or nil, e
end

R[15] = function()
    local out = {}
    local wasOn = U.MissedOn and U.MissedOn() or false
    if not wasOn then SlashCmdList.UADD("missed on") end
    local db = UADD_DB.health
    db.audits = nil
    local legacy = { checked = 7 }
    db.audit = { audit = true, at = 1, version = "0.0.1", done = true, modules = { oldmod = legacy } }
    local one = Audit("oneforall")
    local m1, e1 = Entry(db, "oneforall")
    Res(out, "st 15 an audit: kept per module, with its run's time and version", m1 ~= nil
        and m1 == one.modules.oneforall and e1.at == one.at and e1.version == U.version and e1.audit == true
        and e1.done == true, tostring(e1 and e1.at))
    local lm, le = Entry(db, "oldmod")
    Res(out, "st 15 the old one-run slot moves in, then is gone", lm == legacy and le.at == 1 and db.audit == nil,
        tostring(db.audit))
    local two = Audit("stdummy")
    local m2 = Entry(db, "stdummy")
    Res(out, "st 15 a second module's audit keeps the first one's", Entry(db, "oneforall") == m1
        and m2 ~= nil and m2 == two.modules.stdummy and db.audits.oneforall.at == one.at, tostring(m2))
    SlashCmdList.UADD("oneforall off")
    O.wait(0.3)
    local off = Audit("oneforall")
    Res(out, "st 15 a module skipped (off) leaves its earlier audit", (off.modules.oneforall or {}).skip == "off"
        and Entry(db, "oneforall") == m1, tostring((off.modules.oneforall or {}).skip))
    SlashCmdList.UADD("oneforall on")
    O.wait(0.3)
    M.Run("oneforall")
    Res(out, "st 15 a plain selftest leaves every module's audit", Entry(db, "oneforall") == m1
        and Entry(db, "stdummy") == m2, "")
    -- review of 16e1b18: play data is opt-in only (owner, 2026-12-10) and a sample may hold a whisper, so
    -- /uadd missed clear takes the audits with the other records; "clear <module>" only that module's
    db.audit = { audit = true, at = 1, done = true, modules = { oldmod = { checked = 1 }, stdummy = { checked = 2 } } }
    SlashCmdList.UADD("missed clear stdummy")
    Res(out, "st 15 missed clear <module>: only its audit goes", Entry(db, "stdummy") == nil
        and Entry(db, "oneforall") == m1 and db.audit and db.audit.modules.stdummy == nil
        and db.audit.modules.oldmod ~= nil, tostring(db.audits and db.audits.stdummy))
    SlashCmdList.UADD("missed clear")
    Res(out, "st 15 missed clear: the audits and the old slot gone", db.audits == nil and db.audit == nil,
        tostring(db.audits) .. " " .. tostring(db.audit))
    if not wasOn then SlashCmdList.UADD("missed off") end
    db.audits = nil
    M.gen = M.gen + 1
    H.step(0.1)
    return out
end
