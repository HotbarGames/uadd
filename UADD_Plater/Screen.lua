-- UADD - Plater: its windows, walked by the core walker (U.Walk): each text of theirs that is a whole text of ours
-- shows our Ukrainian, in UADD's Cyrillic font; off and the hold key give the English back where ours still shows
-- (lesson 23). Its language table, its option tables and PlaterLanguage are never written (lesson 1): only drawn
-- FontStrings change, so what it saves, compares or searches stays English (lesson 14). Written, as hooks only:
-- Plater.Msg (Chat.lua), GameCooltip2's show calls (Cooltip.lua), the framework's BuildMenuVolatile (below).
--   * Roots: its options window (29 tabs: buttons and pages made at the first open; pages filled by timers 0.1-1.5 s
--     or on their first show), the main search box over it, the profile export alert, the script and npc/cast
--     importers, the URL, more-mods, trigger overlap and help windows, its colour palette. A frame it makes later
--     under them (or by a root's name) starts a walk again (U.Walk's OnNewFrame), and a new text on a known frame
--     one walk (late rows, lesson 54).
--   * Hidden tab pages are skipped while hidden and walked when one shows (lesson 48): their HookScript OnShow runs
--     after the framework's own (it builds on-demand pages there), and the walk waits a frame. No walk in a fight.
--   * Never walked: nameplates and their fonts, its hidden scan tooltips (none is under a root, and the skip says
--     no by name too), its news window (lesson 43), its developer windows (profiling, docs).
--   * Its Search tab copies the tab buttons' drawn text into its result headers, in its own Latin font. A header
--     that got our Ukrainian so gets the tab's English back, and the walker owns it from then (ours in our font,
--     read back, or the English): a hook on that header, on or off, never boxes. Looked at on the page's show, 0.3 s
--     later, on sync and off, and right after each search builds its results (HookBuild).
--   * Its framework templates set the Latin font again (SetFontFace on SetTemplate): each text we answered gets our
--     SetFont post-hook (lesson 83), as UADD_Details does; SetFontObject is the walker's.
--   * The player's own text is never changed: the walker skips text boxes (hints only) and any text that already
--     has Cyrillic; a text that is one of its profile names stays as it is (lesson 13).
-- Any error leaves the English as it was (U.Walk runs each hook under a pcall that reports and counts).

local _, ns = ...
local U = UADD
local find = string.find
local S = {}
ns.Screen = S
local ROOTS = {
    "PlaterOptionsPanelFrame", "PlaterNameplatesOverTheTopFrame", "PlaterExportingProfileAlert",
    "PlaterImportScriptConfirmation", "PlaterImportNpcOrCastConfirmation", "PlaterURLFrameHelper",
    "PlaterMoreModsPanel", "PlaterScriptTriggerOverlap", "PlaterHookHelp", "PlaterScriptingHelp", "PlaterColorPreview",
}
local PREFIX = {}
for _, n in ipairs(ROOTS) do PREFIX[#PREFIX + 1] = n end
PREFIX[#PREFIX + 1] = "PlaterOptionsPanelContainer"
-- Left out by name (lesson 43, developer windows, the scan tooltips and the plates).
local NOWALK = {
    "^PlaterNewsFrame", "^PlaterDocsPanel", "^PlaterPerformanceProfiling", "^PlaterScan", "^PlaterPetOwnerFinder",
    "^PlaterNamePlateAuraTooltip", "^NamePlate", "^PlaterUnitFrame",
}
local PAGE = "^PlaterOptionsPanelContainer"          -- its tab pages: PlaterOptionsPanelContainer<name>
local SEARCH = "PlaterOptionsPanelContainerSearchFrame"
local TABTEXT = "^PlaterOptionsPanelContainerTabButton.+_Text$"

local function Roots()
    local list = {}
    for _, name in ipairs(ROOTS) do
        local f = rawget(_G, name)
        if type(f) == "table" then list[#list + 1] = f end
    end
    return list
end

local W
local pages = setmetatable({}, { __mode = "k" })         -- hidden tab pages with our OnShow walk

local function Fighting() return type(InCombatLockdown) == "function" and InCombatLockdown() end

local function NameOf(f)
    if type(f) ~= "table" then return nil end
    local ok, name = pcall(f.GetName, f)
    return ok and U.Plain(name) or nil
end

local function Shown(f) local ok, yes = pcall(f.IsShown, f) return ok and yes and true or false end

-- A text of its windows we have no Ukrainian for: noted for the owner (U.Missed: off by default), never in a fight.
function S.Miss(en, fs)
    if Fighting() or type(U.Missed) ~= "function" then return end
    if type(en) == "string" and find(en, "^%$%a+$") then return end   -- a cooltip mark (a divider line), never drawn
    pcall(U.Missed, "pl", en, fs)
end

-- ── The Search tab's headers ─────────────────────────────────────────────────────────────────
-- Ours on a tab button -> the tab's English. Kept for each tab text we answered; two English for one Ukrainian:
-- no answer (false), so such a header is told by its font only.
local tabEn, ntab = {}, 0
function S.TabEnglish(uk)
    local s = U.Plain(uk)
    local en = s and tabEn[s]
    return en or nil
end
local function NoteTab(fs, en, uk)
    local name = NameOf(fs)
    if not name or not find(name, TABTEXT) then return end
    local had = tabEn[uk]
    if had == nil then
        if ntab >= 64 then return end
        ntab = ntab + 1
        tabEn[uk] = en
    elseif had ~= en then
        tabEn[uk] = false
    end
end

local function UnderSearch(fs)
    local ok, p = pcall(fs.GetParent, fs)
    for _ = 1, 12 do
        if not ok or type(p) ~= "table" then return false end
        if NameOf(p) == SEARCH then return true end
        ok, p = pcall(p.GetParent, p)
    end
    return false
end

-- A header of the Search tab that shows ours of a tab name (copied from the button): its English, then the walker.
-- Not ours on top (the walker's record says so): left to the walker. Runs on or off (lesson 39: never boxes).
local headHooked, heading = setmetatable({}, { __mode = "k" }), false
local function Head(fs)
    if heading or type(fs) ~= "table" then return end
    local ok, t = pcall(fs.GetText, fs)
    t = ok and U.Plain(t) or nil
    if not t then return end
    local en = tabEn[t]
    if not en then return end
    local r = W.Ours(fs)
    if r and r.uk == t and ns.WordsWanted() then return end    -- the walker's own: ours, its font read back
    heading = true
    pcall(fs.SetText, fs, en)
    heading = false
    if ns.On() then W.Hook(fs) end
end
local OnHead = function(fs)
    local ok, err = pcall(Head, fs)
    if ok then return end
    pcall(U.ReportError, tostring(err))
    pcall(U.Fault, "pl", tostring(err))
end
local function HookHead(fs)
    if headHooked[fs] or type(fs.SetText) ~= "function" or U.Locked(fs) then return end
    headHooked[fs] = true
    hooksecurefunc(fs, "SetText", OnHead)
end

-- Every FontString under the Search page that shows ours of a tab name (each region in a pcall, lesson 73).
local function Heads(page)
    if type(page) ~= "table" or next(tabEn) == nil then return end
    local seen, todo, n = 0, { page }, 1
    while n > 0 and seen < 3000 do
        local f = todo[n]
        todo[n], n = nil, n - 1
        seen = seen + 1
        local okR, regions = pcall(U.Regions, f)
        if okR and type(regions) == "table" then
            for _, r in ipairs(regions) do
                local okT, t = pcall(r.GetText, r)
                t = okT and U.Plain(t) or nil
                if t and tabEn[t] and UnderSearch(r) then
                    HookHead(r)
                    Head(r)
                end
            end
        end
        local okC, kids = pcall(U.Children, f)
        if okC and type(kids) == "table" then
            for _, k in ipairs(kids) do n = n + 1 todo[n] = k end
        end
    end
end
S.Heads = function(page) U.SafeCall(Heads, page) end
-- Enter in its search box builds the results at once (DF:BuildMenuVolatile on the Search page), its labels reused by
-- index: a header can land on a label we never set our font on, Ukrainian in its Latin font. A post-hook on that
-- framework call looks at once, before the frame is drawn. hooksecurefunc puts a wrapper in the framework's table
-- (DetailsFramework, shared): its own body runs first, unchanged; ours runs only for the Search page.
local buildHooked = false
local function HookBuild()
    local DF = rawget(_G, "DetailsFramework")
    if buildHooked or type(DF) ~= "table" or type(rawget(DF, "BuildMenuVolatile")) ~= "function" then return end
    buildHooked = true
    hooksecurefunc(DF, "BuildMenuVolatile", function(_, parent)
        if parent ~= nil and parent == rawget(_G, SEARCH) then U.SafeCall(Heads, parent) end
    end)
end

-- ── Pages ────────────────────────────────────────────────────────────────────────────────────
-- A tab page shows: walk that page only, on the next frame, never in a fight (lesson 36). Its timers may fill it
-- later: a new text on a known frame walks again (NewText).
local function PageShown(page)
    if type(page) ~= "table" then return end
    local function Go()
        if NameOf(page) == SEARCH then Heads(page) end        -- on or off: our words copied into its headers
        if not ns.On() then return end
        if Fighting() then
            if U.AfterCombat(Go) then return end
        end
        W.Walk(page)
        if C_Timer and C_Timer.After and NameOf(page) == SEARCH then    -- its result rows come a moment later
            C_Timer.After(0.3, function() U.SafeCall(Heads, page) end)
        end
    end
    if C_Timer and C_Timer.After then C_Timer.After(0, function() U.SafeCall(Go) end) else Go() end
end
S.PageShown = PageShown
local function Skip(f, name)
    name = U.Plain(name)
    if not name then return false end
    for _, p in ipairs(NOWALK) do
        if find(name, p) then return true end
    end
    -- A hidden tab page (not its button): skipped, walked by its own OnShow (lesson 48).
    if find(name, PAGE) and not find(name, "TabButton", 1, true) and not Shown(f) then
        local okP, parent = pcall(f.GetParent, f)
        if okP and NameOf(parent) == "PlaterOptionsPanelContainer" then
            if not pages[f] then
                pages[f] = true
                U.HookScript(f, "OnShow", ns.Guard(function(page) PageShown(page) end))
            end
            return true
        end
    end
    return false
end
-- Lesson 13: the names the player typed (its profiles, its scripts and mods) stay as typed, known by source:
-- Player.lua.
local PlayerLabel = ns.Player.Label
local typed = setmetatable({}, { __mode = "k" })       -- fs -> its English that was the player's at the last look
-- Its framework sets its Latin font file after our text (SetFontFace on SetTemplate, a row built again): each
-- text we answered gets our own SetFont post-hook. While ours shows and the new file is not Cyrillic, the walker
-- puts ours on again (read back) or the English back; the addon's new font is the walker's record, so off gives it
-- back (lessons 32, 83). Never on UADD's own font calls (a flag; U.Hooks.Busy).
local fontHooked, refixing = setmetatable({}, { __mode = "k" }), false
local function Refont(fs)
    if refixing or not W.Ours(fs) or (U.Hooks and U.Hooks.Busy()) then return end
    local ok, path = pcall(fs.GetFont, fs)
    if ok and U.IsCyrFont(path) then return end
    refixing = true
    local okA, err = pcall(W.Apply, fs)
    refixing = false
    if not okA then error(err, 0) end
end
local function OnFont(fs)
    local ok, err = pcall(Refont, fs)
    if ok then return end
    pcall(U.ReportError, tostring(err))
    pcall(U.Fault, "pl", tostring(err))
end
local function HookFont(fs)
    if fontHooked[fs] or not ns.On() or type(fs) ~= "table" or type(fs.SetFont) ~= "function" or U.Locked(fs) then return end
    fontHooked[fs] = true
    hooksecurefunc(fs, "SetFont", OnFont)
end
S.Refont = Refont
W = U.Walk({
    key = "pl",
    title = "Plater",
    On = function() return ns.On() end,
    Wanted = function() return ns.WordsWanted() end,
    roots = Roots,
    skip = Skip,
    Lookup = function(en, fs)                    -- a name of the player's is never kept: a walk with no change asks
        if not U.Plain(en) then return nil elseif typed[fs] == en and PlayerLabel(fs, en) then return nil, false end -- l.35, 84
        local uk = ns.Words.Translate(en)
        if not uk then S.Miss(en, fs) return nil end              -- the Missed keep asks Player.lua itself
        if PlayerLabel(fs, en) then                             -- only for a text we would swap (lesson 84)
            if type(fs) == "table" then typed[fs] = en end
            return nil, false
        end
        if type(fs) == "table" then
            pcall(HookFont, fs)
            pcall(NoteTab, fs, en, uk)                            -- en is plain: tested above
        end
        return uk
    end,
    hints = true,
    prefix = PREFIX,
    font = true,
    depth = 24,                                   -- its option rows sit deep: page, canvas, scroll child, row, widget
})
S.W = W
-- A text it makes later on a frame already walked (rows its timers add, lesson 54): one walk on the next frame
-- (W.Later: one for many, after a fight). Cheap first (lesson 12): on, then a weak-table look-up of the owner.
local fontHook = false
local function NewText(owner)
    if ns.On() and W.Known(owner) then W.Later() end
end
S.NewText = NewText
function S.Install()
    if not ns.On() or not ns.Wake.Ready("screen") then return end   -- no window of its yet: Wake.lua's gate
    if not fontHook then fontHook = U.OnNewFontString(NewText) end
    U.SafeCall(HookBuild)
    W.Install()
end
-- On: walk again; off or held: the English back where ours shows. The Search headers follow (on or off).
function S.Sync()
    if ns.On() and not ns.Wake.Awake("screen") then return S.Install() end   -- asleep: nothing of ours shows yet
    W.Sync()
    local page = rawget(_G, SEARCH)
    if type(page) == "table" and Shown(page) then S.Heads(page) end
end
function S.Remove()
    W.Sync()
    W.Remove()
    W.Forget()
    local page = rawget(_G, SEARCH)
    if type(page) == "table" then S.Heads(page) end
end
function S.Count() return W.Count() end
S.Skip, S.PlayerLabel, S.ROOTS, S.PREFIX = Skip, PlayerLabel, ROOTS, PREFIX   -- checks; Wake.lua
