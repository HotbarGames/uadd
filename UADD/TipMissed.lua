-- UADD core, for U.TipLines (UADD/Lines.lua): the missed note on tooltip lines (docs/LESSONS9.md, "Lesson 13 again").
-- Kept apart from Lines.lua only to keep each file small.
--
-- The game fills a spell's or an item's text (SetSpellByID, SetItemByID, SetHyperlink, ...) with AddLine from its own
-- code, also on an addon's own tooltip, and other addons add their lines while it fills: none of that is the addon's
-- text. A miss the addon's own file added itself (U.MadeBy) is noted at once; any other waits for the end of the
-- frame, and each fill's post-hook drops what waits for that tooltip. So a line the addon adds through the game's
-- helpers still counts, unless a fill made it. By source, never by words (lesson 13).
--
-- U.TipMissed(o) -> Note(tip, text, mine, st): o.from and o.missed as U.TipLines has them. mine: the addon's own tooltip
-- (any line may be a miss); else only a line no game code came between (U.DirectSource). The stack's answers are
-- kept by text (U.SourceMemo). U.TipFills(tip): the fills' post-hooks, once a tooltip, shared by every module.

local U = UADD
local C = U.PerfN or {}                              -- call counts for /uadd cpu (UADD/Perf.lua)

local FILLS = { "SetSpellByID", "SetItemByID", "SetHyperlink", "SetBagItem", "SetInventoryItem", "SetAction",
    "SetMerchantItem", "SetLootItem", "SetQuestItem", "SetQuestLogItem", "SetTradeSkillItem", "SetCraftItem",
    "SetCraftSpell", "SetTrainerService", "SetSpellBookItem", "SetUnitAura", "SetUnitBuff", "SetUnitDebuff",
    "SetAuctionItem", "SetInboxItem", "SetSendMailItem", "SetTradePlayerItem", "SetTradeTargetItem",
    "SetBuybackItem", "SetPetAction", "SetShapeshift", "SetTalent", "SetUnit", "SetLootRollItem",
    "SetQuestRewardSpell", "SetQuestLogRewardSpell", "SetMerchantCostItem", "SetInventoryItemByID" }
local held, heldN, MAX_HELD, ticking = {}, 0, 200, false
local fillHooked = setmetatable({}, { __mode = "k" })

local function Flush()
    ticking = false
    local now = held
    held, heldN = {}, 0
    for _, list in pairs(now) do
        for i = 1, #list, 2 do U.Missed(list[i], list[i + 1]) end
    end
end
local function FlushSafe() U.SafeCall(Flush) end

local function Hold(tip, key, text, sure)
    if sure or not (C_Timer and C_Timer.After) then return U.Missed(key, text) end
    if heldN >= MAX_HELD then return end
    local list = held[tip]
    if not list then list = {} held[tip] = list end
    list[#list + 1] = key
    list[#list + 1] = text
    heldN = heldN + 1
    if not ticking then ticking = pcall(C_Timer.After, 0, FlushSafe) end
end

local function Filled(tip)
    if C.on then C.fill = (C.fill or 0) + 1 end
    local list = held[tip]
    if list then held[tip], heldN = nil, heldN - #list / 2 end
end

function U.TipFills(tip)
    if fillHooked[tip] then return end
    fillHooked[tip] = true
    for _, m in ipairs(FILLS) do
        if type(tip[m]) == "function" then hooksecurefunc(tip, m, Filled) end
    end
end

function U.TipMissed(o)
    local Direct, made = U.DirectSource(o.from), U.SourceMemo()
    return function(tip, text, mine, st)                -- st: the call's shared stack read (U.TipStack)
        if not (mine or Direct(text, st)) then return end
        local sure = made.Get(text)                     -- did the addon's file add it itself (U.MadeBy)
        if sure == nil then sure = (st or U).MadeBy(o.from) made.Put(text, sure) end
        Hold(tip, o.missed, text, sure)
    end
end
