-- U.Lost: why a text we had Ukrainian for ended English on screen (docs/LESSONS16.md lesson 108). Only while
-- "/uadd missed on" (owner, 2026-12-10: data about play is opt-in); off it costs one call and one test, and it is
-- asked only where a text already falls back to its English, never on a text that shows ours.
--   why  route   a game name no source answered (a module's route asked, a miss)
--        later   the same, the source said "not now" (asked again later)
--        tries   "not now" to the last try: English until the text changes; zz: a card's snooze button not set in time
--        width   ours did not fit its room (the module's fit)
--        cap     UADD's own font objects were used up (Font.lua, ButtonFont.lua: 64 each)
--        font    a Cyrillic font did not take on it (read back)
--        button  a protected button, or one whose states could not all take ours (lesson 46)
--        box     the box guard gave the text up (BoxGuard.lua)
--        back    the addon's SetText kept its English (ours did not read back)
--        nobuff, other, odd   refused before a source was asked (OneForAll's card titles, CardWait.lua T.No): the shown
--                card has no buff; the title is not its card's buff; the text is no bare game name
-- Saved: health.lost = { v = UADD version (a new one starts again), since, last, n, more, fonts = "<ours>/<button
-- copies>" made so far, list = { ["why|mod|len:hash"] = { why, mod, en (80 bytes), path, n, at (local), l (UTC),
-- px = "<ours>/<room>/<English>" pixels, "?" unknown: a module's fit says its numbers, lesson 5 again) } } },
-- at most MAX rows (then `more` counts), each text and reason once a session; wiped by "/uadd missed clear".
-- tools/health_lost.py prints it with the game-health report (tools/missed.py, «перевірив»).

local U = UADD
local L = {}
U.LostRec = L
L.MAX, L.TEXT = 60, 80

local sub = string.sub
local seen, seenN = {}, 0            -- why .. "\0" .. mod .. "\0" .. text -> true: once a session (then counted)

local function Record()
    local db = U.DB()
    if type(db.health) ~= "table" then db.health = {} end
    local r = db.health.lost
    if type(r) ~= "table" or r.v ~= U.version or type(r.list) ~= "table" then
        r = { v = U.version, since = date("%Y-%m-%d %H:%M"), n = 0, more = 0, list = {} }
        db.health.lost = r
    end
    return r
end

local function Path(fs)
    local N = U.NameNet
    if type(fs) ~= "table" or type(N) ~= "table" or type(N.Path) ~= "function" then return nil end
    local ok, p = pcall(N.Path, fs)
    return ok and type(p) == "string" and p or nil
end

local function Px(px)                             -- { ours, room, English } -> "154/176/146"; nil: none given
    if type(px) ~= "table" then return nil end
    local out = {}
    for i = 1, 3 do
        local v = tonumber(px[i])
        out[i] = v and ("%d"):format(math.floor(v + 0.5)) or "?"
    end
    return table.concat(out, "/")
end

local function Note(mod, en, why, fs, px)
    local id = why .. "\0" .. mod .. "\0" .. en
    if seen[id] then return end
    if seenN >= 500 then wipe(seen) seenN = 0 end
    seen[id], seenN = true, seenN + 1
    local r = Record()
    r.last = date("%Y-%m-%d %H:%M")
    r.fonts = ("%d/%d"):format(U.FontMade and U.FontMade() or 0, U.ButtonFonts and U.ButtonFonts() or 0)
    if U.MissedLoad then U.MissedLoad() end      -- this session's load time (tools/triage.py, lesson 107)
    local key = ("%s|%s|%d:%s"):format(why, mod, #en, U.Hash and U.Hash(en) or sub(en, 1, 40))
    local e = r.list[key]
    local utc = date("!%Y-%m-%d %H:%M")
    if e then
        e.n, e.at, e.l = (tonumber(e.n) or 0) + 1, r.last, utc
        e.px = Px(px) or e.px
        return
    end
    if (tonumber(r.n) or 0) >= L.MAX then
        r.more = (tonumber(r.more) or 0) + 1
        return
    end
    r.list[key] = { why = why, mod = mod, en = sub(en, 1, L.TEXT), path = Path(fs), n = 1, at = r.last, l = utc,
        px = Px(px) }
    r.n = (tonumber(r.n) or 0) + 1
end

-- `mod`'s text `en` (its English, or the text as it is now) ends English for `why` (above; nil: the reason Font.lua
-- kept, no Cyrillic font took); fs: its FontString; px: { ours, room, English } in pixels (a "width": its numbers).
function U.Lost(mod, en, why, fs, px)
    if not (U.MissedOn and U.MissedOn()) then return end
    if why == nil then why = U.FontWhy and U.FontWhy() or "font" end
    en = U.Plain(en)
    if type(en) ~= "string" or en == "" then return end
    pcall(Note, tostring(mod or "core"), en, tostring(why), fs, px)
end

-- A module's own U.CyrFix said false (no Cyrillic font took): the text it was to show, with the reason Font.lua kept.
function U.LostFont(fs, mod)
    if not (U.MissedOn and U.MissedOn()) then return end
    local ok, t = pcall(fs.GetText, fs)
    U.Lost(mod, ok and t or nil, U.FontWhy and U.FontWhy() or "font", fs)
end

if U.OnMissedClear then
    U.OnMissedClear(function(which)
        local db = U.DB()
        local r = type(db.health) == "table" and db.health.lost
        wipe(seen) seenN = 0
        if type(r) ~= "table" then return end
        if which == nil or which == "" then db.health.lost = nil return end
        if type(r.list) ~= "table" then return end
        local n = 0
        for id, e in pairs(r.list) do
            if type(e) == "table" and e.mod == which then r.list[id] = nil else n = n + 1 end
        end
        r.n = n
    end)
end
