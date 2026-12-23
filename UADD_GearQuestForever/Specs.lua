-- UADD - GearQuest Forever: the spec lines of its item tooltips are whole Ukrainian or whole English (lessons 6, 9, 15).
--
-- GearQuest puts its spec labels (its own English, GQ.Spec.CLASS_SPECS) into three parts of an item's tooltip: the
-- score line (the spec on screen and its rank, maybe a note on an off-hand pair), the grey line of the spec on
-- screen, and a line for each other spec of the class. A label is no free slot: it is GearQuest's English.
--   * A block: those lines for the class on screen. Ukrainian only when every label of the class has a word from
--     the sources (ClassicUA, then UALL Forever, through UADD.UALL.Text); NO_WORD: a source's word in another
--     sense (lesson 9); SENSE: the route's word is in another sense, the spec's word is UALL Forever's (glossary);
--     SET: a label of its own set, "<set> (<spec>)", ours when the set and the spec both have a word. Else the
--     whole block is GearQuest's English, its rank text too.
--   * The templates with a label slot (sort "p", tools/gq_rules.py) are ours only inside a Ukrainian block
--     (Locale.lua refuses them anywhere else).
--   * A part that puts other English in (sort "n": a rolled suffix's name, the off-hand pair's item) spoils the
--     block: GearQuest's line is dropped from its cache and made again in English.
--   * GearQuest caches these lines: they are dropped when the block's language, class or spec changes, and on every
--     switch (on, off, hold).
-- The wraps go on only while the module is on (lesson 37) and come off exactly; a later wrapper over ours stays.
-- An error of ours gives GearQuest's own call in English (lessons 19, 39). No English of GearQuest is stored here.

local _, ns = ...
local U = UADD
local Sp = {}
ns.Specs = Sp

local CYR = "[\208-\210]"
local NO_WORD = { Subtlety = true, ["Beast Mastery"] = true,  -- a source's word in another sense (lesson 9)
                  Elemental = true, Discipline = true }
local SENSE = { Frost = "spec.frost" }           -- the route gives the spell «Іній»: the spec's word (glossary)
local SET = { ["Battle Mage"] = "spec.battle_mage" }   -- its own sets: "<set> (<spec>)"
local SPOIL = { ["L.a703ad46"] = true, ["L.a4c1921f"] = true, ["L.2410376d"] = true, ["L.a9d26759"] = true, ["L.035d88f4"] = true }  -- its templates whose slots hold other English
local PARTS = { { "Data", "GearScoreTooltipLine", "score" }, { "Log", "CurrentSpecRankLine", "current" },
                { "Log", "OtherSpecRankLines", "others" } }
local words, nwords = {}, 0       -- English label -> ours, or false (a real miss); never "not now"
local back = {}                   -- ours -> English label
local hashes, nhashes = {}, 0     -- key -> spoils (true or false)
local mode, map, spoiled          -- the block being built now: "uk" or "en", label -> ours, a spoiler seen
local last                        -- the block's language, class and spec at the last call

local function Fault(err)
    pcall(U.ReportError, tostring(err))
    pcall(U.Fault, "gq", tostring(err))
end

-- ── Words ─────────────────────────────────────────────────────────────────────────────────────

-- A glossary word (Cyrillic only); nil when there is none.
local function Gloss(id)
    local G = U.Glossary
    local ok, w = pcall(G and G.Text, id)
    return ok and type(w) == "string" and w:find(CYR) and not w:find("[%a|\n]") and w or nil
end

local function Keep(en, uk) if uk then back[uk] = en end return uk end

-- Ours for one label GearQuest made, from the sources; nil when there is none now.
local function Word(en)
    if type(en) ~= "string" or en == "" or NO_WORD[en] then return nil end
    if SENSE[en] then return Keep(en, Gloss(SENSE[en])) end
    if en:find(CYR) and not en:find("%a") then return en end          -- a label already Ukrainian
    local set, spec = en:match("^(%a[%a ]-%a) %((%a[%a ]-%a)%)$")     -- a label of its own set
    if set and SET[set] then
        local h, w = Gloss(SET[set]), Word(spec)
        return Keep(en, h and w and h .. " (" .. w .. ")")
    end
    if en:find("[%[%(|\n]") or en:find("^%s") or en:find("%s$") then return nil end   -- lesson 25
    local hit = words[en]
    if hit ~= nil then return hit or nil end
    local R = UADD.UALL
    if not (R and type(R.Text) == "function") then return nil end
    local ok, uk, later = pcall(R.Text, en)
    if not ok or later then return nil end                            -- "not now": ask again next time
    local good = type(uk) == "string" and uk:find(CYR) and not uk:find("%a") and not uk:find("[|\n]")
        and ns.Glued.Drawable(uk) or false              -- a mark our file lacks (ʼ · −): core CharFix (lesson 76)
    if nwords >= 200 then wipe(words); nwords = 0 end
    words[en], nwords = good, nwords + 1
    if good then back[good] = en end
    return good or nil
end
Sp.Word = Word

local function Addon() return ns.Loc.Addon() end

-- Every label of its spec lists (all classes), by source: a text there is one of its labels.
local function IsLabel(text)
    local g = Addon()
    local S = g and rawget(g, "Spec")
    local all = type(S) == "table" and rawget(S, "CLASS_SPECS")
    if type(all) ~= "table" then return false end
    for _, list in pairs(all) do
        if type(list) == "table" then
            for _, e in ipairs(list) do
                if type(e) == "table" and e.label == text then return true end
            end
        end
    end
    return false
end

-- For Screen.lua (a "p" slot of a line already drawn): ours for one of its labels, or its English back.
function Sp.Label(v, toEnglish)
    if type(v) ~= "string" then return nil end
    if toEnglish then return back[v] end
    if v:find(CYR) then return Word(v) end
    return IsLabel(v) and Word(v) or nil
end

-- ── The block ─────────────────────────────────────────────────────────────────────────────────

local function Call(g, name)
    local ok, v = pcall(function() return g[name](g) end)
    return ok and type(v) == "string" and v or nil
end

-- "uk" with label -> ours when every label of the class on screen has a word, else "en"; and the signature. No
-- class known: "en" (a label it might format then has no word of ours).
local function Decide()
    local g = Addon()
    if not g then return "en", nil, "none" end
    local class, spec = Call(g, "GetEffectiveClass"), Call(g, "GetEffectiveSpec")
    if not class then return "en", nil, "noclass" end
    local S = rawget(g, "Spec")
    local opts = class and type(S) == "table" and type(S.GetOptions) == "function" and S:GetOptions(class)
    local m, md = {}, "uk"
    if type(opts) == "table" then
        for _, o in ipairs(opts) do
            local en = type(o) == "table" and o.label
            local w = Word(en)
            if not w then md, m = "en", nil; break end
            m[en] = w
        end
    end
    return md, m, md .. ":" .. tostring(class) .. ":" .. tostring(spec)
end

local function Spoils(key)
    local s = hashes[key]
    if s == nil then
        s = #key < 4000 and SPOIL["L." .. U.Hash(key)] or false
        if nhashes >= 256 then wipe(hashes); nhashes = 0 end
        hashes[key], nhashes = s, nhashes + 1
    end
    return s
end

local function Ask(key)
    local w = map and map[key]
    if w then return w end
    local o = ns.Loc.Ours(key) or ns.Loc.Spec(key)
    if o then return o end
    if Spoils(key) then spoiled = true end
    return nil
end

-- Locale.lua's lookup asks this while a block is built: ours, or nil for its own answer. An error of ours spoils
-- the block too (that one word would be English in a line of ours).
local function Hook(key)
    if mode ~= "uk" then return nil end                               -- an English block: all its English
    local ok, r = pcall(Ask, key)
    if ok then return r end
    Fault(r)
    spoiled = true
    return nil
end

-- GearQuest's cached lines: all (drop), or the one just made (forget).
local function Caches()
    local g = Addon()
    local D, L = g and rawget(g, "Data"), g and rawget(g, "Log")
    return type(D) == "table" and rawget(D, "_gearScoreCache"), type(L) == "table" and L or nil
end

local function Drop()
    local gs, L = Caches()
    if type(gs) == "table" then
        for _, ctx in pairs(gs) do
            if type(ctx) == "table" and type(ctx.lines) == "table" then wipe(ctx.lines) end
        end
    end
    if L and rawget(L, "_otherSpecRankCache") ~= nil then L._otherSpecRankCache = nil end
end
Sp.Drop = Drop

local function Forget(kind, got)
    if got == nil then return end
    local gs, L = Caches()
    if kind == "score" and type(gs) == "table" then
        for _, ctx in pairs(gs) do
            local lines = type(ctx) == "table" and ctx.lines
            if type(lines) == "table" then
                for k, v in pairs(lines) do
                    if type(v) == "table" and v.line == got then lines[k] = nil end
                end
            end
        end
    elseif kind == "others" and L then
        local c = rawget(L, "_otherSpecRankCache")
        if type(c) == "table" and type(c.lines) == "table" then
            for k, v in pairs(c.lines) do
                if v == got then c.lines[k] = nil end
            end
        end
    end
end

-- One call of its own function in a block of language md; its results and whether a spoiler was seen.
local function Build(md, m, own, ...)
    mode, map, spoiled = md, m, false
    ns.Loc.block = Hook
    local r = { pcall(own, ...) }
    local sp = spoiled
    mode, map, spoiled = nil, nil, false
    ns.Loc.block = nil
    return sp, r
end

-- One decision a frame (GetTime), so the lines of one tooltip never differ: a word that comes between them waits.
local decided = {}
local function Decided()
    local now = type(GetTime) == "function" and GetTime() or nil
    if now and decided.at == now then return decided.md, decided.m, decided.sig end
    local ok, md, m, sig = pcall(Decide)
    if not ok then Fault(md); md, m, sig = "en", nil, "error" end
    decided.at, decided.md, decided.m, decided.sig = now, md, m, sig
    return md, m, sig
end

local function Run(kind, own, ...)
    if mode or not ns.Loc.InForce() then return own(...) end          -- inside a block already, or not ours now
    local md, m, sig = Decided()
    if sig ~= last then
        last = sig
        local okd, e = pcall(Drop)
        if not okd then Fault(e) end
    end
    local sp, r = Build(md, m, own, ...)
    if sp and r[1] then
        local okf, e = pcall(Forget, kind, r[2])
        if not okf then Fault(e) end
        sp, r = Build("en", nil, own, ...)
    end
    if not r[1] then error(r[2], 0) end                               -- its own error, as it gave it
    return r[2], r[3]
end

-- ── The wraps ─────────────────────────────────────────────────────────────────────────────────

-- Each wrap of ours remembers the function right under it (lesson 37).
local under = setmetatable({}, { __mode = "k" })

local function Make(kind)
    local mine
    mine = function(...)
        local own = under[mine]
        if not ns.On() then return own(...) end
        return Run(kind, own, ...)
    end
    return mine
end

-- On: wrap again whenever ours is not on top; never save a wrap of ours as the function under it.
function Sp.Install()
    if not ns.On() then return end
    local g = Addon()
    if not g then return end
    for _, p in ipairs(PARTS) do
        local t = rawget(g, p[1])
        local cur = type(t) == "table" and rawget(t, p[2])
        if type(cur) == "function" and not under[cur] then
            local mine = Make(p[3])
            under[mine] = cur
            t[p[2]] = mine
        end
    end
end

-- Off: exactly the function under each wrap of ours on top goes back; a later wrapper stays (ours under it then
-- passes every call while the module is off). Its cached lines go, so its English is made again.
function Sp.Restore()
    local g = Addon()
    if not g then return end
    for _, p in ipairs(PARTS) do
        local t = rawget(g, p[1])
        if type(t) == "table" then
            local cur = rawget(t, p[2])
            while under[cur] do
                cur = under[cur]
                t[p[2]] = cur
            end
        end
    end
    last, decided.at = nil, nil
    Drop()
end

-- A switch (on, off, the hold key): its cached lines were made in the other language.
function Sp.Sync()
    last, decided.at = nil, nil
    Drop()
end
Sp.Ours = function(fn) return under[fn] ~= nil end
