-- Game names on the journal's PvP pages and maps (journal 2.1.7; docs/LESSONS.md lesson 9, LESSONS2.md 20, 25,
-- LESSONS3.md 34). We write none of them: each is asked of UADD.UALL as a place (Names.lua: UALL.Zone, then
-- UALL.Text), ClassicUA's word first, UALL Forever's where ClassicUA has none. A name neither has stays English.
--   * GAME: FDJ.L keys whose text is only a game name (battlegrounds, their zones, the arena, the two halls,
--     Blackrock Depths' ring on the map). Content.lua's K.Strings hands out our answer for them, never ui/strings.
--   * The battleground names FDJ.PvPBattlegroundName gives (a page's title, the marks' lines, the AV quest page,
--     the search list) and the card titles of the PvP page, which it sets from its own English table.
-- The hall line glues the hall to the city from the map API, which is English while our language shows:
-- Whole.lua keeps that line whole English.
--   * Texts the journal takes from the game, never through FDJ.L (the rank card, a battleground page's faction
--     and standings): PvPGame.lua; the names they need: PvPData.lua.

local _, ns = ...
local P = {}
ns.PvP = P

local GAME = { WSG = true, AB = true, AV = true, DI = true, PVP_ZONE_1416 = true, PVP_ZONE_1459 = true,
    PVP_ZONE_1453 = true, PVP_ARENA = true, PVP_HALL_A = true, PVP_HALL_H = true, MAP_RING_OF_LAW = true }
P.GAME = GAME
-- FDJ.L keys whose text is only an NPC's name (3.0.0: Scholomance's floor links). Asked as NPCs (Names.lua's
-- N.Sources through P.Npcs); one no source has (a short name) keeps its English.
local GAME_NPC = { MAP_RAS_FROSTWHISPER = true, MAP_JANDICE = true }
P.GAME_NPC = GAME_NPC

local function FDJ() return rawget(_G, "ForeverDungeonJournal_NS") end

local function EnglishOf(key)
    local fdj = FDJ()
    local t = fdj and type(fdj.Locales) == "table" and fdj.Locales.enUS
    local v = type(t) == "table" and rawget(t, key)
    return type(v) == "string" and v ~= "" and v or nil
end

-- A whole Ukrainian name for an English one, or nil (no Latin letters, no markup).
local function Uk(en)
    local uk = type(en) == "string" and ns.Names.Dungeon(en)
    if type(uk) ~= "string" or uk == "" or uk == en or uk:find("[%a|{}]") or not uk:find("[\208-\210]") then return nil end
    return uk
end
P.Uk = Uk

-- The battlegrounds' English names, by key (FDJ.PvPBattlegroundInfo gives the English one always).
local function Battlegrounds()
    local fdj, out = FDJ(), {}
    if not (fdj and type(fdj.PvPBattlegroundKeys) == "function" and type(fdj.PvPBattlegroundInfo) == "function") then return out end
    local ok, keys = pcall(fdj.PvPBattlegroundKeys)
    for _, key in ipairs(ok and type(keys) == "table" and keys or {}) do
        local got, en = pcall(fdj.PvPBattlegroundInfo, key)
        if got and type(en) == "string" and en ~= "" then out[key] = en end
    end
    return out
end

-- The English names to ask for (Content.lua's K.PlaceNames): game-name keys, battlegrounds; then PvPData.lua's
-- factions, vendors' places and rank titles.
function P.Names()
    local out = {}
    for key in pairs(GAME) do out[#out + 1] = EnglishOf(key) end
    for _, en in pairs(Battlegrounds()) do out[#out + 1] = en end
    if ns.PvPData then ns.PvPData.Names(out) end
    return out
end

-- The quartermasters and honor vendors (Names.lua's N.Sources asks them as NPCs).
function P.Npcs()
    local out = ns.PvPData and ns.PvPData.Npcs() or {}
    for key in pairs(GAME_NPC) do out[#out + 1] = EnglishOf(key) end
    return out
end
-- The reward items its rows show by name (Names.lua's N.Sources asks them as items).
function P.Items() return ns.PvPData and ns.PvPData.Items() or {} end

-- For K.Strings: nil when the key is not a game name; else our name, or false (FDJ.L shows its English).
function P.Game(key)
    if GAME_NPC[key] then
        local uk = ns.Names.Boss(EnglishOf(key))
        if type(uk) ~= "string" or uk == "" or uk:find("[%a|{}]") or not uk:find("[\208-\210]") then return false end
        return uk
    end
    if not GAME[key] then return nil end
    return Uk(EnglishOf(key)) or false
end

-- ── Templates with a game name in their slot (lesson 6) ────────────────────────────────────────
-- PVP_UPGRADE_WITH: an item (English: the journal asks the client only in its own language);
-- ARROW_TALK_GHOST: an NPC, ours or English; MAP_PAD_ELSEWHERE: "place - zone", the zone from the map API.
-- Every part ours: our line; else the whole line English, its slot put back into English (Whole.lua's English).
local SEP = " - "
local function Each(text, fn)
    local out, rest = {}, text
    while rest do
        local i = rest:find(SEP, 1, true)
        local part = fn(i and rest:sub(1, i - 1) or rest)
        if not part then return nil end
        out[#out + 1] = part
        rest = i and rest:sub(i + #SEP) or nil
    end
    return table.concat(out, SEP)
end
local function Half(t) return t:find("%a") and t:find("[\208-\210]") and true or false end

-- Each slot asks the route of its own kind (lesson 20): an item only in PVP_UPGRADE_WITH, an NPC for the ghost,
-- a place or an NPC (a marker's label) for the pad line. Names' maps first (the collector's answers), then
-- UADD.UALL itself (never text with [ ( | or a non-ASCII byte, lesson 25).
local KIND = { PVP_UPGRADE_WITH = "item", ARROW_TALK_GHOST = "npc", MAP_PAD_ELSEWHERE = "place" }
P.KIND = KIND
local function Route(name, p)
    local fn = UADD.UALL and UADD.UALL[name]
    if type(fn) ~= "function" or p:find("[\128-\255|%[%(]") then return nil end
    return (fn(p))
end
local ASK = {
    item = function(p) return ns.Names.Item(p) or Route("Item", p) end,
    npc = function(p) return ns.Names.Boss(p) or Route("Npc", p) end,
    place = function(p) return Uk(p) or ns.Names.Boss(p) or Route("Zone", p) or Route("Npc", p) end,
}
local function PartUk(kind, p)
    if not p:find("%a") then return p end
    local ask = ASK[kind]
    local uk = ask and ask(p)
    return type(uk) == "string" and uk ~= p and uk:find("[\208-\210]") and not uk:find("[%a|{}]") and uk or nil
end

-- A Ukrainian part back to the English it was made from (the journal's places, Content.lua's K.Build).
local function PartEn(p)
    if not p:find("[\208-\210]") then return p end
    local fdj = FDJ()
    local c = fdj and type(fdj.ContentLocales) == "table" and fdj.ContentLocales[ns.Lang.LOCALE]
    local places = type(c) == "table" and type(c.places) == "table" and c.places or {}
    for en, uk in pairs(places) do if uk == p then return en end end
    for en, uk in pairs(ns.Names.Npcs()) do if uk == p then return en end end
    return nil
end

-- out: the line FDJ.L made; L: FDJ's own L; English(key, ...): Whole.lua's whole English line.
function P.Slot(out, key, L, English, name, ...)
    if not ns.Lang.Active() or type(name) ~= "string" or type(out) ~= "string" or not Half(out) then return out end
    local kind = KIND[key]
    local uk = kind and Each(name, function(p) return PartUk(kind, p) end)
    if uk then
        local line = L(key, uk, ...)
        if type(line) == "string" and not Half(line) then return line end
    end
    return English(key, Each(name, PartEn) or name, ...)
end

-- ── FDJ.PvPBattlegroundName and the card titles ────────────────────────────────────────────────
local origName

-- The search list asks it too: while Search.lua searches in Ukrainian the name goes out in lower case
-- (Content.lua's K.Show), as FDJ lowers only A-Z, and K.proper gives the row its capitals back.
local function BattlegroundName(key, ...)
    local en = origName(key, ...)
    if not ns.Lang.Active() then return en end
    local ok, uk = pcall(Uk, en)
    if not (ok and uk) then return en end
    local shown, low = pcall(ns.Content.Show, uk)
    return shown and type(low) == "string" and low or uk
end

-- A card title the journal set to a battleground's English name: our name instead, while ours shows. Each
-- title hooked once; the hook leaves at once for any other text (lesson 12). A secret text is left (lesson 35).
local hooked, busy = setmetatable({}, { __mode = "k" }), false
local function OnTitle(fs, text)
    if busy or not ns.Lang.Active() then return end
    text = UADD.Plain(text)
    if type(text) ~= "string" then return end
    for _, en in pairs(Battlegrounds()) do
        if en == text then
            local uk = Uk(en)
            if uk then
                busy = true
                local ok, err = pcall(fs.SetText, fs, uk)
                if not ok then pcall(fs.SetText, fs, text) end   -- the English back, our hook kept out
                busy = false
                if not ok then error(err, 0) end
            end
            return
        end
    end
end

-- The hook must work again after "/uadd dj on" (lesson 19): a plain pcall that reports and counts its error,
-- never U.Safe (dead for the session once the module went off for errors); OnTitle checks ns.Lang itself.
local function Guard(fn)
    return function(...)
        local ok, err = pcall(fn, ...)
        if ok then return end
        err = tostring(err)
        pcall(UADD.ReportError, err)
        pcall(UADD.Fault, "dj", err)
    end
end
local GuardTitle = Guard(OnTitle)

-- Texts the journal takes from the game (the rank card, a battleground page): PvPGame.lua.
P.Route, P.Guard = Route, Guard

-- Hooks the titles of the page's cards (made when the page first draws) and swaps the ones shown now; the
-- Honor & Ranks card's rank lines; a battleground page's game texts.
-- Only while the page is open (lesson 48): a later show draws its cards again, and a hooked title follows it.
function P.Cards()
    local game = ns.PvPGame
    if game then Guard(game.Rewards)() end     -- its error never stops the card titles below
    local panel = rawget(_G, "ForeverDungeonJournalPvPPanel")
    local box = type(panel) == "table" and panel.cards
    if type(box) ~= "table" or not (panel.IsShown and panel:IsShown()) then return end
    for _, c in ipairs(UADD.Children(box)) do
        local fs = type(c) == "table" and c.title
        if type(fs) == "table" and fs.SetText and fs.GetText then
            if not hooked[fs] then
                hooked[fs] = true
                hooksecurefunc(fs, "SetText", GuardTitle)
            end
            GuardTitle(fs, fs:GetText())
        end
        if game then game.Card(c) end
    end
end

-- The rewards page draws its rows' Ukrainian the moment it makes them (pooled rows, made by the first draw that
-- needs them). The journal's family draws that in its Cyrillic member, which has no middle dot, and the timed
-- look (Screen.lua) comes up to MIN_GAP later: boxes on a row's first draw until then (lesson 54 again). So the
-- page is looked over in the frame it is drawn: after FDJ.OpenPvPRewards, and after each of its own redraws,
-- which end by sizing the scroll child (a hook on that frame's SetHeight). The look puts fonts and glue only,
-- and only while ours shows (Screen.Now); an error is counted (Guard) and the timed look still comes.
local opened, sized = false, setmetatable({}, { __mode = "k" })
local GuardDrawn
local function Drawn()
    local page = rawget(_G, "ForeverDungeonJournalPvPRewardsPage")
    if type(page) ~= "table" or type(page.IsVisible) ~= "function" or not page:IsVisible() then return end
    local content = rawget(page, "content")
    if type(content) == "table" and not sized[content] and type(content.SetHeight) == "function" then
        sized[content] = true
        hooksecurefunc(content, "SetHeight", GuardDrawn)
    end
    ns.Screen.Now(page)
end
GuardDrawn = Guard(Drawn)

-- FDJ's own function is kept from the first Install on (lesson 37): when another addon's wrapper sat on ours
-- at an off, the next on puts ours on top again and calls FDJ's own, never that wrapper (it calls ours: a loop).
-- The page's draw hook stays for the session (hooksecurefunc); with ours off it does nothing (Screen.Now).
function P.Install(fdj)
    if not opened and type(fdj.OpenPvPRewards) == "function" then
        opened = true
        hooksecurefunc(fdj, "OpenPvPRewards", GuardDrawn)
    end
    if type(fdj.PvPBattlegroundName) == "function" and fdj.PvPBattlegroundName ~= BattlegroundName then
        origName = origName or fdj.PvPBattlegroundName
        fdj.PvPBattlegroundName = BattlegroundName
    end
end

function P.Uninstall(fdj)
    if origName and fdj.PvPBattlegroundName == BattlegroundName then fdj.PvPBattlegroundName = origName end
end

-- Hold, release, off, on: the PvP page or a battleground's page drawn again through the journal's own calls
-- while seen (its names are set when it draws), after combat, once (lesson 36). Seen: IsVisible, as a page
-- stays IsShown in a closed journal (and OpenPvPPage would open it). OpenPvPRewards scrolls to the top, so
-- the player's place on the page is put back after it.
local waiting = false
local function Seen(f) return type(f) == "table" and type(f.IsVisible) == "function" and f:IsVisible() and true or false end
function P.Redraw()
    local fdj = FDJ()
    if waiting or not fdj then return end
    if UADD.AfterCombat(function() waiting = false UADD.SafeCall(P.Redraw) end) then waiting = true return end
    local page = rawget(_G, "ForeverDungeonJournalPvPRewardsPage")
    if Seen(page) and type(fdj.IsPvPRewardsShown) == "function" and fdj.IsPvPRewardsShown()
        and page.key and type(fdj.OpenPvPRewards) == "function" then
        local scroll = type(page.scroll) == "table" and page.scroll or nil
        local at = scroll and type(scroll.GetVerticalScroll) == "function" and scroll:GetVerticalScroll()
        fdj.OpenPvPRewards(page.key, page.side)
        if type(at) == "number" and at > 0 and type(scroll.SetVerticalScroll) == "function" then
            scroll:SetVerticalScroll(at)
        end
    elseif Seen(rawget(_G, "ForeverDungeonJournalPvPPanel")) and type(fdj.IsPvPPageShown) == "function"
        and fdj.IsPvPPageShown() and type(fdj.OpenPvPPage) == "function" then
        fdj.OpenPvPPage()
    end
    P.Cards()
    ns.Screen.Schedule()
end
