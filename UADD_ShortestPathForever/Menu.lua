-- UADD - Shortest Path Forever: its rows in the game's menus: the world map's filter menu (Map Filter), the minimap's
-- tracking menu, the quest tracker's and quest log's menus. It adds them with Menu.ModifyMenu (UI/MenuModifier.lua),
-- so the window walk never sees them, and the menu lends its rows out locked (docs/LESSONS3.md lesson 38: never
-- SetFont on one).
--   * Our own modifier on the four tags, after SPF's, and a post-hook on Menu.PopulateDescription (the tag read from
--     the root; the cheap test first, lesson 12) add our initializer, once, to each row whose whole text is ours (its
--     submenus too, a few levels). The row's own initializer has set its English by then, and the menu measures its width after them
--     all, so a longer word fits. Ours only in our font: U.CyrOnLocked, read back; else the row keeps its English.
--   * Held key: a shown row of ours shows its English and ours again on release, only while our font is still on.
--     Off: its English back. Text only, so safe in combat.
-- Any error leaves the English as it was.

local _, ns = ...
local U = UADD

local Mn = {}
ns.Menu = Mn

local KEY = "spf"
local TAGS = {
    MENU_WORLD_MAP_TRACKING = true, MENU_MINIMAP_TRACKING = true,
    MENU_QUEST_OBJECTIVE_TRACKER = true, MENU_QUEST_MAP_LOG_TITLE = true,
}
local MAXROWS, MAXDEPTH = 200, 3

local hooked, drawn = false, 0
local shown = setmetatable({}, { __mode = "k" })      -- a row's FontString -> { en, uk }, for the open menu only
local done = setmetatable({}, { __mode = "k" })       -- a row's description that has our initializer: one only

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
local function CyrFont(fs) return U.IsCyrFont((fs:GetFont())) end

-- One drawn row: our font first, read back, then our word.
local function Draw(button, en, uk)
    local fs = type(button) == "table" and button.fontString or nil
    if type(fs) ~= "table" or U.Plain(fs:GetText()) ~= en then return end   -- not the row we read: leave it
    local ok, took = pcall(U.CyrOnLocked, fs)
    if not (ok and took and CyrFont(fs)) then return end      -- no Cyrillic font: the row's English
    Put(fs, uk)
    if U.Plain(fs:GetText()) ~= uk then return Put(fs, en) end  -- not ours as read back: whole English
    shown[fs] = { en, uk }
    drawn = drawn + 1
end

-- Our initializer: after the row's own, before the menu measures its width. An error counts and the row shows its
-- English (never our word in a font without our letters).
local function Drawer(en, uk)
    return function(button)
        if not ns.WordsWanted() then return end
        local ok, err = pcall(Draw, button, en, uk)
        if ok then return end
        pcall(U.ReportError, tostring(err))
        if U.Fault then pcall(U.Fault, KEY, tostring(err)) end
        pcall(function()
            local fs = button.fontString
            if Cyr(U.Plain(fs:GetText())) and not CyrFont(fs) then Put(fs, en) end
        end)
    end
end

local function Rows(desc, depth, seen)
    if depth > MAXDEPTH or type(desc) ~= "table" or type(desc.EnumerateElementDescriptions) ~= "function" then
        return
    end
    local ok, it, state, at = pcall(desc.EnumerateElementDescriptions, desc)
    if not ok or type(it) ~= "function" then return end    -- a row with no rows under it
    for _, d in it, state, at do
        seen.n = seen.n + 1
        if seen.n > MAXROWS then return end
        local t = U.Plain(GetText(d))
        if t and t ~= "" and not Cyr(t) and type(d) == "table" and not done[d]
            and type(d.AddInitializer) == "function" and ns.Words.Maybe(t) then
            local uk = ns.Words.Translate(t)
            if uk then done[d] = true; d:AddInitializer(Drawer(t, uk)) end
        end
        Rows(d, depth + 1, seen)
    end
end

-- Under the gamepad interface SPF takes its modifiers out (UI/MenuModifier.lua, #645: an addon's work in a menu
-- open there gets the open's protected calls refused). Its rows are gone then, and so is all of our work.
-- The same names as its ns.GamepadUI (Core/Core.lua, 1.51.5); each one may be missing on a client: then no gamepad.
local function Gamepad()
    local enum, api = rawget(_G, "Enum"), rawget(_G, "C_InputInterfaceStyle")
    local styles = type(enum) == "table" and enum.InputDeviceInterfaceType or nil
    if type(styles) ~= "table" or type(api) ~= "table" or type(api.GetCurrentStyle) ~= "function" then return false end
    local ok, style = pcall(api.GetCurrentStyle)
    return ok and style ~= nil and style == styles.Gamepad
end

local function Build(root)
    if not ns.WordsWanted() or type(root) ~= "table" or Gamepad() then return end
    for fs in pairs(shown) do shown[fs] = nil end          -- a new menu: the old one's rows went back to the pool
    Rows(root, 1, { n = 0 })
end

-- The game's Menu.PopulateDescription(generator, owner, root, ...) runs the generator, which tags the root, and then
-- every modifier of that tag: a post-hook sees all rows, also when SPF put its modifiers in again after ours (the
-- gamepad switch). The tag is read from the root; the first argument is the generator, never the tag.
local function OnMenu(_, _, root)
    if type(root) ~= "table" or type(root.GetTag) ~= "function" then return end
    local ok, tag = pcall(root.GetTag, root)
    if ok and type(tag) == "string" and TAGS[tag] then Build(root) end
end

-- Our own modifier on each of the four menus, put in after SPF's (it loads first), as Forever Quest Pins' module
-- does (lesson 38 again): it runs right after SPF has added its rows. Out under the gamepad interface, as SPF's.
local handles, registering, guarded = {}, false, nil
local function Modifier(_, root)
    if registering then return end                         -- ModifyMenu may run it once at once on a built menu
    Build(root)
end

local function SyncModifiers()
    if type(Menu) ~= "table" or type(Menu.ModifyMenu) ~= "function" then return end
    local pad = Gamepad()
    for tag in pairs(TAGS) do
        local h = handles[tag]
        if pad and h then
            handles[tag] = nil
            if type(h) == "table" and type(h.Unregister) == "function" then pcall(h.Unregister, h) end
        elseif not pad and not h then
            registering = true
            guarded = guarded or ns.Guard(Modifier)
            local ok, got = pcall(Menu.ModifyMenu, tag, guarded)
            registering = false
            if ok then handles[tag] = got or true end
        end
    end
end

-- Only while ns.On() (Module.lua's Begin); once. The hooks stay; off, they do nothing.
function Mn.Install()
    if hooked or not ns.On() or type(Menu) ~= "table" or type(Menu.PopulateDescription) ~= "function"
        or type(hooksecurefunc) ~= "function" then
        return
    end
    hooked = true
    hooksecurefunc(Menu, "PopulateDescription", ns.Guard(OnMenu))
    SyncModifiers()
    if type(CreateFrame) == "function" then
        local ev = CreateFrame("Frame")
        pcall(ev.RegisterEvent, ev, "INPUT_DEVICE_INTERFACE_TRANSITION")
        ev:SetScript("OnEvent", function() U.SafeCall(SyncModifiers) end)
    end
end

-- The hold key and off: a shown row of ours shows its English; ours again only while wanted and our font is on.
function Mn.Sync()
    local want = ns.WordsWanted()
    for fs, r in pairs(shown) do
        local ok = pcall(function()
            local t = U.Plain(fs:GetText())
            if want and t == r[1] and CyrFont(fs) then Put(fs, r[2])
            elseif not want and t == r[2] then Put(fs, r[1]) end
        end)
        if not ok then shown[fs] = nil end
    end
end

function Mn.Remove()
    Mn.Sync()
    for fs in pairs(shown) do shown[fs] = nil end
end

function Mn.Count() return drawn end
Mn.OnMenu = OnMenu      -- for the checks
