-- ── Shortest Path Forever's middle dot on a game font family (docs/LESSONS8.md lesson 70) ──────────────────
-- Shortest Path Forever joins a name and its title, items or zone with " · " (its Nearby services panel rows on the
-- World Map). UADD_Questie writes Ukrainian NPC and item names into the Questie database it reads, so such a row
-- holds Cyrillic. Its font objects are game families: they draw a Cyrillic line in their Cyrillic member,
-- FRIZQT___CYR.TTF, which has no "·" (lesson 51): «Асоран▯ Зазубрена Стріла». U.Glue swaps the dot there (its family
-- rule, Glue.lua); this file puts U.Glue.Watch on that addon's texts. A box guard, so:
--   * While that addon is loaded, whatever UADD's modules are (lesson 39); no module key, nothing to turn off.
--   * Only its own frames: under a frame whose name starts with "ShortestPathForever" (the panel and its other
--     windows), found by a walk of at most DEPTH parents, kept per frame (weak). One U.OnNewFontString handler that
--     leaves at once for one seen before; a game frame never reaches it (the fan-out's U.GameMade, lesson 35); never a hook on every text
--     (lesson 12). Texts made before UADD loaded: one walk of those named frames at install (UADD's or its
--     ADDON_LOADED, else PLAYER_LOGIN).
--   * Its town-services map pin tooltip (UI/TownServices.lua EntryLine) puts the same join on a GameTooltip line: a
--     game frame (U.GameMade: the watch above never sees it), filled inside the client (no SetText hook fires). So
--     one post-hook on GameTooltip's AddLine (TipLine below).
--   * U.SafeCall around each handler, pcall around each frame call: an error is reported, never reaches the addon.
local U = UADD
local NAME, PREFIX, DEPTH, MAX_WALK = "ShortestPathForever", "ShortestPathForever", 12, 600
local ROOTS = { "ShortestPathForeverServicesPanel", "ShortestPathForeverJourneyStops", "ShortestPathForeverCompass",
    "ShortestPathForeverNpcArrows", "ShortestPathForeverDestinationPin" }
local S = {}
U.SpfDots = S

local theirs = setmetatable({}, { __mode = "k" })     -- frame -> true / false: under one of its named frames

local function Loaded()
    if C_AddOns and C_AddOns.IsAddOnLoaded then
        local loading, done = C_AddOns.IsAddOnLoaded(NAME)
        return loading and done ~= false
    end
    return IsAddOnLoaded and IsAddOnLoaded(NAME) and true or false
end

local function Forbidden(f) return f.IsForbidden and f:IsForbidden() end

-- Is f, or a parent up to DEPTH, one of its named frames?
local function Under(f)
    local p = f.GetParent and f:GetParent()             -- each new text's frame: its parent's answer is mostly kept
    local known = type(p) == "table" and theirs[p]
    if known ~= nil and theirs[f] == nil and type(f.GetName) == "function" then
        local name = f:GetName()
        if not (type(name) == "string" and name:sub(1, #PREFIX) == PREFIX) and not Forbidden(f) then
            theirs[f] = known
            return known
        end
    end
    local walked = {}
    local yes
    p, yes = f, false
    for _ = 1, DEPTH do
        if type(p) ~= "table" or Forbidden(p) then break end
        local known = theirs[p]
        if known ~= nil then yes = known break end
        walked[#walked + 1] = p
        local name = p.GetName and p:GetName()
        if type(name) == "string" and name:sub(1, #PREFIX) == PREFIX then yes = true break end
        p = p.GetParent and p:GetParent()
    end
    for i = 1, #walked do theirs[walked[i]] = yes end
    return yes
end

local watched = setmetatable({}, { __mode = "k" })   -- text -> true once handed to U.Glue.Watch

local function WatchRegions(f)
    for _, r in ipairs(U.Regions(f)) do
        if not watched[r] and type(r) == "table" and r.GetObjectType and r:GetObjectType() == "FontString" then
            watched[r] = true
            U.Glue.Watch(r)
        end
    end
end

-- U.OnNewFontString: f made a text now; under one of its frames: watch each of its texts (Watch is once per text).
-- The game's busy families never get here: the core's fan-out left for them first (U.GameMade, Widgets.lua RunFont).
local function OnNewText(f)
    if type(f) ~= "table" or theirs[f] == false then return end
    local ok, yes = pcall(Under, f)
    if ok and yes then WatchRegions(f) end
end
S.OnNewText = OnNewText

-- Texts made before UADD loaded: walk its named frames once.
local function WalkRoots()
    local n, seen = 0, {}
    local function Walk(f)
        if type(f) ~= "table" or seen[f] or n >= MAX_WALK or Forbidden(f) then return end
        seen[f], n = true, n + 1
        theirs[f] = true
        WatchRegions(f)
        for _, ch in ipairs(U.Children(f)) do Walk(ch) end
        local child = f.GetScrollChild and f:GetScrollChild()
        if child then Walk(child) end
    end
    for _, name in ipairs(ROOTS) do Walk(rawget(_G, name)) end
    return n
end
S.WalkRoots = WalkRoots

-- GameTooltip's AddLine, after it: every line of the game's tooltip passes here, so the cheapest test first (lesson
-- 12): a line with no middle dot (nearly all) leaves after one plain find; then Cyrillic; then U.Glue.Once swaps that
-- one line only while it is drawn in our file (UADD's font, or the family's Cyrillic member). The test is the text and
-- its font, not who wrote it: on this shared tooltip any such line shows the box. No English back on off or held:
-- the tooltip is cleared and filled again on each show, so the swap ends with the line it was made for.
local find = string.find
local function TipLine(tip, text)
    text = U.Plain(text)
    if not text or not find(text, "[\208\209\210][\128-\191]") then return end
    local name = tip:GetName()
    local fs = type(name) == "string" and rawget(_G, name .. "TextLeft" .. tip:NumLines()) or nil
    if type(fs) == "table" and U.Plain(fs:GetText()) == text then U.Glue.Once(fs) end
end
S.TipLine = TipLine

local function OnAddLine(tip, text)
    if type(text) ~= "string" then return end
    local ok, dot = pcall(find, text, "\194\183", 1, true)      -- a secret text throws: left as it is
    if ok and dot then U.SafeCall(TipLine, tip, text) end
end

local function HookTip()
    local tip = rawget(_G, "GameTooltip")
    if type(tip) == "table" and type(tip.AddLine) == "function" then hooksecurefunc(tip, "AddLine", OnAddLine) end
end

local installed = false
local function Install()
    if installed or not (U.Glue and Loaded()) then return false end
    installed = true
    U.OnNewFontString(OnNewText)
    U.SafeCall(WalkRoots)
    U.SafeCall(HookTip)
    return true
end
S.Install = Install

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function(self, event, name)
    if event == "ADDON_LOADED" and name ~= NAME and name ~= "UADD" then return end
    local ok, done = pcall(Install)
    if not ok then pcall(U.ReportError, tostring(done)) end
    if installed or event == "PLAYER_LOGIN" then pcall(self.UnregisterAllEvents, self) end
end)
