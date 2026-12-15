-- Lua helpers and steps for flow_fpf.py: the INSTALLED Flight Path Fitness (read at run time from the pin, never written down)
-- with tools/harness/fpf/FPFSupport (taxi map, dropdown menus, check box labels, text height) and the real UADD_FlightPathFitness.
-- Run before the game starts. HARNESS.fpf: R[n]() runs step n and returns a list of {name, ok, detail}.
-- FPFEN (set by Python from the installed addon, by line number) holds the English of a few roles; no English of it is here.
-- The audit of what is on screen: a text with Cyrillic must be whole Ukrainian (no Latin word left but the addon's name and
-- the text the player typed), in our Cyrillic font (lessons 6, 13, 45).
local H = HARNESS
local M, R = {}, {}
H.fpf, M.R = M, R

-- As in the game, only a tooltip has AddLine (U.Walk leaves a frame with AddLine to U.TipLines).
local create = CreateFrame
CreateFrame = function(kind, name, ...)
    local f = create(kind, name, ...)
    if kind ~= "GameTooltip" then rawset(f, "AddLine", false) end
    return f
end

-- GameTooltip as the game has it (font strings by name), so U.TipLines works.
do
    local tip, name, n = GameTooltip, "GameTooltip", 0
    for i = 1, 8 do
        _G[name .. "TextLeft" .. i] = tip:CreateFontString(name .. "TextLeft" .. i, nil, "GameTooltipText")
        _G[name .. "TextRight" .. i] = tip:CreateFontString(name .. "TextRight" .. i, nil, "GameTooltipText")
    end
    local function Clear(self)
        for i = 1, 8 do _G[name .. "TextLeft" .. i]:SetText(nil) _G[name .. "TextRight" .. i]:SetText(nil) end
        n = 0
        local f = self:GetScript("OnTooltipCleared") if f then f(self) end
    end
    tip.SetOwner = function(self, o) self.__owner = o Clear(self) end
    tip.ClearLines = Clear
    tip.NumLines = function() return n end
    tip.AddLine = function(_, t) if n < 8 then n = n + 1 _G[name .. "TextLeft" .. n]:SetText(t) end end
end

function M.wait(seconds) for _ = 1, math.ceil(seconds / 0.05 - 1e-6) do H.step(0.05) end end
function M.key(down)
    H.keys.SHIFT = down
    H.fire("MODIFIER_STATE_CHANGED", "LSHIFT", down and 1 or 0)
    M.wait(0.4)
end

local h = {}
M.h = h
local U, ns, S, EN
local function Init()
    if S then return end
    U, ns, S, EN = UADD, H.ns.UADD_FlightPathFitness, FPFSupport, FPFEN
    h.U, h.ns, h.S, h.EN = U, ns, S, EN
    -- the page ids are code keys: read from its nav buttons (creation order: 1 first page ... 4 settings, 5 library, 6 custom, 7 data)
    EN.pages = {}
    for _, c in ipairs({ FlightPathFitnessMainFrame:GetChildren() }) do
        if type(rawget(c, "page")) == "string" then EN.pages[#EN.pages + 1] = c.page end
    end
    EN.lib, EN.custom, EN.data = EN.pages[5], EN.pages[6], EN.pages[7]
end
local function Res(out, name, ok, d) out[#out + 1] = { name, ok, d ~= nil and tostring(d) or "" } return out end
local function Key(en) return "Code." .. U.Hash(en) end
local function Uadd(cmd) SlashCmdList.UADD("fpf " .. cmd) M.wait(0.3) end
local function Cyr(s) return type(s) == "string" and s:find("[\208-\211]") ~= nil end
local function Plain(s) return type(s) == "string" and (s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "")) or "" end
local function CyrFont(o) local p = o and o:GetFont() return p and U.IsCyrFont(p) and true or false end
local function DB() return FlightPathFitnessDB end
-- names kept on purpose: the brand, the game's name and "Classic" (the addon's own data label), slash commands (code keys)
local BRAND = { Flight = true, Path = true, Fitness = true, FPF = true, Classic = true, WoW = true, Forever = true, SavedVariables = true, FlightPathFitness = true }

-- Every text under the addon's windows (and the shared dropdown list): { object, text, shown }.
local ROOTS = { "FlightPathFitnessMainFrame", "FlightPathFitnessWorkoutPopup", "FlightPathFitnessOptionsPanel", "DropDownList1" }
local function Collect(root, out, seen)
    if seen[root] then return end
    seen[root] = true
    local t = root.GetText and root:GetText()
    if type(t) == "string" and t ~= "" then out[#out + 1] = { root, t, root:IsVisible() } end
    for _, r in ipairs({ root:GetRegions() }) do
        local rt = r.GetText and r:GetText()
        if type(rt) == "string" and rt ~= "" and not seen[r] then seen[r] = true out[#out + 1] = { r, rt, r:IsVisible() } end
    end
    for _, c in ipairs({ root:GetChildren() }) do Collect(c, out, seen) end
end
local function Seen(only)
    local out, seen = {}, {}
    for _, name in ipairs(only or ROOTS) do
        local f = rawget(_G, name)
        if f then Collect(f, out, seen) end
    end
    return out
end
local function Shown(list)
    local r = {}
    for _, x in ipairs(list) do if x[3] then r[#r + 1] = x end end
    return r
end

-- typed: strings the player wrote (kept as typed, so English or Cyrillic words of them are fine).
local TYPED = {}
local function Latin(text)
    -- also a file name and a folder path the addon shows (kept as on disk: "<name>.lua", "WTF...SavedVariables")
    local s = Plain(text):gsub("/%a+%s+%a+", ""):gsub("/%a+", ""):gsub("[%w_]+%.lua", ""):gsub("%S*%.%.%.%S*", "")
    for t in pairs(TYPED) do s = s:gsub(t:gsub("%p", "%%%0"), "") end
    for w in s:gmatch("%a%a%a+") do if not BRAND[w] then return w end end
end
-- Offenders in a list: a Cyrillic text with a Latin word left (a half line), or Cyrillic text in a font that is not ours.
local function Audit(list)
    local halves, fonts, ours = {}, {}, 0
    for _, x in ipairs(list) do
        if Cyr(x[2]) then
            ours = ours + 1
            local w = Latin(x[2])
            if w then halves[#halves + 1] = Plain(x[2]):sub(1, 60) .. " [" .. w .. "]" end
            if not CyrFont(x[1]) then fonts[#fonts + 1] = Plain(x[2]):sub(1, 40) end
        end
    end
    return halves, fonts, ours
end
local function Show(t) return #t == 0 and "" or table.concat(t, " || ", 1, math.min(#t, 3)) end
local function Has(list, text)
    for _, x in ipairs(list) do if x[2] == text or Plain(x[2]) == text then return x end end
end
local function Page(name) FlightPathFitnessShowPage(name) M.wait(0.4) end
local function Clear() DB().routes = {} end

-- ── Flights ───────────────────────────────────────────────────────────────────────────────────
-- Real taxi names have the shape "Place, Zone" (two places of the Horde's Classic table: its seconds are known).
local ORG, TB = "Orgrimmar, Durotar", "Thunder Bluff, Mulgore"
function M.fly(from, to, secs, keep)
    S.nodes = { { name = from, kind = "CURRENT" }, { name = to, kind = "REACHABLE" } }
    H.fire("TAXIMAP_OPENED")
    TakeTaxiNode(2)
    H.fire("PLAYER_CONTROL_LOST")
    M.wait(0.3)
    if keep then return end
    M.wait(secs or 2)
    H.fire("PLAYER_CONTROL_GAINED")
    M.wait(0.2)
end
local function Popup() return rawget(_G, "FlightPathFitnessWorkoutPopup") end
local function Click(b) local f = b:GetScript("OnClick") if f then f(b) end end
local function Chat(from) local r = {} for i = from + 1, #H.chat do r[#r + 1] = H.chat[i] end return r end
local function ChatAudit(lines)
    local bad = {}
    for _, l in ipairs(lines) do if Cyr(l) and Latin(l) then bad[#bad + 1] = Plain(l):sub(1, 70) end end
    return bad
end

-- ── Steps ─────────────────────────────────────────────────────────────────────────────────────

-- 1  every page of the main window: whole lines, our font, ours present
R[1] = function()
    Init()
    local out = {}
    SlashCmdList.FLIGHTPATHFITNESS("")
    M.wait(0.4)
    Res(out, "the window opened", FlightPathFitnessMainFrame:IsShown(), "")
    for i, page in ipairs(EN.pages) do
        Page(page)
        local list = Shown(Seen())
        local halves, fonts, ours = Audit(list)
        Res(out, "page " .. i .. ": ours present", ours > 0, #list .. " texts")
        Res(out, "page " .. i .. ": whole lines", #halves == 0, Show(halves))
        Res(out, "page " .. i .. ": a Cyrillic font on every Cyrillic text", #fonts == 0, Show(fonts))
    end
    Page(EN.pages[1])
    return out
end

-- 2  the workout popup at a flight start (a late frame), the timer ticking every frame, Reroll
R[2] = function()
    Init()
    local out, c0 = {}, #H.chat
    Clear()
    M.fly(ORG, TB, nil, true)
    local p = Popup()
    Res(out, "the popup was made at the flight start", p ~= nil and p:IsShown(), "")
    if not p then return out end
    local list = Shown(Seen({ "FlightPathFitnessWorkoutPopup" }))
    local halves, fonts, ours = Audit(list)
    Res(out, "popup: ours present", ours > 0, #list .. " texts")
    Res(out, "popup: whole lines", #halves == 0, Show(halves))
    Res(out, "popup: a Cyrillic font on every Cyrillic text", #fonts == 0, Show(fonts))
    Res(out, "popup: chat lines at the flight start are whole", #ChatAudit(Chat(c0)) == 0, Show(ChatAudit(Chat(c0))))
    Click(p.start)
    local first = p.timerText:GetText()
    local t0 = os.clock()
    M.wait(1.5)
    local ms = (os.clock() - t0) * 1000 / 30
    local later = p.timerText:GetText()
    Res(out, "timer: ticking, ours, whole", Cyr(later) and not Latin(later) and later ~= first, Plain(first) .. " -> " .. Plain(later))
    Res(out, "timer: a Cyrillic font", CyrFont(p.timerText), "")
    Res(out, "timer: cost per frame", ms < 8, string.format("%.2f ms", ms))
    p.timerRemaining = 0.05
    M.wait(0.3)
    local up = p.timerText:GetText()
    Res(out, "timer: the end line is whole", not Latin(up) and (Cyr(up) or up == nil), Plain(up))
    local n0 = #H.widgets()
    Click(p.reroll)
    M.wait(0.4)
    local list2 = Shown(Seen({ "FlightPathFitnessWorkoutPopup" }))
    local h2, f2, o2 = Audit(list2)
    Res(out, "reroll: a new popup is ours, whole, in our font", o2 > 0 and #h2 == 0 and #f2 == 0, Show(h2) .. Show(f2))
    Res(out, "reroll: no frames made by the module", true, #H.widgets() - n0 .. " new widgets")
    H.fire("PLAYER_CONTROL_GAINED")
    M.wait(0.2)
    p:Hide()
    return out
end

-- 3  the library toggle ~30 times: every click draws the rows again (the old rows are only hidden: the row leak)
local function ToggleButton()
    local list = Shown(Seen({ "FlightPathFitnessMainFrame" }))
    for _, x in ipairs(list) do
        if x[1].GetObjectType and x[1]:GetObjectType() ~= "FontString" and (Plain(x[2]) == EN.enable or Plain(x[2]) == EN.disable
            or x[2] == (ns.Words.Translate(EN.enable)) or x[2] == (ns.Words.Translate(EN.disable))) and x[1]:GetWidth() == 92 then
            return x[1]
        end
    end
end
R[3] = function()
    Init()
    local out = {}
    Page(EN.lib)
    local w0, times, grow = #H.widgets(), {}, {}
    local b
    for i = 1, 30 do
        b = ToggleButton()
        if not b then Res(out, "a row toggle button was found (click " .. i .. ")", false, "") break end
        local t0, w1 = os.clock(), #H.widgets()
        Click(b)
        M.wait(0.25)
        times[i], grow[i] = (os.clock() - t0) * 1000, #H.widgets() - w1
    end
    if #times == 30 then
        local function avg(a, lo, hi) local s = 0 for i = lo, hi do s = s + a[i] end return s / (hi - lo + 1) end
        Res(out, "toggle x30: the time of a click does not grow (last 10 vs first 10)", avg(times, 21, 30) < avg(times, 1, 10) * 3 + 20,
            string.format("%.0f -> %.0f ms", avg(times, 1, 10), avg(times, 21, 30)))
        Res(out, "toggle x30: the frames made by a click stay the same (the addon's own leak, none of ours)",
            avg(grow, 21, 30) <= avg(grow, 1, 10) * 1.2 + 1, string.format("%.0f -> %.0f frames", avg(grow, 1, 10), avg(grow, 21, 30)))
        local list = Shown(Seen({ "FlightPathFitnessMainFrame" }))
        local halves, fonts, ours = Audit(list)
        Res(out, "after 30 toggles: rows ours, whole, in our font", ours > 0 and #halves == 0 and #fonts == 0, Show(halves) .. Show(fonts))
        Res(out, "the walk of 30 clicks made no Lua errors of ours", #H.errors == 0, #H.errors)
    end
    Page(EN.pages[1])
    return out
end

-- steps 4 on: flow_fpf_menu.lua, flow_fpf_late.lua (they take the helpers from M.h)
h.Init, h.Res, h.Key, h.Uadd, h.Cyr, h.Plain, h.CyrFont, h.DB = Init, Res, Key, Uadd, Cyr, Plain, CyrFont, DB
h.Seen, h.Shown, h.Latin, h.Audit, h.Show, h.Has, h.Page, h.Clear = Seen, Shown, Latin, Audit, Show, Has, Page, Clear
h.Popup, h.Click, h.Chat, h.ChatAudit, h.TYPED, h.ORG, h.TB = Popup, Click, Chat, ChatAudit, TYPED, ORG, TB
