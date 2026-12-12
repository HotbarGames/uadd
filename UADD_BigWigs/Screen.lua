-- UADD - BigWigs: named windows of its own, walked by the core walker (U.Walk): each text of theirs that is a whole
-- text of ours shows our Ukrainian, in UADD's Cyrillic font; off and the hold key give the English back where ours
-- still shows (lesson 23).
--   * On WoW Forever BigWigs names no window with text: its fight frames are nameless (Swap.lua), its options windows
--     are AceGUI's (Gui.lua), its only named frames are tooltips (Chat.lua) and a key-bind button with no text. So
--     the list below is empty today; a named window a later version adds goes in ROOTS.
--   * The player's own text is never changed: the walker skips text boxes and any text that already has Cyrillic.
-- Any error leaves the English as it was (U.Walk runs each hook under a pcall that reports and counts).

local _, ns = ...
local U = UADD

local S = {}
ns.Screen = S

local ROOTS = {}
-- Tooltips are Chat.lua's (U.TipLines); the options' own tooltip is Gui.lua's.
local SKIP = { BigWigsTooltip = true, BigWigsOptionsTooltip = true, LibDBIconTooltip = true }

local function Roots()
    local list = {}
    for _, name in ipairs(ROOTS) do
        local f = rawget(_G, name)
        if type(f) == "table" then list[#list + 1] = f end
    end
    return list
end

local W = U.Walk({
    key = "bw",
    title = "BigWigs",
    On = function() return ns.On() end,
    Wanted = function() return ns.WordsWanted() end,
    roots = Roots,
    skip = SKIP,
    Lookup = function(en) return ns.Words.Translate(en) end,
    font = true,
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
