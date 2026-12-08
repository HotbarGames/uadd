-- City districts on the journal's quest arrow (journal 3.0.3: Data/ArrowNpcIds.lua, CITY_DISTRICTS). In a capital the
-- arrow's route line names the district of the NPC it points at: Systems/MapMarkers.lua, Way.District, reads
-- CITY_DISTRICT_NAMES[english][FDJ.GetLanguage()] and falls back to the English. That table has no ukUA, so the line
-- stayed English. A district is a game name (lesson 9): Content.PlaceNames feeds it to Names.lua as a "zones" name,
-- asked through U.UALL routes (Ask.lua: ClassicUA first, then UALL Forever; lessons 20, 25).
-- Each district's table gets a metatable whose ukUA is ours. The journal asks ukUA only while the module is active
-- (Language.lua GetLanguage: held gives enUS, off gives the journal's own), and we answer only then too. pairs() never
-- sees it, so the journal's own subzone compare (Way.UCQuarterHere) is as it was. Our word only whole: Cyrillic, no
-- Latin letter (lesson 78), drawn in our file with no letter lost (U.CharFix); else the English. Each answer is kept
-- per Names version, so a name that comes later is used at the arrow's next redraw (it redraws itself), and nothing
-- not found is kept past it (lesson 34). An error: English, reported (lesson 19). Off: the metatables go, only ours.
local _, ns = ...
local D = {}
ns.Districts = D

local function Journal() return rawget(_G, "ForeverDungeonJournal_NS") end

-- The districts' English names, from the journal's data (read only), sorted.
function D.Names()
    local out, seen = {}, {}
    local fdj = Journal()
    local lists = type(fdj) == "table" and rawget(fdj, "CITY_DISTRICTS")
    for _, list in pairs(type(lists) == "table" and lists or {}) do
        for _, en in pairs(type(list) == "table" and list or {}) do
            if type(en) == "string" and en ~= "" and not seen[en] then
                seen[en] = true
                out[#out + 1] = en
            end
        end
    end
    table.sort(out)
    return out
end

local memo, memoAt = {}, nil

-- Our word for a district, whole and drawable, or nil (the English stays).
local function Word(en)
    local N = ns.Names
    if memoAt ~= N.version then memo, memoAt = {}, N.version end
    if memo[en] == nil then
        local uk = N.Zones()[en]
        if type(uk) ~= "string" or uk:find("%a") or not uk:find("[\208\209]") then
            uk = false
        else
            local CF = UADD.CharFix
            if CF and CF.Need(uk) then
                local fixed, _, uses = CF.Fix(uk, CF.CYR, true)
                for _, use in ipairs(type(uses) == "table" and uses or {}) do
                    if use[2] == "keep" then fixed = false end     -- a letter our file lacks: English
                end
                uk = type(fixed) == "string" and fixed ~= "" and fixed or false
            end
        end
        memo[en] = uk
    end
    return memo[en] or nil
end

local english = setmetatable({}, { __mode = "k" })   -- a district's table -> its English
local META = {}
function META.__index(t, k)
    if k ~= ns.Lang.LOCALE or not ns.Lang.Active() then return nil end
    local ok, res = pcall(Word, english[t])
    if ok then return res end
    res = tostring(res)
    pcall(UADD.ReportError, res)
    pcall(UADD.Fault, "dj", res)
    return nil
end
D.META = META

function D.Install(fdj)
    local names = type(fdj) == "table" and rawget(fdj, "CITY_DISTRICT_NAMES")
    for en, t in pairs(type(names) == "table" and names or {}) do
        if type(en) == "string" and type(t) == "table" and getmetatable(t) == nil then
            english[t] = en
            setmetatable(t, META)
        end
    end
end

function D.Uninstall(fdj)
    local names = type(fdj) == "table" and rawget(fdj, "CITY_DISTRICT_NAMES")
    for _, t in pairs(type(names) == "table" and names or {}) do
        if type(t) == "table" and getmetatable(t) == META then setmetatable(t, nil) end
    end
    memo, memoAt = {}, nil
end
