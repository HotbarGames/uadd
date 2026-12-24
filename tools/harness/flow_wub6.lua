-- flow_wub.py steps, after flow_wub5.lua:
--   kept   texts Wuber made while we were on and uses on hold or after off; what a player typed stays as typed
--   once   ns.Field: Wuber's own function runs once, whoever throws
local H = HARNESS
local M = H.wub
local R, X = M.R, M._
local Res = X.Res

R.kept = function()
    local out, W, ns = {}, X.W, X.ns
    local DR = W.Drive
    local reason, about = W.L["abused Scroll of Liminal Passage"], W.Lf("%d min ago", 3)
    if X.FULL then Res(out, "the kept texts are ours", ns.Cyr(reason) and ns.Cyr(about), reason .. " / " .. about) end
    local function Reason(name, text, ...)      -- Wuber's own scroll blocks pass false, nil, false after the reason
        for k in pairs(DR.db.blocklist) do DR.db.blocklist[k] = nil end
        pcall(DR.Blacklist, name, text, ...)
        local e
        for _, v in pairs(DR.db.blocklist) do e = v end
        for k in pairs(DR.db.blocklist) do DR.db.blocklist[k] = nil end
        return e and e.reason
    end
    local function Look(what)
        local got = Reason("Zed-Realm", reason, false, nil, false)
        Res(out, what .. ": a kept block reason is saved in English", got == "abused Scroll of Liminal Passage", got)
        local at = #H.wubSent
        got = Reason("Zed-Realm", "краде золото")
        Res(out, what .. ": a reason the player typed is saved as typed", got == "краде золото", got)
        X.Wait(200)
        X.Typed(at)
        local ok, text, en = pcall(DR.SaidLf, "%s saved", about)
        Res(out, what .. ": a whisper line around a kept text is English", ok and type(text) == "string" and not ns.Cyr(text)
            and not ns.Cyr(tostring(en)), tostring(text))
        Res(out, what .. ": Wuber writes to others in English", DR.WritesEnglish() == true or not ns.Cyr(W.L["Close"]), "")
    end
    Look("on")
    X.Hold(true)
    Look("held")
    X.Hold(false)
    X.Off()
    Look("off")
    local _, _, guards = ns.FieldCount()
    Res(out, "off: every guard is still there", guards >= 10, guards)
    X.On()
    return out
end

R.once = function()
    local out, U, ns = {}, X.U, X.ns
    local fault, report, faults = U.Fault, U.ReportError, 0
    U.Fault, U.ReportError = function() faults = faults + 1 end, function() end
    local ways = { { "one value" }, { "many", "many" }, { "a guard", nil, "guard" }, { "a guard of many", "many", "guard" } }
    for _, w in ipairs(ways) do
        local runs, box = 0, {}
        box.Throws = function() runs = runs + 1 error("Wuber's own", 0) end
        box.Before = function(a) runs = runs + 1 return a end
        box.After = function(a) runs = runs + 1 return a end
        ns.Field(box, "Throws", function(orig, ...) return true, orig(...) end, w[2], w[3])
        ns.Field(box, "Before", function() error("ours", 0) end, w[2], w[3])
        ns.Field(box, "After", function(orig, ...) orig(...) error("ours", 0) end, w[2], w[3])
        faults = 0
        local ok, err = pcall(box.Throws, 1)
        Res(out, w[1] .. ": its own error reaches its caller, it ran once", not ok and err == "Wuber's own" and runs == 1,
            runs .. " runs, " .. tostring(err))
        Res(out, w[1] .. ": its own error is not counted as ours", faults == 0, faults)
        runs, faults = 0, 0
        local fine, got = pcall(box.Before, "x")
        Res(out, w[1] .. ": our error before it: it runs once and answers", fine and got == "x" and runs == 1 and faults == 1,
            runs .. " runs, " .. tostring(got) .. ", " .. faults .. " counted")
        runs, faults = 0, 0
        fine, got = pcall(box.After, "x")
        Res(out, w[1] .. ": our error after it: it ran once and answers", fine and got == "x" and runs == 1 and faults == 1,
            runs .. " runs, " .. tostring(got) .. ", " .. faults .. " counted")
    end
    U.Fault, U.ReportError = fault, report
    return out
end
