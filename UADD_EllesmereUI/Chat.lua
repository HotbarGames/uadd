-- UADD - EllesmereUI: its tooltip lines that do not go through its own translation calls (Engine.lua).
--   * Tooltips: U.TipLines on GameTooltip. A line is tried only when its whole text is a key of ours (Words.Maybe, a
--     hash: lesson 12), and only when one of its folders wrote it (the stack).
--   * Its chat lines go through its own print (EllesmereUI/EllesmereUI.lua:1066, straight to the chat window, not the
--     game's print), so the shared print hook never sees them: they stay English for now (the hand-off's "later").
--   * It has no game popups (StaticPopupDialogs); its own popups go through its translation calls.
-- Any error leaves the English as it was.

local _, ns = ...
local U = UADD

local C = {}
ns.Chat = C

local KEY = "eui"
local FROM = "AddOns[/\\]EllesmereUI"            -- the parent and each child folder
local W = ns.Words

local tips = U.TipLines({
    tips = { "GameTooltip" }, from = FROM, words = W, wanted = function() return ns.WordsWanted() end, missed = KEY,
    memo = W,                                     -- W.Maybe reads only the text and ns.EUI: kept by text (lesson 53)
})

function C.Install()
    if not ns.On() then return end
    U.SafeCall(tips.Install)
end
function C.Sync() end
function C.Remove()
    U.SafeCall(tips.Restore)
end

function C.Prints() return 0 end
function C.Tips() return tips.Count() end
