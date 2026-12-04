-- More steps of flow_eui.py (flow_eui.lua is full), run after flow_eui.lua on the same game.
-- 8 a window drawn once ("EUI" name, as its setup wizard) in English while the module was off: ours after on, the
--   English in UADD's font while held, ours on release, the English and the addon's own font after off
-- 9 the same while our font is not in yet (module on): English; ours once the font goes in, with no redraw
-- Both windows keep the Latin face they were drawn in (the stand-in's refresh, as the real one, re-fonts nothing):
-- ours must bring its own font on that line, or it would draw boxes.
local H = HARNESS
local M = H.eui
local WIZ, POP = "Wobbly setup gizmo", "Plonky gizmo notice"
local UK = { wiz = "Хиткий майстер гаджетів", pop = "Плонкова примітка гаджета" }

local function Res(out, name, ok, d) out[#out + 1] = { name, ok, d ~= nil and tostring(d) or "" } return out end
local function Uadd(cmd) SlashCmdList.UADD("eui " .. cmd) M.wait(0.3) end
local function Put(en, uk) local ns = H.ns.UADD_EllesmereUI ns.EUI["Code." .. UADD.Hash(en)] = uk end
local function Own(fs) local p = fs:GetFont() return p == EllesmereUI.OWN_FONT or p == EllesmereUI.BLIZZ_FONT, p end
local function Cyr(fs) local p = fs:GetFont() return UADD.IsCyrFont(p), p end
local function Boxes() local list = H.cyrBoxes(20) return #list == 0, table.concat(list, " | "):sub(1, 300) end

M.R[8] = function()
    local out, S = {}, EllesmereUIStandIn
    Put(WIZ, UK.wiz)
    Uadd("off")
    local fs = S.Once("EUIStandWizard", WIZ)
    Res(out, "a window drawn once while off: English", fs:GetText() == WIZ, fs:GetText())
    Uadd("on")
    Res(out, "on: the window drawn once is ours with no redraw", fs:GetText() == UK.wiz, fs:GetText())
    Res(out, "on: in a Cyrillic font", Cyr(fs))
    Res(out, "on: no boxes", Boxes())
    M.key(true)
    Res(out, "held: its English at once", fs:GetText() == WIZ, fs:GetText())
    Res(out, "held: the English stays in UADD's font", Cyr(fs))
    M.key(false)
    Res(out, "release: ours again", fs:GetText() == UK.wiz, fs:GetText())
    Uadd("off")
    Res(out, "off: its English", fs:GetText() == WIZ, fs:GetText())
    Res(out, "off: the addon's own font", Own(fs))
    Uadd("on")
    Res(out, "on again: ours", fs:GetText() == UK.wiz, fs:GetText())
    Res(out, "on again: in a Cyrillic font, no boxes", Cyr(fs) and Boxes())
    return out
end

M.R[9] = function()
    local out, S = {}, EllesmereUIStandIn
    local F = H.ns.UADD_EllesmereUI.Fonts
    Put(POP, UK.pop)
    F.Remove()                                   -- on, but our font not in yet (its refresh waits for a fight's end)
    local fs = S.Once("EUIStandPopup", POP)
    Res(out, "drawn before our font is in: English", fs:GetText() == POP, fs:GetText())
    F.Install()
    M.wait(0.3)
    Res(out, "our font goes in: ours with no redraw", fs:GetText() == UK.pop, fs:GetText())
    Res(out, "our font goes in: in a Cyrillic font", Cyr(fs))
    Res(out, "our font goes in: no boxes", Boxes())
    return out
end
