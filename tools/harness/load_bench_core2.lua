-- Lua side of tools/harness/load_bench_core2.py (run after load_bench.lua, once the game has started): what three
-- core files cost in normal play, as the owner plays (UADD/BoxGuard.lua, UADD/Walk.lua, UADD/TipMissed.lua).
-- Besides the VM steps (load_bench.lua's counter), the client's C work they make: the calls below, billed to the
-- UADD file that made the call (the caller one level up), counted only while `on`. All English here is made up.
local H = HARNESS
local LB = H.loadbench
local W = H.Widget
local getinfo, find, sub = debug.getinfo, string.find, string.sub

local KINDS = { "GetUnboundedStringWidth", "SetFont", "GetFont", "GetText", "SetText", "IsVisible", "GetRegions",
    "GetChildren" }
local calls = {}            -- "UADD/BoxGuard.lua GetText" -> n
local on = false
LB.c2calls = calls
local function Count(kind)
    local src = ""
    for lv = 3, 6 do                -- past a pcall (Walk.lua reads under one): the Lua file that asked
        local i = getinfo(lv, "S")
        if not i then break end
        src = i.source or ""
        if src ~= "=[C]" then break end
    end
    if find(src, "^@AddOns/UADD") then
        local k = sub(src, 9) .. " " .. kind
        calls[k] = (calls[k] or 0) + 1
    end
end
for _, m in ipairs(KINDS) do
    local fn = W[m]
    if fn then W[m] = function(self, ...) if on then Count(m) end return fn(self, ...) end end
end
for _, m in ipairs({ "After", "NewTicker", "NewTimer" }) do
    local fn = C_Timer[m]
    if fn then C_Timer[m] = function(...) if on then Count("timer") end return fn(...) end end
end
-- Runs fn(...) with the C calls counted; returns "file kind\tn" lines.
function LB.c2(fn, ...)
    for k in pairs(calls) do calls[k] = nil end
    on = true
    local ok, err = pcall(fn, ...)
    on = false
    if not ok then error(err, 0) end
    local out = {}
    for k, n in pairs(calls) do out[#out + 1] = k .. "\t" .. n end
    table.sort(out)
    return table.concat(out, "\n")
end

-- ── The box guard: 3000 shown texts in our font it watches; some change as play goes on ────────────────
local NOTE = "\208\157\208\190\209\130\208\176\209\130\208\186\208\176 "          -- "Нотатка " (made up)
local live, churn = {}, 0
function LB.c2live(n)
    local f = CreateFrame("Frame", "Core2LiveFrame", UIParent)
    local U, kept, w = UADD, {}, 0
    for i = 1, n do
        local fs = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        U.CyrFix(fs, kept)
        fs:SetText(NOTE .. i)
        U.BoxWatch(fs)
        live[i] = fs
        if U.BoxWatched(fs) then w = w + 1 end
    end
    return w
end
-- Another addon's code: per frame, `per` watched texts get a new text (a counter, a timer), `same` the same one.
local SET = (loadstring or load)([[
local list, at, per, same, stamp, note = ...
local n = #list
for k = 0, per - 1 do
    local fs = list[(at + k) % n + 1]
    fs:SetText(note .. stamp .. "." .. k)
end
for k = 0, same - 1 do
    local fs = list[(at + per + k) % n + 1]
    fs:SetText(fs:GetText())
end]], "@AddOns/BenchOther/Live.lua")
-- One frame of play: `per` texts changed, `same` set again unchanged, then the frame (H.step).
function LB.c2frame(per, same)
    churn = churn + 1
    if per > 0 or same > 0 then SET(live, churn * 7, per, same, churn, NOTE) end
    H.step(1 / 60)
end

-- ── The walker: a window of n frames, walked by a walker of its own (UADD/Walk.lua, WalkJob.lua) ──────────
local WORDS = { ["Wobble gizmo"] = "\208\147\209\150\208\183\208\188\208\190", -- made up ("Гізмо")
    ["Quix count"] = "\208\155\209\150\209\135\208\184\208\187\209\140\208\189\208\184\208\186" }  -- ("Лічильник")
local walkers, walked = {}, {}
function LB.c2walkSetup(name, n)
    local root = CreateFrame("Frame", name, UIParent)
    local panels, rows = 40, math.floor((n - 41) / 40)
    walked[name] = {}
    for p = 1, panels do
        local panel = CreateFrame("Frame", nil, root)
        for r = 1, rows do
            local row = CreateFrame("Button", nil, panel)
            local fs = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            fs:SetText(r % 4 == 0 and "Wobble gizmo" or ("Quix row " .. p .. "." .. r))
            if r % 4 == 0 then walked[name][#walked[name] + 1] = fs end
        end
    end
    walkers[name] = UADD.Walk({ key = "c2" .. name, title = "Core2 " .. name, On = function() return true end,
        roots = { name }, Lookup = function(en) return WORDS[en] end, font = true })
    return panels * (rows + 1) + 1, walkers[name]
end
function LB.c2walkLater(name) walkers[name].Later() end
function LB.c2walkPart(name) walkers[name].Walk(_G[name]) end
function LB.c2walkDone(name)
    local n = 0
    for _, fs in ipairs(walked[name]) do if find(fs:GetText() or "", "[\208-\210]") then n = n + 1 end end
    return n, #walked[name]
end
-- The addon sets its walked texts again: `same` sets of the English it set before (ours goes back on), `new` sets
-- of a counter the walker has no word for, per call. Stands for a 20-a-second redraw.
local WSET = (loadstring or load)([[
local list, same, new, stamp = ...
for k = 1, same do list[(stamp + k) % #list + 1]:SetText("Wobble gizmo") end
for k = 1, new do list[(stamp + same + k) % #list + 1]:SetText("Quix count " .. stamp .. "." .. k) end]],
    "@AddOns/BenchOther/Walked.lua")
local wstamp = 0
function LB.c2walkSet(name, same, new, times)
    for _ = 1, times do
        wstamp = wstamp + 1
        WSET(walked[name], same, new, wstamp)
    end
end
