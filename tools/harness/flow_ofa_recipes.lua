-- Step 22 of flow_ofa.py (after flow_ofa.lua, whose helpers it uses): the owner's check of 2026-11-30 (lessons 6, 13 again).
-- Its recipe page's lines glued in code (UADD_OneForAll/Glued.lua): the title "<profession> - <filter>", the meta
-- line "<part>   |   <part>", a template inside one colour, a guild member "<name>, lvl N <class> - <zone>", and its
-- professions overview's "<text>  <grey>|  <text>|r" (OneForAll 6.5.0): whole
-- Ukrainian or whole English. Its quest share popup's subtitle "<dungeon>: <text>" and row line "Missing for: <names>"
-- (the owner's check of 2026-12-04): the same. Its Quality of Life page's "Default" button: ours, though its own profile is named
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
    -- its quest share popup's dungeons (section 6): one of its own known to the sources, one whose name holds ": ",
    -- one no source knows; "Elwynn Forest" a place the sources know that is none of its dungeons
    local ZONES = { [ZONE] = ZONE_UK, ["Sprocket Vale: Upper Ward"] = "Долина зубчиків: Верхня палата",
        ["Elwynn Forest"] = "Елвінський ліс" }
    UA.Zone = function(n) return ZONES[n] end
    local dungeons = rawget(OneForAll, "DUNGEONS")
    OneForAll.DUNGEONS = { { name = ZONE }, { name = "Sprocket Vale: Upper Ward" }, { name = "Gizmo Keep" } }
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
    -- 6. its quest share popup (UI/QuestShare.lua render and describe, the owner's check of 2026-12-04): the subtitle
    -- "<dungeon>: <text>" (the dungeon only through the name sources, lesson 9) and each row's "Missing for: ..." line
    -- (the members' names kept, lesson 13; each reply ours; the grey tail of those who replied)
    local ACCEPT, TEST = "quests your group members can still accept.", "test mode - nothing is shared."
    local share = ZONE .. ": " .. ACCEPT
    Want("share subtitle: its dungeon and the text", share, Tr(ACCEPT) and ZONE_UK .. ": " .. Tr(ACCEPT))
    Want("share subtitle: test mode", ZONE .. ": " .. TEST, Tr(TEST) and ZONE_UK .. ": " .. Tr(TEST))
    Want("share subtitle: test mode, no dungeon", "?: " .. TEST, Tr(TEST) and "?: " .. Tr(TEST))
    Want("share subtitle: a dungeon whose name holds \": \"", "Sprocket Vale: Upper Ward: " .. ACCEPT,
        Tr(ACCEPT) and "Долина зубчиків: Верхня палата: " .. Tr(ACCEPT))
    for _, en in ipairs({ "Wobbly Gizmo: " .. ACCEPT, "Gizmo Keep: " .. ACCEPT, "Elwynn Forest: " .. ACCEPT,
        ZONE .. ": wobbly gizmo.", ZONE .. ": " .. ACCEPT .. " Wobble.", ": " .. ACCEPT }) do
        English("share subtitle: a part unknown, whole English: " .. en, en)
    end
    local MISS, SHARED = Tr("Missing for:"), Tr("Shared.")
    local busy, acc, done = Tr("busy"), Tr("accepted"), Tr("already done")
    local info = "Missing for: Zorp, Quix (busy)   " .. GREY .. "Plonk: accepted, Testplayer-B: already done|r"
    Want("share row: one name", "Missing for: Sugarlumps", MISS and MISS .. " Sugarlumps")
    Want("share row: names, a reply, the grey tail of those who replied", info, MISS and busy and acc and done
        and MISS .. " Zorp, Quix (" .. busy .. ")   " .. GREY .. "Plonk: " .. acc .. ", Testplayer-B: " .. done .. "|r")
    Want("share row: all shared", "Shared. Quix: accepted, Plonk: already done",
        SHARED and acc and done and SHARED .. " Quix: " .. acc .. ", Plonk: " .. done)
    Want("share row: test mode names", "Missing for: Testplayer-A, Testplayer-B", MISS and MISS .. " Testplayer-A, Testplayer-B")
    for _, en in ipairs({ "Missing for: Zorp, wobbly gizmo", "Missing for: Zorp (wobbling)", "Missing for: Zorp Wobbly (busy)",
        "Missing for: Zorp   " .. GREY .. "Quix: wobbled|r", "Missing for: Zorp   " .. GREY .. "Quix: accepted",
        "Missing for: Zorp   wobbly gizmo", "Missing for: Zorp, , Quix", "Missing for: zorp", "Missing for: Zorp Plonk",
        "Shared. Quix: wobbled", "Shared. Quix: accepted, wobbly gizmo", "Wobbly for: Zorp" }) do
        English("share row: a part unknown, whole English: " .. Plain(en), en)
    end
    -- 6b. small joins of the same sweep: a text of ours and a number, parts joined by " | ", a text of ours and one
    -- more in a colour after it (Glued.lua Numbered, Piped, Tagged)
    local OUR = { Quest = Tr("Quest"), Bosses = Tr("Bosses"), Rewards = Tr("Rewards"), GG = Tr("Guild Games"),
        Other = Tr("Other users"), Choose = Tr("(choose one)"), Online = Tr("only visible when online"),
        Know = Tr("(you know it)"), Recipes = Tr("12 recipes"), Version = Tr("Version") }
    local function Has(...) for _, k in ipairs({ ... }) do if not OUR[k] then return false end end return true end
    Want("a text and a number: Quest 123", "Quest 123", Has("Quest") and OUR.Quest .. " 123")
    Want("a text and a number: Version 6.8.0", "Version 6.8.0", Has("Version") and OUR.Version .. " 6.8.0")
    Want("a profession and its skill", "Alchemy 150", alch and alch .. " 150")
    Want("parts and a bar: Bosses | 5", "Bosses | 5", Has("Bosses") and OUR.Bosses .. " | 5")
    Want("parts and a bar: Bosses | 12 recipes", "Bosses | 12 recipes", Has("Bosses", "Recipes")
        and OUR.Bosses .. " | " .. OUR.Recipes)
    Want("a tag in a colour: Rewards (choose one)", "Rewards |cff9a968c(choose one)|r", Has("Rewards", "Choose")
        and OUR.Rewards .. " |cff9a968c" .. OUR.Choose .. "|r")
    Want("a tag in a colour: Guild Games (3)", "Guild Games |cffffd200(3)|r", Has("GG") and OUR.GG .. " |cffffd200(3)|r")
    Want("a tag in a colour: Other users (only visible when online)", "Other users " .. GREY .. "(only visible when online)|r",
        Has("Other", "Online") and OUR.Other .. " " .. GREY .. "(" .. OUR.Online .. ")|r")
    Want("a tag in a colour after a skill", "Alchemy 150 |cff40ff40(you know it)|r", alch and Has("Know")
        and alch .. " 150 |cff40ff40" .. OUR.Know .. "|r")
    for _, en in ipairs({ "Quest wobbly", "Wobbly 123", "Quest 12a", "Quest 123 wobble", "Bosses | wobbly gizmo",
        "Wobbly | 5", "5 | 7", "Bosses | 5 | Wobble", "Bosses |  5", "Rewards |cff9a968c(wobbly gizmo)|r",
        "Wobbly |cff9a968c(choose one)|r", "Rewards |cff9a968c(choose one)", "Plonkfield " .. GREY .. "invited|r",
        "Guild Games |cffffd200(3a)|r" }) do
        English("small joins: a part unknown, whole English: " .. Plain(en), en)
    end
    -- 7. on the screen, with its own profile "Default" and one the player named like a word of ours
    local db = OneForAllDB
    local kept = { db.profiles.Default, db.profiles.Details }
    db.profiles.Default, db.profiles.Details = {}, {}
    local f = CreateFrame("Frame", "OneForAllRecipesTest", OneForAllFrame)
    local lines, ens = {}, { title, meta, hint, member, greyed, "Default", "Details", share, info }
    for i, en in ipairs(ens) do
        lines[i] = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        lines[i]:SetText(en)
    end
    local wants = {}
    for i = 1, 6 do wants[i] = Tr(ens[i]) end
    wants[7] = "Details"                               -- the player's profile, as typed (lesson 13)
    wants[8], wants[9] = Tr(share), Tr(info)
    local function Shown(want)
        for i, fs in ipairs(lines) do if fs:GetText() ~= want[i] then return false end end
        return true
    end
    local function Texts() local t = {} for i, fs in ipairs(lines) do t[i] = Plain(fs:GetText()) end return table.concat(t, " | ") end
    M.wait(0.3)
    ns.Screen.Sync() M.wait(0.1)
    Res(out, "on the screen: ours, in our font; its \"Default\" ours, a profile the player named kept",
        wants[1] and wants[5] and wants[6] == Tr("Default") and wants[6] ~= "Default" and wants[8] and wants[9]
        and Shown(wants) and CyrFont(lines[1]) and CyrFont(lines[4]) and CyrFont(lines[5]) and CyrFont(lines[6])
        and CyrFont(lines[8]) and CyrFont(lines[9]), Texts())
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
    UA.Zone, OneForAll.DUNGEONS = zone, dungeons
    ns.Words.Forget()
    return out
end
