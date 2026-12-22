-- UADD - Glowing Bars: its windows, walked by the core walker (U.Walk): each text of theirs that is a whole text of ours
-- shows our Ukrainian, in UADD's Cyrillic font; off and the hold key give the English back where ours still shows
-- (lesson 23).
--   * Roots: its named windows (made on first open, so the name prefix starts a walk then: lesson 2) and its canvas in
--     the game's Settings window (by its category, as UADD_RoadToSixty/Screen.lua finds it).
--   * Nameless frames its file makes (the drop-down lists, the table's rows, the canvas): each text it makes with
--     CreateFontString is hooked at birth (Born), before its first SetText, so the addon measures ours (lesson 102:
--     a drop-down's width is read after SetText).
--   * Buttons and checkbox rows (their click area) sized once from the English's width: Widen.lua (ns.Widen).
--   * The player's own text is never changed (lesson 13): text boxes are never walked, and the profile rows' controls
--     and their lists show profile names: known by the row's optionVariable (PlayerLabel), never by the words.
--   * Its What's New page is never ours (lesson 43): the data has none of its texts, so the walk finds no word there.
--   * The on-screen messages are Notice.lua's (they are on UIParent, never a root).
-- Any error leaves the English as it was.

local _, ns = ...
local U = UADD

local S = {}
ns.Screen = S

local KEY = "gb"
local CATEGORY = "Glowing Bars"                  -- the addon's title, as it registers its Settings category
local FROM = "AddOns[/\\]GlowingBars[/\\]"
local ROOTS = { "GlowingBarsOptions", "GlowingBarsLooks", "GlowingBarsMessage", "GlowingBarsProcRow",
    "GlowingBarsRuleSet", "GlowingBarsRestoreRules", "GlowingBarsAddedSpells", "GlowingBarsProfiles" }
-- Rows of its Profiles window whose control shows the player's names (lesson 13), by the row's optionVariable (its
-- rows are nameless frames; the addon sets frame.optionVariable on each). What shows the names:
--   button  the button's text and its drop-down list (the active profile);
--   new     the list but its first line (its own "this character's own" text), and the button unless that text shows:
--           the button names a profile only while the account's newCharacterProfile names one (as the addon reads it);
--   list    the drop-down list only (copy, delete: the button shows "..."; used by: the button is a count of ours, the
--           list the characters' names).
-- Text boxes (import, export, new and rename) are never walked.
local NAMES = { GlowingBars_activeProfile = "button", GlowingBars_newCharacters = "new",
    GlowingBars_copyProfile = "list", GlowingBars_deleteProfile = "list", GlowingBars_usedBy = "list" }

local find = string.find
local Z = ns.Widen
local canvas

local function Canvas()
    if canvas then return canvas end
    if type(Settings) ~= "table" or type(Settings.GetCategory) ~= "function" then return nil end
    local ok, cat = pcall(Settings.GetCategory, CATEGORY)
    if not ok or type(cat) ~= "table" then return nil end
    local f
    local panel = rawget(_G, "SettingsPanel")
    if type(panel) == "table" and type(panel.GetLayout) == "function" then
        local okL, layout = pcall(panel.GetLayout, panel, cat)
        if okL and type(layout) == "table" and type(layout.GetFrame) == "function" then
            local okF, fr = pcall(layout.GetFrame, layout)
            if okF and type(fr) == "table" then f = fr end
        end
    end
    if not f and type(rawget(cat, "frame")) == "table" then f = rawget(cat, "frame") end
    canvas = f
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

local function Parent(f)
    if type(f) ~= "table" then return nil end
    local ok, p = pcall(f.GetParent, f)
    return ok and type(p) == "table" and p or nil
end
local function Var(row)
    local v = type(row) == "table" and rawget(row, "optionVariable")
    return type(v) == "string" and NAMES[v] or nil
end

-- Where a label is: { kind, "control" } on a row's control (1-2 frames under the row; the row's own label is ours),
-- { kind, "list", first } on a line of a list opened from such a control (the addon's ChoiceList: line, content,
-- scroll, list frame, anchored to its owner button), or false.
local where = setmetatable({}, { __mode = "k" })
local firstAsked = setmetatable({}, { __mode = "k" })
local function Now()
    local ok, t = pcall(GetTime)
    return ok and t or nil
end
local function Where(fs)
    local p = Parent(fs)
    local row = Parent(p)
    for _ = 1, 2 do
        local kind = Var(row)
        if kind then return { kind, "control" } end
        row = Parent(row)
    end
    local list = Parent(Parent(Parent(p)))
    if not list then return false end
    local ok, _, owner = pcall(list.GetPoint, list, 1)
    local kind = ok and Var(Parent(owner))
    if not kind then return false end
    local okL, _, _, _, _, y = pcall(p.GetPoint, p, 1)
    return { kind, "list", okL and y == 0 }
end

-- The new characters' profile, as the addon reads it (GlowingBarsDB: newCharacterProfile, if that profile is there).
-- Anything odd: a name (the English stays).
local function NewNamed()
    local db = rawget(_G, "GlowingBarsDB")
    if type(db) ~= "table" then return true end
    local name, profiles = rawget(db, "newCharacterProfile"), rawget(db, "profiles")
    if name == nil then return false end
    if type(profiles) ~= "table" then return true end
    return profiles[name] ~= nil
end

-- Where a label is, kept: a place once found (a label never moves); "no place" only once asked again in a later frame
-- (the addon sets optionVariable right after it made the row's control, in the same frame). nil: not known yet.
local function Place(fs)
    local w = where[fs]
    if w ~= nil then return w end
    w = Where(fs)
    if w then where[fs] = w return w end
    local now, at = Now(), firstAsked[fs]
    if now and at and now > at then where[fs] = false return false end
    if now and not at then firstAsked[fs] = now end
    return nil
end

-- A label that shows the player's profile or character names: never ours (lesson 13: by where it is, not by words).
-- Second return: the answer may be kept by the walker (false on a profile row's control or list, where a name can
-- later show the same English as our own line, and while the place is not known yet).
local function PlayerLabel(fs)
    if type(fs) ~= "table" then return false, true end
    local w = Place(fs)
    if w == false then return false, true end
    if w == nil then return false, false end
    local kind, at = w[1], w[2]
    if at == "list" then return not (kind == "new" and w[3]), false end
    if kind == "button" then return true, false end
    if kind == "new" then return NewNamed(), false end
    return false, false
end

local W = U.Walk({
    key = KEY,
    title = "Glowing Bars",
    On = function() return ns.On() end,
    Wanted = function() return ns.WordsWanted() end,
    roots = Roots,
    Lookup = function(en, fs)
        local isFs = type(fs) == "table"
        if isFs and ns.Notice and ns.Notice.Owns(fs) then return nil, false end
        local uk = ns.Words.Translate(en)
        if not uk then
            if ns.Words.Waited() then return nil, false end     -- a game name not ready: asked again, never kept (lesson 34)
            return nil
        end
        if not isFs then return uk end
        -- only a text of ours asks where it is (lesson 84); never through a kept answer (Place, PlayerLabel)
        local player, keep = PlayerLabel(fs)
        if player then return nil, false end
        pcall(Z.Note, fs) pcall(Z.NoteRow, fs) Z.Queue()
        if not keep then return uk, false end
        return uk
    end,
    prefix = "GlowingBars",
    font = true,
})
S.W = W

-- ── Texts made at birth on its nameless frames ──────────────────────────────────────────────────
-- Every frame of every addon that makes a text passes here: one answer per frame, cheapest test first (lessons 12,
-- 35, 84). A nameless frame under one of its named windows (rows, tabs, the table): ours by its parents, no stack.
-- A nameless frame whose top is on UIParent or on nothing: the stack is read only when it looks like one of its own
-- (Maybe): its lists and on-screen messages are FULLSCREEN_DIALOG, or one of
-- its named windows made a text this same frame (a window's build). Any other addon's frame: a few reads, no stack.
local seen = setmetatable({}, { __mode = "k" })
local hookedFs = setmetatable({}, { __mode = "k" })
local DEPTH = 20
local building                                   -- GetTime() when a named window of its made a text

local function HookTexts(f)
    for _, r in ipairs(U.Regions(f)) do
        if not hookedFs[r] then
            local ok, kind = pcall(r.GetObjectType, r)
            if ok and kind == "FontString" then
                hookedFs[r] = true
                if not (ns.Notice and ns.Notice.Take(r, f)) then W.Hook(r) end
            end
        end
    end
end

-- Its own name prefix (a plain string only: lesson 98).
local function Ours(name)
    name = U.Plain(name)
    return name ~= nil and find(name, "GlowingBars", 1, true) == 1
end

-- A nameless top frame (on UIParent or on nothing) that may be its own: then the stack decides.
local function Maybe(top)
    local now = building and Now()
    if now and now == building then return true end
    local ok, strata = pcall(top.GetFrameStrata, top)
    if ok and strata == "FULLSCREEN_DIALOG" then return true end
    return false
end

-- true: ours by its parents; false: not ours; nil: a nameless top frame (top) the stack must decide.
local function Under(f)
    local ui = rawget(_G, "UIParent")
    local top = f
    for _ = 1, DEPTH do
        local okP, p = pcall(top.GetParent, top)
        if not okP then return false end
        if p == nil or p == ui then return nil, top end
        if type(p) ~= "table" then return false end
        local okN, name = pcall(p.GetName, p)
        if not okN then return false end
        if name ~= nil then return Ours(name) end
        top = p
    end
    return false
end

local function Born(f)
    if type(f) ~= "table" or not ns.On() then return end
    local mine = seen[f]
    if mine == "named" then building = Now() return end
    if mine == nil then
        local ok, name = pcall(f.GetName, f)
        if not ok then
            mine = false
        elseif name ~= nil then                     -- a named frame: the walker's (its roots); its build marks the time
            mine = Ours(name) and "named" or false
            if mine then building = Now() end
        else
            local by, top = Under(f)
            if by ~= nil then mine = by
            elseif Maybe(top) then
                mine = U.CalledFrom(FROM) == true
                -- another addon of its author makes the shared message text so: hook it once its global is set
                if not mine and ns.Notice then ns.Notice.Soon() end
            else
                mine = false
            end
        end
        seen[f] = mine
    end
    if mine == true then HookTexts(f) end
end
U.OnNewFontString(function(f) U.SafeCall(Born, f) end)

-- The game's Settings window: walk again when it shows (its canvas is made then). Hooked once.
local settingsHooked = false
local function HookSettings()
    if settingsHooked then return end
    local panel = rawget(_G, "SettingsPanel")
    if type(panel) ~= "table" then return end
    settingsHooked = U.HookScript(panel, "OnShow", ns.Guard(function()
        if ns.On() then W.Later() end
    end))
end

function S.Install()
    if not ns.On() then return end
    HookSettings()
    W.Install()
end
-- On: walk again; off or held: the English back where ours shows, then the buttons' own widths.
function S.Sync()
    W.Sync()
    Z.Queue()
end
function S.Remove()
    W.Sync()
    W.Remove()
    W.Forget()
    Z.Queue()
end
function S.Later() W.Later() end
function S.Count() return W.Count() end
function S.Shown() return W.Shown() end
S.PlayerLabel, S.Widen, S.Born, S.Canvas = PlayerLabel, Z.Widen, Born, Canvas      -- for the checks
