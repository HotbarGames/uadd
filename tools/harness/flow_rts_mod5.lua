-- H2, part 5: steps 16 and 17 (Road to Sixty 1.21.0, 2026-12-02). Run after flow_rts_mod4.lua.
-- 16: its /rts help lines ("  /rts <command> - <what it does>", UADD_RoadToSixty/Chat.lua Help): each real command
--     of the pin (R.HELPS, read by flow_rts_mod.py at run time) printed with the addon's prefix: the command kept and
--     the rest ours when it is a text of ours, else the whole line English; held: English.
-- 17: its map's replay menu (UADD_RoadToSixty/Menu.lua) in the game's menu (menu_compositor.lua: rows lent out
--     locked; flow_rts_menu.lua): the pin's three labels (R.MODES) ours in a Cyrillic font and no forbidden access;
--     held while open: English in our font, ours on release; a menu with a row not of the three: English; off with
--     the menu open, and opened while off: English.
-- No English of Road to Sixty here: only made-up words.
local H = HARNESS
local R = H.rtsmod
local S, M, U = RTSStandIn, H.rts, UADD
local ns = H.ns.UADD_RoadToSixty
local W = ns.Words
local Res = R._.Res
local C = H.compositor

local PRE = "|cff33ff99RoadToSixty|r: "
local function Plain(s) return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function Cyr(s) return Plain(s):find("[\208\209]") ~= nil end
local function CyrFont(fs) local p = fs and fs:GetFont() return p and U.IsCyrFont(p) and true or false end
local function Off(on) SlashCmdList.UADD(on and "rts on" or "rts off") M.wait(0.3) end

R[16] = function()
    local out = {}
    if not R.HELPS then return Res(out, "/rts help lines of the pin", nil, "SKIP: " .. tostring(R.EXwhy)) end
    local ours, english, bad = 0, 0, {}
    local known
    for _, h in ipairs(R.HELPS) do
        local name, help = h[1], h[2]
        local got = M.say("  /rts " .. name .. " - " .. help)
        local uk = W.Translate(help)
        local want = PRE .. "  /rts " .. name .. " - " .. (uk or help)
        if uk then ours, known = ours + 1, known or h else english = english + 1 end
        if got ~= want or (uk and not Cyr(got)) then bad[#bad + 1] = name .. ": " .. tostring(got) end
    end
    Res(out, "/rts help lines: the command kept, what it does ours (else the whole line English)",
        ours >= 14 and english == 0 and #bad == 0, ours .. " ours, " .. english .. " English; wrong: " .. table.concat(bad, " ; "))
    local unknown = "  /rts zorp - wobble the plonk gizmo"
    Res(out, "a help line with an unknown text stays English", M.say(unknown) == PRE .. unknown, "")
    if known then
        local spaced = "  /rts zorp plonk - " .. known[2]
        Res(out, "a help line whose command has a space stays English", M.say(spaced) == PRE .. spaced, "")
        local line = "  /rts " .. known[1] .. " - " .. known[2]
        M.key(true)
        local held = M.say(line)
        M.key(false)
        Res(out, "held: a help line is English", held == PRE .. line, held)
    end
    return out
end

local function Open(labels)
    local b = S.Together(labels)
    b:GetScript("OnClick")(b)
end
-- The open menu's rows: { text, in a Cyrillic font }
local function Rows()
    local out = {}
    local r = C.rows()
    for i = 1, 10 do local fs = r[i] if fs then out[#out + 1] = { fs:GetText(), CyrFont(fs) } end end
    return out
end
local function Show(rows)
    local t = {}
    for _, r in ipairs(rows) do t[#t + 1] = tostring(r[1]) .. (r[2] and "(cyr)" or "(own)") end
    return table.concat(t, ", ")
end
-- every row is its label's text (ours: Ukrainian in a Cyrillic font; else its English)
local function Are(rows, labels, ours, font)
    if #rows ~= #labels then return false end
    for i, r in ipairs(rows) do
        local want = ours and W.Translate(labels[i]) or labels[i]
        if not want or r[1] ~= want or (ours and not Cyr(r[1])) or ((ours or font) and not r[2]) then return false end
    end
    return true
end

R[17] = function()
    local out = {}
    if not R.MODES then return Res(out, "replay menu labels of the pin", nil, "SKIP: " .. tostring(R.EXwhy)) end
    local modes, bad0 = { R.MODES[1], R.MODES[2], R.MODES[3] }, #C.bad
    Open(modes)
    local rows = Rows()
    Res(out, "replay menu: its 3 rows ours, in a Cyrillic font", Are(rows, modes, true), Show(rows))
    M.key(true)
    rows = Rows()
    Res(out, "replay menu held while open: its English, our font kept", Are(rows, modes, false, true), Show(rows))
    M.key(false)
    rows = Rows()
    Res(out, "replay menu let go: ours again", Are(rows, modes, true), Show(rows))
    C.close()
    local other = { modes[1], modes[2], "Wibble plonk" }
    Open(other)
    rows = Rows()
    Res(out, "a menu with a row not of the three: all English", Are(rows, other, false), Show(rows))
    C.close()
    Open(modes)
    Off(false)
    rows = Rows()
    Res(out, "off with the menu open: its English", Are(rows, modes, false), Show(rows))
    C.close()
    Open(modes)
    rows = Rows()
    Res(out, "opened while off: its English", Are(rows, modes, false), Show(rows))
    C.close()
    Off(true)
    Open(modes)
    rows = Rows()
    Res(out, "on again: ours", Are(rows, modes, true), Show(rows))
    C.close()
    local bad = {}
    for i = bad0 + 1, #C.bad do bad[#bad + 1] = C.bad[i] end
    Res(out, "no forbidden access on a lent row (SetFont, CreateFontString)", #bad == 0, table.concat(bad, " ; "))
    return out
end
