-- Step 13 for flow_eui.py (lesson 78): a slot of ours that gets a half line. The addon builds a name with a template
-- of its own that we keep English (unsorted), around a word of ours from L, then puts that into a "t" slot of a
-- template we fill. The outer line must stay whole English, not ours around the half line. Whole texts of ours (one
-- L, or one Lf we filled, Latin name inside and all) still go in. Made-up English only.
local H = HARNESS
local M = H.eui
local R = M.R

local function Res(out, name, ok, d) out[#out + 1] = { name, ok, d ~= nil and tostring(d) or "" } return out end

local OUTER, OUTER_UK = "Gizmo board: %s. Plonks stay with it.", "Дошка гаджетів: %s. Плонки лишаються з нею."
local INNER = "%s (wibbled)"                       -- the addon's own template, unsorted: Lf keeps its English
local INNER_UK = "%s (хитнуто)"

R[13] = function()
    local out = {}
    local U, ns, E, S = UADD, H.ns.UADD_EllesmereUI, EllesmereUI, EllesmereUIStandIn
    local function Key(en) return "Code." .. U.Hash(en) end
    if not ns.On() then SlashCmdList.UADD("eui on") M.wait(0.3) end
    ns.EUI[Key(OUTER)], ns.SORT[Key(OUTER)] = OUTER_UK, "t"
    ns.EUI[Key(INNER)], ns.SORT[Key(INNER)] = INNER_UK, nil
    for _, f in ipairs({ ns.Words and ns.Words.Forget, ns.Forget }) do pcall(f) end
    local name = E.L(S.T.title)                    -- ours: a fixed label through L
    local half = E.Lf(INNER, name)                 -- its own English around our word
    local got = E.Lf(OUTER, half)
    Res(out, "the inner template is unsorted: its own English around our word (the case)",
        half == INNER:format(name) and half:find("[\208\209]") ~= nil, half)
    Res(out, "a half line in a slot of ours: the whole outer line stays English", got == OUTER:format(half), got)
    Res(out, "a word of ours alone in the slot: the line is ours", E.Lf(OUTER, name) == OUTER_UK:format(name),
        E.Lf(OUTER, name))
    local who = E.Lf(S.T.who, "Quix")              -- a line we filled, a Latin name in it: whole ours
    Res(out, "a line we filled, a Latin name inside: ours in the slot", E.Lf(OUTER, who) == OUTER_UK:format(who),
        E.Lf(OUTER, who))
    local code = name .. "|cffe8b04a"              -- our word with a colour code after it (its tagged caption)
    Res(out, "our word with a colour code after it: ours", E.Lf(OUTER, code) == OUTER_UK:format(code), E.Lf(OUTER, code))
    local link = "|Hitem:1:2|h[" .. name .. "]|h"   -- our word inside a link: its code letters do not count
    Res(out, "our word inside a link: ours", E.Lf(OUTER, link) == OUTER_UK:format(link), E.Lf(OUTER, link))
    local two = name .. "|n" .. name               -- two words of ours on two lines
    Res(out, "two words of ours with a line break: ours", E.Lf(OUTER, two) == OUTER_UK:format(two), E.Lf(OUTER, two))
    local made = "Нова дошка Wibble"              -- Cyrillic with English, made by no L or Lf of ours
    Res(out, "Cyrillic with English no call of ours gave: the line stays English", E.Lf(OUTER, made) == OUTER:format(made),
        E.Lf(OUTER, made))
    ns.SORT[Key(INNER)] = "t"
    for _, f in ipairs({ ns.Words and ns.Words.Forget, ns.Forget }) do pcall(f) end
    local whole = E.Lf(INNER, name)
    Res(out, "the inner template sorted too: the whole line is ours", E.Lf(OUTER, whole) == OUTER_UK:format(INNER_UK:format(name)),
        E.Lf(OUTER, whole))
    ns.EUI[Key(OUTER)], ns.SORT[Key(OUTER)], ns.EUI[Key(INNER)], ns.SORT[Key(INNER)] = nil, nil, nil, nil
    return out
end
