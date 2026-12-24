-- Lua steps 1 to 5 of flow_wub.py on the pinned Wuber in the harness client (helpers for flow_wub2.lua and
-- flow_wub3.lua in HARNESS.wub._). HARNESS.wub.R[name]() runs a step and returns { {name, ok, detail} }.
-- HARNESS.wubMode: "fake" (made-up words for every key), "part" (every other key), "real" (only data/*.lua).
local H = HARNESS
local M, R, X = {}, {}, {}
H.wub, M.R, M._ = M, R, X

local W, ns, U, T
local FULL = H.wubMode == "fake"
X.FULL = FULL

local function Res(out, name, ok, d) out[#out + 1] = { name, ok and true or false, d ~= nil and tostring(d) or "" } end
X.Res = Res
local function Wait(n) H.pump(n or 30) end
X.Wait = Wait
local function Try(what, fn, ...)
    local ok, e = pcall(fn, ...)
    if not ok then X.threw[#X.threw + 1] = what .. ": " .. tostring(e):sub(1, 140) end
    Wait(4)
end
X.threw = {}
X.Try = Try
function X.Slash(t)
    for k, f in pairs(SlashCmdList) do
        if k:find("WUBER") then return Try("/wuber " .. t, f, t) end
    end
end
function X.Hold(on) U.originalShown = on ns.Sync() Wait(60) end
function X.On() ns.Command("on") Wait(60) end
function X.Off() ns.Command("off") Wait(60) end

function M.init()
    W, U = Wuber, UADD
    ns = H.ns.UADD_Wuber
    T = W.Theme
    X.W, X.ns, X.U, X.T = W, ns, U, T
    local zone = U.UALL.Zone
    U.UALL.Zone = function(en)
        if en == "Stormwind" then return "Штормград" end
        if en == "Ironforge" then return "Залізогарт" end
        return nil
    end
end

local TABS = { "Ride", "Drive", "Map", "Trips", "Rides", "Stats", "Eats", "Stow", "Earn", "Vig", "Clickers" }
local SLASH = { "test", "why", "eats", "vig", "map", "status", "price", "bug", "improve", "advanced", "tips", "updates" }
function X.Sheets()
    local names = {}
    for k in pairs(W.Driver.screens or {}) do names[#names + 1] = k end
    table.sort(names)
    return names
end

-- Every window, tab, driver page and sheet and settings page Wuber can show without a ride.
function M.tour()
    if not W.UI.IsShown or not W.UI.IsShown() then Try("toggle", W.UI.Toggle, true) end
    for _, t in ipairs(TABS) do Try("tab " .. t, W.UI.SelectTab, t) end
    Try("console", W.UI.ShowDrive, "console")
    for _, k in ipairs(X.Sheets()) do pcall(W.Driver.ShowSheet, k) Wait(3) end
    for _, k in ipairs({ "crew", "note", "customers", "demand", "places", "earnings", "messages", "blocked", "reach",
        "wizard" }) do if W.Driver.ShowScreen then pcall(W.Driver.ShowScreen, k) Wait(3) end end
    for _, c in ipairs(SLASH) do X.Slash(c) end
    Try("settings", W.UI.OpenSettings)
    Try("help", W.UI.OpenHelp)
    Try("shelf", W.UI.OpenShelf)
    for _, q in ipairs({ "sound", "invite" }) do
        pcall(function() W.Mod("UI.Settings.Find").paint(q) end)
        Wait(3)
    end
    pcall(T.RefreshText)
    Wait(80)
end

-- ── What is on the screen ─────────────────────────────────────────────────────────────────────

-- Every font string and edit box: Wuber's own list and all there is under UIParent and the popups.
function X.Texts()
    local seen, out = {}, {}
    local function Add(o)
        if type(o) ~= "table" or seen[o] then return end
        seen[o] = true
        local kind = o.GetObjectType and o:GetObjectType()
        if kind == "FontString" or kind == "EditBox" then out[#out + 1] = o end
        if kind == "Button" and o.GetFontString then
            local ok, fs = pcall(o.GetFontString, o)
            if ok then Add(fs) end
        end
        if o.GetRegions then
            local ok, list = pcall(function() return { o:GetRegions() } end)
            if ok then for _, r in ipairs(list) do Add(r) end end
        end
        if o.GetChildren then
            local ok, list = pcall(function() return { o:GetChildren() } end)
            if ok then for _, c in ipairs(list) do Add(c) end end
        end
    end
    for fs in pairs(T.allText) do Add(fs) end
    Add(UIParent)
    return out
end

local KEEP = { Wuber = true, WUBER = true, Eats = true, OpenMap = true, CurseForge = true, Discord = true, UADD = true,
    PvE = true, PvP = true }
local function Strip(t)
    t = t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|A.-|a", ""):gsub("|H.-|h", "")
        :gsub("/%a+", ""):gsub("{%w+}", "")
    return (t:gsub("%a+", function(w) if KEEP[w] then return "" end end))
end
function X.Half(t) return ns.Cyr(t) and Strip(t):find("%a%a%a") ~= nil end

-- Wuber's width probe (UI/Toasts.lua: a text at alpha 0, never seen) is not on the screen.
local function Unseen(fs) return fs.GetAlpha and fs:GetAlpha() == 0 end

local function CyrFont(fs)
    local p = fs.GetFont and fs:GetFont()
    return p and U.IsCyrFont(p) and true or false
end
X.CyrFont = CyrFont

local COPIES = { "titleText", "subText", "valueText", "markLineText" }

-- The count of everything now: cyr, box, half, copies (a row's own copy of its words), tips (lines of hover tips).
function X.Census()
    local c = { cyr = 0, box = {}, half = {}, list = {}, tips = 0, copies = 0, ex = {}, latin = {} }
    for _, fs in ipairs(X.Texts()) do
        local ok, t = pcall(fs.GetText, fs)
        if ok and type(t) == "string" and t ~= "" and not Unseen(fs) then
            c.list[fs] = t
            if ns.Cyr(t) then
                c.cyr = c.cyr + 1
                c.ex[#c.ex + 1] = t:sub(1, 90)
                if not CyrFont(fs) then c.box[#c.box + 1] = t:sub(1, 70) .. " [" .. tostring((fs:GetFont())) .. "]" end
                if X.Half(t) then c.half[#c.half + 1] = t:sub(1, 120) end
            elseif Strip(t):find("%l%l") then
                c.latin[t] = true
            end
        end
    end
    local seen = {}
    local function Walk(f, d)
        if d > 14 or type(f) ~= "table" or seen[f] then return end
        seen[f] = true
        for i = 1, #COPIES do
            local v = rawget(f, COPIES[i])
            -- a button row's valueText is never drawn again (Row:SetValue only compares it; the label turns itself)
            local stale = COPIES[i] == "valueText" and rawget(f, "value") == nil
            if type(v) == "string" and ns.Cyr(v) and not stale then
                c.copies = c.copies + 1
                c.ex[#c.ex + 1] = "copy " .. COPIES[i] .. " " .. v:sub(1, 90)
            end
        end
        local tip = rawget(f, "wuberTip")
        if type(tip) == "table" then
            for _, v in pairs(tip) do
                local all = type(v) == "table" and v or { v }
                for _, line in pairs(all) do
                    if type(line) == "table" then line = line[1] end
                    if type(line) == "string" and ns.Cyr(line) then
                        c.tips = c.tips + 1
                        c.ex[#c.ex + 1] = "tip " .. line:sub(1, 90)
                    end
                end
            end
        end
        if f.GetChildren then
            local ok, list = pcall(function() return { f:GetChildren() } end)
            if ok then for _, ch in ipairs(list) do Walk(ch, d + 1) end end
        end
    end
    Walk(UIParent, 0)
    return c
end

function X.First(list, n) return table.concat(list, " // ", 1, math.min(#list, n or 3)) end
function X.English(out, what)
    local c = X.Census()
    Res(out, what .. ": no Ukrainian on screen, in a row's copy or in a tip", c.cyr == 0 and c.copies == 0 and c.tips == 0,
        "cyr " .. c.cyr .. " copies " .. c.copies .. " tips " .. c.tips .. ": " .. X.First(c.ex))
    return c
end
function X.Ours(out, what)
    local c = X.Census()
    if FULL then
        Res(out, what .. ": ours is on the screen", c.cyr > 300, "cyr " .. c.cyr)
        Res(out, what .. ": no half line", #c.half == 0, #c.half .. ": " .. X.First(c.half))
    end
    Res(out, what .. ": every Ukrainian text in a Cyrillic font", #c.box == 0, #c.box .. ": " .. X.First(c.box))
    return c
end
-- Texts of two snapshots that differ (the same font strings).
function X.Diff(a, b)
    local d = {}
    for fs, t in pairs(a.list) do
        local now = fs:GetText()
        -- with only some rows translated, a label Wuber had left English may get its word at a redraw: not a change
        if now ~= t and not (not FULL and now and not ns.Cyr(t) and ns.Cyr(now)) then
            d[#d + 1] = tostring(t):sub(1, 60) .. " => " .. tostring(now):sub(1, 60)
        end
    end
    return d
end

-- ── Steps ─────────────────────────────────────────────────────────────────────────────────────

local ours
R.start = function()
    local out = {}
    M.tour()
    Res(out, "every window, tab, sheet and page opens with no error", #X.threw == 0, X.First(X.threw))
    ours = X.Ours(out, "start")
    Res(out, "start: Wuber's Cyrillic font switch is used", T.poppins == false, tostring(T.poppins))
    return out
end

R.hold = function()
    local out = {}
    ours = X.Census()
    X.Hold(true)
    X.English(out, "hold key")
    local big = WuberDriveButton
    local tip = big and big.wuberTip
    Res(out, "hold key: the big button's tip is English", not tip or not ns.Cyr(tostring(tip.title) .. tostring(tip.text)),
        tip and tostring(tip.title))
    X.Hold(false)
    local d = X.Diff(ours, nil)
    Res(out, "release: the same texts again", #d == 0, #d .. ": " .. X.First(d))
    X.Ours(out, "release")
    return out
end

R.off = function()
    local out = {}
    ours = X.Census()
    X.Off()
    X.English(out, "off")
    Res(out, "off: Wuber's own font back", T.poppins ~= false, tostring(T.poppins))
    Res(out, "off: no wrapped field stays", ns.FieldCount() == 0, ns.FieldCount())
    M.tour()
    X.English(out, "off, every page opened again")
    Res(out, "off, pages opened again: still Wuber's font", T.poppins ~= false, tostring(T.poppins))
    X.On()
    M.tour()
    X.Ours(out, "on again")
    return out
end

R.cycle = function()
    local out = {}
    for _ = 1, 30 do ns.Command("off") ns.Command("on") end
    Wait(80)
    X.Ours(out, "after 30 off and on")
    X.Off()
    X.English(out, "off after 30 cycles")
    X.On()
    return out
end

R.combat = function()
    local out, fighting = {}, false
    local lock = InCombatLockdown
    InCombatLockdown = function() return fighting end
    fighting = true
    ns.Command("off") Wait(60)
    Res(out, "off in a fight: the words at once", W.L["Close"] == "Close", W.L["Close"])
    local c = X.Census()
    Res(out, "off in a fight: nothing drawn is a box", #c.box == 0, X.First(c.box))
    fighting = false
    H.fire("PLAYER_REGEN_ENABLED") Wait(80)
    X.English(out, "off, after the fight")
    Res(out, "off, after the fight: the font back", T.poppins ~= false, tostring(T.poppins))
    fighting = true
    ns.Command("on") Wait(20)
    c = X.Census()
    Res(out, "on in a fight: nothing drawn is a box", #c.box == 0, X.First(c.box))
    fighting = false
    H.fire("PLAYER_REGEN_ENABLED") Wait(80)
    InCombatLockdown = lock
    Res(out, "on in a fight: ours after it", ns.Shown(), tostring(ns.Shown()))
    X.Ours(out, "on, after the fight")
    return out
end

-- Its own game: the first opening of every page happens while the key is held (lesson 71).
function M.latin() M.tour() return X.Census().latin end
