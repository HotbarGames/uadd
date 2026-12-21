-- Step 16 of flow_bw.py (2026-12-21, the owner's shot: the LittleWigs tab's boss select showed the chosen boss ours on
-- its button, but its open list English; lesson 13 again). A raid or dungeon tab's boss select is AceGUI's DropdownGroup
-- (BigWigs' BossDropdownGroup) whose list is each boss module's displayName by its key. Its open list's rows are AceGUI
-- items, pooled and lent: a row that is a boss module's name (its key a boss module's, its English that module's
-- displayName) asks the name route, as the button does; a boss no source has stays English, and so does a row whose key
-- is no boss module (a name the player typed). The keys stay English: a row picked reports its English key. The hold
-- key and off give the English back. Made-up names only.
local H = HARNESS
local M = H.bw
local R, h = M.R, M.h
local Res, Show, Uadd, CyrFont, Seen, BOSSUK = h.Res, h.Show, h.Uadd, h.CyrFont, h.Seen, h.BOSSUK

local function Rows(g)
    local t = {}
    for i, item in ipairs(g.dropdown.pullout.items) do t[i] = item end
    return t
end
local function Texts(rows) local t = {} for i, r in ipairs(rows) do t[i] = Seen(r.text) end return t end

R[16] = function()
    local out = {}
    local S, ns = M.S, M.ns
    if not ns.On() then Uadd("on") end
    if not H.bwLoad("BigWigs_Options") or not S.AceGUI then
        return Res(out, "the boss select's list", nil, "SKIP: the pinned BigWigs_Options libraries are not installed")
    end
    local B, NB, PLAYER = S.BOSS, S.NOBOSS, "wibble profile"
    S.bosses[B] = { moduleName = B, displayName = B }
    S.bosses[NB] = { moduleName = NB, displayName = NB }
    local list = { [B] = B, [NB] = NB, [PLAYER] = B }          -- the last: no boss module's key, a name like a boss's
    local order = { B, NB, PLAYER }
    local o = S.OpenOptions()
    S.SelectTab("raid")
    local g = S.BossSelect(o.tabs.children[1], list, order)
    M.wait(0.4)
    local rows = Rows(g)
    local seen = Texts(rows)
    Res(out, "the button: the chosen boss is the name route's word", Seen(g.dropdown.text) == BOSSUK[B],
        tostring(Seen(g.dropdown.text)))
    Res(out, "the open list: a boss row is the name route's word (as on the button), in a Cyrillic font", #rows == 3
        and seen[1] == BOSSUK[B] and CyrFont(rows[1].text) and ns.Gui.Inside(rows[1].frame) and true or false, Show(seen))
    Res(out, "a boss no source has stays English, in the addon's font", seen[2] == NB and not CyrFont(rows[2].text),
        tostring(seen[2]))
    Res(out, "a row whose key is no boss module (the player's name, like a boss's) stays as typed (lesson 13)",
        seen[3] == B and not CyrFont(rows[3].text), tostring(seen[3]))
    Res(out, "keys and the list stay English", rows[1].userdata.value == B and g.dropdown.list[B] == B
        and g.dropdown.value == B, Show({ rows[1].userdata.value, g.dropdown.list[B], g.dropdown.value }))
    M.key(true)
    local held = Texts(rows)
    M.key(false)
    Res(out, "hold key: the boss row English while held, ours after", held[1] == B and Seen(rows[1].text) == BOSSUK[B],
        Show({ held[1], Seen(rows[1].text) }))
    Uadd("off")
    local off = { Seen(rows[1].text), CyrFont(rows[1].text) }
    Uadd("on")
    Res(out, "off: the boss row English, the addon's font back", off[1] == B and not off[2], Show(off))
    rows[2].frame:GetScript("OnClick")(rows[2].frame)            -- the player picks the second boss
    M.wait(0.2)
    Res(out, "a row picked reports its English key", S.picked == NB and g.dropdown.value == NB, Show({ S.picked, g.dropdown.value }))
    S.bosses[B], S.bosses[NB] = nil, nil
    S.CloseOptions()
    M.wait(0.2)
    Res(out, "no mixed line, no Cyrillic in a Latin font", #h.Drawn() == 0, table.concat(h.Drawn(), "; "))
    return out
end
