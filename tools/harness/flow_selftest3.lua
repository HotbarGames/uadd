-- Lua steps 8-9 for flow_selftest.py and M.shake (chaos_more.py), after flow_selftest.lua (its HARNESS.st, helpers).
-- Piece 7 (2026-12-10): a module with no recipe is swept (UADD/SelfTestSweep.lua): what it shows now, under the name
-- net's roots (its spec's roots, its addon's top frames by name) and the lists its window opened; never a hidden one.
-- 8: three made-up modules with no recipe: "stsweep" (a window, a hidden window, a DropDownList its button opened),
--    "sthidden" (its only window hidden), "stbyname" (no roots given: its addon's top frame by name).
-- 9: opt-in: no record saved without /uadd missed on, one with it; the name net reads nothing while the run goes.
local H = HARNESS
local M = H.st
local R = M.R
local O = H.ofa
local Res = O.h.Res
local U = UADD
local LATIN = "Fonts\\FRIZQT__.TTF"

local sw = { on = true, by = true, hidOff = 0 }
M.sw = sw
local function SwOn() return sw.on end
local function ByOn() return sw.by end
local KNOWN = { ["Moth gizmo"] = true, ["Sleepy moth"] = true, ["Quiet moth"] = true, ["Sweep gizmo"] = true }

local function Window(name, shown, parent)
    local f = CreateFrame("Frame", name, parent or UIParent)
    f:SetSize(300, 200)
    if shown then f:Show() else f:Hide() end
    return f
end

local function Latin(parent, text)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    fs:SetFont(LATIN, 12, "")
    fs:SetText(text)
    return fs
end

-- The three modules and their windows (once a game).
function M.SweepSetup()
    if sw.ready then return end
    sw.ready = true
    U.RegisterModule("stsweep", { title = "stsweep", Status = function() return "on" end,
        Command = function(word) if word == "off" then sw.on = false elseif word == "on" then sw.on = true end end })
    U.RegisterModule("sthidden", { title = "sthidden", Status = function() return "on" end,
        Command = function(word) if word == "off" then sw.hidOff = sw.hidOff + 1 end end })
    U.RegisterModule("stbyname", { title = "stbyname", Status = function() return "on" end,
        Command = function(word) if word == "off" then sw.by = false elseif word == "on" then sw.by = true end end })
    U.MissedModule("stsweep", { roots = { "StSweepFrame", "StSweepHidden", "StSweepScanner", "StSweepTip" },
        test = function(t) return KNOWN[t] end })
    U.MissedModule("sthidden", { roots = function() return { "StHiddenFrame" } end, test = function() return true end })
    U.MissedModule("stbyname", { addon = "StByNameAddon", test = function(t) return t == "Named gizmo" end })
    local f = Window("StSweepFrame", true)
    sw.frame = f
    M.Driven(f, "Метеликовий гаджет", "Moth gizmo", "both", nil, nil, SwOn)
    M.Driven(f, "Сонний метелик", "Sleepy moth", "hold", nil, nil, SwOn)     -- the key turns it, off leaves it: ours
    M.Driven(f, "Чужий метелик", "Other moth", "hold", nil, nil, SwOn)       -- the same, its English not the module's
    M.Driven(f, "Тихий метелик", "Quiet moth", "off", nil, nil, SwOn)        -- off turns it, the key leaves it
    Latin(f, "Sweep gizmo")                                                 -- English the module has words for
    Latin(f, "Широкий метелик")                                             -- Cyrillic in a Latin file: boxes
    Latin(Window("StSweepHidden", false), "Sweep gizmo")                    -- a hidden window: never looked at
    local scan = CreateFrame("GameTooltip", "StSweepScanner", UIParent)     -- a scanner: shown, no point, drawn nowhere
    scan:Show()
    Latin(scan, "Sweep gizmo")
    local tip = CreateFrame("GameTooltip", "StSweepTip", UIParent)          -- a placed tooltip: the player sees it
    tip:SetPoint("CENTER") tip:Show()
    Latin(tip, "Sweep gizmo")
    sw.tips = { scan, tip }
    local button = CreateFrame("Button", nil, f)
    local list = rawget(_G, "DropDownList1") or Window("DropDownList1", true)
    list:Show()
    rawset(list, "dropdown", button)                                        -- the list its button opened (lent)
    Latin(list, "Списковий метелик")
    sw.list = list
    Latin(Window("StHiddenFrame", false), "Прихований метелик")
    local by = Window("StByNameAddonMainWindow", true)
    sw.byFrame = by
    M.Driven(by, "Іменний гаджет", "Named gizmo", "both", nil, nil, ByOn)
    H.step(0.05)
end

function M.SweepHide()
    sw.frame:Hide() sw.list:Hide() sw.byFrame:Hide()
    for _, t in ipairs(sw.tips or {}) do t:Hide() end
    H.step(0.016)
end

local function Has(list, s) return M.Lines(list):find(s, 1, true) ~= nil end

-- 8: the sweep over the three modules, with OneForAll's recipe and the dummy beside them.
R[8] = function()
    local out, quiet = {}, H.boxQuiet
    H.boxQuiet = true                                                       -- these boxes are wanted (lesson 45)
    M.SweepSetup()
    local rec = M.Run()
    local m, hid, by = rec.modules.stsweep or {}, rec.modules.sthidden or {}, rec.modules.stbyname or {}
    local c, h, o = m.counts or {}, m.hold or {}, m.offon or {}
    Res(out, "st 8 a module with no recipe is swept: what it shows now", rec.done == true and m.how == "sweep"
        and not m.skip and not m.err and (m.checked or 0) >= 7 and (rec.modules.oneforall or {}).how == nil,
        ("%s %s %s %s"):format(tostring(m.how), tostring(m.skip), tostring(m.checked), tostring(m.err)))
    Res(out, "st 8 sweep: boxes in its window and in the list its window opened", c.boxes == 2
        and Has(m.boxes, "Широкий метелик") and Has(m.boxes, "Списковий метелик"), M.Lines(m.boxes))
    Res(out, "st 8 sweep: English it has words for, shown windows only", c.english == 2, M.Lines(m.english))
    Res(out, "st 8 sweep: a tooltip drawn nowhere (a scanner, no point) is left out; a placed one is looked at",
        not Has(m.english, "StSweepScanner") and Has(m.english, "StSweepTip"), M.Lines(m.english))
    Res(out, "st 8 sweep: the key leaves a text off turns: held, still ours", h.result == "fail"
        and Has(h.lines, "held, still ours: StSweepFrame: Тихий метелик"), M.Lines(h.lines))
    Res(out, "st 8 sweep: off leaves a text whose held English the module knows: off, still ours", o.result == "fail"
        and Has(o.lines, "off, still ours: StSweepFrame: Сонний метелик"), M.Lines(o.lines))
    Res(out, "st 8 sweep: a text whose held English the module does not know is another's, no failure",
        not Has(o.lines, "Чужий") and o.other == 1, tostring(o.other) .. " " .. M.Lines(o.lines))
    Res(out, "st 8 a module whose only window is hidden: not shown, never turned off", hid.skip == "not shown"
        and sw.hidOff == 0, tostring(hid.skip) .. " " .. sw.hidOff)
    Res(out, "st 8 a window found by its addon's name is swept", by.how == "sweep" and (by.checked or 0) >= 1
        and (by.hold or {}).result == "ok" and (by.offon or {}).result == "ok",
        ("%s %s %s"):format(tostring(by.skip), tostring((by.hold or {}).result), tostring((by.offon or {}).result)))
    local t = U.SelfTestTotals(rec)
    Res(out, "st 8 back: each swept module on, the key not shown; totals count the swept", sw.on and sw.by
        and not U.originalShown and t.mods == 3 and t.none == 2, ("mods %d none %d"):format(t.mods, t.none))
    M.SweepHide()                                                           -- before the segment's own box check
    H.boxQuiet = quiet
    return out
end

-- 9: the record is saved only while /uadd missed on; the name net waits while the run goes (its off is on purpose).
R[9] = function()
    local out, from = {}, #H.chat
    local rec = M.Run("stbyname")
    local said = table.concat(H.chat, " / ", from + 1)
    Res(out, "st 9 without /uadd missed on: no record saved, chat says so", rec and rec.done == true
        and UADD_DB.health.selftest == nil and said:find("не записано", 1, true) ~= nil, said)
    SlashCmdList.UADD("missed on")
    local N, looks, busyLooks = U.NameNet, 0, 0
    local look = N.Look
    N.Look = function(...)
        looks = looks + 1
        if U.SelfTestBusy() then busyLooks = busyLooks + 1 end
        return look(...)
    end
    sw.byFrame:Show()
    O.wait(3)
    from = #H.chat
    local before = looks
    SlashCmdList.UADD("selftest stbyname")
    H.pump(4000, function() return not U.SelfTestBusy() end, 0.05)
    O.wait(3)
    rec = U.SelfTestLast()
    said = table.concat(H.chat, " / ", from + 1)
    Res(out, "st 9 with /uadd missed on: the record saved, chat says after /reload", UADD_DB.health.selftest == rec
        and rec.saved == true and said:find("після /reload", 1, true) ~= nil, said)
    Res(out, "st 9 the name net reads nothing while the run goes, and reads again after it", busyLooks == 0
        and looks > before, ("busy %d, all %d, before %d"):format(busyLooks, looks, before))
    N.Look = look
    SlashCmdList.UADD("missed off")
    UADD_DB.health.selftest = { restore = "stbyname" }                      -- a run cut short, not opted in
    sw.by = false
    H.fire("PLAYER_LOGIN")
    O.wait(6)
    Res(out, "st 9 at login a cut-short run not opted in: its module on again, its record gone", sw.by
        and UADD_DB.health.selftest == nil, tostring(sw.by))
    M.SweepHide()
    return out
end

-- The chaos recipe (chaos_more.py "selftest sweep", lesson 21): a module whose roots, test, keep and off throw, odd
-- texts and frames, windows shown and hidden, /uadd missed on and off, fights in the middle of runs. Returns nil when
-- all is well after: no run left, the key not shown, every module on, OneForAll's title ours; else what is wrong.
function M.shake(seed)
    math.randomseed(seed)
    H.boxQuiet = true                                                       -- its Cyrillic in a Latin file is wanted
    M.SweepSetup()
    local f = Window("StOddFrame", true)
    U.RegisterModule("stodd", { title = "stodd", Status = function() return "on" end,
        Command = function(word) if word == "off" and math.random() < 0.5 then error("chaos: off") end end })
    U.MissedModule("stodd", { roots = function()
            if math.random() < 0.3 then error("chaos: roots") end
            return { f, "NoSuchFrame", 5, {}, "StSweepFrame" }
        end,
        test = function() if math.random() < 0.3 then error("chaos: test") end return true end,
        keep = function() error("chaos: keep") end })
    local odd = { "", " ", string.rep("Гаджет ", 3000), "|cffff0000Червоний|r", "Half Гаджет", "\208\176", "\0",
                  "%s %d", "|T:0|t", "Plain gizmo" }
    local labels = {}
    for i = 1, 8 do labels[i] = Latin(f, odd[i]) end
    rawset(labels[1], "GetText", function() error("chaos: GetText") end)
    rawset(labels[2], "GetText", function() return {} end)
    rawset(labels[3], "IsVisible", function() error("chaos: IsVisible") end)
    rawset(labels[4], "IsTruncated", function() return "yes" end)
    rawset(labels[5], "GetFont", function() error("chaos: GetFont") end)
    local kid = Window("StOddKid", true, f)
    rawset(kid, "IsVisible", function() error("chaos: kid") end)
    local wins = { f, sw.frame, sw.list, sw.byFrame }
    local fight, swept = false, 0
    for _ = 1, 8 do
        for _, w in ipairs(wins) do if math.random() < 0.5 then w:Show() else w:Hide() end end
        local fs = labels[math.random(6, 8)]
        fs:SetText(odd[math.random(#odd)])
        if math.random() < 0.3 then SlashCmdList.UADD(({ "missed on", "missed off" })[math.random(2)]) end
        SlashCmdList.UADD("selftest" .. (math.random() < 0.3 and " stodd" or ""))
        if math.random() < 0.5 then O.wait(math.random() * 3)
        else                                                                -- till a module is off for the check
            H.pump(2000, function()
                local r = UADD_DB.health.selftest                           -- the record or the mark
                return not U.SelfTestBusy() or (type(r) == "table" and r.restore ~= nil)
            end, 0.05)
        end
        if math.random() < 0.6 then
            fight = true
            H.fire("PLAYER_REGEN_DISABLED")
            H.combat = true
            O.wait(math.random())
        end
        if fight then
            fight = false
            H.combat = false
            H.fire("PLAYER_REGEN_ENABLED")
        end
        H.pump(4000, function() return not U.SelfTestBusy() end, 0.05)
        local m = (U.SelfTestLast() or {}).modules or {}
        for _, k in ipairs({ "stsweep", "stodd", "stbyname" }) do
            if type(m[k]) == "table" and m[k].how == "sweep" and not m[k].skip then swept = swept + 1 end
        end
        O.wait(1.5)
    end
    SlashCmdList.UADD("missed off")
    for _, w in ipairs(wins) do w:Hide() end
    f:Hide()
    O.wait(0.5)
    local ns = H.ns.UADD_OneForAll
    local bad = {}
    if swept == 0 then bad[#bad + 1] = "no run swept a module" end
    if U.SelfTestBusy() then bad[#bad + 1] = "a run still going" end
    if U.originalShown then bad[#bad + 1] = "the key left shown" end
    if not (sw.on and sw.by) then bad[#bad + 1] = "a swept module left off" end
    if not ns.On() or not O.h.Cyr(OneForAllStandIn.title:GetText()) then bad[#bad + 1] = "OneForAll not back" end
    local rec, saved = U.SelfTestLast(), UADD_DB.health.selftest
    if type(rec) ~= "table" or rec.restore ~= nil or (type(saved) == "table" and saved.restore ~= nil) then
        bad[#bad + 1] = "a module waits to be put back"
    end
    if type(saved) == "table" and saved.modules ~= nil and not saved.saved then
        bad[#bad + 1] = "samples saved by a run not opted in"
    end
    return #bad > 0 and table.concat(bad, "; ") or nil
end
