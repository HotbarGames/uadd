-- UADD - Road to Sixty: its windows (the map window, its panel and stats view with the compare window, the minimap
-- button, the What's New frame) and its canvas in the game's Settings window, walked by the core walker (U.Walk):
-- each text of theirs that is a whole text of ours shows our Ukrainian, in UADD's Cyrillic font; off and the hold key
-- give the English back where ours still shows (lesson 23).
--   * The named windows are roots; a frame Road to Sixty makes later under them (or by its name prefix) starts a
--     walk again (U.Walk's OnNewFrame), so windows made on first open are covered (lesson 2).
--   * The Settings canvas has no name. It is found through the game's Settings API by the category Road to Sixty
--     registers (its own title), never by a search over other addons' pages (lesson 30); when the game's Settings
--     window shows, the walker walks again.
--   * The player's own text is never changed: the walker skips text boxes and any text that already has Cyrillic,
--     and a character's name is kept as it is only inside a whole line of ours (Words.lua).
-- Any error leaves the English as it was (U.Walk runs each hook under a pcall that reports and counts).

local _, ns = ...
local U = UADD

local S = {}
ns.Screen = S

local ROOTS = { "RoadToSixtyJourneyFrame", "RoadToSixtyMinimapButton", "RoadToSixtyCompareWindow" }
-- Its What's New window stays English (lesson 43: never its news), also when made later by the name prefix.
local SKIP = { RoadToSixtyWhatsNew = true }
local CATEGORY = "Road to Sixty"                 -- the addon's own name, as it registers its Settings category

local canvas                                     -- its Settings canvas, once found
local card                                       -- its gear hover card, once found (below)

-- Its canvas in the game's Settings window: by its category, through the game's API, each step under a pcall.
-- When the game's API does not give it (no such category call, or no frame on it), as Forever Quest Pins does:
-- the canvas the Settings window holds (its Container, or the Container's SettingsCanvas) whose own name field
-- is the addon's title. Only that window's direct children: never a search over other addons' pages (lesson 30).
local function IsCanvas(f)
    return type(f) == "table" and rawget(f, "name") == CATEGORY and type(f.GetObjectType) == "function"
end
local function Container()
    local panel = rawget(_G, "SettingsPanel")
    local box = type(panel) == "table" and rawget(panel, "Container") or nil
    for _, holder in ipairs({ box, type(box) == "table" and rawget(box, "SettingsCanvas") or nil }) do
        if type(holder) == "table" then
            for _, c in ipairs(U.Children(holder)) do
                if IsCanvas(c) then return c end
            end
        end
    end
    return nil
end

local function Canvas()
    if canvas then return canvas end
    local ok, cat = false, nil
    if type(Settings) == "table" and type(Settings.GetCategory) == "function" then
        ok, cat = pcall(Settings.GetCategory, CATEGORY)
    end
    if not ok or type(cat) ~= "table" then cat = nil end
    local f
    local panel = rawget(_G, "SettingsPanel")
    if cat and type(panel) == "table" and type(panel.GetLayout) == "function" then
        local okL, layout = pcall(panel.GetLayout, panel, cat)
        if okL and type(layout) == "table" and type(layout.GetFrame) == "function" then
            local okF, fr = pcall(layout.GetFrame, layout)
            if okF and type(fr) == "table" then f = fr end
        end
    end
    if not f and cat and type(cat.frame) == "table" then f = cat.frame end
    if not f then f = Container(cat) end
    if f then canvas = f end
    return f
end

local function Roots()
    local list = {}
    for _, name in ipairs(ROOTS) do
        local f = rawget(_G, name)
        if type(f) == "table" then list[#list + 1] = f end
    end
    local c = Canvas()
    if c then list[#list + 1] = c end
    return list
end

-- Lesson 13: a label that shows a character's name stays as it is, also when the name reads like a text of ours.
-- Told apart by where it is, never by what it says:
--   * a map marker's label: its frame keeps the character's entry and this label (.entry, .label);
--   * a compare row's name under the stats chart: one line (no word wrap), its only point its top left on its
--     own frame's bottom left (the pane's other texts there wrap, or sit on a sibling);
--   * a row's first cell in the compare window: one line, its only point its top left on the window's top left
--     (the other cells sit by their top right). It shows the player's own row with a word of the addon's, so
--     that one word stays English there too;
--   * the gear card's portrait name (another character's journey): its frame on the card keeps it as .name.
local COMPARE = "RoadToSixtyCompareWindow"
local function NameLabel(fs)
    local okP, p = pcall(fs.GetParent, fs)
    if not okP or type(p) ~= "table" then return false end
    if rawget(p, "label") == fs and type(rawget(p, "entry")) == "table" then return true end
    if card and rawget(p, "name") == fs then
        local okG, g = pcall(p.GetParent, p)
        if okG and g == card then return true end
    end
    if type(fs.CanWordWrap) ~= "function" or type(fs.GetPoint) ~= "function" then return false end
    local okW, wrap = pcall(fs.CanWordWrap, fs)
    if not okW or wrap ~= false then return false end
    local okN, n = pcall(fs.GetNumPoints, fs)
    if not okN or n ~= 1 then return false end
    local okA, point, rel, relPoint = pcall(fs.GetPoint, fs, 1)
    if not okA or point ~= "TOPLEFT" or rel ~= p then return false end
    if relPoint == "BOTTOMLEFT" then return true end
    return relPoint == "TOPLEFT" and p == rawget(_G, COMPARE)
end

local W = U.Walk({
    key = "rts",
    title = "Road to Sixty",
    On = function() return ns.On() end,
    Wanted = function() return ns.WordsWanted() end,
    roots = Roots,
    skip = SKIP,
    Lookup = function(en, fs)
        if type(fs) == "table" and NameLabel(fs) then return nil, false end
        -- a Social summary cell's label, its plural by the number above it (Stats.lua): never kept
        local cell = ns.Stats and ns.Stats.Cell(en, fs)
        if cell then return cell, false end
        -- a glued line of its History, Characters or map (Journal.lua); a game name not ready: not kept
        local uk, waited = ns.Journal.Read(en, fs)
        if uk then return uk end
        if waited then return nil, false end
        uk = ns.Words.Translate(en)
        if not uk and ns.Words.Waited() then return nil, false end       -- a game name not ready: no miss, not kept
        -- the Stats screen's Life page: a profession or a standing, by where the text is (Life.lua)
        if not uk and ns.Life then uk = ns.Life.Read(en, fs) end
        -- a bare duration or day alone in a label (the Social screen's cells and tiles, its day heads: Bare.lua)
        if not uk and ns.Bare then uk = ns.Bare.Read(en) end
        -- the Stats and Social screens' glued lines; a bare game name in a row's field (Stats.lua); a wait: not kept
        if not uk and ns.Stats then
            uk, waited = ns.Stats.Read(en)
            if not uk and not waited then uk, waited = ns.Stats.Name(en, fs) end
            if not uk and waited then return nil, false end
        end
        -- English kept: noted for "/uadd missed" (the walker never notes; lesson 57), never in a fight
        if not uk and type(en) == "string" and ns.WordsWanted() and en:find("%a%a%a")
            and not (type(InCombatLockdown) == "function" and InCombatLockdown()) then
            U.Missed("rts", en, fs)
        end
        return uk
    end,
    prefix = "RoadToSixty",
    font = true,
    hints = true,                                -- a text box's hint (the Friends box), never its typed text (lesson 44)
})
S.W = W

-- The game's Settings window: walk again when it shows (its canvas may be made then). Hooked once.
local settingsHooked = false
local function HookSettings()
    if settingsHooked then return end
    local panel = rawget(_G, "SettingsPanel")
    if type(panel) ~= "table" or type(panel.HookScript) ~= "function" then return end
    settingsHooked = true
    pcall(panel.HookScript, panel, "OnShow", ns.Guard(function()
        if ns.On() then W.Later() end
    end))
end

-- Its gear hover card (the map markers' and the panel's): one frame with no name on UIParent, made on the first hover,
-- so no root and no name prefix finds it. Proof it is theirs (lesson 66): at CreateFrame, an unnamed DressUpModel on
-- an unnamed frame on UIParent while its map shows (cheap tests first, lesson 35; other addons' nameless frames never
-- pay for the stack), made by its files (the stack); on the next frame, the
-- newest one of that shape (searched from the end of UIParent's children): no name, TOOLTIP strata, a DressUpModel
-- and a portrait frame holding a .name FontString as direct children (its other cards have none, or a PlayerModel,
-- or the model deeper). Walked once (its texts get the walker's hooks, so each hover's new text is ours, off and
-- held give the English), and again from its OnShow for a text made later (lessons 48, 49); not a root, so no full
-- walk on each hover. Never in combat (lesson 36). Watched from load, on or off (S.Watch).
local FROM = "AddOns[/\\]RoadToSixty[/\\]"
local looking, waiting, cardHooked = false, false, false
local function Ask(f, what)
    local get = f[what]
    if type(get) ~= "function" then return nil end
    local ok, a = pcall(get, f)
    return ok and a or nil
end
local function IsCard(f)
    if type(f) ~= "table" or Ask(f, "GetName") ~= nil or Ask(f, "GetFrameStrata") ~= "TOOLTIP" then return false end
    local model, named = false, false
    for _, c in ipairs(U.Children(f)) do
        if type(c) == "table" then
            if Ask(c, "GetObjectType") == "DressUpModel" then model = true end
            local n = rawget(c, "name")
            if type(n) == "table" and Ask(n, "GetObjectType") == "FontString" then named = true end
        end
    end
    return model and named
end
local WalkCard
local function CardLater()                       -- after a fight: once, the last state (lesson 36)
    waiting = false
    WalkCard()
end
WalkCard = function()
    if not card or not ns.On() then return end
    if type(InCombatLockdown) == "function" and InCombatLockdown() then
        if not waiting then waiting = U.AfterCombat(ns.Guard(CardLater)) end
        return
    end
    W.Walk(card)
end
local FindCard
FindCard = function()
    looking = false                              -- first: an error below never shuts the watch for good
    if U.AfterCombat(ns.Guard(FindCard)) then looking = true return end   -- no scan in a fight (lesson 35), one wait
    if card then return end
    local ui = rawget(_G, "UIParent")
    if type(ui) ~= "table" then return end
    local list = U.Children(ui)
    for i = #list, 1, -1 do                      -- the newest first: the frame just made
        if IsCard(list[i]) then card = list[i] break end
    end
    if card and not cardHooked then cardHooked = U.HookScript(card, "OnShow", ns.Guard(WalkCard)) end
    WalkCard()
end
-- Its screens (the map's gear, stats and social views): nameless frames on its window, made once and shown by its mode
-- tabs. A screen's Redraw then makes texts on frames the walker already knows (its Life page's lines, CreateFontString
-- on a known body) or sets texts no walk has hooked: no new frame, so no walk saw them (2026-12-21 audit: the whole
-- Life page English, with no miss noted). Each such view's OnShow walks it (its own part walk, W.Walk) on the next
-- frame, after the Redraw that follows the Show. Hooked once per view; the walker defers it in a fight (lesson 36).
local viewHooked = setmetatable({}, { __mode = "k" })
local function ViewShown(view)
    if C_Timer and C_Timer.After then
        C_Timer.After(0, ns.Guard(function() if ns.On() then W.Walk(view) end end))
    end
end
local function HookViews()
    local win = rawget(_G, ROOTS[1])
    if type(win) ~= "table" then return end
    for _, c in ipairs(U.Children(win)) do
        if type(c) == "table" and not viewHooked[c] and Ask(c, "GetName") == nil and Ask(c, "GetObjectType") == "Frame" then
            viewHooked[c] = U.HookScript(c, "OnShow", ns.Guard(function(self) ViewShown(self) end)) and true or false
        end
    end
end
local viewsLater = false
local function ViewsLater()                      -- a frame made on its window: its views hooked on the next frame
    if viewsLater or not (C_Timer and C_Timer.After) then return end
    viewsLater = true
    C_Timer.After(0, ns.Guard(function() viewsLater = false HookViews() end))
end
S.HookViews = HookViews

local frameHook = false
-- Its card's DressUpModel, not the card, is the cheap mark: other addons' nameless frames never pay for the stack.
-- Once that model is proven its (armed) and the card is not found yet (a search threw), the next nameless frame on
-- UIParent while its map shows searches again, with no stack: the model is made only once.
local armed = false
local function OnNewFrame(kind, name, parent)
    if name == nil and parent ~= nil and parent == rawget(_G, ROOTS[1]) then ViewsLater() end
    if card or looking or name ~= nil or type(parent) ~= "table" then return end
    local model = kind == "DressUpModel"
    if not model and not (armed and parent == rawget(_G, "UIParent")) then return end
    if model and (Ask(parent, "GetName") ~= nil or Ask(parent, "GetParent") ~= rawget(_G, "UIParent")) then return end
    local map = rawget(_G, ROOTS[1])                  -- its markers and panel hover only while its map shows
    if type(map) ~= "table" or type(map.IsVisible) ~= "function" or not map:IsVisible() then return end
    if model then
        if not U.CalledFrom(FROM) then return end
        armed = true
    end
    looking = true
    if C_Timer and C_Timer.After then C_Timer.After(0, ns.Guard(FindCard)) else looking = false end
end
function S.Watch()
    if not frameHook then frameHook = U.OnNewFrame(ns.Guard(OnNewFrame)) end
end

function S.Install()
    if not ns.On() then return end
    HookSettings()
    S.Watch()
    W.Install()
    HookViews()
    WalkCard()
end
-- On: walk again (the card too); off or held: the English back where ours shows.
function S.Sync()
    W.Sync()
    if ns.On() then HookViews() end
    WalkCard()
end
function S.Remove()
    W.Sync()
    W.Remove()
    W.Forget()
end
function S.Later() W.Later() end
function S.Count() return W.Count() end
function S.Shown() return W.Shown() end
function S.Canvas() return Canvas() end
