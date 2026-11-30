-- The texts the journal's PvP pages take from the game (steps 20-23 of flow_dj_pvp.py, flow_dj_pvp_rank.py):
-- the Honor & Ranks card's season, rank and Rank Points, a battleground page's faction, standing bar, standing
-- heads and quartermaster line. Loaded after flow_dj_pvp_review.lua; adds to its H.djpvp. The game's rank API
-- and globals are stand-ins here (the shapes the journal reads); the rank titles are made up.
local H = HARNESS
local M = H.djpvp

local function FDJ() return rawget(_G, "ForeverDungeonJournal_NS") end
local function DJ() return H.ns.UADD_DungeonJournal end
local function Cyr(t) return type(t) == "string" and t:find("[\208\209\210][\128-\191]") ~= nil end
local function Words(t)
    return (t:gsub("|cn[%w_]+:", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
end

-- The rank the stand-in C_MajorFactions gives; the made-up title for a GetText key.
local rank, titles = { level = 0, points = 100, need = 750 }, {}
local realGetText
function M.rankStage(level, points, need)
    rank.level, rank.points, rank.need = level, points, need
    C_MajorFactions = { GetMajorFactionProgressionInfo = function(id)
        if id ~= 2800 then return nil end
        return { renownLevel = rank.level, renownReputationEarned = rank.points, renownLevelThreshold = rank.need }
    end }
    GetCurrentArenaSeason = function() return 1 end
    EXPANSION_SEASON_NAME = "%s Season %d"
    PVP_RANK_CURRENT_PROGRESS = "Rank Points: |cnHIGHLIGHT_FONT_COLOR:%d / %d|r"
    PVP_RANK_0_NAME = "Wobbly Recruit"
    PVP_RANK_NUMBER_AND_TITLE = "Rank %d: %s"
    PVP_RANK_NUMBER = "Rank %d"
    Enum.PvPRanks = { Rank_1 = 5 }
    realGetText = realGetText or GetText
    GetText = function(key, ...)
        if titles[key] then return titles[key] end
        return realGetText(key, ...)
    end
end
-- A made-up title for a level (the harness's side is the Alliance: "PVP_RANK_<4 + level>_1").
function M.rankTitle(level, en) titles["PVP_RANK_" .. (4 + level) .. "_1"] = en end
-- A title the UI-text route knows (UADD.UALL.Text, lesson 20): it stays known after an off and on, which load
-- the collector's maps again from its saved copy.
local texts, realText = {}, nil
function M.knowText(en, uk)
    if not realText then
        realText = UADD.UALL.Text or function() return nil end
        UADD.UALL.Text = function(t, ...)
            if texts[t] then return texts[t] end
            return realText(t, ...)
        end
    end
    texts[en] = uk
end

local function HonorCard()
    local panel = rawget(_G, "ForeverDungeonJournalPvPPanel")
    for _, c in ipairs({ panel.cards:GetChildren() }) do
        if c:IsShown() and c.rankSeason and c.rankName:IsShown() then return c end
    end
    return nil
end

-- The card's three lines now: shown, season, rank, points, each Ukrainian line in a Cyrillic font.
function M.rankLines()
    local c = HonorCard()
    if not c then return false, "", "", "", false end
    local fonts = true
    local out = {}
    for i, fs in ipairs({ c.rankSeason, c.rankName, c.rankPoints }) do
        local t = fs:GetText() or ""
        if Cyr(t) and not UADD.IsCyrFont((fs:GetFont())) then fonts = false end
        out[i] = t
    end
    return true, out[1], out[2], out[3], fonts
end
-- The journal's own refresh of the card (UPDATE_FACTION and the like): no redraw of the page.
function M.rankRefresh()
    local c = HonorCard()
    if c and c.fdjUpdateRank then c.fdjUpdateRank() return true end
    return false
end
function M.words(t) return Words(t) end

-- ── A battleground's page ────────────────────────────────────────────────────────────────────
-- The journal's data for a side (read here, never written down): its faction, its quartermaster and place.
function M.sideNames(key, side)
    local s = FDJ().PVP_REWARDS[key][side]
    local place = s.vendor.label:match("\226\128\148 (.+)$")
    return s.factionName, s.vendor.targetName, place
end
-- Whether the collector asks for them (Names.lua's N.Sources): the faction and place as zones, the NPC as one.
function M.asked(key, side)
    local faction, npc, place = M.sideNames(key, side)
    local src = DJ().Names.Sources()
    local function In(kind, en)
        for _, e in ipairs(src[kind]) do if e.en == en then return true end end
        return false
    end
    return In("zones", faction), In("Npc", npc), In("zones", place)
end
-- A place only a quartermaster's line names (made up; today every real one is asked as a zone anyway): the
-- collector asks for it too. The journal's label is put back.
function M.askedPlace(key, side)
    local v = FDJ().PVP_REWARDS[key][side].vendor
    local was = v.label
    v.label = v.targetName .. " \226\128\148 Wobbly Vale, Gizmo Hollow"
    local ok, src = pcall(DJ().Names.Sources)
    v.label = was
    local a, b = false, false
    for _, e in ipairs(ok and src.zones or {}) do
        if e.en == "Wobbly Vale" then a = true elseif e.en == "Gizmo Hollow" then b = true end
    end
    return a and b
end
-- A battleground page's view: the journal shows it Compact unless the player picked Detailed.
function M.bgDetailed(on)
    ForeverDungeonJournalDB = ForeverDungeonJournalDB or {}
    ForeverDungeonJournalDB.pvpBGDetailed = on and true or nil
end
-- New names in the maps, as the collector gives them (its ns.OnNames: a new content table, the page again).
function M.namesCame() DJ().OnNames() end

-- The page now: the faction line, the bar, the where line; the standing words shown (English and ours), each
-- Ukrainian text in a Cyrillic font.
function M.standings()
    local page = rawget(_G, "ForeverDungeonJournalPvPRewardsPage")
    local G = UADD.Glossary.entries
    local en, uk = {}, {}
    for _, id in ipairs({ "rep.hated", "rep.hostile", "rep.unfriendly", "rep.neutral", "rep.friendly", "rep.honored",
        "rep.revered", "rep.exalted" }) do
        for _, w in ipairs(G[id].en) do en[w] = true end
        uk[G[id].uk] = true
    end
    for _, w in ipairs(DJ().PvPGame.FEMININE or {}) do uk[w] = true end
    local nEn, nUk, fonts, seen = 0, 0, true, {}
    local function look(fs)
        if seen[fs] or not fs:IsShown() then return end
        seen[fs] = true
        local t = fs:GetText()
        if en[t] then nEn = nEn + 1 end
        if uk[t] then nUk = nUk + 1 end
        if Cyr(t) and not UADD.IsCyrFont((fs:GetFont())) then fonts = false end
    end
    local box = page.content
    for _, r in ipairs({ box:GetRegions() }) do if r.GetObjectType and r:GetObjectType() == "FontString" then look(r) end end
    for _, h in ipairs({ box:GetChildren() }) do if h:IsShown() and h.text then look(h.text) end end
    for _, fs in ipairs({ page.info, page.repBar.label }) do
        if Cyr(fs:GetText()) and not UADD.IsCyrFont((fs:GetFont())) then fonts = false end
    end
    local bar = page.repBar:IsShown() and page.repBar.label:GetText() or ""
    return page.info:GetText() or "", bar, Words(page.where:GetText() or ""), nEn, nUk, fonts
end

-- The bar's reader throws while the page draws: whether the page drew, the bar's text, the errors counted.
local function Errors()
    local h = UADD.DB().health
    return type(h) == "table" and type(h.errors) == "table" and tonumber(h.errors.dj) or 0
end
function M.readThrows()
    local READ = DJ().PvPGame.READ
    local was, before = READ.bar, Errors()
    READ.bar = function() error("flow: a reader throws") end
    local ok = pcall(M.open, "AB", "Alliance", false)
    pcall(DJ().PvP.Cards)
    READ.bar = was
    local page = rawget(_G, "ForeverDungeonJournalPvPRewardsPage")
    return ok and page:IsShown(), page.repBar.label:GetText() or "", Errors() - before
end

-- ── Step 25: the reward rows' item names (lesson 56) ──────────────────────────────────────────
-- How many names the journal's reward data shows are not asked of the collector as items, of how many.
function M.itemsMissing()
    local fdj, asked = FDJ(), {}
    for _, e in ipairs(DJ().Names.Sources().Item) do asked[e.en] = true end
    local all, miss = 0, 0
    local function Look(en)
        if type(en) ~= "string" or en == "" then return end
        all = all + 1
        if not asked[en] then miss = miss + 1 end
    end
    for _, en in pairs(fdj.PVP_ITEM_NAMES or {}) do Look(en) end
    for _, bg in pairs(fdj.PVP_REWARDS or {}) do
        for _, side in ipairs({ "Alliance", "Horde" }) do
            local s = type(bg) == "table" and bg[side]
            if type(s) == "table" then
                for _, list in pairs({ s[5], s[6], s[7], s[8], s.questRewards, s.mounts, s.supplies }) do
                    for _, e in ipairs(type(list) == "table" and list or {}) do Look(type(e) == "table" and e[1]) end
                end
            end
        end
    end
    return miss, all
end
-- The open page's shown reward rows (an item and a name line).
local function RewardRows()
    local page, out = rawget(_G, "ForeverDungeonJournalPvPRewardsPage"), {}
    for _, r in ipairs({ page.content:GetChildren() }) do
        if r:IsShown() and type(r.item) == "table" and type(r.item[2]) == "string" and r.name then out[#out + 1] = r end
    end
    return out
end
function M.firstReward() local r = RewardRows()[1] return r and r.item[2] end
-- For a failing step's detail: the shown rows' items and texts.
function M.rewardTexts()
    local out = {}
    for i, r in ipairs(RewardRows()) do
        if i > 4 then break end
        out[#out + 1] = r.item[2] .. " = " .. tostring(r.name:GetText())
    end
    return table.concat(out, "; ")
end
-- The row that shows the item en: its text, and whether a Cyrillic text is in a Cyrillic font.
function M.rewardRow(en)
    for _, r in ipairs(RewardRows()) do
        if r.item[2] == en then
            local t = r.name:GetText() or ""
            return t, not Cyr(t) or UADD.IsCyrFont((r.name:GetFont()))
        end
    end
    return "", false
end

-- The standing words for a sex (2 he, 3 she): the stand-in UnitSex.
local realSex
function M.sex(n)
    realSex = realSex or UnitSex
    UnitSex = function() return n end
end
