-- Step 13 of flow_lim.py: the row titles of the zone list are game names alone; they go through U.NameText (stubbed here by
-- M.names, flow_lim.lua) in a Cyrillic font; an unknown name stays English; hold key and off give the English and the
-- addon's own font back exactly; the filter box and the saved data stay English. Loaded after flow_lim2.lua.
local H = HARNESS
local M, R = H.lim, H.lim.R
local h = M.h
local Res, CyrFont, HasCyr = h.Res, h.CyrFont, h.HasCyr
local KNOWN, UKNAME, UNKNOWN = "Quixton Vale", "Квікстон", "Quix Harbour"      -- LimApi.mapNames: made-up zones

local function Titles()
    local rows = LiminalPassageFrame.zoneList.rows
    local out = {}
    for _, row in pairs(rows) do if row.title and row.title:GetText() then out[#out + 1] = row.title end end
    return out
end
local function Find(text)
    for _, fs in ipairs(Titles()) do if fs:GetText() == text then return fs end end
end
local function Redraw()
    M.names = { [KNOWN] = UKNAME }
    H.ns.UADD_LiminalPassage.Words.Forget()
    H.ns.UADD_LiminalPassage.Screen.W.Forget()
    H.ns.UADD_LiminalPassage.Screen.Sync()
    LiminalPassageFrame:Hide() LiminalPassageFrame:Show()
    M.wait(0.5)
end
local function Scan(t, found)                       -- a saved value with Cyrillic in it
    for _, v in pairs(t) do
        if type(v) == "string" and HasCyr(v) then found[#found + 1] = v
        elseif type(v) == "table" then Scan(v, found) end
    end
    return found
end

local function Titles13()
    local out = {}
    local en = Find(KNOWN)
    local font = en and en:GetFont()
    Redraw()
    local fs = Find(UKNAME)
    Res(out, "row title: a name the source knows shows the source's word", fs ~= nil, KNOWN)
    Res(out, "row title: in a Cyrillic font", fs ~= nil and CyrFont(fs), "")
    Res(out, "row title: a name no source knows stays English", Find(UNKNOWN) ~= nil, UNKNOWN)
    local box = LiminalPassageFrame.zoneFilter
    Res(out, "the filter box text stays as typed (English)", not HasCyr(box:GetText()), box:GetText())
    local bad = Scan(LiminalPassageDB, {})
    Res(out, "the addon's saved data stays English", #bad == 0, bad[1])
    M.key(true)
    local held = Find(KNOWN) ~= nil and Find(UKNAME) == nil
    M.key(false)
    Res(out, "row title: the hold key gives the English, release ours again", held and Find(UKNAME) ~= nil, "")
    SlashCmdList.UADD("lim off")
    M.wait(0.4)
    LiminalPassageFrame:Hide() LiminalPassageFrame:Show()
    M.wait(0.5)
    local back = Find(KNOWN)
    Res(out, "off: the exact English back", back ~= nil and Find(UKNAME) == nil, "")
    Res(out, "off: the addon's own font back", back ~= nil and font ~= nil and back:GetFont() == font, tostring(back and back:GetFont()))
    SlashCmdList.UADD("lim on")
    M.wait(0.6)
    LiminalPassageFrame:Hide() LiminalPassageFrame:Show()
    M.wait(0.5)
    Res(out, "on: the row title is ours again", Find(UKNAME) ~= nil, "")
    M.names = {}
    return out
end
-- A name route that says "not now" first (a source still loading), then the name: the faction chip (redrawn each
-- second) is English meanwhile, ours on a later redraw (never kept English for good, lesson 34).
local function Waits(out)
    local Words, Screen = H.ns.UADD_LiminalPassage.Words, H.ns.UADD_LiminalPassage.Screen
    local stub, answer = UADD.NameText, false
    LimApi.faction = "Horde"
    M.wait(1.3)
    UADD.NameText = function(en)
        if en == "Alliance" then if answer then return "Альянс" end return nil, true end
        return nil
    end
    Words.Forget() Screen.W.Forget()
    LimApi.faction = "Alliance"
    M.wait(1.3)
    local first = LiminalPassageFrame.factionLabel:GetText() or ""
    answer = true
    M.wait(1.3)
    local now = LiminalPassageFrame.factionLabel:GetText() or ""
    UADD.NameText = stub
    Res(out, "name route not now: the chip stays whole English meanwhile", first:find("^Alliance") ~= nil, first)
    Res(out, "name route answers later: the chip is ours on the next redraw", HasCyr(now) and not h.Half(now), now)
end

-- A lone zone name on the route chip (a label, not a row) and a zone row's tooltip title: the routes, as the row.
local function Bare(out)
    M.names = { [KNOWN] = UKNAME }
    H.ns.UADD_LiminalPassage.Screen.W.Forget()
    local fs = Find(UKNAME) or Find(KNOWN)
    local row = fs and fs:GetParent()
    Res(out, "zone row found to pick", row ~= nil, KNOWN)
    if not row then M.names = {} return end
    h.Click(fs)
    M.wait(1.3)
    local route = LiminalPassageFrame.routeLabel
    Res(out, "route chip: a zone name alone shows the source's word", route:GetText() == UKNAME, route:GetText())
    Res(out, "route chip: in a Cyrillic font", route:GetText() == UKNAME and CyrFont(route), "")
    row:GetScript("OnEnter")(row)
    local tip = h.TipLine(1)
    if row:GetScript("OnLeave") then row:GetScript("OnLeave")(row) end
    Res(out, "zone row tooltip: its title line shows the source's word", tip == UKNAME, tip)
    M.names = {}
end

R[13] = R[12]          -- flow_lim2's 5-errors step (it ends the module) stays last, 13; this step is 12
R[12] = function()
    local out = Titles13()
    Waits(out)
    Bare(out)
    return out
end
