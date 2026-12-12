-- Lua side of tools/harness/load_bench.py: the cost of one second of play, counted in Lua VM steps (the same
-- on any PC), with every UADD module and the core loaded at once. Run before the game starts; reached from
-- Python as HARNESS.loadbench. All English here is made up (no addon's text).
--
-- Counting: a count hook fires about every P VM steps (set again at its end), at a gap from P - P/2 to P + P/2 (the
-- same seeded sequence at each count; mean P, so a sample stands for P - 1 steps), so alike calls in a row do not
-- fall in step with a fixed gap (lesson 84 again, 2026-12-12). Each sample walks up the stack: the innermost UADD file on it ("UADD/Lines.lua") is
-- the file the step is billed to; a step with no UADD file on the stack is the game's or the stand-ins' (not
-- ours). The outermost UADD frame (file:line where its function starts) is the hook the game called.
-- Harness stubs that UADD calls (GetText, debugstack, ...) bill to the UADD file that called them, as the
-- client's C work for that call would.
local H = HARNESS
local W = H.Widget
local LB = {}
H.loadbench = LB

local getinfo, sethook, find, sub = debug.getinfo, debug.sethook, string.find, string.sub
local loadchunk = loadstring or load

-- Our files run in _G here, as in the client (the harness's proxy env for UADD counts its global reads).
H.ourAddons.UADD, H.ourAddons.UADD_Questie = nil, nil

-- ── GameTooltip as the client fills it: 30 lines; the item's own lines set in C (no Lua hook sees them) ──
local N = 30
local rawSet, rawShow, rawHide, rawShowW = W.SetText, W.Show, W.Hide, W.Show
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
tip.SetText = function(self, t) Cleared(self) Add(self, t) end
-- The client's Show runs OnShow only when the tooltip was hidden; a refill of a shown one does not.
tip.Show = function(self) if not self:IsShown() then rawShowW(self) end end
-- The item's own lines, set by the client (SetBagItem): no Lua SetText, no AddLine hook.
tip.SetBagItem = function(self, bag, slot)
    Cleared(self)
    for _, l in ipairs(LB.item(bag * 100 + slot)) do Add(self, l[1], l[2]) end
    return true
end

-- Lines other addons add, from chunks named as their files (U.CalledFrom reads the folder).
local ADD = [[
local tip, lines = ...
for i = 1, #lines do local l = lines[i] if l[2] then tip:AddDoubleLine(l[1], l[2]) else tip:AddLine(l[1]) end end]]
local function Chunk(folder) return loadchunk(ADD, "@AddOns/" .. folder .. "/BenchTip.lua") end
local ADDERS = { { Chunk("Pawn"), 2 }, { Chunk("Auctionator"), 4 }, { Chunk("Mastercraft"), 4 },
    { Chunk("RareScanner"), 2 }, { Chunk("BenchOther"), 6 } }
function LB.item(k)
    return {
        { "Band of the Quixling " .. k }, { "Quixly bound when picked" }, { "Finger" },
        { "+" .. (k % 20) .. " Stamina" }, { "+" .. (k % 13) .. " Wobble" }, { "Durability " .. (k % 40) .. " / 40" },
        { "Requires Level " .. (k % 60) }, { "Equip: Wobbles the wearer by up to " .. k .. "." },
        { "Item Level " .. (k % 70) }, { "Sell Price", (k % 9) .. "g " .. (k % 60) .. "s" },
    }
end
local function Extra(folder, i, k)
    if i % 3 == 0 then return { folder .. " gizmo " .. i .. ":", (k % 50 + i) .. "g" } end
    return { folder .. " wobble note " .. i .. " of the quick bench" }
end
local GAME = loadchunk([[
local tip, B, k = ...
tip:SetOwner(UIParent, "ANCHOR_NONE")
tip:SetBagItem(0, k)
for _, a in ipairs(B.adders) do a[1](tip, a.lines) end
B.edit(tip)
tip:Show()]], "@Interface/FrameXML/BenchBag.lua")

-- Another addon writes over a line of the shown tooltip through the FontString's own SetText.
LB.edit = loadchunk([[
local fs = GameTooltipTextLeft2
fs:SetText((fs:GetText() or "") .. " (quixed)")]], "@AddOns/BenchOther/TipEdit.lua")

-- a) one bag item's tooltip, filled `times` times (a shown bag tooltip refills about 5 times a second).
function LB.tooltip(times)
    local k = 7
    LB.adders = {}
    for j, a in ipairs(ADDERS) do
        local lines, folder = {}, ({ "Pawn", "Auctionator", "Mastercraft", "RareScanner", "BenchOther" })[j]
        for i = 1, a[2] do lines[i] = Extra(folder, i, k) end
        LB.adders[j] = { a[1], lines = lines }
    end
    tip:Hide()
    for _ = 1, times do GAME(tip, LB, k) end
end

-- ── Font strings: a module's hooked window, and another addon's plain one ───────────────────────────
-- The per-object hooks UADD files put on (hooksecurefunc(fs, "SetText", ...)), in the order they came.
LB.hooked = {}
local hsf = hooksecurefunc
function hooksecurefunc(a, b, c)
    if type(a) == "table" and b == "SetText" and type(c) == "function" and rawget(a, "__type") == "FontString" then
        local src = getinfo(2, "S").source or ""      -- who hooked: the caller
        if find(src, "^@AddOns/UADD") then LB.hooked[#LB.hooked + 1] = { a, src } end
    end
    return hsf(a, b, c)
end
local function Cyr(t) return type(t) == "string" and find(t, "[\208-\210]") ~= nil end
-- The first font string a UADD walk hooked that shows our Ukrainian now, and the English the addon set on it.
function LB.moduleText()
    for pass = 1, 2 do          -- a walked one first, then any module's
    for _, h in ipairs(LB.hooked) do
        local fs, src = h[1], h[2]
        if (pass == 2 or find(src, "/Walk.lua", 1, true)) and Cyr(fs:GetText()) then
            for i = 1, #H.textLog do
                local e = H.textLog[i]
                if e[1] == fs and type(e[2]) == "string" and find(e[2], "%a%a%a") and not Cyr(e[2]) then
                    return fs, e[2], src
                end
            end
        end
    end
    end
end
local OTHER = loadchunk([[
local fs, text, n = ...
for _ = 1, n do fs:SetText(text) end]], "@AddOns/BenchOther/Label.lua")
local MODULE_SET = loadchunk([[
local fs, text, n = ...
for _ = 1, n do fs:SetText(text) end]], "@AddOns/BenchAddon/Label.lua")
function LB.otherFs()
    if not LB.other then
        local f = CreateFrame("Frame", "BenchOtherFrame", UIParent)
        LB.other = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        LB.other:SetText("Wobbly gizmo count")
    end
    return LB.other
end
-- b) the same English set n times on the module's text, then on another addon's.
function LB.resetModule(fs, text, n) MODULE_SET(fs, text, n) end
function LB.resetOther(n) OTHER(LB.otherFs(), "Wobbly gizmo count", n) end

-- c) n nameplate-style frames (the game's, by name) and n frames of another addon, each with a text.
local PLATES = loadchunk([[
local n, at = ...
for i = at, at + n - 1 do
    local f = CreateFrame("Button", "NamePlate" .. i, WorldFrame)
    local fs = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    fs:SetText("Quixling Grunt")
end]], "@Interface/FrameXML/BenchPlates.lua")
local ROWS = loadchunk([[
local n, at = ...
for i = at, at + n - 1 do
    local f = CreateFrame("Frame", nil, UIParent)
    local fs = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    fs:SetText("Wobble row " .. i)
end]], "@AddOns/BenchOther/Rows.lua")
LB.plateAt, LB.rowAt = 1, 1
function LB.frames(n)
    PLATES(n, LB.plateAt) LB.plateAt = LB.plateAt + n
    ROWS(n, LB.rowAt) LB.rowAt = LB.rowAt + n
end

-- d) n chat lines: the chat event, then the line the chat frame draws.
local CHAT = loadchunk([[
local H, n = ...
for i = 1, n do
    local msg = (i % 5 == 0) and ("|cffffd000|Hitem:" .. (19000 + i) .. "::::::::60:::::|h[Quixly Band " .. i .. "]|h|r for the wobble")
        or (i % 3 == 0) and ("Wobble scheduled in " .. i .. " min") or ("lf gizmo group, need " .. i .. " more")
    H.fire("CHAT_MSG_CHANNEL", msg, "Quixer-Harness", "", "2. Trade", "Quixer", "", 0, 2, "Trade", 0, i, "Player-1-0000" .. i)
    ChatFrame1:AddMessage("[2. Trade] [Quixer]: " .. msg, 1, 0.75, 0.75)
end]], "@Interface/FrameXML/BenchChat.lua")
function LB.chat(n) CHAT(H, n) end

-- e) idle: n shown texts with our Ukrainian in our font, each watched by the box guard as a module's text is
-- (U.CyrFix, then U.BoxWatch: the core's own calls), then frames pumped. Returns how many the guard watches.
local NOTE = "\208\157\208\190\209\130\208\176\209\130\208\186\208\176 "          -- "Нотатка " (made up)
function LB.liveTexts(n)
    local f = CreateFrame("Frame", "BenchLiveFrame", UIParent)
    local U, kept, w = UADD, {}, 0
    for i = 1, n do
        local fs = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        U.CyrFix(fs, kept)
        fs:SetText(NOTE .. i)
        U.BoxWatch(fs)
        if U.BoxWatched(fs) then w = w + 1 end
    end
    return w
end
function LB.idle(frames, dt) H.pump(frames, function() return false end, dt) end

-- f) the show-original key: pressed, held past its wait, let go.
function LB.hold()
    H.keys.SHIFT = true
    H.fire("MODIFIER_STATE_CHANGED", "LSHIFT", 1)
    H.pump(30, function() return false end, 1 / 60)
    H.keys.SHIFT = false
    H.fire("MODIFIER_STATE_CHANGED", "LSHIFT", 0)
    H.pump(5, function() return false end, 1 / 60)
end
-- One key press while /uadd missed on (the key judge, UADD/KeyJudge.lua, looks before, held and after): the same
-- key held 1.5 s (its held look comes 0.65 s in), then 2.5 s for its release look. Recording off again after.
function LB.keyjudge()
    SlashCmdList.UADD("missed on")
    H.keys.SHIFT = true
    H.fire("MODIFIER_STATE_CHANGED", "LSHIFT", 1)
    H.pump(90, function() return false end, 1 / 60)
    H.keys.SHIFT = false
    H.fire("MODIFIER_STATE_CHANGED", "LSHIFT", 0)
    H.pump(150, function() return false end, 1 / 60)
    SlashCmdList.UADD("missed off")
end
-- Font strings that UADD hooked (by a per-object SetText hook) and that show Ukrainian now.
function LB.ourShown()
    local n, seen = 0, {}
    for _, h in ipairs(LB.hooked) do
        if not seen[h[1]] then seen[h[1]] = true if Cyr(h[1]:GetText()) then n = n + 1 end end
    end
    return n, #LB.hooked
end

-- g) a walk of a module's big window: load_bench_walk.lua.

-- ── The counter ────────────────────────────────────────────────────────────────────────────────────
LB.P = 50
local P, samples, files, entries, mods, ours
local seed, J = 12345, 0
local function Gap()                                     -- the next gap: P - J .. P + J, mean P
    seed = (seed * 16807) % 2147483647
    return P - J + seed % (2 * J + 1)
end
local function Short(src) return sub(src, 9) end        -- "@AddOns/UADD/Lines.lua" -> "UADD/Lines.lua"
local function Hook()
    samples = samples + 1
    local lv, inner, outer, oline, mod = 2, nil, nil, nil, nil
    while true do
        local info = getinfo(lv, "S")
        if not info then break end
        local src = info.source
        if find(src, "^@AddOns/UADD") then
            if not inner then inner = src end
            if not mod and find(src, "^@AddOns/UADD_") then mod = src end
            outer, oline = src, info.linedefined
        end
        lv = lv + 1
    end
    if inner then
        ours = ours + 1
        local f = Short(inner)
        files[f] = (files[f] or 0) + 1
        local e = Short(outer) .. ":" .. oline
        entries[e] = (entries[e] or 0) + 1
        local m = mod and Short(mod):match("^([^/]+)") or "UADD"
        mods[m] = (mods[m] or 0) + 1
    end
    sethook(Hook, "", Gap())      -- again from here: every sample stands for P - 1 steps of the game, on average
end
local function List(t)
    local out = {}
    for k, v in pairs(t) do out[#out + 1] = { k, v } end
    table.sort(out, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[1] < b[1] end)
    local s = {}
    for i, x in ipairs(out) do s[i] = x[1] .. "\t" .. x[2] end
    return table.concat(s, "\n")
end
LB.debugstacks = 0
local ds = debugstack
debugstack = function(...) LB.debugstacks = LB.debugstacks + 1 return ds(...) end

-- Runs fn(...) under the counter. Returns all samples, UADD's samples, and "name\tsamples" lists by file,
-- by hook (the outermost UADD function), by module (the first UADD_ folder up the stack, else UADD), and the
-- debugstack calls made.
function LB.count(fn, ...)
    P = LB.P
    seed, J = 12345, LB.FIXED and 0 or math.floor(P / 2)
    samples, ours, files, entries, mods = 0, 0, {}, {}, {}
    LB.debugstacks = 0
    local set = debug.sethook
    debug.sethook = function() end            -- H.call's watchdog would take ours off
    sethook(Hook, "", Gap())
    local ok, err = pcall(fn, ...)
    sethook()
    debug.sethook = set
    if not ok then error(err, 0) end
    return samples, ours, List(files), List(entries), List(mods), LB.debugstacks
end
