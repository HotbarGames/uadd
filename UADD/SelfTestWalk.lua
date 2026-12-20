-- /uadd selftest (SelfTest.lua), part 1: the frame budget and the look over every shown text of a module's windows.
-- Shared with SelfTestKey.lua and SelfTest.lua through UADD.SelfTestKit (T). Reads only; changes nothing.
--   * boxes: BoxGuard's width test (U.BoxesNow), then each character in the file it is drawn in (U.BoxChars: it
--     settles a width tie by the glyph record's run test, so a real «Ч» of about box width is no box; lesson 75);
--   * cut: a Ukrainian text the client draws cut (IsTruncated) is only a candidate here; the hold (SelfTestKey.lua)
--     notes it when its English, shown in the same place, is not cut, or ours is clearly wider;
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

-- Nothing now: boxes come from U.BoxChars, which reads the glyph record itself (Glyphs.lua's raw `rec.boxes` holds
-- the width ties too, real letters: the 13 false «Ч» of 2026-12-10, docs/OPEN-BOXES.md). SelfTest.lua still calls it.
function T.Glyphs() return {} end

-- The characters U.BoxChars just saved for `fs` (health.boxchars, keyed "font|U+XXXX", `where` = its sample).
local function Found(fs)
    local db = rawget(_G, "UADD_DB")
    local list = type(db) == "table" and type(db.health) == "table" and db.health.boxchars
    if type(list) ~= "table" then return nil end
    local where, out = U.BoxSample(fs), {}
    for k, e in pairs(list) do
        local cp = type(k) == "string" and type(e) == "table" and e.where == where and k:match("|(U%+%x+)$")
        if cp and #out < 3 then out[#out + 1] = cp end
    end
    table.sort(out)
    return #out > 0 and table.concat(out, " ") or nil
end

-- `sample`: the text's sample read earlier (a cut text is judged while its English shows).
local function Note(m, kind, fs, extra, sample)
    m.counts[kind] = (m.counts[kind] or 0) + 1
    local list = m[kind]
    if list and #list < CAP then
        local s = Cut(sample or U.BoxSample(fs), SAMPLE)
        if extra then s = s .. " [" .. extra .. "]" end
        list[#list + 1] = s
    end
end
T.Note = Note

-- Cut candidates (fs -> the module's record), settled by the hold against the English (SelfTestKey.lua).
T.cuts = setmetatable({}, { __mode = "k" })

-- One shown text of the module's windows, looked at once per text it shows. Never yields (it runs in a pcall).
function T.Look(m, fs, ctx)
    local t = U.Plain(fs:GetText())
    if not t or t == "" or ctx.seen[fs] == t then return end
    if ctx.seen[fs] == nil then m.checked = m.checked + 1 end
    ctx.seen[fs] = t
    if #t > MAX_LEN then return end
    local plain, known = Bare(t), false
    if plain:find(CYR) then
        local boxed = U.BoxesNow and U.BoxesNow(fs) or false
        if not boxed then
            local okB, n = pcall(U.BoxChars, fs, plain)
            if okB and type(n) == "number" and n > 0 then boxed = Found(fs) or true end
        end
        if boxed then Note(m, "boxes", fs, type(boxed) == "string" and boxed or nil) end
        if fs.IsTruncated and fs:IsTruncated() then T.cuts[fs] = m end
    elseif ctx.test and plain:find("%a%a") then
        known = not (ctx.keep and ctx.keep(t, plain)) and ctx.test(t) and true or false
        if known then
            Note(m, "english", fs)
            if not T.audit then return end           -- the audit lists it too, with its frame path (its report)
        end
    end
    if T.audit and T.AuditLook then T.AuditLook(m, fs, ctx, t, plain, known) end   -- /uadd audit (SelfTestAudit.lua)
end

-- Shown but drawn nowhere: a tooltip with no point (an addon's scanner: SetOwner(UIParent, "ANCHOR_NONE"), never
-- placed; GearQuest Forever's GearQuestTooltipScanner, the self-test of 2026-12-11). No player sees its lines.
local function Nowhere(f)
    local ok, kind, n = pcall(function() return f:GetObjectType(), f:GetNumPoints() end)
    return ok and kind == "GameTooltip" and n == 0
end

-- Every shown FontString under `roots` (U.Regions / U.Children: no forbidden frame), fn(fs) on each, budgeted.
-- fn never yields; Step does, outside every pcall. A frame drawn nowhere (Nowhere) is left out with all it holds.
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
            if okV and U.Yes(shown) and not Nowhere(f) then     -- a secret answer: not shown (lesson 98)
                local okR, regions = pcall(U.Regions, f)
                for _, r in ipairs(okR and type(regions) == "table" and regions or {}) do
                    local ok, kind, vis = pcall(function() return r:GetObjectType(), r:IsVisible() end)
                    if ok and kind == "FontString" and U.Yes(vis) then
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
