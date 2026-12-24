-- UADD - Wuber: a font with Cyrillic. Wuber's own font (Inter) has none; its theme has a switch for the game's Arial
-- Narrow (T.poppins = false, as on a Russian client), so that switch is used and nothing is set by hand. The three
-- questions it asks in the game's own popup go through the core (U.Popups).

local _, ns = ...
local U = UADD
local KEY = "wub"

local type, pcall = type, pcall

local taken, was = false, nil             -- the switch is ours now; what it was before

local function Theme()
    local T = ns.W and ns.W.Theme
    return type(T) == "table" and T or nil
end

local function Drawn(T)
    if type(T.RefreshText) == "function" then pcall(T.RefreshText) end
end

-- Before any word of ours is drawn.
function ns.FontsIn()
    local T = Theme()
    if not T or taken then return end
    taken, was = true, T.poppins
    if was ~= false then
        T.poppins = false
        Drawn(T)
    end
end

-- After the last word of ours is gone (the font follows the text).
function ns.FontsOut()
    local T = Theme()
    if not T or not taken then return end
    taken = false
    if was ~= false and T.poppins == false then
        T.poppins = was
        Drawn(T)
    end
end

-- The warning before public invites gets its size by a font file of the game's popup font, which has no Cyrillic, and
-- the core would then keep that as the popup's own font. With nothing noted about the font Wuber leaves it alone:
-- the core's Cyrillic font goes on the popup's real one, and the real one comes back when it hides.
local function PlacePopup(orig, pop)
    if ns.state.on and type(pop) == "table" and type(pop.wuberPublicOrig) ~= "table" then
        local num = ns.W.Num
        pop.wuberPublicOrig = { scale = num(pop.GetScale and pop:GetScale()), alpha = num(pop.GetAlpha and pop:GetAlpha()) }
    end
    return true, orig(pop)
end

local registered = false
function ns.PopupsIn()
    local DR = ns.W.Drive
    if type(DR) == "table" then ns.Field(DR, "PlacePublicWarning", PlacePopup) end
    if type(U.Popups) ~= "table" then return end
    if not registered then
        registered = true
        local names = { WUBER_CLOSE_RIDERS = true }       -- UI/Driver/State.lua (CLOSE_ASK)
        for _, f in ipairs({ "PUBLIC_POPUP", "ALERT_POPUP" }) do
            if type(DR) == "table" and type(DR[f]) == "string" then names[DR[f]] = true end
        end
        U.Popups.Register(KEY, { names = names, wanted = ns.Wanted, english = ns.English, text = ns.Ukrainian })
    end
    U.Popups.Sync(KEY)
end

function ns.PopupsAgain()
    if registered then U.Popups.Sync(KEY) end
end

function ns.PopupsOut()
    if registered then U.Popups.Off(KEY) end
end
