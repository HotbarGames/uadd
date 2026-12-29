-- UADD - OneForAll: its lines in a player's tooltip, and two other tooltip lines, each whole or English (lesson 6):
--   the score  "Gear Score: 601", with its age "Gear Score: 601 |cff909090(3 d)|r" (GearScore.lua addLines); its right
--              side ("iLvl 43") stays as it is on purpose (tools/ofa_rules.py STAY)
--   the spec   "Affliction (40/11/0)" (GS.SpecText): a tree of its own talent data (OneForAll.TALENT_DATA, by its
--              source: lesson 52), the word its own text of that name has in our data
--   a dungeon  "Ragefire Chasm  |cffb0b0b013-18|r" on a map pin (MapLandmarks.lua): the name through the Zone route
--   a quest    "Learned from the quest <title>, not at the trainer." (UI/TrainerSpells.lua): the title through the
--              Quest route (Words.lua's Shapes would ask the Item route for it)
-- One part unknown: false, the whole line English.
--
-- OneForAll writes the first two in two ways. The first time by AddLine / AddDoubleLine, which U.TipLines sees
-- (Chat.lua). When the player's gear has come (INSPECT_READY) it writes the new texts over the same lines, by SetText on
-- the line's own font string: no hook of the tooltip sees that, and our line would be English again. So the line we made
-- ours is watched (T.Watch, called by Chat.lua): one post-hook a font string, that leaves at once unless the text has
-- one of the two shapes, OneForAll holds this line as its own (tooltip._ofaGSscore / _ofaGSspec) and its files wrote it.
-- It runs before OneForAll's own Show(), so the tooltip is sized for our words.
-- The font: ours by U.CyrFix, its own back when the tooltip is cleared (T.Install joins before Chat.lua's U.TipLines:
-- our text is emptied first, then each gives back the font it saved). No font took: the English stays.
-- Loaded after Bis.lua: its reader goes first in W.ROUTED, its shapes are added to W.Headed (the cheap tooltip gate).

local _, ns = ...
local U = UADD
local byte, find, match, sub = string.byte, string.find, string.match, string.sub
local W = ns.Words
local P, J = W.P, W.Pieces
local CYR = "[\208-\210]"
local FROM = "AddOns[/\\]OneForAll[/\\]"
local SCORE = "Gear Score"
local QUEST, TAIL = "Learned from the quest ", ", not at the trainer."
local MAX = 160
local DAY = "д"                                   -- as Joined.lua's UNITS

-- Which of the four this text is, or nil: a byte first, then one compare (every line of the game passes: lesson 12).
local function Shape(s)
    if type(s) ~= "string" or #s > MAX then return nil end
    local a, z = byte(s, 1), byte(s, #s)
    if a == 71 and sub(s, 1, #SCORE + 2) == SCORE .. ": " then return find(s, "^%d", #SCORE + 3) and "score" or nil end
    if z == 41 then return find(s, "^%u[%a ]* %(%d+/%d+/%d+%)$") and "spec" or nil end
    if z == 114 then return find(s, "^%u[^|]*  |cffb0b0b0%d[%d%-%+]*|r$") and "dungeon" or nil end
    if a == 76 and sub(s, 1, #QUEST) == QUEST and sub(s, -#TAIL) == TAIL then return "quest" end
    return nil
end

-- The tree names of its talent data, rebuilt only when that table is another one.
local dataT, trees
local function IsTree(name)
    local F = rawget(_G, "OneForAll")
    local data = type(F) == "table" and rawget(F, "TALENT_DATA")
    if type(data) ~= "table" then return false end
    if data ~= dataT then
        local set = {}
        for _, c in pairs(data) do
            local list = type(c) == "table" and rawget(c, "trees")
            if type(list) == "table" then
                for _, n in pairs(list) do if type(n) == "string" then set[n] = true end end
            end
        end
        dataT, trees = data, set
    end
    return trees[name] == true
end

local Read = {}

function Read.score(s)
    local head = P.Exact(SCORE)
    local n, rest = match(s, "^(%d+)(.*)$", #SCORE + 3)
    if not head or not n then return false end
    if rest == "" then return head .. ": " .. n end
    local days = match(rest, "^ |cff909090%((%d+) d%)|r$")
    return days and (head .. ": " .. n .. " |cff909090(" .. days .. " " .. DAY .. ")|r") or false
end

function Read.spec(s)
    local name, nums = match(s, "^(.-) (%(%d+/%d+/%d+%))$")
    if not name or not IsTree(name) then return nil end       -- another line with three numbers: not this one
    local uk = P.Exact(name)
    return uk and (uk .. " " .. nums) or false
end

function Read.dungeon(s)
    local name, level = match(s, "^(.-)(  |cffb0b0b0[%d%-%+]+|r)$")
    local uk = name and J.Place(name)
    return uk and (uk .. level) or false
end

function Read.quest(s)
    local name = sub(s, #QUEST + 1, -#TAIL - 1)
    if #name > 100 or find(name, "[|%[%(\n]") or find(name, "^%s") or find(name, "%s$") or name == "" then return false end
    P.asked = true                                -- a game name: a miss now may be an answer later
    local route = U.UALL and U.UALL.Quest
    if type(route) ~= "function" then return false end
    local ok, uk = pcall(route, nil, name)
    if not ok or type(uk) ~= "string" or uk == name or not find(uk, CYR) or find(uk, "|", 1, true) then return false end
    return J.Slot(s, #QUEST + 1, #s - #TAIL, "n", uk) or false
end

table.insert(W.ROUTED, 1, function(s)
    local kind = Shape(s)
    if kind then return Read[kind](s) end
    return nil
end)

local headed = W.Headed
function W.Headed(s) return (headed ~= nil and headed(s)) or Shape(s) ~= nil end

-- ── The same two lines written over ───────────────────────────────────────────────────────────
local T = {}
W.PlayerTip = T

local FIELD = { score = "_ofaGSscore", spec = "_ofaGSspec" }
local hooked, over, kept = {}, {}, {}             -- by font string: the game tooltip's own lines, never dropped

local function Rewritten(tip, fs, i, v)
    local s = U.Plain(v)
    local field = s and FIELD[Shape(s)]
    if not field or rawget(tip, field) ~= i or not ns.WordsWanted() or not U.CalledFrom(FROM) then return end
    local uk = W.Translate(s)
    if not uk or not (U.OwnCyr(fs) or U.CyrFix(fs, kept)) then return end
    uk = U.TipFix(fs, uk, "oneforall")
    over[fs] = uk
    fs:SetText(uk)
end

-- Chat.lua, for each line of its that gets our words: s is the newest line of the tooltip.
function T.Watch(s)
    if not FIELD[Shape(s)] then return end
    local tip = rawget(_G, "GameTooltip")
    local i = tip and tip:NumLines()
    local fs = i and rawget(_G, "GameTooltipTextLeft" .. i)
    if type(fs) ~= "table" or hooked[fs] then return end
    hooked[fs] = true
    hooksecurefunc(fs, "SetText", function(self, v) U.SafeCall(Rewritten, tip, self, i, v) end)
end

local function Give()
    for fs, uk in pairs(over) do
        if U.Plain(fs:GetText()) == uk then fs:SetText("") end
        U.CyrUnfix(fs, kept)
        over[fs] = nil
    end
end

local joined = false
function T.Install()
    local tip = rawget(_G, "GameTooltip")
    if joined or type(tip) ~= "table" or not tip.AddLine then return end
    joined = true
    U.TipFan(tip, nil, function() if next(over) ~= nil then U.FontsForced(Give) end end)
end
