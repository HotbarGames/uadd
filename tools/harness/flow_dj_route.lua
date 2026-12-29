-- The Dungeon Journal's route (journal 4.0.3) for flow_dj_route.py: its box and note, its questions, the arrow's skip
-- button and the list in its quest tracker, each opened through the journal's own functions. Reached as
-- HARNESS.djroute. Run before the addons load (the core hooks StaticPopup_Show then): only the client's popups are
-- made here; the rest is asked later.
local H = HARNESS
local M = {}
H.djroute = M

-- ── StaticPopup1..4, filled by StaticPopup_Show as the game does ───────────────────────────────
local pops = {}
local function Pops()
    if pops[1] then return pops end
    for i = 1, 4 do
        local d = rawget(_G, "StaticPopup" .. i) or CreateFrame("Frame", "StaticPopup" .. i, UIParent)
        d.text = d:CreateFontString("StaticPopup" .. i .. "Text", "ARTWORK", "GameFontHighlight")
        for b = 1, 3 do
            local btn = CreateFrame("Button", "StaticPopup" .. i .. "Button" .. b, d)
            btn:GetFontString():SetFontObject(GameFontNormal)
            d["button" .. b] = btn
        end
        d:Hide()
        pops[i] = d
    end
    return pops
end
function StaticPopup_Show(which, a1, a2, data)
    local info = StaticPopupDialogs[which]
    if not info then return end
    local d
    for _, p in ipairs(Pops()) do if p.which == which and p:IsShown() or not p:IsShown() then d = p break end end
    d.which, d.data = which, data
    d.text:SetText(tostring(info.text):format(a1 or "", a2 or ""))
    for b = 1, 3 do
        d["button" .. b]:SetText(info["button" .. b] or "")
        d["button" .. b]:SetShown(info["button" .. b] ~= nil)
    end
    d:Show()
    return d
end
function StaticPopup_Hide(which) for _, p in ipairs(Pops()) do if p.which == which then p:Hide() end end end

local function FDJ() return ForeverDungeonJournal_NS end
local function ns() return H.ns.UADD_DungeonJournal end
local function Cyr(fs) return UADD.IsCyrFont((fs:GetFont())) and true or false end

-- ── The questions ──────────────────────────────────────────────────────────────────────────────
local function Up(which)
    for _, p in ipairs(Pops()) do if p:IsShown() and (not which or p.which == which) then return p end end
end
local function CloseAll() for _, p in ipairs(Pops()) do p:Hide() end end
M.closeAll = CloseAll

local ASK = {
    FDJ_ROUTE_WINGS = function(name) FDJ().ToggleRoute(name) end,
    FDJ_ROUTE_LOW = function(name) FDJ().ToggleRoute(name, true) end,
    FDJ_ROUTE_ASK = function(name) FDJ().StartRouteAsking(name) end,
    FDJ_ROUTE_CHOICE = function(name) FDJ().StartRouteAsking(name) end,
}
-- Opens this question the way the journal does: the first dungeon and level that ask it. many: a list of quests.
function M.ask(which, many)
    for _, level in ipairs({ 60, 58, 50, 40, 30, 20, 12 }) do
        UnitLevel = function() return level end
        for _, name in ipairs(FDJ().HomeOrder()) do
            CloseAll()
            pcall(ASK[which], name)
            local p = Up(which)
            if p and (not many or p.text:GetText():find("\n.+\n.+\n.+\n")) then return name, level end
            pcall(FDJ().StopRoute, name)
        end
    end
    CloseAll()
end

-- The shown question: its text and buttons as "text<1>button<1>button", and how many of them have our font.
function M.question(which)
    local p = Up(which)
    if not p then return nil end
    local out, ours = { p.text:GetText() or "" }, Cyr(p.text) and 1 or 0
    for b = 1, 2 do
        local btn = p["button" .. b]
        if btn:IsShown() then
            local fs = btn:GetFontString()
            out[#out + 1] = fs:GetText() or ""
            ours = ours + (Cyr(fs) and 1 or 0)
        end
    end
    return table.concat(out, "\1"), ours
end

-- One quest of the shown list opened again in English, as when no source has its name: the journal's own lines, the
-- first name in English. Gives that English name.
function M.oneEnglish(which)
    local p = Up(which)
    local t = p.text:GetText()
    local uk = t:match("|cffffd100([^|]*)|r")
    local en
    for id, name in pairs(ns().Names.maps.Quest) do if name == uk then en = ns().Whole.QuestEnglish(id) break end end
    local a, b = t:find(uk, 1, true)
    p:Hide()
    StaticPopup_Show(which, t:sub(1, a - 1) .. en .. t:sub(b + 1))
    return en
end

-- ── The box and the note ───────────────────────────────────────────────────────────────────────
local function Box() return rawget(_G, "ForeverDungeonJournalRouteReady") end
local function Note() return rawget(_G, "ForeverDungeonJournalRouteNote") end
function M.box(name)
    IsInInstance = function() return false, "none" end
    FDJ().RouteReadyHide, FDJ().RouteNotReady = function() end, function() end    -- the journal hides it off the route
    pcall(FDJ().RouteReady, name)
    local b = Box()
    return b ~= nil and b:IsShown() and true or false
end
function M.boxNow()
    local b = Box()
    if not (b and b:IsShown()) then return nil end
    return (b.name:GetText() or "") .. "\1" .. (b.title:GetText() or ""), Cyr(b.name) and Cyr(b.title)
end
-- A dungeon whose box has the second line (a teleporter), or none.
function M.twoLines()
    for name, sides in pairs(FDJ().ROUTE_ENTRANCES or {}) do
        for _, e in pairs(type(sides) == "table" and sides or {}) do
            if type(e) == "table" and e.teleporter then return name end
        end
    end
end
local wanted
function M.note(key)
    wanted = key
    if not M.noteAsked then
        M.noteAsked = true
        FDJ().RouteMalletNoteWanted = function() return wanted end     -- its own test needs a map and bags
    end
end
function M.noteNow()
    local n = Note()
    if not (n and n:IsShown()) then return nil end
    return n.text:GetText() or "", Cyr(n.text), n:GetWidth(), n.text:GetStringWidth()
end

-- ── The arrow's skip buttons ────────────────────────────────────────────────────────────────────
local function Arrow() return rawget(_G, "ForeverDungeonJournalArrow") end
function M.arrow()
    UnitPosition = function() return 400, 300, 0, 0 end
    FDJ().ARROW_MANUAL = true
    FDJ().SetWaypointArrow({ mapID = 1453, x = 0.5, y = 0.5, targetName = "Zorp", label = "Zorp" })
    return Arrow() ~= nil and Arrow().shareSkip ~= nil and Arrow().skipNow ~= nil
end
function M.skip(field)
    local b = Arrow()[field or "shareSkip"]
    return b:GetText() or "", Cyr(b:GetFontString()), b:GetWidth(), b:GetTextWidth(), ns().Fonts.Mine(b)
end

-- ── Every text the route shows now ─────────────────────────────────────────────────────────────
local function Texts(f, out, depth)
    if depth > 12 or not (f.IsShown and f:IsShown()) then return out end
    for _, r in ipairs({ f:GetRegions() }) do
        if r.GetText and r:IsShown() and type(r:GetText()) == "string" and r:GetText() ~= "" then out[#out + 1] = r end
    end
    for _, c in ipairs({ f:GetChildren() }) do Texts(c, out, depth + 1) end
    return out
end

-- Starts a route and gives how many texts the tracker shows, the half lines and the boxes among them.
function M.start(name, level)
    UnitLevel = function() return level end
    CloseAll()
    FDJ().StartRoute(name)
    if FDJ().RefreshQuestTracker then FDJ().RefreshQuestTracker() end
end
function M.route()
    local all, half, cyr = 0, {}, 0
    for name, f in pairs(_G) do
        if type(name) == "string" and name:find("^ForeverDungeonJournalQuestTracker%d*$") and type(f) == "table" and f.GetRegions then
            for _, fs in ipairs(Texts(f, {}, 0)) do
                local t = fs:GetText()
                all = all + 1
                if ns().Slots.Half(t) then half[#half + 1] = t end
                if t:find("[\208\209]") then cyr = cyr + 1 end
            end
        end
    end
    return all, cyr, table.concat(half, " | ")
end

-- The boxes seen so far, by the check that knows the journal's font families have a Cyrillic member (boxes.lua; the
-- older H.cyrBoxes does not, and names every line of the tracker).
function M.boxes()
    local out = {}
    for _, h in ipairs(H.boxHits or {}) do out[#out + 1] = h.name .. ": " .. tostring(h.sample) end
    return #out, table.concat(out, " | ")
end
