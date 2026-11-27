-- Stand-in for GatherMate2 (tools/harness/flow_gm.py). Every word comes from GatherMate2's own AceLocale
-- tables (its enUS files, run from the installed addon before this file). Its locale keys are its English,
-- so this file names none: the flow puts the keys it should use in GatherMate2StandInKeys before the game
-- starts (read from the installed addon at test time). Like GatherMate2, it copies the words at load into
-- its settings tables, its key binding names and its profession list; the pin menu and the chat lines read
-- the table each time they show.

local K = GatherMate2StandInKeys or { other = {}, prof = {}, pages = {} }
local AL = LibStub("AceLocale-3.0")
local L = AL:GetLocale("GatherMate2")
local NL = AL:GetLocale("GatherMate2Nodes")
local S = {}
GatherMate2StandIn = S

local GM = LibStub("AceAddon-3.0"):NewAddon("GatherMate2")
GatherMate2 = GM
GM.db = LibStub("AceDB-3.0"):New("GatherMate2StandInDB", { profile = { scale = 1 } }, "Default")
local function noop() end

-- Key binding names, copied at load (its Config.lua).
BINDING_NAME_TOGGLE_GATHERMATE2_MINIMAPICONS = L[K.bindMini]
BINDING_NAME_TOGGLE_GATHERMATE2_MAINMAPICONS = L[K.bindMain]

-- Profession names, kept at load to compare with the game's (its Constants.lua SetSkillProfession).
S.skills = {}
for i, k in ipairs(K.prof) do S.skills[i] = L[k] end

-- ── Settings tables, read at load ─────────────────────────────────────────────────────────────

local function Rows(from, to)
    local args, n = {}, #K.other
    for i = from, math.min(to, n) do
        args["o" .. i] = { type = "toggle", order = i, name = L[K.other[i]], desc = L[K.other[i % n + 1]],
            get = noop, set = noop }
    end
    return args
end

local half = math.floor(#K.other / 2)
S.root = { type = "group", name = "GatherMate2", args = Rows(1, half) }

local mini = { type = "group", name = "GatherMate2", args = Rows(half + 1, #K.other) }
-- The settings Delete button: the same locale key as the pin menu's line.
mini.args.del = { type = "execute", order = 900, name = L[K.del], desc = L[K.other[1]], func = noop,
    confirm = true, confirmText = L[K.other[2]] }
-- A list of professions (all ours), a list of node names (game names, one of its words among them) and a
-- list of zones (made-up names and one of its words).
local profs = {}
for i, k in ipairs(K.prof) do profs["p" .. i] = L[k] end
local nodes, n = { x = L[K.other[3]] }, 0
for k, v in pairs(NL) do
    n = n + 1
    if n <= 20 then nodes[k] = v end
end
mini.args.profs = { type = "select", order = 901, name = L[K.other[4]], values = profs, get = noop, set = noop }
mini.args.nodes = { type = "multiselect", order = 902, name = L[K.other[5]], values = nodes, get = noop, set = noop }
mini.args.zones = { type = "select", order = 903, name = L[K.other[6]], get = noop, set = noop,
    values = { a = "Quixwood Vale", b = "Zorp Hollow", c = L[K.other[7]] } }
S.mini = mini

local reg = LibStub("AceConfigRegistry-3.0")
reg:RegisterOptionsTable("GatherMate 2", S.root)
reg:RegisterOptionsTable("GM2/Minimap", mini)

-- Profiles tab: AceDBOptions' table for its db, and one for another addon's db (the shared args).
local dbo = LibStub("AceDBOptions-3.0")
S.profiles = dbo:GetOptionsTable(GM.db)
reg:RegisterOptionsTable("GM2/Profiles", S.profiles)
S.otherDb = LibStub("AceDB-3.0"):New("GatherMate2StandInOtherDB", { profile = {} }, "Default")
S.otherProfiles = dbo:GetOptionsTable(S.otherDb)

-- Its pages in the game's settings list, the way AceConfigDialog:AddToBlizOptions makes them: each an AceGUI
-- group whose title is a label on its page. Opened (S.OpenPage), a page draws a few check boxes from the first
-- rows of its options table and AceConfigDialog:FeedGroup feeds them (UADD hooks that call); when the registry
-- says a table changed, the open pages draw again, as AceConfigDialog redraws an open window. S.labels: every
-- label drawn, in GameFontHighlight (a font without Cyrillic here).
local Acd = LibStub:NewLibrary("AceConfigDialog-3.0", 1)
Acd.BlizOptions, S.cats, S.labels = {}, {}, {}
function Acd:FeedGroup() end

local function Label(parent)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    S.labels[#S.labels + 1] = fs
    return fs
end

for _, p in ipairs(K.pages) do
    local app, label = "GM2/" .. p[1], p[2]
    local frame = CreateFrame("Frame")
    local cat = Settings.RegisterCanvasLayoutCategory(frame, label)
    local group = { type = "BlizOptionsGroup", frame = frame, userdata = { appName = app }, children = {} }
    group.label = Label(frame)
    function group:SetTitle(t)
        self.title = t
        self.label:SetText(t)
    end
    group:SetTitle(label)
    frame.name = cat.ID
    -- Each page has its options app, as GatherMate2 registers one per page (here the others show the root's rows).
    if not reg.tables[app] then reg:RegisterOptionsTable(app, S.root) end
    Acd.BlizOptions[app] = { [app] = group }
    S.cats[app] = { cat = cat, group = group }
end

local function Opts(app) return app == "GM2/Minimap" and mini or app == "GM2/Profiles" and S.profiles or S.root end

local function Box(parent, app)
    local w = { type = "CheckBox", userdata = { appName = app }, frame = CreateFrame("Frame", nil, parent) }
    w.text = Label(w.frame)
    function w:SetLabel(t) self.text:SetText(t) end
    return w
end

local open = {}
local function Draw(app)
    local g, rows = S.cats[app].group, {}
    for k, a in pairs(Opts(app).args or {}) do
        if type(a) == "table" and type(a.name) == "string" then rows[#rows + 1] = { a.order or 100, tostring(k), a.name } end
    end
    table.sort(rows, function(x, y) if x[1] ~= y[1] then return x[1] < y[1] end return x[2] < y[2] end)
    for i = 1, math.min(3, #rows) do
        g.children[i] = g.children[i] or Box(g.frame, app)
        g.children[i]:SetLabel(rows[i][3])
    end
    Acd:FeedGroup(app, Opts(app), g)
end

function S.OpenPage(app)
    if not S.cats[app] then return end
    open[app] = true
    S.cats[app].group.frame:Show()
    Draw(app)
end
reg.RegisterCallback(S, "ConfigTableChange", function()
    for app in pairs(open) do Draw(app) end
end)

-- ── The pin menu (world map, right click), built each time it opens ───────────────────────────

S.pins = {}
local menu = CreateFrame("Frame", "GatherMate2_GenericDropDownMenu")
menu.displayMode = "MENU"
menu.initialize = function(_, level)
    if level ~= 1 then return end
    UIDropDownMenu_AddButton({ isTitle = 1, notCheckable = 1, text = L[K.title] }, level)
    for _, pin in ipairs(S.pins) do
        UIDropDownMenu_AddButton({ notCheckable = 1, func = noop, text = L[K.del] .. " :" .. pin.title }, level)
    end
end

function S.PinMenu(titles)
    S.pins = {}
    for i, t in ipairs(titles) do S.pins[i] = { title = t } end
    ToggleDropDownMenu(1, nil, menu, "cursor", 0, 0)
end

-- ── Chat lines ────────────────────────────────────────────────────────────────────────────────

-- Auto import: a data addon that loads gets a line with its folder name glued after the words.
function S.AutoImport(names)
    for _, k in ipairs(names) do
        local loaded = C_AddOns.LoadAddOn(k)
        if loaded then print(L[K.auto] .. k) end
    end
end

-- A data addon that does not load: the engine's reason token glued after the words.
function S.LoadData(name)
    local loaded, reason = C_AddOns.LoadAddOn(name)
    if not loaded then print(L[K.fail] .. tostring(reason)) end
end
