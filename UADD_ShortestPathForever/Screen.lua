-- UADD - Shortest Path Forever: its windows, walked by the core walker (U.Walk): each text of theirs that is a whole text of ours
-- shows our Ukrainian, in UADD's Cyrillic font; off and the hold key give the English back where ours still shows
-- (lesson 23).
--   * The named windows are roots; a frame the addon makes later under them (or by its name prefix) starts a walk
--     again (U.Walk's OnNewFrame), so windows made on first open are covered (lesson 2).
--   * The player's own text is never changed: the walker skips text boxes and any text that already has Cyrillic.
-- Any error leaves the English as it was (U.Walk runs each hook under a pcall that reports and counts).

local _, ns = ...
local U = UADD

local S = {}
ns.Screen = S

-- Its named windows (1.51.5): the Nearby services panel on the world map, the journey's stop list, the farming
-- window, the compass, the destination pin, the minimap pins and the NPC arrows. A later frame under the prefix
-- starts a walk by itself (U.Walk's OnNewFrame); its arrow is found at birth (below). Its settings sub-pages'
-- names: Pages.lua. Left English: the rows of its settings pages (a vertical layout, UI/Settings.lua: made in secure
-- code, a field of ours would taint them; it has no canvas of its own to walk), its key binding names (only its
-- globals hold them; never written), ns.Notice's line (the game's own UIErrorsFrame).
-- Its section of the shared Forever tracker (1.59.4, UI/Tracker.lua: Section.Create with its own fixed name) is a root
-- too: the header, the block titles and the step rows, read by Journey.lua. ForeverCore lends blocks from one pool to
-- every section of its column, so a text is ours only while it sits under that frame (Tracked below, lesson 66).
local PANEL = "ShortestPathForeverServicesPanel"
local TRACKER = "ShortestPathForeverObjectiveTracker"
local ROOTS = {
    PANEL, "ShortestPathForeverJourneyStops", "ShortestPathForeverFarming",
    "ShortestPathForeverCompass", "ShortestPathForeverDestinationPin", "ShortestPathForeverMinimapPins",
    "ShortestPathForeverNpcArrows", TRACKER,
}
-- Its What's New window (UI/WhatsNew.lua, lesson 43) is a nameless frame outside every root: no walk reaches it.
local SKIP = {}

-- Its arrow (UI/Arrow.lua Create) is a nameless frame on UIParent: no name to find it by. Known at birth instead
-- (lesson 66): a U.OnNewFontString handler put in at this file's load sees each text a frame makes; cheap tests
-- first (lesson 12: a nameless plain Frame right under UIParent, once per frame), then who made it (the stack,
-- U.CalledFrom); on the next frame it is the arrow only when its .Distance and .Lines are texts. Then it is a root
-- like the named ones: the walker's per-text last English and answer keep its every-frame redraw cheap (lesson 12),
-- its font, hold and off are the walker's.
local FROM = "AddOns[/\\]ShortestPathForever[/\\]"
local arrows = setmetatable({}, { __mode = "k" })
local seen = setmetatable({}, { __mode = "k" })    -- frame -> true (made by it, looked at) or false (not its)

-- Its files run at login or later (ForeverCoreRun.lua, 1.62), so its tracker section may come after our install: each
-- walk (a new frame of its starts one) puts the layout hook in while it is missing.
local HookLayout
local function Roots()
    if HookLayout then U.SafeCall(HookLayout) end
    local list = {}
    for _, name in ipairs(ROOTS) do
        local f = rawget(_G, name)
        if type(f) == "table" then list[#list + 1] = f end
    end
    for f in pairs(arrows) do list[#list + 1] = f end
    return list
end

-- Lesson 13, told by place: its arrow's Progress line shows only the goal's routeTitle (UI/Arrow.lua), a caller's own
-- title: what the player typed after /way, a followed player's name (Journey/Follow.lua), another addon's stop title
-- (Core/APIStops.lua; its "Stop %d of %d: %s" shape is not ours). Its ArrivalTitle shows that same routeTitle first,
-- else its own label: the player's when it reads as the Progress line does. The rest of its windows hold no such text.
local function PlayerLabel(fs)
    local parent = U.ParentOf(fs)
    if not parent or not arrows[parent] then return false end
    local progress = rawget(parent, "Progress")
    if fs == progress then return true end
    if fs ~= rawget(parent, "ArrivalTitle") or type(progress) ~= "table" then return false end
    local mine = U.Plain(progress:GetText())
    return mine ~= nil and mine ~= "" and mine == U.Plain(fs:GetText())
end

-- Where a text sits: "in" under its tracker section now (its parents, at most 7: line, block, contents, the scroll
-- wrapper, the section), "out" once under it and now lent to another section (never ours there), else nil.
local tracked = setmetatable({}, { __mode = "k" })   -- FontString -> true once seen under the section
local function Tracked(fs)
    local sec = rawget(_G, TRACKER)
    if type(sec) ~= "table" then return nil end
    local p, ui = fs, rawget(_G, "UIParent")
    for _ = 1, 7 do
        if type(p.GetParent) ~= "function" then break end
        p = p:GetParent()
        if p == sec then tracked[fs] = true return "in" end
        if p == ui or not U.CanRead(p) then break end
    end
    return tracked[fs] and "out" or nil
end
S.Tracked = Tracked

local W = U.Walk({
    key = "spf",
    title = "Shortest Path Forever",
    On = function() return ns.On() end,
    Wanted = function() return ns.WordsWanted() end,
    roots = Roots,
    skip = SKIP,
    Lookup = function(en, fs)
        if type(fs) == "table" then
            local ok, mine = pcall(PlayerLabel, fs)
            if not ok or mine then return nil, false end
            local okT, where = pcall(Tracked, fs)
            if not okT or where == "out" then return nil, false end
            if where == "in" then return ns.Journey.Translate(en) end
            local p = U.ParentOf(fs)
            if p and arrows[p] then                    -- its quest lines, for the goal it built them from (Objectives.lua)
                if fs == rawget(p, "Lines") then return ns.Objectives.Translate(en, rawget(p, "linesFor")) end
                if fs == rawget(p, "ArrivalLines") then return ns.Objectives.Translate(en, rawget(p, "arrivalFor")) end
            end
        end
        return ns.Words.Translate(en)
    end,
    prefix = "ShortestPathForever",
    font = true,
    hints = true,                                  -- its Nearby services search box: the hint only, never the typed text (lesson 44)
})
S.W = W

local function IsText(x)
    if type(x) ~= "table" or type(x.GetObjectType) ~= "function" then return false end
    local ok, kind = pcall(x.GetObjectType, x)
    return ok and kind == "FontString"
end

-- Made by it, one frame ago: the arrow once its two texts are there, or its cast prompt (the same file: an .Icon and the
-- text .Action, "Cast <spell>", "Use <item>"); a root from now on, walked after combat.
local function Settle(f)
    if not (IsText(rawget(f, "Distance")) and IsText(rawget(f, "Lines"))) and not IsText(rawget(f, "Action")) then return end
    arrows[f] = true
    if ns.On() then W.Later() end
end

-- Every frame of every addon that makes a text passes here (lesson 84): its name, kind and parent are read once for
-- both tests. "arrow": a nameless plain Frame right under UIParent; its Create sets these two before its first text,
-- so other addons' frames never pay for the stack (lesson 12); its cast prompt sets .Icon, no .Action yet. "row": a nameless Frame or Button under the panel;
-- the panel is under UIParent, so a walk that reaches UIParent has passed it by.
local function Kind(f)
    if f:GetName() ~= nil then return nil end
    local kind = f:GetObjectType()
    if kind ~= "Frame" and kind ~= "Button" then return nil end
    local p, ui = f:GetParent(), rawget(_G, "UIParent")
    if p == ui then
        if kind ~= "Frame" then return nil end
        local icon = rawget(f, "Icon")
        if icon == nil and rawget(f, "idle") == nil then return nil end         -- most frames: two table looks
        local arrow = type(rawget(f, "idle")) == "number" and type(rawget(f, "Mover")) == "table"
        if not arrow and (type(icon) ~= "table" or rawget(f, "Action") ~= nil) then return nil end
        return U.CalledFrom(FROM) == true and "arrow" or nil
    end
    local panel = rawget(_G, PANEL)
    if panel == nil then return nil end
    for _ = 1, 6 do
        if p == panel then return "row" end
        if p == ui or not U.CanRead(p) or type(p.GetParent) ~= "function" then return nil end
        p = p:GetParent()
    end
    return nil
end

-- ── A row's detail line with a Cyrillic name (Words.lua 5b) ──────────────────────────────────
-- UADD_Questie's Ukrainian NPC names reach its Nearby services rows: «<name>, middle dot, <English title>». The walker
-- never touches Cyrillic, so each row's Detail gets a SetText post-hook of its own: the title ours (W.Mixed), in
-- UADD's Cyrillic font (U.CyrFix, read back), else the line as the addon drew it. Off and held: its line back while
-- ours still shows (lesson 23), then its own font (U.CyrUnfix keeps ours while Cyrillic shows: no box, lesson 45).
-- Rows: a nameless frame under the panel (its parents, at most 6), seen at its first text (U.OnNewFontString below),
-- and those made before this file loaded, found on a short walk of the panel at install.
local rows = setmetatable({}, { __mode = "k" })     -- row frame -> true
local hooked = setmetatable({}, { __mode = "k" })   -- Detail -> true once hooked
local mixed = setmetatable({}, { __mode = "k" })    -- Detail -> { en, uk } while ours shows
local kept = setmetatable({}, { __mode = "k" })     -- Detail -> its own font (U.CyrFix)
local putting = false
local GL = U.Glue

local function Get(fs)
    local ok, t = pcall(fs.GetText, fs)
    t = ok and U.Plain(t) or nil
    if t and GL and GL.Real then t = GL.Real(fs, t) end    -- the addon's text, not the dot swap of it (lesson 51)
    return t
end
local function Put(fs, t)
    putting = true
    pcall(fs.SetText, fs, t)
    putting = false
    return Get(fs) == t
end

local function Mix(fs)
    if putting or (GL and GL.Busy and GL.Busy()) then return end
    local r, want = mixed[fs], ns.WordsWanted()
    if not r and not want then return end
    local t = Get(fs)
    if r and t == r.uk then
        if want then U.CyrFix(fs, kept) return end
        Put(fs, r.en)
        mixed[fs] = nil
        U.CyrUnfix(fs, kept)
        return
    end
    mixed[fs] = nil
    local uk = want and t and ns.Words.Mixed(t)
    if uk and U.CyrFix(fs, kept) then
        if Put(fs, uk) then mixed[fs] = { en = t, uk = uk } return end
        if Get(fs) ~= t then Put(fs, t) end
    end
    U.CyrUnfix(fs, kept)
end
local function OnDetail(fs)
    local ok, err = pcall(Mix, fs)
    if ok then return end
    pcall(U.ReportError, tostring(err))
    pcall(U.Fault, "spf", tostring(err))
end

local function HookRow(f)
    local fs = rawget(f, "Detail")
    if not IsText(fs) then return end
    if not hooked[fs] and ns.On() then
        hooked[fs] = true
        hooksecurefunc(fs, "SetText", OnDetail)
    end
    if hooked[fs] then OnDetail(fs) end
end

local function Row(f)
    rows[f] = true
    HookRow(f)
end

-- Rows made before this file loaded: a short walk of the panel.
local function Sweep()
    local panel, n = rawget(_G, PANEL), 0
    local function Walk(f, depth)
        if type(f) ~= "table" or depth > 6 or n >= 300 then return end
        n = n + 1
        if f ~= panel and IsText(rawget(f, "Detail")) then rows[f] = true end
        for _, ch in ipairs(U.Children(f)) do Walk(ch, depth + 1) end
        local ok, child = pcall(function() return f.GetScrollChild and f:GetScrollChild() end)
        if ok and child then Walk(child, depth + 1) end
    end
    Walk(panel, 0)
end

local function Later(fn, f)
    if C_Timer and C_Timer.After then
        C_Timer.After(0, function() U.SafeCall(fn, f) end)
    else
        fn(f)
    end
end

local function OnNewText(f)
    if type(f) ~= "table" or seen[f] ~= nil then return end
    local ok, kind = pcall(Kind, f)
    seen[f] = ok and kind == "arrow"
    if seen[f] then Later(Settle, f) elseif ok and kind == "row" then Later(Row, f) end
end
U.OnNewFontString(OnNewText)

local function Details(fn)
    for f in pairs(rows) do U.SafeCall(fn, f) end
end

-- Its tracker lends its blocks and lines from ForeverCore's shared pools: one that comes back from another section is
-- no new frame, so no walk would meet it. After each layout of the section (its LayoutContents, a post-hook put in
-- once, while on: lesson 37) the section is walked again (sliced, never in combat: lesson 36). A text our walk met
-- after its line was measured is measured again at the next tick (UpdateText sets it again: ours differs).
local laid = false
local function Laid(sec)
    if not ns.On() or (InCombatLockdown and InCombatLockdown()) then return end
    W.Walk(sec)
end
HookLayout = function()
    local sec = rawget(_G, TRACKER)
    if laid or type(sec) ~= "table" or type(sec.LayoutContents) ~= "function" or not ns.On() then return end
    laid = true
    hooksecurefunc(sec, "LayoutContents", function(self) U.SafeCall(Laid, self) end)
end

function S.Install()
    if not ns.On() then return end
    W.Install()
    U.SafeCall(Sweep)
    Details(HookRow)
    U.SafeCall(HookLayout)
end
-- On: walk again; off or held: the English back where ours shows.
function S.Sync()
    W.Sync()
    Details(HookRow)
    U.SafeCall(HookLayout)
end
function S.Remove()
    W.Sync()
    Details(HookRow)
    W.Remove()
    W.Forget()
end
function S.Later() W.Later() end
function S.Count() return W.Count() end
function S.Shown() return W.Shown() end
