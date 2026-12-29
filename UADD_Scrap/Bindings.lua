-- UADD - Scrap: the names of its key bindings in the game's Key Bindings window. Scrap2 writes them as globals
-- (BINDING_NAME_SCRAP_*) when it starts; the game's window reads them each time it shows, and no walk of ours
-- reaches that window. So these few globals are the one place we write (as in UADD_Baganator/Bindings.lua), guarded:
--   * ours goes in only over its English, which is kept to put back: off and the hold key give it back only while
--     ours still stands there (lesson 23);
--   * Scrap2 never reads these globals back, so the swap changes no logic.
-- Its own tags' names are in some of them (Tags.lua); the player's tags have no binding.
-- Any error leaves the English as it was.

local _, ns = ...
local U = UADD

local B = {}
ns.Bindings = B

local FIXED = { "PICKER", "WINDOW", "DESTROY_ONE" }
local TAG_IDS = { 0, 5, 10, 15, 20, 25, 30, 35 }     -- the tags Scrap2 ships (main/api/settings.lua)
local NAMES = {}
for _, id in ipairs(FIXED) do NAMES[#NAMES + 1] = "BINDING_NAME_SCRAP_" .. id end
for _, id in ipairs(TAG_IDS) do NAMES[#NAMES + 1] = "BINDING_NAME_SCRAP_TAG_" .. id end
local put = {}                                   -- global name -> { English, ours } that went in

local function One(g, want)
    local cur = rawget(_G, g)
    if type(cur) ~= "string" then return end
    local rec = put[g]
    if not want then
        if rec and cur == rec[2] then _G[g] = rec[1] end
        return
    end
    if rec and cur == rec[2] then return end
    local uk = ns.Words.Translate(cur)
    if type(uk) == "string" and uk ~= cur then
        put[g] = { cur, uk }
        _G[g] = uk
    end
end

-- Ours while wanted; the English back otherwise. Each name under its own pcall.
function B.Set(want)
    for _, g in ipairs(NAMES) do
        local ok, err = pcall(One, g, want and true or false)
        if not ok then
            pcall(U.ReportError, tostring(err))
            if U.Fault then pcall(U.Fault, "scrap", tostring(err)) end
        end
    end
end

-- The English of a name that is ours now, or nil.
function B.English(uk)
    for g, rec in pairs(put) do
        if rec[2] == uk and rawget(_G, g) == uk then return rec[1] end
    end
    return nil
end

function B.Count() local n = 0 for _ in pairs(put) do n = n + 1 end return n end
