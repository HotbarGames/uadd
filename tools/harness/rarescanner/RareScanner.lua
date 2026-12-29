-- Stand-in for RareScanner (tools/harness/flow_rarescanner.py). Every word comes from RareScanner's own
-- AceLocale table (its enUS file, run from the installed addon before this file); this file names keys
-- only. Like RareScanner, it reads the words at load: its settings table, its page names, its pop-ups
-- (its own LibDialog copy) and the explorer's icon tooltips. Two lines are read each time they show.

local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner")
local S = {}
RareScannerStandIn = S

-- Its own LibDialog copy: just the delegates and Spawn.
local Dlg = LibStub:NewLibrary("LibDialog-1.0RS", 1)
Dlg.delegates, Dlg.active_dialogs = {}, {}
function Dlg:Register(name, d) self.delegates[name] = d end
function Dlg:Spawn(name)
    local d = self.delegates[name]
    local f = CreateFrame("Frame", nil, UIParent)
    f.text = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    f.text:SetText(d.text)
    f.buttons = {}                             -- its buttons' labels: read from the delegate at each spawn
    for i, b in ipairs(d.buttons or {}) do
        f.buttons[i] = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        f.buttons[i]:SetText(b.text or "FOOF")
    end
    f:Show()
    self.active_dialogs[#self.active_dialogs + 1] = f
    return f
end

Dlg:Register("RS_FILTERING", { text = string.format(AL["EXPLORER_FILTERING_DIALOG"], AL["EXPLORER_FILTERS"],
    AL["EXPLORER_FILTER_COLLECTIONS"], AL["EXPLORER_FILTER_MOUNTS"], AL["EXPLORER_FILTER_TOYS"]) })
Dlg:Register("RS_SCAN", { text = AL["EXPLORER_SCAN_NOT_DONE"] })
Dlg:Register("RS_INTRO", { text = AL["EXPLORER_SCAN_NOT_DONE"],     -- a pop-up with two buttons (its Wanted intro)
    buttons = { { text = AL["WANTED_INTRO_SETUP"] }, { text = AL["WANTED_INTRO_LATER"] } } })

-- A settings page: an AceConfig table, read at load.
local function noop() end
S.options = {
    type = "group", name = AL["SOUND"],
    args = {
        show = { type = "toggle", order = 1, name = AL["DISPLAY"], get = noop, set = noop,
            desc = string.format(AL["EXPLORER_FILTERING_DESC"], AL["EXPLORER_FILTERS"], AL["EXPLORER_FILTER_MOUNTS"]) },
        pick = { type = "select", order = 2, name = AL["EXPLORER_FILTERS"], get = noop, set = noop,
            values = { a = AL["EXPLORER_FILTER_TOYS"], b = "Quixwood Vale" } },
    },
}
LibStub("AceConfigRegistry-3.0"):RegisterOptionsTable("RareScanner Sound", S.options)

-- Its page in the game's settings list, the way AceConfigDialog:AddToBlizOptions makes it.
local Acd = LibStub:NewLibrary("AceConfigDialog-3.0", 1)
local frame = CreateFrame("Frame")
local cat = Settings.RegisterCanvasLayoutCategory(frame, AL["SOUND"])
local group = { frame = frame, title = AL["SOUND"] }
function group:SetTitle(t) self.title = t end
frame.name = cat.ID
Acd.BlizOptions = { ["RareScanner Sound"] = { ["RareScanner Sound"] = group } }
S.group, S.category = group, cat

-- A page built by a function (like Custom NPCs): built on first use, kept, built again after an import.
local npcs
LibStub("AceConfigRegistry-3.0"):RegisterOptionsTable("RareScanner Custom NPCs", function()
    if not npcs or S.refresh then
        S.refresh = nil
        npcs = { type = "group", name = AL["DISPLAY"], args = {
            filter = { type = "toggle", order = 1, name = AL["EXPLORER_FILTERS"], get = noop, set = noop } } }
    end
    return npcs
end)

-- The explorer's icon tooltips, set on load.
local ex = CreateFrame("Frame", "RSExplorerFrame", UIParent)
ex.RareInfo = { Mounts = { Texture = { tooltip = AL["EXPLORER_MOUNTS"] } } }
-- Its other labels, set once, when it first opens (each part's Initialize, guarded).
ex.Filters = { RestartScanningButton = ex:CreateFontString(nil, "OVERLAY", "GameFontNormal") }
ex.Control = { ApplyFiltersButton = {} }
ex.ScanRequired = { ScanRequiredText = ex:CreateFontString(nil, "OVERLAY", "GameFontNormal") }

-- Its lists (flow_rarescanner_explorer.py; names made up there). A row: a button with a Name and its entry
-- (GetElementData, set before the row's initializer runs). The NPC row: "[done icon ][level - ]name"; the loot row:
-- the name in its quality's colour; the detail title: the name alone. The search box's hint is the game's SEARCH.
SEARCH = rawget(_G, "SEARCH") or "Search"            -- a game global; the harness has none
ex.RareInfo.Name = ex:CreateFontString(nil, "OVERLAY", "GameFontNormal")
local lists = {}
for key, kind in pairs({ RareNPCList = "npc", RareLoot = "loot" }) do
    lists[kind] = CreateFrame("Frame", nil, ex)
    lists[kind].rows = {}
    ex[key] = lists[kind]
end
local DONE = "|TInterface/RaidFrame/ReadyCheck-Ready:16|t "
function lists.npc:OnElementInitialize(element, data)
    local head = data.dead and DONE or ""
    if data.level then head = head .. data.level .. " - " end
    element.Name:SetText(head .. data.name)
end
function lists.npc:OnElementSelectionChanged(data, selected)
    if selected then ex.RareInfo.Name:SetText(data.name) end
end
function lists.loot:OnElementInitialize(element, data)
    element.Name:SetText("|cffa335ee" .. data.name .. "|r")
end
local plain = { npc = lists.npc.OnElementInitialize, loot = lists.loot.OnElementInitialize }   -- before any hook
lists.loot.SearchBox = CreateFrame("EditBox", nil, lists.loot, "SearchBoxTemplate")
lists.loot.SearchBox:SetAutoFocus(false)
lists.loot.SearchBox.Instructions:SetText(SEARCH)
local inits, picked = {}, nil                         -- taken into closures on the first open (GenerateClosure)
local function RowOf(kind, i)
    local rows = lists[kind].rows
    if not rows[i] then
        local b = CreateFrame("Button", nil, lists[kind])
        b.Name = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        function b:GetElementData() return self.data end
        rows[i] = b
    end
    return rows[i]
end
-- Row i of list kind ("npc", "loot") shows entry data; raw: through the method as it was at load (a hook missed it).
function S.Row(kind, i, data, raw)
    local b = RowOf(kind, i)
    b.data = data
    if raw then plain[kind](lists[kind], b, data) else inits[kind](b, data) end
    return b.Name
end
function S.Select(data) picked(data, true) return ex.RareInfo.Name end
-- Two buttons whose English comes by their own key: Back (the game's word, set at each scan started again) and the one
-- to delete a group (its text set once, on the first open; another key of its has the same Ukrainian).
BACK = rawget(_G, "BACK") or "Back"
ex.ScanRequired.BackButton = CreateFrame("Button", nil, ex, "UIPanelButtonTemplate")
ex.CustomLoot = { GroupInfo = { DeleteGroup = CreateFrame("Button", nil, ex, "UIPanelButtonTemplate") } }
function S.Rescan() ex.ScanRequired.BackButton:SetText(BACK) end
function S.TwoButtons() return ex.ScanRequired.BackButton, ex.CustomLoot.GroupInfo.DeleteGroup end
function S.Hint() return lists.loot.SearchBox.Instructions end
function S.Box() return lists.loot.SearchBox end

local initialized
function S.OpenExplorer()
    if not initialized then
        initialized = true
        for kind, l in pairs(lists) do
            local f = l.OnElementInitialize
            inits[kind] = function(...) return f(l, ...) end
        end
        local sel = lists.npc.OnElementSelectionChanged
        picked = function(...) return sel(lists.npc, ...) end
        ex.Filters.RestartScanningButton:SetText(AL["EXPLORER_RESCANN"])
        ex.CustomLoot.GroupInfo.DeleteGroup:SetText(AL["EXPLORER_CUSTOM_ITEMS_DELETE_GROUP"])
        ex.Control.ApplyFiltersButton.tooltip = string.format(AL["EXPLORER_FILTERING_DESC"], AL["EXPLORER_FILTERS"],
            AL["EXPLORER_FILTER_COLLECTIONS"])
        ex.ScanRequired.ScanRequiredText:SetText(AL["EXPLORER_SCAN_MANUAL"])
    end
    ex:Show()
end
-- On a click it compares the text with the manual-scan line (RSExplorerMixin).
function S.ManualScan() return ex.ScanRequired.ScanRequiredText:GetText() == AL["EXPLORER_SCAN_MANUAL"] end

-- The scanner button and its title.
local button = CreateFrame("Button", "RARESCANNER_BUTTON", UIParent)
button.Title = button:CreateFontString(nil, "OVERLAY", "GameFontNormal")
-- Its navigation arrows (RSRightNavTemplate): a wanted alert is added there just before its messages show.
button.NextButton = CreateFrame("Frame", nil, button)
function button.NextButton:AddWanted() end
button:Hide()
S.button = button

-- Read each time they show: one with a value slot, one with a game name.
function S.Show(key, ...)
    button:Show()
    button.Title:SetText(select("#", ...) > 0 and string.format(AL[key], ...) or AL[key])
    return button.Title:GetText()
end
function S.Line(key, ...) return string.format(AL[key], ...) end
