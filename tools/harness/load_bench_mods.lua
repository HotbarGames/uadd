-- Lua side of tools/harness/load_bench_mods.py (run after load_bench.lua, before the game starts): what five
-- modules (ForeverXP Bar, Mastercraft, LayerSwap, OpenMap; the Dungeon Journal when its addon is installed) cost
-- in a minute of normal play with their addons' windows closed, and per refresh with a window open.
-- The client's C work is counted per module too (the steps do not see it): fonts put on texts (SetFont,
-- SetFontObject), fonts read (GetFont), texts set (SetText), texts read (GetText), timers made (C_Timer), walks
-- of regions or children (GetRegions, GetChildren) and of all frames (EnumerateFrames). A call is billed to the
-- first UADD_ folder up the stack (a stand-in's own calls are not ours). All English here is made up.
local H = HARNESS
local LB = H.loadbench
local W = H.Widget
local getinfo, match = debug.getinfo, string.match
local loadchunk = loadstring or load

local KINDS = { "font", "getfont", "text", "gettext", "timer", "walk", "enum", "loaded" }
local C = {}          -- module -> kind -> calls
LB.modCalls = C
local on = false

local function Mod()
    for lv = 3, 60 do
        local i = getinfo(lv, "S")
        if not i then return nil end
        local m = match(i.source, "^@AddOns/(UADD_[^/]+)/")
        if m then return m end
    end
end
-- The bench's own stack walk is not counted as steps: the step hook is off while it runs.
local gethook, sethook = debug.gethook, debug.sethook
local function Bill(kind)
    if not on then return end
    local hook, mask, every = gethook()
    if hook then sethook() end
    local m = Mod()
    if hook then sethook(hook, mask, every) end
    if not m then return end
    local t = C[m]
    if not t then t = {} C[m] = t end
    t[kind] = (t[kind] or 0) + 1
end
local function Wrap(tbl, name, kind)
    local fn = tbl[name]
    if type(fn) ~= "function" then return end
    tbl[name] = function(...) Bill(kind) return fn(...) end
end
Wrap(W, "SetFont", "font")
Wrap(W, "SetFontObject", "font")
Wrap(W, "GetFont", "getfont")
Wrap(W, "SetText", "text")
Wrap(W, "SetFormattedText", "text")
Wrap(W, "GetText", "gettext")
Wrap(W, "GetRegions", "walk")
Wrap(W, "GetChildren", "walk")
for _, m in ipairs({ "After", "NewTicker", "NewTimer" }) do Wrap(C_Timer, m, "timer") end
Wrap(_G, "EnumerateFrames", "enum")
-- Is an addon loaded (a name source's test on each route call): one C call in the client, a Lua search here.
Wrap(C_AddOns, "IsAddOnLoaded", "loaded")
Wrap(C_AddOns, "IsAddOnLoadOnDemand", "loaded")
Wrap(_G, "IsAddOnLoaded", "loaded")

-- ── Name sources (stand-ins), set before the game starts: "none" (the bench's own game), "uallf", "cua", "both" ───
-- A stand-in hooks the SetText of the texts its addon hooks in the game, loaded under that addon's chunk name (as
-- the client names it: uall_cua.lua takes an answer only from ClassicUA's folder), and writes a made-up Ukrainian
-- for the routes' test names (uall.lua's canaries, read once UADD has loaded) and for LB.SRC_NAMES. Each addon is
-- marked loaded before the first file runs, as an OptionalDep is.
LB.SRC_NAMES = { ["Wobbly Gizmo Vale"] = "Хиткий Ґизмо-дол" }     -- made up; LB.modName asks it
local STAND = [[
local names = ...
local map
local function Map()
    if map then return map end
    local U = UADD and UADD.UALL
    if not (U and U.probe) then return names end
    map = {}
    for en, ua in pairs(names) do map[en] = ua end
    for _, spec in pairs(U.probe.KINDS) do
        for _, en in ipairs(spec.canary) do map[en] = "Тест" end
    end
    return map
end
local busy = false
return function(self, text)
    if busy or type(text) ~= "string" then return end
    local ua = Map()[text]
    if ua then busy = true self:SetText(ua) busy = false end
end]]
local function Strings(list)
    local out = {}
    for _, get in ipairs(list) do
        local ok, fs = pcall(get)
        if ok and type(fs) == "table" and fs.SetText then out[#out + 1] = fs end
    end
    return out
end
-- Each source is listed (installed); one not in the setup is switched off in the AddOns list (never loads). Listed,
-- the harness finds it by its exact name: a missing one costs a search of every addon, which the client does in C.
local function Listed(addon, loaded)
    H.addons[addon] = { meta = { Title = addon, Version = "0" }, metaLower = { title = addon, version = "0" },
                        loaded = loaded }
end
local function Source(addon, strings)
    local hook = loadchunk(STAND, "@AddOns/" .. addon .. "/BenchStandIn.lua")(LB.SRC_NAMES)
    for _, fs in ipairs(strings) do hooksecurefunc(fs, "SetText", hook) end
    Listed(addon, true)
end
function LB.modSources(which)
    Listed("UALLF", false)
    Listed("ClassicUA", false)
    if which == "uallf" or which == "both" then
        UALLFSettingsDB = {}
        local list = { function() return ZoneTextString end, function() return SubZoneTextString end,
            function() return PVPInfoTextString end, function() return QuestFrame:GetTitleText() end,
            function() return GossipFrame:GetTitleText() end }
        for i = 1, NUM_GROUP_LOOT_FRAMES do list[#list + 1] = function() return _G["GroupLootFrame" .. i].Name end end
        for i = 1, NUM_CONTAINER_FRAMES do
            list[#list + 1] = function() return _G["ContainerFrame" .. i]:GetTitleText() end
        end
        for _, n in ipairs({ "PetCastingBarFrame", "FocusFrameSpellBar", "TargetFrameSpellBar",
            "OverlayPlayerCastingBarFrame", "PlayerCastingBarFrame" }) do
            list[#list + 1] = function() return _G[n].Text end
        end
        Source("UALLF", Strings(list))
    end
    if which == "cua" or which == "both" then
        ClassicUA_Options = {}
        Source("ClassicUA", Strings({ function() return MinimapZoneText end, function() return ZoneTextString end,
            function() return SubZoneTextString end }))
    end
end

-- One-time jobs end before a path is counted (docs/LESSONS12.md lesson 87): a module's name collection through
-- UADD/Collector.lua (Attune's Names: once per saved signature in the game, at login here, since the bench saves
-- nothing) runs only with a name source on, and would be billed to the first path counted. Attune starts 3 s after
-- login, so 5 s of frames go first. Returns the seconds waited and whether every job ended.
function LB.modSettle(most)
    for _ = 1, 300 do H.step(1 / 60) end
    local function Busy()
        for _, ns in pairs(H.ns or {}) do
            local N = type(ns) == "table" and rawget(ns, "Names")
            if type(N) == "table" and type(N.Progress) == "function" and N.Progress() ~= nil then return true end
        end
        return false
    end
    local frames = 0
    while Busy() and frames < (most or 300) * 60 do H.step(1 / 60) frames = frames + 1 end
    return 5 + frames / 60, not Busy()
end

-- The routes still answer: the made-up zone's Ukrainian (or nil) and whether it was a "wait".
function LB.modName()
    local ua, wait = UADD.UALL.Zone("Wobbly Gizmo Vale")
    return ua or false, wait or false
end

-- Runs fn(...) with the C calls counted. Returns "module\tkind\tcalls" lines.
function LB.modCount(fn, ...)
    for k in pairs(C) do C[k] = nil end
    on = true
    local ok, err = pcall(fn, ...)
    on = false
    if not ok then error(err, 0) end
    local out = {}
    for m, t in pairs(C) do
        for _, k in ipairs(KINDS) do if t[k] then out[#out + 1] = m .. "\t" .. k .. "\t" .. t[k] end end
    end
    return table.concat(out, "\n")
end

-- ── The windows: closed for the minute of play, open for a refresh ──────────────────────────────────
-- The module's addon frames that are windows (shown on a click); the always-shown bar or button stays.
LB.WINDOWS = {
    UADD_ForeverXPBar = { "ForeverXPBarOptionsFrame", "ForeverXPBarSettingsFrame", "ForeverXPBarRecordFrame",
        "ForeverXPBarRace", "ForeverXPBarRaceAll", "ForeverXPBarSummary", "ForeverXPBarCard", "ForeverXPBarBanner" },
    UADD_LayerSwap = { "LayerSwapMenu", "LayerSwapSettingsMenu" },
    UADD_Mastercraft = { "MastercraftFrame", "MastercraftGoals", "MastercraftOrderToast" },
    UADD_OpenMap = { "WorldMapFrame", "OpenMapMenu", "OpenMapNews" },
    UADD_DungeonJournal = { "ForeverDungeonJournalFrame" },
}
function LB.closeAll()
    for _, names in pairs(LB.WINDOWS) do
        for _, n in ipairs(names) do
            local f = rawget(_G, n)
            if type(f) == "table" and f.Hide then pcall(f.Hide, f) end
        end
    end
    GameTooltip:Hide()
    H.pump(3, function() return false end, 1 / 60)
end

-- 10 s of frames, every window closed (x6 in Python).
function LB.modIdle() for _ = 1, 600 do H.step(1 / 60) end end

-- 120 other tooltips (a unit, a spell, a button), each shown for 10 frames, then hidden: no module's owner.
local OTHER = loadchunk([[
local tip, owner, i = ...
tip:SetOwner(owner, "ANCHOR_RIGHT")
tip:SetText("Quixler the Wobbly " .. (i % 7))
tip:AddLine("Level " .. (i % 60) .. " Gizmo")
tip:AddDoubleLine("Wobble target:", "Quixler " .. (i % 5))
tip:AddDoubleLine("Gizmo score", tostring(i % 90))
tip:Show()]], "@AddOns/BenchOther/BenchModsUnit.lua")
local owner
function LB.modSetup()
    local f = UIParent
    for i = 1, 6 do f = CreateFrame(i == 6 and "Button" or "Frame", nil, f) end
    owner = f
    LB.closeAll()
    return true
end
function LB.modTips()
    for i = 1, 120 do
        OTHER(GameTooltip, owner, i)
        for _ = 1, 10 do H.step(1 / 60) end
        GameTooltip:Hide()
    end
end

-- A bag item's tooltip refilled 60 times (12 s of hovering), then hidden.
function LB.modItem()
    for _ = 1, 12 do LB.tooltip(5) for _ = 1, 60 do H.step(1 / 60) end end
    GameTooltip:Hide()
end

-- One module's windows open, then 10 s of frames (its screen tickers and hooks with nothing new to do).
function LB.modOpen(mod)
    local n = 0
    for _, name in ipairs(LB.WINDOWS[mod] or {}) do
        local f = rawget(_G, name)
        if type(f) == "table" and f.Show then pcall(f.Show, f) n = n + 1 end
    end
    for _ = 1, 30 do H.step(1 / 60) end
    return n
end
function LB.modOpenIdle() for _ = 1, 600 do H.step(1 / 60) end end
