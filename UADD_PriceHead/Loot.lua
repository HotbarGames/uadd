-- UADD - PriceHead: the price it adds after the game's own loot line in chat ("... 3g 28s auction", its Loot.lua,
-- 0.32.0). It does so in a filter of the loot messages, for each chat window; ours is one more filter, put in after it, so
-- it sees the finished line. Only the last word of that price is changed, and only in a line the game says in Ukrainian
-- (UALL Forever, ClassicUA); the game's part and the item's name stay as they came. No field of a chat window is touched, so it works in an instance too. A secret line (lesson 35:
-- U.Plain first), a line with no price, or an error: the line goes on as it was. A printed line stays as printed.

local _, ns = ...
local U = UADD

local L = {}
ns.Loot = L

local EVENT = "CHAT_MSG_LOOT"
local count, on = 0, false

local function Line(frame, msg)
    local s = U.Plain(msg)
    if not s or not ns.WordsWanted() then return nil end
    local uk = ns.WindowWords.Tail(s)
    return uk and U.ChatDraws(frame, uk) and uk or nil
end

local function Filter(frame, _, msg, ...)
    local ok, uk = U.SafeCall(Line, frame, msg)
    if ok and type(uk) == "string" then
        count = count + 1
        return false, uk, ...
    end
    return false
end
L.Filter = Filter                                  -- for the checks

local function Game(name)                          -- the client's own function, by its newer or its older name
    local util = rawget(_G, "ChatFrameUtil")
    local fn = type(util) == "table" and util[name .. "MessageEventFilter"]
    return fn or rawget(_G, "ChatFrame_" .. name .. "MessageEventFilter")
end

-- PriceHead puts its filter in at login; asked again after that (Module.lua Begin), ours comes out and goes in last.
function L.Install()
    if not ns.On() then return end
    L.Remove()
    local add = Game("Add")
    if type(add) ~= "function" then return end
    add(EVENT, Filter)
    on = true
end
function L.Remove()
    local remove = on and Game("Remove")
    on = false
    if type(remove) == "function" then remove(EVENT, Filter) end
end
function L.Count() return count end
