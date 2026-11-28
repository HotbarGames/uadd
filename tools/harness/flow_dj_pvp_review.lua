-- The review's fixes on the journal's PvP pages (steps 14-19 of flow_dj_pvp.py, flow_dj_pvp_review.py). Loaded
-- after flow_dj_pvp.lua; adds to its H.djpvp.
local H = HARNESS
local M = H.djpvp

local function FDJ() return rawget(_G, "ForeverDungeonJournal_NS") end
local function DJ() return H.ns.UADD_DungeonJournal end
local function Errors()
    local h = UADD.DB().health
    return type(h) == "table" and type(h.errors) == "table" and tonumber(h.errors.dj) or 0
end

-- PvP.lua's P.Slot throws: FDJ.L's line for an item slot, whether FDJ.L ran, the errors counted, module off.
function M.slotThrows(item)
    local P = DJ().PvP
    local was, before = P.Slot, Errors()
    P.Slot = function() error("flow: P.Slot throws") end
    local ok, out = pcall(FDJ().L, "PVP_UPGRADE_WITH", item)
    P.Slot = was
    return ok, ok and out or tostring(out), Errors() - before, UADD.IsTurnedOff("dj") and true or false
end

-- A key's word in the module's words (nil: none), and FDJ.L's line for it.
function M.ours(key) return DJ().uiStrings[key] end
function M.line(key)
    local ok, out = pcall(FDJ().L, key)
    return ok and out or ""
end

-- Each slot asks the route of its kind: the lines with an item and an NPC of the same English but other words in
-- Names' maps; then with only a live UADD.UALL.Item that answers everything; then only a live UADD.UALL.Npc.
function M.kinds(en, itemUk, npcUk)
    local maps, R = DJ().Names.maps, UADD.UALL
    local wi, wn = maps.Item[en], maps.Npc[en]
    maps.Item[en], maps.Npc[en] = itemUk, npcUk
    local a = { pcall(M.slots, en, en, en) }
    maps.Item[en], maps.Npc[en] = nil, nil
    local ri, rn, rz = R.Item, R.Npc, R.Zone
    local function none() return nil end
    R.Item, R.Npc, R.Zone = function() return itemUk end, none, none
    local b = { pcall(M.slots, en, en, en) }
    R.Item, R.Npc = none, function() return npcUk end
    local c = { pcall(M.slots, en, en, en) }
    R.Item, R.Npc, R.Zone = ri, rn, rz
    maps.Item[en], maps.Npc[en] = wi, wn
    return a[2], a[3], a[4], b[2], b[3], b[4], c[2], c[3], c[4]
end

-- A battleground's name while Search.lua searches in Ukrainian (K.folding): as handed out, as K.proper gives it
-- back to the row, and the folded name.
function M.folded(key, uk)
    local K = DJ().Content
    local en = M.bgEnglish(key)
    local was = M.know(en, uk)
    K.folding, K.proper = true, {}
    local ok, low = pcall(FDJ().PvPBattlegroundName, key)
    K.folding = false
    local back = ok and K.proper[low]
    K.proper = {}
    M.know(en, was)
    return ok and low or "", back or "", K.Fold(uk)
end

-- PvP.lua's P.Redraw on a battleground's page scrolled down (the scroll's place after it), then with the journal
-- closed (the page still IsShown): how many times it drew the page again or opened it, the page still IsShown,
-- and the journal still closed.
function M.redraw()
    local fdj, P = FDJ(), DJ().PvP
    M.open("WSG", "Alliance", false)
    local page = rawget(_G, "ForeverDungeonJournalPvPRewardsPage")
    local sc = page.scroll
    local g, s = rawget(sc, "GetVerticalScroll"), rawget(sc, "SetVerticalScroll")
    local at = 0
    sc.GetVerticalScroll = function() return at end
    sc.SetVerticalScroll = function(_, v) at = v end
    sc:SetVerticalScroll(120)
    P.Redraw()
    local kept = at
    local calls, o1, o2 = 0, fdj.OpenPvPRewards, fdj.OpenPvPPage
    fdj.OpenPvPRewards = function(...) calls = calls + 1 return o1(...) end
    fdj.OpenPvPPage = function(...) calls = calls + 1 return o2(...) end
    _G.ForeverDungeonJournalFrame:Hide()
    local still = page:IsShown() and true or false
    P.Redraw()
    local closed = not _G.ForeverDungeonJournalFrame:IsShown()
    fdj.OpenPvPRewards, fdj.OpenPvPPage = o1, o2
    sc.GetVerticalScroll, sc.SetVerticalScroll = g, s
    return kept, calls, still, closed
end

-- Another addon wraps each journal function UADD wraps (its wrapper calls the one it saw: ours).
local WRAPPED = { "PvPBattlegroundName", "L", "LocalizeQuestField", "LocalizeFreeText", "LocalizeObjectives",
    "HomeLevelText", "ItemsTBDText" }
function M.stack()
    local fdj, n = FDJ(), 0
    for _, name in ipairs(WRAPPED) do
        local under = fdj[name]
        if type(under) == "function" then
            fdj[name] = function(...) return under(...) end
            n = n + 1
        end
    end
    return n
end

-- Each wrapped function called: the names whose call overflowed the stack, then the PvP name and the rank line.
function M.calls()
    local fdj, loops = FDJ(), {}
    local args = { PvPBattlegroundName = { "WSG" }, L = { "PVP_RANK", 5 }, LocalizeQuestField = { 1, "name" },
        LocalizeFreeText = { "Ashenvale" }, LocalizeObjectives = { 1, {} }, HomeLevelText = {}, ItemsTBDText = {} }
    for _, name in ipairs(WRAPPED) do
        if type(fdj[name]) == "function" then
            local ok, err = pcall(fdj[name], (unpack or table.unpack)(args[name]))
            if not ok and tostring(err):find("overflow") then loops[#loops + 1] = name end
        end
    end
    local _, bg = pcall(fdj.PvPBattlegroundName, "WSG")
    local _, rank = pcall(fdj.L, "PVP_RANK", 5)
    return table.concat(loops, " "), type(bg) == "string" and bg or "", type(rank) == "string" and rank or ""
end
