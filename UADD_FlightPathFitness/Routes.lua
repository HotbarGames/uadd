-- UADD - Flight Path Fitness: its routes, "<start> -> <end>", each end a taxi name of the game ("Place, Zone").
-- The addon builds the route from the game's taxi names (English on Forever) and keeps it as a saved key: the data
-- is never touched, only what is drawn (lesson 14).
--   * Each end: the place and the zone, each through UADD.UALL's Zone route (ClassicUA first, then UALL Forever:
--     lessons 9, 20, 25); a place UALL knows only with "The " in front is asked so too (UADD_OneForAll/Cards.lua
--     Stop); else the whole taxi name. A name no source knows: nil.
--   * The addon's own word for an end it does not know: «Невідомо».
--   * Any end without a Ukrainian name: the whole line stays English (lesson 6, no half lines).
--   * An answer with an English word left in it is no answer (Whole): that end is unknown.
-- Asked, never written. A miss is never kept (a source may load later); a hit is kept, a few hundred at most, while
-- the name sources stay the same (Sig).

local _, ns = ...
local U = UADD
local find, sub = string.find, string.sub

local R = {}
ns.Routes = R

local CYR = "[\208-\210]"
local ARROW = " -> "
local UNKNOWN, UNKNOWN_UK = "Unknown", "Невідомо"
local THE = "The "
local NAME = "^%u[%a' %-]*%a$"                    -- one place or zone name: no digits, marks or edge spaces

local function Asked()
    local P = ns.Words and ns.Words.P
    if type(P) == "table" then P.asked = true end -- a game name: Words.lua keeps no miss of this line
end

-- An English word left in an answer (the core's test, U.HasLatin as UADD/Place.lua uses it; any Latin letter if absent).
local function Latin(s)
    if type(U.HasLatin) == "function" then return U.HasLatin(s) end
    return find(s, "%a") ~= nil
end

-- A source's answer counts only when it is whole Ukrainian: Cyrillic, no codes, no English word left ("<Ukrainian>,
-- Zone-in-English" is a half: that half is unknown, so the whole line stays English, lesson 6).
local function Whole(uk, p)
    if type(uk) ~= "string" or uk == p or not find(uk, CYR) or find(uk, "|", 1, true) then return nil end
    if Latin(uk) then return nil end
    return uk
end

local function Zone(p)
    if type(p) ~= "string" or #p == 0 or #p > 60 or not find(p, NAME) then return nil end
    Asked()
    local route = U.UALL and U.UALL.Zone
    if type(route) ~= "function" then return nil end
    local ok, uk = pcall(route, p)
    return ok and Whole(uk, p) or nil
end

local function Text(p)
    local route = U.UALL and U.UALL.Text
    if type(route) ~= "function" then return nil end
    local ok, uk = pcall(route, p)
    return ok and Whole(uk, p) or nil
end

local function Stop(p)
    local uk = Zone(p)
    if uk or sub(p, 1, #THE) == THE or #p > 50 or not find(p, NAME) then return uk end
    return Zone(THE .. p) or Text(THE .. p)
end

-- One taxi name: "Place, Zone" (both known), else the whole name; one name with no comma: the zone route.
local function Place(x)
    if type(x) ~= "string" or x == "" or #x > 100 then return nil end
    local c = find(x, ", ", 1, true)
    if not c then return Stop(x) end
    if find(x, ", ", c + 2, true) then return nil end
    local a, b = Stop(sub(x, 1, c - 1)), Zone(sub(x, c + 2))
    if a and b then return a .. ", " .. b end
    return Zone(x)
end

-- The kept hits belong to the name sources of now (lesson 40): ClassicUA's signature (U.UALL.ProviderSig), UALL Forever
-- on or off, ClassicUA settled. A change (a source loads late, is turned on or off) forgets them, no /reload needed.
local kept, nkept, ksig = {}, 0, nil
local function Sig()
    local A = U.UALL
    if type(A) ~= "table" then return "" end
    local ok, s = pcall(function()
        return tostring(A.ProviderSig and A.ProviderSig()) .. "|" .. tostring(A.UallfAvailable and A.UallfAvailable())
            .. "|" .. tostring(A.cua and A.cua.Settled and A.cua.Settled())
    end)
    return ok and s or "?"
end
local function Fresh()
    local s = Sig()
    if s ~= ksig then kept, nkept, ksig = {}, 0, s end
end

local function Keep(s, uk)
    if nkept >= 300 then kept, nkept = {}, 0 end
    if kept[s] == nil then nkept = nkept + 1 end
    kept[s] = uk
    return uk
end

local function End(x)
    if x == UNKNOWN then return UNKNOWN_UK end
    return Place(x)
end

-- A whole route "<start> -> <end>": the whole Ukrainian line, or nil (any end unknown: nil).
function R.Line(text)
    local s = U.Plain(text)
    if not s or s == "" or #s > 210 or find(s, CYR) then return nil end
    Fresh()                                          -- the name sources changed: the kept hits go
    local hit = kept[s]
    if hit then return hit end
    local c = find(s, ARROW, 1, true)
    if not c or find(s, ARROW, c + #ARROW, true) then return nil end
    local a = End(sub(s, 1, c - 1))
    if not a then return nil end
    local b = End(sub(s, c + #ARROW))
    if not b then return nil end
    return Keep(s, a .. ARROW .. b)
end

-- One taxi name alone (the start point line): ours or nil. The addon's "Unknown" here is not a taxi name: nil.
function R.Place(text)
    local s = U.Plain(text)
    if not s or s == "" or find(s, CYR) then return nil end
    Fresh()
    local hit = kept[s]
    if hit then return hit end
    local uk = Place(s)
    return uk and Keep(s, uk) or nil
end

function R.Forget() kept, nkept = {}, 0 end
R.UNKNOWN = UNKNOWN_UK
