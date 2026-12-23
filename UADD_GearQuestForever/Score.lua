-- UADD - GearQuest Forever: a player's score line is whole Ukrainian or whole English (GearQuest 1.5.7, PlayerScore.lua).
--
-- GearQuest puts a score and a spec into one line in three places: a line it adds to a player's tooltip, a row on the
-- character window and a row on the inspect window. The spec comes from its own lists or from the other player's
-- GearQuest (always in English there), so it is no free slot: a spec with no word of ours would make a half line.
--   * Its function runs once with that line all English, and notes the words it asks for. When each has a word of
--     ours (the template; the spec by Specs.lua Sp.Word; a custom spec's "<custom>-<spec>"), it runs again in ours.
--     The words it asks for before the line (its score's sums) get the usual answers.
--   * The tooltip: both runs add their line to a stand-in tooltip, then one of them goes on the real one. We hook
--     nothing of GameTooltip and set no font there: a tooltip line draws in the game's font family, whose Cyrillic
--     member draws our letters (lesson 54), so a line used again for another text has its own font.
--   * The two rows are GearQuest's own labels: our font goes on before our text, since GearQuest measures it (lesson
--     45); no font took: English. English again: its own font back (held: ours stays, U.FontsKept).
--   * On, off and the hold key: the two rows are made again by GearQuest; the tooltip line on screen changes only
--     while it still holds the text we gave (lessons 23, 88).
-- What it sends to other players is not touched: it reads its own English name (GQ.Spec:GetSpecEnglishLabel).
-- The wraps go on only while the module is on and come off exactly (lesson 37). An error of ours gives GearQuest's
-- English line. No English of GearQuest is stored here.

local _, ns = ...
local U = UADD
local Sc = {}
ns.Score = Sc

local CYR = "[\208-\210]"
-- Its templates by hash: how many specs each holds, and the one that builds a custom spec's name.
local LINE = { ["L.daf617f6"] = 1, ["L.3dd7482d"] = 0, ["L.c1d4274d"] = 1, ["L.d1b1a524"] = 0 }
local CUSTOM = "L.13d94645"
local kinds, nkinds = {}, 0       -- key -> spec slots of a line, "custom" or false
local mode, line, words, answers  -- the run now: "en" or "uk"; its template; the keys asked after it; key -> ours
local shown                       -- the tooltip line we gave last: { tip, fs, en, uk }

local function Fault(err)
    pcall(U.ReportError, tostring(err))
    pcall(U.Fault, "gq", tostring(err))
end

-- ── Words ─────────────────────────────────────────────────────────────────────────────────────

local function Kind(key)
    local k = kinds[key]
    if k == nil then
        local h = #key < 200 and "L." .. U.Hash(key)
        k = h and (LINE[h] or h == CUSTOM and "custom") or false
        if nkinds >= 256 then wipe(kinds); nkinds = 0 end
        kinds[key], nkinds = k, nkinds + 1
    end
    return k
end

-- Locale.lua's lookup asks this while its function runs: ours, or nil for its English. A spec label of its lists is
-- ours already (Locale.lua Specs): its English back in the English run.
local function Hook(key)
    local kind = Kind(key)
    if type(kind) == "number" then
        line, words = key, {}
    elseif not line then
        return ns.Loc.Ours(key)
    else
        words[#words + 1] = key
    end
    if mode == "uk" then return answers and answers[key] or nil end
    return key:find(CYR) and (ns.Loc.Back()[key] or ns.Specs.Label(key, true)) or nil
end

-- key -> ours for the line just made, or nil when one of its words has none.
local function Resolve()
    if not line then return nil end
    local Loc, out, specs = ns.Loc, {}, 0
    local function Template(key) return Loc.Ours(key) or Loc.Spec(key) end
    out[line] = Template(line)
    if not out[line] then return nil end
    for _, key in ipairs(words) do
        local uk
        if Kind(key) == "custom" then
            uk = Template(key)
        else
            specs = specs + 1
            uk = key:find(CYR) and not key:find("%a") and key or Loc.Ours(key) or ns.Specs.Word(key)
        end
        if not uk then return nil end
        out[key] = uk
    end
    return specs == Kind(line) and out or nil
end

-- One run of its own function; ok and its error.
local function Pass(md, map, own, ...)
    local was = ns.Loc.block
    mode, answers, line, words = md, map, nil, nil
    ns.Loc.block = Hook
    local ok, err = pcall(own, ...)
    ns.Loc.block = was
    mode, answers = nil, nil
    return ok, err
end

-- ── The two rows ──────────────────────────────────────────────────────────────────────────────

local kept = setmetatable({}, { __mode = "k" })      -- a row's label -> its font before ours (U.CyrFix)

-- The label of the row that function has just filled (its own getter makes a row only once).
local function Label(PS, getter)
    local row = type(PS) == "table" and type(PS[getter]) == "function" and PS[getter](PS)
    local fs = type(row) == "table" and row.text
    return type(fs) == "table" and type(fs.GetFont) == "function" and fs or nil
end

local function Row(getter)
    return function(own, PS, ...)
        local ok, err = Pass("en", nil, own, PS, ...)
        if not ok then error(err, 0) end                              -- its own error, as it gave it
        local good, map = pcall(Resolve)
        if not good then Fault(map) end
        local got, fs = pcall(Label, PS, getter)
        if not got then Fault(fs) end
        if not got or not fs then return end
        if not good or not map then U.CyrUnfix(fs, kept) return end
        if not U.CyrFix(fs, kept) then return end
        ok, err = Pass("uk", map, own, PS, ...)
        if ok then return end
        Fault(err)
        Pass("en", nil, own, PS, ...)
        U.CyrUnfix(fs, kept)
    end
end

-- ── The tooltip ───────────────────────────────────────────────────────────────────────────────

-- A stand-in for the tooltip: it keeps the lines added; every other call goes to the real one.
local function Collect(tip)
    local lines = {}
    return setmetatable({ AddLine = function(_, ...) lines[#lines + 1] = { n = select("#", ...), ... } end },
        { __index = function(_, k)
            local v = tip[k]
            if type(v) ~= "function" then return v end
            return function(_, ...) return v(tip, ...) end
        end }), lines
end

local function Note(tip, en, uk)
    local name, n = tip:GetName(), tip:NumLines()
    if U.Secret(name) or U.Secret(n) or type(name) ~= "string" then return end
    local fs = rawget(_G, name .. "TextLeft" .. tostring(n))
    if type(fs) == "table" and U.Plain(en) and U.Plain(uk) then shown = { tip = tip, fs = fs, en = en, uk = uk } end
end

local function Tip(own, self, tip, ...)
    if type(tip) ~= "table" then return own(self, tip, ...) end
    local stand, en = Collect(tip)
    local ok, err = Pass("en", nil, own, self, stand, ...)
    local uk
    if ok and #en == 1 then
        local good, map = pcall(Resolve)
        if good and map then
            local other, lines = Collect(tip)
            local ok2, err2 = Pass("uk", map, own, self, other, ...)
            if not ok2 then Fault(err2) end
            if ok2 and #lines == 1 then uk = lines end
        elseif not good then
            Fault(map)
        end
    end
    for _, l in ipairs(uk or en) do tip:AddLine(unpack(l, 1, l.n)) end
    if uk then
        local good, e = pcall(Note, tip, en[1][1], uk[1][1])
        if not good then Fault(e) end
    end
    if not ok then error(err, 0) end
end

-- The line on screen, in the language now.
local function Swap(on)
    local s = shown
    if not s then return end
    if not U.Yes(s.tip:IsShown()) then shown = nil return end
    local was, want = on and s.en or s.uk, on and s.uk or s.en
    if U.Plain(s.fs:GetText()) ~= was then return end                 -- the line holds another text by now
    s.fs:SetText(want)
    s.tip:Show()                                                      -- its size for the new text
end

-- ── The wraps ─────────────────────────────────────────────────────────────────────────────────

local PARTS = { AddToTooltip = Tip, UpdateStatsLine = Row("EnsureStatsRow"),
    UpdateInspectLine = Row("EnsureInspectRow") }
local under = setmetatable({}, { __mode = "k" })     -- each wrap of ours -> the function right under it

local function Scores()
    local g = ns.Loc.Addon()
    local PS = g and rawget(g, "PlayerScore")
    return type(PS) == "table" and PS or nil
end

local function Make(run)
    local mine
    mine = function(...)
        local own = under[mine]
        if mode or not ns.On() or not ns.Loc.InForce() then return own(...) end
        return run(own, ...)
    end
    return mine
end

function Sc.Install()
    local PS = ns.On() and Scores()
    if not PS then return end
    for name, run in pairs(PARTS) do
        local cur = rawget(PS, name)
        if type(cur) == "function" and not under[cur] then
            local mine = Make(run)
            under[mine] = cur
            PS[name] = mine
        end
    end
end

-- Off: its own functions back; a later wrapper stays (ours under it passes every call while the module is off).
function Sc.Restore()
    local PS = Scores()
    if not PS then return end
    for name in pairs(PARTS) do
        while under[rawget(PS, name)] do PS[name] = under[rawget(PS, name)] end
    end
end

-- A switch (on, off, the hold key), never in combat (Module.lua): what is on screen is made again. A hidden window's
-- row is made by GearQuest when it shows.
function Sc.Sync(on)
    U.SafeCall(Swap, on)
    local PS = Scores()
    if not PS then return end
    if type(PS.UpdateStatsLineIfShown) == "function" then U.SafeCall(PS.UpdateStatsLineIfShown, PS) end
    local inspect = rawget(_G, "InspectFrame")
    if type(inspect) == "table" and U.Yes(inspect:IsShown()) and type(PS.UpdateInspectLine) == "function" then
        U.SafeCall(PS.UpdateInspectLine, PS)
    end
    if on then return end
    for fs in pairs(kept) do U.SafeCall(U.CyrUnfix, fs, kept) end
end
