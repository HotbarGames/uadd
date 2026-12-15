-- UADD - FitCraft: its windows, walked by the core walker (U.Walk): each text of theirs that is a whole text of ours
-- shows our Ukrainian, in UADD's Cyrillic font; off and the hold key give the English back where ours still shows
-- (lesson 23).
--   * Its named windows are roots. Most are made late (the options on /fit, the goal bar, the tutorial 4 s after
--     login, the share and log windows on use): a new frame with its name prefix, or under a known frame, starts a
--     walk again (the core's one new-frame fan, lesson 89); a page shown later is walked on its OnShow (lesson 48).
--   * The player's own text is never changed: the walker skips text boxes and any text that already has Cyrillic.
--   * Boxes sized from the text once (lesson 5): its link buttons take their width from their text (the addon's own
--     :Fit()), so each one fits again after every change of its label, ours or the English; the tutorial's callout
--     took its height from its text, so it grows or shrinks by the change of the text's height.
-- Any error leaves the English as it was (U.Walk runs each hook under a pcall that reports and counts).

local _, ns = ...
local U = UADD

local S = {}
ns.Screen = S

-- Its global window names (Popup, Snooze, Goal, Tutorial, Options, Popouts, Sharing, Windows, the minimap button).
local ROOTS = {
    "FitCraftPopup", "FitCraftSnoozeChip", "FitCraftOptions", "FitCraftGoalBar", "FitCraftWelcome",
    "FitCraftTutorialCallout", "FitCraftPopout_char", "FitCraftPopout_all", "FitCraftShareFrame",
    "FitCraftImportFrame", "FitCraftSkippedFrame", "FitCraftLogFrame", "FitCraftMinimapButton",
    "FitCraftNameDialog", "FitCraftPlanEditor",
}
local SKIP = {}

local function Roots()
    local list = {}
    for _, name in ipairs(ROOTS) do
        local f = rawget(_G, name)
        if type(f) == "table" then list[#list + 1] = f end
    end
    return list
end

-- ── Boxes sized from their text (lesson 5) ───────────────────────────────────────────────────
-- A label whose parent has the addon's own :Fit() (a link button) or is the tutorial's callout: after each change of
-- its text it is sized again. Hooked once, when the walker first asks for its words (so only while on, lesson 37); the
-- hook stays (a post-hook cannot come off) and still runs after an off, when the English goes back (lesson 19).
local sized = setmetatable({}, { __mode = "k" })     -- label -> { kind, parent, last height }
local function Parent(fs)
    local ok, p = pcall(fs.GetParent, fs)
    return ok and type(p) == "table" and p or nil
end
local function Height(fs)
    local ok, h = pcall(fs.GetStringHeight, fs)
    return ok and type(h) == "number" and h or nil
end
local function Resize(fs)
    local ok, err = pcall(S.Size, fs)                -- not U.Safe: it also runs after an off (lesson 19)
    if ok then return end
    pcall(U.ReportError, tostring(err))
    if U.Fault then pcall(U.Fault, "fcr", tostring(err)) end
end
function S.Size(fs)
    local r = sized[fs]
    if not r then return end
    if r.fit then return r.parent:Fit() end
    local h = Height(fs)
    if not h or not r.h or h == r.h then r.h = h return end
    local d = h - r.h
    r.h = h
    local box = r.parent
    local ok, now = pcall(box.GetHeight, box)
    if ok and type(now) == "number" and now + d > 0 then box:SetHeight(now + d) end
end
local function Watch(fs)
    if sized[fs] ~= nil or type(fs) ~= "table" then return end
    sized[fs] = false
    local p = Parent(fs)
    if not p then return end
    local fit = type(rawget(p, "Fit")) == "function"
    local callout = p == rawget(_G, "FitCraftTutorialCallout") and rawget(p, "body") == fs
    if not fit and not callout then return end
    sized[fs] = { fit = fit, parent = p, h = Height(fs) }
    hooksecurefunc(fs, "SetText", Resize)
    if fs.SetFormattedText then hooksecurefunc(fs, "SetFormattedText", Resize) end
end

local W = U.Walk({
    key = "fcr",
    title = "FitCraft",
    On = function() return ns.On() end,
    Wanted = function() return ns.WordsWanted() end,
    roots = Roots,
    skip = SKIP,
    Lookup = function(en, fs)
        if type(fs) == "table" then U.SafeCall(Watch, fs) end
        local W2 = ns.Words
        local uk = W2.Translate(en)
        if uk == nil and W2.Waited() then return nil, false end    -- a game name not ready: asked on the next walk
        return uk
    end,
    prefix = "FitCraft",
    font = true,
    depth = 16,
})
S.W = W

function S.Install()
    if not ns.On() then return end
    W.Install()
end
-- On: walk again; off or held: the English back where ours shows.
function S.Sync() W.Sync() end
function S.Remove()
    W.Sync()
    W.Remove()
    W.Forget()
end
function S.Later() W.Later() end
function S.Count() return W.Count() end
function S.Shown() return W.Shown() end
S.Sized = function() local n = 0 for _, r in pairs(sized) do if r then n = n + 1 end end return n end   -- for the checks
