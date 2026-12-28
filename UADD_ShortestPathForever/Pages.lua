-- UADD - Shortest Path Forever: the names of its settings sub-pages in the game's settings tree (lesson 30).
--   * Found only through its main category's own links (its subcategories, each one's parent), never by a page's
--     name: its page names are common words, and the game's or another addon's page may share one.
--   * A page's name is set once, from its L, when it registers the page; it is renamed both ways, only while it
--     holds its English (first seen, never a Cyrillic one) or our word for it. Another name (a language of its
--     own, another addon's word) is left as it is (lesson 23).
--   * Only the names. The rows on its pages are made in secure code on purpose (its UI/Settings.lua: the settings
--     search reads every layout, and rows of addon code blocked a game button); a field of ours on them would
--     taint them, so their texts stay English. Its pages were made by its own plain code, so a new name on them
--     adds no taint of a new kind.
--   * Never in combat (lesson 36): once the fight is over, as things are then. The tree's rows on screen (their words
--     and font: the core's UADD/TreeRows.lua, no field of ours on them) follow at once.
-- Any error leaves the name as it was (ns.Guard: reported and counted).

local _, ns = ...
local U = UADD
local find = string.find

local Pg = {}
ns.Pages = Pg

local MAIN = "Shortest Path Forever"          -- its main category's name: the addon's title, never ours
local CYR = "[\208-\210]"
local english = setmetatable({}, { __mode = "k" })   -- category -> its English name, as first seen

local function Fighting()
    return type(InCombatLockdown) == "function" and InCombatLockdown() and true or false
end

local function NameOf(cat)
    if type(cat.GetName) == "function" then
        local ok, name = pcall(cat.GetName, cat)
        if ok then return name end
    end
    return rawget(cat, "name")
end

local function IsMain(cat)
    return type(cat) == "table" and NameOf(cat) == MAIN
end

local function Parent(cat)
    if type(cat.GetParentCategory) == "function" then
        local ok, p = pcall(cat.GetParentCategory, cat)
        if ok then return p end
    end
    return rawget(cat, "parentCategory")
end

-- Its pages under the main category, through the category's own links; each one's parent must be that main.
local function Subs(main)
    local list
    if type(main.GetSubcategories) == "function" then
        local ok, l = pcall(main.GetSubcategories, main)
        if ok then list = l end
    end
    if type(list) ~= "table" then list = rawget(main, "subcategories") end
    local out, n = {}, 0
    if type(list) ~= "table" then return out, n end
    for _, cat in ipairs(list) do
        if type(cat) == "table" and Parent(cat) == main then
            n = n + 1
            out[n] = cat
        end
    end
    return out, n
end

local function Main()
    local S = rawget(_G, "Settings")
    if type(S) ~= "table" or type(S.GetCategory) ~= "function" then return nil end
    local ok, cat = pcall(S.GetCategory, MAIN)
    if ok and IsMain(cat) then return cat end
    return nil
end

-- One page's name in the words wanted: ours only while it shows its English, its English only while it shows ours.
local function Rename(cat, want)
    local name = NameOf(cat)
    if type(name) ~= "string" or name == "" then return end
    local en = english[cat]
    if en == nil then
        if find(name, CYR) then return end           -- never take a Cyrillic name for its English
        en = name
        english[cat] = en
    end
    local uk = ns.Words.Translate(en)
    if type(uk) ~= "string" or uk == "" or uk == en then return end
    U.TreeRows.Name("spf", cat, en, uk)              -- for the rows on screen, in a fight too
    if Fighting() then return end
    local new
    if want and name == en then new = uk elseif not want and name == uk then new = en end
    if not new then return end
    if type(cat.SetName) == "function" then cat:SetName(new) else cat.name = new end
end

local waiting = false                                -- one wait for the fight's end at a time
local function Run(want)
    local main = Main()
    if not main then return end
    local list, n = Subs(main)
    for i = 1, n do
        local ok, err = pcall(Rename, list[i], want)
        if not ok then
            pcall(U.ReportError, tostring(err))
            if type(U.Fault) == "function" then pcall(U.Fault, "spf", tostring(err)) end
        end
    end
    U.TreeRows.Show("spf", want)
end
-- A fight: the names once it is over, as things are then.
local function Later()
    waiting = U.AfterCombat(Later)
    if not waiting then U.SafeCall(Run, ns.WordsWanted()) end
end
local function Now(want)
    Run(want)
    if not waiting then waiting = U.AfterCombat(Later) end
end

-- The settings window's show: rename before its tree is looked at again (hooked once, never in combat).
local hooked = false
local function Hook()
    if hooked or Fighting() then return end
    local P = rawget(_G, "SettingsPanel")
    if type(P) ~= "table" then return end
    hooked = U.HookScript(P, "OnShow", ns.Guard(function() Now(ns.WordsWanted()) end)) == true
end

function Pg.Install()
    if not ns.On() then return end
    Hook()
    Now(ns.WordsWanted())
end
-- On: ours; off or held: its English back where ours shows.
function Pg.Sync() Now(ns.WordsWanted()) end
function Pg.Remove() Now(false) end
-- For the checks: the English names seen so far.
function Pg.Count()
    local n = 0
    for _ in pairs(english) do n = n + 1 end
    return n
end
