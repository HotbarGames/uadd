-- Step 16 of flow_ofa.py (after flow_ofa.lua, whose helpers it uses): off, then on, with its window open (the owner's
-- shots, 2026-11-28: the tab names came back ours, the open page stayed English). OneForAll's views sit deep: a kept
-- page walked from its own OnShow reaches deeper than a walk from the roots, and an "on" with the page still open
-- shows no OnShow. A view built shown (Hunter Pets > Rare Tames) sat past the walker's 12 levels from the roots.
-- No ns.Screen.Sync() of our own after "on": the module's own "on" must do it. Never in combat (lesson 36).
local H = HARNESS
local M = H.ofa
local R, h = M.R, M.h
local Tip1, CyrFont, Res, Key, Uadd = h.Tip1, h.CyrFont, h.Res, h.Key, h.Uadd

local EN, UK = "Wobble reopen", "Хиткий повтор"
local EN2, UK2 = "Plonk reopen", "Плонк повтор"

local function Chain(parent, n)
    local f = parent
    for _ = 1, n do f = CreateFrame("Frame", nil, f) end
    return f
end

local function Combat(on)
    H.combat = on
    H.fire(on and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
end

R.reopen = function()
    local out = {}
    M.inject()
    local ns = H.ns.UADD_OneForAll
    ns.OFA[Key(EN)], ns.OFA[Key(EN2)] = UK, UK2
    ns.Words.Forget()
    -- a kept page 20 levels down, hidden when first walked, its text 15 levels below it (35 from the root)
    local page = CreateFrame("Frame", nil, Chain(OneForAllFrame, 20))
    page:Hide()
    local deep = Chain(page, 15):CreateFontString(nil, "OVERLAY", "GameFontNormal")
    deep:SetText(EN)
    -- a view built shown, its text 22 levels from the root (Rare Tames)
    local shown = Chain(OneForAllFrame, 22):CreateFontString(nil, "OVERLAY", "GameFontNormal")
    shown:SetText(EN2)
    M.wait(0.3)
    ns.Screen.Sync() M.wait(0.3)
    page:Show()
    M.wait(0.3)
    Res(out, "a view built shown 22 levels down: ours, in a Cyrillic font", shown:GetText() == UK2 and CyrFont(shown),
        tostring(shown:GetText()))
    Res(out, "a kept page shown, its text 15 levels below it: ours", deep:GetText() == UK and CyrFont(deep),
        tostring(deep:GetText()))
    Uadd("off")
    Res(out, "off with the page open: English", deep:GetText() == EN and shown:GetText() == EN2,
        tostring(deep:GetText()) .. " | " .. tostring(shown:GetText()))
    -- a text the page made while off (never hooked: the walker's "on" gives known texts ours at once, not new ones)
    local fresh = Chain(page, 15):CreateFontString(nil, "OVERLAY", "GameFontNormal")
    fresh:SetText(EN)
    Uadd("on")
    Res(out, "on with the page still open: its text ours again, by the module's own on",
        deep:GetText() == UK and CyrFont(deep), tostring(deep:GetText()))
    Res(out, "on with the page still open: a text it made while off, ours (the open page walked)",
        fresh:GetText() == UK and CyrFont(fresh), tostring(fresh:GetText()))
    Res(out, "on: the view built shown ours again", shown:GetText() == UK2 and CyrFont(shown), tostring(shown:GetText()))
    -- off and on in combat: no walk of the page then, ours once combat ends
    Uadd("off")
    Combat(true)
    Uadd("on")
    local inCombat = deep:GetText()
    Combat(false)
    M.wait(1.3)                                   -- U.AfterCombat tries again each second
    Res(out, "on in combat: the page waits (English), ours after combat", inCombat == EN and deep:GetText() == UK,
        tostring(inCombat) .. " -> " .. tostring(deep:GetText()))
    page:Hide()
    shown:GetParent():Hide()
    -- Hunter Pets > Rare Tames (its shot 2026-11-28): a row its code glues ("%s  |cffbbbbbb%s, %s%s|r": name, family,
    -- "level %s", ", speed %s") and its zone label, names through the stubbed UADD.UALL routes (lessons 6, 20)
    local F, UA = OneForAll, UADD.UALL
    local oldRares, oldNpc, oldText, oldZone = rawget(F, "PET_RARES"), UA.Npc, UA.Text, UA.Zone
    F.PET_RARES = { { name = "Wobblecat", level = "16", zone = "Plonk Barrens", family = "Cat", speed = 2.0 } }
    UA.Npc = function(n) if n == "Wobblecat" then return "Хиткокіт" end end
    UA.Text = function(n) if n == "Cat" then return "Кіт" end end
    UA.Zone = function(n) if n == "Plonk Barrens" then return "Плонкові пустки" end end
    ns.Words.Forget()
    local host = Chain(OneForAllFrame, 3)
    local function Row(t) local fs = host:CreateFontString(nil, "OVERLAY", "GameFontNormal") fs:SetText(t) return fs end
    local row = Row(string.format("%s  |cffbbbbbb%s, %s%s|r", "Wobblecat", "Cat", "level 16", ", speed 2"))
    local short = Row("Wobblecat  |cffbbbbbbCat, level 16|r")
    local stranger = Row("Plonkcat  |cffbbbbbbCat, level 16, speed 2|r")
    local family = Row("Wobblecat  |cffbbbbbbGizmo, level 16|r")
    local zone, other = Row("Plonk Barrens"), Row("Wobble Barrens")
    -- an elite (its Data/HunterPets.lua: level "43 (elite)", speed 1.4), and a rank it has no word for
    local elite = Row(string.format("%s  |cffbbbbbb%s, %s%s|r", "Wobblecat", "Cat",
        string.format("level %s", "43 (elite)"), ", " .. string.format("speed %s", 1.4)))
    local oddTag = Row("Wobblecat  |cffbbbbbbCat, level 43 (wobbly), speed 1.4|r")
    M.wait(0.3)
    ns.Screen.Sync() M.wait(0.3)
    local ROW = "Хиткокіт  |cffbbbbbbКіт, рів. 16, шв. 2|r"   -- the row's short words (owner's shot 2026-11-29)
    Res(out, "a rare tame's row: name, family, level and speed all ours", row:GetText() == ROW and CyrFont(row),
        tostring(row:GetText()))
    Res(out, "a rare tame's row without a speed: ours", short:GetText() == "Хиткокіт  |cffbbbbbbКіт, рів. 16|r",
        tostring(short:GetText()))
    Res(out, "a row with a name or a family no source knows: whole English",
        stranger:GetText() == "Plonkcat  |cffbbbbbbCat, level 16, speed 2|r"
        and family:GetText() == "Wobblecat  |cffbbbbbbGizmo, level 16|r",
        tostring(stranger:GetText()) .. " | " .. tostring(family:GetText()))
    Res(out, "an elite's row (level 43 (elite)): the rank the glossary's word, all ours; an unknown rank: whole English",
        elite:GetText() == "Хиткокіт  |cffbbbbbbКіт, рів. 43 (елітний), шв. 1.4|r" and CyrFont(elite)
        and oddTag:GetText() == "Wobblecat  |cffbbbbbbCat, level 43 (wobbly), speed 1.4|r",
        tostring(elite:GetText()) .. " | " .. tostring(oddTag:GetText()))
    Res(out, "its zone label: the game's name; a zone not in its list stays as it is",
        zone:GetText() == "Плонкові пустки" and other:GetText() == "Wobble Barrens",
        tostring(zone:GetText()) .. " | " .. tostring(other:GetText()))
    Uadd("off")
    Res(out, "off: the row and the zone English", row:GetText() == string.format("%s  |cffbbbbbb%s, %s%s|r",
        "Wobblecat", "Cat", "level 16", ", speed 2") and zone:GetText() == "Plonk Barrens", tostring(row:GetText()))
    Uadd("on")
    Res(out, "on: the row ours again", row:GetText() == ROW, tostring(row:GetText()))
    host:Hide()
    -- its tooltip lines from the 2026-11-28 missed log (UI/Professions.lua, UI/MainFrame.lua, QoL.lua), from its files
    -- (the stand-in's S.Tip) and from other code; names through the stubbed routes
    UA.Npc = function(n)
        return ({ ["Lavinia Crowe"] = "Лавінія Кроу", ["Expert Enchanter"] = "Зачаровувач-експерт", Herod = "Герод" })[n]
    end
    UA.Text = function() return nil end
    UA.Zone = function(n)
        return ({ Undercity = "Підмісто", ["Scarlet Monastery: Armory"] = "Багряний Монастир: Збройова" })[n]
    end
    ns.Words.Forget()
    local S, T = OneForAllStandIn, OneForAllStandIn.T
    local oldTip = T.tip
    local function Mine(line) T.tip = line S.Tip() local t = Tip1() GameTooltip:Hide() return t end
    local function Other(line)
        GameTooltip:SetOwner(UIParent) GameTooltip:AddLine(line) GameTooltip:Show()
        local t = Tip1()
        GameTooltip:Hide()
        return t
    end
    local ours = {
        ["About 220 yards away"] = "Приблизно 220 ярдів звідси",
        ["Current size: 100%"] = "Поточний розмір: 100%",
        ["Enchanting trainer"] = "Вчитель: Накладання чарів",
        ["Undercity (70.0, 30.6)"] = "Підмісто (70.0, 30.6)",
        ["Lavinia Crowe  |cff9d9d9d<Expert Enchanter>|r"] = "Лавінія Кроу  |cff9d9d9d<Зачаровувач-експерт>|r",
        ["Drops from: Herod (Scarlet Monastery: Armory)"] = "Випадає з: Герод (Багряний Монастир: Збройова)",
    }
    for en, uk in pairs(ours) do
        local t = Mine(en)
        Res(out, "tooltip from its files, ours: " .. en, t == uk, tostring(t))
        Res(out, "tooltip from other code stays English: " .. en, Other(en) == en, "")
    end
    for _, en in ipairs({ "Rhiannon Davis  |cff9d9d9d<Expert Tailor>|r", "Gizmo (70.0, 30.6)",
        "Drops from: Herod (Scarlet Monastery: Gizmo)" }) do
        local t = Mine(en)
        Res(out, "tooltip with a name no source knows: whole English: " .. en, t == en, tostring(t))
    end
    T.tip = oldTip
    F.PET_RARES, UA.Npc, UA.Text, UA.Zone = oldRares, oldNpc, oldText, oldZone
    ns.Words.Forget()
    return out
end
