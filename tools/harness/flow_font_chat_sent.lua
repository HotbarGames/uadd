-- Lua helpers for flow_font_chat.py, part 2 (docs/LESSONS18.md lesson 114): what Questie SENDS (group, raid, emote) never
-- changes with the player's own chat font; what it prints of the same event does. Run after flow_font_chat.lua.
local H = HARNESS
local M = H.btn
local Bad, C = M.h.Bad, M.c
local HasCyr, Said, Face, Prepare, Q, LATIN = C.HasCyr, C.Said, C.Face, C.Prepare, C.Q, C.LATIN

-- 11 each event with a good, a Latin and a good font again, on its own quest each time: a line's quest link is cut out,
-- the rest must be the same.
function M.chatSent()
    local bad = {}
    Prepare()
    local A, P, l10n = Q("QuestieAnnounce"), Questie.db.profile, Q("l10n")
    P.questAnnounceLocally, P.questieShutUp, P.questAnnounceChannel = true, false, "both"
    for _, k in ipairs({ "Accepted", "Abandoned", "Completed", "Objectives", "Items" }) do P["questAnnounce" .. k] = true end
    local sent = {}
    local function Send(text, channel) sent[#sent + 1] = tostring(channel) .. ": " .. tostring(text) end
    local raid, group, send, old = IsInRaid, IsInGroup, C_ChatInfo.SendChatMessage, SendChatMessage
    C_ChatInfo.SendChatMessage, SendChatMessage = Send, Send
    local info = C_Item.GetItemInfo
    C_Item.GetItemInfo = function(id) return "Gizmo", "|cffffffff|Hitem:" .. id .. "::::|h[Gizmo]|h|r" end
    local function Cut(text, id)
        local link = Q("QuestieLink").GetNativeQuestLinkStringById(id)
        local a, b = text:find(link or "?", 1, true)
        return a and text:sub(1, a - 1) .. "<quest>" .. text:sub(b + 1) or text
    end
    local at = 0
    local events = {
        accepted = { "Quest Accepted: ", function(id) A:AcceptedQuest(id) end },
        abandoned = { "Quest Abandoned: ", function(id) A:AbandonedQuest(id) end },
        completed = { "Quest Completed: ", function(id) A:CompletedQuest(id) end },
        objective = { "Gizmo: 4/4 for ", function(id) A:AnnounceObjectiveToChannel(id, "Gizmo: 4/4") end },
        item = { "Picked up ", function(id) A:AnnounceQuestItemLootedToChannel(id, 2589) end },
        flex = { nil, function() Q("QuestieSlash").HandleCommands("flex") end },
    }
    local function Round(file)
        Face(file)
        at = at + 1
        local got = {}
        for name, e in pairs(events) do
            sent = {}
            local printed = Said(e[2], M.ids[at])
            got[name] = Cut(table.concat(sent, " / "), M.ids[at])
            Bad(bad, #sent == 1, name .. ": sent " .. #sent .. " lines")
            if e[1] then
                Bad(bad, HasCyr(printed) == (file ~= LATIN) and (file ~= LATIN or printed:find(e[1], 1, true)),
                    name .. ", printed with " .. file .. ": " .. printed)
            end
        end
        Bad(bad, HasCyr(l10n("Completed")), "a label with a printed word turned English")     -- in its Journey window
        return got
    end
    for _, how in ipairs({ "PARTY", "RAID", "INSTANCE_CHAT" }) do
        IsInGroup = function(...) return select("#", ...) == 0 or how == "INSTANCE_CHAT" end
        IsInRaid = function() return how == "RAID" end
        local good, latin, back = Round("Fonts\\ARIALN.TTF"), Round(LATIN), Round("Fonts\\ARIALN.TTF")
        for name in pairs(events) do
            Bad(bad, HasCyr(good[name]) and good[name]:find(name == "flex" and "EMOTE: " or how .. ": ", 1, true),
                "the setup: " .. name .. " sent " .. good[name])
            Bad(bad, latin[name] == good[name] and back[name] == good[name], name .. " to " .. how .. " changed with the font: "
                .. good[name] .. " -> " .. latin[name])
        end
    end
    IsInRaid, IsInGroup, C_ChatInfo.SendChatMessage, SendChatMessage, C_Item.GetItemInfo = raid, group, send, old, info
    return bad
end
