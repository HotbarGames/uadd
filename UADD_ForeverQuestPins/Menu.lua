-- UADD_ForeverQuestPins: its pin filters in the World Map's tracking menu (since 1.2).
-- Forever Quest Pins adds them to the game's menu (Menu.ModifyMenu "MENU_WORLD_MAP_TRACKING"): a title (its name,
-- kept English) and a checkbox per filter, made each time the menu opens from a list of labels its Config.lua copies
-- from L when it loads, before our words come in (lesson 1). That list is local to its file, so it is reached where
-- it is drawn: ours is added right after its own callback (its TryRegisterWorldMapDropdown is safe to call again:
-- once done it does nothing), so ours always runs later on the same menu.
-- A game menu checkbox draws the text it was made with, in its own initializer (lesson 33): ours is added after it,
-- on the drawn line (button.fontString). That line is lent out by the menu: never SetFont on it (lesson 38). Our
-- font goes on first through U.CyrOnLocked, read back; only then the Ukrainian. No Cyrillic font: the row stays
-- English (lesson 45). The menu gives its rows their own font back when it closes.
-- Each open decides again: ours while wanted, English while held or off. Any error counts (Lc.Guard: 5 turn the
-- module off, also again after "on", lesson 19) and leaves the row English.
local _, ns = ...
local U = UADD
local Lc = ns.Locale
local M = {}
ns.Menu = M

local KEY = "foreverquestpins"
local TAG = "MENU_WORLD_MAP_TRACKING"
local TITLE = "Forever Quest Pins"
local AFTER = 20                                  -- its 15 checkboxes; elements of others may come after
local done = false

local function GetText(d)
    if MenuUtil and type(MenuUtil.GetElementText) == "function" then
        local ok, t = pcall(MenuUtil.GetElementText, d)
        if ok then return t end
    end
    return type(d) == "table" and rawget(d, "text") or nil
end

local function Put(fs, t)
    if type(fs.SetTextToFit) == "function" then fs:SetTextToFit(t) else fs:SetText(t) end
end

local function Cyr(t) return type(t) == "string" and t:find("[\208\209][\128-\191]") ~= nil end

-- One drawn row: our font first, read back, then our word; an English word needs no font of ours.
local function Draw(button, en, uk)
    local fs = type(button) == "table" and button.fontString or nil
    if type(fs) ~= "table" then return end
    if not uk then return Put(fs, en) end
    local ok, took = pcall(U.CyrOnLocked, fs)
    if not (ok and took and U.IsCyrFont((fs:GetFont()))) then return end   -- no Cyrillic font: English
    Put(fs, uk)
end

-- Our initializer: after the checkbox's own, before the menu measures its width. An error counts and the row
-- shows its English (never our word in a font without our letters).
local function Drawer(en, uk)
    return function(button)
        local ok, err = pcall(Draw, button, en, uk)
        if ok then return end
        pcall(U.ReportError, tostring(err))
        pcall(U.Fault, KEY, tostring(err))
        pcall(function()
            local fs = button.fontString
            if Cyr(fs:GetText()) and not U.IsCyrFont((fs:GetFont())) then Put(fs, en) end
        end)
    end
end

-- Its checkboxes, after its title: ours while wanted; a label that holds our word goes English otherwise.
function M.Retext(_, root)
    if type(root) ~= "table" or type(root.EnumerateElementDescriptions) ~= "function" then return end
    local want = ns.WordsWanted()
    local after, left = false, 0
    for _, d in root:EnumerateElementDescriptions() do
        local t = GetText(d)
        if t == TITLE then
            after, left = true, AFTER
        elseif after and left > 0 and type(t) == "string" and t ~= "" then
            left = left - 1
            local en, uk
            if want then en, uk = Lc.En(t) or t, Lc.Uk(t) else en = Lc.En(t) end
            if en and (uk or en ~= t) and type(d) == "table" and type(d.AddInitializer) == "function" then
                d:AddInitializer(Drawer(en, uk))
            end
        end
    end
end

-- Looked up at each open (M.Retext), so a module turned off for errors and on again works again (lesson 19).
local Callback = Lc.Guard(function(owner, root) return M.Retext(owner, root) end)

function M.Install()
    if done or not ns.On() then return end
    if not (Menu and type(Menu.ModifyMenu) == "function") then return end
    local fqp = Lc.Target()
    if not fqp or type(fqp.TryRegisterWorldMapDropdown) ~= "function" then return end
    local ok, yes = pcall(fqp.TryRegisterWorldMapDropdown)
    if not ok or not yes then return end
    done = true
    Menu.ModifyMenu(TAG, Callback)
end
