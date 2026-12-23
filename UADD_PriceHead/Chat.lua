-- UADD - PriceHead: the lines it prints, through the shared print handler (U.PrintHook, UADD/Print.lua; off in an
-- instance, lesson 35). A line with its name in its colour is its own; one with no name (it starts with a space) is
-- changed only when its files printed it (the stack), asked last. ChatWords.lua has the words; a line with a piece we
-- do not know stays English (its log, its error line). Any error leaves the English as it was.

local _, ns = ...
local U = UADD

local C = {}
ns.Chat = C

local PRINTER = "AddOns[/\\]PriceHead[/\\]"
local W, Words = ns.Words, ns.ChatWords

local function Line(text)
    local s = U.Plain(text)                      -- first, before any string op (lesson 35)
    if not s or not Words.May(s) or not ns.WordsWanted() then return nil end
    local uk = W.Translate(s)
    if not uk or not (Words.Branded(s) or U.CalledFrom(PRINTER)) then return nil end
    return uk
end
local prints = U.PrintHook({ line = Line })

function C.Install()
    if not ns.On() then return end
    U.SafeCall(prints.Start)
end
function C.Remove()
    U.SafeCall(prints.Stop)
end

function C.Prints() return prints.Count() end
C.Line = Line                                    -- for the checks
