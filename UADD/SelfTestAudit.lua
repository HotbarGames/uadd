-- /uadd audit [module] [shots] (SelfTest.lua with T.audit on): reads the text a module's windows really draw and
-- lists what a player would still see wrong, whatever shape the addon built it in:
--   * left: a shown text with a Latin word and no Cyrillic, after Missed's masks (<link>, "<name>"), not a value, not
--     what the module keeps English (its keep), not its title, not the player's or the realm's name. Saved with the
--     frame path (NameNet's), so the report says where it is. A whole text a name route knows is tagged "game name".
--   * clip and wrap: a Ukrainian text the client cuts (IsTruncated), or one line wider than its box, or drawn on more
--     lines than its English takes. Its English is measured in one hidden probe FontString with the same font; it is
--     read while the run holds the key in code for a moment, on that page only, and only when the page has such a
--     text (the owner presses nothing). Cut too in English (the addon's own small box): not ours, not flagged.
--   * back: a Ukrainian text of that page not exactly as before (text, font) once the key is let go: a hold fault.
-- Reads only. Never yields inside a pcall: T.AuditLook runs in T.Look's pcall; T.AuditEnglish yields in Settle,
-- outside any pcall, as T.Hold does. Opt-in as the selftest: saved only with /uadd missed on.

local U = UADD
local T = U.SelfTestKit
local CYR, Bare, Cut = T.CYR, T.Bare, T.Cut
local LEFT_CAP, CLIP_CAP, PAGES_CAP = 60, 40, 30
local SLACK, WIDER = 1, 4     -- px: a box's rounding; ours clearly wider than the English
local HOLDS_CAP, SHOTS_CAP = 5, 40   -- the key held in code at most 5 times a module; screenshots a run

T.audit, T.shots = false, false
T.clips = setmetatable({}, { __mode = "k" })    -- fs -> { m, ours = {...} }: waits for its English (this page)

local function Num(v) return type(v) == "number" and v == v and v or nil end

-- A value shown as it is: no letters but a unit of 1 to 3 letters right after a digit ("1,234", "4h 03m").
local function IsValue(c)
    local from = 1
    while true do
        local a, b = c:find("[A-Za-z]+", from)
        if not a then return true end
        if b - a > 2 or a == 1 or not c:find("^%d", a - 1) then return false end
        from = b + 1
    end
end
T.IsValue = IsValue

local function Who()
    local out = {}
    local ok, n = pcall(UnitName, "player")
    if ok and type(n) == "string" and n ~= "" then out[n] = true end
    local okR, r = pcall(GetRealmName)
    if okR and type(r) == "string" and r ~= "" then out[r] = true end
    return out
end

local function Path(fs)
    local N = U.NameNet
    if type(N) ~= "table" or type(N.Path) ~= "function" then return "?" end
    local ok, p = pcall(N.Path, fs)
    return ok and type(p) == "string" and p or "?"
end

local function Add(m, kind, cap, entry)
    m.counts[kind] = (m.counts[kind] or 0) + 1
    m[kind] = m[kind] or {}
    if #m[kind] < cap then m[kind][#m[kind] + 1] = entry end
end

-- English left: the text with the masks, or nil when it is no English a player reads as ours to translate.
function T.Left(ctx, t, plain)
    if plain:find(CYR) or not plain:find("[A-Za-z][A-Za-z]") then return nil end
    local MT = U.MissedText
    local masked = MT and MT.Mask and MT.Mask(t) or t
    local words = Bare(masked):gsub("<link>", ""):gsub('"<name>"', "")
    local c = words:match("^%s*(.-)%s*$")
    if not c:find("[A-Za-z][A-Za-z]") or IsValue(c) then return nil end
    if ctx.who == nil then ctx.who = Who() end
    if ctx.who[c] then return nil end
    for w in pairs(ctx.who) do                     -- "Name - Realm" and the like: the player's own names only
        c = c:gsub(w:gsub("%p", "%%%0"), "")
    end
    if not c:find("[A-Za-z][A-Za-z]") then return nil end
    if ctx.title and plain:match("^%s*(.-)%s*$") == ctx.title then return nil end
    if ctx.keep and ctx.keep(t, plain) then return nil end
    return Cut(Bare(masked), T.SAMPLE)
end

-- The measures of a drawn text: cut, its width, its box, its lines.
local function Measure(fs)
    local ok, r = pcall(function()
        local one = (fs.GetMaxLines and fs:GetMaxLines() == 1) or (fs.CanWordWrap and not fs:CanWordWrap())
        return { trunc = fs.IsTruncated and fs:IsTruncated() and true or false,
                 w = Num(fs:GetUnboundedStringWidth()), box = Num(fs:GetWidth()),
                 lines = Num(fs.GetNumLines and fs:GetNumLines()) or 1, one = one and true or false }
    end)
    return ok and r or nil
end

-- A candidate: cut, one line past its box, or more than one line (a wrap maybe ours).
local function Candidate(o)
    if not o then return false end
    if o.trunc then return true end
    if o.box and o.box > SLACK and o.w then
        if o.one and o.w > o.box + SLACK then return true end
        if not o.one and o.lines > 1 then return true end
    end
    return false
end

-- Cut or one line past its box: a candidate worth holding the key for (a wrap alone is not).
local function Over(o)
    return type(o) == "table" and (o.trunc or (o.one and o.box and o.box > SLACK and o.w and o.w > o.box + SLACK))
        and true or false
end

-- Called by T.Look (under its pcall) on every shown text, while T.audit. `known`: English the module has words for
-- (tagged "has words": it shows English where it could show ours). ctx.tipOf: the line is in the tooltip of that frame
-- (SelfTestTips.lua): its path is the frame's; a tooltip is hidden again before the page's hold, so no cut is measured.
function T.AuditLook(m, fs, ctx, t, plain, known)
    if plain:find(CYR) then
        if ctx.tipOf then return end
        local o = Measure(fs)
        if Candidate(o) then T.clips[fs] = { m = m, ours = o, sample = U.BoxSample(fs) } end   -- ours, as drawn
        return
    end
    local s = T.Left(ctx, t, plain)
    if not s then return end
    ctx.left = ctx.left or {}
    if ctx.left[s] then return end
    ctx.left[s] = true
    local MT = U.MissedText
    local name = MT and MT.NameLike and MT.NameLike(s) and MT.UallKind and MT.UallKind(s)
    Add(m, "left", LEFT_CAP, { p = ctx.tipOf and (Path(ctx.tipOf) .. " (tooltip)") or Path(fs), t = s,
        k = known and "has words" or name and "game name" or nil })
end

-- The probe: one hidden FontString of our own, made once (lesson 16: no throwaway frames).
local holder, probe
local function Probe()
    if probe then return probe end
    holder = CreateFrame("Frame")
    holder:Hide()
    probe = holder:CreateFontString(nil, "BACKGROUND")
    return probe
end

-- The English's width in the same font as fs; nil when it cannot be measured.
function T.EnglishWidth(fs, en)
    local ok, w = pcall(function()
        local path, size, flags = fs:GetFont()
        if type(path) ~= "string" then return nil end
        local p = Probe()
        p:SetFont(path, size, flags or "")
        p:SetText(en)
        return p:GetUnboundedStringWidth()
    end)
    return ok and Num(w) or nil
end

-- Ours against the English: "clip", "wrap" or nil. Pure, for the checks too.
function T.ClipJudge(o, enW, en)
    if type(o) ~= "table" or not enW then return nil end
    local box, w = o.box or 0, o.w or 0
    local over = o.trunc or (o.one and box > SLACK and w > box + SLACK)
    if over then
        if box <= SLACK or enW <= box + SLACK or w > enW + WIDER then return "clip" end
        return nil                                    -- the English is cut there too: the addon's own box
    end
    if not o.one and box > SLACK and o.lines > 1 then
        local nl = select(2, Bare(en or ""):gsub("\n", ""))
        if nl == 0 and enW <= box + SLACK then return "wrap" end
    end
    return nil
end

local function Judge(fs, c, en)
    local plain = Bare(U.Plain(en) or "")
    if plain == "" or plain:find(CYR) then return end          -- not turned by the key: not ours
    local kind = T.ClipJudge(c.ours, T.EnglishWidth(fs, en), en)
    if not kind then return end
    local o = c.ours
    Add(c.m, "clip", CLIP_CAP, { p = Path(fs), t = Cut(c.sample or "", T.SAMPLE), k = kind,
        w = ("%.0f/%.0f px, %d lines; English %s"):format(o.w or 0, o.box or 0, o.lines or 1, Cut(plain, 40)) })
end

local function InCombat()
    local ok, yes = pcall(InCombatLockdown)
    return ok and yes and true or false
end

-- Each text of `list` as drawn now: fs -> its text and its font (file, size, flags).
local function Drawn(list)
    local out = {}
    for _, fs in ipairs(list) do
        local ok, t, f = pcall(function()
            local p, s, fl = fs:GetFont()
            return fs:GetText(), tostring(p) .. "|" .. tostring(s) .. "|" .. tostring(fl)
        end)
        if ok then out[fs] = { t = t, f = f } end
        T.Step()
    end
    return out
end

-- After each page's look: the candidates of this page get their English (the recipe's english(fs), else the key
-- held in code for a moment), then are judged. Only a cut or one-line-overflow candidate starts a hold, at most
-- HOLDS_CAP a module; a wrap is judged only on a page held anyway. `roots`: the page's windows; every Ukrainian text
-- on them must read Ukrainian in the same font once the key is let go (the same string), else it is listed in
-- m.back (a hold fault, lessons 67, 71). Never in a fight (lesson 36): the candidates stay open. From st.held = true on, an error
-- or a fight ends the coroutine and the run lets the key go (SelfTest.lua Restore, Finish). Yields (Settle), so
-- never call it inside a pcall.
function T.AuditEnglish(st, recipe, roots)
    local list, by, trig = {}, {}, {}
    for fs, c in pairs(T.clips) do
        T.clips[fs] = nil
        local en
        if type(recipe) == "table" and type(recipe.english) == "function" then
            local ok, v = pcall(recipe.english, fs)
            if ok and type(v) == "string" then en = v end
        end
        if en then pcall(Judge, fs, c, en)
        elseif T.Uk(fs) then
            list[#list + 1] = fs by[fs] = c
            if Over(c.ours) then trig[#trig + 1] = fs end
        end
    end
    if #list == 0 then return end
    local m = by[list[1]].m
    if #trig == 0 or InCombat() or (m.holds or 0) >= HOLDS_CAP then
        m.counts.clipOpen = (m.counts.clipOpen or 0) + #list
        return
    end
    m.holds = (m.holds or 0) + 1
    local page, seen = type(roots) == "table" and T.Snap(roots) or {}, {}
    for _, fs in ipairs(page) do seen[fs] = true end
    for _, fs in ipairs(list) do if not seen[fs] then page[#page + 1] = fs end end
    local before = Drawn(page)
    st.held = true
    pcall(U.OriginalSet, true)
    T.Settle(trig, false)
    for _, fs in ipairs(list) do
        local ok, en = pcall(function() return fs:IsVisible() and fs:GetText() or nil end)
        if ok and type(en) == "string" then pcall(Judge, fs, by[fs], en) end
        T.Step()
    end
    pcall(U.OriginalSet, false)
    st.held = false
    T.Settle(page, true)
    local after = Drawn(page)
    for _, fs in ipairs(page) do
        local b, a = before[fs], after[fs]
        if b and a and (not Bare(U.Plain(a.t) or ""):find(CYR) or a.f ~= b.f) then   -- a counter may change
            local was = Bare(U.Plain(b.t) or "")
            Add(m, "back", CLIP_CAP, { p = Path(fs), t = Cut(was, T.SAMPLE),
                w = a and a.t ~= b.t and ("now " .. Cut(Bare(U.Plain(a.t) or ""), 40)) or "font changed" })
        end
    end
end

-- A page the run opened, by name (the report says what was seen); a screenshot of it with "shots".
-- A screenshot counts only when the client says it was written (SCREENSHOT_SUCCEEDED); a failed one is counted apart.
local waiting
local shotEv = CreateFrame("Frame")
shotEv:SetScript("OnEvent", function(_, event)
    local m = waiting
    if type(m) ~= "table" then return end
    waiting = nil
    if event == "SCREENSHOT_SUCCEEDED" then m.shots = (m.shots or 0) + 1 else m.shotsFailed = (m.shotsFailed or 0) + 1 end
end)
T.shotN = 0                                           -- screenshots asked for this run (SelfTestCommand resets it)

function T.AuditPage(m, id)
    if not T.audit then return end
    m.opened = m.opened or {}
    if #m.opened < PAGES_CAP then m.opened[#m.opened + 1] = Cut(tostring(id), 40) end
    if T.shots and type(Screenshot) == "function" and T.shotN < SHOTS_CAP then
        T.shotN = T.shotN + 1
        waiting = m
        pcall(shotEv.RegisterEvent, shotEv, "SCREENSHOT_SUCCEEDED")
        pcall(shotEv.RegisterEvent, shotEv, "SCREENSHOT_FAILED")
        if not pcall(Screenshot) then waiting = nil end
        T.Wait(2, function() return waiting == nil end)   -- the file is written over the next frames
        waiting = nil
        pcall(shotEv.UnregisterEvent, shotEv, "SCREENSHOT_SUCCEEDED")
        pcall(shotEv.UnregisterEvent, shotEv, "SCREENSHOT_FAILED")
    end
end
