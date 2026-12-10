-- UADD.NameNet, lent roots (NameNet.lua holds the net, its walk and its public calls; this file loads right after it).
--   * Lent frames (study 2026-12-10, piece 4): a shown StaticPopup whose `which` a module gave U.Popups.Register
--     (its names or name start), a shown DropDownList whose dropdown sits in a module's window, and the open game
--     menu (MenuUtil) whose owner does: each pass reads them as that module's roots, and a tooltip owned by one of
--     their rows counts as the module's too. The popups' names are noted by a wrap of U.Popups.Register at load (as
--     U.Walk's); the menu's owner by a post-hook on the menu manager's open calls, put in on the first "on". Each
--     list is capped (MAX_LENT) and each look runs under its own pcall (lesson 73).

local U = UADD
local N = U.NameNet
local I = N.lentIn
local lent, odd, stats, Skip, Text, Visible, OwnerKey = I.lent, I.odd, I.stats, I.Skip, I.Text, I.Visible, I.OwnerKey
local sub = string.sub

local popWhich = {}                                 -- key -> { names = { WHICH = true }, prefix = "UPPER" }
local menuOwner = nil                               -- the owner the open game menu was opened for
local menuHooked = false

local pops = U.Popups
if type(pops) == "table" and type(pops.Register) == "function" then
    local register = pops.Register
    pops.Register = function(key, spec, ...)
        if type(key) == "string" and type(spec) == "table" then
            popWhich[key] = { names = type(spec.names) == "table" and spec.names or {},
                prefix = type(spec.prefix) == "string" and spec.prefix:upper() or nil }
        end
        return register(key, spec, ...)
    end
end

-- The module key a StaticPopup's `which` belongs to, or nil.
local function PopKey(which)
    if type(which) ~= "string" then return nil end
    for key, s in pairs(popWhich) do
        if s.names[which] or (s.prefix and sub(which, 1, #s.prefix):upper() == s.prefix) then return key end
    end
end

local function Manager()
    local M = rawget(_G, "Menu")
    local m = type(M) == "table" and type(M.GetManager) == "function" and M.GetManager()
    return type(m) == "table" and m or nil
end

-- The game menu's open calls carry its owner: noted (a post-hook, put in once, on the first "on"; N.Sync).
function N.HookMenu()
    if menuHooked then return end
    local m = Manager()
    if not m or type(hooksecurefunc) ~= "function" then return end
    menuHooked = true
    for _, name in ipairs({ "OpenMenu", "OpenContextMenu" }) do
        if type(m[name]) == "function" then
            hooksecurefunc(m, name, function(_, owner) menuOwner = type(owner) == "table" and owner or nil end)
        end
    end
end

local function Off(key) return U.IsTurnedOff and U.IsTurnedOff(key) end

local function PopupOf(i)
    local d = rawget(_G, "StaticPopup" .. i)
    if type(d) ~= "table" or odd[d] or not Visible(d) then return end
    local key = PopKey(rawget(d, "which"))
    if key and not Off(key) then lent[d] = key end
end

local function ListOf2(i)
    local l = rawget(_G, "DropDownList" .. i)
    if type(l) ~= "table" or odd[l] or not Visible(l) then return end
    local o = rawget(l, "dropdown") or rawget(_G, "UIDROPDOWNMENU_OPEN_MENU")
    if type(o) == "string" then o = rawget(_G, o) end
    local key = OwnerKey(o)
    if key and not Off(key) then lent[l] = key end
end

local function MenuOf()
    local m = menuOwner and Manager()
    local menu = m and type(m.GetOpenMenu) == "function" and m:GetOpenMenu()
    if type(menu) ~= "table" or odd[menu] or not Visible(menu) then return end
    local key = OwnerKey(menuOwner)
    if key and not Off(key) then lent[menu] = key end
end

local function Cap(name, dflt)
    local n = tonumber(rawget(_G, name)) or dflt
    return n > N.MAX_LENT and N.MAX_LENT or n
end

-- Each pass (NameNet.lua Fill): the shown popups, lists and menu a module's window opened (each look in its own pcall).
function N.Lent()
    for f in pairs(lent) do lent[f] = nil end
    for i = 1, Cap("STATICPOPUP_NUMDIALOGS", 4) do
        local ok, err = pcall(PopupOf, i)
        if not ok then Skip(rawget(_G, "StaticPopup" .. i), err) end
    end
    for i = 1, Cap("UIDROPDOWNMENU_MAXLEVELS", 3) do
        local ok, err = pcall(ListOf2, i)
        if not ok then Skip(rawget(_G, "DropDownList" .. i), err) end
    end
    local ok, err = pcall(MenuOf)
    if not ok then stats.why = Text(err) menuOwner = nil end
end
