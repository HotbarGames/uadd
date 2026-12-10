-- Step 16 of flow_dt.py (a fresh game): game names in Details' rows (UADD_Details/Names.lua), added to HARNESS.dt of
-- flow_dt.lua. Made-up spells, NPCs and a zone behind stubs of UADD.UALL.Spell / Npc / Zone (lesson 20); a "wait"
-- answer while `waiting`. Each name is known by its row's source (lessons 13, 56), never by its words.
local H = HARNESS
local M = H.dt
local R = M.R
local CyrFont, Res, Show, Uadd, Same = M.h.CyrFont, M.h.Res, M.h.Show, M.h.Uadd, M.h.Same

local SPELLS = { ["Wobble Bolt"] = "Хиткий удар", ["Gizmo Strike"] = "Удар гаджета" }
local NPCS = { ["Plonk Warden"] = "Наглядач плонку", ["Zorp the Wobbly"] = "Зорп Хиткий", ["Zorp"] = "Зорп" }
local ZONES = { ["Fizzle Marsh"] = "Шиплячі болота" }
local waiting = false
local PET = " (|cFFAAAAAAFluffy|r)"
local BPET = " |cFFCCBBBB|Tx:14|t Fluffy|r"

local function Stubs()
    local function Route(t) return function(en) if waiting then return nil, true end return t[en] end end
    UADD.UALL.Spell, UADD.UALL.Npc, UADD.UALL.Zone = Route(SPELLS), Route(NPCS), Route(ZONES)
    UADD.UALL.IsAvailable = function() return true end   -- a source is on: its "not now" is a real wait
    UADD.NameForget()
end

local function Texts(box) local t = {} for i, l in ipairs(box.lines) do t[i] = l.Name:GetText() end return t end

local function TipData()
    local S = M.S
    return {
        { name = S.T.tipHead, isHeader = true },
        { name = "Wobble Bolt" },
        { name = "Gizmo Strike" .. PET },
        { name = "Plonk Warden" },                      -- a spell row named like an NPC: the spell route has none
        { name = "Wibble Nonsense" },                   -- unknown
        { name = "Wobble Bolt (Fluffy)" },              -- a shape it never draws
        { name = "Plonk Warden", data = {} },           -- after the targets head: an NPC
        { name = "Wobble Bolt", data = {} },            -- a target named like a spell: the NPC route has none
    }
end
local function TipWant(uk)
    if not uk then
        local w = {}
        for i, r in ipairs(TipData()) do w[i] = r.name end
        return w
    end
    return { M.h.UK.tipHead, "Хиткий удар", "Удар гаджета" .. PET, "Plonk Warden", "Wibble Nonsense",
        "Wobble Bolt (Fluffy)", "Наглядач плонку", "Wobble Bolt" }
end
-- Cyrillic only in a Cyrillic font; a row with Latin letters left is English or holds only the pet's name and codes.
local function Fonts(boxes)
    local bad = {}
    for _, b in ipairs(boxes) do
        for _, l in ipairs(b.lines) do
            local t = l.Name:GetText()
            if M.h.Cyr(t) and not CyrFont(l.Name) then bad[#bad + 1] = "font: " .. t end
            if not M.h.Cyr(t) and CyrFont(l.Name) then bad[#bad + 1] = "ours left: " .. tostring(t) end
        end
    end
    return bad
end

R[16] = function()
    M.inject()
    Stubs()
    local S, ns = M.S, M.ns
    local out = {}
    local tip = S.TipRows(TipData()) M.wait(0.3)
    S.TipRows(TipData()) M.wait(0.1)
    Res(out, "bar tooltip: spell and target rows by their row, the pet's name kept, unknown and odd shapes English",
        Same(Texts(tip), TipWant(true)) and CyrFont(tip.lines[2].Name) and CyrFont(tip.lines[7].Name), Show(Texts(tip)))
    Res(out, "bar tooltip: its data stays English (draw only)", tip.data[2].name == "Wobble Bolt" and tip.data[7].name == "Plonk Warden", "")

    local spells = S.Section(1, { { name = "Wobble Bolt" }, { name = "|Tx:14|t Gizmo Strike" }, { name = "Gizmo Strike" .. BPET },
        { name = "Wobble Bolt (Quix)" } })
    local players = S.Section(2, { { name = "Plonk Warden" }, { name = S.NAME } })
    local segs = S.Section(3, { { name = "(!) Plonk Warden" }, { name = "Zorp the Wobbly" } })
    local targets = S.Section(5, {
        { name = "Zorp", data = { combatSpellDetails = { unitName = "Zorp", isMob = false } } },              -- a player healed
        { name = "Zorp the Wobbly", data = { combatSpellDetails = { unitName = "Zorp the Wobbly", isMob = true } } },
        { name = "Plonk Warden", data = { combatSpellDetails = { unitName = S.NAME } } } })                    -- an enemy source
    M.wait(0.3)
    for id, b in pairs(S.sections) do S.Section(id, b.data) end
    M.wait(0.1)
    local got = { Texts(spells), Texts(players), Texts(segs), Texts(targets) }
    local want = { { "Хиткий удар", "|Tx:14|t Удар гаджета", "Удар гаджета" .. BPET, "Wobble Bolt (Quix)" },
        { "Plonk Warden", S.NAME }, { "(!) Наглядач плонку", "Зорп Хиткий" }, { "Zorp", "Зорп Хиткий", "Наглядач плонку" } }
    local bad = {}
    for i = 1, 4 do if not Same(got[i], want[i]) then bad[#bad + 1] = Show(got[i]) end end
    Res(out, "breakdown: spells, segments and enemies ours; a player (by the players section, by its row's unit) as typed",
        #bad == 0, Show(bad))

    S.sessions[1], S.sessions[2] = { name = "Plonk Warden" }, { name = "(!) Zorp the Wobbly" }
    S.hashes.a = { sessionName = "Arena 1", zoneName = "Fizzle Marsh" }
    ns.Names.Forget()
    S.SegmentMenu({ "Plonk Warden", "(!) Zorp the Wobbly", "Fizzle Marsh", "Gizmo Strike" }) M.wait(0.3)
    local menu = {}
    for i = 1, 4 do menu[i] = S.Cool.lines[i].L:GetText() end
    Res(out, "segments menu: a session's NPC and zone ours, the mark kept; a line that is no session English",
        Same(menu, { "Наглядач плонку", "(!) Зорп Хиткий", "Шиплячі болота", "Gizmo Strike" }) and CyrFont(S.Cool.lines[1].L), Show(menu))

    M.key(true)
    local held = Texts(tip)
    M.key(false)
    Uadd("off")
    local off = Texts(tip)
    Uadd("on") M.wait(0.3)
    Res(out, "held and off: the English rows; on: ours again", Same(held, TipWant(false)) and Same(off, TipWant(false))
        and Same(Texts(tip), TipWant(true)), Show(held) .. " || " .. Show(off) .. " || " .. Show(Texts(tip)))

    -- Not now: English, never kept; the same text asked again later is ours.
    waiting = true UADD.NameForget()
    local wt = S.TipRows({ { name = "Gizmo Strike" } }) M.wait(0.1)
    local first = wt.lines[1].Name:GetText()
    waiting = false
    S.TipRows({ { name = "Gizmo Strike" } }) M.wait(0.1)
    Res(out, "a name not ready yet: English, then ours on the next refresh", first == "Gizmo Strike"
        and wt.lines[1].Name:GetText() == "Удар гаджета", tostring(first) .. " -> " .. tostring(wt.lines[1].Name:GetText()))
    local fb = Fonts({ tip, spells, players, segs, targets })
    Res(out, "rows: Cyrillic only in a Cyrillic font, the English in its own", #fb == 0, Show(fb))
    return out
end
