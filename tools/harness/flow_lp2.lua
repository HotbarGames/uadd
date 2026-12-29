-- Steps 13-17 of flow_lp.py. 13: the durability line Leatrix Plus prints after a death. Its two words are real keys of
-- ours (flow_lp.py reads their English from the installed addon at run time and gives it to M.dur(a, b); none is
-- written here). 14: a panel made later copies our Ukrainian reload note into a new label (boxes). 15: a minimap list
-- row with a typed name. 17: its search box's hint (lesson 44). Loaded after flow_lp.lua; the stand-in is a Leatrix Plus file for the module.
local H = HARNESS
local M, R = H.lp, H.lp.R

local function CyrFont(fs) local p = fs and fs:GetFont() return p and UADD.IsCyrFont(p) and true or false end
local function Uadd(cmd) SlashCmdList.UADD("lp " .. cmd) M.wait(0.3) end
local function Res(out, name, ok, d) out[#out + 1] = { name, ok, d ~= nil and tostring(d) or "" } end
local function Boxes() local b = H.cyrBoxes(3) return #b == 0, table.concat(b, "; ") end

-- 14 the copy (lesson 45): made from our Ukrainian in a font with no Cyrillic; shown: Ukrainian in a Cyrillic font,
-- no boxes; held: English, no boxes; off: English in its own font; on: ours again
R[14] = function()
    local out = {}
    M.inject()
    local S, UK = Leatrix_PlusStandIn, M.UK
    local en = S.T.reload
    Res(out, "the main reload note is ours", S.reload:GetText() == UK.reload and CyrFont(S.reload), S.reload:GetText())
    local f, fs = S.CopyPanel()
    Res(out, "the copy is made as our Ukrainian in a font with no Cyrillic", fs:GetText() == UK.reload and not CyrFont(fs),
        fs:GetText())
    f:Show()
    M.wait(0.5)
    Res(out, "shown: the copy is Ukrainian in a Cyrillic font", fs:GetText() == UK.reload and CyrFont(fs),
        tostring(fs:GetText()) .. " / " .. tostring(fs:GetFont()))
    Res(out, "shown: no boxes", Boxes())
    M.key(true)
    Res(out, "held: the copy is English", fs:GetText() == en, fs:GetText())
    Res(out, "held: no boxes", Boxes())
    M.key(false)
    Res(out, "released: ours again", fs:GetText() == UK.reload and CyrFont(fs), fs:GetText())
    Uadd("off")
    Res(out, "off: the copy is English in its own font", fs:GetText() == en and not CyrFont(fs),
        tostring(fs:GetText()) .. " / " .. tostring(fs:GetFont()))
    Res(out, "off: no boxes", Boxes())
    Uadd("on")
    M.wait(0.5)
    Res(out, "on: ours again, in a Cyrillic font", fs:GetText() == UK.reload and CyrFont(fs), fs:GetText())
    return out
end

-- 15 lesson 13: a "not loaded" row of its minimap list shows the name the player typed; one equal to a text of ours
-- stays as typed, also after a new walk
R[15] = function()
    local out = {}
    M.inject()
    local S = Leatrix_PlusStandIn
    local fs = S.TokenRow(S.T.title)
    H.ns.UADD_LeatrixPlus.Screen.Later()
    M.wait(0.5)
    Res(out, "the main title is ours (the walk ran)", S.title:GetText() == M.UK.title, S.title:GetText())
    Res(out, "a typed name equal to a text of ours stays as typed", fs:GetText() == S.T.title, fs:GetText())
    return out
end

-- 16 lesson 66: a window of a sibling addon (Leatrix Maps, Leatrix Sounds) in its random-name shape, made by that
-- addon's file and put in UISpecialFrames, with a text equal to one of ours: left alone; its own later panel is ours
local SIBLING = [[
local name, text = ...
local f = CreateFrame("Frame", name, UIParent)
f:SetSize(260, 120)
f:SetPoint("TOP")
table.insert(UISpecialFrames, name)
f.mt = f:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
f.mt:SetText("Leatrix Maps")
f.h = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
f.h:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -8)
f.h:SetText(text)
f:Show()
return f
]]
R[16] = function()
    local out = {}
    M.inject()
    local S = Leatrix_PlusStandIn
    local name = S.RandomName()
    local make = assert(loadstring(SIBLING, "@AddOns/Leatrix_Maps/Board.lua"))
    local f = make(name, S.T.title)
    local mine = S.Late()
    H.ns.UADD_LeatrixPlus.Screen.Later()
    M.wait(0.5)
    Res(out, "the main title is ours (the walk ran)", S.title:GetText() == M.UK.title, S.title:GetText())
    Res(out, "its panel made later is ours", mine:GetText() == M.UK.late, mine:GetText())
    Res(out, "a sibling addon's window in its name shape stays English", f.h:GetText() == S.T.title and not CyrFont(f.h),
        tostring(f.h:GetText()) .. " / " .. tostring(f.h:GetFont()))
    Res(out, "the sibling is not taken as its window", H.ns.UADD_LeatrixPlus.Screen.Its(f, name) == false, "")
    return out
end

-- 17 lesson 44: its search box's hint label is ours in a Cyrillic font; the typed text (even one equal to a text of
-- ours) stays as typed; held and off: the hint's English (off: in its own font); on: ours again
R[17] = function()
    local out = {}
    M.inject()
    local S, UK = Leatrix_PlusStandIn, M.UK
    local eb = S.SearchBox()
    eb:SetText(S.T.button)
    H.ns.UADD_LeatrixPlus.Screen.Later()
    M.wait(0.5)
    local ph = eb.ph
    local function Say() return tostring(ph:GetText()) .. " / " .. tostring(ph:GetFont()) .. " | typed " .. tostring(eb:GetText()) end
    Res(out, "the search box's hint is ours, in a Cyrillic font", ph:GetText() == UK.title and CyrFont(ph), Say())
    Res(out, "the typed text stays as typed", eb:GetText() == S.T.button, Say())
    Res(out, "shown: no boxes", Boxes())
    M.key(true)
    local held = ph:GetText() == S.T.title
    M.key(false)
    Res(out, "held: the hint's English; released: ours", held and ph:GetText() == UK.title and CyrFont(ph), Say())
    Uadd("off")
    Res(out, "off: the hint's English in its own font, the typed text as typed",
        ph:GetText() == S.T.title and not CyrFont(ph) and eb:GetText() == S.T.button, Say())
    Uadd("on")
    M.wait(0.5)
    Res(out, "on: ours again, the typed text as typed", ph:GetText() == UK.title and CyrFont(ph) and eb:GetText() == S.T.button, Say())
    return out
end

-- 13 "<word> <n>% <word>." : ours for a bare number of 1-3 digits; letters in the number, other end word, 4 digits,
-- no "." and the same line from another addon: whole English
function M.dur(a, b, broken) M.durA, M.durB, M.broken = a, b, broken end
R[13] = function()
    local out = {}
    local a, b = M.durA, M.durB
    if not a or not b then
        out[1] = { "the durability line", nil, "SKIP: its two words are not readable" }
        return out
    end
    M.inject()
    local function one(n, tail, dot)
        local line = a .. " " .. n .. "% " .. (tail or b) .. (dot == false and "" or ".")
        local at = #H.chat
        Leatrix_PlusStandIn.Print(line)
        return H.chat[at + 1], line
    end
    local got = one("85")
    out[#out + 1] = { "the durability line is ours", got == "У вас 85% міцності.", tostring(got) }
    out[#out + 1] = { "three digits are ours", one("100") == "У вас 100% міцності.", "" }
    local bad = { { "8x5", nil, true }, { "85", "wobbly", true }, { "1234", nil, true }, { "85", nil, false }, { "", nil, true } }
    for i, c in ipairs(bad) do
        local g, line = one(c[1], c[2], c[3])
        out[#out + 1] = { "a broken shape stays whole English (" .. i .. ")", g == line, tostring(g) }
    end
    -- worn slots after it (1.60.50), and the slot names of its tooltip
    local C = "|cffFF2000"
    local function worn(list)
        local line, at = a .. " 60% " .. b .. ". " .. C .. list, #H.chat
        Leatrix_PlusStandIn.Print(line)
        return H.chat[at + 1], line
    end
    local g = worn(INVTYPE_HEAD .. ": 7%, " .. INVTYPE_WEAPONMAINHAND .. ": " .. M.broken .. ", " .. INVTYPE_FEET .. ": 19%.|r")
    out[#out + 1] = { "worn slots after it are ours", g == "У вас 60% міцності. " .. C .. "Голова: 7%, Основна рука: Зламано, Стопи: 19%.|r", tostring(g) }
    for i, list in ipairs({ "Wobbly: 7%.|r", INVTYPE_HEAD .. ": wobbly.|r", INVTYPE_HEAD .. ": 7%, Wobbly: 3%.|r", INVTYPE_HEAD .. " 7%.|r", ".|r" }) do
        local got2, line = worn(list)
        out[#out + 1] = { "a worn slot not ours: whole English (" .. i .. ")", got2 == line, tostring(got2) }
    end
    local S, right = Leatrix_PlusStandIn, C .. M.broken .. "|r"
    local function Slot() return GameTooltipTextLeft2:GetText(), GameTooltipTextRight2:GetText() end
    S.SlotTip(INVTYPE_HEAD, right)
    local l, r = Slot()
    out[#out + 1] = { "its tooltip's slot line is ours", l == "Голова" and r == C .. "Зламано|r", tostring(l) .. " / " .. tostring(r) }
    GameTooltip:Hide()
    M.key(true) S.SlotTip(INVTYPE_HEAD, right) l, r = Slot() GameTooltip:Hide() M.key(false)
    out[#out + 1] = { "held: the slot line is English", l == INVTYPE_HEAD and r == right, tostring(l) .. " / " .. tostring(r) }
    GameTooltip:SetOwner(UIParent) GameTooltip:AddLine("x") GameTooltip:AddDoubleLine(INVTYPE_HEAD, "Plate") GameTooltip:Show()
    out[#out + 1] = { "an item's slot line from other code is left alone", (Slot()) == INVTYPE_HEAD, tostring((Slot())) }
    GameTooltip:Hide()
    local n = #H.chat
    DEFAULT_CHAT_FRAME:AddMessage(a .. " 85% " .. b .. ".", 1, .85, 0)
    out[#out + 1] = { "the same line from another addon is left alone", H.chat[n + 1] == a .. " 85% " .. b .. ".", tostring(H.chat[n + 1]) }
    return out
end
