-- H2, part 10: step 22 (2026-12-03, /uadd missed: game names still English in its tooltips; the names core).
-- Run after flow_rts_mod9.lua.
-- 22: tooltip lines with a game name, read through the names core (UADD/Names.lua, U.NameText, whole names):
--     a gear bar's worn line whose next item has a suffix ("<name> of <suffix>", asked whole); an item whose answer
--     has Latin left, and an unknown one: the whole line English (lessons 6, 68); a path's first and last trip and a
--     scrub point (a level and the map's date); a path's "<zone> to <zone>" line, one side unknown: English, one side
--     not ready: English, no miss, nothing kept, ours on the next ask (lesson 34). Each passes the tooltip gate
--     (W.Maybe, lesson 12). Mutants "tipsleveldate", "tipsroute", "gateleveldate", "gateroute", "routewait",
--     "itemlatin" (flow_rts_mod10.py).
-- The addon's English templates come from the pin at run time (R.NAMES, flow_rts_mod10.py); every name is made up,
-- answered by stubbed routes (lesson 20).
local H = HARNESS
local R = H.rtsmod
local U = UADD
local ns = H.ns.UADD_RoadToSixty
local Res = R._.Res

local ZONE = { Zorpvale = "Зорпова долина", Glimmerdeep = "Мерехтлива глибина" }
local ITEM = { ["Zorp Hood of the Owl"] = "Зорповий каптур сови", ["Zorp Boots of Wrath"] = "Зорпові чоботи Wrath" }
local WAIT = {}
local function Zone(en) if WAIT[en] then return nil, true end return ZONE[en] end
local function Item(en) if WAIT[en] then return nil, true end return ITEM[en] end
local function Ours(s) return type(s) == "string" and s:find("[\208\209]") ~= nil and not s:find("%a") end
local function Has(s, part) return type(s) == "string" and s:find(part, 1, true) ~= nil end

local function Run(out, P)
    local W = ns.Words
    local date = R.DATES[11]
    local dateUk = U.DateUk(date)
    local when = P.when:format(32)

    -- a worn line: the next item asked whole (a suffix item); Latin left or unknown: English
    local worn = P.worn:format(when, "Zorp Hood of the Owl")
    local a = W.Translate(worn)
    local latin = W.Translate(P.worn:format(when, "Zorp Boots of Wrath"))
    local unknown = W.Translate(P.worn:format(when, "Zorp Ring of the Void"))
    Res(out, "worn line: a suffix item whole through the core; Latin left or unknown: English",
        W.Maybe(worn) and Ours(a) and Has(a, ITEM["Zorp Hood of the Owl"]) and Has(a, "32") and latin == nil
        and unknown == nil, table.concat({ tostring(a), tostring(latin), tostring(unknown) }, " || "))

    -- a level and the map's date: the path's first and last trip, a scrub point; no date there: English
    local got, bad = {}, {}
    for _, k in ipairs({ "first", "last", "leveldate" }) do
        local line = P[k]:format(20, date)
        local uk = W.Translate(line)
        got[#got + 1] = tostring(uk)
        if not (W.Maybe(line) and Ours(uk) and Has(uk, "20") and Has(uk, dateUk)) then bad[#bad + 1] = k end
    end
    local nodate = W.Translate(P.first:format(20, "wobbly gizmo"))
    Res(out, "a level and the map's date (first, last, scrub point): ours; no date: English",
        #bad == 0 and nodate == nil and dateUk ~= nil, table.concat(got, " || ") .. " | bad: " .. table.concat(bad, ","))

    -- "<zone> to <zone>": both ours; one unknown: English; one not ready: English, waited, ours on the next ask
    local route = P.route:format("Zorpvale", "Glimmerdeep")
    local r1 = W.Translate(route)
    local r2 = W.Translate(P.route:format("Zorpvale", "Nowhere Glade"))
    -- (a zone never asked before: the core keeps a real answer by text, never a wait)
    WAIT["Slowmire"] = true
    local wline = P.route:format("Slowmire", "Zorpvale")
    local r3 = W.Translate(wline)
    local waited = W.Waited()
    WAIT["Slowmire"], ZONE["Slowmire"] = nil, "Повільна драговина"
    local r4 = W.Translate(wline)
    ZONE["Slowmire"] = nil
    Res(out, "a path's '<zone> to <zone>': ours; one unknown: English; one not ready: English, no miss, ours next",
        W.Maybe(route) and r1 == ZONE.Zorpvale .. " - " .. ZONE.Glimmerdeep and r2 == nil and r3 == nil and waited
        and r4 == "Повільна драговина - " .. ZONE.Zorpvale,
        table.concat({ tostring(r1), tostring(r2), tostring(r3), tostring(waited), tostring(r4) }, " || "))
end

R[22] = function()
    local out = {}
    local P = R.NAMES
    if type(P) ~= "table" or type(R.DATES) ~= "table" then
        return Res(out, "tooltip game names", nil, "SKIP: the addon's pieces not readable " .. tostring(R.NAMESwhy or R.ENwhy))
    end
    local UA = UADD.UALL
    local oldZ, oldI, oldA = UA.Zone, UA.Item, UA.IsAvailable
    UA.IsAvailable = function() return true end   -- a source is on: its "not now" is a real wait
    UA.Zone, UA.Item = Zone, Item
    ns.Words.Forget()
    local ok, err = pcall(Run, out, P)
    UA.Zone, UA.Item, UA.IsAvailable = oldZ, oldI, oldA
    ns.Words.Forget()
    if not ok then Res(out, "step 22 ran", false, err) end
    return out
end
