-- /uadd selftest (SelfTest.lua), part 1: the frame budget and the look over every shown text of a module's windows.
-- Shared with SelfTestKey.lua and SelfTest.lua through UADD.SelfTestKit (T). Reads only; changes nothing.
--   * boxes: BoxGuard's width test (U.BoxesNow), or a character the drawn file lacks by the client's glyph table
--     (UADD_DB.health.glyphs, Glyphs.lua; only for our Cyrillic files: a game font family names its Latin file);
--   * cut: a Ukrainian text the client draws cut (IsTruncated);
--   * English: an English text the module has Ukrainian for now (its recipe's or U.MissedModule's test and keep).

local U = UADD
local T = {}
U.SelfTestKit = T
T.CAP, T.LINES, T.SAMPLE, T.MAX_LEN = 10, 5, 80, 2000
T.CYR = "[\208\209\210][\128-\191]"
local CAP, SAMPLE, MAX_LEN, CYR = T.CAP, T.SAMPLE, T.MAX_LEN, T.CYR
local BUDGET_MS, MAX_STEPS = 2, 400
local MAX_FRAMES, MAX_TEXTS, MAX_DEPTH = 4000, 3000, 40

function T.Time()
    local ok, v = pcall(GetTime)
    return ok and type(v) == "number" and v or 0
end

-- The frame's budget, as Glyphs.lua: real time and a ceiling on steps; past either the walk goes on next frame.
local clock = type(debugprofilestop) == "function" and debugprofilestop or nil
local t0, steps = 0, 0
local function Now()
    if not clock then return nil end
    local ok, v = pcall(clock)
    return ok and type(v) == "number" and v or nil
end
function T.Fresh() steps = 0 t0 = Now() or 0 end
function T.Step()
    steps = steps + 1
    local now = Now()
    if steps >= MAX_STEPS or (now and now - t0 >= BUDGET_MS) then
        coroutine.yield()
        T.Fresh()
    end
end
local Step = T.Step

-- Waits `sec` seconds of game time (frames go on), or less once ready() says true. Returns whether it was ready.
function T.Wait(sec, ready)
    local stop = T.Time() + sec
    repeat
        if ready then
            local ok, yes = pcall(ready)
            if ok and yes then return true end
        end
        coroutine.yield()
        T.Fresh()
    until T.Time() >= stop
    if ready then
        local ok, yes = pcall(ready)
        return ok and yes and true or false
    end
    return true
end

function T.Cut(s, n)
    s = tostring(s or "")
    if #s <= n then return s end
    local b = s:byte(n + 1)                           -- a letter is split only when the next byte continues it
    s = s:sub(1, n)
    if b >= 128 and b < 192 then s = s:gsub("[\192-\255][\128-\191]*$", "") end
    return s
end
local Cut = T.Cut

-- The text without its codes (colours, textures, links): what the eye reads.
function T.Bare(s)
    s = s:gsub("||", "\1"):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[^:|]*:", ""):gsub("|r", "")
    s = s:gsub("|T.-|t", ""):gsub("|A.-|a", ""):gsub("|H[^|]*|h", ""):gsub("|h", ""):gsub("|n", "\n")
    return (s:gsub("\1", "|"))
end
local Bare = T.Bare

-- The first code point of `s` in `set`, or nil.
local function Boxed(s, set)
    local i, n = 1, #s
    while i <= n do
        local c, len = s:byte(i), 1
        local cp = c
        if c >= 0xC0 then
            len = c >= 0xF0 and 4 or c >= 0xE0 and 3 or 2
            cp = c % (len == 2 and 32 or len == 3 and 16 or 8)
            for k = 1, len - 1 do cp = cp * 64 + ((s:byte(i + k) or 0x80) % 64) end
        end
        if set[cp] then return cp end
        i = i + len
    end
end

-- The client's glyph table, only the files UADD draws Ukrainian with: path (lower, "\") -> { [cp] = true }.
function T.Glyphs()
    local out = {}
    local db = rawget(_G, "UADD_DB")
    local g = type(db) == "table" and type(db.health) == "table" and db.health.glyphs
    if type(g) ~= "table" or not g.done or type(g.fonts) ~= "table" then return out end
    for path, rec in pairs(g.fonts) do
        if type(path) == "string" and type(rec) == "table" and type(rec.boxes) == "string" and U.IsCyrFont(path) then
            local set, any = {}, false
            for cp in rec.boxes:gmatch("%d+") do set[tonumber(cp)] = true any = true end
            if any then out[(path:gsub("/", "\\"):lower())] = set end
        end
    end
    return out
end

local function Note(m, kind, fs, extra)
    m.counts[kind] = (m.counts[kind] or 0) + 1
    local list = m[kind]
    if list and #list < CAP then
        local s = U.BoxSample(fs)
        if extra then s = s .. " [" .. extra .. "]" end
        list[#list + 1] = Cut(s, SAMPLE)
    end
end

-- One shown text of the module's windows, looked at once per text it shows. Never yields (it runs in a pcall).
function T.Look(m, fs, ctx)
    local t = U.Plain(fs:GetText())
    if not t or t == "" or ctx.seen[fs] == t then return end
    if ctx.seen[fs] == nil then m.checked = m.checked + 1 end
    ctx.seen[fs] = t
    if #t > MAX_LEN then return end
    local plain = Bare(t)
    if plain:find(CYR) then
        local boxed = U.BoxesNow and U.BoxesNow(fs) or false
        if not boxed then
            local path = fs:GetFont()
            local set = type(path) == "string" and ctx.glyphs[(path:gsub("/", "\\"):lower())]
            local cp = set and Boxed(plain, set)
            if cp then boxed = ("U+%04X"):format(cp) end
        end
        if boxed then Note(m, "boxes", fs, type(boxed) == "string" and boxed or nil) end
        if fs.IsTruncated and fs:IsTruncated() then Note(m, "cut", fs) end
    elseif ctx.test and plain:find("%a%a") then
        if not (ctx.keep and ctx.keep(t, plain)) and ctx.test(t) then Note(m, "english", fs) end
    end
end

-- Every shown FontString under `roots` (U.Regions / U.Children: no forbidden frame), fn(fs) on each, budgeted.
-- fn never yields; Step does, outside every pcall.
function T.Walk(roots, fn)
    local stack, seen, frames, texts = {}, {}, 0, 0
    for i = #roots, 1, -1 do stack[#stack + 1] = { roots[i], 0 } end
    while #stack > 0 do
        local top = table.remove(stack)
        local f, depth = top[1], top[2]
        if type(f) == "table" and not seen[f] then
            seen[f] = true
            frames = frames + 1
            if frames > MAX_FRAMES then return end
            local okV, shown = pcall(function() return f:IsVisible() end)
            if okV and shown then
                local okR, regions = pcall(U.Regions, f)
                for _, r in ipairs(okR and type(regions) == "table" and regions or {}) do
                    local ok, kind, vis = pcall(function() return r:GetObjectType(), r:IsVisible() end)
                    if ok and kind == "FontString" and vis then
                        texts = texts + 1
                        if texts > MAX_TEXTS then return end
                        fn(r)
                    end
                    Step()
                end
                if depth < MAX_DEPTH then
                    local okC, kids = pcall(U.Children, f)
                    local list = okC and type(kids) == "table" and kids or {}
                    for i = #list, 1, -1 do stack[#stack + 1] = { list[i], depth + 1 } end
                end
            end
            Step()
        end
    end
end

function T.Roots(recipe, state)
    local out = {}
    if type(recipe.frames) == "function" then
        local ok, list = pcall(recipe.frames, state)
        for _, f in ipairs(ok and type(list) == "table" and list or {}) do
            if type(f) == "table" then out[#out + 1] = f end
        end
    end
    return out
end

-- The shown texts with Ukrainian now (for the key and off/on).
function T.Snap(roots)
    local list = {}
    T.Walk(roots, function(fs)
        local ok, t = pcall(function() return U.Plain(fs:GetText()) end)
        if ok and t and #t <= MAX_LEN and Bare(t):find(CYR) then list[#list + 1] = fs end
    end)
    return list
end
