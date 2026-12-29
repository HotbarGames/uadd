-- The walk of RareScanner's own settings window (Settings.lua says when): our font on its texts, our words on those it
-- reads only once.
--   * Whole: when it opens, on another page, its options drawn again, on, a release. Its list of pages then with the
--     groups still closed: a click on a group only shows them, no function of its own tells (lesson 48).
--   * A part, for what runs many times a second (lesson 84): its canvas while the alert is dragged or a slider moves
--     (RefreshPreview), its foot (UpdateStatus), a list or the gallery that filled itself (typing in its search box).
--   * The player's text (lesson 13), known by its place: a list row's name, the preview's texts, what is typed. Fonts only.

local _, ns = ...
local U, F = UADD, ns.Fonts
local W = {}
ns.Window = W

local CYR = "[\208-\210]"
-- Locale keys read only while its files load or a panel is first made: all of a prefix, or one key.
local PREFIXES = { "^DESIGNER_SECTION_", "^DESIGNER_GROUP_", "^DESIGNER_ELEMENT_", "^DESIGNER_GALLERY_", "^DESIGNER_CNPC_",
    "^DESIGNER_SOUND_", "^CHANNEL_", "^FILTER_TYPE_", "^MAP_ANIMATIONS_ON_", "^TOOLTIP_" }
local ONCE = {}
for k in ([[DESIGNER_TITLE DESIGNER_SEARCH_EMPTY DESIGNER_CENTER DESIGNER_GRID DESIGNER_GUIDES DESIGNER_FILTERED_STATE
    DESIGNER_REDO DESIGNER_UNDO DESIGNER_APPLY TEST DESIGNER_REVERT DESIGNER_HELP DESIGNER_WANTED_HINT_TITLE
    DESIGNER_WANTED_HINT DESIGNER_COPY_FROM DESIGNER_CANVAS_HINT DESIGNER_FILTER_EMPTY DESIGNER_LOOT_ITEMS_EMPTY
    DESIGNER_ABOUT_TELEMETRY FILTER_DESC LOOT_INDIVIDUAL_FILTERS LOOT_INDIVIDUAL_FILTERS_DESC DESIGNER_PREVIEW_MINIMAP CUSTOM_NPC_IMPORT_NPC FILTER
    CONTAINER_FILTER EVENT_FILTER ZONES_FILTER PROFILES MAP_SPAWN_SPOTS MAP_WAYPOINTS CUSTOM_NPCS
    STOP_BUTTON_TEXT RESUME_BUTTON_TEXT]]):gmatch("%S+") do ONCE[k] = true end

local loaded, mine = {}, {}                          -- those keys' texts as drawn: English -> ours; ours -> English
local back = {}                                      -- any of our whole texts -> English (a menu row)
local texts = setmetatable({}, { __mode = "k" })     -- FontString -> { English, ours }: put on by us
local buttons = setmetatable({}, { __mode = "k" })   -- buttons whose state fonts are ours
local lists = {}                                     -- its tables and dropdowns that hold our words: Settings.lua ListsBack
W.loaded, W.mine, W.back, W.texts, W.buttons, W.lists = loaded, mine, back, texts, buttons, lists

local rows = setmetatable({}, { __mode = "k" })      -- a row of one of its lists
local filled = setmetatable({}, { __mode = "k" })    -- a list or the gallery: its own filling is hooked
local seen = {}

function W.Win() local w = rawget(_G, "RSSettingsFrame") return type(w) == "table" and w or nil end
function W.Fight() return InCombatLockdown and InCombatLockdown() and true or false end
local function Kind(f) return type(f) == "table" and f.GetObjectType and f:GetObjectType() end
W.Kind = Kind

-- Two answers for one text (its Ukrainian is another text's too): false, never a guess (lesson 23).
local function Add(map, from, to)
    if map[from] == nil then map[from] = to elseif map[from] ~= to then map[from] = false end
end

-- A key's English and ours as the window draws them: a template filled with RareScanner's own words (ns.INNER).
local function Both(key)
    local en, uk, words = ns.English(key), ns.AL[key], ns.INNER[key]
    if not words then return en and ns.Reverse[en] and en, uk end
    if not (en and ns.Templates[key]) then return end
    local e, u = {}, {}
    for i, k in ipairs(words) do e[i], u[i] = ns.English(k) or "", ns.AL[k] or "" end
    return en:format(unpack(e)), uk:format(unpack(u))
end

function W.Known()                                   -- made again when the words changed (Settings.lua F.Sync)
    if next(loaded) then return end
    wipe(back) wipe(mine)
    for en, uk in pairs(ns.Reverse) do Add(back, uk, en) end
    for key in pairs(ns.Locale() and ns.AL or {}) do
        local yes = ONCE[key]
        for i = 1, yes and 0 or #PREFIXES do if key:find(PREFIXES[i]) then yes = true break end end
        local en, uk
        if yes then en, uk = Both(key) end
        if en then
            loaded[en] = ns.Reverse[en] or uk        -- one English, two of ours (two keys): the one Options.lua takes
            Add(mine, uk, en) Add(mine, loaded[en], en)
        end
    end
end

function W.Word(fs)
    local t = U.Plain(fs:GetText())
    local uk = t and loaded[t]
    if uk then
        texts[fs] = { t, uk }
        fs:SetText(uk)
    elseif t and mine[t] and not texts[fs] then
        texts[fs] = { mine[t], t }                   -- its panel was first made with our words in
    end
end
local Word = W.Word

local function Fills(f, method)                      -- it fills itself later: looked at again, only it
    if filled[f] then return end
    filled[f] = true
    hooksecurefunc(f, method, function() if ns.On() then U.SafeCall(W.Look, f) end end)
end

-- f and its shown children. `row`: what the player may have filled: fonts only.
local function Walk(f, row)
    if type(f) ~= "table" or seen[f] or not f.GetObjectType or rawget(f, "obj") then return end   -- obj: AceGUI's own
    seen[f] = true
    local w, kind = W.Win(), Kind(f)
    if kind == "EditBox" then
        if f.Instructions then F.Hook(f.Instructions) end
        return
    end
    if type(f.rows) == "table" and type(f.Refresh) == "function" then     -- one of its lists: its rows are made hidden
        for _, r in ipairs(f.rows) do rows[r] = true end
        Fills(f, "Refresh")
    end
    row = row or rows[f] or kind == "ScrollFrame" and f ~= (w.Menu and w.Menu.Scroll) or f == w.Preview
    if f.SetDefaultText then row = nil end           -- a dropdown shows one of RareScanner's own options, in a row too
    local label = f.GetFontString and f:GetFontString()
    if label then
        if not row then Word(label) end
        local t = U.Plain(label:GetText())
        if t and t:find(CYR) and U.ButtonCyr(f) then buttons[f] = true end
        F.Hook(label)
    end
    for _, g in ipairs(U.Regions(f)) do
        if g ~= label and Kind(g) == "FontString" then
            if rows[f] then F.Typed[g] = true end
            if not row then Word(g) end
            F.Hook(g)
        end
    end
    if type(f.defaultText) == "string" and loaded[f.defaultText] and f.SetDefaultText then
        lists[#lists + 1] = { f = f, en = f.defaultText, uk = loaded[f.defaultText] }
        f:SetDefaultText(loaded[f.defaultText])
    end
    for _, c in ipairs(U.Children(f)) do if c.IsShown and c:IsShown() then Walk(c, row) end end
end

local function All(w, ...)
    if select("#", ...) == 0 then
        Walk(w)
        if type(w.Gallery) == "table" and type(w.Gallery.RefreshPage) == "function" then Fills(w.Gallery, "RefreshPage") end
        for _, b in ipairs(type(w.menuNodes) == "table" and w.menuNodes or {}) do Walk(b) end   -- closed groups' too
    end
    for i = 1, select("#", ...) do
        local f = select(i, ...)
        if type(f) == "table" and f:IsVisible() then Walk(f) end
    end
end

-- The whole window, or only the parts given. One may run inside another (a list filled by a layout of ours).
function W.Look(...)
    local w = W.Win()
    if not w or not ns.WordsWanted() or not w:IsVisible() or W.Fight() then return end
    W.Known()
    local was = seen
    seen = {}
    local ok, err = pcall(All, w, ...)
    seen = was
    if not ok then error(err, 0) end
end
