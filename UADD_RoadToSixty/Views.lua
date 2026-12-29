-- UADD - Road to Sixty: its screens (the map's gear, stats and social views), walked again when they show and when they
-- make new texts while shown. Each is a nameless frame on its window, made once and shown by its mode tabs.
--   * A screen's Redraw makes texts on frames the walker already knows (its Life page's lines, CreateFontString on a
--     known body) or sets texts no walk has hooked: no new frame, so no walk saw them (2026-12-21 audit: the whole Life
--     page English, with no miss noted). Each such view's OnShow walks it (its own part walk, W.Walk) on the next
--     frame, after the Redraw that follows the Show. Hooked once per view; the walker defers it in a fight (lesson 36).
--   * A view that stays shown makes new texts on its known frames too (its Life page's lines when a redraw needs more:
--     a date range, a profession or a party member that turns up while it is open; review of 4518795).
--     U.OnNewFontString: a text made under a hooked view while it shows walks that view on the next frame, once for
--     all texts made in that frame. Cheap first (lesson 84): on, its window shown, then at most DEPTH parents; a frame
--     found under a view is kept (weak).
-- Any error leaves the English as it was (each hook under ns.Guard).

local _, ns = ...
local U = UADD

local V = {}
ns.Views = V

local WINDOW = "RoadToSixtyJourneyFrame"
local DEPTH = 4

local function Ask(f, what)
    local get = U.CanRead(f) and f[what]
    if type(get) ~= "function" then return nil end
    local ok, a = pcall(get, f)
    return ok and a or nil
end

local viewHooked = setmetatable({}, { __mode = "k" })
local function ViewShown(view)
    if C_Timer and C_Timer.After then
        C_Timer.After(0, ns.Guard(function() if ns.On() then ns.Screen.W.Walk(view) end end))
    end
end
local function HookViews()
    local win = rawget(_G, WINDOW)
    if type(win) ~= "table" then return end
    for _, c in ipairs(U.Children(win)) do
        if type(c) == "table" and not viewHooked[c] and Ask(c, "GetName") == nil and Ask(c, "GetObjectType") == "Frame" then
            viewHooked[c] = U.HookScript(c, "OnShow", ns.Guard(function(self) ViewShown(self) end)) and true or false
        end
    end
end
local viewsLater = false
function V.Later()                               -- a frame made on its window: its views hooked on the next frame
    if viewsLater or not (C_Timer and C_Timer.After) then return end
    viewsLater = true
    C_Timer.After(0, ns.Guard(function() viewsLater = false HookViews() end))
end

local under = setmetatable({}, { __mode = "k" })  -- frame -> its hooked view
local textLater = setmetatable({}, { __mode = "k" })
local function ViewOf(f)
    local v = under[f]
    if v then return v end
    local p = f
    for _ = 1, DEPTH do
        if viewHooked[p] then under[f] = p return p end
        p = Ask(p, "GetParent")
        if type(p) ~= "table" then return nil end
    end
    return nil
end
local function NewText(f)
    if type(f) ~= "table" or not ns.On() then return end
    local win = rawget(_G, WINDOW)
    if type(win) ~= "table" or not Ask(win, "IsVisible") then return end
    local view = ViewOf(f)
    if not view or textLater[view] or not Ask(view, "IsVisible") then return end
    textLater[view] = true
    ViewShown(view)
    if C_Timer and C_Timer.After then C_Timer.After(0, function() textLater[view] = nil end) end
end

-- On (install and each sync while on): its views hooked; the new-text hook once (it leaves at once while off).
local fontHook = false
function V.Hook()
    if not ns.On() then return end
    HookViews()
    if not fontHook then fontHook = U.OnNewFontString(ns.Guard(NewText)) end
end
