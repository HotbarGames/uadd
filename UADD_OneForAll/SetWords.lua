-- UADD - OneForAll: its 6.23.0 gear set texts (QoL/SetGuard.lua, UI/GearSwitch.lua, QoL/Tooltips.lua) and the names on
-- its Community page (lessons 6, 9, 13, 31, 56). The player's set names stay as typed everywhere.
--   * "|cffffd100Set:|r <sets>" in an item's tooltip; "<item link> is in your gear set: <sets>. ..." (its questions
--     before a sale or a disenchant, its warning in chat), "This item is in your gear set: <sets>" (its note over the
--     game's own question: Born.lua meets that frame), "Sold from your gear set: <links>. Buy it back?": the item by
--     the Item route (its link's id), each set one the player has; one part unknown: the whole text English.
--   * Its Auto switch window (OneForAllGearSwitch): a row's button shows the set's name, known by its place (a set
--     may be named "Dungeon"), its "Off" ours; its title "<ours> - <ours>"; its two questions and its chat line.
--   * S.Answer: SetGuard and GearSwitch know their own question by OneForAllConfirm.text:GetText() == the English they
--     set. Our text there made it "another question": asked again after Cancel, an outdated one never closed. So while
--     ours shows on such a question, that field is a stand-in whose GetText gives the English; its next SetText puts
--     the label itself back first. Every other call goes to the label.
-- Loaded after Sets.lua.

local _, ns = ...
local U = UADD
local find, sub = string.find, string.sub
local W = ns.Words
local P = W.P
local ROUTED = W.ROUTED
local S = {}
ns.SetWords = S

local function IsSet(x)                            -- a set may be made or renamed later: a miss is never kept
    P.asked = true
    return W.IsSet(x)
end

local function Fill(en, sort, ...)                 -- ours for a template with its slots filled, while they are that sort
    local k = "Code." .. U.Hash(en)
    local t = ns.OFA[k]
    if type(t) ~= "string" or ns.SORT[k] ~= sort then return nil end
    local ok, out = pcall(string.format, t, ...)
    return ok and out or nil
end

local function Sets(x)                             -- "a, b": each one a set of the player's
    if IsSet(x) then return true end
    if x == "" or #x > 300 then return false end
    for name in string.gmatch(x .. ", ", "(.-), ") do
        if not IsSet(name) then return false end
    end
    return true
end

-- One item link, or several joined with ", ", their names in Ukrainian; nil: one no source has (yet).
local function Links(x)
    local out, pos = {}, 1
    while true do
        local _, b = find(x, "%]|h|r", pos)
        if not b then _, b = find(x, "%]|h", pos) end
        if not b or #out >= 20 then return nil end
        local uk = P.N(sub(x, pos, b))
        if not uk then return nil end              -- its "not now" is counted by the core (CodeText.lua P.waits)
        out[#out + 1] = uk
        if b == #x then return table.concat(out, ", ") end
        if sub(x, b + 1, b + 2) ~= ", " then return nil end
        pos = b + 3
    end
end

local MID = " is in your gear set: "
local ENDS = { ". Do you really want to sell it?", ". Do you really want to disenchant it?",
    ". Press Escape to stop disenchanting!" }
local NOTE = "This item" .. MID
local SOLD, BUY = "Sold from your gear set: ", ". Buy it back?"
local function Guard(s)
    if #s > 1500 then return nil end
    if sub(s, 1, #NOTE) == NOTE then
        local x = sub(s, #NOTE + 1)
        return Sets(x) and Fill(NOTE .. "%s", "f", x) or false
    end
    if sub(s, 1, #SOLD) == SOLD and sub(s, -#BUY) == BUY then
        local uk = Links(sub(s, #SOLD + 1, -#BUY - 1))
        return uk and Fill(SOLD .. "%s" .. BUY, "n", uk) or false
    end
    if sub(s, 1, 1) ~= "|" then return nil end
    local a, b = find(s, MID, 1, true)
    if not a then return nil end
    for i = 1, #ENDS do
        local e = ENDS[i]
        if #s > b + #e and sub(s, -#e) == e then
            local names = sub(s, b + 1, -#e - 1)
            local uk = Sets(names) and Links(sub(s, 1, a - 1))
            return uk and Fill("%s" .. MID .. "%s" .. e, "nf", uk, names) or false
        end
    end
    return nil
end

local SET, NAMES = "Set:", "|cffffd100Set:|r "
local function Tip(s)
    if sub(s, 1, #NAMES) ~= NAMES then return nil end
    local names = sub(s, #NAMES + 1)
    local head = Sets(names) and P.Exact(SET)
    return head and ("|cffffd100" .. head .. "|r " .. names) or false
end

local PUT, BACK, BACK2 = ': put on your gear set "', 'Put your gear set "', '" back on?'
local DONE, DONE2 = 'Gear set "', '" put on.'
local TITLE = { "Gear Sets", "Auto switch" }
local function Switch(s)
    if #s > 200 then return nil end
    if s == TITLE[1] .. " - " .. TITLE[2] then
        local a, b = P.Exact(TITLE[1]), P.Exact(TITLE[2])
        return a and b and (a .. " - " .. b) or false
    end
    if sub(s, 1, #BACK) == BACK and sub(s, -#BACK2) == BACK2 then
        local x = sub(s, #BACK + 1, -#BACK2 - 1)
        return IsSet(x) and Fill(BACK .. "%s" .. BACK2, "f", x) or false
    end
    if sub(s, 1, #DONE) == DONE and sub(s, -#DONE2) == DONE2 then
        local x = sub(s, #DONE + 1, -#DONE2 - 1)
        return IsSet(x) and Fill(DONE .. "%s" .. DONE2, "f", x) or false
    end
    local a, b = find(s, PUT, 1, true)
    if a and sub(s, -2) == '"?' then
        local x, what = sub(s, b + 1, -3), P.Exact(sub(s, 1, a - 1))
        return what and IsSet(x) and Fill("%s" .. PUT .. '%s"?', "tf", what, x) or false
    end
    return nil
end

table.insert(ROUTED, 1, Guard)
table.insert(ROUTED, 1, Switch)
table.insert(ROUTED, 1, Tip)

local headed = W.Headed
function W.Headed(s)
    if sub(s, 1, #NAMES) == NAMES then return true end
    return headed ~= nil and headed(s) or false
end

-- Screen.lua's Lookup: false, the text as typed by its place; nil, not one of these.
local WINDOW, PAGE_FONT = "OneForAllGearSwitch", "IMFeENrm28P"
local people, peopleOf
local function Supporter(s)
    local F = rawget(_G, "OneForAll")
    local list = type(F) == "table" and rawget(F, "SUPPORTERS")
    if type(list) ~= "table" then return false end
    if peopleOf ~= list then
        people, peopleOf = {}, list
        for _, n in ipairs(list) do people[n] = true end
    end
    return people[s] == true
end
function S.Typed(fs, s)
    if Supporter(s) then                           -- a name on its Community page, by the page's own font
        local ok, path = pcall(fs.GetFont, fs)
        if ok and type(path) == "string" and find(path, PAGE_FONT, 1, true) then return false end
    end
    local win = rawget(_G, WINDOW)
    local rows = type(win) == "table" and rawget(win, "rows")
    if type(rows) ~= "table" or not IsSet(s) then return nil end
    local b = U.ParentOf(fs)
    for i = 1, #rows do
        if b ~= nil and rawget(rows[i], "set") == b then return false end
    end
    return nil
end

local setText = W.SetText
function W.SetText(fs, s)                          -- Screen.lua's Lookup asks it first
    local t = S.Typed(fs, s)
    if t ~= nil then return t end
    return setText(fs, s)
end

-- The question's label as its two owners read it (the head of this file).
local CONFIRM = "OneForAllConfirm"
local function Asked(s)
    return sub(s, 1, #SOLD) == SOLD or sub(s, 1, #BACK) == BACK or find(s, PUT, 1, true) ~= nil
end
local stand, label = nil, nil
local function Stand(fs)
    if stand and label == fs then return stand end
    label = fs
    stand = setmetatable({ [0] = rawget(fs, 0) }, { __index = function(_, k)
        local v = fs[k]
        if type(v) ~= "function" then return v end
        return function(_, ...) return v(fs, ...) end
    end })
    stand.GetText = function()
        local t = fs:GetText()
        local r = ns.Screen.W.Ours(fs)
        return r and t == r.uk and r.en or t
    end
    stand.SetText = function(_, ...)
        local f = rawget(_G, CONFIRM)
        if type(f) == "table" and rawget(f, "text") == stand then f.text = fs end
        return fs:SetText(...)
    end
    return stand
end
function S.Answer(fs, s)                           -- ours goes on fs for its English s; true: such a question
    if not Asked(s) then return false end
    local f = rawget(_G, CONFIRM)
    if type(f) == "table" and rawget(f, "text") == fs then f.text = Stand(fs) end
    return true
end
