-- Step 22 of flow_ofa.py (after flow_ofa.lua, whose helpers it uses): the owner's check of 2026-11-30 (lessons 6, 13 again).
-- Its recipe page's lines glued in code (UADD_OneForAll/Glued.lua): the title "<profession> - <filter>", the meta
-- line "<part>   |   <part>", a template inside one colour, a guild member "<name>, lvl N <class> - <zone>", and its
-- professions overview's "<text>  <grey>|  <text>|r" (OneForAll 6.5.0): whole
-- Ukrainian or whole English. Its Quality of Life page's "Default" button: ours, though its own profile is named
-- "Default" (Screen.lua ProfileName); a profile the player named stays as typed. On the screen held, off, on again.
-- Real words of the module's data; game names through a stubbed Zone route (lesson 20).
local H = HARNESS
local M = H.ofa
local R, h = M.R, M.h
local Plain, Cyr, CyrFont, Res, Key, Uadd = h.Plain, h.Cyr, h.CyrFont, h.Res, h.Key, h.Uadd

local GREY, DASH, ZONE, ZONE_UK = "|cff9d9d9d", "|cff9d9d9d - |r", "Stormwind City", "Штормвінд"

R.recipes = function()
    local out = {}
    M.inject()
    local ns = H.ns.UADD_OneForAll
    local UA, G = UADD.UALL, UADD.Glossary
    local zone = UA.Zone
    UA.Zone = function(n) if n == ZONE then return ZONE_UK end return nil end
    ns.Words.Forget()
    local function Tr(s) return ns.Words.Translate(s) end
    local function F(en, ...) return string.format(ns.OFA[Key(en)], ...) end
    local function Want(name, en, want) local t = Tr(en) Res(out, name, want ~= nil and t == want, tostring(t)) end
    local function English(name, en) local t = Tr(en) Res(out, name, t == nil, tostring(t)) end
    local alch, all = Tr("Alchemy"), Tr("All recipes")
    -- 1. its title
    local title = "Alchemy - All recipes"
    Want("title: a profession and a filter of ours", title, alch and all and (alch .. " - " .. all))
    for _, en in ipairs({ "Alchemy - Wobbly gizmos", "Wobbling - All recipes", "Alchemy - All recipes - Alchemy" }) do
        English("title: a part unknown, whole English: " .. en, en)
    end
    -- 2. its meta line: "Your skill: %s" or the grey "Not learned on this character", a bar, its counts
    local meta = GREY .. "Not learned on this character|r   |   12 recipes, 3 known"
    local counts, skill = Tr("12 recipes, 3 known"), Tr("Your skill: 150/300")   -- each alone (plural forms)
    Want("meta: not learned, its counts", meta, counts and GREY .. Tr("Not learned on this character") .. "|r   |   " .. counts)
    Want("meta: a skill, its counts", "Your skill: 150/300   |   12 recipes, 3 known",
        skill and counts and (skill .. "   |   " .. counts))
    for _, en in ipairs({ GREY .. "Wobbly gizmo|r   |   12 recipes, 3 known", "Your skill: 150/300   |   12 wobbles",
        "Your skill: 150/300   |   12 recipes, 3 known   |   1 recipes, 0 known", GREY .. "Not learned on this character   |   12 recipes, 3 known" }) do
        English("meta: a part unknown or not closed, whole English: " .. Plain(en), en)
    end
    -- 3. a template inside one colour
    local hint = GREY .. "5 learn levels unknown (?) - read at the trainer|r"
    local bare = Tr("5 learn levels unknown (?) - read at the trainer")
    Want("a template in one colour", hint, bare and GREY .. bare .. "|r")
    English("a template in one colour, its slot glued to English", GREY .. "5 wobbly gizmo levels unknown|r")
    -- 4. a guild member: the name kept, its level and class, where it is
    local lvl, priest = F("lvl %s", "23"), G.Text("class.priest")
    local member = "|cff40c040Zorp|r" .. GREY .. ", lvl 23 Priest|r" .. DASH .. "|cffd0c8b0" .. ZONE .. "|r"
    Want("guild member: level, class, zone", member,
        "|cff40c040Zorp|r" .. GREY .. ", " .. lvl .. " " .. priest .. "|r" .. DASH .. "|cffd0c8b0" .. ZONE_UK .. "|r")
    Want("guild member: in a dungeon", member .. "  |cffff9933(in a dungeon)|r", "|cff40c040Zorp|r" .. GREY .. ", "
        .. lvl .. " " .. priest .. "|r" .. DASH .. "|cffd0c8b0" .. ZONE_UK .. "|r  |cffff9933(" .. Tr("in a dungeon") .. ")|r")
    Want("guild member: offline, no class", GREY .. "Zorp|r" .. GREY .. ", lvl 60|r" .. DASH .. "|cff7f7f7foffline|r",
        GREY .. "Zorp|r" .. GREY .. ", " .. F("lvl %s", "60") .. "|r" .. DASH .. "|cff7f7f7f" .. Tr("offline") .. "|r")
    Want("guild member: a name with a surname (the owner's shot)", (member:gsub("Zorp", "Zorp Plonk")),
        "|cff40c040Zorp Plonk|r" .. GREY .. ", " .. lvl .. " " .. priest .. "|r" .. DASH .. "|cffd0c8b0" .. ZONE_UK .. "|r")
    for _, en in ipairs({ (member:gsub("Priest", "Wobbler")), (member:gsub(ZONE, "Wobbly Gizmo")),
        (member:gsub("lvl 23", "rank 23")), member .. "  |cffff9933(in a wobble)|r", (member:gsub("Zorp", "Zorp plonk")),
        (member:gsub("Zorp", "wobbly gizmo")) }) do
        English("guild member: a part unknown, whole English: " .. Plain(en), en)
    end
    -- 5. its professions overview (UI/Professions.lua, the owner's shot of 2026-11-30): two texts of ours joined by a
    -- grey bar, the grey closed at the end; the skill template's slot holds "265/300" (Glued.lua Greyed)
    local BAR2 = "  " .. GREY .. "|  "
    local greyed = "Skill 265/300" .. BAR2 .. "18 known|r"
    for _, two in ipairs({ { "Skill 265/300", "18 known" }, { "182 recipes", "0 known" },
        { "You have 0 Favor", "how to earn it" } }) do
        local l, r = Tr(two[1]), Tr(two[2])
        Want("grey bar: " .. two[1] .. " | " .. two[2], two[1] .. BAR2 .. two[2] .. "|r", l and r and (l .. BAR2 .. r .. "|r"))
    end
    for _, en in ipairs({ "182 recipes" .. BAR2 .. "wobbly gizmo|r", "Wobbly gizmo 5" .. BAR2 .. "0 known|r",
        "182 recipes" .. BAR2 .. "0 known", "182 recipes" .. BAR2 .. "0 known" .. BAR2 .. "1 known|r",
        "182 recipes" .. BAR2 .. "|cffffffffwobbly|r 0 known|r" }) do
        English("grey bar: a part unknown or not closed, whole English: " .. Plain(en), en)
    end
    -- 6. on the screen, with its own profile "Default" and one the player named like a word of ours
    local db = OneForAllDB
    local kept = { db.profiles.Default, db.profiles.Details }
    db.profiles.Default, db.profiles.Details = {}, {}
    local f = CreateFrame("Frame", "OneForAllRecipesTest", OneForAllFrame)
    local lines, ens = {}, { title, meta, hint, member, greyed, "Default", "Details" }
    for i, en in ipairs(ens) do
        lines[i] = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        lines[i]:SetText(en)
    end
    local wants = {}
    for i = 1, 6 do wants[i] = Tr(ens[i]) end
    wants[7] = "Details"                               -- the player's profile, as typed (lesson 13)
    local function Shown(want)
        for i, fs in ipairs(lines) do if fs:GetText() ~= want[i] then return false end end
        return true
    end
    local function Texts() local t = {} for i, fs in ipairs(lines) do t[i] = Plain(fs:GetText()) end return table.concat(t, " | ") end
    M.wait(0.3)
    ns.Screen.Sync() M.wait(0.1)
    Res(out, "on the screen: ours, in our font; its \"Default\" ours, a profile the player named kept",
        wants[1] and wants[5] and wants[6] == Tr("Default") and wants[6] ~= "Default" and Shown(wants)
        and CyrFont(lines[1]) and CyrFont(lines[4]) and CyrFont(lines[5]) and CyrFont(lines[6]), Texts())
    M.key(true)
    Res(out, "held: the English", Shown(ens), Texts())
    M.key(false)
    Res(out, "released: ours again", Shown(wants), Texts())
    Uadd("off")
    Res(out, "off: the English back", Shown(ens), Texts())
    Uadd("on")
    ns.Screen.Sync() M.wait(0.1)
    Res(out, "on again: ours", Shown(wants), Texts())
    f:Hide()
    db.profiles.Default, db.profiles.Details = kept[1], kept[2]
    UA.Zone = zone
    ns.Words.Forget()
    return out
end
