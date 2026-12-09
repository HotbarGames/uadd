-- Harness only: the game calls the real Liminal Passage (the pinned copy, run as it is) needs and the harness stubs
-- lack. Loaded before it. No English of the addon here: names are made up ("Quixton"), numbers are the game's.
-- LimApi.who(rows) sets what the next /who gives; LimApi.mapNames[id] = name; LimApi.areas[id] = name.
local A = {}
LimApi = A
A.mapNames, A.areas, A.whoRows = { [1429] = "Quixton Vale", [1431] = "Quix Harbour" }, {}, {}
A.faction, A.class, A.resting, A.zone, A.subzone = "Alliance", "MAGE", false, "Quixton Vale", "Quix Inn"

local mapInfo = C_Map.GetMapInfo
C_Map.GetMapInfo = function(id)
    local n = A.mapNames[id]
    if n then return { mapID = id, name = n, mapType = 3, parentMapID = 1415 } end
    return mapInfo(id)
end
C_Map.GetAreaInfo = function(id) return A.areas[id] end
C_Map.CanSetUserWaypointOnMap = function() return true end
C_Map.SetUserWaypoint = function() end
C_Map.GetPlayerMapPosition = function() return { x = function() return 0.5 end, y = function() return 0.5 end,
    GetXY = function() return 0.5, 0.5 end } end
C_SuperTrack.SetSuperTrackedUserWaypoint = function() end

A.sent = {}
C_FriendList.SetWhoToUi = function() end
C_FriendList.SendWho = function(q) A.sent[#A.sent + 1] = q end
C_FriendList.GetNumWhoResults = function() return #A.whoRows, #A.whoRows end
C_FriendList.GetWhoInfo = function(i) return A.whoRows[i] end

C_ChatInfo = C_ChatInfo or {}
C_ChatInfo.InChatMessagingLockdown = C_ChatInfo.InChatMessagingLockdown or function() return false end
C_SpecializationInfo = C_SpecializationInfo or { GetAllClassIDs = function() return { 1, 2, 3, 4, 5, 7, 8, 9, 11 } end }
ChatFrameUtil = ChatFrameUtil or { SendTellWithMessage = function(name, msg) A.tell = { name, msg } end }
LFGWhoListFrame = LFGWhoListFrame or CreateFrame("Frame", "LFGWhoListFrame", UIParent)
WHO_COOLDOWN = WHO_COOLDOWN or "Who cooldown made up %d"
WHO_COOLDOWN_SHORT = WHO_COOLDOWN_SHORT or "Who short made up"
CLASS_ICON_TCOORDS = CLASS_ICON_TCOORDS or { MAGE = { 0.25, 0.5, 0, 0.25 } }
LOCALIZED_CLASS_NAMES_FEMALE = LOCALIZED_CLASS_NAMES_FEMALE or { MAGE = "Mage" }
LOCALIZED_CLASS_NAMES_MALE = LOCALIZED_CLASS_NAMES_MALE or { MAGE = "Mage" }
GetClassInfo = GetClassInfo or function(id) if id == 8 then return "Mage", "MAGE", 8 end end

UnitFactionGroup = function() return A.faction end
UnitClass = function() return A.class, A.class end
IsResting = function() return A.resting end
GetZoneText = function() return A.zone end
GetSubZoneText = function() return A.subzone end
