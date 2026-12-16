-- UADD - WoW Fitness: «Українська» in WoW Fitness's own language list (its Settings tab, Language; lesson 101).
--
-- Its list is a game dropdown (WowStyle1DropdownTemplate): each open, and each update of its shown text, builds the
-- menu again through Menu.PopulateDescription, one radio per row of its LANGUAGE_OPTIONS (the dropdown keeps that
-- table as its `options`). A post-hook there (lesson 72), always on (the row must be there to be picked), knows that
-- list by its owner's options and the radios' data, and adds one more radio: ours. The game draws a menu row only
-- through font objects (lesson 38): our name in our Cyrillic font (U.MenuRow, read back), else "Ukrainian" in its
-- own font, never boxes. The dropdown's shown text is the picked radio's own text: "Ukrainian" in its font.
-- Its rows have no flags, so ours has none either.
--   * Ours picked: our module on. Its saved language not English: its own English radio's responder is called (its
--     own code saves "enUS" and offers its reload; out of combat only, lesson 36). Our words come after that reload.
--   * Another radio picked: its responder is wrapped, so the module steps aside first (ns.End); its own code then
--     saves that language and offers the reload. Its radios read as not picked while ours is (their isSelected).
--   * The choice is ours to keep: UADD_DB.modules.wfit.choice: nil (never picked: on, a first install), "uk" or
--     "other". Its saved data is only read here (lesson 14). A change of its language needs a reload, so Module.lua
--     reads it at login: drawn in another language then, that is the player's pick ("other").
-- A list that is not the shape we know (its radios, an English one, no Ukrainian of its own) is left as it was.

local _, ns = ...
local U = UADD

local Lg = {}
ns.Lang = Lg

Lg.NAME = "Українська"
Lg.EN_NAME = "Ukrainian"          -- the row's name when no Cyrillic font takes, and the dropdown's shown text
Lg.VALUE = "uadd"                 -- our radio's data
local KEY = "wfit"

local installed, pressing = false, false
local enPick                      -- its English radio's own responder, from the last build of its list

local function WF()
    local A = rawget(_G, "WoWFitness")
    return type(A) == "table" and A or nil
end
local function Options() local A = WF() return A and rawget(A, "LANGUAGE_OPTIONS") end

-- Its saved language as its code reads it ("auto" when none).
local function Saved()
    local A = WF()
    local s = A and rawget(A, "settings")
    local lang = type(s) == "table" and rawget(s, "language") or nil
    return lang or "auto"
end

-- Ours is the player's choice (the tick on our row); the module draws only while WoW Fitness draws English too.
function Lg.Wanted()
    local db = ns.db
    return db ~= nil and db.enabled == true and db.choice ~= "other"
end

-- ── Picks ─────────────────────────────────────────────────────────────────────────────────────

-- WoW Fitness on its English through its own English radio: out of combat only (its reload box). On an English client
-- "auto" is English too: nothing to save then.
local function Press()
    if U.AfterCombat(function() U.SafeCall(Press) end) then return end
    local db = ns.db
    if not db or db.choice ~= "uk" or type(enPick) ~= "function" then return end
    local lang = Saved()
    if lang == "enUS" or lang == "auto" then return end
    pressing = true
    pcall(enPick, "enUS")
    pressing = false
end

local function Pick()
    local db = ns.db
    if not db then return end
    db.enabled = true
    db.choice = "uk"
    Press()
    if ns.Begin then ns.Begin() end                 -- nothing until WoW Fitness draws English (Module.lua On)
end

local function Other()
    if pressing or not ns.db or ns.db.choice == "other" then return end
    ns.db.choice = "other"                          -- before its own responder: our words gone, its language whole
    if ns.End then ns.End() end
end

-- ── Its list ──────────────────────────────────────────────────────────────────────────────────

-- Its radios for these options, the shape we know: (the radios, its English one), or nil.
local function Radios(root, options)
    if type(root.EnumerateElementDescriptions) ~= "function" or #options < 2 then return end
    local ok, it, st, at = pcall(root.EnumerateElementDescriptions, root)
    if not ok or type(it) ~= "function" then return end
    local list, en = {}, nil
    for _, d in it, st, at do
        if type(d) ~= "table" or type(d.GetData) ~= "function" or #list >= #options then return end
        local v = d:GetData()
        if type(v) ~= "string" or v == Lg.VALUE or v:find("^uk") then return end   -- ours already, or its own Ukrainian
        list[#list + 1] = d
        if v == "enUS" then en = d end
    end
    if #list ~= #options or not en then return end
    for i, o in ipairs(options) do
        if type(o) ~= "table" or rawget(o, "value") ~= list[i]:GetData() then return end
    end
    return list, en
end

-- One of its radios: not picked while ours is; a pick of it steps our module aside first. Returns its responder.
local function Wrap(d)
    local was = rawget(d, "isSelected")
    if type(d.SetIsSelected) == "function" then
        d:SetIsSelected(function(v, ...)
            if Lg.Wanted() then return false end
            if type(was) == "function" then return was(v, ...) end
            return Saved() == v                       -- as its own getter reads it
        end)
    end
    local r = rawget(d, "responder")
    if type(r) == "function" and type(d.SetResponder) == "function" then
        d:SetResponder(function(...)
            U.SafeCall(Other)
            return r(...)
        end)
    end
    return r
end

local function Draw(button, en, uk) U.MenuRow(button, en, uk) end

-- The post-hook: cheap first (its language dropdown is the owner with its options table).
local function OnMenu(_, owner, root)
    local options = Options()
    if type(options) ~= "table" or type(owner) ~= "table" or type(root) ~= "table"
        or rawget(owner, "options") ~= options or type(root.CreateRadio) ~= "function" then
        return
    end
    local list, en = Radios(root, options)
    if not list then return end
    for _, d in ipairs(list) do
        local r = Wrap(d)
        if d == en then enPick = r end
    end
    local mine = root:CreateRadio(Lg.EN_NAME, function() return Lg.Wanted() end,
        function() U.SafeCall(Pick) end, Lg.VALUE)
    if type(mine) == "table" and type(mine.AddInitializer) == "function" then
        mine:AddInitializer(U.MenuDrawer(KEY, Draw, Lg.EN_NAME, Lg.NAME))
    end
end

-- At load (Module.lua Ready), on an English client, whatever the choice: ours must be in its list to be picked.
function Lg.Install()
    if installed or type(Menu) ~= "table" or type(Menu.PopulateDescription) ~= "function"
        or type(hooksecurefunc) ~= "function" or type(Options()) ~= "table" then
        return
    end
    installed = true
    hooksecurefunc(Menu, "PopulateDescription", ns.Guard(OnMenu))
end
