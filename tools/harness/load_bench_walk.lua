-- Lua side of tools/harness/load_bench.py's "walk" scenario (run after load_bench.lua): a module's window of n
-- frames (40 shown panels of rows, each frame with a text; every 4th row's text is a word of ours), walked by the
-- core walker (UADD/Walk.lua, WalkJob.lua) from its root on the next frame, as its OnShow asks. All English here
-- is made up (no addon's text).
local LB = HARNESS.loadbench
-- The walks' real-time cap a frame (UADD/WalkJob.lua U.WalkMS) lifted: the bench counts the unit backstop's steps,
-- and a real-clock cap under its step counter would measure the PC, not UADD (lesson 22 again). This file runs
-- before UADD loads: each walk setup lifts it (LB.walkLift; load_bench_core2.lua's setup calls it too).
function LB.walkLift() if UADD then UADD.WalkMS = 1e9 end end
local find = string.find
local function Cyr(t) return type(t) == "string" and find(t, "[\208-\210]") ~= nil end

local WALK_WORDS = { ["Wobble gizmo"] = "\208\147\209\150\208\183\208\188\208\190" }   -- made up ("Гізмо")
function LB.walkSetup(n)
    LB.walkLift()
    local root = CreateFrame("Frame", "BenchWalkRoot", UIParent)
    local panels, rows = 40, math.floor((n - 41) / 40)
    LB.walkTexts = {}
    for p = 1, panels do
        local panel = CreateFrame("Frame", nil, root)
        for r = 1, rows do
            local row = CreateFrame("Button", nil, panel)
            local fs = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            fs:SetText(r % 4 == 0 and "Wobble gizmo" or ("Quix row " .. p .. "." .. r))
            if r % 4 == 0 then LB.walkTexts[#LB.walkTexts + 1] = fs end
        end
    end
    LB.walkOn = true
    LB.walker = UADD.Walk({ key = "benchwalk", title = "Bench walk", On = function() return LB.walkOn end,
        roots = { "BenchWalkRoot" }, Lookup = function(en) return WALK_WORDS[en] end, font = true })
    LB.walker.Later()
    return panels * (rows + 1) + 1
end
-- How many of the window's words of ours show Ukrainian now.
function LB.walkDone()
    local n = 0
    for _, fs in ipairs(LB.walkTexts) do if Cyr(fs:GetText()) then n = n + 1 end end
    return n, #LB.walkTexts
end

-- ── tools/harness/load_bench_walk.py: windows of the sizes the walked modules meet, each with a walker of its own ──
local walkers, walked, roots = {}, {}, {}
-- A walker `name` with `n` windows (roots) of `panels` panels of `rows` rows (a Button and its text, every 4th
-- one a word of ours); `hidden`: every second panel hidden (a kept page's views).
function LB.wkSetup(name, n, panels, rows, hidden)
    LB.walkLift()
    walked[name], roots[name] = {}, {}
    local list = {}
    for k = 1, n do
        local root = CreateFrame("Frame", name .. k, UIParent)
        roots[name][k], list[k] = root, name .. k
        for p = 1, panels do
            local panel = CreateFrame("Frame", nil, root)
            if hidden and p % 2 == 0 then panel:Hide() end
            for r = 1, rows do
                local row = CreateFrame("Button", nil, panel)
                local fs = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
                fs:SetText(r % 4 == 0 and "Wobble gizmo" or ("Quix row " .. k .. "." .. p .. "." .. r))
                if r % 4 == 0 then walked[name][#walked[name] + 1] = { fs, panel } end
            end
        end
    end
    walkers[name] = UADD.Walk({ key = "wk" .. name, title = "Walk " .. name, On = function() return true end,
        roots = list, Lookup = function(en) return WALK_WORDS[en] end, font = true })
    return n * (panels * (rows + 1) + 1)
end
function LB.wkLater(name) walkers[name].Later() end
-- The module's own walk of each window (W.Walk), all in one frame (OneForAll's pages shown together).
function LB.wkPart(name) for _, f in ipairs(roots[name]) do walkers[name].Walk(f) end end
-- Texts with our word: ours now, of all; ours now, of those on shown panels.
function LB.wkDone(name)
    local n, all, sn, sall = 0, 0, 0, 0
    for _, e in ipairs(walked[name]) do
        local ours = Cyr(e[1]:GetText()) and 1 or 0
        n, all = n + ours, all + 1
        if e[2]:IsShown() then sn, sall = sn + ours, sall + 1 end
    end
    return n, all, sn, sall
end
