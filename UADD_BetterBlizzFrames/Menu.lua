-- UADD - BetterBlizzFrames: the rows of its dropdown menus. The window walk never sees them, and the game lends the
-- rows out locked (lesson 38: never SetFont on one), so ours goes in through the core only (decision 11). Its menus
-- have no tag: a menu is its own when its owner is a frame the walk knows, or stands under one (up to 12 parents).
--   * Every menu is built by Menu.PopulateDescription: a post-hook there (lesson 72) adds our initializer to each row
--     whose text is a whole text of ours (submenus too). The row's own initializer has set its English by then, and
--     the menu measures itself after them all, so longer words fit. U.MenuRow: our font object, read back, else the
--     row keeps its English.
--   * Font, texture, sound and profile names are no text of ours, so they stay (decision 5). They are not noted as
--     missed: a list of fonts is not a list of texts.
--   * A heading the addon draws in a frame of its own, and its slider row: no text on the row's description, so our
--     initializer reads what the addon's one has just drawn (Own).
--   * Held key and off: a shown row flips by text only, so it is safe in combat.
-- Any error leaves the English as it was.

local _, ns = ...
local U = UADD
local sub = string.sub

local Mn = {}
ns.Menu = Mn

local KEY = "bbf"
local MAXROWS, MAXDEPTH, MAXUP = 200, 3, 12

local hooked, drawn = false, 0
local shown = setmetatable({}, { __mode = "k" })      -- a row's FontString -> { en, uk }, for the open menu only

-- The two sides, headings of its racial menu: it draws the game's own words there. Ours on its rows only, the game's
-- values are read and never written.
local GAME = { FACTION_ALLIANCE = "game.alliance", FACTION_HORDE = "game.horde" }
local function Word(en)
    for k, id in pairs(GAME) do
        if rawget(_G, k) == en then return U.Glossary.Text(id) end
    end
    return ns.Words.Translate(en)
end

-- A list of sounds or textures: the names the players' media library has for that kind, when most rows are such names.
-- One may read as a text of ours (its "no sound" does), and is a name all the same.
local media                                            -- the open menu's names; nil: no such list
local KINDS = { "sound", "statusbar", "font" }
local GetText
local function Media(root)
    local lib = type(LibStub) == "table" and LibStub("LibSharedMedia-3.0", true)
    if type(lib) ~= "table" or type(root.EnumerateElementDescriptions) ~= "function" then return nil end
    local all, n = 0, { 0, 0, 0 }
    for _, d in root:EnumerateElementDescriptions() do
        local t = U.Plain(GetText(d))
        if t then
            all = all + 1
            for i = 1, #KINDS do if lib:IsValid(KINDS[i], t) then n[i] = n[i] + 1 end end
        end
        if all >= MAXROWS then break end
    end
    for i = 1, #KINDS do if n[i] * 2 > all then return lib:HashTable(KINDS[i]) end end
end
-- The closed list of sounds shows the picked name (Screen.lua asks).
function Mn.Sound(fs)
    local b = rawget(_G, "BBF")
    local list = type(b) == "table" and rawget(b, "kickPopupSoundNameDropdown")
    return list and fs:GetParent() == list or false
end

function GetText(d)
    if MenuUtil and type(MenuUtil.GetElementText) == "function" then
        local ok, t = pcall(MenuUtil.GetElementText, d)
        if ok then return t end
    end
    return type(d) == "table" and rawget(d, "text") or nil
end

local function Call(x, m)
    if type(x) ~= "table" or type(x[m]) ~= "function" then return nil end
    local ok, v = pcall(x[m], x)
    return ok and v or nil
end

local function Ours(owner)
    local walk, x = ns.Screen.W, owner
    for _ = 1, MAXUP do
        if type(x) ~= "table" then return false end
        if walk.Known(x) then return true end
        local name = U.Plain(Call(x, "GetName"))
        if name and (sub(name, 1, 3) == "BBF" or name == "BetterBlizzFrames") then return true end
        x = Call(x, "GetParent")
    end
    return false
end

-- A tooltip's owner of the addon's (Chat.lua): one of its frames, or one of the game's it uses: a row its menu drew
-- (marked as it is drawn; the row goes back to a pool, and a later user of it only costs a look), its box in a list.
local lent = setmetatable({}, { __mode = "k" })
function Mn.Take(f) if type(f) == "table" then lent[f] = true end end
function Mn.Mine(owner) return lent[owner] or Ours(owner) end

local function CyrFont(fs) return U.IsCyrFont((fs:GetFont())) end

-- One drawn row: U.MenuRow (our font, read back, then our word); kept for the hold key and off.
local function Draw(button, en, uk)
    local fs = U.MenuRow(button, en, uk)
    if not fs then return end
    shown[fs] = { en, U.Plain(fs:GetText()) or uk }                 -- as drawn (CharFix may swap a mark)
    drawn = drawn + 1
end

-- A row whose text is not on its description: a heading the addon draws itself (its initializer sets
-- button.fontString), and its slider row (a template frame with TopText, "label: 0.20", written again at each move).
-- Our initializer runs after the addon's, so its English shows by then. The slider frame goes back to a pool: our
-- callback and our font come off when the menu lets it go.
local MINE, was = {}, setmetatable({}, { __mode = "k" })
local function Event()
    local m = rawget(_G, "MinimalSliderWithSteppersMixin")
    return type(m) == "table" and type(m.Event) == "table" and m.Event.OnValueChanged or nil
end
local function Own(button)
    local top = button.TopText
    local fs = type(top) == "table" and top or button.fontString
    if type(fs) ~= "table" then return end
    local en = U.Plain(fs:GetText())
    local uk = en and en ~= "" and Word(en)
    if not uk then return end
    if fs == top and not was[fs] and not CyrFont(fs) then was[fs] = U.SaveFont(fs) end
    U.MenuDrawer(KEY, Draw, en, uk, ns.WordsWanted)({ fontString = fs })
end
local Drawn, Gone                                    -- guarded once in Install (ns.Guard is made in Module.lua, later)
local function DrawnRow(button)
    if not ns.WordsWanted() or type(button) ~= "table" then return end
    Own(button)
    local e = button.TopText and Event()
    if e and type(button.RegisterCallback) == "function" then
        button:RegisterCallback(e, ns.Guard(function() if ns.WordsWanted() then Own(button) end end), MINE)
    end
end
local function GoneRow(button)
    local fs, e = button.TopText, Event()
    if type(fs) ~= "table" then return end
    if e and type(button.UnregisterCallback) == "function" then button:UnregisterCallback(e, MINE) end
    shown[fs] = nil
    if was[fs] then U.FontBack(fs, was[fs]) was[fs] = nil end
end

local function Rows(root, depth, n)
    if depth > MAXDEPTH or type(root) ~= "table" or type(root.EnumerateElementDescriptions) ~= "function" then
        return n
    end
    local ok, it, st, at = pcall(root.EnumerateElementDescriptions, root)
    if not ok or type(it) ~= "function" then return n end          -- a row with no submenu
    for _, d in it, st, at do
        n = n + 1
        if n > MAXROWS then return n end
        if type(d) == "table" and type(d.AddInitializer) == "function" then d:AddInitializer(Mn.Take) end
        local t = U.Plain(GetText(d))
        local uk = t and t ~= "" and not (media and media[t]) and Word(t)
        if uk and type(d) == "table" and type(d.AddInitializer) == "function" then
            d:AddInitializer(U.MenuDrawer(KEY, Draw, t, uk, ns.WordsWanted))
        elseif not t and type(d) == "table" and type(d.AddInitializer) == "function" then
            d:AddInitializer(Drawn)
            if type(d.AddResetter) == "function" then d:AddResetter(Gone) end
        end
        if depth < MAXDEPTH then
            local okSub, m = pcall(Rows, d, depth + 1, n)                  -- its submenu, if any
            if okSub and type(m) == "number" then n = m end
        end
    end
    return n
end

-- The post-hook: cheap first (lesson 12): wanted, then the owner is one of its frames.
local function OnMenu(_, owner, root)
    if not ns.WordsWanted() or type(root) ~= "table" or not Ours(owner) then return end
    for fs in pairs(shown) do shown[fs] = nil end          -- a new menu: the old one's rows went back to the pool
    media = nil
    U.SafeCall(function() media = Media(root) end)
    Rows(root, 1, 0)
end

-- Only while ns.On() (Module.lua's Begin); once. The hook stays (hooksecurefunc); off, it does nothing.
function Mn.Install()
    if hooked or not ns.On() or type(Menu) ~= "table" or type(Menu.PopulateDescription) ~= "function"
        or type(hooksecurefunc) ~= "function" then
        return
    end
    hooked = true
    Drawn, Gone = ns.Guard(DrawnRow), ns.Guard(GoneRow)
    hooksecurefunc(Menu, "PopulateDescription", ns.Guard(OnMenu))
end

-- The hold key and off: a shown row of ours shows its English; ours again only while wanted and our font is on.
function Mn.Sync()
    local want = ns.WordsWanted()
    for fs, r in pairs(shown) do
        local ok = pcall(function()
            local t = U.Plain(fs:GetText())
            if want and t == r[1] and CyrFont(fs) then U.MenuPut(fs, r[2])
            elseif not want and t == r[2] then U.MenuPut(fs, r[1]) end
        end)
        if not ok then shown[fs] = nil end
    end
end

function Mn.Remove()
    Mn.Sync()
    for fs in pairs(shown) do shown[fs] = nil end
end

function Mn.Count() return drawn end
