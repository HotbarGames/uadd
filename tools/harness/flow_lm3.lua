-- Step 19 of flow_lm.py (a game of its own): the two menu buttons on the World Map's title bar (stand-in Menu.lua).
-- Run after flow_lm.lua and flow_lm2.lua: helpers from M.lib. Their two real words come fed by role (F.zones,
-- F.dungeons); ours for them is the module's real data (never made up here).
local H = HARNESS
local M = H.lm
local R, L = M.R, M.lib
local CyrFont, Res, Key, Uadd = L.CyrFont, L.Res, L.Key, L.Uadd
local S, ns, F
local before = M.onEnv
M.onEnv = function(s, u, n, t, f)
    if before then before(s, u, n, t, f) end
    S, ns, F = s, n, f
end

-- The addon's fit, exactly: the label as wide as its text (up to 200) or the fixed width, the button 12 more, the
-- text not cut; the holder as wide as the two buttons and their gaps.
local function Fits(b, fixed)
    local fs = b.Text
    local sw, w = fs:GetStringWidth(), fs:GetWidth()
    local want = fixed or math.min(sw, 200)
    return math.abs(w - want) < 0.5 and math.abs(b:GetWidth() - (want + 12)) < 0.5 and sw <= w + 0.5
end
local function Holder() return math.abs(S.holder:GetWidth() - (18 + S.cont:GetWidth() + S.zone:GetWidth())) < 0.5 end
local function Say(b) return tostring(b.Text:GetText()) .. " / " .. tostring(b.Text:GetFont()) .. " / w "
    .. tostring(b.Text:GetWidth()) .. " text " .. tostring(b.Text:GetStringWidth()) .. " button " .. tostring(b:GetWidth()) end
local function Boxes() local b = H.cyrBoxes(3) return #b == 0, table.concat(b, "; ") end

-- A button of the same shape made by other code (this file: not the addon's), its label set to the same word.
local function Other(word)
    local bar = CreateFrame("Frame", nil, WorldMapFrame)
    local holder = CreateFrame("Frame", nil, bar)
    local b = CreateFrame("Button", nil, holder)
    b.Text = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    b.Text:SetText(word)
    return b
end

-- 19 the title bar's menu buttons: its two words ours in a Cyrillic font, sized by its own fit; game names left;
-- held, released, off, on; a look-alike of other code left alone
function R.menu()
    if not M.fed() then return { { "the map title bar's menu buttons", nil, "SKIP: the real labels are not readable" } } end
    M.inject()
    local out = {}
    local ukZ, ukD = ns.LM[Key(F.zones)], ns.LM[Key(F.dungeons)]
    if type(ukZ) ~= "string" or type(ukD) ~= "string" then
        return Res(out, "the module's data has its two menu words", false, tostring(ukZ) .. " / " .. tostring(ukD))
    end
    S.UpdateMenus(nil, nil)
    local c, z = S.cont, S.zone
    Res(out, "the zone button's word is ours, in a Cyrillic font, sized by its own fit",
        z.Text:GetText() == ukZ and CyrFont(z.Text) and Fits(z) and Holder(), Say(z))
    Res(out, "the dungeon list's word is ours, in a Cyrillic font, inside its measured width",
        c.Text:GetText() == ukD and CyrFont(c.Text) and Fits(c, S.contWidth), Say(c))
    Res(out, "shown: no boxes", Boxes())
    z:Disable()
    Res(out, "a grey (disabled) button keeps ours in a Cyrillic font", z.Text:GetText() == ukZ and CyrFont(z.Text), Say(z))
    z:Enable()
    S.UpdateMenus(S.CONTS[2], "Fizzle Marsh")
    Res(out, "game names on them stay as set, in their own font",
        z.Text:GetText() == "Fizzle Marsh" and not CyrFont(z.Text) and c.Text:GetText() == S.CONTS[2]
            and not CyrFont(c.Text) and Fits(z), Say(z) .. " | " .. Say(c))
    S.UpdateMenus(nil, nil)
    Res(out, "its word again: ours", z.Text:GetText() == ukZ and CyrFont(z.Text) and Fits(z), Say(z))
    M.key(true)
    Res(out, "held: its English, in our font, the button fitted to it",
        z.Text:GetText() == F.zones and c.Text:GetText() == F.dungeons and CyrFont(z.Text) and Fits(z) and Holder()
            and Fits(c, S.contWidth), Say(z) .. " | " .. Say(c))
    S.UpdateMenus(nil, nil)
    local redrawn = z.Text:GetText() == F.zones
    Res(out, "held: no boxes", Boxes())
    M.key(false)
    Res(out, "held, redrawn: English; released: ours again, fitted",
        redrawn and z.Text:GetText() == ukZ and c.Text:GetText() == ukD and CyrFont(z.Text) and Fits(z) and Holder(), Say(z))
    Uadd("off")
    local off = z.Text:GetText() == F.zones and c.Text:GetText() == F.dungeons and not CyrFont(z.Text)
        and not CyrFont(c.Text) and Fits(z) and Holder()
    S.UpdateMenus(nil, nil)
    Res(out, "off: English in its own font, fitted; a redraw stays English",
        off and z.Text:GetText() == F.zones and not CyrFont(z.Text), Say(z) .. " | " .. Say(c))
    Res(out, "off: no boxes", Boxes())
    Uadd("on")
    M.wait(0.2)
    Res(out, "on: ours again, in a Cyrillic font, fitted",
        z.Text:GetText() == ukZ and c.Text:GetText() == ukD and CyrFont(z.Text) and CyrFont(c.Text) and Fits(z) and Holder(), Say(z))
    M.key(true)
    Uadd("off")
    M.key(false)
    Res(out, "held over ours, then off: English in its own font",
        z.Text:GetText() == F.zones and not CyrFont(z.Text) and Fits(z), Say(z))
    Uadd("on")
    M.wait(0.2)
    local o = Other(F.zones)
    M.wait(0.2)
    Res(out, "a look-alike button of other code keeps its English, in its own font",
        o.Text:GetText() == F.zones and not CyrFont(o.Text), Say(o))
    return out
end
