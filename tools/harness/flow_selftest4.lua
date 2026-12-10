-- Lua step 10 for flow_selftest.py, after flow_selftest3.lua: the two fixes of piece 7's review (2026-12-10).
-- 10: a module whose "on" throws is tried once more, else named in chat and kept for the next login; without
--     /uadd missed on the saved file never holds samples (a mark mid-run; a run cut short with nothing off: gone).
local H = HARNESS
local M = H.st
local R = M.R
local O = H.ofa
local Res = O.h.Res
local U = UADD

local fl = { on = true, fails = 0 }
local function FlOn() return fl.on end

local function Setup()
    if fl.frame then fl.frame:Show() H.step(0.05) return end
    U.RegisterModule("stflaky", { title = "stflaky", Status = function() return "on" end,
        Command = function(word)
            if word == "off" then fl.on = false
            elseif word == "on" then
                if fl.fails > 0 then fl.fails = fl.fails - 1 error("flaky on") end
                fl.on = true
            end
        end })
    U.MissedModule("stflaky", { roots = { "StFlakyFrame" }, test = function(t) return t == "Flaky gizmo" end })
    local f = CreateFrame("Frame", "StFlakyFrame", UIParent)
    f:SetSize(300, 200)
    f:Show()
    fl.frame = f
    M.Driven(f, "Хиткий гаджет", "Flaky gizmo", "both", nil, nil, FlOn)
    H.step(0.05)
end

R[10] = function()
    local out = {}
    Setup()
    fl.fails = 2                                                            -- the check's "on", then Restore's first
    local from = #H.chat
    M.Run("stflaky")
    local said = table.concat(H.chat, " / ", from + 1)
    Res(out, "st 10 an \"on\" that throws twice is tried again: the module on at the end", fl.on
        and not U.SelfTestBusy() and not said:find("не ввімкнувся", 1, true), said)
    fl.fails = 9
    from = #H.chat
    M.Run("stflaky")
    said = table.concat(H.chat, " / ", from + 1)
    local left = UADD_DB.health.selftest
    Res(out, "st 10 an \"on\" that keeps throwing: chat names it, the saved mark keeps it for the next login",
        not fl.on and not U.SelfTestBusy() and said:find("не ввімкнувся: stflaky", 1, true) ~= nil
        and type(left) == "table" and left.restore == "stflaky" and left.modules == nil, said)
    fl.fails = 0
    H.fire("PLAYER_LOGIN")
    O.wait(6)
    Res(out, "st 10 at the next login it is on again, the mark gone", fl.on and UADD_DB.health.selftest == nil,
        tostring(fl.on))
    SlashCmdList.UADD("selftest stflaky")                                   -- /uadd missed off here (st 9 ends so)
    local mid = UADD_DB.health.selftest
    local midOk = U.SelfTestBusy() and type(mid) == "table" and mid.modules == nil
    H.pump(4000, function() return not U.SelfTestBusy() end, 0.05)
    Res(out, "st 10 not opted in: mid-run the saved file holds only a mark, no samples", midOk,
        type(mid) == "table" and tostring(mid.modules) or tostring(mid))
    UADD_DB.health.selftest = { at = 1, done = false, modules = { stflaky = { english = { "Flaky: a whisper" } } } }
    H.fire("PLAYER_LOGIN")                                                  -- a /reload mid-run, nothing was off
    O.wait(6)
    Res(out, "st 10 at login a run cut short with nothing off, not opted in: its record gone",
        UADD_DB.health.selftest == nil, "")
    fl.frame:Hide()
    H.step(0.016)
    return out
end
