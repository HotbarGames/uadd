-- Lua helpers for flow_dialogueui_cua.py (game H): game names on Dialogue UI's quest window with ClassicUA
-- and no UALL Forever. Run after flow_dialogueui.lua (HARNESS.dui), before the game starts. Made-up quests and
-- items; UADD.UALL.Quest and .Item are stubbed as ClassicUA would answer (docs/LESSONS.md lesson 20).
local H = HARNESS
local M = H.dui
local QUEST_ID = 4242
local QUESTS = { ["The Wobbly Gizmo"] = "Хиткий ґаджет", ["The Late Sprocket"] = "Пізня шестірня" }
local ITEMS = { [901] = "Rusty Gizmo", [902] = "Plain Gizmo" }
local ITEMS_UA = { ["Rusty Gizmo"] = "Іржавий ґаджет", ["Plain Gizmo"] = "Простий ґаджет" }
local mode = "answer"      -- "answer", "wait" (ClassicUA not settled), "throw"
local late = false         -- "The Late Sprocket": no answer until M.cuaLate()
local uallf = false        -- C_AddOns.IsAddOnLoaded("UALLF") says yes
local asked = 0
M.cua = {}

local function Answer(t, en)
    asked = asked + 1
    if mode == "throw" then error("stand-in ClassicUA throws") end
    if mode == "wait" or (en == "The Late Sprocket" and not late) then return nil, true end
    return t[en]
end

function M.cuaSetup()
    local S = DialogueUIStandIn
    S.QUEST = "The Wobbly Gizmo"
    GetTitleText = function() return S.QUEST end
    GetQuestID = function() return QUEST_ID end
    GetItemInfo = function(id) return ITEMS[id] end
    if C_Item then C_Item.GetItemInfo = GetItemInfo end
    UADD.UALL.Quest = function(_, en) return Answer(QUESTS, en) end
    UADD.UALL.Item = function(en) return Answer(ITEMS_UA, en) end
    UADD.UALL.Npc = function(en)          -- asked with UALL Forever loaded too: not counted in `asked`
        if mode == "throw" then error("stand-in ClassicUA throws") end
        return en == "Wobbly Smith" and "Хиткий коваль" or nil
    end
    local real = C_AddOns.IsAddOnLoaded
    C_AddOns.IsAddOnLoaded = function(name)
        if name == "UALLF" then return uallf, uallf end
        return real(name)
    end
    local q = DUIQuestFrame
    local function Button(name, fields)
        local b = CreateFrame("Button", nil, q)
        b:SetPoint("TOPLEFT", q, "TOPLEFT", 0, 0)
        b.Name = S.Text(b, "DUIFont_Quest_Quest")
        for k, v in pairs(fields) do b[k] = v end
        M.cua[name] = b
    end
    Button("quest", { type = "availableQuest", questID = QUEST_ID })
    Button("plain", { type = "activeQuest", questID = 4243 })      -- "   <title>": level not known yet
    Button("late", { type = "availableQuest", questID = 4244 })
    Button("gossip", { type = "gossip" })                            -- the same words, no quest button
    Button("item", { itemID = 901 })
    Button("stale", { itemID = 902 })                                -- its text is not the item's name
    Button("portrait", {})                                           -- the NPC beside the quest: known by its frame
    q.FrontFrame.QuestPortrait = M.cua.portrait
end

M.CUA_EN = {
    quest = "|cffffff0012|r  The Wobbly Gizmo", plain = "    The Wobbly Gizmo", late = "|cff40c04011|r  The Late Sprocket",
    gossip = "The Wobbly Gizmo", item = "Rusty Gizmo", stale = "Rusty Gizmo",
    portrait = "Wobbly Smith",
}

-- Dialogue UI shows the page again: the header title (its event) and each button's text.
function M.cuaShow()
    H.fire("QUEST_DETAIL")
    for name, b in pairs(M.cua) do b.Name:SetText(M.CUA_EN[name]) end
end

function M.cuaText(name)
    if name == "title" then return DUIQuestFrame.FrontFrame.Header.Title:GetText() end
    return M.cua[name].Name:GetText()
end
function M.cuaMode(m) mode = m end
function M.cuaLate() late = true end
function M.cuaUallf(on) uallf = on end
function M.cuaAsked() return asked end
