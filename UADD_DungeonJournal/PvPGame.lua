-- Texts the journal's PvP pages take from the game, never through FDJ.L (journal 2.1.7; lesson 1 again,
-- docs/LESSONS6.md): the Honor & Ranks card's season, rank and Rank Points; a battleground page's faction, its
-- standing bar and the standing heads of its reward rows. Each is swapped only while it is the English the
-- journal builds now from the same globals and game calls; no global is written. The faction and the rank
-- title are game names (lesson 9): ClassicUA's or UALL Forever's, else the English stays. Their English comes
-- from PvPData.lua; PvP.lua's P.Cards calls in here.

local _, ns = ...
local Q = {}
ns.PvPGame = Q

local D = ns.PvPData
local GameText, Cyr = D.GameText, D.Cyr
local function Uk(en) return ns.PvP.Uk(en) end

-- ── The readers ──────────────────────────────────────────────────────────────────────────────
-- Each gets the text shown and gives ours only when that text is the English the journal builds now; anything
-- else, a global already Cyrillic, a game name nobody has: nil, and the English stays.
local function Word(id)
    local e = UADD.Glossary and UADD.Glossary.entries[id]
    return e and type(e.uk) == "string" and e.uk ~= "" and e.uk or nil
end
local function Fmt(f, ...)
    local ok, s = pcall(string.format, f, ...)
    return ok and s or nil
end
-- A number the game gave, or nil (a secret value is never read: lesson 35).
local function Num(v)
    local secret = rawget(_G, "issecretvalue")
    if type(secret) == "function" then
        local ok, yes = pcall(secret, v)
        if not ok or yes then return nil end
    end
    return tonumber(v)
end
local function Sex()
    local ok, v = pcall(UnitSex, "player")
    return ok and Num(v) or 2
end
-- Season (glossary pvp.season): UALL Forever's "%s сезон %d", ClassicUA's "сезон %d"; capital first, as a line.
-- The rank and its title: glossary pvp.rank_line, UALL Forever's "Ранг %d — %s".

-- The rank card's data, as the journal reads it (C_MajorFactions, the Rank Points faction 2800).
local function RankInfo()
    local api = rawget(_G, "C_MajorFactions")
    local fn = type(api) == "table" and api.GetMajorFactionProgressionInfo
    if type(fn) ~= "function" then return nil end
    local ok, info = pcall(fn, 2800)
    if not ok or type(info) ~= "table" then return nil end
    local level = Num(info.renownLevel)
    if not level then return nil end
    return level, Num(info.renownReputationEarned) or 0, Num(info.renownLevelThreshold) or 0
end

-- Rank titles whose UI-text word (UALL Forever 1.0.20's) means something else ("General": the settings tab's
-- «Загальне»; "Grunt": «Воїн») or is one word for several ranks (four sergeants: «Старший сержант»). They get
-- no Ukrainian, so the rank line stays whole English (lesson 9 again, docs/LESSONS6.md).
local NO_WORD = { ["General"] = true, ["Grunt"] = true, ["Sergeant Major"] = true, ["Master Sergeant"] = true,
    ["Senior Sergeant"] = true, ["First Sergeant"] = true }
Q.NO_WORD = NO_WORD

-- A rank title: the collector's answer, else the UI-text route (ClassicUA first; "not now" in combat: English).
local function TitleUk(en)
    if type(en) ~= "string" or Cyr(en) or NO_WORD[en] then return nil end
    local uk = Uk(en) or ns.PvP.Route("Text", en)
    if type(uk) ~= "string" or uk == en or uk:find("[%a|{}]") or not Cyr(uk) then return nil end
    return uk
end

local function SeasonUk(text)
    if type(GetCurrentArenaSeason) ~= "function" then return nil end
    local ok, n = pcall(GetCurrentArenaSeason)
    n = ok and Num(n)
    if not n or n <= 0 then return nil end
    local f = GameText("EXPANSION_SEASON_NAME")
    local en = f and Fmt(f, "", n)
    if en then
        if text ~= (en:gsub("^%s+", "")) then return nil end
    elseif tonumber(text:match("^%a+ (%d+)$")) ~= n then   -- the journal's own word when the game has none
        return nil
    end
    local w = Word("pvp.season")
    return w and (w .. " " .. n) or nil
end

local function RankUk(text)
    local level = RankInfo()
    if not level then return nil end
    if level <= 0 then
        local en = GameText("PVP_RANK_0_NAME") or (text:find("^%a[%a' ]*$") and text)
        return en == text and TitleUk(text) or nil
    end
    local okF, faction = pcall(UnitFactionGroup, "player")
    local title = D.RankTitle(level, okF and UADD.Plain(faction) == "Alliance", Sex())
    local both, rank = GameText("PVP_RANK_NUMBER_AND_TITLE"), Word("pvp.rank")
    local line = title and both and Fmt(both, level, title)
    if line then
        local t = text == line and TitleUk(title)
        local f = Word("pvp.rank_line")
        return t and f and Fmt(f, level, t) or nil
    end
    if title then return text == title and TitleUk(title) or nil end
    local num = GameText("PVP_RANK_NUMBER")
    if num and rank and text == Fmt(num, level) then return rank .. " " .. level end
    return nil
end

-- "<words>: <colour>%d / %d<end>": our words, the rest of the game's template as it is (its colour codes kept).
local function PointsUk(text)
    local _, points, need = RankInfo()
    local f, word = GameText("PVP_RANK_CURRENT_PROGRESS"), Word("pvp.rank_points")
    if not (points and f and word) or text ~= Fmt(f, points, need) then return nil end
    local i = f:find(":", 1, true)
    if not i or not f:sub(1, i - 1):find("^%a[%a ]*$") then return nil end
    local tail = f:sub(i)
    local bare = tail:gsub("|cn[%w_]+:", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("%%%a", "")
    if bare:find("[%a|]") then return nil end
    return Fmt(word .. tail, points, need)
end

-- A standing (FACTION_STANDING_LABEL1-8): ClassicUA's words, as in the rest of UADD (glossary rep.*), by sex.
local STANDING = { "rep.hated", "rep.hostile", "rep.unfriendly", "rep.neutral", "rep.friendly", "rep.honored",
    "rep.revered", "rep.exalted" }
local FEMININE = { "Ненависна", "Ворожа", "Недружня", "Нейтральна", "Дружня", "Почесна", "Шанована", "Возвеличена" }
Q.FEMININE = FEMININE
local function IsStanding(n, text)
    local key, sex = "FACTION_STANDING_LABEL" .. n, Sex()
    if type(GetText) == "function" then
        local ok, t = pcall(GetText, key, sex)
        t = ok and UADD.Plain(t)
        if type(t) == "string" and t ~= "" and not t:find("^FACTION_STANDING") then return t == text end
    end
    local g = GameText(key)
    if g then return g == text end
    local e = UADD.Glossary and UADD.Glossary.entries[STANDING[n]]   -- the journal's own word when the game has none
    for _, en in ipairs(e and type(e.en) == "table" and e.en or {}) do
        if en == text then return true end
    end
    return false
end
local function StandingUk(text)
    if #text > 20 or not text:find("^%a+$") then return nil end
    for n = 1, #STANDING do
        if IsStanding(n, text) then
            if Sex() == 3 then return FEMININE[n] end
            return Word(STANDING[n])
        end
    end
    return nil
end
-- The standing bar: the standing, then "  <value> / <size>" (numbers only) or nothing.
local function BarUk(text)
    local head, tail = text:match("^(%a+)(  [^%a|\128-\255]+)$")
    local uk = StandingUk(head or text)
    return uk and (uk .. (tail or "")) or nil
end

local function FactionUk(text)
    if not text:find("^%a") then return nil end
    for _, en in ipairs(D.Factions()) do
        if en == text then return Uk(en) end
    end
    return nil
end

local READ = { season = SeasonUk, rank = RankUk, points = PointsUk, bar = BarUk, standing = StandingUk,
    faction = FactionUk }
Q.READ = READ

-- ── The hooks ────────────────────────────────────────────────────────────────────────────────
local role, busy = setmetatable({}, { __mode = "k" }), false

-- Ours on the text, in a Cyrillic font (lesson 45): no Cyrillic font took, the English back. busy is always
-- put back, whatever throws.
local function Put(fs, text, uk)
    busy = true
    local ok, err = pcall(function()
        fs:SetText(uk)
        if not UADD.IsCyrFont((fs:GetFont())) then ns.Fonts.Fix(fs) end
        return UADD.IsCyrFont((fs:GetFont())) and true or false
    end)
    if not (ok and err) then pcall(fs.SetText, fs, text) end
    busy = false
    if not ok then error(err, 0) end
end

-- A SetText hook: leaves at once for a text of no role, ours, or not the journal's English (lesson 12).
local function OnGameText(fs, text)
    if busy or not ns.Lang.Active() then return end
    local read = READ[role[fs]]
    text = UADD.Plain(text)
    if not read or type(text) ~= "string" or text == "" or Cyr(text) then return end
    local uk = read(text)
    if type(uk) == "string" and uk ~= text then Put(fs, text, uk) end
end
-- PvP.lua's Guard (lesson 19): a plain pcall that reports and counts, so the hook works again after "on".
local GuardGame = ns.PvP.Guard(OnGameText)

local function IsText(fs) return type(fs) == "table" and type(fs.SetText) == "function" and type(fs.GetText) == "function" end
-- Hooked once; the text shown now swapped too.
local function Hook(fs, kind)
    if not IsText(fs) then return end
    if not role[fs] then hooksecurefunc(fs, "SetText", GuardGame) end
    role[fs] = kind
    GuardGame(fs, fs:GetText())
end

-- A battleground page, while it is shown (lesson 48): the faction, the standing bar, each standing head (the
-- detailed view's heads, the Compact view's line labels: the journal's pooled texts on the page).
function Q.Rewards()
    local page = rawget(_G, "ForeverDungeonJournalPvPRewardsPage")
    if type(page) ~= "table" or not (page.IsShown and page:IsShown()) then return end
    Hook(page.info, "faction")
    Hook(type(page.repBar) == "table" and page.repBar.label, "bar")
    local box = page.content
    if type(box) ~= "table" then return end
    for _, r in ipairs(UADD.Regions(box)) do
        if type(r) == "table" and r.GetObjectType and r:GetObjectType() == "FontString" then Hook(r, "standing") end
    end
    for _, h in ipairs(UADD.Children(box)) do
        if type(h) == "table" and IsText(h.text) then Hook(h.text, "standing") end
    end
end

-- The Honor & Ranks card's three rank lines (the journal refreshes them on its own events, so they are hooked).
function Q.Card(c)
    if type(c) ~= "table" or not IsText(c.rankSeason) then return end
    Hook(c.rankSeason, "season")
    Hook(c.rankName, "rank")
    Hook(c.rankPoints, "points")
end
