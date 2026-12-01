-- UADD - Leatrix Sounds: its one button in the game's own right-click menus (the unit frames' menus, the mount journal's
-- and the pet journal's). Leatrix Sounds adds it each time such a menu opens (Menu.ModifyMenu at its login, lines
-- 4803, 4907, 5161, 5304), only when its option is on and the game allows it.
--   * Ours is added to the same menus after its own: registered on the frame after our login (its own were registered
--     at its login, before), so ours always runs later on the same menu and sees its button.
--   * Ours only reads the menu (each element's text, U.Plain first: a menu text may be secret) and acts only on an
--     element whose text hashes to one of its three button texts (a target's, a mount's, a pet's sounds). It never
--     adds, removes or changes an element: it adds an initializer to that one button (lesson 33), so nothing changes
--     in a menu it left alone (its own care for restricted menus holds).
--   * A game menu row draws the text it was made with, in its own initializer; ours runs after it, on the drawn line
--     (button.fontString). That line is lent out by the menu: never SetFont on it (lesson 38). Our font goes on first
--     through U.CyrOnLocked, read back; only then the Ukrainian. No Cyrillic font: the row stays English (lesson 45).
--     The menu gives its rows their own font back when it closes.
--   * Each open decides again: ours while wanted, its own English while held or off (no initializer then). Any error
--     counts (ns.Guard: 5 turn the module off, also again after "on", lesson 19) and leaves the row English.
local _, ns = ...
local U = UADD
local M = {}
ns.Menu = M

local KEY = "ls"
-- Its menus (the game's tags it modifies).
local TAGS = { "MENU_UNIT_TARGET", "MENU_UNIT_PET", "MENU_UNIT_OTHERPET", "MENU_UNIT_BATTLEPET",
    "MENU_UNIT_OTHERBATTLEPET", "MENU_UNIT_SELF", "MENU_UNIT_PLAYER", "MENU_UNIT_ENEMY_PLAYER", "MENU_UNIT_PARTY",
    "MENU_UNIT_RAID_PLAYER", "MENU_MOUNT_COLLECTION_MOUNT", "MENU_PET_COLLECTION_PET" }
-- Hashes of its three button texts (U.Hash): a target's, a mount's and a pet's sounds.
local BUTTONS = { ["Code.0eff3389"] = true, ["Code.9ec1cdf5"] = true, ["Code.ed816c4b"] = true }
local MAXELEMENTS = 80
local done, pending = false, false
local count = 0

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

-- One drawn row: our font first, read back, then our word, read back (lesson 26).
local function Draw(button, en, uk)
    local fs = type(button) == "table" and button.fontString or nil
    if type(fs) ~= "table" then return end
    local ok, took = pcall(U.CyrOnLocked, fs)
    if not (ok and took and U.IsCyrFont((fs:GetFont()))) then return end   -- no Cyrillic font: English
    Put(fs, uk)
    if U.Plain(fs:GetText()) ~= uk then Put(fs, en) return end
    count = count + 1
end

-- Our initializer: after the button's own, before the menu measures its width. An error counts and the row shows its
-- English (never our word in a font without our letters).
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

-- Its button in this menu: ours while wanted. Read only; one initializer added to its own button, nothing else.
function M.Retext(_, root)
    if not ns.WordsWanted() then return end
    if type(root) ~= "table" or type(root.EnumerateElementDescriptions) ~= "function" then return end
    local n = 0
    for _, d in root:EnumerateElementDescriptions() do
        n = n + 1
        if n > MAXELEMENTS then return end
        local t = U.Plain(GetText(d))
        if t and t ~= "" and #t < 60 and BUTTONS[ns.Words.Key(t)] then
            local uk = ns.Words.Translate(t)
            if uk and type(d) == "table" and type(d.AddInitializer) == "function" then
                d:AddInitializer(Drawer(t, uk))
            end
        end
    end
end

-- Looked up at each open (M.Retext), so a module turned off for errors and on again works again (lesson 19).
-- Made at Register, not as this file loads: ns.Guard is in Module.lua, which loads after this file.
local Callback

local function Register()
    pending = false
    if done or not ns.On() then return end
    if not (Menu and type(Menu.ModifyMenu) == "function") then return end
    if type(ns.Guard) ~= "function" then return end
    Callback = Callback or ns.Guard(function(owner, root) return M.Retext(owner, root) end)
    done = true
    for _, tag in ipairs(TAGS) do pcall(Menu.ModifyMenu, tag, Callback) end
end

-- Once, while on, on the frame after (its own are registered at its login). The game keeps a menu callback for the
-- session: off and the hold key are read at each open, so nothing is undone (lesson 37: installed only while on).
function M.Install()
    if done or pending or not ns.On() then return end
    pending = true
    if C_Timer and C_Timer.After then C_Timer.After(0, function() U.SafeCall(Register) end) else Register() end
end
function M.Count() return count end
