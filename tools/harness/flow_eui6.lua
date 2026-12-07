-- Step 14 for flow_eui.py (lesson 56 again): game names in EllesmereUI's texts. A template's `n` slot asks the
-- names core (U.NameText: ClassicUA first, then UALL Forever); a row that is one whole game name drawn alone
-- (ns.EUI_NAMES, data/names.lua) asks it for that one kind. A name a source gives: ours. No answer, a "wait" or an
-- answer with Latin left: the whole line English; a wait is asked again, never kept. Made-up names only; each case
-- has its own names, and every reset calls U.NameForget and the module's forget (lesson 20 again).
local H = HARNESS
local M = H.eui
local R = M.R

local function Res(out, name, ok, d) out[#out + 1] = { name, ok, d ~= nil and tostring(d) or "" } return out end

local NEAR, NEAR_UK = "Wobble camp near %s", "Табір хитання біля: %s"
local KNOWN = {
    Zone = { ["Plonkmoor"] = "Плонкове болото", ["Latinmoor"] = "Латинське moor", ["Waitmoor"] = "Чекальне болото" },
    Item = { ["Gizmo Wrench"] = "Гаджетний ключ", ["Latin Wrench"] = "Латинський wrench",
        ["Waiting Wrench"] = "Ключ чекання" },
}
local waiting = { Waitmoor = true, ["Waiting Wrench"] = true }

R[14] = function()
    local out = {}
    local U, ns, E = UADD, H.ns.UADD_EllesmereUI, EllesmereUI
    local function Key(en) return "Code." .. U.Hash(en) end
    local function Forget()
        pcall(U.NameForget)
        for _, f in ipairs({ ns.Words and ns.Words.Forget, ns.Forget }) do pcall(f) end
    end
    if not ns.On() then SlashCmdList.UADD("eui on") M.wait(0.3) end
    local UA = U.UALL
    local was = { Spell = UA.Spell, Item = UA.Item, Npc = UA.Npc, Zone = UA.Zone, Quest = UA.Quest,
        IsAvailable = UA.IsAvailable }
    local open, asked = false, {}
    local function Route(kind)
        return function(a, b)
            local en = kind == "Quest" and b or a
            asked[en] = (asked[en] or 0) + 1
            if waiting[en] and not open then return nil, true end
            return KNOWN[kind] and KNOWN[kind][en] or nil
        end
    end
    for _, k in ipairs({ "Spell", "Item", "Npc", "Zone", "Quest" }) do UA[k] = Route(k) end
    UA.IsAvailable = function() return true end
    ns.EUI[Key(NEAR)], ns.SORT[Key(NEAR)] = NEAR_UK, "n"
    local rows = { "Gizmo Wrench", "Nobody's Wrench", "Latin Wrench", "Waiting Wrench" }
    ns.EUI_NAMES = ns.EUI_NAMES or {}
    for _, en in ipairs(rows) do ns.EUI_NAMES[Key(en)] = "item" end
    Forget()
    local ok, err = pcall(function()
        -- an `n` slot
        Res(out, "n slot: a name a source gives, the line ours", E.Lf(NEAR, "Plonkmoor") == NEAR_UK:format("Плонкове болото"),
            E.Lf(NEAR, "Plonkmoor"))
        Res(out, "n slot: a name no source has, the whole line English", E.Lf(NEAR, "Nowhere Fen") == NEAR:format("Nowhere Fen"),
            E.Lf(NEAR, "Nowhere Fen"))
        Res(out, "n slot: an answer with Latin left, the whole line English",
            E.Lf(NEAR, "Latinmoor") == NEAR:format("Latinmoor"), E.Lf(NEAR, "Latinmoor"))
        local first = E.Lf(NEAR, "Waitmoor")
        Res(out, "n slot: a wait, the whole line English", first == NEAR:format("Waitmoor"), first)
        open = true
        local later = E.Lf(NEAR, "Waitmoor")
        Res(out, "n slot: the wait is not kept, asked again: ours", later == NEAR_UK:format("Чекальне болото"), later)
        Res(out, "n slot: digits only pass as they are", E.Lf(NEAR, "42") == NEAR_UK:format("42"), E.Lf(NEAR, "42"))
        open = false
        Forget()
        -- a whole-name row (data/names.lua)
        Res(out, "names row: a name a source gives, ours", E.L("Gizmo Wrench") == "Гаджетний ключ", E.L("Gizmo Wrench"))
        Res(out, "names row: a name no source has, English", E.L("Nobody's Wrench") == "Nobody's Wrench",
            E.L("Nobody's Wrench"))
        Res(out, "names row: an answer with Latin left, English", E.L("Latin Wrench") == "Latin Wrench", E.L("Latin Wrench"))
        local w1 = E.L("Waiting Wrench")
        Res(out, "names row: a wait, English", w1 == "Waiting Wrench", w1)
        open = true
        local w2 = E.L("Waiting Wrench")
        Res(out, "names row: the wait is not kept, asked again: ours", w2 == "Ключ чекання", w2)
        Res(out, "names row: not one of its rows, the same words stay English",
            E.L("Gizmo Wrench and more") == "Gizmo Wrench and more", E.L("Gizmo Wrench and more"))
        SlashCmdList.UADD("eui off") M.wait(0.3)
        Res(out, "names row and n slot: off, English", E.L("Gizmo Wrench") == "Gizmo Wrench"
            and E.Lf(NEAR, "Plonkmoor") == NEAR:format("Plonkmoor"), E.L("Gizmo Wrench"))
        SlashCmdList.UADD("eui on") M.wait(0.3)
        Res(out, "names row: on again, ours", E.L("Gizmo Wrench") == "Гаджетний ключ", E.L("Gizmo Wrench"))
    end)
    if not ok then Res(out, "the step ran", false, err) end
    for k, f in pairs(was) do UA[k] = f end
    ns.EUI[Key(NEAR)], ns.SORT[Key(NEAR)] = nil, nil
    for _, en in ipairs(rows) do ns.EUI_NAMES[Key(en)] = nil end
    Forget()
    return out
end
