-- Step 15 of flow_ofa.py (after flow_ofa.lua, whose helpers it uses): OneForAll 6.3.0's new pages (UI/GatherUI.lua
-- Skill-Up Helper and Trainers, UI/FavorCalcUI.lua Favor calculator). Their lines are built here as its code builds
-- them (OneForAll is GPL-3.0-or-later: its English may stand here), on a kept hidden page under OneForAllFrame that
-- is shown later (lesson 48), and its tooltip lines through a real tooltip from its files. Each line: whole
-- Ukrainian when every name is known, else whole English (lessons 6, 31); held: the English in our font (lesson 32
-- again, the hold key keeps our font); off: the English in its own font.
local H = HARNESS
local M = H.ofa
local R, h = M.R, M.h
local Tip1, Plain, Cyr, CyrFont, Res, Key, Uadd = h.Tip1, h.Plain, h.Cyr, h.CyrFont, h.Res, h.Key, h.Uadd

R.gather = function()
    local out = {}
    M.inject()
    local S, ns = OneForAllStandIn, H.ns.UADD_OneForAll
    local T, A = S.T, UADD.UALL
    local npc, item, spell = A.Npc, A.Item, A.Spell
    local Names = { ["Mottled Scytheclaw"] = "Плямистий кігтепаз", ["Mottled Razormaw"] = "Плямиста бритвопаща",
        ["Brilliant Smallfish"] = "Блискуча рибка" }
    A.Npc = function(n) return (n == "Mottled Scytheclaw" or n == "Mottled Razormaw") and Names[n] or nil end
    A.Item = function(n) return n == "Brilliant Smallfish" and Names[n] or nil end
    A.Spell = function() return nil end
    ns.Words.Forget()
    local L = function(en) return en end
    local function Whole(s) return Cyr(s) and not Plain(s):gsub("|T[^|]*|t", ""):find("%a%a") end
    local function Fmt(...) return string.format(...) end
    -- its lines (UI/GatherUI.lua 204, 220, 293, 295, 434; UI/FavorCalcUI.lua 154, 161, 166)
    local money = "12|TInterface\\MoneyFrame\\UI-GoldIcon:0:0:2:0|t 30|TInterface\\MoneyFrame\\UI-SilverIcon:0:0:2:0|t"
    local beasts = "Mottled Scytheclaw, Mottled Razormaw" .. "  |cff9d9d9d(" .. Fmt(L("level %s"), "25-27") .. ")|r"
    local beastsOdd = "Mottled Scytheclaw, Sprocket Gnasher" .. "  |cff9d9d9d(" .. Fmt(L("level %s"), "25-27") .. ")|r"
    local cook = Fmt(L("Cooking %d-%d: %s"), 1, 75, "|cffffd200Brilliant Smallfish|r") .. "  |cff9d9d9d(" ..
        Fmt(L("about %d"), 20) .. ")|r"
    local cookOdd = Fmt(L("Cooking %d-%d: %s"), 1, 75, "|cffffd200Wobbly Gizmo Stew|r")
    local req = Fmt(L("needs skill %d"), 150) .. "  ·  " .. Fmt(L("level %d"), 35)
    local favor = Fmt(L("%d Favor for %s  ·  %s per Favor"), 120, money, "12|TInterface\\MoneyFrame\\UI-SilverIcon:0:0:2:0|t")
    local bags = money .. "  |cff9d9d9d" .. Fmt(L("(%d from your bags)"), 3) .. "|r"
    local learn = Fmt(L("Learn %s now (needs skill %d) - see Trainers."), L("Expert"), 125)
    local nextRank = Fmt(L("Next: %s from skill %d raises the cap to %d."), L("Artisan"), 225, 300)
    local ours = { beasts = beasts, cook = cook, req = req, favor = favor, bags = bags, learn = learn, nextRank = nextRank }
    local english = { beastsOdd = beastsOdd, cookOdd = cookOdd,
        learnOdd = Fmt(L("Learn %s now (needs skill %d) - see Trainers."), "Wobbly", 125) }
    -- a kept page, hidden, shown later (lesson 48)
    local page = CreateFrame("Frame", nil, OneForAllFrame)
    page:Hide()
    local fs = {}
    for k, line in pairs(ours) do fs[k] = page:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall") fs[k]:SetText(line) end
    for k, line in pairs(english) do fs[k] = page:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall") fs[k]:SetText(line) end
    M.wait(0.2)
    page:Show()
    M.wait(0.3)
    for k, line in pairs(ours) do
        local t = fs[k]:GetText()
        Res(out, "page: whole Ukrainian, in a Cyrillic font: " .. k, Whole(t) and CyrFont(fs[k]), t)
    end
    for k, line in pairs(english) do
        Res(out, "page: one name unknown, whole English: " .. k, fs[k]:GetText() == line, fs[k]:GetText())
    end
    -- held: the English, still in our font, its "  ·  " (our file has no such glyph) swapped to "  —  " (UADD/Glue.lua),
    -- U.Glue keeping its exact English; no glyph our file lacks (H.boxGlyph); released: ours
    M.key(true)
    for k, line in pairs(ours) do
        local t, want = fs[k]:GetText(), UADD.Glue.Swap(line)
        local en = want ~= line and UADD.Glue.Swapped(fs[k]) == line or want == line
        Res(out, "held: the English in our font, no glyph it lacks: " .. k, t == want and en and CyrFont(fs[k])
            and not H.boxGlyph(fs[k]), tostring(t) .. " | " .. tostring(H.boxGlyph(fs[k])))
    end
    M.key(false)
    for k in pairs(ours) do Res(out, "released: ours again: " .. k, Whole(fs[k]:GetText()), fs[k]:GetText()) end
    -- off: the English in its own font; on: ours
    Uadd("off")
    for k, line in pairs(ours) do
        Res(out, "off: the English in its own font: " .. k, fs[k]:GetText() == line and not CyrFont(fs[k]), fs[k]:GetText())
    end
    Uadd("on")
    M.wait(0.3)
    -- its tooltip lines (UI/GatherUI.lua 86, 87, 113, 391), from its files and from other code
    local oldTip = T.tip
    local function Mine(line) T.tip = line S.Tip() local t = Tip1() GameTooltip:Hide() return t end
    local function Other(line)
        GameTooltip:SetOwner(UIParent) GameTooltip:AddLine(line) GameTooltip:Show()
        local t = Tip1()
        GameTooltip:Hide()
        return t
    end
    local tips = { Fmt(L("Needs skill %d"), 150), Fmt(L("Keep about %d for Cooking"), 20),
        L("Click: open the world map there"), Fmt(L("%s (up to %d)"), L("Expert"), 225) }
    for _, line in ipairs(tips) do
        local t = Mine(line)
        Res(out, "tooltip: whole Ukrainian: " .. line, Whole(t), t)
        Res(out, "tooltip from other code stays English: " .. line, Other(line) == line, "")
    end
    T.tip = oldTip
    A.Npc, A.Item, A.Spell = npc, item, spell
    ns.Words.Forget()
    page:Hide()
    return out
end
