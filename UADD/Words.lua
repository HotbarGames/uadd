-- UADD: one module's texts (English) to our Ukrainian, or nil (the text stays English). Shared by the
-- modules that find whole texts on screen by a hash of the English (UADD_WhatsTraining; UADD_Mastercraft
-- keeps its own copy of the same engine, Words.lua there).
--
-- local W = UADD.NewWords(data): data = { exact = {..}, templates = {..} } (UADD/Hash.lua, made by a
-- tools/make_*_text.py build). W.Translate(s) tries, in this order:
--   1. the whole text;
--   2. a text of several lines: each line alone; when a line with English words has no Ukrainian, the
--      whole text stays English (a name glued on with a line break must not leave a half text, lesson 7);
--   3. outer spaces taken off, put back after;
--   4. one outer colour (|c........ ... |r) taken off, put back after;
--   5. an icon at the start (|T...|t) kept, the rest translated;
--   6. a template. Each slot is filled by what it holds (rec.sort, tools/*_rules.py):
--        v  a value (a number, a time, money, a link): kept when it has no English word, else our text
--        f  a free name: kept as it is; one name only, so not a wide gap, a line break, " - " or a word
--           in small letters (that is a glued text or a phrase: the line stays English)
--        n  a game name (item, zone, NPC; a spell with opts.spells): UALL Forever's Ukrainian through
--           UADD.UALL's routes (never UADD's own table: it has none), or the whole line stays English
--        l  a list of game names joined by ", "; o  the same joined by " or " (ours: " або "): each part as n,
--           one part unknown keeps the whole line English (What's Training?'s zones)
--        t  our text: translated again (empty stays empty)
--        b  blank (an English plural ending): dropped
--        w  only spaces (an indent): kept; any other text says no
--        "a SEP b"  a recipe for slots that touch (the earlier ones always read empty, so the last one
--           holds them all): no SEP, it is checked as b; one SEP, the part before as a, after as b; two
--           or more SEP say no (TomTom: tools/tt_rules.py GROUPS)
--      Any slot that holds English we have no Ukrainian for keeps the whole line English (no half lines).
--   7. {one|few|many} in our Ukrainian picks its form by the last number before it (U.Plural).
-- Answers are remembered by input; a name UALL Forever cannot give yet ("wait") is not remembered.

local U = UADD
local NAMES = { "Text", "Zone", "Npc", "Item" }               -- UADD.UALL routes a game name is asked of
local SPELLS = { "Text", "Zone", "Npc", "Item", "Spell" }     -- and a spell name (U.NewWords(data, { spells = true }))
-- List sorts: { the addon's joiner, ours } (What's Training?: zones joined by ", ", trainer zones by " or ").
local LISTS = { l = { ", ", ", " }, o = { " or ", " або " } }
local LIST = 24                                               -- parts a list may have; a longer one stays English

-- An English word: a run of Latin letters, but not a short unit right after a number ("5m", "10 sec")
-- nor "x" before one ("x3"). Colour codes, icons and links do not count.
local function HasLatin(v)
    if type(v) ~= "string" or not v:find("%a") then return false end
    v = v:gsub("|H.-|h.-|h", " "):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", " ")
    local from = 1
    while true do
        local a, b = v:find("%a+", from)
        if not a then return false end
        local before, after = v:sub(1, a - 1), v:sub(b + 1, b + 1)
        local unit = b - a < 3 and before:find("%d%s?$") ~= nil
        local times = b == a and v:sub(a, a):lower() == "x" and after:find("%d") ~= nil
        if not unit and not times then return true end
        from = b + 1
    end
end
U.HasLatin = HasLatin

-- Ukrainian capitals (the game's own capitals lack і ї є ґ). Latin letters too, when the text has no
-- colour codes or icons (they must keep their case).
function U.UpperUk(s)
    if type(s) ~= "string" then return s end
    if not s:find("|", 1, true) then s = s:upper() end
    s = s:gsub("\208([\176-\191])", function(c) return "\208" .. string.char(c:byte() - 32) end)
    s = s:gsub("\209([\128-\143])", function(c) return "\208" .. string.char(c:byte() + 32) end)
    s = s:gsub("\209\148", "\208\132"):gsub("\209\150", "\208\134"):gsub("\209\151", "\208\135")
    return (s:gsub("\210\145", "\210\144"))
end

function U.NewWords(data, opts)
    local W = { HasLatin = HasLatin, Upper = U.UpperUk }
    local routes = type(opts) == "table" and opts.spells and SPELLS or NAMES
    local ix = U.TextIndex(data or {})
    local far = 1000                                     -- longer than any text of ours (Hash.lua's MAX_LEN too)
    for len in pairs(ix.byLen or {}) do if type(len) == "number" and len > far then far = len end end
    far = far + 64                                       -- room for spaces and a colour around it
    local cache, size, LIMIT = {}, 0, 6000
    local waited = false
    local depth, DEPTH = 0, 6
    local Translate

    function W.Count()
        local e, t = ix:Count()
        return (e or 0) + (t or 0)
    end
    function W.Index() return ix end

    -- A game name in a slot: UALL Forever's Ukrainian, with its colour put back; false when there is none.
    -- only: the routes to ask (default: this W's); no table is made per call (a miss makes no garbage).
    -- A second answer, true: a route said "not now" (ask again later).
    local function Name(v, only)
        if v == "" or not HasLatin(v) or v:find("|H", 1, true) then return v end
        local c, inner = v:match("^(|c%x%x%x%x%x%x%x%x)(.-)|r$")
        local en = inner or v
        local A, later = U.UALL, false
        for _, route in ipairs(only or routes) do
            local look = type(A) == "table" and A[route]
            local ua, wait = nil, nil
            if type(look) == "function" then ua, wait = look(en) end
            if ua then return c and (c .. ua .. "|r") or ua end
            if wait then waited, later = true, true end
        end
        return false, later
    end
    W.Name = Name   -- for a line a module reads by its shape (UADD_TomTom: the pin's coordinates line)

    -- A list of game names the addon joined with en: each part through Name, joined again with uk. One part
    -- unknown, empty or "not now", or more than LIST parts: false, the whole line stays English (lesson 6).
    local function List(v, en, uk)
        local out, from = nil, 1
        for _ = 1, LIST do
            local i, j = v:find(en, from, true)
            local part = v:sub(from, i and i - 1 or -1)
            local ua = part ~= "" and Name(part)
            if not ua then return false end
            out = out and (out .. uk .. ua) or ua
            if not i then return out end
            from = j + 1
        end
        return false
    end

    local function Fits(sort, v)
        local list = LISTS[sort]
        if list then return List(v, list[1], list[2]) end
        if #sort > 1 then
            local a, sep, b = sort:match("^(%a)(.+)(%a)$")
            local i, j = v:find(sep, 1, true)
            if not i then return Fits(b, v) end
            if v:find(sep, j + 1, true) then return false end
            local l, r = Fits(a, v:sub(1, i - 1)), Fits(b, v:sub(j + 1))
            return l and r and (l .. sep .. r) or false
        end
        if sort == "w" then return not v:find("[^ ]") and v or false end
        if sort == "f" then
            if v:find("   ", 1, true) or v:find("\n", 1, true) or v:find(" - ", 1, true)
                or v:find("%f[%a]%l%a") then return false end
            return v
        end
        if sort == "b" then return "" end
        if sort == "n" then return (Name(v)) end
        if sort == "t" then
            if v == "" then return v end
            local t = Translate(v)
            if t then return t end
            return not HasLatin(v) and v or false
        end
        if not HasLatin(v) then return v end
        return Translate(v) or false
    end

    local function Slot(k, v, rec)
        return Fits(rec.sort and rec.sort[k] or "v", v)
    end

    local function Lines(s)
        local out, any = {}, false
        for line in (s .. "\n"):gmatch("(.-)\n") do
            local t = line ~= "" and Translate(line) or nil
            if t then any = true elseif HasLatin(line) then return nil end
            out[#out + 1] = t or line
        end
        return any and table.concat(out, "\n") or nil
    end

    local function Raw(s)
        local uk = ix:Exact(s)
        if uk then return U.Plural(uk, true) end
        if s:find("\n", 1, true) then return Lines(s) end
        local a, body, b = s:match("^(%s*)(.-)(%s*)$")
        if a ~= "" or b ~= "" then
            if body == "" then return nil end
            local t = Translate(body)
            return t and (a .. t .. b) or nil
        end
        local c, inner = s:match("^(|c%x%x%x%x%x%x%x%x)(.*)|r$")
        if c and not inner:find("|c", 1, true) and not inner:find("|r", 1, true) then
            local t = inner ~= "" and Translate(inner)
            return t and (c .. t .. "|r") or nil
        end
        local icon, rest = s:match("^(|T.-|t%s*)(.+)$")
        if icon then
            local t = Translate(rest)
            return t and (icon .. t) or nil
        end
        local after = 0
        while true do
            local id, caps, rank = ix:Match(s, after)
            if not id then return nil end
            local filled = ix:Fill(id, caps, Slot)
            if filled then return U.Plural(filled, true) end
            if not rank or rank <= after then return nil end
            after = rank
        end
    end

    Translate = function(s)
        if depth == 0 then waited = false end      -- W.Waited(): this call's own answer, a cache hit too
        if type(s) ~= "string" or s == "" or not s:find("%a") then return nil end
        local hit = cache[s]
        if hit ~= nil then return hit or nil end
        if depth >= DEPTH then return nil end
        depth = depth + 1
        local ok, uk = pcall(Raw, s)
        depth = depth - 1
        if not ok then uk = nil end
        if uk == s then uk = nil end
        if not waited then
            if size >= LIMIT then wipe(cache) size = 0 end
            cache[s] = uk or false
            size = size + 1
        end
        return uk
    end
    W.Translate = Translate
    -- Did the last top-level Translate give nil only because a game name's source said "not now" (combat, the
    -- original key held, not logged in)? Then it is no miss: ask again later (UADD/Lines.lua). Never cached.
    function W.Waited() return waited end

    -- Could s be one of our texts? A cheap first test for hooks on game-wide paths (lesson 12): no
    -- slot is filled, nothing is cached. False means Translate(s) would surely give nothing.
    local function Maybe(s, d)
        if type(s) ~= "string" or s == "" or d > 4 or not s:find("%a") then return false end
        if #s > far and not s:find("\n", 1, true) then return false end    -- a BG's 5 KB line: no scan (lesson 35)
        local hit = cache[s]
        if hit ~= nil then return hit ~= false end
        if ix:Exact(s) or ix:Match(s, 0) then return true end
        if s:find("\n", 1, true) then
            for line in s:gmatch("[^\n]+") do if Maybe(line, d + 1) then return true end end
            return false
        end
        local body = s:match("^%s*(.-)%s*$")
        if body ~= s then return Maybe(body, d + 1) end
        local inner = s:match("^|c%x%x%x%x%x%x%x%x(.*)|r$")
        if inner then return Maybe(inner, d + 1) end
        local rest = s:match("^|T.-|t%s*(.+)$")
        return rest ~= nil and Maybe(rest, d + 1)
    end
    function W.Maybe(s) return Maybe(s, 0) end

    function W.Forget() wipe(cache) size = 0 end
    function W.CacheSize() return size end         -- texts looked up so far (the harness reads it)
    return W
end
