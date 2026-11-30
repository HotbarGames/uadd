-- Lua helpers for tools/test_tip_switch.py: the hover moves from one bag item to the next (lesson 53).
-- Run before the game starts. Reached from Python as HARNESS.tipswitch.
--
-- GameTooltip gets 16 lines and the client's ways: ClearLines / SetOwner hide the lines and run
-- OnTooltipCleared; the item's own lines are set by "the client" (the raw SetText, no Lua hook sees them, as
-- SetBagItem does), then lines other addons add go through tip:AddLine / AddDoubleLine from chunks named as
-- their files, then tip:Show(). Every hook put on with hooksecurefunc or HookScript is timed (its own time,
-- without the hooks it calls), by the UADD module that put it on (the first UADD_ file up the stack), else
-- by the folder of the hook's own file. All English here is made up.
local H = HARNESS
local W = H.Widget
local B = {}
H.tipswitch = B

local clock, N = os.clock, 16
local rawSet, rawShow, rawHide = W.SetText, W.Show, W.Hide
local tip = GameTooltip
local function Line(side, i) return rawget(_G, "GameTooltipText" .. side .. i) end
for i = 1, N do
    for _, side in ipairs({ "Left", "Right" }) do
        local fs = Line(side, i) or tip:CreateFontString("GameTooltipText" .. side .. i)
        W.SetFontObject(fs, (i == 1 and side == "Left") and GameTooltipHeaderText or GameTooltipText)
        fs.__tipLine = true
        rawHide(fs)
    end
end

local function Cleared(self)
    for i = 1, N do
        for _, side in ipairs({ "Left", "Right" }) do local fs = Line(side, i) rawSet(fs, nil) rawHide(fs) end
    end
    self.__lines = 0
    local f = self:GetScript("OnTooltipCleared")
    if f then f(self) end
end
local function Add(self, l, r)
    local n = (self.__lines or 0) + 1
    if n > N then return end
    self.__lines = n
    rawSet(Line("Left", n), l) rawShow(Line("Left", n))
    if r then rawSet(Line("Right", n), r) rawShow(Line("Right", n)) end
end
tip.ClearLines = Cleared
tip.SetOwner = function(self, owner) self.__owner = owner Cleared(self) end
tip.AddLine = function(self, t) Add(self, t) end
tip.AddDoubleLine = function(self, l, r) Add(self, l, r) end
tip.NumLines = function(self) return self.__lines or 0 end

-- ── Timing every hook ─────────────────────────────────────────────────────────────────────────
B.on, B.stats = false, {}
local stack = {}
local function Bucket(fn)
    for lv = 3, 24 do
        local info = debug.getinfo(lv, "S")
        if not info then break end
        local m = (info.source or ""):match("AddOns[/\\](UADD_[^/\\]+)")
        if m then return m end
    end
    local src = debug.getinfo(fn, "S").source or ""
    return src:match("AddOns[/\\]([^/\\]+)") or src
end
local function Timed(key, fn)
    return function(...)
        if not B.on then return fn(...) end
        local t0 = clock()
        stack[#stack + 1] = 0
        local r = { pcall(fn, ...) }
        local child = table.remove(stack)
        local dt = clock() - t0
        if #stack > 0 then stack[#stack] = stack[#stack] + dt end
        local s = B.stats[key]
        if not s then s = { t = 0, n = 0 } B.stats[key] = s end
        s.t, s.n = s.t + dt - child, s.n + 1
        if not r[1] then error(r[2], 0) end
        return unpack(r, 2, table.maxn(r))
    end
end
local hsf = hooksecurefunc
function hooksecurefunc(a, b, c)
    if type(a) == "string" then return hsf(a, Timed(Bucket(b) .. " " .. a, b)) end
    if type(c) ~= "function" then return hsf(a, b, c) end
    return hsf(a, b, Timed(Bucket(c) .. " " .. tostring(b), c))
end
local hookScript = W.HookScript
function W.HookScript(self, name, fn)
    if type(fn) ~= "function" then return hookScript(self, name, fn) end
    return hookScript(self, name, Timed(Bucket(fn) .. " " .. tostring(name), fn))
end

-- ── The item and the lines other addons add ───────────────────────────────────────────────────
local function Chunk(folder)
    return (loadstring or load)([[
local tip, lines = ...
for i = 1, #lines do local l = lines[i] if l[2] then tip:AddDoubleLine(l[1], l[2]) else tip:AddLine(l[1]) end end]],
        "@Interface/AddOns/" .. folder .. "/TipSwitchTest.lua")
end
local PAWN, AUC, MC = Chunk("Pawn"), Chunk("Auctionator"), Chunk("Mastercraft")
local GAME = (loadstring or load)([[
local tip, lines = ...
for i = 1, #lines do local l = lines[i] if l[2] then tip:AddDoubleLine(l[1], l[2]) else tip:AddLine(l[1]) end end]],
    "@Interface/FrameXML/TipSwitchTest.lua")
B.viaLua = false        -- true: the item's own lines go through tip:AddLine too (a tooltip built in Lua)
B.extra = {}             -- more lines of Mastercraft's (a text of ours, picked by the test)
function B.item(k)
    return {
        { "Band of the Quixling " .. k }, { "Quixly bound when picked" }, { "Finger" },
        { "+" .. (k % 20) .. " Stamina" }, { "+" .. (k % 13) .. " Wobble" }, { "Durability " .. (k % 40) .. " / 40" },
        { "Requires Level " .. (k % 60) }, { "Equip: Wobbles the wearer by up to " .. k .. "." },
        { "Item Level " .. (k % 70) }, { "Sell Price", (k % 9) .. "g " .. (k % 60) .. "s" },
    }
end
-- One hover: the old tooltip hides (sw), the client clears it and fills the item, the addons add theirs, Show.
function B.hover(k, sw)
    if sw then tip:Hide() end
    tip:SetOwner(UIParent, "ANCHOR_NONE")
    if B.viaLua then GAME(tip, B.item(k)) else for _, l in ipairs(B.item(k)) do Add(tip, l[1], l[2]) end end
    PAWN(tip, { { "Wobble scale:", (k % 300) .. "." .. (k % 10) } })
    AUC(tip, { { "Gizmo price", (k % 50) .. "g" }, { "Gizmo seen", (k % 7) .. " days" } })
    MC(tip, B.extra)
    tip:Show()
end
-- n switches between items: cold (a new item each time) or warm (A and B, again and again). Returns ms per
-- switch for each hook key, and the total of UADD's keys.
local function Ms() local t = {} for k, s in pairs(B.stats) do t[k] = s.t * 1000 end return t end
function B.run(n, cold)
    for i = 1, 6 do B.hover(i % 2, true) end
    B.stats = {}
    B.on = true
    local ok, err = pcall(function() for i = 1, n do B.hover(cold and (1000 + i) or (i % 2), true) end end)
    B.on = false
    if not ok then error(err, 0) end
    local t, all = Ms(), 0
    for k, v in pairs(t) do t[k] = v / n if k:find("^UADD") then all = all + t[k] end end
    return t, all
end
-- Where the time goes (a bench aid, not a check): samples every 100 VM steps, by file:line, the top ones.
function B.profile(n, cold, top, by)
    local hits, set = {}, debug.sethook
    set(function()
        local lv, info = 2, debug.getinfo(2, "Sl")
        if by then      -- the first line outside `by` (a file name part): who called it
            while info and info.short_src:find(by, 1, true) do lv = lv + 1 info = debug.getinfo(lv, "Sl") end
        end
        if info then local k = info.short_src .. ":" .. (info.currentline or 0) hits[k] = (hits[k] or 0) + 1 end
    end, "", 100)
    debug.sethook = function() end                   -- H.call's watchdog would take ours off
    local ok, err = pcall(function() for i = 1, n do B.hover(cold and (5000 + i) or (i % 2), true) end end)
    debug.sethook = set
    set()
    if not ok then error(err, 0) end
    local list = {}
    for k, v in pairs(hits) do list[#list + 1] = { k, v } end
    table.sort(list, function(a, b) return a[2] > b[2] end)
    local out = {}
    for i = 1, math.min(top or 40, #list) do out[i] = list[i][2] .. "  " .. list[i][1] end
    return table.concat(out, "\n")
end
-- Work, not time (the same on any PC): over n cold switches, the VM steps (one sample per 100) spent in
-- files whose name holds `part`, and in all; per switch.
function B.share(n, part)
    local mine, all, set = 0, 0, debug.sethook
    set(function()
        local info = debug.getinfo(2, "S")
        all = all + 1
        if info and info.short_src:find(part, 1, true) then mine = mine + 1 end
    end, "", 100)
    debug.sethook = function() end                   -- H.call's watchdog would take ours off
    local ok, err = pcall(function() for i = 1, n do B.hover(7000 + i, true) end end)
    debug.sethook = set
    set()
    if not ok then error(err, 0) end
    return mine / n, all / n
end
-- The whole hover's work (lesson 53): over n switches, cold (a new item each time) or warm (A and B again and
-- again, after a few to warm up), the VM steps (one sample per 100) spent in UADD's files (core and modules), in
-- all; per switch. With `by` (a bench aid, not for a bound): also by module, the first UADD_ file up the stack, so
-- core work done for a module counts as its own (else UADD). The hook's own steps eat into the count of 100 in Lua
-- 5.1, so the stack walk samples more often: compare `by` runs only with `by` runs.
local function Mod(src) return (src or ""):match("AddOns[/\\](UADD[^/\\]*)[/\\]") end
local coldAt = 9000                                  -- each cold run gets items no run hovered before
function B.steps(n, cold, by)
    local ours, all, set, at = 0, 0, debug.sethook, coldAt
    if cold then coldAt = coldAt + n end
    local function K(i) return cold and (at + i) or (i % 2) end
    if not cold then for i = 1, 6 do B.hover(K(i), true) end end
    set(function()
        local info = debug.getinfo(2, "S")
        all = all + 1
        local m = info and Mod(info.source)
        if not m then return end
        ours = ours + 1
        if not by then return end
        for lv = 2, 30 do
            local up = debug.getinfo(lv, "S")
            if not up then break end
            local u = Mod(up.source)
            if u and u ~= "UADD" then m = u break end
        end
        by[m] = (by[m] or 0) + 1
    end, "", 100)
    debug.sethook = function() end                   -- H.call's watchdog would take ours off
    local ok, err = pcall(function() for i = 1, n do B.hover(K(i), true) end end)
    debug.sethook = set
    set()
    if not ok then error(err, 0) end
    for k, v in pairs(by or {}) do by[k] = v / n end
    return ours / n, all / n, by
end
-- Hook calls per switch on keys that match a pattern (a count, not a time: for the checks).
function B.calls(pattern)
    local c = 0
    for k, s in pairs(B.stats) do if k:find(pattern) then c = c + s.n end end
    return c
end
function B.lines()
    local out = {}
    for i = 1, tip:NumLines() do
        local l, r = Line("Left", i), Line("Right", i)
        out[#out + 1] = (l:GetText() or "") .. "|" .. (r:GetText() or "") .. "|" .. tostring((l:GetFont()))
    end
    return table.concat(out, "\n")
end
