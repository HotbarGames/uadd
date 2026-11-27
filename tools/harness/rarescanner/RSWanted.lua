-- Stand-in for RareScanner's wanted-rare alerts (its Core/Plugins/WantedPlugin, RSWantedPopup.lua and the
-- scanner button's wanted mode in RareScanner.lua), for tools/harness/flow_rarescanner_wanted.py. It names
-- locale keys only; every word comes from RareScanner's own enUS table. The lines are glued as it glues them:
-- the button's line by the offer's state, the raid warning's "<title> <name>", the chat line "<title> <NPC
-- link>: <text with a map pin link>" with its two hints, and its chat lines (one with the game's time words).

local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner")
local S = RareScannerStandIn
local button = S.button
button.Description_text = button:CreateFontString(nil, "OVERLAY", "GameFontNormal")
S.chat, S.warnings = {}, {}

local function Print(msg) S.chat[#S.chat + 1] = "|cffffcc00RareScanner|r: " .. msg end

function button:SetWantedText(text) self.Description_text:SetText(text) end

function button:DisplayMessages(entityID, name, message, chatMessage)
    if not name then return end
    if not S.warn then
        S.warn = CreateFrame("Frame", "RareScannerRaidWarningFrame", UIParent)
        S.warn.slot = S.warn:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        function S.warn:AddMessage(m) self.slot:SetText(m) S.warnings[#S.warnings + 1] = m end
        S.warn:Show()
    end
    S.warn:AddMessage(message or string.format(AL["ALARM_MESSAGE"], name))
    Print(chatMessage or string.format(AL["ALARM_MESSAGE"], name))
end
S.ownDisplay = button.DisplayMessages

local function PinLink(mapID, x, y)
    return string.format("|cffffff00|Hworldmap:%d:%d:%d|h[%s%s]|h|r", mapID, math.floor(x * 10000 + 0.5),
        math.floor(y * 10000 + 0.5), "", AL["WANTED_POPUP_MAP_PIN"])
end

local function NpcLink(id, mapID, name)
    return string.format("|cffff9900|Haddon:RareScanner:NPC:%s:%s:5000:5000:0|h[%s]|h|r", id, mapID, name)
end

-- state: "offer", "requested" (with seconds left) or "rejected", as RSWantedPopup.GetText reads it.
function S.WantedText(state, left)
    if state == "requested" then return string.format(AL["WANTED_POPUP_WAITING"], left or 0) end
    if state == "rejected" then return AL["WANTED_POPUP_NOT_INVITED"] end
    return AL["WANTED_POPUP_CLICK"]
end

-- An alert arrives (RSWantedPopup.Show: Notify, then the button in wanted mode).
function S.Wanted(o)
    local title = o.isWanted and AL["WANTED_POPUP_TITLE"] or AL["WANTED_POPUP_TITLE_UNWANTED"]
    local chat = string.format("%s %s: %s", title, NpcLink(o.npcID, o.mapID, o.name),
        string.format(AL["WANTED_POPUP_DESC"], PinLink(o.mapID, 0.5, 0.5)))
    if not o.isWanted then chat = chat .. " " .. AL["WANTED_POPUP_UNWANTED_HINT"] end
    if o.combat then chat = chat .. " " .. string.format(AL["WANTED_POPUP_COMBAT_HINT"], 120) end
    button.NextButton:AddWanted(o)
    button:DisplayMessages(o.npcID, o.name, string.format("%s %s", title, o.name), chat)
    button.Title:SetText(o.name)
    button:SetWantedText(S.WantedText(o.state, o.left))
    button:Show()
end

-- Its chat lines: whole texts, the rejection reasons, and the lines with a name or the game's time words.
local WHOLE = { "WANTED_POPUP_NO_REPLY", "WANTED_POPUP_REQUEST_SENT", "WANTED_POPUP_DEAD", "WANTED_POPUP_SEND_ERROR",
    "WANTED_POPUP_DECLINED_DEAD", "WANTED_POPUP_HOST_MOVED", "WANTED_POPUP_REJECTION_GROUP_FULL",
    "WANTED_POPUP_REJECTION_NOT_LEADER", "WANTED_POPUP_REJECTION_NO_MOVES", "WANTED_POPUP_REJECTION_HOST_MOVED",
    "WANTED_POPUP_REJECTION_UNKNOWN" }
function S.WantedChat(name, player, span)
    for _, key in ipairs(WHOLE) do Print(AL[key]) end
    return {
        nobody = string.format(AL["WANTED_HOST_NOBODY"], name), wait = string.format(AL["WANTED_HOST_WAIT"], name),
        moved = string.format(AL["WANTED_HOST_MOVED"], player, name),
        moves = string.format(AL["WANTED_POPUP_NO_MOVES"], span),
    }
end
