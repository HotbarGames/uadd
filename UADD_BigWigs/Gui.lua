-- UADD - BigWigs: its options windows (the main window with its four tabs, the Options and Tools pages that
-- AceConfigDialog draws, the boss pages built by hand, the override pages, the share window), walked by the core
-- walker (U.Walk) with our own gate: a text shows ours only while it is inside one of these windows, or while
-- BigWigs_Options' own code is setting it (a pooled widget it fills before it adds it to a window, so the widget
-- is measured in Ukrainian). The windows have no global names; they are found as they are made:
--   * AceGUI:Create is post-hooked. The container just made is the last one that called the shared SetLayout
--     (AceGUI's Create calls it right before it returns). One made by BigWigs_Options' own code (the stack,
--     libraries and UADD skipped) is claimed: a "Frame" is a root of the walk, any other container counts as
--     inside (a tab group gets its tabs before it is added to the window). AceGUI:Release gives it back.
--   * A frame made with a parent inside (the tab buttons) is walked at once: its texts are hooked before the
--     addon sets and measures them (lesson 2). Any widget made while a window is open asks a walk on the next frame.
--   * A dropdown of ours that opens its list (AceGUI:SetFocus): the list is inside until the widget is released.
--   * The hooks go on only after BigWigs_Options has loaded (its newer AceGUI may replace the library's
--     functions in place), and again whenever a function is no longer the one we hooked (each Sync, and each
--     addon's ADDON_LOADED: a newer AceGUI in a later addon is hooked again before anything draws on it).
--   * A label that is a game name alone (a boss page's spell, a boss, a zone) is asked of the name routes (Name below);
--     an ability row's "<name> (<short name>)" part by part, its role icons moved after our wider label (Rows.lua).
--   * A text of a window of ours left English for want of our word goes to U.Missed (tools/missed.py lists it).
-- Never in combat: the walker waits (lesson 36). Values stay as they are: only drawn FontStrings change, never an
-- option table, a list's keys or a saved word (lesson 14); text boxes (import and export strings, names typed)
-- are never walked (lesson 13). Fonts, the hold key and off are the walker's (lessons 2, 23, 32, 45, 46, 47, 83).
-- Nothing is written into a BigWigs or AceGUI table: all we keep is in our own weak tables.

local _, ns = ...
local U = UADD
local find, lower, gmatch = string.find, string.lower, string.gmatch

local G = {}
ns.Gui = G

local OPT = "BigWigs_Options"
local weak = { __mode = "k" }
local roots = setmetatable({}, weak)     -- a window's frame -> its AceGUI widget
local inside = setmetatable({}, weak)    -- a claimed container's frame (or an open list's frame) -> its widget
local lists = setmetatable({}, weak)     -- an open list's frame -> true (its rows may be the player's names: lesson 13)
-- A FontString inside a window of ours -> the English last asked and our answer (false: none); new on Words.Gen.
local seenEn, seenUk, gen = setmetatable({}, weak), setmetatable({}, weak), -1
local madeAt = nil                       -- the time (GetTime: one value a frame) a widget was last made while ours shows
local function Now() local f = rawget(_G, "GetTime") local ok, t = pcall(f) return ok and t or nil end
local installed, onFrame = false, false
local hooked = {}                        -- name -> the function we hooked (a newer copy replaces it: hook again)
local candidate = nil
local claims, stackAsks = 0, 0           -- for the checks

local function Fault(err)
    pcall(U.ReportError, tostring(err))
    pcall(U.Fault, "bw", err)
end
local function Safe(fn)
    return function(...)
        local ok, err = pcall(fn, ...)
        if not ok then Fault(err) end
    end
end

local function Loaded()
    local f = (C_AddOns and C_AddOns.IsAddOnLoaded) or rawget(_G, "IsAddOnLoaded")
    if type(f) ~= "function" then return false end
    local ok, yes = pcall(f, OPT)
    return ok and yes and true or false
end

-- The code that called is BigWigs_Options' own (not a library, not UADD, not another addon).
local function FromOptions()
    stackAsks = stackAsks + 1
    local ok, stack = pcall(debugstack, 3, 24, 0)   -- deep enough past the walker's own frames
    if not ok or type(stack) ~= "string" then return false end
    for addon, rest in gmatch(stack, "AddOns[/\\]([^/\\]+)[/\\]([^:\"%]\n]+)") do
        local r = lower(rest)
        if not find(addon, "^UADD") and addon ~= "Ace3" and not find(r, "^libs?[/\\]")
            and not find(r, "ace%a+%-3%.0") then
            return addon == OPT
        end
    end
    return false
end

-- A window of ours is on screen now (cheap: only our few claimed frames).
local function AnyShown()
    for f in pairs(roots) do
        local ok, shown = pcall(f.IsShown, f)
        if ok and shown then return true end
    end
    return false
end

-- f, or a frame above it, is one of our windows, a claimed container or an open list of ours: that frame, or false.
local function Inside(f)
    if not next(roots) and not next(inside) then return false end
    for _ = 1, 40 do
        if type(f) ~= "table" then return false end
        if roots[f] or inside[f] then return f end
        local ok, p = pcall(f.GetParent, f)
        if not ok then return false end
        f = p
    end
    return false
end

local function Roots()
    local list = {}
    for f in pairs(roots) do list[#list + 1] = f end
    return list
end

-- A label that is a game name alone (a boss page's spell, a boss, a zone): Rows.lua asks the name routes. Only on a
-- window or page of ours, never in an open list (its rows may be names the player typed: lesson 13) but a boss-select
-- list's row that is a boss module's name (Rows.Boss, lesson 13 again): the same word as the chosen boss on its button.
local function Name(en, at, fs)
    if at and lists[at] and ns.Rows.Boss(fs, en) then return ns.Rows.Name(en) end
    if type(U.NameText) ~= "function" or not at or lists[at] then return nil end
    return ns.Rows.Name(en)
end

-- The miss path (U.Missed, only while "/uadd missed on"; cheap when off): a text on a window or page of ours that stays
-- English because we have no Ukrainian for it, never a row of an open list (the player's names, lesson 13), never one
-- whose game name is not known yet. The walker never runs in a fight, so neither does this.
local function Miss(en, fs, at)
    if lists[at] or type(U.Missed) ~= "function" then return end
    pcall(U.Missed, "bw", en, fs)
end

local GW = U.Walk({
    key = "bw",
    title = "BigWigs options",
    On = function() return ns.On() end,
    Wanted = function() return ns.WordsWanted() end,
    roots = Roots,
    -- Cheapest first (lesson 12): another addon's widget (a pooled one we walked once) costs no Translate and, with
    -- no window of ours shown, no stack look. A text inside our window is asked once per FontString (its answer
    -- kept with its English, never a "wait"), not again on each walk that any widget made while it shows asks for.
    -- Words.Text, not Translate: a tree label is an icon glued before our word ("|T...|t " .. its word); the icon
    -- stays, the word inside is asked (lesson 6).
    Lookup = function(en, fs)
        local at = Inside(fs)
        if at then
            ns.Rows.Watch(fs)                           -- an ability row's role icons follow its label (lesson 106)
            if gen ~= ns.Words.Gen then seenEn, seenUk, gen = setmetatable({}, weak), setmetatable({}, weak), ns.Words.Gen end
            local uk, waited = nil, false
            if seenEn[fs] == en then
                uk = seenUk[fs] or nil
            else
                uk = ns.Words.Text(en)
                waited = ns.Words.Waited()
                if uk or not waited then seenEn[fs], seenUk[fs] = en, uk or false end
            end
            if uk then return uk, false end
            if not lists[at] then
                local tagged, twait = ns.Rows.Tagged(en)
                if tagged then return tagged, false end
                if twait then return nil, false end    -- a part's name not known yet: asked again, never noted missed
            end
            local name, wait = Name(en, at, fs)
            if not name and not wait and not waited then Miss(en, fs, at) end
            return name, false
        end
        -- A pooled widget filled before it is added: only in the frame a widget was made while ours shows (a walk
        -- or the hold key's pass over texts we hooked once is never BigWigs_Options' code: no stack look then).
        if madeAt ~= nil and madeAt == Now() and AnyShown() and ns.Words.Maybe(en) and FromOptions() then return ns.Words.Text(en), false end
        return nil, false                -- a pooled widget another addon uses now: its English
    end,
    font = true,
    -- An AceConfigDialog page sits deep: window > tab group > its group > tree > scroll frame > widget > its text is
    -- 13 frames down, a page with tabs (its auras page) 17; the core's 12 left them all unhooked, English (2026-12-14).
    depth = 30,
})
G.W = GW

-- AceGUI's shared SetLayout: the last container that called it (Create calls it right before it returns).
local function Note(self) candidate = self end

local function Frame(w)
    local f = type(w) == "table" and rawget(w, "frame")
    return type(f) == "table" and f or nil
end

local OnCreate = Safe(function(_, widgetType)
    local c = candidate
    candidate = nil
    if not ns.On() then return end
    local shown = next(roots) ~= nil and AnyShown()
    if shown then madeAt = Now() end
    if type(c) == "table" and rawget(c, "type") == widgetType and (widgetType == "Frame" or shown) then
        local f = Frame(c)
        if f and not roots[f] and not inside[f] and FromOptions() then
            claims = claims + 1
            if widgetType == "Frame" then roots[f] = c else inside[f] = c end
            GW.Walk(f)                   -- its texts hooked now: the title or tabs set next are caught
            shown = true
        end
    end
    if shown then GW.Later() end         -- a page being built: the widgets it adds, on the next frame
end)

local OnRelease = Safe(function(_, w)
    local f = Frame(w)
    if f and (roots[f] or inside[f]) then roots[f], inside[f] = nil, nil end
    local p = type(w) == "table" and rawget(w, "pullout")
    local pf = type(p) == "table" and Frame(p)
    if pf and inside[pf] == w then inside[pf], lists[pf] = nil, nil end
end)

-- A dropdown of ours opened its list: the list is ours too while the dropdown is.
local OnFocus = Safe(function(_, w)
    if not ns.On() then return end
    local f = Frame(w)
    if not f or not Inside(f) then return end
    local p = rawget(w, "pullout")
    local pf = type(p) == "table" and Frame(p)
    if pf then
        inside[pf], lists[pf] = w, true
        GW.Walk(pf)
    end
end)

-- A frame made with a parent inside one of ours (a tab button): walked now, before its text is set.
local function NewFrame(_, name, parent)
    if (not next(roots) and not next(inside)) or type(parent) ~= "table" or not ns.On() then return end
    if not Inside(parent) then return end
    local f = type(name) == "string" and rawget(_G, U.Plain(name) or "") or nil
    if type(f) ~= "table" then
        local kids = U.Children(parent)  -- the guarded list (lesson 73): the last one is the frame just made
        f = kids[#kids]
    end
    if type(f) == "table" then GW.Walk(f) end
end

local function HookOne(t, key, name, fn)
    if type(t) ~= "table" or type(t[key]) ~= "function" or t[key] == hooked[name] then return end
    hooksecurefunc(t, key, fn)
    hooked[name] = t[key]
end

-- The library hooks, again for each function a newer copy replaced (each Sync and each load of BigWigs_Options).
local function Hooks()
    local ok, gui = pcall(LibStub, "AceGUI-3.0", true)
    if not ok or type(gui) ~= "table" then return end
    HookOne(rawget(gui, "WidgetContainerBase"), "SetLayout", "SetLayout", Note)
    HookOne(gui, "Create", "Create", OnCreate)
    HookOne(gui, "Release", "Release", OnRelease)
    HookOne(gui, "SetFocus", "SetFocus", OnFocus)
    if not onFrame then onFrame = U.OnNewFrame(Safe(NewFrame)) and true or false end
end

function G.Install()
    if not ns.On() or not Loaded() then return end
    installed = true
    U.SafeCall(Hooks)
    GW.Install()
end

-- Module.lua: Begin on "on", End on "off", Sync on the hold key's change and on each on/off.
function G.Begin() G.Install() end
function G.Sync()
    if ns.On() then
        if Loaded() then G.Install() end
        GW.Sync()
    else
        GW.Sync()
    end
end
function G.End()
    GW.Sync()
    GW.Remove()
    GW.Forget()
end

-- BigWigs_Options loads on demand (the first /bw): the hooks go on after it, so its AceGUI is the one hooked.
-- Any other addon that loads later may bring a newer AceGUI, which replaces the library's functions in place (our
-- hooks with them): at its ADDON_LOADED, right after its files ran, each function no longer ours is hooked again.
-- Cheap (four compares, a rare event), and only while on (lesson 37).
local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:SetScript("OnEvent", Safe(function(_, _, name)
    if not ns.On() then return end
    if name == OPT then G.Install() elseif installed then U.SafeCall(Hooks) end
end))

-- For the checks and the harness.
function G.Count() return GW.Count() end
function G.Shown() return GW.Shown() end
function G.Claims() return claims end
function G.StackAsks() return stackAsks end
function G.Installed() return installed end
function G.Hooked(name) return hooked[name] ~= nil end
function G.Live()                        -- each hook is on the library's function now (not lost to a newer copy)
    local ok, gui = pcall(LibStub, "AceGUI-3.0", true)
    if not ok or type(gui) ~= "table" then return false end
    local base = rawget(gui, "WidgetContainerBase")
    return type(base) == "table" and base.SetLayout == hooked.SetLayout and gui.Create == hooked.Create
        and gui.Release == hooked.Release and gui.SetFocus == hooked.SetFocus
end
function G.Roots() local n = 0 for _ in pairs(roots) do n = n + 1 end return n end
function G.Inside(f) return Inside(f) end
function G.FromOptions() return FromOptions() end
