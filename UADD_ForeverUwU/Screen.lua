-- UADD - Forever UwU: its windows, walked by the core walker (U.Walk): each text of theirs that is a whole text of ours
-- shows our Ukrainian, in UADD's Cyrillic font; off and the hold key give the English back where ours still shows
-- (lesson 23).
--   * Its options window (ForeverUwUOptions) is made late, on the first /uwu (lesson 2): it is a root by name, and its
--     tabs (ForeverUwUOptionsTab1..3) and every row it makes later start a walk again (the name prefix, or a parent the
--     walker knows). Its rows are reused and get SetFontObject on each refresh: the walker's font hook puts ours on again.
--   * Its page in the game's options is a nameless canvas, registered before UADD loads: found by Canvas.lua.
--   * The crit counter is a nameless frame on UIParent: when its files make a nameless frame there (U.OnNewFrame and
--     the stack, lesson 66), UIParent's children are looked through once on the next frame for one with its two lines
--     (main in the Mochiy file, sub); that one is a root. Only its sub line can ever be ours (the Mochiy lock).
--   * Tabs: after ours (or the English back) each tab is sized again, as the addon does (PanelTemplates_TabResize),
--     never in combat.
--   * The preview's second line gets SetFont with a Latin file right after its text (Preview.lua FitFont, lesson 83):
--     each text we answered gets a SetFont post-hook that puts ours on again (UADD_Details/Screen.lua Refont).
-- Mochiy Pop One (its bubble font, no Cyrillic) never shows ours, by three locks:
--   1. no row of ours is a text it draws in that file (tools/uwu_rules.py MOCHIY, STAY, FILES_OUT; a test fails on one);
--   2. the walker's Lookup refuses any FontString whose font file is Mochiy Pop One now, or ever was (Mochiy below);
--   3. a SetFont to that file over ours gives the English back at once, then puts the addon's file on again.
-- The player's own text is never changed: the walker skips text boxes and any text that already has Cyrillic.
-- Any error leaves the English as it was (U.Walk runs each hook under a pcall that reports and counts).

local _, ns = ...
local U = UADD
local find, lower = string.find, string.lower

local S = {}
ns.Screen = S

local KEY = "uwu"
local ROOTS = { "ForeverUwUOptions" }
local SKIP = {}
local TABS, NTABS = "ForeverUwUOptionsTab", 3
local STUB = "Code.476f7591"                  -- the hash of its Settings page button's text (Canvas.lua reads it)
S.STUB = STUB
local FONTFILE = "mochiypopone"               -- its bubble font's file name, lower case

local weak = { __mode = "k" }
local mochiy = setmetatable({}, weak)         -- FontStrings that showed the Mochiy file once: never ours
local counter
local W

local function Fault(err)
    pcall(U.ReportError, tostring(err))
    pcall(U.Fault, KEY, tostring(err))
end

-- ── The Mochiy lock ───────────────────────────────────────────────────────────────────────────

local function MochiyPath(path)
    return type(path) == "string" and find(lower(path), FONTFILE, 1, true) ~= nil
end
local function Mochiy(fs)
    if mochiy[fs] then return true end
    local ok, path = pcall(fs.GetFont, fs)
    if ok and MochiyPath(path) then mochiy[fs] = true return true end
    return false
end
S.Mochiy = function(fs) return type(fs) == "table" and Mochiy(fs) end

-- ── Its font set by hand after ours (lesson 83) ───────────────────────────────────────────────

local fontHooked, refixing = setmetatable({}, weak), false
local function Refont(fs, path, size, flags)
    if refixing or not W or not W.Ours(fs) or (U.Hooks and U.Hooks.Busy and U.Hooks.Busy()) then return end
    if U.IsCyrFont(path) then return end
    refixing = true
    local ok, err
    if MochiyPath(path) then
        -- Lock 3: the English back in its own text, then its Mochiy file again (Unfont put the label's old one back).
        mochiy[fs] = true
        local r = W.Ours(fs)
        W.Forget()
        ok, err = pcall(fs.SetText, fs, r.en)
        if ok then ok, err = pcall(fs.SetFont, fs, path, size, flags) end
    else
        ok, err = pcall(W.Apply, fs)
    end
    refixing = false
    if not ok then error(err, 0) end
end
local function OnFont(fs, path, size, flags)
    local ok, err = pcall(Refont, fs, path, size, flags)
    if not ok then Fault(err) end
end
local function HookFont(fs)
    if fontHooked[fs] or not ns.On() or type(fs.SetFont) ~= "function" or U.Locked(fs) then return end
    fontHooked[fs] = true
    hooksecurefunc(fs, "SetFont", OnFont)
end
S.Refont = Refont

-- ── Tabs ──────────────────────────────────────────────────────────────────────────────────────

local function FitTabs()
    local fit = rawget(_G, "PanelTemplates_TabResize")
    if type(fit) ~= "function" or (InCombatLockdown and InCombatLockdown()) then return end
    for i = 1, NTABS do
        local tab = rawget(_G, TABS .. i)
        if type(tab) == "table" then pcall(fit, tab, 15, nil, 70) end
    end
end
local fitting = false
local function FitLater()
    if fitting then return end
    fitting = true
    local Run
    Run = function()
        if U.AfterCombat(Run) then return end      -- in combat: again after it (lesson 36), still one pending
        fitting = false
        local ok, err = pcall(FitTabs)
        if not ok then Fault(err) end
    end
    if C_Timer and C_Timer.After then C_Timer.After(0, Run) else Run() end
end
local function TabLabel(fs)
    local ok, p = pcall(fs.GetParent, fs)
    if not ok or type(p) ~= "table" then return false end
    local okN, name = pcall(p.GetName, p)
    name = okN and U.Plain(name) or nil
    return type(name) == "string" and find(name, TABS, 1, true) == 1
end

-- ── The counter and the Settings canvas ───────────────────────────────────────────────────────

local function FontString(x)
    if type(x) ~= "table" or type(x.GetObjectType) ~= "function" then return false end
    local ok, t = pcall(x.GetObjectType, x)
    return ok and t == "FontString"
end
-- Its two lines (rawget only: no __index of theirs runs), the first one in the Mochiy file, and no name.
local function IsCounter(f)
    if type(f) ~= "table" or (f.GetName and f:GetName()) then return false end
    local main = rawget(f, "main")
    return FontString(main) and FontString(rawget(f, "sub")) and Mochiy(main)
end
-- The box is sized to its lines by the addon right after their SetText (Counter.lua, PAD 10). Our walk swaps the
-- sub line later (a walk, on, off, the hold key) and our font goes on after the text: on the next frame the box is
-- sized again by the addon's own sum, so it fits the line it shows now. During its own update it sizes the box after
-- ours already, so this only repeats its numbers. Not a secure frame: fine in combat too.
local PAD = 10
local function Resize()
    local c = counter
    local main, sub = c and rawget(c, "main"), c and rawget(c, "sub")
    if not (FontString(main) and FontString(sub)) then return end
    c:SetSize(math.max(main:GetStringWidth(), sub:GetStringWidth()) + 2 * PAD,
        main:GetStringHeight() + sub:GetStringHeight() + 14)
end
local sizing = false
local function ResizeLater()
    if sizing then return end
    sizing = true
    local function Run()
        sizing = false
        local ok, err = pcall(Resize)
        if not ok then Fault(err) end
    end
    if C_Timer and C_Timer.After then C_Timer.After(0, Run) else Run() end
end
local function Seek()
    if counter or not ns.On() or type(UIParent) ~= "table" then return end
    for _, f in ipairs(U.Children(UIParent)) do
        local ok, yes = pcall(IsCounter, f)
        if ok and yes then
            counter = f
            local sub = rawget(f, "sub")
            if not U.Locked(sub) then hooksecurefunc(sub, "SetText", function() ResizeLater() end) end
            W.Later()
            return
        end
    end
end
S.Resize = Resize
local seeking = false
local function SeekLater()
    if seeking or counter then return end
    seeking = true
    local function Run()
        seeking = false
        local ok, err = pcall(Seek)
        if not ok then Fault(err) end
    end
    if C_Timer and C_Timer.After then C_Timer.After(0, Run) else Run() end
end
local function Counter() return counter end

-- CreateFrame's post-hook sees its arguments, not the frame: a nameless frame on UIParent made by its files sends
-- one look through UIParent's children on the next frame (the cheap tests first, the stack last: lesson 84).
local function OnNewFrame(_, name, parent)
    if counter or name ~= nil or parent ~= UIParent or seeking then return end
    if not ns.On() or not U.CalledFrom("AddOns[/\\]ForeverUwU[/\\]") then return end   -- not UADD_ForeverUwU (66)
    SeekLater()
end

-- Its Settings page: Canvas.lua (ns.Canvas), found on a click and walked from here.
local function Canvas() return ns.Canvas and ns.Canvas.Get() end
local function OnOptions() if ns.Canvas then ns.Canvas.OnOptions() end end

local function Roots()
    local list = ns.Placer and ns.Placer.Roots() or {}      -- its placing bar and spots (Placer.lua)
    for _, name in ipairs(ROOTS) do
        local f = rawget(_G, name)
        if type(f) == "table" then list[#list + 1] = f end
    end
    local cv = Canvas()
    if cv then list[#list + 1] = cv end
    local c = Counter()
    if c then list[#list + 1] = c end
    return list
end

W = U.Walk({
    key = KEY,
    title = "Forever UwU",
    On = function() return ns.On() end,
    Wanted = function() return ns.WordsWanted() end,
    roots = Roots,
    skip = SKIP,
    Lookup = function(en, fs)
        if type(fs) == "table" and Mochiy(fs) then return nil, false end       -- lock 2
        local uk = ns.Words.Translate(en) or (ns.Placer and ns.Placer.Game(en))
        if uk and type(fs) == "table" then
            HookFont(fs)
            if TabLabel(fs) then FitLater() end
        end
        return uk
    end,
    prefix = "ForeverUwU",
    font = true,
})
S.W = W

local installed = false
function S.Install()
    if not ns.On() then return end
    if not installed then
        installed = true
        U.OnNewFrame(function(...)
            local ok, err = pcall(OnNewFrame, ...)
            if not ok then Fault(err) end
        end)
        for _, name in ipairs({ "SettingsPanel", "InterfaceOptionsFrame" }) do
            local f = rawget(_G, name)
            if type(f) == "table" then U.HookScript(f, "OnShow", OnOptions) end
        end
        if U.OnOriginal then U.OnOriginal(function() FitLater() end, "Forever UwU tabs") end
    end
    W.Install()
    SeekLater()                                -- turned on after login: the counter may be there already
    FitLater()
end
-- On: walk again; off or held: the English back where ours shows, then the tabs sized to it.
function S.Sync()
    W.Sync()
    FitLater()
end
function S.Remove()
    W.Sync()
    W.Remove()
    W.Forget()
    FitLater()
end
function S.Later() W.Later() end
function S.Count() return W.Count() end
function S.Shown() return W.Shown() end
-- For the checks (tools/harness): the parts found, by name.
function S.Counter() return Counter() end
S.Canvas = Canvas
function S.FindCanvas() if ns.Canvas then ns.Canvas.Find() end end
function S.IsCanvas(f) return ns.Canvas and ns.Canvas.Is(f) end
S.FitTabs, S.IsCounter, S.OnNewFrame, S.Seek = FitTabs, IsCounter, OnNewFrame, Seek
