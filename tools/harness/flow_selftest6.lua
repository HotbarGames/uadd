-- Lua step 12 for flow_selftest.py, after flow_selftest.lua (its HARNESS.st, setup and helpers): /uadd audit
-- (UADD/SelfTestAudit.lua) on the OneForAll window. Labels of the test's own under the map pin prefix (the module
-- leaves them alone): English with no words of ours is listed with its frame path; a link, a value and the player's
-- own name are not. Ukrainian labels (their English shown while the run holds the key, M.Driven "both"): a cut one,
-- one line past its box and a wrap are flagged against a short English; one whose English is cut there too is not.
-- A plain /uadd selftest lists none of it; "shots" takes a screenshot per page, none without the word.
local H = HARNESS
local M = H.st
local R = M.R
local O = H.ofa
local Res = O.h.Res
local U = UADD

local function Label(parent, text)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    fs:SetText(text)
    return fs
end

-- A Ukrainian label whose drawn measures are set by hand (the client's): cut, its width, its box, its lines, wrap.
local function Drawn(parent, uk, en, trunc, w, box, lines, wrap)
    local fs = M.Driven(parent, uk, en, "both")
    fs:SetWidth(box)
    fs:SetWordWrap(wrap)
    fs.IsTruncated = function() return trunc end
    local real = fs.GetUnboundedStringWidth
    fs.GetUnboundedStringWidth = function(self)
        local t = self:GetText() or ""
        if t:find("[\208\209]") then return w end
        return real(self)
    end
    fs.GetNumLines = function() return lines end
    return fs
end

local function Find(list, s)
    for _, e in ipairs(type(list) == "table" and list or {}) do
        if type(e) == "table" and type(e.t) == "string" and e.t:find(s, 1, true) then return e end
    end
end

local function All(list)
    local out = {}
    for _, e in ipairs(type(list) == "table" and list or {}) do
        out[#out + 1] = type(e) == "table" and (tostring(e.k) .. ":" .. tostring(e.t) .. "@" .. tostring(e.p)) or "?"
    end
    return table.concat(out, " / ")
end

local function Audit(arg)
    SlashCmdList.UADD("audit " .. arg)
    H.pump(6000, function() return not U.SelfTestBusy() end, 0.05)
    return U.SelfTestLast()
end

R[12] = function()
    local out = {}
    local p = CreateFrame("Frame", "OneForAllMapPinaudit", OneForAllFrame)
    p:SetSize(300, 200)
    Label(p, "Wobbly gizmo panel")
    Label(p, "|Hitem:1|h[Wobbly]|h")
    Label(p, "4hr 15min")
    Label(p, "Tester - Harness")
    Drawn(p, "Кнопочка", "Go", true, 120, 100, 1, true)     -- cut by its max lines: only IsTruncated tells
    Drawn(p, "Перемикачик", "Ok", false, 80, 30, 1, false)
    Drawn(p, "Довгий напис на два рядки", "Up", false, 250, 200, 2, true)
    Drawn(p, "Мітка", "A much longer english label here", true, 30, 20, 1, false)
    local shots = 0
    local had = rawget(_G, "Screenshot")
    Screenshot = function()                      -- as the client: the file is told written a frame later
        shots = shots + 1
        C_Timer.After(0, function() H.fire("SCREENSHOT_SUCCEEDED") end)
    end
    local plain = M.Run("oneforall")
    local pm = plain.modules.oneforall or {}
    Res(out, "st 12 a plain selftest lists no English left or cut", pm.left == nil and pm.clip == nil
        and plain.audit == nil and shots == 0, All(pm.left) .. " | " .. All(pm.clip))
    local rec = Audit("oneforall")
    local m = rec.modules.oneforall or {}
    local e = Find(m.left, "Wobbly gizmo panel")
    Res(out, "st 12 English left: listed with its frame path", rec.audit == true and rec.done == true and e ~= nil
        and tostring(e.p):find("OneForAllMapPinaudit", 1, true) ~= nil, All(m.left))
    Res(out, "st 12 a link is no English left", Find(m.left, "Wobbly]") == nil, All(m.left))
    Res(out, "st 12 a value is no English left", Find(m.left, "15min") == nil, All(m.left))
    Res(out, "st 12 the player's own name is no English left", Find(m.left, "Tester") == nil, All(m.left))
    local c1, c2, c3 = Find(m.clip, "Кнопочка"), Find(m.clip, "Перемикачик"), Find(m.clip, "Довгий")
    Res(out, "st 12 cut: a truncated Ukrainian, its English short", c1 ~= nil and c1.k == "clip", All(m.clip))
    Res(out, "st 12 cut: one line past its box", c2 ~= nil and c2.k == "clip", All(m.clip))
    Res(out, "st 12 wrap: two lines where the English takes one", c3 ~= nil and c3.k == "wrap", All(m.clip))
    Res(out, "st 12 cut: English cut too there is not ours", Find(m.clip, "Мітка") == nil, All(m.clip))
    Res(out, "st 12 no shots without the word", shots == 0, tostring(shots))
    local rs = Audit("oneforall shots")
    local ms = rs.modules.oneforall or {}
    Res(out, "st 12 shots: one per page opened", shots >= 2 and ms.shots == shots and rs.done == true,
        tostring(shots) .. " " .. tostring(ms.shots))
    Res(out, "st 12 all back after the audit", not OneForAllFrame:IsShown() and not U.originalShown
        and H.ns.UADD_OneForAll.On(), "")
    Screenshot = had
    M.gen = M.gen + 1
    p:Hide()
    H.step(0.1)
    return out
end
