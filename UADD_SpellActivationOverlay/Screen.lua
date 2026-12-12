-- UADD - SpellActivationOverlay 3.1.5: its settings page, walked by the core walker (U.Walk): each text of theirs that is a
-- whole text of ours shows our Ukrainian, in UADD's Cyrillic font; off and the hold key give the English back where
-- ours still shows (lesson 23).
--   * One root: its one Settings canvas, the named frame SpellActivationOverlayOptionsPanel (no sub pages). Its
--     sliders, buttons and checkboxes get their texts at its load; its class options (unnamed CheckButtons on the
--     page) are made on the page's first show, so the walker walks again from the page's OnShow (lesson 2).
--   * A class option's label is glued in code (icon, spell name, its words, game globals): Labels.lua reads it and
--     swaps the whole label or nothing. The addon sets it again on each enable toggle; the walker's SetText hook
--     sees each one (lessons 12, 15).
--   * Its variant dropdowns (frames named OptionSubValues_*) keep their English: the addon reads their shown text
--     back and compares it, and their open list is the game's own (lesson 14). Spell names elsewhere it matches
--     for glows are never ours to touch.
--   * Fonts: only through the walker's core helpers (font = true), read back (lessons 2, 18, 32, 45, 46).
-- Any error leaves the English as it was (U.Walk runs each hook under a pcall that reports and counts).

local _, ns = ...
local U = UADD
local sub = string.sub

local S = {}
ns.Screen = S

local PANEL = "SpellActivationOverlayOptionsPanel"
local ROOTS = { PANEL }
local SKIP = {}

local function Roots()
    local list = {}
    for _, name in ipairs(ROOTS) do
        local f = rawget(_G, name)
        if type(f) == "table" then list[#list + 1] = f end
    end
    return list
end

-- A variant dropdown's shown text, by where it is (its frame's name), never by its words.
local function InDropdown(fs)
    local ok, p = pcall(fs.GetParent, fs)
    if not ok or type(p) ~= "table" or type(p.GetName) ~= "function" then return false end
    local okN, name = pcall(p.GetName, p)
    return okN and type(name) == "string" and sub(name, 1, 16) == "OptionSubValues_"
end

local function Lookup(en, fs)
    if type(fs) ~= "table" then return nil end
    if InDropdown(fs) then return nil, false end
    if ns.Labels.IsLabel(fs) then
        local uk, waited = ns.Labels.Read(en)
        if uk then return uk end
        if waited then return nil, false end                     -- a game name not ready: asked again, not kept
    else
        local uk = ns.Words.Translate(en)
        if uk then return uk end
    end
    -- English kept: noted for "/uadd missed" (the walker never notes), never in a fight
    if type(en) == "string" and ns.WordsWanted() and en:find("%a%a%a")
        and not (type(InCombatLockdown) == "function" and InCombatLockdown()) then
        U.Missed("sao", en, fs)
    end
    return nil
end

local W = U.Walk({
    key = "sao",
    title = "SpellActivationOverlay 3.1.5",
    On = function() return ns.On() end,
    Wanted = function() return ns.WordsWanted() end,
    roots = Roots,
    skip = SKIP,
    Lookup = Lookup,
    prefix = "SpellActivationOverlay",
    font = true,
})
S.W = W

-- Its page builds the class options on its first show: walk again after each show (never in a fight: W.Later).
local panelHooked = false
local function HookPanel()
    if panelHooked then return end
    local f = rawget(_G, PANEL)
    if type(f) ~= "table" then return end
    panelHooked = U.HookScript(f, "OnShow", ns.Guard(function()
        if ns.On() then W.Later() end
    end)) and true or false
end

function S.Install()
    if not ns.On() then return end
    HookPanel()
    W.Install()
end
-- On: walk again; off or held: the English back where ours shows.
function S.Sync() W.Sync() end
function S.Remove()
    W.Sync()
    W.Remove()
    W.Forget()
    ns.Labels.Forget()
end
function S.Later() W.Later() end
function S.Count() return W.Count() end
function S.Shown() return W.Shown() end
S.Lookup = Lookup                                -- for the checks
