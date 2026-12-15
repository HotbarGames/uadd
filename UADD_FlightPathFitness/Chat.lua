-- UADD - Flight Path Fitness: its prints and its minimap button's tooltip, each through a core helper.
--   * Prints: U.PrintHook (off in an instance, lesson 35). Cheap gate first (lesson 12): its own line starts with
--     "FPF", its green colour code or its name, and opens a burst (same frame, bounded) for the plain lines it prints
--     right after (its slash lists). A line is ours whole (Words.Maybe, then Translate) or as one of its glued shapes
--     (T1-T21, hand-off map D): each `..` piece is a row keyed by the hash of its English (here only hashes and
--     lengths). Slots: a number, a date; a route or taxi name through Routes.lua; a key word as our display word
--     (decision 4); the player's own text as typed, known by its saved table (decision 7: the 4 default workouts
--     are ours). One piece or slot without ours: the whole line stays English (lessons 6, 7).
--   * Tooltip: U.TipLines on GameTooltip (filled on enter only), its files only (the stack), memo (lesson 53); at
--     off and the hold key a shown line gets its English back first (lesson 88).
-- The brand ("Flight Path Fitness", "FPF") stays as it is (decision 2). Any error leaves the English as it was.

local _, ns = ...
local U = UADD
local sub, find, match, byte = string.sub, string.find, string.match, string.byte

local C = {}
ns.Chat = C

local KEY = "fpf"
local FROM = "AddOns[/\\]FlightPathFitness[/\\]"
local GREEN, BRAND = "|cff33ff99", "Flight Path Fitness"
local BURST, NUM = 400, "^%d+%.?%d*$"
local STAMP = "^%d%d%d%d%-%d%d%-%d%d %d%d:%d%d:%d%d$"

local W = ns.Words
local T = ns.FPF

-- Its pieces: { hash of the English, its length in bytes } (tools/hashtext.py djb2 = U.Hash).
local K = {
    WORKOUT = { "b5a84c16", 13 }, START = { "76b54b2b", 21 }, ROUTE = { "5b34644a", 11 },                       -- T1-T3
    EST = { "c4e3efd3", 23 }, MIN = { "0a7fa289", 5 }, SECDOT = { "0a82da6e", 5 }, CL1 = { "5b211092", 15 }, -- T4
    CL2 = { "757b643e", 26 }, ENDED = { "a7478e69", 39 }, SECSR = { "22b6cd30", 11 },                           -- T4, T5
    OWN = { "9bef8afc", 32 }, SAID = { "1235cc8a", 20 }, SAID2 = { "bed350dc", 38 }, FIRST = { "702a8d90", 31 }, -- T6, T7
    FPF = { "0d1ec31b", 5 }, ENABLED = { "26667f90", 8 }, DISABLED = { "4802e3dd", 9 }, ALLEX = { "ec99b3d7", 14 }, -- T8
    EX = { "3584449e", 11 }, SAVED = { "56fabfca", 38 }, DELETED = { "faf23d05", 29 }, BACKUP = { "e34af706", 23 }, -- T8-T11
    DIFFSET = { "45f9137d", 23 }, EQSET = { "bab3ce41", 33 }, DIFF = { "d6ae20b2", 12 }, EQ = { "7d0f7a57", 11 }, -- T12-T15
    SHORT = { "f8bc48bd", 18 }, MEDIUM = { "bfc615fa", 21 }, LONG = { "204b1599", 20 }, XLONG = { "506eb02d", 23 }, -- T16-T19
    UPDATED = { "f404c064", 21 }, SECS = { "8b2e7194", 8 },                                                     -- T20, T21
}
-- Key words by hash (fpf_rules.WORDS): which a slot may hold.
local DEFAULTS = { ["75ce8cc3"] = 1, ["8d5cb21d"] = 1, ["7cd7637f"] = 1, ["a3005ef1"] = 1 }      -- the 4 default workouts
local DIFFS = { ["438e590f"] = 1, ["72eecfa0"] = 1, ["2cbeb5fb"] = 1 }
local EQUIP = { ["7c9b47f5"] = 1, ["1f1b031f"] = 1, ["7c9477da"] = 1, ["0b885dde"] = 1 }
local CATS = { ["ae46d79b"] = 1, ["d155909e"] = 1, ["7c95404e"] = 1, ["f5e93e77"] = 1, ["607de70e"] = 1, ["65a8ac8b"] = 1 }
local SETS = { ["105af0d5"] = 1, ["0d7da046"] = 1, ["7c9a2f35"] = 1, ["98676519"] = 1 }

-- ── Pieces and slots ─────────────────────────────────────────────────────────────────────────

local function UA(h)
    local v = h and T["Code." .. h]
    return type(v) == "string" and v ~= "" and v or nil
end
local function Ua(k) return UA(K[k][1]) end
local function Is(s, k) return #s == K[k][2] and U.Hash(s) == K[k][1] end
local function Head(s, k)                                   -- the piece at the start: the rest after it
    local p = K[k]
    if #s >= p[2] and U.Hash(sub(s, 1, p[2])) == p[1] then return sub(s, p[2] + 1) end
end
local function Tail(s, k)                                   -- the piece at the end: the text before it
    local p = K[k]
    if #s >= p[2] and U.Hash(sub(s, -p[2])) == p[1] then return sub(s, 1, #s - p[2]) end
end
local function Join(...)
    local n, t = select("#", ...), { ... }
    for i = 1, n do if type(t[i]) ~= "string" then return nil end end
    return table.concat(t, "", 1, n)
end

local function Ask(what, x)                                 -- Routes.lua (module-A), guarded: nil when it is not there
    local R = ns.Routes
    local fn = type(R) == "table" and R[what]
    if type(fn) ~= "function" then return nil end
    local ok, uk = pcall(fn, x)
    return ok and type(uk) == "string" and uk or nil
end
local function Route(x) return Ask("Line", x) end
local function Place(x) return Ask("Place", x) end

-- A key word the addon shows raw: our display word when it is one of the set (the data stays English, decision 4).
local function Key(x, set)
    if type(x) ~= "string" or #x > 20 or not find(x, "^[%a_]+$") then return nil end
    local h = U.Hash(x)
    return set[h] and UA(h) or nil
end

local function Saved(field)
    local db = rawget(_G, "FlightPathFitnessDB")
    local t = type(db) == "table" and rawget(db, field)
    return type(t) == "table" and t or nil
end
local function OneLine(x) return type(x) == "string" and x ~= "" and not find(x, "\n", 1, true) end
local function Has(t, x, field)                             -- x is a value (or its field) in a saved table
    if type(t) ~= "table" then return false end
    for _, v in pairs(t) do
        if (field and type(v) == "table" and rawget(v, field) or v) == x then return true end
    end
    return false
end

-- A workout text it printed from its saved settings: a default is ours, the player's own stays as typed.
local function Workout(x)
    if not OneLine(x) or not Has(Saved("workouts"), x) then return nil end
    local h = U.Hash(x)
    if DEFAULTS[h] then return UA(h) end
    return x
end
-- A custom exercise's name, as the player typed it (known by its saved table).
local function Custom(x)
    local lib = Saved("exerciseLibrary")
    return OneLine(x) and lib and Has(rawget(lib, "customExercises"), x, "name") and x or nil
end
-- The deleted one (T10): gone from its table by the time it prints, so its name (or id) alone, one line.
local function Gone(x) return OneLine(x) and x or nil end

-- ── The shapes (map D) ───────────────────────────────────────────────────────────────────────

local function Dot(r, last)                                 -- the rest before its last mark, or nil
    if not r or last == "" then return r end
    if sub(r, -#last) == last then return sub(r, 1, -#last - 1) end
end

local function Estimate(r)                                  -- T4: minutes, seconds, an optional label
    local m, a = match(r, "^(%d+)(.*)$")
    a = a and Head(a, "MIN")
    local s, b = match(a or "", "^(%d+%.?%d*)(.*)$")
    b = b and Head(b, "SECDOT")
    if not (m and s and b) then return nil end
    local lab = ""
    if b ~= "" then lab = (Is(b, "CL1") and Ua("CL1")) or (Is(b, "CL2") and Ua("CL2")) or nil end
    return Join(Ua("EST"), m, Ua("MIN"), s, Ua("SECDOT"), lab)
end

local function Own(r)                                       -- T6: a route, the Classic time
    local w = Tail(r, "SAID2")
    local n = w and match(w, "(%d+%.?%d*)$")
    local route = n and Tail(sub(w, 1, #w - #n), "SAID")
    return route and Join(Ua("OWN"), Route(route), Ua("SAID"), n, Ua("SAID2")) or nil
end

local function Toggle(r)                                    -- T8: enabled or disabled, all or one category
    local k, w = "ENABLED", Head(r, "ENABLED")
    if not w then k, w = "DISABLED", Head(r, "DISABLED") end
    if not w then return nil end
    if Is(w, "ALLEX") then return Join(Ua(k), Ua("ALLEX")) end
    local c = Tail(w, "EX")
    return c and Join(Ua(k), Key((c:gsub(" ", "_")), CATS), Ua("EX")) or nil
end

local function Updated(r)                                   -- T20: a flight length key, the player's workout
    local set, rest = match(r, "^(%a+)(.*)$")
    local w = rest and Head(rest, "UPDATED")
    return w and Join(Key(set, SETS), Ua("UPDATED"), Workout(w)) or nil
end

local function RouteTime(r)                                 -- T21: "<route>: <n>" before its unit
    local n = match(r, ": (%d+%.?%d*)$")
    return n and Join(Route(sub(r, 1, #r - #n - 2)), ": ", n, Ua("SECS")) or nil
end

local function Stamp(x) return x and find(x, STAMP) and x or nil end
local function Ended(r) local n = Tail(r, "SECSR") return n and find(n, NUM) and Join(n, Ua("SECSR")) end
local function Diff(x) return Key(x, DIFFS) end
local function Equip(x) return Key(x, EQUIP) end
-- { its first piece, what fills the rest, the end it must have } in this order (a longer head before "FPF: ").
local SHAPES = {
    { "WORKOUT", Workout, "." }, { "START", Place }, { "ROUTE", Route }, { "EST", Estimate }, { "ENDED", Ended }, -- T1-T5
    { "OWN", Own }, { "FIRST", Route, "!" }, { "SAVED", Custom, "|r" }, { "DELETED", Gone, "." },         -- T6, T7, T9, T10
    { "BACKUP", Stamp, "." }, { "DIFFSET", Diff, "." }, { "EQSET", Equip, "." }, { "DIFF", Diff }, { "EQ", Equip }, -- T11-T15
    { "SHORT", Workout }, { "MEDIUM", Workout }, { "LONG", Workout }, { "XLONG", Workout },           -- T16-T19
}

local function Shape(s)
    for _, sh in ipairs(SHAPES) do
        local r = Head(s, sh[1])
        if r then
            local last = sh[3] or ""
            local x = Dot(r, last)
            if not x then return nil end
            local ok, body = pcall(sh[2], x)
            if not ok or type(body) ~= "string" then return nil end
            if sh[1] == "EST" or sh[1] == "OWN" then return body end   -- these build the whole line
            return Join(Ua(sh[1]), body, last)
        end
    end
    local r = Head(s, "FPF")                                -- T8, T20: the brand prefix stays (decision 2)
    if r then
        local uk = Toggle(r) or Updated(r)
        return uk and (sub(s, 1, K.FPF[2]) .. uk) or nil
    end
    r = Tail(s, "SECS")                                     -- T21
    return r and RouteTime(r) or nil
end

-- ── Prints ───────────────────────────────────────────────────────────────────────────────────

local burstAt, burstN = nil, 0
local function Now()
    local fn = rawget(_G, "GetTime")
    return type(fn) == "function" and fn() or 0
end

local function Line(text)
    local s = U.Plain(text)                      -- first, before any string op (lesson 35)
    if not s or s == "" or not ns.WordsWanted() then return nil end
    local b = byte(s, 1)
    if (b == 70 and (sub(s, 1, 3) == "FPF" or sub(s, 1, #BRAND) == BRAND)) or (b == 124 and sub(s, 1, #GREEN) == GREEN) then
        burstAt, burstN = Now(), BURST
    elseif burstN > 0 and burstAt == Now() then
        burstN = burstN - 1
    else
        return nil
    end
    if #s > 400 then return nil end
    return (W.Maybe(s) and W.Translate(s)) or Shape(s)
end
local prints = U.PrintHook({ line = Line })

-- ── Tooltip ──────────────────────────────────────────────────────────────────────────────────

-- Answers noted (Ukrainian -> English, bounded; one Ukrainian of two Englishes: false, never put back) for Back.
local TIPS, asked, nAsked = { "GameTooltip" }, {}, 0
local function TipText(en)
    local uk = W.Translate(en)
    if uk and #uk <= 512 and asked[uk] ~= en then
        if nAsked >= 200 then asked, nAsked = {}, 0 end
        if asked[uk] == nil then nAsked = nAsked + 1 asked[uk] = en else asked[uk] = false end
    end
    return uk
end
local TW = { Maybe = W.Maybe, Translate = TipText, Waited = W.Waited }

local tips = U.TipLines({
    tips = TIPS, from = FROM, words = TW, wanted = function() return ns.WordsWanted() end, missed = KEY, memo = W,
})

local backed = setmetatable({}, { __mode = "k" })       -- line -> { en, uk } we put English on
local function EachLine(fn)
    for _, name in ipairs(TIPS) do
        local tip = rawget(_G, name)
        local ok, shown = pcall(function() return tip and tip:IsShown() and tip:NumLines() end)
        if ok and type(shown) == "number" then
            local any = false
            for i = 1, shown do
                for _, side in ipairs({ "Left", "Right" }) do
                    local fs = rawget(_G, name .. "Text" .. side .. i)
                    if type(fs) == "table" and fn(fs, U.Plain(fs:GetText())) then any = true end
                end
            end
            if any then pcall(tip.Show, tip) end                 -- its size again
        end
    end
end
local function Back(fs, t)
    local en = t and asked[t]
    if not en then return false end
    fs:SetText(en) backed[fs] = { en, t }
    return true
end
local function Again(fs, t)
    local r = backed[fs]
    if not r then return false end
    backed[fs] = nil
    if t ~= r[1] or not U.IsCyrFont((fs:GetFont())) then return false end
    fs:SetText(r[2])
    return true
end

-- ── On, off, the hold key ────────────────────────────────────────────────────────────────────

function C.Install()
    if not ns.On() then return end
    U.SafeCall(prints.Start)
    U.SafeCall(tips.Install)
end
function C.Sync()                                -- the hold key (Module.lua): a shown tooltip follows it
    if ns.WordsWanted() then
        if next(backed) then EachLine(Again) wipe(backed) end
    else
        EachLine(Back)
    end
end
function C.Remove()
    U.SafeCall(EachLine, Back) wipe(backed)      -- English first: then U.TipLines gives each line its font back
    U.SafeCall(prints.Stop)
    U.SafeCall(tips.Restore)
    burstAt, burstN = nil, 0
end

function C.Prints() return prints.Count() end
function C.Tips() return tips.Count() end
C.Line, C.Shape = Line, Shape                    -- for the checks
C.Backed = function() local n = 0 for _ in pairs(backed) do n = n + 1 end return n end
