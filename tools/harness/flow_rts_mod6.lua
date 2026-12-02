-- H2, part 6: step 18 (Road to Sixty 1.21.0, 2026-12-02). Run after flow_rts_mod5.lua.
-- 18: the Friends panel's name box (an EditBox under its map window) and its hint, a FontString on the box
--     (UADD_RoadToSixty/Screen.lua: U.Walk's hints, lesson 44): the hint ours in a Cyrillic font; the typed text kept as
--     typed, also when it is a text of ours; held: the hint's English; off: English; on again: ours. Both hints of the
--     pin (R.HINTS, read by flow_rts_mod.py at run time by their keys).
-- No English of Road to Sixty here: the hints come from the pin.
local H = HARNESS
local R = H.rtsmod
local M, U = H.rts, UADD
local ns = H.ns.UADD_RoadToSixty
local W = ns.Words
local Res = R._.Res

local function Plain(s) return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function Cyr(s) return Plain(s):find("[\208\209]") ~= nil end
local function CyrFont(fs) local p = fs and fs:GetFont() return p and U.IsCyrFont(p) and true or false end
local function Off(on) SlashCmdList.UADD(on and "rts on" or "rts off") M.wait(0.3) end
local function Look() ns.Screen.Later() M.wait(0.3) ns.Screen.Sync() M.wait(0.1) end

R[18] = function()
    local out = {}
    if not R.HINTS then return Res(out, "Friends box hints of the pin", nil, "SKIP: " .. tostring(R.HINTwhy)) end
    local root = rawget(_G, "RoadToSixtyJourneyFrame")
    if type(root) ~= "table" then return Res(out, "the map window is there", false, "no RoadToSixtyJourneyFrame") end
    for i = 1, 2 do
        local en = R.HINTS[i]
        local uk = W.Translate(en)
        Res(out, "hint " .. i .. ": a text of ours", uk ~= nil and Cyr(uk), tostring(uk))
        local eb = CreateFrame("EditBox", nil, root)
        eb:SetAutoFocus(false)
        local hint = eb:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        hint:SetText(en)
        local typed = R.HINTS[3 - i]                     -- the other hint's English, typed by the player
        eb:SetText(typed)
        Look()
        Res(out, "hint " .. i .. ": ours, in a Cyrillic font", uk ~= nil and hint:GetText() == uk and CyrFont(hint),
            tostring(hint:GetText()))
        Res(out, "hint " .. i .. ": the typed text stays as typed (a text of ours too)", eb:GetText() == typed,
            tostring(eb:GetText()))
        M.key(true)
        M.wait(0.1)
        Res(out, "hint " .. i .. " held: its English", hint:GetText() == en, tostring(hint:GetText()))
        M.key(false)
        M.wait(0.1)
        Look()
        Res(out, "hint " .. i .. " let go: ours again", hint:GetText() == uk, tostring(hint:GetText()))
        Off(false)
        Res(out, "hint " .. i .. " off: its English, the typed text kept", hint:GetText() == en and eb:GetText() == typed,
            tostring(hint:GetText()))
        Off(true)
        Look()
        Res(out, "hint " .. i .. " on again: ours", hint:GetText() == uk and CyrFont(hint), tostring(hint:GetText()))
        eb:Hide()
    end
    return out
end
