-- H2, part 12: step 25 (Road to Sixty 1.24.0, 2026-12-08). Run after flow_rts_mod11.lua.
-- 25: another player's tooltip (PeopleTip.lua: a head, then a list in one colour; UADD_RoadToSixty/People.lua, through
--     Tips.lua's T.Read and the gate's T.Maybe). Lines built from the pin's pieces (R.PEOPLE, by hash, flow_rts_mod12.py)
--     as PeopleTip.lua joins them, shown on GameTooltip from the stand-in's file: the single time, counts with their
--     Ukrainian plurals (1, 2, 5, 11, 21), durations in our units, a dungeon and a raid run with the code's English
--     plural letter; one part unknown, a trailing comma, Cyrillic inside, four parts, another colour: whole English.
--     The same line from other code: English. Held and off: English. Ours in a Cyrillic font. Stand-in Ukrainian for
--     its six rows, set here and taken out after (the real words come from the drafts). Mutants "peopleread",
--     "peoplegate", "peopleplural" (flow_rts_mod12.py).
-- No English of Road to Sixty here: only made-up words and numbers.
local H = HARNESS
local R = H.rtsmod
local M, U = H.rts, UADD
local ns = H.ns.UADD_RoadToSixty
local Res = R._.Res
local S = RTSStandIn

local function Cyr(s) return type(s) == "string" and s:find("[\208\209]") ~= nil end
local function Off(on) SlashCmdList.UADD(on and "rts on" or "rts off") M.wait(0.3) end

-- the six rows: stand-in Ukrainian and their sorts as the build gives them (rts_rules2.SORTS)
local UK = {
    ["Code.e585be8a"] = { "Разом у групі: |cffffffff%s|r", "t" },
    ["Code.dc16df9d"] = { "Разом у рейді: |cffffffff%s|r", "t" },
    ["Code.7c9bceaa"] = { "раз" },
    ["Code.88b3f8bf"] = { "%s {раз|рази|разів}", "v" },
    ["Code.d202446d"] = { "%s {підземелля|підземелля|підземель}", "v" },
    ["Code.ee51da92"] = { "%s {рейд|рейди|рейдів}", "v" },
}

local function Tip(line)
    local was = S.T.tipLine
    S.T.tipLine = line
    S.Tip()
    S.T.tipLine = was
    local fs = _G.GameTooltipTextLeft2
    local got, path = fs:GetText(), fs:GetFont()
    GameTooltip:Hide()
    return got, path and U.IsCyrFont(path) and true or false
end

local function Run(out, P)
    local WHITE = P.grouped:sub(-10)                      -- the head's own colour code, as the pin has it
    local function Line(head, parts) return head .. table.concat(parts, P.comma) .. P.close end
    local function Times(n) return n == 1 and P.once or (n .. P.times) end
    local function Runs(n, word) return n .. P.sp .. word .. (n == 1 and "" or "s") end
    local G = "Разом у групі: " .. WHITE
    local Rd = "Разом у рейді: " .. WHITE

    local cases = {
        { "the single time", Line(P.grouped, { Times(1) }), G .. "раз|r" },
        { "counts, a duration, dungeons", Line(P.grouped, { Times(3), "2h 15m", Runs(2, P.dungeon) }),
            G .. "3 рази, 2 год 15 хв, 2 підземелля|r" },
        { "one dungeon, five times", Line(P.grouped, { Times(5), Runs(1, P.dungeon) }), G .. "5 разів, 1 підземелля|r" },
        { "raids: days, one raid run", Line(P.raided, { Times(2), "1d 3h", Runs(1, P.raidrun) }),
            Rd .. "2 рази, 1 дн. 3 год, 1 рейд|r" },
        { "raids: 21 and 11 (plural forms)", Line(P.raided, { Times(21), "12m", Runs(11, P.raidrun) }),
            Rd .. "21 раз, 12 хв, 11 рейдів|r" },
    }
    local bad, fonts = {}, {}
    for _, c in ipairs(cases) do
        local got, cyr = Tip(c[2])
        if got ~= c[3] then bad[#bad + 1] = c[1] .. ": " .. tostring(got) end
        if not cyr then fonts[#fonts + 1] = c[1] end
    end
    Res(out, "a person's tooltip lines ours (counts, plurals, durations, runs)", #bad == 0, table.concat(bad, " ; "))
    Res(out, "a person's tooltip lines in a Cyrillic font", #fonts == 0, table.concat(fonts, " ; "))

    local english = {
        { "a part not known", Line(P.grouped, { Times(3), "2 wibbles" }) },
        { "a trailing comma", P.grouped .. Times(3) .. P.comma .. P.close },
        { "Cyrillic inside", P.grouped .. "3 рази" .. P.close },
        { "four parts", Line(P.grouped, { Times(3), "2h 15m", Runs(2, P.dungeon), Times(4) }) },
        { "another colour", P.grouped:sub(1, -11) .. "|cffff0000" .. Times(3) .. P.close },
        { "an empty list", P.grouped .. P.close },
        { "one with an s", Line(P.grouped, { Runs(1, P.dungeon) .. "s" }) },
    }
    bad = {}
    for _, c in ipairs(english) do
        local got = Tip(c[2])
        if got ~= c[2] then bad[#bad + 1] = c[1] .. ": " .. tostring(got) end
    end
    Res(out, "a person's line with one part not ours: whole English", #bad == 0, table.concat(bad, " ; "))

    local line = cases[2][2]
    GameTooltip:SetOwner(UIParent) GameTooltip:AddLine(line) GameTooltip:Show()
    local other = _G.GameTooltipTextLeft1:GetText()
    GameTooltip:Hide()
    Res(out, "the same line from other code: English", other == line, tostring(other))

    M.key(true)
    local held = Tip(line)
    M.key(false)
    Res(out, "held: English", held == line, tostring(held))
    local again = Tip(line)
    Res(out, "released: ours again", again == cases[2][3], tostring(again))
    Off(false)
    local off = Tip(line)
    Off(true)
    Res(out, "off: English", off == line, tostring(off))
end

R[25] = function()
    local out = {}
    local P = R.PEOPLE
    if type(P) ~= "table" then return Res(out, "a person's tooltip", nil, "SKIP: " .. tostring(R.PEOPLEwhy)) end
    local was = {}
    for k, v in pairs(UK) do
        was[k] = { ns.RTS[k], ns.SORT[k] }
        ns.RTS[k] = v[1]
        if v[2] then ns.SORT[k] = v[2] end
    end
    ns.Words.Forget()
    local ok, err = pcall(Run, out, P)
    for k, v in pairs(was) do ns.RTS[k], ns.SORT[k] = v[1], v[2] end
    ns.Words.Forget()
    if not ok then Res(out, "step 25 ran", false, err) end
    return out
end
